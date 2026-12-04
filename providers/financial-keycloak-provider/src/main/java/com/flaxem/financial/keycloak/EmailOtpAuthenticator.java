package com.flaxem.financial.keycloak;

import jakarta.ws.rs.core.MultivaluedMap;
import jakarta.ws.rs.core.Response;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Map;
import org.jboss.logging.Logger;
import org.keycloak.authentication.AuthenticationFlowContext;
import org.keycloak.authentication.AuthenticationFlowError;
import org.keycloak.authentication.Authenticator;
import org.keycloak.email.EmailException;
import org.keycloak.email.EmailSenderProvider;
import org.keycloak.forms.login.LoginFormsProvider;
import org.keycloak.models.AuthenticatorConfigModel;
import org.keycloak.models.KeycloakSession;
import org.keycloak.models.RealmModel;
import org.keycloak.models.UserModel;
import org.keycloak.sessions.AuthenticationSessionModel;

/**
 * Second-factor Email OTP authenticator placed after username/password login.
 * Generates a short-lived numeric verification code, sends it via the realm's
 * configured SMTP server, and verifies user input in constant time.
 */
public final class EmailOtpAuthenticator implements Authenticator {

    private static final Logger LOG = Logger.getLogger(EmailOtpAuthenticator.class);
    private static final SecureRandom RANDOM = new SecureRandom();

    private static final String TEMPLATE = "login-email-otp.ftl";
    private static final String FORM_OTP_PARAM = "emailOtp";
    private static final String FORM_RESEND_PARAM = "resend";

    private static final String NOTE_CODE_HASH = "flaxem_email_otp_hash";
    private static final String NOTE_EXPIRES_AT = "flaxem_email_otp_expires_at";
    private static final String NOTE_ATTEMPTS = "flaxem_email_otp_attempts";
    private static final String NOTE_LAST_SENT_AT = "flaxem_email_otp_last_sent_at";

    static final String CFG_OTP_LENGTH = "otpLength";
    static final String CFG_TTL_SECONDS = "otpTtlSeconds";
    private static final String CFG_MAX_ATTEMPTS = "maxAttempts";
    static final String CFG_RESEND_COOLDOWN_SECONDS = "resendCooldownSeconds";
    static final String CFG_EMAIL_SUBJECT = "emailSubject";

    private static final int DEFAULT_OTP_LENGTH = 6;
    private static final int DEFAULT_TTL_SECONDS = 300;
    private static final int DEFAULT_MAX_ATTEMPTS = 5;
    private static final int DEFAULT_RESEND_COOLDOWN_SECONDS = 30;
    private static final String DEFAULT_EMAIL_SUBJECT = "Your FSE Financial Hub verification code";

    @Override
    public void authenticate(AuthenticationFlowContext context) {
        UserModel user = context.getUser();
        if (user == null || user.getEmail() == null || user.getEmail().isBlank()) {
            LOG.warn("Email OTP challenged without a valid user email.");
            context.failureChallenge(
                AuthenticationFlowError.INVALID_USER,
                context.form()
                    .setError("emailOtpMissingEmail")
                    .createForm(TEMPLATE)
            );
            return;
        }

        AuthenticationSessionModel authSession = context.getAuthenticationSession();
        long now = System.currentTimeMillis();
        long expiresAt = parseLong(authSession.getAuthNote(NOTE_EXPIRES_AT), 0L);
        String existingHash = authSession.getAuthNote(NOTE_CODE_HASH);

        // Reuse an unexpired code on page reload; otherwise issue and email a fresh code.
        if (existingHash != null && !existingHash.isBlank() && expiresAt > now) {
            context.challenge(buildChallengeForm(context, user.getEmail(), null, null));
            return;
        }

        issueAndSendOtp(context, user, true);
    }

