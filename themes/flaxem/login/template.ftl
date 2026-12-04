<#macro registrationLayout bodyClass="" displayInfo=false displayMessage=true displayRequiredFields=false subtitle="" showHelp=false>
<!DOCTYPE html>
<html<#if realm.internationalizationEnabled> lang="${locale.currentLanguageTag}" dir="${(locale.rtl)?then('rtl','ltr')}"</#if>>
<head>
    <meta charset="utf-8" />
    <meta http-equiv="Content-Type" content="text/html; charset=UTF-8" />
    <meta name="robots" content="noindex, nofollow" />
    <#if properties.meta?has_content>
        <#list properties.meta?split(' ') as meta>
            <meta name="${meta?split('==')[0]}" content="${meta?split('==')[1]}" />
        </#list>
    </#if>
    <title>${msg("loginTitle",(realm.displayName!''))}</title>
    <link rel="icon" type="image/svg+xml" href="${url.resourcesPath}/img/favicon.svg" />
    <#if properties.styles?has_content>
        <#list properties.styles?split(' ') as style>
            <link href="${url.resourcesPath}/${style}" rel="stylesheet" />
        </#list>
    </#if>
    <#if properties.scripts?has_content>
        <#list properties.scripts?split(' ') as script>
            <script src="${url.resourcesPath}/${script}" defer></script>
        </#list>
    </#if>
    <#if scripts??>
        <#list scripts as script>
            <script src="${script}" type="text/javascript"></script>
        </#list>
    </#if>
    <script type="module">
        import { startSessionPolling } from "${url.resourcesPath}/js/authChecker.js";
        startSessionPolling("${url.ssoLoginInOtherTabsUrl?no_esc}");
    </script>
