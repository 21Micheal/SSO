<#macro actionGroup>
<div class="flx-actions">
    <#nested>
</div>
</#macro>

<#macro button label id="" name="" class=["kcButtonPrimaryClass"] withLoginIcon=false>
<button class="<#list class as c>${properties[c]!c} </#list>"<#if name?has_content> name="${name}"</#if><#if id?has_content> id="${id}"</#if> type="submit">
    <#if withLoginIcon>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <path d="M14 4h4a2 2 0 012 2v12a2 2 0 01-2 2h-4" />
            <path d="M10 8l4 4-4 4M14 12H4" />
        </svg>
    </#if>
    <span>${msg(label)}</span>
</button>
</#macro>

<#macro buttonLink href label id="" class=["kcButtonSecondaryClass"]>
<a<#if id?has_content> id="${id}"</#if> href="${href}" class="<#list class as c>${properties[c]!c} </#list>">${kcSanitize(msg(label))?no_esc}</a>
</#macro>

<#macro loginButton>
<@actionGroup>
    <@button id="kc-login" name="login" label="doLogIn" class=["kcButtonPrimaryClass"] withLoginIcon=true />
</@actionGroup>
</#macro>
