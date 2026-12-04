<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<@layout.registrationLayout
    displayMessage=true
    subtitle="We sent a ${otpLength!6}-digit verification code to ${maskedEmail!'your email address'}."
    showHelp=true;
    section>

    <#if section = "header">
        ${msg("emailOtpTitle")}
    <#elseif section = "form">
        <form id="kc-email-otp-form" class="flx-form" action="${url.loginAction}" method="post">
            <@field.group name="emailOtp" label=msg("emailOtpLabel")>
                <input
                    id="emailOtp"
                    name="emailOtp"
                    type="text"
                    inputmode="numeric"
                    pattern="[0-9]*"
                    maxlength="${otpLength!6}"
                    autocomplete="one-time-code"
                    class="flx-input flx-otp-input"
                    placeholder="000000"
                    autofocus
                />
            </@field.group>

            <@buttons.actionGroup>
                <@buttons.button id="kc-login" name="verify" label="emailOtpVerify" class=["kcButtonPrimaryClass"] withLoginIcon=true />
                <button
                    type="submit"
                    id="kc-resend-otp"
                    name="resend"
                    value="true"
                    formnovalidate
                    class="flx-btn-secondary"
                >
                    ${msg("emailOtpResend")}
                </button>
            </@buttons.actionGroup>
        </form>
    </#if>
</@layout.registrationLayout>
