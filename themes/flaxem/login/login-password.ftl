<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<#assign passwordAccount = "">
<#if auth?has_content && auth.attemptedUsername?has_content>
    <#assign passwordAccount = auth.attemptedUsername>
<#elseif user?? && user.email?has_content>
    <#assign passwordAccount = user.email>
</#if>
<#if passwordAccount?has_content>
    <#assign passwordSubtitle = "Enter the password for " + passwordAccount + ".">
<#else>
    <#assign passwordSubtitle = "Enter your password to continue.">
</#if>
<@layout.registrationLayout
    displayMessage=!messagesPerField.existsError('password')
    subtitle=passwordSubtitle;
    section>

    <#if section = "header">
        ${msg("loginAccountTitle")}
    <#elseif section = "form">
        <div id="kc-form">
            <div id="kc-form-wrapper">
                <form id="kc-form-login" class="flx-form" action="${url.loginAction}" method="post">
                    <@field.password
                        name="password"
                        label=msg("password")
                        forgotPassword=realm.resetPasswordAllowed
                        autofocus=true
                        autocomplete="current-password"
                    />
                    <@buttons.loginButton />
                </form>
            </div>
        </div>
    </#if>
</@layout.registrationLayout>
