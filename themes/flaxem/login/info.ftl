<#import "template.ftl" as layout>
<@layout.registrationLayout displayMessage=false; section>
    <#if section = "header">
        <#if messageHeader??>
            ${kcSanitize(msg("${messageHeader}"))?no_esc}
        <#else>
            ${kcSanitize(message.summary)?no_esc}
        </#if>
    <#elseif section = "form">
        <div id="kc-info-message">
            <p class="flx-instruction">
                ${kcSanitize(message.summary)?no_esc}<#if requiredActions??><#list requiredActions>: <b><#items as reqActionItem>${kcSanitize(msg("requiredAction.${reqActionItem}"))?no_esc}<#sep>, </#items></b></#list></#if>
            </p>
            <#if !(skipLink??)>
                <div class="flx-actions">
                    <#if pageRedirectUri?has_content>
                        <a href="${pageRedirectUri}" class="flx-btn-primary">${kcSanitize(msg("backToApplication"))?no_esc}</a>
                    <#elseif actionUri?has_content>
                        <a href="${actionUri}" class="flx-btn-primary">${kcSanitize(msg("proceedWithAction"))?no_esc}</a>
                    <#elseif (client.baseUrl)?has_content>
                        <a href="${client.baseUrl}" class="flx-btn-secondary">${kcSanitize(msg("backToApplication"))?no_esc}</a>
                    </#if>
                </div>
            </#if>
        </div>
    </#if>
</@layout.registrationLayout>
