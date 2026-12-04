# IDM Platform — Identity Provider (IdP)

Keycloak 26 running in Docker, shared by all systems in the platform (DMS,
financial-system, and any future additions). Each system is registered as a
separate OIDC client in the `idp-dev` realm.

---

## Contents

1. [Prerequisites](#1-prerequisites)
2. [First-time setup](#2-first-time-setup)
3. [Starting and stopping](#3-starting-and-stopping)
4. [Admin console](#4-admin-console)
5. [Browser URL vs internal URL — the split-horizon explanation](#5-browser-url-vs-internal-url)
6. [Keycloak-owned identity](#6-keycloak-owned-identity)
7. [Registered OIDC clients](#7-registered-oidc-clients)
8. [Adding a new client for a future system](#8-adding-a-new-client)
9. [How to configure a client application](#9-how-to-configure-a-client-application)
10. [Token mappers](#10-token-mappers)
11. [Backup and restore](#11-backup-and-restore)
12. [Day-2 operations](#12-day-2-operations)
13. [Production checklist](#13-production-checklist)

---

## 1. Prerequisites

- Docker Engine 24+ and Docker Compose v2
- Port **8080** free on the host (Keycloak admin + OIDC endpoints)
- No non-containerised Keycloak or Postgres installed locally

---

## 2. First-time setup

```bash
cd ~/Projects/idp
cp .env.example .env
nano .env          # set KC_BOOTSTRAP_ADMIN_PASSWORD and KC_DB_PASSWORD
```

`.env` is gitignored. Never commit it.

Optional live-authorization mapper secrets (soft-skip if apps are down):

- `FINANCIAL_INTERNAL_IDP_API_KEY` — same value in `~/Projects/idp/.env` and `~/Projects/financial-system/.env`
- `DMS_INTERNAL_IDP_API_KEY` — separate secret shared with IDM/DMS

Hub → Keycloak Admin API uses the `financial-admin` client secret from
`realm-config/idp-dev.json` (also set `KEYCLOAK_ADMIN_CLIENT_SECRET` in
financial-system). Generate secrets with:

```bash
openssl rand -hex 32
```

---

## 3. Starting and stopping

```bash
# Start (detached). The first run builds both Keycloak mapper jars.
docker compose up -d --build

# First startup takes ~60 s while Keycloak initialises the database
# and imports the realm. Watch progress:
docker compose logs -f keycloak

# You'll see: "Keycloak 26.0 on JVM (powered by Quarkus) started"
# Create users in Keycloak Admin Console (or via Hub Admin API sync).

# Stop (keeps data in the keycloak_db_data volume)
docker compose down

# Full teardown including data volume (resets all realm/user data)
docker compose down -v
```

> ⚠️ `docker compose down -v` deletes all realm configuration, users, and
> sessions. Admin console changes made after the initial import are lost.
> After this, the next `docker compose up` re-imports from `realm-config/`.
>
> After upgrading from the old financial-user-storage federation, always
> `docker compose down -v && docker compose up -d --build` so the realm
> re-imports without User Federation components.

---

## 4. Admin console

| URL | http://localhost:8080/admin |
|---|---|
| Username | value of `KC_BOOTSTRAP_ADMIN_USERNAME` in `.env` |
| Password | value of `KC_BOOTSTRAP_ADMIN_PASSWORD` in `.env` |

After login, switch to the **`idp-dev`** realm (top-left dropdown — default
is the built-in `master` realm).

**OIDC discovery endpoint** (useful for debugging):
```
http://localhost:8080/realms/idp-dev/.well-known/openid-configuration
```

---

## 5. Browser URL vs internal URL

This is the most important concept when wiring client applications to this IdP.

### The problem

Keycloak embeds a URL into every JWT it issues as the `iss` (issuer) claim.
Applications verify this claim when validating tokens. In a Docker Compose
environment, two different audiences need to reach Keycloak:

| Who | Route to Keycloak | Hostname |
|---|---|---|
| **Browser** (dev machine) | Host port 8080 → container | `http://localhost:8080` |
| **Backend app** (inside Docker) | Docker service DNS | `http://keycloak:8080` |

If the JWT `iss` = `http://keycloak:8080/realms/idp-dev`, the browser cannot
follow login redirects (Docker service names don't resolve on the host).

If the JWT `iss` = `http://localhost:8080/realms/idp-dev`, a backend container
trying to reach `localhost:8080` talks to itself, not Keycloak.

### The solution

`docker-compose.yml` configures Keycloak with:

```
KC_HOSTNAME=http://localhost:8080   # fixes the JWT issuer to localhost
KC_HOSTNAME_STRICT=false            # still accepts requests at keycloak:8080
```

Result:
- **JWT `iss`** = `http://localhost:8080/realms/idp-dev` — browser login works ✓
- Keycloak accepts connections from `http://keycloak:8080` — backend JWKS
  calls work without routing through the host ✓

### How to configure each client application

Every app that validates tokens must configure **two separate values**:

| Config key | Value | Purpose |
|---|---|---|
| OIDC discovery / JWKS URL | `http://keycloak:8080/realms/idp-dev` | Docker-internal network access |
| Expected issuer (for JWT validation) | `http://localhost:8080/realms/idp-dev` | Must match the `iss` claim |

Example (mozilla-django-oidc, Django):
```python
# settings.py
OIDC_OP_JWKS_ENDPOINT = "http://keycloak:8080/realms/idp-dev/protocol/openid-connect/certs"
OIDC_OP_AUTHORIZATION_ENDPOINT = "http://localhost:8080/realms/idp-dev/protocol/openid-connect/auth"
OIDC_OP_TOKEN_ENDPOINT = "http://keycloak:8080/realms/idp-dev/protocol/openid-connect/token"
OIDC_OP_USER_ENDPOINT = "http://keycloak:8080/realms/idp-dev/protocol/openid-connect/userinfo"
OIDC_OP_ISSUER = "http://localhost:8080/realms/idp-dev"
```

The pattern: use `keycloak:8080` for machine-to-machine calls (token exchange,
JWKS fetch, userinfo), and `localhost:8080` wherever the **browser** must be
redirected (authorization endpoint) or wherever an issuer **string** is
compared (not a network call).

> **Why `localhost` for the authorization endpoint?** The authorization endpoint
> URL is sent to the browser as a redirect. The browser must be able to open it.
> All other endpoints are called server-to-server and should use the internal
> Docker hostname for efficiency and reliability.

---

## 6. Keycloak-owned identity

Keycloak is the **single identity directory**: passwords, MFA, Microsoft Entra
federation, and SSO sessions live in `keycloak-db`. Each app
(`financial-system`, DMS/IDM, …) stores only local RBAC / membership keyed by
Keycloak’s immutable `sub`.

**Provisioning paths:**
- Platform ops: Keycloak Admin Console (`/admin`)
- Org admins via Hub: financial-system calls Keycloak Admin REST using the
  confidential `financial-admin` service-account client
- Microsoft Entra first sign-in: flow `microsoft first broker login` runs
  **Create User If Unique** (auto-creates a Keycloak user). Apps still use a
  **strict allowlist** — Hub/DMS deny login until a local RBAC row exists.

Optional token mappers may enrich JWTs with app roles by email; they
**soft-skip** if the app is down so Keycloak login is not blocked.

Example decoded token claims for `financial-client` (claims present only when
Hub answered the mapper):
```json
{
  "iss": "http://localhost:8080/realms/idp-dev",
  "sub": "a1b2c3d4-...",
  "preferred_username": "alice@example.com",
  "financial_user_id": "...",
  "financial_role": "financial_user",
  "financial_permissions": ["finance.read"],
  "organization_id": "...",
  "is_staff": false
}
```

---

## 7. Registered OIDC clients

| Client ID | App | Redirect URIs | Type |
|---|---|---|---|
| `dms-client` | Document Management System | `http://localhost:3000/*`, `http://localhost:8000/*` | Public (PKCE) |
| `financial-client` | Financial System | `http://localhost:3001/*`, `http://localhost:8001/*` | Public (PKCE) |
| `financial-admin` | Financial System → Admin API | *(none — service account)* | Confidential |

Browser clients use **Authorization Code + PKCE**. `financial-admin` uses
client-credentials; secret is in `realm-config/idp-dev.json` and must match
financial-system’s `KEYCLOAK_ADMIN_CLIENT_SECRET`.

---

## 8. Adding a new client

To register a third system (e.g., an HR portal), add a new entry to the
`clients` array in `realm-config/idp-dev.json`:

```json
{
  "clientId": "hr-client",
  "name": "HR Portal",
  "enabled": true,
  "publicClient": true,
  "protocol": "openid-connect",
  "standardFlowEnabled": true,
  "implicitFlowEnabled": false,
  "directAccessGrantsEnabled": false,
  "redirectUris": ["http://localhost:3200/*"],
  "webOrigins": ["http://localhost:3200"],
  "attributes": {
    "pkce.code.challenge.method": "S256",
    "post.logout.redirect.uris": "http://localhost:3200/*"
  }
}
```

Then either:

**Option A — modify via Admin Console** (persists in DB, no restart needed):
Realm → Clients → Create client → fill in the form.

**Option B — add to `realm-config/idp-dev.json` and reset volume** (reproducible):
```bash
# Edit realm-config/idp-dev.json, then:
docker compose down -v   # wipes DB — re-imports fresh on next up
docker compose up -d
```

For a team environment, prefer Option B so the realm config stays in Git.

---

## 9. How to configure a client application

When wiring any system to this IdP, provide these values (replace
`<client-id>` with `dms-client` or `financial-client`):

| Setting | Value |
|---|---|
| Realm issuer | `http://localhost:8080/realms/idp-dev` |
| Client ID | `dms-client` / `financial-client` |
| Client secret | *(none — public client)* |
| Authorization endpoint | `http://localhost:8080/realms/idp-dev/protocol/openid-connect/auth` |
| Token endpoint | `http://keycloak:8080/realms/idp-dev/protocol/openid-connect/token` |
| JWKS endpoint | `http://keycloak:8080/realms/idp-dev/protocol/openid-connect/certs` |
| Userinfo endpoint | `http://keycloak:8080/realms/idp-dev/protocol/openid-connect/userinfo` |
| End session endpoint | `http://localhost:8080/realms/idp-dev/protocol/openid-connect/logout` |

Also join `idp-network` as an external network so the `keycloak` hostname resolves:

```yaml
# In the app's docker-compose.yml:
networks:
  idp-network:
    external: true
  # ... your app's own networks

services:
  backend:
    networks:
      - idp-network
      - default
```

---

## 10. Token mappers

Mapper jars only enrich tokens — they do **not** own passwords or user CRUD.

| Client | Mapper | Claims (when Hub/DMS responds) |
|---|---|---|
| `financial-client` | `financial-live-authorization-mapper` | `financial_user_id`, `financial_role`, `financial_permissions`, `organization_id` |
| `dms-client` | `dms-live-authorization-mapper` | `dms_user_id`, `dms_role`, `dms_permissions`, `dms_groups` |

Both look up by email (or optional user attribute). Failures and 404s are
soft-skipped so Keycloak can still issue tokens; each app enforces its own
allowlist after OIDC exchange.

### Build and deploy

```bash
cd ~/Projects/idp
docker compose up -d --build keycloak
```

After any mapper change, rebuild the image. Realm import is only applied when
the realm does not already exist — use `docker compose down -v` to re-import.

## 11. Backup and restore

### Backup Keycloak's database

```bash
# Dump from the running container
docker compose exec -T keycloak-db \
  pg_dump -U keycloak keycloak > keycloak_$(date +%F).sql

# Restore
docker compose exec -T keycloak-db \
  psql -U keycloak keycloak < keycloak_2026-09-21.sql
```

### Export realm config from the running admin console

For a point-in-time export that captures admin console changes:

```bash
docker compose exec keycloak \
  /opt/keycloak/bin/kc.sh export \
  --dir /opt/keycloak/data/import \
  --realm idp-dev \
  --users realm_file
```

This writes back to the mounted `realm-config/` directory, updating
`idp-dev.json` with all current clients, roles, and users.

---

## 12. Day-2 operations

```bash
# Tail Keycloak logs
docker compose logs -f keycloak

# Restart Keycloak only (e.g. after config change)
docker compose restart keycloak

# Update Keycloak image
# Edit docker-compose.yml: change quay.io/keycloak/keycloak:26.0 → :26.x
docker compose build keycloak
docker compose up -d keycloak

# Check health
docker compose ps
```

---

## 13. Production checklist

When promoting this IdP to staging or production:

- [ ] Replace `start-dev` with `start` in `docker-compose.yml`
- [ ] Set `KC_HOSTNAME=https://auth.yourdomain.com` (real HTTPS URL)
- [ ] Set `KC_HOSTNAME_STRICT=true`
- [ ] Add a TLS-terminating reverse proxy (nginx/traefik) in front of Keycloak
- [ ] Set `sslRequired: "external"` in the realm JSON
- [ ] Rotate `financial-admin` client secret and store it in a secrets manager
- [ ] Use a secrets manager (Docker secrets, Vault) instead of `.env`
- [ ] Restrict `/api/v1/internal/idp/*` authorization endpoints to the Keycloak network
- [ ] Confirm Microsoft Entra IdP credentials and Create User If Unique flow
- [ ] Enable brute force protection in the realm settings
- [ ] Set up Postgres backups on a schedule