    @Override
    public void action(AuthenticationFlowContext context) {
        UserModel user = context.getUser();
        if (user == null || user.getEmail() == null || user.getEmail().isBlank()) {
            context.failureChallenge(
                AuthenticationFlowError.INVALID_USER,
                context.form().setError("emailOtpMissingEmail").createForm(TEMPLATE)
            );
            return;
        }

        MultivaluedMap<String, String> formData = context.getHttpRequest().getDecodedFormParameters();
        if ("true".equalsIgnoreCase(formData.getFirst(FORM_RESEND_PARAM))) {
            handleResend(context, user);
            return;
        }

        String submitted = formData.getFirst(FORM_OTP_PARAM);
        String trimmed = submitted == null ? "" : submitted.trim();
        if (trimmed.isEmpty()) {
            context.failureChallenge(
                AuthenticationFlowError.INVALID_CREDENTIALS,
                buildChallengeForm(context, user.getEmail(), "emailOtpRequired", null)
            );
            return;
        }

        AuthenticationSessionModel authSession = context.getAuthenticationSession();
        String expectedHash = authSession.getAuthNote(NOTE_CODE_HASH);
        long expiresAt = parseLong(authSession.getAuthNote(NOTE_EXPIRES_AT), 0L);
        int attempts = (int) parseLong(authSession.getAuthNote(NOTE_ATTEMPTS), 0L);
        int maxAttempts = intConfig(context, CFG_MAX_ATTEMPTS, DEFAULT_MAX_ATTEMPTS, 1, 20);
        long now = System.currentTimeMillis();

        if (expectedHash == null || expectedHash.isBlank() || expiresAt <= now) {
            clearOtpNotes(authSession);
            context.failureChallenge(
                AuthenticationFlowError.EXPIRED_CODE,
                buildChallengeForm(context, user.getEmail(), "emailOtpExpired", null)
            );
            return;
        }

        if (attempts >= maxAttempts) {
            clearOtpNotes(authSession);
            context.failureChallenge(
                AuthenticationFlowError.INVALID_CREDENTIALS,
                buildChallengeForm(context, user.getEmail(), "emailOtpTooManyAttempts", null)
            );
            return;
        }

        byte[] submittedHash = sha256(trimmed);
        byte[] storedHash = hexToBytes(expectedHash);
        if (storedHash == null || !MessageDigest.isEqual(submittedHash, storedHash)) {
            int nextAttempts = attempts + 1;
            authSession.setAuthNote(NOTE_ATTEMPTS, Integer.toString(nextAttempts));
            if (nextAttempts >= maxAttempts) {
                clearOtpNotes(authSession);
                context.failureChallenge(
                    AuthenticationFlowError.INVALID_CREDENTIALS,
                    buildChallengeForm(context, user.getEmail(), "emailOtpTooManyAttempts", null)
                );
            } else {
                context.failureChallenge(
                    AuthenticationFlowError.INVALID_CREDENTIALS,
                    buildChallengeForm(context, user.getEmail(), "emailOtpInvalid", null)
                );
            }
            return;
        }

        clearOtpNotes(authSession);
        context.success();
    }

    private void handleResend(AuthenticationFlowContext context, UserModel user) {
        AuthenticationSessionModel authSession = context.getAuthenticationSession();
        long now = System.currentTimeMillis();
        long lastSentAt = parseLong(authSession.getAuthNote(NOTE_LAST_SENT_AT), 0L);
        int cooldown = intConfig(context, CFG_RESEND_COOLDOWN_SECONDS, DEFAULT_RESEND_COOLDOWN_SECONDS, 5, 300);

        long elapsedSeconds = (now - lastSentAt) / 1000L;
        if (lastSentAt > 0L && elapsedSeconds < cooldown) {
            long waitSeconds = Math.max(1L, cooldown - elapsedSeconds);
            Response resp = context.form()
                .setAttribute("maskedEmail", maskEmail(user.getEmail()))
                .setAttribute("otpLength", intConfig(context, CFG_OTP_LENGTH, DEFAULT_OTP_LENGTH, 4, 10))
                .setError("emailOtpCooldown", waitSeconds)
                .createForm(TEMPLATE);
            context.challenge(resp);
            return;
        }

        issueAndSendOtp(context, user, false);
    }

