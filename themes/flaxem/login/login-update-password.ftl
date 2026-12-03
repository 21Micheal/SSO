<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<@layout.registrationLayout
    displayMessage=!messagesPerField.existsError('password','password-confirm')
    subtitle="Choose a new password for your account.";
    section>

    <#if section = "header">
        ${msg("updatePasswordTitle")}
    <#elseif section = "form">
        <form id="kc-passwd-update-form" class="flx-form" action="${url.loginAction}" method="post" novalidate="novalidate">
            <@field.password name="password-new" label=msg("passwordNew") fieldName="password" autocomplete="new-password" autofocus=true />
            <@field.password name="password-confirm" label=msg("passwordConfirm") autocomplete="new-password" />

            <@field.checkbox name="logout-sessions" label=msg("logoutOtherSessions") value=true />

            <@buttons.actionGroup>
                <@buttons.button label="doSubmit" class=["kcButtonPrimaryClass"] />
                <#if isAppInitiatedAction??>
                    <button type="submit" name="cancel-aia" value="true" class="flx-btn-secondary" formnovalidate>${msg("doCancel")}</button>
                </#if>
            </@buttons.actionGroup>
        </form>
    </#if>
</@layout.registrationLayout>
