package com.flaxem.financial.keycloak;

import java.util.ArrayList;
import java.util.List;
import org.keycloak.Config;
import org.keycloak.authentication.Authenticator;
import org.keycloak.authentication.AuthenticatorFactory;
import org.keycloak.models.AuthenticationExecutionModel;
import org.keycloak.models.KeycloakSession;
import org.keycloak.models.KeycloakSessionFactory;
import org.keycloak.provider.ProviderConfigProperty;

public final class EmailOtpAuthenticatorFactory implements AuthenticatorFactory {

    public static final String PROVIDER_ID = "flaxem-email-otp";
    private static final EmailOtpAuthenticator SINGLETON = new EmailOtpAuthenticator();
    private static final AuthenticationExecutionModel.Requirement[] REQUIREMENT_CHOICES = {
        AuthenticationExecutionModel.Requirement.REQUIRED,
        AuthenticationExecutionModel.Requirement.ALTERNATIVE,
        AuthenticationExecutionModel.Requirement.DISABLED,
    };

    private static final List<ProviderConfigProperty> CONFIG_PROPERTIES = new ArrayList<>();

    static {
        ProviderConfigProperty length = new ProviderConfigProperty();
        length.setName(EmailOtpAuthenticator.CFG_OTP_LENGTH);
        length.setLabel("OTP code length");
        length.setType(ProviderConfigProperty.STRING_TYPE);
        length.setDefaultValue("6");
        length.setHelpText("Number of numeric digits in the email verification code (4-10).");
        CONFIG_PROPERTIES.add(length);

        ProviderConfigProperty ttl = new ProviderConfigProperty();
        ttl.setName(EmailOtpAuthenticator.CFG_TTL_SECONDS);
        ttl.setLabel("Code expiry (seconds)");
        ttl.setType(ProviderConfigProperty.STRING_TYPE);
        ttl.setDefaultValue("300");
        ttl.setHelpText("How long each OTP remains valid in seconds (60-1800).");
        CONFIG_PROPERTIES.add(ttl);

        ProviderConfigProperty cooldown = new ProviderConfigProperty();
        cooldown.setName(EmailOtpAuthenticator.CFG_RESEND_COOLDOWN_SECONDS);
        cooldown.setLabel("Resend cooldown (seconds)");
        cooldown.setType(ProviderConfigProperty.STRING_TYPE);
        cooldown.setDefaultValue("30");
        cooldown.setHelpText("Minimum wait time before a user can request a new code.");
        CONFIG_PROPERTIES.add(cooldown);

        ProviderConfigProperty subject = new ProviderConfigProperty();
        subject.setName(EmailOtpAuthenticator.CFG_EMAIL_SUBJECT);
        subject.setLabel("Email subject");
        subject.setType(ProviderConfigProperty.STRING_TYPE);
        subject.setDefaultValue("Your FSE Financial Hub verification code");
        CONFIG_PROPERTIES.add(subject);
    }

    @Override
    public String getId() {
        return PROVIDER_ID;
    }

    @Override
    public String getDisplayType() {
        return "Email OTP Form";
    }

    @Override
    public String getReferenceCategory() {
        return "otp";
    }

    @Override
    public boolean isConfigurable() {
        return true;
    }

    @Override
    public AuthenticationExecutionModel.Requirement[] getRequirementChoices() {
        return REQUIREMENT_CHOICES;
    }

    @Override
    public boolean isUserSetupAllowed() {
        return false;
    }

    @Override
    public String getHelpText() {
        return "Sends a one-time verification code to the user's email address after password login.";
    }

    @Override
    public List<ProviderConfigProperty> getConfigProperties() {
        return CONFIG_PROPERTIES;
    }

    @Override
    public Authenticator create(KeycloakSession session) {
        return SINGLETON;
    }

    @Override
    public void init(Config.Scope config) {
    }

    @Override
    public void postInit(KeycloakSessionFactory factory) {
    }

    @Override
    public void close() {
    }
}
