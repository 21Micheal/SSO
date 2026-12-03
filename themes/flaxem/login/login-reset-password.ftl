<#import "template.ftl" as layout>
<#import "field.ftl" as field>
<#import "buttons.ftl" as buttons>
<@layout.registrationLayout
    displayInfo=true
    displayMessage=!messagesPerField.existsError('username')
    subtitle="Enter your email address or username and we will send instructions to reset your password.";
    section>

    <#if section = "header">
        ${msg("emailForgotTitle")}
    <#elseif section = "form">
        <form id="kc-reset-password-form" class="flx-form" action="${url.loginAction}" method="post">
            <#assign label>
                <#if !realm.loginWithEmailAllowed>${msg("username")}<#elseif !realm.registrationEmailAsUsername>${msg("usernameOrEmail")}<#else>${msg("email")}</#if>
            </#assign>
            <@field.input name="username" label=label value=auth.attemptedUsername!'' autofocus=true autocomplete="username" />

            <@buttons.actionGroup>
                <@buttons.button id="kc-form-buttons" label="doSubmit" class=["kcButtonPrimaryClass"] />
                <@buttons.buttonLink href=url.loginUrl label="backToLogin" class=["kcButtonSecondaryClass"] />
            </@buttons.actionGroup>
        </form>
    <#elseif section = "info">
        <#if realm.duplicateEmailsAllowed>
            ${msg("emailInstructionUsername")}
        <#else>
            ${msg("emailInstruction")}
        </#if>
    </#if>
</@layout.registrationLayout>