</head>
<body>
<div class="flx-viewport">
    <main class="flx-card">
        <#-- ── Sign-in panel (left) ─────────────────────────────────────── -->
        <section class="flx-signin">
            <header class="flx-brand">
                <img
                    src="${url.resourcesPath}/img/fse-logo.png"
                    alt="FSE — Flaxem System Enterprises Ltd"
                    class="flx-brand-logo"
                />
                <div class="flx-brand-divider" aria-hidden="true"></div>
                <div>
                    <div class="flx-brand-title">FSE Financial Hub</div>
                    <div class="flx-brand-sub">Flaxem System Enterprises Ltd</div>
                </div>
            </header>

            <h1 class="flx-heading" id="kc-page-title"><#nested "header"></h1>
            <#if subtitle?has_content>
                <p class="flx-subtitle">${subtitle}</p>
            </#if>
            <div class="flx-accent-bar" aria-hidden="true"></div>

            <#-- Always surface the account on password / required-action screens. -->
            <#assign accountLabel = "">
            <#if auth?has_content && auth.attemptedUsername?has_content>
                <#assign accountLabel = auth.attemptedUsername>
            <#elseif user?? && user.email?has_content>
                <#assign accountLabel = user.email>
            <#elseif user?? && user.username?has_content>
                <#assign accountLabel = user.username>
            </#if>
            <#if accountLabel?has_content && !(auth?has_content && auth.showResetCredentials())>
                <div class="flx-attempted-user" role="status" aria-live="polite">
                    <div class="flx-attempted-user-meta">
                        <span class="flx-attempted-user-label">Account</span>
                        <span id="kc-attempted-username">${accountLabel}</span>
                    </div>
                    <#if auth?has_content && auth.showUsername() && url.loginRestartFlowUrl?has_content>
                        <a id="reset-login" class="flx-reset-user-link" href="${url.loginRestartFlowUrl}" aria-label="${msg('restartLoginTooltip')}">
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                <path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" />
                                <path d="M3 3v5h5" />
                                <path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16" />
                                <path d="M16 16h5v5" />
                            </svg>
                            <span>Switch account</span>
                        </a>
                    </#if>
                </div>
            </#if>

            <#if displayMessage && message?has_content && (message.type != 'warning' || !isAppInitiatedAction??)>
                <div role="alert" class="flx-alert flx-alert-${(message.type == 'error')?then('error', (message.type == 'warning')?then('warning', (message.type == 'success')?then('success', 'info')))}">
                    <span class="flx-alert-icon" aria-hidden="true">
                        <#if message.type == 'success'>
                            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                                <path d="M5 12.5l4.5 4.5L19 7.5" />
                            </svg>
                        <#else>
                            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                                <circle cx="12" cy="12" r="9" />
                                <path d="M12 7.5v5.5M12 16.5h.01" />
                            </svg>
                        </#if>
                    </span>
                    <span>${kcSanitize(message.summary)?no_esc}</span>
                </div>
            </#if>

            <#nested "form">

            <#if auth?has_content && auth.showTryAnotherWayLink()>
                <form id="kc-select-try-another-way-form" action="${url.loginAction}" method="post" novalidate="novalidate" style="margin-top: 10px;">
                    <input type="hidden" name="tryAnotherWay" value="on" />
                    <button type="submit" id="try-another-way" class="flx-btn-secondary">
                        ${kcSanitize(msg("doTryAnotherWay"))?no_esc}
                    </button>
                </form>
            </#if>

            <#nested "socialProviders">

            <#if displayInfo>
                <div id="kc-info" class="flx-info-block">
                    <#nested "info">
                </div>
            </#if>

            <#if showHelp>
                <div class="flx-help-toggle-wrap">
                    <button type="button" id="flx-help-toggle" class="flx-help-toggle" aria-expanded="false" aria-controls="flx-help-box">
                        Need help signing in?
                    </button>
                </div>
                <p id="flx-help-box" class="flx-help-box" hidden>
                    Access is managed by your organization. Enter your corporate email and password,
                    or continue with your Microsoft account. If you have trouble, contact IT support.
                </p>
            </#if>

            <footer class="flx-footer">
                &copy; ${.now?string('yyyy')} Flaxem System Enterprises Ltd. All rights reserved.
            </footer>
        </section>

        <#-- ── Showcase panel (right) ───────────────────────────────────── -->
        <section class="flx-showcase" aria-hidden="true">
            <div class="flx-dots-top"></div>
            <div class="flx-dots-bottom"></div>
            <div class="flx-wave-top"></div>
            <div class="flx-wave-bottom"></div>

            <h2 class="flx-showcase-heading">
                Effortlessly manage your finances and <span>operations</span>.
            </h2>
            <p class="flx-showcase-sub">
                A powerful, secure and easy-to-use financial systems hub for a more productive workplace.
            </p>
            <ul class="flx-features">
                <#list ["Streamlined Operations", "Real-Time Insights", "Enhanced Productivity"] as feature>
                    <li>
                        <span class="flx-feature-check">
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">
                                <path d="M5 12.5l4.5 4.5L19 7.5" />
                            </svg>
                        </span>
                        ${feature}
                    </li>
                </#list>
            </ul>

            <div class="flx-mockup">
                <div class="flx-mock-main">
                    <div class="flx-mock-rail">
                        <img src="${url.resourcesPath}/img/fse-logo.png" alt="" />
                        <i class="flx-mock-rail-dot"></i>
                        <i class="flx-mock-rail-dot"></i>
                        <i class="flx-mock-rail-dot"></i>
                        <i class="flx-mock-rail-dot"></i>
                    </div>
                    <div class="flx-mock-body">
                        <div class="flx-mock-title">FSE Financial Hub</div>
                        <div class="flx-mock-kpis">
                            <div class="flx-mock-kpi flx-mock-kpi-blue">
                                <small>Requisitions</small>
                                <b>2,540</b>
                            </div>
                            <div class="flx-mock-kpi flx-mock-kpi-purple">
                                <small>Active Staff</small>
                                <b>1,280</b>
                            </div>
                            <div class="flx-mock-kpi flx-mock-kpi-green">
                                <small>Departments</small>
                                <b>24</b>
                            </div>
                        </div>
                        <div class="flx-mock-chart-box">
                            <small>Operations Overview</small>
                            <svg viewBox="0 0 300 90" preserveAspectRatio="none" class="flx-mock-chart-svg">
                                <defs>
                                    <linearGradient id="flx-area" x1="0" y1="0" x2="0" y2="1">
                                        <stop offset="0" stop-color="#1a84c7" stop-opacity=".25" />
                                        <stop offset="1" stop-color="#1a84c7" stop-opacity="0" />
                                    </linearGradient>
                                </defs>
                                <path d="M0 78 L40 62 L75 66 L110 44 L150 56 L185 30 L220 40 L255 18 L300 6 L300 90 L0 90Z" fill="url(#flx-area)" />
                                <polyline points="0,78 40,62 75,66 110,44 150,56 185,30 220,40 255,18 300,6" fill="none" stroke="#1a84c7" stroke-width="2.5" />
                            </svg>
                            <div class="flx-mock-months">
                                <span>Jan</span><span>Feb</span><span>Mar</span><span>Apr</span><span>May</span><span>Jun</span>
                            </div>
                        </div>
                    </div>
                </div>

                <div class="flx-mock-activity">
                    <div class="flx-mock-activity-head">
                        <b>System Activity</b>
                        <span>View All &rarr;</span>
                    </div>
                    <div class="flx-mock-activity-row">
                        <i style="background:#7c5cff"></i>
                        <span>New Requisition Submitted</span>
                        <small>2m ago</small>
                    </div>
                    <div class="flx-mock-activity-row">
                        <i style="background:#e3192a"></i>
                        <span>Approval Completed</span>
                        <small>5m ago</small>
                    </div>
                    <div class="flx-mock-activity-row">
                        <i style="background:#16b47a"></i>
                        <span>Stock Issued</span>
                        <small>10m ago</small>
                    </div>
                    <div class="flx-mock-activity-row">
                        <i style="background:#16b47a"></i>
                        <span>Report Generated</span>
                        <small>15m ago</small>
                    </div>
                </div>

                <div class="flx-mock-uptime">
                    <svg viewBox="0 0 64 64">
                        <circle cx="32" cy="32" r="26" fill="none" stroke="#e6eef7" stroke-width="7" />
                        <circle
                            cx="32"
                            cy="32"
                            r="26"
                            fill="none"
                            stroke="url(#flx-ring)"
                            stroke-width="7"
                            stroke-linecap="round"
                            stroke-dasharray="150.328 163.4"
                            transform="rotate(-90 32 32)"
                        />
                        <defs>
                            <linearGradient id="flx-ring">
                                <stop offset="0" stop-color="#1a84c7" />
                                <stop offset="1" stop-color="#3dd6c6" />
                            </linearGradient>
                        </defs>
                        <text x="32" y="37" text-anchor="middle" fill="#0b2545" font-size="13" font-weight="800">92%</text>
                    </svg>
                    <span>System Uptime</span>
                </div>
            </div>
        </section>
    </main>
</div>
</body>
</html>
</#macro>
