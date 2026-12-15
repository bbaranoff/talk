/* bbaranoff.github.io — comportements du site (sans dépendance). */
(function () {
  "use strict";

  var baseurl = (window.site && window.site.baseurl) || "";
  var prose = document.querySelector(".prose");

  /* Menu mobile ----------------------------------------------------------- */
  function initMenu() {
    var toggle = document.getElementById("nav-toggle");
    var backdrop = document.getElementById("backdrop");
    if (!toggle || !backdrop) return;

    function setOpen(open) {
      document.body.classList.toggle("nav-open", open);
      toggle.setAttribute("aria-expanded", String(open));
      backdrop.hidden = !open;
    }

    toggle.addEventListener("click", function () {
      setOpen(!document.body.classList.contains("nav-open"));
    });
    backdrop.addEventListener("click", function () { setOpen(false); });
    document.addEventListener("keydown", function (event) {
      if (event.key === "Escape") setOpen(false);
    });
    document.getElementById("sidebar").addEventListener("click", function (event) {
      if (event.target.closest("a")) setOpen(false);
    });
  }

  /* Titres : ancre cliquable --------------------------------------------- */
  function initHeadingAnchors() {
    if (!prose || document.body.classList.contains("is-home")) return;
    prose.querySelectorAll("h2[id], h3[id], h4[id]").forEach(function (heading) {
      var anchor = document.createElement("a");
      anchor.className = "heading-anchor";
      anchor.href = "#" + heading.id;
      anchor.textContent = "#";
      anchor.setAttribute("aria-label", "Lien vers cette section");
      heading.appendChild(anchor);
    });
  }

  /* Sommaire de la page sous le lien actif du menu ------------------------ */
  function initToc() {
    var current = document.querySelector('.nav a[aria-current="page"]');
    if (!current) return;
    current.scrollIntoView({ block: "nearest" });
    if (!prose || document.body.classList.contains("is-home")) return;

    var headings = Array.prototype.slice.call(prose.querySelectorAll("h2[id], h3[id]"));
    if (headings.length < 2) return;

    var list = document.createElement("ul");
    list.className = "nav-toc";
    var links = {};
    headings.forEach(function (heading) {
      var item = document.createElement("li");
      if (heading.tagName === "H3") item.className = "is-sub";
      var link = document.createElement("a");
      link.href = "#" + heading.id;
      link.textContent = heading.textContent.trim();
      item.appendChild(link);
      list.appendChild(item);
      links[heading.id] = link;
    });
    current.parentNode.appendChild(list);

    if (!("IntersectionObserver" in window)) return;
    var active = null;
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        if (active) active.classList.remove("is-active");
        active = links[entry.target.id];
        active.classList.add("is-active");
      });
    }, { rootMargin: "0px 0px -75% 0px" });
    headings.forEach(function (heading) { observer.observe(heading); });
  }

  /* Blocs de code : étiquette du langage ---------------------------------- */
  function initCodeLabels() {
    document.querySelectorAll("div.highlighter-rouge").forEach(function (block) {
      var match = block.className.match(/language-([\w+-]+)/);
      if (match && match[1] !== "plaintext") block.setAttribute("data-lang", match[1]);
    });
  }

  /* Tableaux « clé / valeur » (| | |) : pas de ligne d'en-tête vide -------- */
  function initTables() {
    document.querySelectorAll(".prose thead").forEach(function (head) {
      if (!head.textContent.trim()) head.hidden = true;
    });
  }

  /* Liens externes : nouvel onglet ---------------------------------------- */
  function initExternalLinks() {
    document.querySelectorAll("a[href^='http']").forEach(function (link) {
      if (link.host === location.host) return;
      link.target = "_blank";
      link.rel = "noopener noreferrer";
    });
  }

  /* Recherche (page /search.html) ----------------------------------------- */
  function initSearch() {
    var results = document.getElementById("search-results");
    if (!results) return;
    var summary = document.getElementById("search-summary");
    var query = (new URLSearchParams(location.search).get("q") || "").trim();
    document.querySelectorAll("input[name='q']").forEach(function (input) { input.value = query; });
    if (!query) return;

    function normalize(text) {
      return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    }

    function excerpt(text, index, length) {
      var start = Math.max(0, index - 90);
      var end = Math.min(text.length, index + length + 130);
      var node = document.createElement("p");
      node.append(
        (start > 0 ? "… " : "") + text.slice(start, index),
        Object.assign(document.createElement("mark"), { textContent: text.slice(index, index + length) }),
        text.slice(index + length, end) + (end < text.length ? " …" : "")
      );
      return node;
    }

    summary.textContent = "Recherche en cours…";
    fetch(baseurl + "/search.json")
      .then(function (response) { return response.json(); })
      .then(function (pages) {
        var needle = normalize(query);
        var found = 0;
        pages.forEach(function (page) {
          var inTitle = normalize(page.title || "").indexOf(needle);
          // normalize() conserve la longueur pour les caractères précomposés courants,
          // l'index trouvé reste donc valable dans le texte d'origine.
          var inText = normalize(page.text || "").indexOf(needle);
          if (inTitle === -1 && inText === -1) return;
          found += 1;
          var item = document.createElement("li");
          var link = document.createElement("a");
          link.href = page.url;
          link.textContent = page.title || page.url;
          item.appendChild(link);
          if (inText !== -1) item.appendChild(excerpt(page.text, inText, query.length));
          results.appendChild(item);
        });
        summary.textContent = found
          ? found + (found > 1 ? " pages trouvées" : " page trouvée") + " pour « " + query + " »."
          : "Aucun résultat pour « " + query + " ».";
      })
      .catch(function () {
        summary.textContent = "La recherche est indisponible pour le moment.";
      });
  }

  /* L'ancien thème installait un service worker : on le retire. ------------ */
  function removeLegacyServiceWorker() {
    if (!("serviceWorker" in navigator)) return;
    navigator.serviceWorker.getRegistrations()
      .then(function (registrations) {
        registrations.forEach(function (registration) { registration.unregister(); });
      })
      .catch(function () {});
  }

  initMenu();
  initToc(); // avant les ancres, pour lire le texte brut des titres
  initHeadingAnchors();
  initCodeLabels();
  initTables();
  initExternalLinks();
  initSearch();
  removeLegacyServiceWorker();
})();
