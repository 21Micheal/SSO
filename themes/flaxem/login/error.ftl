<#import "template.ftl" as layout>
<@layout.registrationLayout displayMessage=false subtitle="We could not complete that request."; section>
    <#if section = "header">
        ${kcSanitize(msg("errorTitle"))?no_esc}
    <#elseif section = "form">
        <div id="kc-error-message">
            <div role="alert" class="flx-alert flx-alert-error">
                <span class="flx-alert-icon" aria-hidden="true">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <circle cx="12" cy="12" r="9" />
                        <path d="M12 7.5v5.5M12 16.5h.01" />
                    </svg>
                </span>
                <span>${kcSanitize(message.summary)?no_esc}</span>
            </div>
            <#if !(skipLink??) && client?? && client.baseUrl?has_content>
                <div class="flx-actions">
                    <a id="backToApplication" href="${client.baseUrl}" class="flx-btn-secondary">
                        ${kcSanitize(msg("backToApplication"))?no_esc}
                    </a>
                </div>
            </#if>
        </div>
    </#if>
</@layout.registrationLayout>
