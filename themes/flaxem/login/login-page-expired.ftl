<#import "template.ftl" as layout>
<@layout.registrationLayout subtitle="Your sign-in session timed out or has already been completed."; section>
    <#if section = "header">
        ${msg("pageExpiredTitle")}
    <#elseif section = "form">
        <div class="flx-actions">
            <a id="loginRestartLink" href="${url.loginRestartFlowUrl}" class="flx-btn-primary">
                Restart sign in
            </a>
            <a id="loginContinueLink" href="${url.loginAction}" class="flx-btn-secondary">
                Continue current login
            </a>
        </div>
    </#if>
</@layout.registrationLayout>
