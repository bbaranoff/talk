/* c3-nav.js - the band at the top of every page of c54x.org (not over the slides): drop-down menus to move
   around the site, the FAQ, sign in / sign up (the web console, /web) and, at the top right, the flag of the
   translation (over the slides: the flag alone). One file for the whole site:
   tools/nav.py puts <script src="/c3-nav.js"> in the pages, so a change of menu is a change of this file only.
   The menus open on hover, on click and with the keyboard (Tab, Enter, Esc); under 1000 px they fold behind « menu ». */
(function () {
  if (document.getElementById('c3-nav')) return;
  // over the slides (/talk): no band, only the flag of the translation, small, at the top right
  var MINI = !!document.querySelector('.reveal');
  var H = 44;
  var MENUS = MINI ? [] : [
    ['le talk', [
      ['/talk/', 'les slides', 'Emulating the baseband, 40C3'],
      ['/about/#demos', 'les démos', 'les enregistrements du banc'],
      ['/about/texte-fr.html', 'le texte du talk', 'en français, slide par slide'],
      ['/about/', 'le dossier CCC', 'le congrès, le projet'],
      ['/about/dossier-ccc.pdf', 'le dossier en PDF', '']]],
    ['le projet', [
      ['/c54x_exe/', 'c54x_exe', "l'émulateur du DSP"],
      ['/qosmo/', 'qosmo', 'le Calypso dans QEMU'],
      ['/videos/', 'les vidéos', 'hébergées ici, sans YouTube'],
      ['/web/', 'la console web', 'le banc GSM en direct'],
      ['/telnet/', 'telnet', 'le VTY de ton mobile']]],
    ['apprendre', [
      ['/cours/', 'cours SDR', 'le SDR Blackbook'],
      ['/cours/2G/gsm-basics.html', 'cours GSM', 'les bases'],
      ['/cours/2G/a51.html', 'cours A5/1', 'le chiffrement 2G'],
      ['/tp/', 'TP', 'le banc GSM sans radio, 4 h'],
      ['/dm/', 'DM', 'casser A5/1 à la main'],
      ['/fight/', 'FIGHT', "l'arène A5/1"]]],
    ['à côté', [
      ['/me/', 'qui suis-je', 'labo, cours, projets'],
      ['/dino/', 'dino', 'le jeu'],
      ['/#intro', "l'intro", 'un terminal, pour de faux']]]
  ];
  // translation: the site is written in French; the flag at the top right sends the page being read through
  // Google Translate (the translate.goog proxy). Nothing of Google is loaded here: it is a plain link, followed
  // only by who clicks it. The pages behind sign in (/web, /telnet's answers) are not translated.
  var LANGS = [['fr', '\uD83C\uDDEB\uD83C\uDDF7', 'Français', 'original'], ['en', '\uD83C\uDDEC\uD83C\uDDE7', 'English'],
    ['de', '\uD83C\uDDE9\uD83C\uDDEA', 'Deutsch'], ['es', '\uD83C\uDDEA\uD83C\uDDF8', 'Español'], ['it', '\uD83C\uDDEE\uD83C\uDDF9', 'Italiano'],
    ['pt', '\uD83C\uDDF5\uD83C\uDDF9', 'Português'], ['nl', '\uD83C\uDDF3\uD83C\uDDF1', 'Nederlands'], ['pl', '\uD83C\uDDF5\uD83C\uDDF1', 'Polski'],
    ['ru', '\uD83C\uDDF7\uD83C\uDDFA', 'Русский'], ['uk', '\uD83C\uDDFA\uD83C\uDDE6', 'Українська'], ['tr', '\uD83C\uDDF9\uD83C\uDDF7', 'Türkçe'],
    ['ar', '\uD83C\uDDF8\uD83C\uDDE6', 'العربية'], ['zh-CN', '\uD83C\uDDE8\uD83C\uDDF3', '中文'], ['ja', '\uD83C\uDDEF\uD83C\uDDF5', '日本語'],
    ['ko', '\uD83C\uDDF0\uD83C\uDDF7', '한국어'], ['hi', '\uD83C\uDDEE\uD83C\uDDF3', 'हिन्दी']];
  var traduit = /\.translate\.goog$/.test(location.hostname);
  var langIci = traduit ? ((location.search.match(/[?&]_x_tr_tl=([^&]+)/) || [])[1] || 'en') : 'fr';
  function versLangue(code) {
    var q = location.search.replace(/[?&]_x_tr_[a-z]+=[^&]*/g, '').replace(/^&/, '?'), chemin = location.pathname;
    if (code === 'fr') return 'https://c54x.org' + chemin + q + location.hash;
    return 'https://c54x-org.translate.goog' + chemin + (q ? q + '&' : '?') + '_x_tr_sl=fr&_x_tr_tl=' + code + '&_x_tr_hl=' + code + location.hash;
  }
  var css = '' +
    '#c3-nav{position:fixed;top:0;left:0;right:0;height:' + H + 'px;z-index:950;display:flex;align-items:stretch;box-sizing:border-box;' +
    'background:#001300;color:#ebedf0;border-bottom:2px solid #75b44b;font:700 17px/1 Hack,"DejaVu Sans Mono",monospace;text-align:left;letter-spacing:0}' +
    '#c3-nav *{box-sizing:border-box}' +
    '#c3-nav a,#c3-nav button{font:inherit;color:#ebedf0!important;text-decoration:none!important;border:0!important;background:none;cursor:pointer;margin:0;border-radius:0;box-shadow:none;text-transform:none;letter-spacing:0}' +
    '#c3-nav .home{display:flex;align-items:center;padding:0 16px;font:400 30px/1 "Jersey 10",Hack,monospace;color:#75b44b!important;white-space:nowrap}' +
    '#c3-nav .bar{display:flex;align-items:stretch;flex:1;min-width:0}' +
    '#c3-nav .m{position:relative;display:flex}' +
    '#c3-nav .m>button,#c3-nav .bar>a{display:flex;align-items:center;gap:7px;padding:0 12px;height:100%;white-space:nowrap}' +
    '#c3-nav .m>button::after{content:"";border:5px solid transparent;border-top-color:#75b44b;margin-top:5px}' +
    '#c3-nav .m>button:hover,#c3-nav .m.open>button,#c3-nav .bar>a:hover,#c3-nav .bar>a.ici,#c3-nav .m.ici>button{background:#0c2a0c;color:#ffbc40!important}' +
    '#c3-nav .m.ici>button,#c3-nav .bar>a.ici{box-shadow:inset 0 -4px 0 #F28931}' +
    '#c3-nav ul{display:none;position:absolute;top:100%;left:0;min-width:300px;margin:0;padding:6px 0;list-style:none;background:#001300;border:2px solid #75b44b;box-shadow:6px 6px 0 #F28931}' +
    '#c3-nav .m.open>ul{display:block}' +
    '#c3-nav li{margin:0;padding:0;list-style:none}#c3-nav li::before,#c3-nav li::marker{content:none}' +
    '#c3-nav li a{display:block;padding:9px 16px;line-height:1.3;white-space:nowrap}' +
    '#c3-nav li a small{display:block;font-weight:400;font-size:14px;color:#9fc9a8}' +
    '#c3-nav li a:hover,#c3-nav li a:focus,#c3-nav li a.ici{background:#F28931;color:#001300!important;outline:0}' +
    '#c3-nav li a:hover small,#c3-nav li a:focus small,#c3-nav li a.ici small{color:#001300}' +
    '#c3-nav .sp{flex:1}' +
    '#c3-nav .auth{display:flex;align-items:center;gap:8px;padding:0 12px}' +
    '#c3-nav .auth a{padding:7px 11px;border:2px solid #F28931!important;color:#F28931!important;white-space:nowrap}' +
    '#c3-nav .auth a.up{background:#F28931;color:#001300!important}' +
    '#c3-nav .auth a:hover{background:#FAB93E;border-color:#FAB93E!important;color:#001300!important}' +
    '#c3-nav .lang{align-self:stretch}#c3-nav .lang>button{padding:0 12px;height:100%;display:flex;align-items:center;gap:7px}' +
    '#c3-nav .lang .fl{font:400 20px/1 "Noto Color Emoji","Apple Color Emoji","Segoe UI Emoji",sans-serif}' +
    '#c3-nav .lang>ul{left:auto;right:0;min-width:210px;max-height:calc(100vh - ' + (H + 20) + 'px);overflow:auto}' +
    '#c3-nav .lang li a{display:flex;align-items:center;gap:10px}#c3-nav .lang li a small{display:inline;margin-left:auto}' +
    '#c3-nav .burger{display:none;align-items:center;padding:0 14px;margin-left:auto}' +
    '#c3-nav :focus-visible{outline:2px solid #ffbc40;outline-offset:-3px}' +
    (MINI ? '#c3-nav.mini{left:auto;right:10px;top:10px;height:34px;border:2px solid #75b44b;font-size:13px;opacity:.8}#c3-nav.mini:hover,#c3-nav.mini:focus-within{opacity:1}' +
            '#c3-nav.mini .home,#c3-nav.mini .burger,#c3-nav.mini .bar>a,#c3-nav.mini .sp,#c3-nav.mini .auth{display:none!important}' +
            '#c3-nav.mini .bar{display:flex!important;position:static;border:0;overflow:visible;max-height:none}' +
            '#c3-nav.mini .lang>button{width:auto;height:100%;padding:0 9px}#c3-nav.mini .lang>ul{position:absolute;border:2px solid #75b44b;box-shadow:6px 6px 0 #F28931;padding:6px 0}#c3-nav.mini li a{white-space:nowrap}'
          : 'html{scroll-padding-top:' + (H + 12) + 'px}html body{margin-top:' + H + 'px!important}') +
    /* what the pages already pin to the top of the window goes under the band */
    '.wy-nav-side{top:' + H + 'px!important}' +                                  /* /cours (Read the Docs theme) */
    'body>header.topbar{top:' + H + 'px!important}body>aside.sidebar{top:' + H + 'px!important}' +   /* /me */
    '#c3-cookies{z-index:1000}' +
    '@media(max-width:1000px){' +
      '#c3-nav .burger{display:flex}' +
      '#c3-nav .bar{display:none;position:absolute;top:100%;left:0;right:0;flex-direction:column;max-height:calc(100vh - ' + H + 'px);overflow:auto;background:#001300;border-bottom:2px solid #75b44b}' +
      '#c3-nav.dep .bar{display:flex}' +
      '#c3-nav .m{flex-direction:column}' +
      '#c3-nav .m>button,#c3-nav .bar>a{height:auto;padding:14px 16px;width:100%}' +
      '#c3-nav ul{position:static;border:0;box-shadow:none;padding:0 0 6px 14px;min-width:0}' +
      '#c3-nav li a{white-space:normal}' +
      '#c3-nav .sp{display:none}#c3-nav .auth{padding:12px 16px;flex-wrap:wrap}' +
    '}' +
    '@media print{#c3-nav{display:none!important}html body{margin-top:0!important}}' +
    '.print-pdf #c3-nav{display:none!important}';
  var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);

  function el(tag, cls, txt) { var e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; }
  var ici = location.pathname.replace(/index\.html$/, '');
  if (ici === '/') ici = '/about/';
  function estIci(href) {   // the entry of the page being read; a section entry (/cours/) also holds for its sub-pages
    if (href.indexOf('#') >= 0 || /\.pdf$/.test(href)) return 0;
    if (href === ici) return 2;
    return /\/$/.test(href) && href !== '/about/' && ici.indexOf(href) === 0 ? 1 : 0;
  }
  var nav = el('nav'); nav.id = 'c3-nav'; if (MINI) nav.className = 'mini'; nav.setAttribute('aria-label', 'c54x.org');
  var home = el('a', 'home', 'c54x.org'); home.href = '/'; nav.appendChild(home);
  var burger = el('button', 'burger', 'menu'); burger.type = 'button'; burger.setAttribute('aria-expanded', 'false'); nav.appendChild(burger);
  var bar = el('div', 'bar'); nav.appendChild(bar);
  var menus = [], best = null, bestN = 0;
  MENUS.forEach(function (M, i) {
    var m = el('div', 'm'), b = el('button', '', M[0]), ul = el('ul');
    b.type = 'button'; b.setAttribute('aria-expanded', 'false'); b.setAttribute('aria-haspopup', 'true'); ul.id = 'c3-nav-' + i; b.setAttribute('aria-controls', ul.id);
    M[1].forEach(function (L) {
      var li = el('li'), a = el('a', '', L[1]); a.href = L[0];
      if (L[2]) a.appendChild(el('small', '', L[2]));
      var n = estIci(L[0]) * 1000 + L[0].length;
      if (n >= 1000 && n > bestN) { bestN = n; best = [a, m]; }
      li.appendChild(a); ul.appendChild(li);
    });
    m.appendChild(b); m.appendChild(ul); bar.appendChild(m); menus.push(m);
    b.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(m, !m.classList.contains('open')); });
    m.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(m, true); });
    m.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(m, false); });
  });
  if (best) { best[0].className = 'ici'; best[0].setAttribute('aria-current', 'page'); best[1].classList.add('ici'); }
  var faq = el('a', '', 'FAQ'); faq.href = '/faq/'; if (ici === '/faq/') { faq.className = 'ici'; faq.setAttribute('aria-current', 'page'); } bar.appendChild(faq);
  bar.appendChild(el('span', 'sp'));
  // sign in / sign up: one link to the door (/web/_auth/: Google, GitHub, e-mail). Signed in (marker cookie c54x_in, no secret): the console and sign out.
  var auth = el('div', 'auth'), dedans = /(?:^|;\s*)c54x_in=1/.test(document.cookie);
  (dedans ? [['web console', '/web/', 'up'], ['sign out', '/web/_auth/signout', '']]
          : [['sign in / sign up', '/web/_auth/', 'up']]).forEach(function (l) {
    var a = el('a', l[2], l[0]); a.href = l[1]; if (!dedans) a.title = 'Google, GitHub ou e-mail'; auth.appendChild(a); });
  // the flag: the language being read, and the others in a drop-down
  var lm = el('div', 'm lang'), lb = el('button'), lul = el('ul'), cur = LANGS.filter(function (L) { return L[0] === langIci; })[0] || LANGS[1];
  lb.type = 'button'; lb.setAttribute('aria-expanded', 'false'); lb.setAttribute('aria-haspopup', 'true'); lb.title = 'traduire la page / translate this page';
  lb.setAttribute('aria-label', 'langue : ' + cur[2] + ' - traduire la page'); lb.className = 'notranslate'; lb.setAttribute('translate', 'no');
  lb.appendChild(el('span', 'fl', cur[1])); lb.appendChild(el('span', '', cur[0].slice(0, 2).toUpperCase()));
  lul.className = 'notranslate'; lul.setAttribute('translate', 'no');
  LANGS.forEach(function (L) {
    var li = el('li'), a = el('a'); a.href = versLangue(L[0]); a.setAttribute('hreflang', L[0]); a.setAttribute('lang', L[0]);
    a.appendChild(el('span', 'fl', L[1])); a.appendChild(el('span', '', L[2])); if (L[3]) a.appendChild(el('small', '', L[3]));
    if (L[0] === langIci) { a.className = 'ici'; a.setAttribute('aria-current', 'true'); }
    li.appendChild(a); lul.appendChild(li);
  });
  lm.appendChild(lb); lm.appendChild(lul); menus.push(lm);
  lb.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(lm, !lm.classList.contains('open')); });
  lm.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(lm, true); });
  lm.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(lm, false); });
  bar.appendChild(auth);
  bar.appendChild(lm);

  function etroit() { return window.matchMedia && matchMedia('(max-width:1000px)').matches; }
  function ouvrir(m, oui) {
    menus.forEach(function (x) { var o = x === m && oui; x.classList.toggle('open', o); x.firstChild.setAttribute('aria-expanded', o ? 'true' : 'false'); });
  }
  burger.addEventListener('click', function (e) { e.stopPropagation(); var d = nav.classList.toggle('dep'); burger.setAttribute('aria-expanded', d ? 'true' : 'false'); if (!d) ouvrir(null, false); });
  document.addEventListener('click', function (e) { if (!nav.contains(e.target)) { ouvrir(null, false); nav.classList.remove('dep'); burger.setAttribute('aria-expanded', 'false'); } });
  document.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape') return;
    var o = nav.querySelector('.m.open'); if (o) { ouvrir(null, false); o.firstChild.focus(); }
  });
  nav.addEventListener('focusout', function (e) { if (!etroit() && e.relatedTarget && !nav.contains(e.relatedTarget)) ouvrir(null, false); });
  // diagrams: a page that has <pre class="mermaid"> gets /mermaid.min.js (hosted here), in the colours of the site.
  // Not the home page: Quarto draws its own (class mermaid-js).
  if (document.querySelector('pre.mermaid:not(.mermaid-js)')) {
    var mm = document.createElement('script'); mm.src = '/mermaid.min.js';
    mm.onload = function () {
      try {
        mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: 'base', fontFamily: 'Hack, "DejaVu Sans Mono", monospace',
          themeVariables: { darkMode: true, background: '#001300', primaryColor: '#0c2a0c', primaryTextColor: '#ebedf0', primaryBorderColor: '#75b44b',
            lineColor: '#F28931', secondaryColor: '#001300', tertiaryColor: '#031202', clusterBkg: '#031202', clusterBorder: '#15ada3',
            edgeLabelBackground: '#001300', titleColor: '#ffbc40', fontSize: '14px' } });
        mermaid.run({ querySelector: 'pre.mermaid:not(.mermaid-js)' });
      } catch (e) {}
    };
    document.head.appendChild(mm);
  }
  var old = document.getElementById('c3-auth'); if (old) old.remove();   // the two buttons the cookie banner used to add
  document.body.insertBefore(nav, document.body.firstChild);
})();
