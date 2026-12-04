<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<#assign updateAccount = "">
<#if user?? && user.email?has_content>
    <#assign updateAccount = user.email>
<#elseif user?? && user.username?has_content>
    <#assign updateAccount = user.username>
<#elseif auth?has_content && auth.attemptedUsername?has_content>
    <#assign updateAccount = auth.attemptedUsername>
</#if>
<#if updateAccount?has_content>
    <#assign updateSubtitle = "Choose a new password for " + updateAccount + ".">
<#else>
    <#assign updateSubtitle = "Choose a new password for your account.">
</#if>
<@layout.registrationLayout
    displayMessage=!messagesPerField.existsError('password','password-confirm')
    subtitle=updateSubtitle;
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