    private void issueAndSendOtp(AuthenticationFlowContext context, UserModel user, boolean initial) {
        int length = intConfig(context, CFG_OTP_LENGTH, DEFAULT_OTP_LENGTH, 4, 10);
        int ttlSeconds = intConfig(context, CFG_TTL_SECONDS, DEFAULT_TTL_SECONDS, 60, 1800);
        String subject = strConfig(context, CFG_EMAIL_SUBJECT, DEFAULT_EMAIL_SUBJECT);

        String code = generateNumericCode(length);
        long now = System.currentTimeMillis();

        AuthenticationSessionModel authSession = context.getAuthenticationSession();
        authSession.setAuthNote(NOTE_CODE_HASH, bytesToHex(sha256(code)));
        authSession.setAuthNote(NOTE_EXPIRES_AT, Long.toString(now + ttlSeconds * 1000L));
        authSession.setAuthNote(NOTE_ATTEMPTS, "0");
        authSession.setAuthNote(NOTE_LAST_SENT_AT, Long.toString(now));

        try {
            sendOtpEmail(context.getSession(), context.getRealm(), user, subject, code, ttlSeconds);
        } catch (EmailException exc) {
            clearOtpNotes(authSession);
            LOG.errorf(exc, "Failed to send Email OTP to user=%s", user.getId());
            context.failureChallenge(
                AuthenticationFlowError.INTERNAL_ERROR,
                buildChallengeForm(context, user.getEmail(), "emailOtpSendFailed", null)
            );
            return;
        }

        String infoKey = initial ? null : "emailOtpResent";
        context.challenge(buildChallengeForm(context, user.getEmail(), null, infoKey));
    }

    private Response buildChallengeForm(
        AuthenticationFlowContext context,
        String email,
        String errorKey,
        String infoKey
    ) {
        int length = intConfig(context, CFG_OTP_LENGTH, DEFAULT_OTP_LENGTH, 4, 10);
        LoginFormsProvider form = context.form()
            .setAttribute("maskedEmail", maskEmail(email))
            .setAttribute("otpLength", length);
        if (errorKey != null) {
            form.setError(errorKey);
        } else if (infoKey != null) {
            form.setInfo(infoKey);
        }
        return form.createForm(TEMPLATE);
    }

    private static void sendOtpEmail(
        KeycloakSession session,
        RealmModel realm,
        UserModel user,
        String subject,
        String code,
        int ttlSeconds
    ) throws EmailException {
        Map<String, String> smtpConfig = realm.getSmtpConfig();
        if (smtpConfig == null || smtpConfig.get("host") == null || smtpConfig.get("host").isBlank()) {
            throw new EmailException("Realm SMTP server is not configured.");
        }

        int minutes = Math.max(1, ttlSeconds / 60);
        String name = user.getFirstName() != null && !user.getFirstName().isBlank()
            ? user.getFirstName().trim()
            : "there";

        String textBody = String.format(
            "Hello %s,%n%n"
                + "Your FSE Financial Hub verification code is: %s%n%n"
                + "This code expires in %d minute(s). Do not share it with anyone.%n"
                + "If you did not request this sign-in, please contact IT support immediately.%n%n"
                + "Flaxem System Enterprises Ltd",
            name, code, minutes
        );

        String htmlBody = "<div style=\"font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#0b2545;background:#f4f7fa;\">"
            + "<div style=\"background:#ffffff;border:1px solid #d6dee9;border-radius:14px;padding:28px;\">"
            + "<div style=\"font-size:18px;font-weight:800;color:#0b2545;margin-bottom:4px;\">FSE Financial Hub</div>"
            + "<div style=\"font-size:12px;color:#5b6b82;margin-bottom:16px;\">Flaxem System Enterprises Ltd</div>"
            + "<div style=\"height:3px;width:72px;border-radius:3px;background:linear-gradient(90deg,#1a84c7,#e3192a);margin-bottom:20px;\"></div>"
            + "<p style=\"margin:0 0 12px;font-size:15px;line-height:1.5;\">Hello " + escapeHtml(name) + ",</p>"
            + "<p style=\"margin:0 0 18px;font-size:14px;line-height:1.5;color:#33415c;\">Use the verification code below to complete your sign-in:</p>"
            + "<div style=\"text-align:center;margin:20px 0;padding:16px;border-radius:12px;background:#eef6fc;border:1px solid #cce4f6;\">"
            + "<span style=\"font-size:30px;font-weight:800;letter-spacing:6px;color:#0d5fa3;\">" + escapeHtml(code) + "</span>"
            + "</div>"
            + "<p style=\"margin:0 0 8px;font-size:13px;color:#5b6b82;\">This code expires in <strong>" + minutes + " minute(s)</strong>. Never share it with anyone.</p>"
            + "<p style=\"margin:0;font-size:13px;color:#5b6b82;\">If you did not try to sign in, contact IT support immediately.</p>"
            + "</div></div>";

        EmailSenderProvider sender = session.getProvider(EmailSenderProvider.class);
        sender.send(smtpConfig, user, subject, textBody, htmlBody);
    }

