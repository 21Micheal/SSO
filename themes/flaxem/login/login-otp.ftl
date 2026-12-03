<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<@layout.registrationLayout
    displayMessage=!messagesPerField.existsError('totp')
    subtitle="Enter the one-time verification code from your authenticator app.";
    section>

    <#if section = "header">
        ${msg("doLogIn")}
    <#elseif section = "form">
        <form id="kc-otp-login-form" class="flx-form" action="${url.loginAction}" method="post">
            <input id="selectedCredentialId" type="hidden" name="selectedCredentialId" value="${otpLogin.selectedCredentialId!''}" />
            <#if otpLogin.userOtpCredentials?size gt 1>
                <div class="flx-auth-list">
                    <#list otpLogin.userOtpCredentials as otpCredential>
                        <button
                            type="button"
                            id="kc-otp-credential-${otpCredential?index}"
                            class="flx-auth-item"
                            onclick="document.getElementById('selectedCredentialId').value='${otpCredential.id}'"
                        >
                            <span>${otpCredential.userLabel}</span>
                        </button>
                    </#list>
                </div>
            </#if>

            <@field.input name="otp" label=msg("loginOtpOneTime") autocomplete="one-time-code" fieldName="totp" autofocus=true />

            <@buttons.loginButton />
        </form>
    </#if>
</@layout.registrationLayout>
