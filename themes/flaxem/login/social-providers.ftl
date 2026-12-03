<#macro show social>
<div id="kc-social-providers" class="flx-social-wrap">
    <ul class="flx-social-list">
        <#list social.providers as p>
            <li class="flx-social-item">
                <a id="social-${p.alias}" class="flx-btn-secondary" href="${p.loginUrl}">
                    <#if p.alias == "microsoft">
                        <span class="flx-ms-grid" aria-hidden="true">
                            <i style="background:#f35325"></i>
                            <i style="background:#81bc06"></i>
                            <i style="background:#05a6f0"></i>
                            <i style="background:#ffba08"></i>
                        </span>
                        <span>Continue with Microsoft</span>
                    <#else>
                        <span>Continue with ${p.displayName!p.alias}</span>
                    </#if>
                </a>
            </li>
        </#list>
    </ul>
</div>
</#macro>
