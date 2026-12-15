/* bbaranoff.github.io — consentement aux traceurs (RGPD / recommandations CNIL).
 *
 * Principes :
 *  - rien n'est chargé chez un tiers déposant des traceurs avant un choix explicite ;
 *  - « Tout refuser » et « Tout accepter » sont au même niveau ;
 *  - le choix est conservé 6 mois (stockage local, exempté de consentement),
 *    puis redemandé ; il est modifiable à tout moment (« Gestion des cookies ») ;
 *  - le retrait du consentement supprime les cookies déposés ;
 *  - le signal Global Privacy Control vaut refus par défaut.
 */
(function () {
  "use strict";

  var STORAGE_KEY = "consent";
  var POLICY_VERSION = 1; // à incrémenter si les finalités changent : le choix est redemandé
  var MAX_AGE_MS = 182 * 24 * 60 * 60 * 1000; // 6 mois
  var GA_COOKIE_MAX_AGE = 13 * 30 * 24 * 60 * 60; // 13 mois, en secondes
  var PURPOSES = ["analytics", "video"];

  var config = window.site || {};
  var banner = document.getElementById("consent");
  if (!banner) return;
  var options = document.getElementById("consent-options");
  var analyticsLoaded = false;

  /* Stockage du choix ------------------------------------------------------ */
  function readChoice() {
    try {
      var stored = JSON.parse(localStorage.getItem(STORAGE_KEY));
      if (!stored || stored.version !== POLICY_VERSION) return null;
      if (Date.now() - new Date(stored.date).getTime() > MAX_AGE_MS) return null;
      return stored;
    } catch (error) {
      return null;
    }
  }

  function writeChoice(choice) {
    choice.version = POLICY_VERSION;
    choice.date = new Date().toISOString();
    try { localStorage.setItem(STORAGE_KEY, JSON.stringify(choice)); } catch (error) { /* navigation privée */ }
    return choice;
  }

  /* Mesure d'audience ------------------------------------------------------ */
  function loadAnalytics() {
    var id = config.analyticsId;
    if (!id || analyticsLoaded) return;
    analyticsLoaded = true;
    window["ga-disable-" + id] = false;
    window.dataLayer = window.dataLayer || [];
    window.gtag = function () { window.dataLayer.push(arguments); };
    window.gtag("consent", "default", {
      analytics_storage: "granted",
      ad_storage: "denied",
      ad_user_data: "denied",
      ad_personalization: "denied"
    });
    window.gtag("js", new Date());
    window.gtag("config", id, {
      cookie_expires: GA_COOKIE_MAX_AGE,
      cookie_flags: "SameSite=Lax;Secure",
      allow_google_signals: false,
      allow_ad_personalization_signals: false
    });
    var script = document.createElement("script");
    script.async = true;
    script.src = "https://www.googletagmanager.com/gtag/js?id=" + encodeURIComponent(id);
    document.head.appendChild(script);
  }

  function removeAnalytics() {
    var id = config.analyticsId;
    if (id) window["ga-disable-" + id] = true;
    document.cookie.split(";").forEach(function (cookie) {
      var name = cookie.split("=")[0].trim();
      if (name !== "_ga" && name.indexOf("_ga_") !== 0 && name !== "_gid" && name !== "_gat") return;
      var expired = name + "=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/";
      document.cookie = expired;
      document.cookie = expired + "; domain=" + location.hostname;
      document.cookie = expired + "; domain=." + location.hostname;
    });
  }

  /* Vidéos : l'iframe n'a pas de src tant que la lecture n'est pas demandée -- */
  function loadVideo(frame) {
    frame.src = frame.getAttribute("data-consent-src");
    frame.removeAttribute("data-consent-src");
    var placeholder = frame.previousElementSibling;
    if (placeholder && placeholder.classList.contains("video-consent")) placeholder.remove();
  }

  function pendingVideos() {
    return Array.prototype.slice.call(document.querySelectorAll("iframe[data-consent-src]"));
  }

  function addVideoPlaceholders() {
    pendingVideos().forEach(function (frame) {
      var box = document.createElement("div");
      box.className = "video-consent";

      var title = document.createElement("p");
      title.className = "video-consent-title";
      title.textContent = frame.title || "Vidéo";

      var play = document.createElement("button");
      play.type = "button";
      play.className = "btn";
      play.textContent = "▶ Lire la vidéo";
      play.addEventListener("click", function () { loadVideo(frame); });

      var always = document.createElement("button");
      always.type = "button";
      always.className = "consent-link";
      always.textContent = "Toujours autoriser YouTube";
      always.addEventListener("click", function () {
        var choice = readChoice() || { analytics: false, video: false };
        choice.video = true;
        apply(writeChoice(choice));
      });

      var note = document.createElement("p");
      note.className = "video-consent-note";
      var id = (frame.getAttribute("data-consent-src").match(/embed\/([\w-]+)/) || [])[1];
      var link = document.createElement("a");
      link.href = "https://www.youtube.com/watch?v=" + id;
      link.textContent = "l'ouvrir sur YouTube";
      note.append("La lecture charge le lecteur YouTube, qui peut déposer des cookies. Vous pouvez aussi ", link, ".");

      var actions = document.createElement("div");
      actions.className = "video-consent-actions";
      actions.append(play, always);
      box.append(title, actions, note);
      frame.parentNode.insertBefore(box, frame);
    });
  }

  /* Application d'un choix -------------------------------------------------- */
  function apply(choice) {
    if (choice.analytics) loadAnalytics(); else removeAnalytics();
    if (choice.video) pendingVideos().forEach(loadVideo);
  }

  /* Bandeau ---------------------------------------------------------------- */
  function button(action) {
    return banner.querySelector('[data-consent-action="' + action + '"]');
  }

  function showBanner(customize) {
    var current = readChoice() || {};
    PURPOSES.forEach(function (purpose) {
      var box = options.elements[purpose];
      if (box) box.checked = Boolean(current[purpose]);
    });
    options.hidden = !customize;
    button("save").hidden = !customize;
    button("customize").hidden = customize;
    banner.hidden = false;
    if (customize) banner.querySelector("input:not([disabled])").focus();
  }

  function decide(values) {
    var previous = readChoice();
    var choice = writeChoice(values);
    banner.hidden = true;
    apply(choice);
    // Retrait d'un consentement déjà utilisé : on repart d'une page sans service tiers.
    var withdrawn = previous && ((previous.video && !choice.video) || (previous.analytics && !choice.analytics && analyticsLoaded));
    if (withdrawn) location.reload();
  }

  banner.addEventListener("click", function (event) {
    var action = event.target.getAttribute("data-consent-action");
    if (action === "accept") decide({ analytics: true, video: true });
    if (action === "refuse") decide({ analytics: false, video: false });
    if (action === "customize") showBanner(true);
    if (action === "save") {
      decide({
        analytics: Boolean(options.elements.analytics && options.elements.analytics.checked),
        video: Boolean(options.elements.video && options.elements.video.checked)
      });
    }
  });

  document.addEventListener("click", function (event) {
    if (event.target.closest("[data-consent-open]")) showBanner(true);
  });

  /* Démarrage --------------------------------------------------------------- */
  // L'ancien bandeau stockait son choix dans un cookie : on le supprime et on redemande.
  document.cookie = "cookie-notice-option=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/";

  addVideoPlaceholders();
  var choice = readChoice();
  if (choice) {
    apply(choice);
  } else if (!navigator.globalPrivacyControl) {
    showBanner(false);
  }
})();
