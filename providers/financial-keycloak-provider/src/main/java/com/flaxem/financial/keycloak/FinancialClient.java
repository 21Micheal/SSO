package com.flaxem.financial.keycloak;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Map;

/**
 * Claims-only client. Identity (passwords, user creation) lives in Keycloak.
 */
final class FinancialClient {
    private static final ObjectMapper JSON = new ObjectMapper();
    private static final HttpClient HTTP = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(3))
        .build();

    private final String baseUrl;
    private final String apiKey;

    FinancialClient(String baseUrl, String apiKey) {
        this.baseUrl = stripTrailingSlash(baseUrl);
        this.apiKey = apiKey == null ? "" : apiKey;
    }

    /** @throws FinancialNotFoundException if Hub has no such user (HTTP 404). */
    Map<String, Object> authorization(String userId) {
        JsonNode root = request("GET", "/users/" + enc(userId) + "/authorization/", null);
        return JSON.convertValue(root, new TypeReference<Map<String, Object>>() {});
    }

    /** @throws FinancialNotFoundException if Hub has no such user (HTTP 404). */
    Map<String, Object> authorizationByEmail(String email) {
        JsonNode root = request("GET", "/users/authorization/?email=" + enc(email), null);
        return JSON.convertValue(root, new TypeReference<Map<String, Object>>() {});
    }

    private JsonNode request(String method, String path, Object body) {
        try {
            HttpRequest.Builder builder = HttpRequest.newBuilder()
                .uri(URI.create(baseUrl + path))
                .timeout(Duration.ofSeconds(8))
                .header("Authorization", "Bearer " + apiKey)
                .header("Accept", "application/json");

            if (body == null) {
                builder.method(method, HttpRequest.BodyPublishers.noBody());
            } else {
                builder.header("Content-Type", "application/json");
                builder.method(method, HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(body)));
            }

            HttpResponse<String> response = HTTP.send(builder.build(), HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() == 404) {
                throw new FinancialNotFoundException();
            }
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                throw new IllegalStateException(
                    "Financial internal API returned HTTP " + response.statusCode()
                        + " for " + method + " " + path
                );
            }
            try {
                return JSON.readTree(response.body());
            } catch (IOException e) {
                throw new IllegalStateException(
                    "Financial internal API returned invalid JSON for " + method + " " + path, e
                );
            }
        } catch (IOException e) {
            throw new IllegalStateException("Could not call the financial internal API: " + e.getMessage(), e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while calling financial internal API", e);
        }
    }

    private static String enc(String value) {
        return URLEncoder.encode(value == null ? "" : value, StandardCharsets.UTF_8);
    }

    private static String stripTrailingSlash(String value) {
        return value == null ? "" : value.replaceAll("/+$", "");
    }

    static final class FinancialNotFoundException extends RuntimeException {
    }
}
