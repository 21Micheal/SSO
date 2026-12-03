document.addEventListener("DOMContentLoaded", function () {
  // Password show/hide toggle with inline SVG swap
  document.querySelectorAll("[data-flx-password-toggle]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var targetId = btn.getAttribute("aria-controls");
      var input = targetId ? document.getElementById(targetId) : null;
      if (!input) return;
      var eyeOpen = btn.querySelector("[data-eye-open]");
      var eyeClosed = btn.querySelector("[data-eye-closed]");
      if (input.type === "password") {
        input.type = "text";
        btn.setAttribute("aria-label", btn.dataset.labelHide || "Hide password");
        if (eyeOpen) eyeOpen.setAttribute("hidden", "");
        if (eyeClosed) eyeClosed.removeAttribute("hidden");
      } else {
        input.type = "password";
        btn.setAttribute("aria-label", btn.dataset.labelShow || "Show password");
        if (eyeOpen) eyeOpen.removeAttribute("hidden");
        if (eyeClosed) eyeClosed.setAttribute("hidden", "");
      }
    });
  });

  // "Need help signing in?" toggle
  var helpToggle = document.getElementById("flx-help-toggle");
  var helpBox = document.getElementById("flx-help-box");
  if (helpToggle && helpBox) {
    helpToggle.addEventListener("click", function () {
      var isHidden = helpBox.hasAttribute("hidden");
      if (isHidden) {
        helpBox.removeAttribute("hidden");
        helpToggle.setAttribute("aria-expanded", "true");
      } else {
        helpBox.setAttribute("hidden", "");
        helpToggle.setAttribute("aria-expanded", "false");
      }
    });
  }

  // Disable primary submit button on form submit to prevent double submit
  var loginForm = document.getElementById("kc-form-login");
  if (loginForm) {
    loginForm.addEventListener("submit", function () {
      var btn = document.getElementById("kc-login");
      if (btn) btn.disabled = true;
    });
  }
});
