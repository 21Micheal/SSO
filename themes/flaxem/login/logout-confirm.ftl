<#import "template.ftl" as layout>
<@layout.registrationLayout subtitle="Confirm that you want to sign out of your session."; section>
    <#if section = "header">
        ${msg("logoutConfirmTitle")}
    <#elseif section = "form">
        <div id="kc-logout-confirm">
            <p class="flx-instruction">${msg("logoutConfirmHeader")}</p>
            <form action="${url.logoutConfirmAction}" onsubmit="confirmLogout.disabled = true; return true;" method="POST">
                <input type="hidden" name="session_code" value="${logoutConfirm.code}" />
                <div class="flx-actions">
                    <button class="flx-btn-primary" name="confirmLogout" id="kc-logout" type="submit">
                        ${msg("doLogout")}
                    </button>
                    <#if !logoutConfirm.skipLink && (client.baseUrl)?has_content>
                        <a href="${client.baseUrl}" class="flx-btn-secondary">${kcSanitize(msg("backToApplication"))?no_esc}</a>
                    </#if>
                </div>
            </form>
        </div>
    </#if>
</@layout.registrationLayout>
