<#macro group name label error="" required=false rightLinkHref="" rightLinkLabel="">
<div class="flx-field">
    <#if rightLinkHref?has_content>
        <div class="flx-label-row">
            <label for="${name}" class="flx-label">
                ${label}<#if required><span aria-hidden="true" style="color:#e3192a"> *</span></#if>
            </label>
            <a href="${rightLinkHref}" class="flx-link">${rightLinkLabel}</a>
        </div>
    <#else>
        <label for="${name}" class="flx-label">
            ${label}<#if required><span aria-hidden="true" style="color:#e3192a"> *</span></#if>
        </label>
    </#if>

    <#nested>

    <div id="input-error-client-${name}"></div>
    <#if error?has_content>
        <div id="input-error-${name}" class="flx-field-error" aria-live="polite">
            ${error}
        </div>
    </#if>
</div>
</#macro>

<#macro input name label value="" required=false autocomplete="off" fieldName=name autofocus=false placeholder="">
    <#assign error=kcSanitize(messagesPerField.get(fieldName))?no_esc>
    <@group name=name label=label error=error required=required>
        <input
            id="${name}"
            name="${name}"
            value="${value}"
            type="text"
            class="flx-input<#if error?has_content> flx-input-error</#if>"
            autocomplete="${autocomplete}"
            <#if placeholder?has_content>placeholder="${placeholder}"</#if>
            <#if autofocus>autofocus</#if>
            <#if error?has_content>aria-invalid="true"</#if>
        />
    </@group>
</#macro>

<#macro password name label value="" required=false forgotPassword=false fieldName=name autocomplete="off" autofocus=false>
    <#assign error=kcSanitize(messagesPerField.get(fieldName))?no_esc>
    <#assign linkHref=forgotPassword?then(url.loginResetCredentialsUrl, "")>
    <#assign linkText=forgotPassword?then(msg("doForgotPassword"), "")>
    <@group name=name label=label error=error required=required rightLinkHref=linkHref rightLinkLabel=linkText>
        <div class="flx-input-wrap">
            <input
                id="${name}"
                name="${name}"
                value="${value}"
                type="password"
                class="flx-input flx-input-password<#if error?has_content> flx-input-error</#if>"
                autocomplete="${autocomplete}"
                <#if autofocus>autofocus</#if>
                <#if error?has_content>aria-invalid="true"</#if>
            />
            <button
                type="button"
                class="flx-password-toggle"
                aria-label="${msg('showPassword')}"
                aria-controls="${name}"
                data-flx-password-toggle
                data-label-show="${msg('showPassword')}"
                data-label-hide="${msg('hidePassword')}"
            >
                <svg data-eye-open width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z" />
                    <circle cx="12" cy="12" r="3" />
                </svg>
                <svg data-eye-closed hidden width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M9.88 9.88a3 3 0 1 0 4.24 4.24" />
                    <path d="M10.73 5.08A10.43 10.43 0 0 1 12 5c6.5 0 10 7 10 7a13.16 13.16 0 0 1-1.67 2.68" />
                    <path d="M6.61 6.61A13.526 13.526 0 0 0 2 12s3.5 7 10 7a9.74 9.74 0 0 0 5.39-1.61" />
                    <line x1="2" x2="22" y1="2" y2="22" />
                </svg>
            </button>
        </div>
    </@group>
</#macro>

<#macro checkbox name label value=false required=false>
    <div class="flx-checkbox-row">
        <label for="${name}" class="flx-checkbox">
            <input type="checkbox" id="${name}" name="${name}" <#if value>checked</#if> />
            <span>${label}<#if required><span aria-hidden="true" style="color:#e3192a"> *</span></#if></span>
        </label>
    </div>
</#macro>