    @Override
    public boolean requiresUser() {
        return true;
    }

    @Override
    public boolean configuredFor(KeycloakSession session, RealmModel realm, UserModel user) {
        return user != null && user.getEmail() != null && !user.getEmail().isBlank();
    }

    @Override
    public void setRequiredActions(KeycloakSession session, RealmModel realm, UserModel user) {
    }

    @Override
    public void close() {
    }

    private static void clearOtpNotes(AuthenticationSessionModel authSession) {
        authSession.removeAuthNote(NOTE_CODE_HASH);
        authSession.removeAuthNote(NOTE_EXPIRES_AT);
        authSession.removeAuthNote(NOTE_ATTEMPTS);
    }

    private static String generateNumericCode(int length) {
        StringBuilder sb = new StringBuilder(length);
        for (int i = 0; i < length; i++) {
            sb.append(RANDOM.nextInt(10));
        }
        return sb.toString();
    }

    private static String maskEmail(String email) {
        int at = email.indexOf('@');
        if (at <= 1) {
            return email;
        }
        String local = email.substring(0, at);
        String domain = email.substring(at);
        int visible = Math.min(2, local.length());
        return local.substring(0, visible) + "***" + domain;
    }

    private static String escapeHtml(String s) {
        return s.replace("&", "&amp;")
            .replace("<", "&lt;")
            .replace(">", "&gt;")
            .replace("\"", "&quot;");
    }

    private static byte[] sha256(String value) {
        try {
            return MessageDigest.getInstance("SHA-256")
                .digest(value.getBytes(StandardCharsets.UTF_8));
        } catch (NoSuchAlgorithmException exc) {
            throw new IllegalStateException("SHA-256 unavailable", exc);
        }
    }

    private static String bytesToHex(byte[] bytes) {
        StringBuilder sb = new StringBuilder(bytes.length * 2);
        for (byte b : bytes) {
            sb.append(Character.forDigit((b >>> 4) & 0xF, 16));
            sb.append(Character.forDigit(b & 0xF, 16));
        }
        return sb.toString();
    }

    private static byte[] hexToBytes(String hex) {
        if (hex.length() % 2 != 0) {
            return null;
        }
        byte[] out = new byte[hex.length() / 2];
        for (int i = 0; i < out.length; i++) {
            int hi = Character.digit(hex.charAt(i * 2), 16);
            int lo = Character.digit(hex.charAt(i * 2 + 1), 16);
            if (hi < 0 || lo < 0) {
                return null;
            }
            out[i] = (byte) ((hi << 4) | lo);
        }
        return out;
    }

    private static long parseLong(String value, long fallback) {
        if (value == null || value.isBlank()) {
            return fallback;
        }
        try {
            return Long.parseLong(value.trim());
        } catch (NumberFormatException exc) {
            return fallback;
        }
    }

    private static int intConfig(
        AuthenticationFlowContext context,
        String key,
        int fallback,
        int min,
        int max
    ) {
        AuthenticatorConfigModel cfg = context.getAuthenticatorConfig();
        if (cfg == null || cfg.getConfig() == null) {
            return fallback;
        }
        String raw = cfg.getConfig().get(key);
        if (raw == null || raw.isBlank()) {
            return fallback;
        }
        try {
            int parsed = Integer.parseInt(raw.trim());
            return Math.max(min, Math.min(max, parsed));
        } catch (NumberFormatException exc) {
            return fallback;
        }
    }

    private static String strConfig(AuthenticationFlowContext context, String key, String fallback) {
        AuthenticatorConfigModel cfg = context.getAuthenticatorConfig();
        if (cfg == null || cfg.getConfig() == null) {
            return fallback;
        }
        String raw = cfg.getConfig().get(key);
        return raw == null || raw.isBlank() ? fallback : raw.trim();
    }
}
