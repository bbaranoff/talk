/* c3-nav.js - the band at the top of every page of c54x.org (not over the slides): drop-down menus to move
   around the site, the FAQ, sign in / sign up (the web console, /web) and, at the top right, the flag of the
   translation (over the slides: the flag alone). One file for the whole site:
   tools/nav.py puts <script src="/c3-nav.js"> in the pages, so a change of menu is a change of this file only.
   The menus open on hover, on click and with the keyboard (Tab, Enter, Esc); under 1000 px they fold behind « menu ». */
(function () {
  if (document.getElementById('c3-nav')) return;
  // in the split pane (a page of the site inside another): its own band, to browse there too, but no split in it
  var CADRE = window.self !== window.top;
  // ── THE COLOUR THEMES: the c3 theme by default; the others are a colour filter on the whole page (the pages have
  // their colours written in, from many sources), undone on pictures, videos, canvases and the split's windows
  // (each applies the theme itself). Kept in localStorage c3-theme, followed by every tab and window.
  // ── LANGUAGE: French at the root of the site, English under /en/, German under /de/ (static copies built by
  // tools/i18n.py). T() gives the label in that language; el() applies it to every text of the band.
  var LG = (/^\/(en|de)(?:\/|$)/.exec(location.pathname) || [])[1] ||
    (/^\/git(?:\/|$)/.test(location.pathname) ? ((/(?:^|;\s*)c3lang=(fr|en|de)/.exec(document.cookie) || [])[1] || 'en') : 'fr');
  var TX = {en: {"le talk": "the talk", "les slides": "the slides", "les démos": "the demos", "les enregistrements du banc": "recordings of the bench", "le texte du talk": "the talk's text", "en français, slide par slide": "slide by slide", "le dossier CCC": "the CCC file", "le congrès, le projet": "the congress, the project", "le dossier en PDF": "the file as PDF", "le projet": "the project", "l'émulateur du DSP": "the DSP emulator", "le Calypso dans QEMU": "the Calypso in QEMU", "les vidéos": "the videos", "hébergées ici, sans YouTube": "hosted here, no YouTube", "la console web": "the web console", "le banc GSM en direct": "the GSM bench, live", "le VTY de ton mobile": "your phone's VTY", "apprendre": "learn", "cours SDR": "SDR course", "le SDR Blackbook": "the SDR Blackbook", "cours GSM": "GSM course", "les bases": "the basics", "cours A5/1": "A5/1 course", "le chiffrement 2G": "2G encryption", "le banc GSM sans radio, 4 h": "a GSM bench without radio, 4 h", "casser A5/1 à la main": "breaking A5/1 by hand", "l'arène A5/1": "the A5/1 arena", "à côté": "on the side", "qui suis-je": "who am I", "labo, cours, projets": "lab, courses, projects", "le jeu": "the game", "l'intro": "the intro", "un terminal, pour de faux": "a terminal, for fake", "menu": "menu", "thème": "theme", "c3 (sombre)": "c3 (dark)", "ambre": "amber", "bleu": "blue", "violet": "purple", "rouge": "red", "clair (défaut)": "light (default)", "gris": "grey", "★ n'importe quoi": "★ anything goes", "couper cette fenêtre en deux": "cut this window in two", "▌▐ split vertical": "▌▐ vertical split", "deux fenêtres côte à côte": "two windows side by side", "▀▄ split horizontal": "▀▄ horizontal split", "une fenêtre en haut, une en bas": "one window on top, one below", "✕ fermer cette fenêtre": "✕ close this window", "sa voisine prend la place": "its neighbour takes its place", "✕✕ fermer le split": "✕✕ close the split", "garder la première fenêtre": "keep the first window", "Google, GitHub ou e-mail": "Google, GitHub or e-mail", "les sections de la console": "the console's sections", "Vue d'ensemble": "Overview", "le banc, tes mobiles, les appels": "the bench, your phones, the calls", "Machine et services": "Machine and services", "Journaux": "Logs", "par instance": "per instance", "Spectres": "Spectra", "les deux porteuses": "the two carriers", "Trames": "Frames", "Messager": "Messenger", "les SMS de ton mobile": "your phone's SMS", "les couleurs du site": "the site's colours", "thème de couleurs": "colour theme", "langue : ": "language: ", " - traduire la page": " - translate the page", "le site, en fenêtres": "the site, in windows", "glisser pour redimensionner ; jusqu'au bord pour fermer la fenêtre de ce côté": "drag to resize; to the edge to close the window on that side", "le site": "the site", "glisser sur une autre fenêtre pour les échanger": "drag onto another window to swap them", "fermer cette fenêtre": "close this window"}, de: {"le talk": "der Vortrag", "les slides": "die Folien", "les démos": "die Demos", "les enregistrements du banc": "Aufnahmen des Testbenchs", "le texte du talk": "der Text des Vortrags", "en français, slide par slide": "Folie für Folie", "le dossier CCC": "die CCC-Mappe", "le congrès, le projet": "der Kongress, das Projekt", "le dossier en PDF": "die Mappe als PDF", "le projet": "das Projekt", "l'émulateur du DSP": "der DSP-Emulator", "le Calypso dans QEMU": "der Calypso in QEMU", "les vidéos": "die Videos", "hébergées ici, sans YouTube": "hier gehostet, ohne YouTube", "la console web": "die Web-Konsole", "le banc GSM en direct": "der GSM-Testbench live", "le VTY de ton mobile": "die VTY deines Handys", "apprendre": "lernen", "cours SDR": "SDR-Kurs", "le SDR Blackbook": "das SDR-Blackbook", "cours GSM": "GSM-Kurs", "les bases": "die Grundlagen", "cours A5/1": "A5/1-Kurs", "le chiffrement 2G": "die 2G-Verschlüsselung", "le banc GSM sans radio, 4 h": "ein GSM-Testbench ohne Funk, 4 Std.", "casser A5/1 à la main": "A5/1 von Hand knacken", "l'arène A5/1": "die A5/1-Arena", "à côté": "nebenbei", "qui suis-je": "wer bin ich", "labo, cours, projets": "Labor, Kurse, Projekte", "le jeu": "das Spiel", "l'intro": "das Intro", "un terminal, pour de faux": "ein Terminal, nur zum Spaß", "menu": "Menü", "thème": "Design", "c3 (sombre)": "c3 (dunkel)", "ambre": "Bernstein", "bleu": "Blau", "violet": "Violett", "rouge": "Rot", "clair (défaut)": "hell (Standard)", "gris": "Grau", "★ n'importe quoi": "★ irgendwas", "couper cette fenêtre en deux": "dieses Fenster teilen", "▌▐ split vertical": "▌▐ vertikal teilen", "deux fenêtres côte à côte": "zwei Fenster nebeneinander", "▀▄ split horizontal": "▀▄ horizontal teilen", "une fenêtre en haut, une en bas": "ein Fenster oben, eins unten", "✕ fermer cette fenêtre": "✕ dieses Fenster schließen", "sa voisine prend la place": "das Nachbarfenster rückt nach", "✕✕ fermer le split": "✕✕ Teilung schließen", "garder la première fenêtre": "das erste Fenster behalten", "Google, GitHub ou e-mail": "Google, GitHub oder E-Mail", "les sections de la console": "die Bereiche der Konsole", "Vue d'ensemble": "Übersicht", "le banc, tes mobiles, les appels": "der Testbench, deine Handys, die Anrufe", "Machine et services": "Maschine und Dienste", "Journaux": "Protokolle", "par instance": "pro Instanz", "Spectres": "Spektren", "les deux porteuses": "die beiden Träger", "Trames": "Frames", "Messager": "Messenger", "les SMS de ton mobile": "die SMS deines Handys", "les couleurs du site": "die Farben der Seite", "thème de couleurs": "Farbdesign", "langue : ": "Sprache: ", " - traduire la page": " - Seite übersetzen", "le site, en fenêtres": "die Seite, in Fenstern", "glisser pour redimensionner ; jusqu'au bord pour fermer la fenêtre de ce côté": "ziehen zum Ändern der Größe; bis zum Rand, um das Fenster auf dieser Seite zu schließen", "le site": "die Seite", "glisser sur une autre fenêtre pour les échanger": "auf ein anderes Fenster ziehen, um sie zu tauschen", "fermer cette fenêtre": "dieses Fenster schließen"}};
  function T(s) { return LG !== 'fr' && TX[LG] && TX[LG][s] || s; }
  var KNOWN = ['/', '/about/', '/about/texte-fr.html', '/faq/', '/tp/', '/tp_real/', '/dm/', '/fight/', '/telnet/', '/videos/', '/qosmo/', '/wiki/'];
  function lk(h) {   // a link of the site, in the language being read when that page has been translated
    var m = /^([^#?]*)(.*)$/.exec(h), p = m[1];
    if (LG === 'fr' || KNOWN.indexOf(p) < 0) return h;
    return '/' + LG + (p === '/' ? '/' : p) + m[2];
  }
  var THEMES = [['c3', 'c3 (sombre)', '', ''],
    ['ambre', 'ambre', 'hue-rotate(-62deg) saturate(1.2)', 'saturate(.833) hue-rotate(62deg)'],
    ['bleu', 'bleu', 'hue-rotate(105deg)', 'hue-rotate(-105deg)'],
    ['violet', 'violet', 'hue-rotate(165deg)', 'hue-rotate(-165deg)'],
    ['rouge', 'rouge', 'hue-rotate(-110deg)', 'hue-rotate(110deg)'],
    ['clair', 'clair (défaut)', 'invert(1) hue-rotate(180deg)', 'invert(1) hue-rotate(180deg)'],
    ['gris', 'gris', 'grayscale(1)', ''],
    // the bonus: disco colours, Comic Sans, everything a bit crooked
    ['bonus', '★ n\'importe quoi', 'hue-rotate(0deg)', '', 'html{animation:c3disco 3s linear infinite}' +
      '@keyframes c3disco{to{filter:hue-rotate(360deg)}}@keyframes c3discoinv{to{filter:hue-rotate(-360deg)}}' +
      'img,video,picture,canvas,iframe,.fl{animation:c3discoinv 3s linear infinite}' +
      'body,body *:not(svg):not(path){font-family:"Comic Sans MS","Comic Neue","Chalkboard SE","Jersey 10",cursive!important}' +
      'h1,h2,h3{transform:rotate(-2deg);text-shadow:3px 3px 0 #ff4fa3,-3px -3px 0 #3ad5ff}' +
      'main p:nth-child(odd),.content p:nth-child(odd){transform:rotate(.6deg)}main p:nth-child(even),.content p:nth-child(even){transform:rotate(-.5deg)}' +
      'a:hover,button:hover{animation:c3gigote .25s infinite}@keyframes c3gigote{50%{transform:rotate(3deg) scale(1.08)}}' +
      'body{cursor:url("data:image/svg+xml,%3Csvg xmlns=%27http://www.w3.org/2000/svg%27 width=%2732%27 height=%2732%27%3E%3Ctext y=%2726%27 font-size=%2726%27%3E%F0%9F%8D%AC%3C/text%3E%3C/svg%3E") 4 4,auto}']];
  // a window of the split keeps its OWN theme (key c3-theme:<its id>, the id rides in the iframe's name); until one is
  // chosen there, it follows the site's theme
  var TUILE_ID = (CADRE && /^c3-(?:mobile|bureau):(\w+)$/.exec(window.name || '') || [])[1], THEME_CLE = TUILE_ID ? 'c3-theme:' + TUILE_ID : 'c3-theme';
  var THEME_DEFAUT = 'clair';   // the site is light by default (2026-12-17); the menu keeps the others
  function themeIci() { try { return localStorage.getItem(THEME_CLE) || localStorage.getItem('c3-theme') || THEME_DEFAUT; } catch (e) { return THEME_DEFAUT; } }
  function themeMettre() {
    var t = THEMES.filter(function (x) { return x[0] === themeIci(); })[0] || THEMES[0], st = document.getElementById('c3-theme');
    if (!st) { st = document.createElement('style'); st.id = 'c3-theme'; (document.head || document.documentElement).appendChild(st); }
    st.textContent = t[4] ? t[4] : t[2] ? 'html{filter:' + t[2] + '}' + (t[3] ? 'img,video,picture,canvas,svg image,iframe,.fl{filter:' + t[3] + '}' : 'iframe{filter:none}') : '';
    document.querySelectorAll('#c3-nav .theme li a').forEach(function (a) { var o = a.dataset.t === t[0]; a.classList.toggle('ici', o); a.setAttribute('aria-current', o ? 'true' : 'false'); });
  }
  themeMettre();
  addEventListener('storage', function (e) { if (e.key === THEME_CLE || e.key === 'c3-theme') themeMettre(); });
  // a window of the split: the band always spread out (never folded behind « menu »), compact so it fits
  var CADRE_ETROIT = false;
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
  var NATIF = ['fr', 'en', 'de'];   // the languages with our own pages (static copies built by tools/i18n.py)
  var traduit = /\.translate\.goog$/.test(location.hostname);
  var langIci = traduit ? ((location.search.match(/[?&]_x_tr_tl=([^&]+)/) || [])[1] || 'en') : LG;
  function sansPref(p) { return p.replace(/^\/(?:en|de)(?=\/|$)/, '') || '/'; }
  function versLangue(code) {
    var q = location.search.replace(/[?&]_x_tr_[a-z]+=[^&]*/g, '').replace(/^&/, '?'), chemin = location.pathname, base = sansPref(chemin).replace(/index\.html$/, '');
    if (!traduit && NATIF.indexOf(code) >= 0 && (code === 'fr' || KNOWN.indexOf(base) >= 0))
      return (code === 'fr' ? '' : '/' + code) + (code === 'fr' ? sansPref(chemin) : base) + q + location.hash;   // our own copies
    if (code === 'fr') return 'https://c54x.org' + sansPref(chemin) + q + location.hash;
    return 'https://c54x-org.translate.goog' + sansPref(chemin) + (q ? q + '&' : '?') + '_x_tr_sl=' + (LG === 'fr' ? 'fr' : 'fr') + '&_x_tr_tl=' + code + '&_x_tr_hl=' + code + location.hash;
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
    '#c3-nav .theme .pal{font-size:17px;line-height:1}#c3-nav .theme>ul{min-width:170px}' +
    (CADRE ? '#c3-nav .theme .tt{display:none}' : '') +
    '#c3-nav .bsplit{padding:7px 12px;border:2px solid #15ada3;background:#15ada3;color:#001300;font:inherit;font-weight:700;cursor:pointer;white-space:nowrap}' +
    '#c3-nav .bsplit:hover{background:#FAB93E;border-color:#FAB93E}' +
    '#c3-nav .bsplit[aria-pressed=true]{background:#001300;color:#15ada3}' +
    (CADRE ? '' : '@media(max-width:900px){#c3-nav .splitm{display:none}}') +
    '#c3-nav .split{position:relative;display:flex;align-items:stretch;align-self:center}' +
    '#c3-nav .split>a{order:0;border-right:0!important}' +
    '#c3-nav .split>button.car{order:1;display:flex;align-items:center;padding:0 9px;background:#F28931;border:2px solid #F28931;border-left:2px solid #001300;cursor:pointer}' +
    '#c3-nav .split>button.car::after{content:"";border:5px solid transparent;border-top-color:#001300;margin-top:5px}' +
    '#c3-nav .split>button.car:hover,#c3-nav .split.open>button.car{background:#FAB93E;border-color:#FAB93E}' +
    '#c3-nav .split>ul{order:2;left:auto;right:0;min-width:260px}' +
    '#c3-nav .split li a{border:0!important;color:#ebedf0!important;padding:9px 16px}' +
    '#c3-nav .split li a:hover,#c3-nav .split li a:focus{color:#001300!important}' +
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
    (CADRE ? '@media not all{' : '@media(max-width:1000px){') +     /* in a window of the split: never folded */
      '#c3-nav .burger{display:flex}' +
      '#c3-nav .bar{display:none;position:absolute;top:100%;left:0;right:0;flex-direction:column;max-height:calc(100vh - ' + H + 'px);overflow:auto;background:#001300;border-bottom:2px solid #75b44b}' +
      '#c3-nav.dep .bar{display:flex}' +
      '#c3-nav .m{flex-direction:column}' +
      '#c3-nav .m>button,#c3-nav .bar>a{height:auto;padding:14px 16px;width:100%}' +
      '#c3-nav ul{position:static;border:0;box-shadow:none;padding:0 0 6px 14px;min-width:0}' +
      '#c3-nav li a{white-space:normal}' +
      '#c3-nav .sp{display:none}#c3-nav .auth{padding:12px 16px;flex-wrap:wrap}' +
    '}' +
    (CADRE ? '#c3-nav{font-size:12.5px;height:auto;min-height:' + H + 'px;flex-wrap:wrap}#c3-nav .bar{flex-wrap:wrap}' +
             '#c3-nav .m,#c3-nav .bar>a,#c3-nav .auth,#c3-nav .home{height:' + (H - 2) + 'px}#c3-nav .sp{min-width:0}#c3-nav .m.split{height:auto;align-self:center}' +
             '#c3-nav .home{padding:0 8px}#c3-nav .m>button,#c3-nav .bar>a{padding:0 6px;gap:4px}' +
             '#c3-nav .m>button::after{border-width:4px}#c3-nav .auth{gap:5px;padding:0 6px}#c3-nav .auth a{padding:4px 7px}' +
             '#c3-nav .split>button.car{padding:0 6px}#c3-nav .lang>button{padding:0 6px}#c3-nav .bar{min-width:0}' : '') +
    '@media print{#c3-nav{display:none!important}html body{margin-top:0!important}}' +
    '.print-pdf #c3-nav{display:none!important}';
  var st = document.createElement('style'); st.textContent = css; document.head.appendChild(st);

  function el(tag, cls, txt) { var e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = T(txt); return e; }
  var ici = location.pathname.replace(/^\/(?:en|de)(?=\/)/, '').replace(/index\.html$/, '');
  if (ici === '/') ici = '/about/';
  function estIci(href) {   // the entry of the page being read; a section entry (/cours/) also holds for its sub-pages
    if (href.indexOf('#') >= 0 || /\.pdf$/.test(href)) return 0;
    if (href === ici) return 2;
    return /\/$/.test(href) && href !== '/about/' && ici.indexOf(href) === 0 ? 1 : 0;
  }
  var nav = el('nav'); nav.id = 'c3-nav'; if (MINI) nav.className = 'mini'; nav.setAttribute('aria-label', 'c54x.org');
  var home = el('a', 'home', 'c54x.org'); home.href = lk('/'); nav.appendChild(home);
  var burger = el('button', 'burger', 'menu'); burger.type = 'button'; burger.setAttribute('aria-expanded', 'false'); nav.appendChild(burger);
  var bar = el('div', 'bar'); nav.appendChild(bar);
  var menus = [], best = null, bestN = 0;
  MENUS.forEach(function (M, i) {
    var m = el('div', 'm'), b = el('button', '', M[0]), ul = el('ul');
    b.type = 'button'; b.setAttribute('aria-expanded', 'false'); b.setAttribute('aria-haspopup', 'true'); ul.id = 'c3-nav-' + i; b.setAttribute('aria-controls', ul.id);
    M[1].forEach(function (L) {
      var li = el('li'), a = el('a', '', L[1]); a.href = lk(L[0]);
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
  var faq = el('a', '', 'FAQ'); faq.href = lk('/faq/'); if (ici === '/faq/') { faq.className = 'ici'; faq.setAttribute('aria-current', 'page'); } bar.appendChild(faq);
  var wk = el('a', '', 'Wiki'); wk.href = lk('/wiki/'); if (ici === '/wiki/') { wk.className = 'ici'; wk.setAttribute('aria-current', 'page'); } bar.appendChild(wk);
  var gt = el('a', '', 'Git'); gt.href = '/git/'; if (/^\/git(\/|$)/.test(location.pathname)) { gt.className = 'ici'; gt.setAttribute('aria-current', 'page'); } bar.appendChild(gt);
  bar.appendChild(el('span', 'sp'));
  // sign in / sign up: one link to the door (/web/_auth/: Google, GitHub, e-mail). Signed in (marker cookie c54x_in, no secret): the console and sign out.
  var auth = el('div', 'auth'), dedans = /(?:^|;\s*)c54x_in=1/.test(document.cookie);
  if (!MINI) {   // THE SPLIT MENU (signed in or not), in every band (the page and each of its windows): cut THIS window in two
    var spm = el('div', 'm splitm'), spb = el('button', 'bsplit', '▌▐ split'), spul = el('ul');
    spb.type = 'button'; spb.setAttribute('aria-expanded', 'false'); spb.setAttribute('aria-haspopup', 'true'); spb.title = T('couper cette fenêtre en deux');
    var entree = function (txt, sous, f) { var li = el('li'), x = el('a', '', txt); x.href = '#'; x.setAttribute('role', 'button');
      if (sous) x.appendChild(el('small', '', sous)); x.addEventListener('click', function (e) { e.preventDefault(); ouvrir(null, false); f(); });
      li.appendChild(x); spul.appendChild(li); };
    entree('▌▐ split vertical', 'deux fenêtres côte à côte', function () { tuileOrdre('v'); });
    entree('▀▄ split horizontal', 'une fenêtre en haut, une en bas', function () { tuileOrdre('h'); });
    if (CADRE) {
      entree('✕ fermer cette fenêtre', 'sa voisine prend la place', function () { tuileOrdre('fermer'); });
      entree('✕✕ fermer le split', 'garder la première fenêtre', function () { tuileOrdre('tout'); });
    }
    spm.appendChild(spb); spm.appendChild(spul); auth.appendChild(spm); menus.push(spm);
    spb.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(spm, !spm.classList.contains('open')); });
    spm.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(spm, true); });
    spm.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(spm, false); });
  }
  (dedans ? [['web console', '/web/', 'up'], ['📱 QR appli', '#c3-qr', ''], ['sign out', '/web/_auth/signout', '']]
          : [['sign in / sign up', '/web/_auth/', 'up']]).forEach(function (l) {
    var a = el('a', l[2], l[0]); a.href = l[1]; if (!dedans) a.title = T('Google, GitHub ou e-mail');
    if (l[1] === '#c3-qr') { a.title = T('se connecter dans l’appli Android en scannant'); a.addEventListener('click', function (e) { e.preventDefault(); qrOuvrir(); }); }
    if (dedans && l[1] === '/web/') {
      // split button: the name opens the console, the arrow its sections, from any page (/web/#<section>)
      var sm = el('div', 'm split'), sb = el('button', 'car'), sul = el('ul');
      sb.type = 'button'; sb.setAttribute('aria-expanded', 'false'); sb.setAttribute('aria-haspopup', 'true');
      sb.setAttribute('aria-label', T('les sections de la console')); sb.title = T('les sections de la console');
      sul.id = 'c3-nav-console'; sb.setAttribute('aria-controls', sul.id);
      [['/web/#etat', "Vue d'ensemble", 'le banc, tes mobiles, les appels'], ['/web/#machine', 'Machine et services', ''],
       ['/web/#journaux', 'Journaux', 'par instance'], ['/web/#spectres', 'Spectres', 'les deux porteuses'],
       ['/web/#trames', 'Trames', ''], ['/web/#sms', 'Messager', 'les SMS de ton mobile'],
       ['/telnet/', 'Telnet', 'le VTY de ton mobile']].forEach(function (L) {
        var li = el('li'), x = el('a', '', L[1]); x.href = lk(L[0]); if (L[2]) x.appendChild(el('small', '', L[2]));
        li.appendChild(x); sul.appendChild(li);
      });
      sm.appendChild(sb); sm.appendChild(a); sm.appendChild(sul); auth.appendChild(sm); menus.push(sm);
      sb.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(sm, !sm.classList.contains('open')); });
      sm.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(sm, true); });
      sm.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(sm, false); });
      sul.addEventListener('click', function () { ouvrir(null, false); nav.classList.remove('dep'); });
      return;
    }
    auth.appendChild(a); });
  // the colours: a drop-down of themes, next to the flag
  var tm = el('div', 'm lang theme'), tb = el('button'), tul = el('ul');
  tb.type = 'button'; tb.setAttribute('aria-expanded', 'false'); tb.setAttribute('aria-haspopup', 'true'); tb.title = T('les couleurs du site');
  tb.setAttribute('aria-label', T('thème de couleurs')); tb.appendChild(el('span', 'pal', '◐')); tb.appendChild(el('span', 'tt', 'thème'));
  THEMES.forEach(function (T) {
    var li = el('li'), a = el('a', '', T[1]); a.href = '#'; a.dataset.t = T[0]; a.setAttribute('role', 'button');
    a.addEventListener('click', function (e) { e.preventDefault(); try { localStorage.setItem(THEME_CLE, T[0]); } catch (er) {} themeMettre(); ouvrir(null, false); });
    li.appendChild(a); tul.appendChild(li);
  });
  tm.appendChild(tb); tm.appendChild(tul); menus.push(tm);
  tb.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(tm, !tm.classList.contains('open')); });
  tm.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(tm, true); });
  tm.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(tm, false); });
  // the flag: the language being read, and the others in a drop-down
  var lm = el('div', 'm lang'), lb = el('button'), lul = el('ul'), cur = LANGS.filter(function (L) { return L[0] === langIci; })[0] || LANGS[1];
  lb.type = 'button'; lb.setAttribute('aria-expanded', 'false'); lb.setAttribute('aria-haspopup', 'true'); lb.title = 'traduire la page / translate this page';
  lb.setAttribute('aria-label', T('langue : ') + cur[2] + T(' - traduire la page')); lb.className = 'notranslate'; lb.setAttribute('translate', 'no');
  lb.appendChild(el('span', 'fl', cur[1])); lb.appendChild(el('span', '', cur[0].slice(0, 2).toUpperCase()));
  lul.className = 'notranslate'; lul.setAttribute('translate', 'no');
  LANGS.forEach(function (L) {
    var li = el('li'), a = el('a'); a.href = versLangue(L[0]); a.setAttribute('hreflang', L[0]); a.setAttribute('lang', L[0]);
    a.addEventListener('click', function () { if (NATIF.indexOf(L[0]) >= 0) document.cookie = 'c3lang=' + L[0] + ';path=/;max-age=31536000;SameSite=Lax'; });
    a.appendChild(el('span', 'fl', L[1])); a.appendChild(el('span', '', L[2])); if (L[3]) a.appendChild(el('small', '', L[3]));
    if (L[0] === langIci) { a.className = 'ici'; a.setAttribute('aria-current', 'true'); }
    li.appendChild(a); lul.appendChild(li);
  });
  lm.appendChild(lb); lm.appendChild(lul); menus.push(lm);
  lb.addEventListener('click', function (e) { e.stopPropagation(); ouvrir(lm, !lm.classList.contains('open')); });
  lm.addEventListener('mouseenter', function () { if (!etroit()) ouvrir(lm, true); });
  lm.addEventListener('mouseleave', function () { if (!etroit()) ouvrir(lm, false); });
  bar.appendChild(auth);
  if (!MINI) bar.appendChild(tm);
  bar.appendChild(lm);

  function etroit() { return !CADRE && (window.matchMedia && matchMedia('(max-width:1000px)').matches); }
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
  // ── THE SPLIT, AS TILES: the page becomes windows on the site, each with its band and its « split » menu. Splitting a
  // window cuts IT in two (vertical: side by side, horizontal: one above the other), as many times as wanted. Every
  // divider drags; a divider dragged to the edge squashes that window away (unsplit); a window dragged by its ✥ onto
  // another swaps with it. The tree is kept in localStorage c3-tiles: {d:'v'|'h', f, a, b} or {u: address, b: desktop}.
  var TUILES = null, tuileVue = new Map(), anim = new Map();
  // ── SOAP BUBBLES: they rise wobbling, shimmer, and pop (on their own at the top of their climb, or when the pointer
  // touches them). window.c3Bulles(x, y, n, {zone, monte, ecart, taille, cadence, passif}) for the other scripts of the site.
  var CALME = !!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches);
  function eclat(x, y, s) {
    var o = el('span', 'c3-plop'); o.style.left = (x - s / 2) + 'px'; o.style.top = (y - s / 2) + 'px'; o.style.width = o.style.height = s + 'px';
    document.body.appendChild(o);
    o.animate([{ transform: 'scale(1)', opacity: .9 }, { transform: 'scale(1.7)', opacity: 0 }], { duration: 220, easing: 'ease-out' }).onfinish = function () { o.remove(); };
    for (var i = 0; i < 6; i++) {
      var g = el('span', 'c3-goutte'), an = i * 1.047 + Math.random() * .5, d = s * .5 + 6 + Math.random() * 10;
      g.style.left = x + 'px'; g.style.top = y + 'px'; document.body.appendChild(g);
      g.animate([{ transform: 'translate(-50%,-50%)', opacity: 1 }, { transform: 'translate(calc(-50% + ' + Math.cos(an) * d + 'px),calc(-50% + ' + (Math.sin(an) * d + 8) + 'px)) scale(.3)', opacity: 0 }],
        { duration: 320, easing: 'ease-out' }).onfinish = g.remove.bind(g);
    }
  }
  function bulle(x, y, o) {
    var s = o.taille ? o.taille * (.7 + Math.random() * .6) : 12 + Math.random() * 30, b = el('span', 'c3-bulle');
    b.style.width = b.style.height = s + 'px'; b.style.left = (x - s / 2) + 'px'; b.style.top = (y - s / 2) + 'px';
    b.style.setProperty('--t', Math.floor(Math.random() * 360) + 'deg'); if (o.z) b.style.zIndex = o.z; document.body.appendChild(b);
    var h = o.monte < 0 ? o.monte - Math.random() * 60 : (o.monte || 140) + Math.random() * 200, dx = (Math.random() - .5) * (o.ecart || 120), w = 6 + Math.random() * 14,
      a = b.animate([
        { transform: 'translate(0,0) scale(.15)', opacity: 0 },
        { transform: 'translate(' + (dx * .2 + w) + 'px,' + (-h * .2) + 'px) scale(1)', opacity: 1, offset: .15 },
        { transform: 'translate(' + (dx * .45 - w) + 'px,' + (-h * .45) + 'px) scale(1.06,.94)', offset: .4 },
        { transform: 'translate(' + (dx * .7 + w) + 'px,' + (-h * .7) + 'px) scale(.95,1.05)', offset: .68 },
        { transform: 'translate(' + dx + 'px,' + (-h) + 'px) scale(1)', opacity: .95 }],
        { duration: 1500 + Math.random() * 1700, easing: 'cubic-bezier(.3,.6,.5,1)', fill: 'forwards' }), fini = false;
    function pete() { if (fini) return; fini = true; var r = b.getBoundingClientRect(); a.cancel(); b.remove(); eclat(r.left + r.width / 2, r.top + r.height / 2, r.width); }
    a.onfinish = pete;
    if (!o.passif) setTimeout(function () { b.style.pointerEvents = 'auto'; b.addEventListener('pointerenter', pete); b.addEventListener('pointerdown', pete); }, 350);
  }
  window.c3Bulles = function (x, y, n, o) {
    if (CALME || !document.body || !document.body.animate) return; o = o || {}; var z = o.zone || 20;
    for (var i = 0; i < (n || 10); i++) (function (i) { setTimeout(function () {
      bulle(x + (Math.random() - .5) * z, y + (Math.random() - .5) * z, o); }, i * (o.cadence == null ? 45 : o.cadence)); })(i);
  };
  // a click anywhere on the site: a few small bubbles (not over the slides); in a window of the split, the window wobbles
  var boingA = 0;
  if (!MINI) document.addEventListener('pointerdown', function (e) {
    if (CADRE && Date.now() - boingA > 450) { boingA = Date.now(); try { window.top.postMessage({ c3: 'tuile', quoi: 'boing' }, location.origin); } catch (er) {} }
    if (e.button || e.target.closest && e.target.closest('.c3-bulle,input,textarea,select,[contenteditable],#c3-split .sep')) return;
    window.c3Bulles(e.clientX, e.clientY, 4 + Math.floor(Math.random() * 3), { taille: 14, monte: 70, ecart: 70, passif: 1, cadence: 30 });
  }, true);
  // CANDY EFFECTS: a burst of sweets and a word, at a window's place (split: Sweet!, unsplit: Divine!, swap: Tasty!)
  function fete(r, mot) {
    if (!r) return;
    var cx = r.left + r.width / 2, cy = r.top + r.height / 2, cols = ['#ff4fa3', '#ffd23f', '#3ad5ff', '#9b5cff', '#ff7a2f', '#5cff8f'];
    for (var i = 0; i < 30; i++) {
      var p = el('span', 'c3-bonbon'), ang = Math.random() * 6.283, d = 120 + Math.random() * 260;
      p.style.left = cx + 'px'; p.style.top = cy + 'px'; p.style.background = cols[i % cols.length];
      p.style.setProperty('--dx', Math.cos(ang) * d + 'px'); p.style.setProperty('--dy', Math.sin(ang) * d + 'px');
      if (i % 3 === 0) p.style.borderRadius = '3px';
      document.body.appendChild(p); setTimeout(p.remove.bind(p), 1150);
    }
    window.c3Bulles(cx, cy + r.height * .15, mot === 'Sugar Crush!' ? 40 : 16, { zone: Math.min(r.width, 600) * .6, taille: 34, monte: 220, ecart: 260, cadence: 25 });
    if (mot) { var m = el('span', 'c3-mot', mot); m.style.left = cx + 'px'; m.style.top = cy + 'px'; document.body.appendChild(m); setTimeout(m.remove.bind(m), 1100); }
  }
  function place(v) {   // a window's box without its animation's transform (offsets ignore transforms)
    var x = 0, y = 0, e = v; while (e && e.id !== 'c3-split') { x += e.offsetLeft; y += e.offsetTop; e = e.offsetParent; }
    return { left: x, top: y, width: v.offsetWidth, height: v.offsetHeight };
  }
  function feteSur(n, mot) { requestAnimationFrame(function () { var v = tuileVue.get(n); if (v) fete(place(v), mot); }); }
  function gelee(v) { v.classList.remove('jelly'); void v.offsetWidth; v.classList.add('jelly'); setTimeout(function () { v.classList.remove('jelly'); }, 700); }
  // a new window of the split gets a theme at random, never its neighbour's
  function nouvelleTuile(voisin) {
    var k = Math.random().toString(36).slice(2, 9), deja = THEME_DEFAUT;
    try { deja = (voisin && voisin.k && localStorage.getItem('c3-theme:' + voisin.k)) || localStorage.getItem('c3-theme') || THEME_DEFAUT;
      var choix = THEMES.filter(function (t) { return t[0] !== deja && t[0] !== 'bonus'; });
      if (Math.random() < 0.1) choix = [THEMES[THEMES.length - 1]];       // now and then, the bonus
      localStorage.setItem('c3-theme:' + k, choix[Math.floor(Math.random() * choix.length)][0]);
      if (voisin && !voisin.k) { voisin.k = Math.random().toString(36).slice(2, 9); localStorage.setItem('c3-theme:' + voisin.k, deja); }
    } catch (e) {}
    return { u: dedans ? '/web/' : '/', k: k };
  }
  function animer(n, k) { feuilles(n).forEach(function (x) { anim.set(x, k); }); }
  function tuilesLire() { try { var t = JSON.parse(localStorage.getItem('c3-tiles') || 'null'); return t && (t.d || t.u) ? t : null; } catch (e) { return null; } }
  function tuilesGarder() { try { if (TUILES) localStorage.setItem('c3-tiles', JSON.stringify(TUILES)); else localStorage.removeItem('c3-tiles');
      var ks = {}; feuilles(TUILES).forEach(function (x) { if (x.k) ks['c3-theme:' + x.k] = 1; });   // themes of windows gone: forgotten
      for (var i = localStorage.length - 1; i >= 0; i--) { var c = localStorage.key(i); if (/^c3-theme:/.test(c) && !ks[c]) localStorage.removeItem(c); } } catch (e) {} }
  function tuilesPeut() { return !MINI && !CADRE && !(window.matchMedia && matchMedia('(max-width:900px)').matches); }
  function feuilles(n, out) { out = out || []; if (!n) return out; if (n.d) { feuilles(n.a, out); feuilles(n.b, out); } else out.push(n); return out; }
  function parentDe(n, x, p) { if (!n || !n.d) return null; if (n.a === x || n.b === x) return n; return parentDe(n.a, x) || parentDe(n.b, x); }
  function remplacer(x, y) { if (TUILES === x) { TUILES = y; return; } var p = parentDe(TUILES, x); if (p) { if (p.a === x) p.a = y; else p.b = y; } }
  function adresseIci() { return location.pathname + location.search + location.hash; }
  // an order from a band: from the page itself (not split yet) or from a window (postMessage to the page)
  function tuileOrdre(quoi) {
    if (CADRE) { try { window.top.postMessage({ c3: 'tuile', quoi: quoi }, location.origin); } catch (e) {} return; }
    if (!tuilesPeut()) return;
    if (quoi === 'v' || quoi === 'h') { var na = { u: adresseIci() }, nb = nouvelleTuile(na); TUILES = { d: quoi, f: 0.5, a: na, b: nb };
      anim.set(nb, 'drop'); anim.set(TUILES.a, 'jelly'); tuilesGarder(); tuilesRendre(); feteSur(nb, 'Sweet!'); }
  }
  addEventListener('message', function (e) {
    if (CADRE || e.origin !== location.origin || !e.data || e.data.c3 !== 'tuile' || !TUILES) return;
    var x = null; tuileVue.forEach(function (v, f) { if (v.querySelector('iframe').contentWindow === e.source) x = f; });
    if (!x) return;
    var q = e.data.quoi;
    if (q === 'v' || q === 'h') { var nb = nouvelleTuile(x); remplacer(x, { d: q, f: 0.5, a: x, b: nb });
      anim.set(nb, 'drop'); anim.set(x, 'jelly'); tuilesGarder(); tuilesRendre(); feteSur(nb, 'Sweet!'); }
    else if (q === 'fermer') tuileFermer(x, tuileVue.get(x));
    else if (q === 'boing') { var bv = tuileVue.get(x); if (bv && !bv.classList.contains('pop')) { bv.classList.remove('boing'); void bv.offsetWidth; bv.classList.add('boing'); setTimeout(function () { bv.classList.remove('boing'); }, 750); } }
    else if (q === 'tout') tuilesFin(feuilles(TUILES)[0].u);
  });
  function eclatFen(r) { if (r && !CALME) eclat(r.left + r.width / 2, r.top + r.height / 2, Math.min(r.width, r.height) * .8); }
  function tuileFermer(x, vol) {         // the window pops, its neighbour takes its place with a jelly bounce
    var r = vol && place(vol);
    var fin = function () {
      var p = parentDe(TUILES, x);
      if (!p) return tuilesFin(x.u);
      var reste = p.a === x ? p.b : p.a; remplacer(p, reste);
      if (!TUILES.d) return tuilesFin(TUILES.u);
      animer(reste, 'jelly'); tuilesGarder(); tuilesRendre(); fete(r, 'Divine!');
    };
    if (vol) { vol.classList.add('pop'); setTimeout(function () { eclatFen(r); }, 200); setTimeout(fin, 320); } else fin();
  }
  function tuilesFin(u) {      // the end of the split: every window bursts in a cascade, then the page comes back
    var vols = [].slice.call(document.querySelectorAll('#c3-split .vol')), r = { left: 0, top: 0, width: innerWidth, height: innerHeight };
    TUILES = null; tuilesGarder();
    vols.forEach(function (v, i) { setTimeout(function () { var pv = place(v); fete(pv); v.classList.add('pop'); setTimeout(function () { eclatFen(pv); }, 200); }, i * 110); });
    setTimeout(function () { fete(r, 'Sugar Crush!'); }, vols.length * 110);
    setTimeout(function () { location.href = u || adresseIci(); }, vols.length * 110 + 650);
  }
  function tuilesRendre() {
    var a = document.getElementById('c3-split');
    if (!TUILES || !tuilesPeut()) { if (a) { a.remove(); document.documentElement.classList.remove('c3-split'); } return; }
    if (!a) { a = el('div'); a.id = 'c3-split'; a.setAttribute('role', 'region'); a.setAttribute('aria-label', T('le site, en fenêtres')); document.body.appendChild(a); }
    document.documentElement.classList.add('c3-split');
    tuileVue = new Map();
    a.replaceChildren(boite(TUILES));
  }
  function boite(n) {
    if (!n.d) return fenetre(n);
    var c = el('div', 'boite ' + n.d), x = boite(n.a), y = boite(n.b), sep = el('div', 'sep');
    x.style.flex = '0 0 ' + (n.f * 100).toFixed(2) + '%'; y.style.flex = '1 1 0';
    sep.title = T('glisser pour redimensionner ; jusqu\'au bord pour fermer la fenêtre de ce côté');
    sep.addEventListener('pointerdown', function (e) {
      e.preventDefault(); sep.setPointerCapture(e.pointerId); document.getElementById('c3-split').classList.add('glisse');
      var r = c.getBoundingClientRect(), f = n.f;
      var bouge = function (ev) {
        f = n.d === 'v' ? (ev.clientX - r.left) / r.width : (ev.clientY - r.top) / r.height;
        f = Math.max(0.02, Math.min(0.98, f)); x.style.flex = '0 0 ' + (f * 100).toFixed(2) + '%';
        x.classList.toggle('ecrase', f < 0.08); y.classList.toggle('ecrase', f > 0.92);
      };
      var fin = function () {
        document.getElementById('c3-split').classList.remove('glisse');
        sep.removeEventListener('pointermove', bouge); sep.removeEventListener('pointerup', fin); sep.removeEventListener('pointercancel', fin);
        if (f < 0.08 || f > 0.92) {        // squashed to the edge: that side goes (unsplit)
          var part = f < 0.08 ? x : y, reste = f < 0.08 ? n.b : n.a, r = place(part);
          part.classList.add('pop');
          return void setTimeout(function () { remplacer(n, reste); animer(reste, 'jelly');
            if (!TUILES.d) return tuilesFin(TUILES.u); tuilesGarder(); tuilesRendre(); fete(r, 'Delicious!'); }, 320);
        }
        n.f = Math.max(0.1, Math.min(0.9, f)); x.style.flex = '0 0 ' + (n.f * 100).toFixed(2) + '%'; tuilesGarder();
        [x, y].forEach(function (w) { w.querySelectorAll('.vol').length ? w.querySelectorAll('.vol').forEach(gelee) : gelee(w); });
      };
      sep.addEventListener('pointermove', bouge); sep.addEventListener('pointerup', fin); sep.addEventListener('pointercancel', fin);
    });
    c.appendChild(x); c.appendChild(sep); c.appendChild(y); return c;
  }
  function fenetre(n) {
    if (!n.k) { n.k = Math.random().toString(36).slice(2, 9); tuilesGarder(); }   // the window's id (its theme)
    var v = el('div', 'vol'), f = el('iframe'), barre = el('div', 'outils');
    f.title = T('le site'); f.setAttribute('allow', 'microphone; autoplay; fullscreen');
    f.src = /^\/[^\/]/.test(n.u || '') || n.u === '/' ? n.u : (dedans ? '/web/' : '/');
    f.addEventListener('load', function () {     // where the window is, kept; the page's own address follows the first window
      try { var cw = f.contentWindow, g = function () { try { var l = cw.location; if (l.origin !== location.origin) return;
              n.u = l.pathname + l.search + l.hash; tuilesGarder();
              if (feuilles(TUILES)[0] === n) { history.replaceState(null, '', n.u); document.title = cw.document.title; } } catch (e) {} };
            cw.addEventListener('hashchange', g); g(); } catch (e) {}
    });
    // ✥ drag onto another window: they swap places
    var bouger = el('button', 'o bouger', '✥'); bouger.type = 'button'; bouger.title = T('glisser sur une autre fenêtre pour les échanger');
    bouger.addEventListener('pointerdown', function (e) {
      e.preventDefault(); bouger.setPointerCapture(e.pointerId); var a = document.getElementById('c3-split'); a.classList.add('glisse'); v.classList.add('prise');
      var cible = null;
      var bouge = function (ev) { var t = document.elementFromPoint(ev.clientX, ev.clientY), w = t && t.closest && t.closest('#c3-split .vol');
        if (cible && cible !== w) cible.classList.remove('vise'); cible = w && w !== v ? w : null; if (cible) cible.classList.add('vise'); };
      var fin = function () {
        a.classList.remove('glisse'); v.classList.remove('prise'); if (cible) cible.classList.remove('vise');
        bouger.removeEventListener('pointermove', bouge); bouger.removeEventListener('pointerup', fin); bouger.removeEventListener('pointercancel', fin);
        if (!cible) return;
        var m = null; tuileVue.forEach(function (vv, ff) { if (vv === cible) m = ff; });
        if (!m) return;
        var t = { u: n.u, b: n.b, k: n.k }; n.u = m.u; n.b = m.b; n.k = m.k; m.u = t.u; m.b = t.b; m.k = t.k;
        anim.set(n, 'swapa'); anim.set(m, 'swapb'); var rc = place(cible);
        tuilesGarder(); tuilesRendre(); fete(rc, 'Tasty!');
      };
      bouger.addEventListener('pointermove', bouge); bouger.addEventListener('pointerup', fin); bouger.addEventListener('pointercancel', fin);
    });
    // mobile layout by default; « bureau » gives the desktop one (1280 px, scaled down)
    var lay = el('button', 'o lay'); lay.type = 'button';
    var echelle = function () {
      if (!n.b) { f.style.width = f.style.height = f.style.transform = ''; return; }
      var k = v.clientWidth / 1280; f.style.width = '1280px'; f.style.height = (v.clientHeight / k) + 'px'; f.style.transform = 'scale(' + k + ')';
    };
    var mettre = function () { f.name = (n.b ? 'c3-bureau' : 'c3-mobile') + ':' + n.k; lay.textContent = n.b ? 'mobile' : 'bureau';
      lay.title = n.b ? 'mise en page mobile' : 'mise en page bureau'; echelle(); };
    lay.addEventListener('click', function () { n.b = n.b ? 0 : 1; tuilesGarder(); mettre(); gelee(v); fete(place(v), 'Yummy!');
      try { f.contentWindow.location.reload(); } catch (e) {} });
    if (window.ResizeObserver) new ResizeObserver(echelle).observe(v);
    var ferme = el('button', 'o ferme', '✕'); ferme.type = 'button'; ferme.title = T('fermer cette fenêtre');
    ferme.addEventListener('click', function () { tuileFermer(n, v); });
    barre.appendChild(bouger); barre.appendChild(lay); barre.appendChild(ferme);
    var k = anim.get(n); if (k) { anim.delete(n); v.classList.add(k, 'irise'); setTimeout(function () { v.classList.remove(k, 'irise'); }, 900); }
    v.appendChild(f); v.appendChild(barre); mettre(); tuileVue.set(n, v); return v;
  }
  var cssTuiles = 'html.c3-split,html.c3-split body{overflow:hidden!important}html.c3-split #c3-nav{display:none!important}' +
    '#c3-split{position:fixed;inset:0;z-index:2000;display:flex;background:#001300}#c3-split>*{flex:1 1 0}' +
    '#c3-split .boite{display:flex;min-width:0;min-height:0}#c3-split .boite.v{flex-direction:row}#c3-split .boite.h{flex-direction:column}' +
    '#c3-split .vol{position:relative;min-width:0;min-height:0;overflow:hidden;transition:transform .25s,opacity .25s}' +
    '#c3-split iframe{width:100%;height:100%;border:0;display:block;transform-origin:0 0}' +
    '#c3-split.glisse iframe{pointer-events:none}' +
    '#c3-split .sep{flex:none;background:#75b44b;z-index:2}#c3-split .boite.v>.sep{width:8px;cursor:col-resize}#c3-split .boite.h>.sep{height:8px;cursor:row-resize}' +
    '#c3-split .sep:hover{background:#F28931}' +
    '#c3-split .outils{position:absolute;right:8px;bottom:8px;z-index:3;display:flex;gap:5px;opacity:.8}#c3-split .outils:hover{opacity:1}' +
    '#c3-split .o{height:26px;min-width:26px;padding:0 7px;border:2px solid #75b44b;background:#001300;color:#75b44b;font:700 12px/1 monospace;cursor:pointer}' +
    '#c3-split .o:hover{background:#75b44b;color:#001300}#c3-split .bouger{cursor:grab;touch-action:none}' +
    '#c3-split .ferme{border-color:#F28931;color:#F28931}#c3-split .ferme:hover{background:#F28931;color:#001300}' +
    '#c3-split .vol.prise{opacity:.55;outline:3px dashed #ffbc40;outline-offset:-3px}' +
    '#c3-split .vol.vise{outline:4px solid #15ada3;outline-offset:-4px;transform:scale(.97)}' +
    '#c3-split .vol.ecrase{opacity:.35;filter:grayscale(1)}' +
    '@keyframes c3drop{0%{transform:translateY(-60%) scale(.5);opacity:0}55%{transform:translateY(5%) scale(1.05,.95);opacity:1}75%{transform:translateY(-2%) scale(.98,1.02)}100%{transform:none}}' +
    '@keyframes c3jelly{0%{transform:none}25%{transform:scale(1.07,.93)}45%{transform:scale(.94,1.06)}65%{transform:scale(1.03,.97)}85%{transform:scale(.99,1.01)}100%{transform:none}}' +
    '@keyframes c3pop{0%{transform:none}35%{transform:scale(1.1) rotate(-4deg)}100%{transform:scale(.05) rotate(20deg);opacity:0}}' +
    '@keyframes c3swapa{0%{transform:translate(-14%,0) scale(.9)}50%{transform:translate(4%,0) scale(1.06,.94)}75%{transform:scale(.97,1.03)}100%{transform:none}}' +
    '@keyframes c3swapb{0%{transform:translate(14%,0) scale(.9)}50%{transform:translate(-4%,0) scale(1.06,.94)}75%{transform:scale(.97,1.03)}100%{transform:none}}' +
    '@keyframes c3bonbon{0%{transform:translate(-50%,-50%) scale(1)}100%{transform:translate(calc(-50% + var(--dx)),calc(-50% + var(--dy))) scale(.2) rotate(540deg);opacity:0}}' +
    '@keyframes c3mot{0%{transform:translate(-50%,-50%) scale(.2) rotate(-10deg);opacity:0}25%{transform:translate(-50%,-50%) scale(1.25) rotate(3deg);opacity:1}45%{transform:translate(-50%,-50%) scale(1)}100%{transform:translate(-50%,-110%) scale(1);opacity:0}}' +
    '@keyframes c3gonfle{0%{transform:scale(.12);border-radius:50%;opacity:0}35%{transform:scale(1.06,.94);border-radius:34%;opacity:1}55%{transform:scale(.95,1.05);border-radius:16%}75%{transform:scale(1.02,.98);border-radius:5%}100%{transform:none;border-radius:0}}' +
    '@keyframes c3boing{0%{transform:none}20%{transform:scale(.985,1.015);border-radius:14px}45%{transform:scale(1.012,.988);border-radius:22px}70%{transform:scale(.996,1.004);border-radius:8px}100%{transform:none;border-radius:0}}' +
    '@keyframes c3bpop{0%{transform:none}55%{transform:scale(1.05);border-radius:24%;opacity:1}100%{transform:scale(1.14);border-radius:50%;opacity:0}}' +
    '@keyframes c3irise{0%{opacity:0;filter:hue-rotate(0deg)}30%{opacity:1}100%{opacity:0;filter:hue-rotate(300deg)}}' +
    '#c3-split .vol::after{content:"";position:absolute;inset:0;pointer-events:none;opacity:0;border-radius:inherit;box-shadow:inset 0 0 0 3px rgba(58,213,255,.7),inset 0 0 22px rgba(255,79,163,.55),inset 0 0 60px rgba(255,210,63,.3);background:radial-gradient(ellipse at 22% 14%,rgba(255,255,255,.35),transparent 30%)}' +
    '#c3-split .vol.irise::after,#c3-split .vol.boing::after,#c3-split .vol.pop::after{animation:c3irise .85s ease-out}' +
    '#c3-split .vol.boing{animation:c3boing .7s ease-out}' +
    '#c3-split .vol.drop{animation:c3gonfle .75s cubic-bezier(.2,.9,.3,1.2)}#c3-split .vol.jelly{animation:c3jelly .6s ease-out}' +
    '#c3-split .vol.swapa{animation:c3swapa .6s ease-out}#c3-split .vol.swapb{animation:c3swapb .6s ease-out}' +
    '#c3-split .vol.pop{animation:c3bpop .3s ease-in forwards}' +
    '.c3-bonbon{position:fixed;z-index:2100;width:24px;height:24px;border-radius:50%;pointer-events:none;box-shadow:inset -3px -3px 0 rgba(0,0,0,.25),inset 2px 2px 0 rgba(255,255,255,.6);animation:c3bonbon 1.1s cubic-bezier(.15,.6,.35,1) forwards}' +
    '.c3-mot{position:fixed;z-index:2101;pointer-events:none;white-space:nowrap;font:400 64px/1 "Jersey 10",Hack,monospace;color:#ffd23f;text-shadow:3px 3px 0 #d6247a,-2px -2px 0 #3ad5ff,0 0 14px #ff4fa3;animation:c3mot 1.05s ease-out forwards}' +
    '.c3-bulle{position:fixed;z-index:2099;border-radius:50%;pointer-events:none;filter:hue-rotate(var(--t));background:radial-gradient(circle at 32% 28%,rgba(255,255,255,.95) 0 6%,rgba(255,255,255,.2) 11%,transparent 40%),radial-gradient(circle at 50% 50%,transparent 56%,rgba(58,213,255,.28) 70%,rgba(255,79,163,.42) 85%,rgba(255,210,63,.65) 100%);box-shadow:inset 0 0 7px rgba(255,255,255,.55),0 0 6px rgba(58,213,255,.35)}' +
    '.c3-plop{position:fixed;z-index:5000;border-radius:50%;pointer-events:none;border:2px solid rgba(255,255,255,.85)}' +
    '.c3-goutte{position:fixed;z-index:5000;width:5px;height:5px;border-radius:50%;pointer-events:none;background:rgba(200,240,255,.95)}' +
    '#c3-nav .splitm>ul{left:auto;right:0;min-width:250px}';
  var st2 = document.createElement('style'); st2.textContent = cssTuiles; document.head.appendChild(st2);
  addEventListener('resize', function () {      // only when crossing 900 px: rebuilding would reload every window
    if (CADRE) return; var la = !!document.getElementById('c3-split'); if (la !== !!(TUILES && tuilesPeut())) tuilesRendre(); });
  var old = document.getElementById('c3-auth'); if (old) old.remove();   // the two buttons the cookie banner used to add
  document.body.insertBefore(nav, document.body.firstChild);
  // THE ANDROID APP: a big orange banner on the home page (/, /en/, /de/), its APK served from /apk/. Class .fl: the
  // colour themes leave it as it is (orange in every theme).
  if (!MINI && /^\/(?:(?:en|de)\/)?(?:index\.html)?$/.test(location.pathname)) {
    var APK = '/apk/network-monitor-0.25.0.apk';
    var ab = document.createElement('a'); ab.id = 'c3-apk'; ab.className = 'fl'; ab.href = APK; ab.setAttribute('download', '');
    var at = {fr: ['📱 Nouveau : Network Monitor 0.25.0 pour Android', 'le banc dans ta poche, connexion c54x.org intégrée — télécharger l’APK (77 Mo)'],
              en: ['📱 New: Network Monitor 0.25.0 for Android', 'the bench in your pocket, c54x.org sign-in built in — download the APK (77 MB)'],
              de: ['📱 Neu: Network Monitor 0.25.0 für Android', 'der Prüfstand in der Tasche, c54x.org-Anmeldung eingebaut — APK herunterladen (77 MB)']}[LG] ;
    var ab1 = document.createElement('strong'); ab1.textContent = at[0];
    var ab2 = document.createElement('span'); ab2.textContent = at[1];
    ab.appendChild(ab1); ab.appendChild(ab2);
    var sa = document.createElement('style');
    sa.textContent = '#c3-apk{display:flex;flex-direction:column;align-items:center;gap:6px;margin:18px auto;max-width:980px;' +
      'padding:22px 26px;border-radius:16px;background:linear-gradient(135deg,#ff7a00,#ff9a1f);color:#111!important;' +
      'text-decoration:none!important;text-align:center;box-shadow:0 8px 28px rgba(255,122,0,.45);font-family:inherit;' +
      'border:3px solid #ffb35c;transition:transform .15s}#c3-apk:hover{transform:scale(1.02)}' +
      '#c3-apk strong{font-size:1.7em;line-height:1.2}#c3-apk span{font-size:1.1em;font-weight:600}' +
      '#c3-apk-qr{display:block;margin:-6px auto 18px;padding:10px 18px;border-radius:12px;border:2px solid #ff7a00;background:#fff3e6;color:#111;font:inherit;font-weight:600;cursor:pointer}' +
      '@media print{#c3-apk,#c3-apk-qr{display:none}}';
    document.head.appendChild(sa);
    document.body.insertBefore(ab, nav.nextSibling);
    // THE COUNTER: sign-ups and sign-ins on c54x.org (anonymous, counted by the Worker: /web/_auth/api/stats)
    var cp = document.createElement('div'); cp.id = 'c3-compteur'; cp.className = 'fl'; cp.hidden = true;
    var sc = document.createElement('style');
    sc.textContent = '#c3-compteur{display:flex;flex-wrap:wrap;justify-content:center;gap:10px 28px;margin:0 auto 18px;max-width:980px;padding:12px 20px;' +
      'border-radius:12px;border:2px solid #ff7a00;background:#1b1b1b;color:#eee;font-family:inherit;text-align:center}' +
      '#c3-compteur[hidden]{display:none}#c3-compteur b{display:block;font-size:1.6em;color:#ff9a1f;line-height:1.1}#c3-compteur small{font-size:.85em;opacity:.85}' +
      '@media print{#c3-compteur{display:none}}';
    document.head.appendChild(sc);
    // THE RASPBERRY PI 4 IMAGE (postmarketOS + Phosh): the same orange, under the APK's
    var rb = document.createElement('a'); rb.id = 'c3-rpi'; rb.className = 'fl'; rb.href = '/rpi/';
    var rt = {fr: ['🍓🍊 Nouveau : c54x.org sur Raspberry Pi 4 et Orange Pi 5 Max', 'images postmarketOS + Phosh, le nœud GSM sur la carte, appli c54x tel/SMS — télécharger les images'],
              en: ['🍓🍊 New: c54x.org on Raspberry Pi 4 and Orange Pi 5 Max', 'postmarketOS + Phosh images, the GSM node on the board, c54x tel/SMS app — download the images'],
              de: ['🍓🍊 Neu: c54x.org auf Raspberry Pi 4 und Orange Pi 5 Max', 'postmarketOS + Phosh Images, der GSM-Knoten auf der Platine, c54x Tel/SMS-App — Images herunterladen']}[LG];
    var rb1 = document.createElement('strong'); rb1.textContent = rt[0]; var rb2 = document.createElement('span'); rb2.textContent = rt[1];
    rb.appendChild(rb1); rb.appendChild(rb2);
    var sr = document.createElement('style');
    sr.textContent = '#c3-rpi{display:flex;flex-direction:column;align-items:center;gap:6px;margin:0 auto 18px;max-width:980px;' +
      'padding:18px 26px;border-radius:16px;background:linear-gradient(135deg,#ff7a00,#ff9a1f);color:#111!important;' +
      'text-decoration:none!important;text-align:center;box-shadow:0 8px 28px rgba(255,122,0,.45);font-family:inherit;' +
      'border:3px solid #ffb35c;transition:transform .15s}#c3-rpi:hover{transform:scale(1.02)}' +
      '#c3-rpi strong{font-size:1.5em;line-height:1.2}#c3-rpi span{font-size:1.05em;font-weight:600}@media print{#c3-rpi{display:none}}';
    document.head.appendChild(sr);
    ab.parentNode.insertBefore(rb, ab.nextSibling);
    ab.parentNode.insertBefore(cp, rb.nextSibling);
    var vue = ''; try { if (!sessionStorage.getItem('c3-vu')) { sessionStorage.setItem('c3-vu', '1'); vue = '?vue=1'; } } catch (e) {}
    fetch('/web/_auth/api/stats' + vue, {credentials: 'omit', cache: vue ? 'no-store' : 'default'}).then(function (r) { return r.ok ? r.json() : null; }).then(function (s) {
      if (!s) return;
      var L = {fr: ['vues aujourd’hui', 'vues cette semaine', 'comptes', 'inscriptions cette semaine', 'connexions cette semaine', 'connexions aujourd’hui'],
               en: ['views today', 'views this week', 'accounts', 'sign-ups this week', 'sign-ins this week', 'sign-ins today'],
               de: ['Aufrufe heute', 'Aufrufe diese Woche', 'Konten', 'Anmeldungen diese Woche', 'Logins diese Woche', 'Logins heute']}[LG];
      [[s.aujourdhui.vues, L[0]], [s.semaine.vues, L[1]], [s.comptes, L[2]], [s.semaine.inscriptions, L[3]], [s.semaine.connexions, L[4]], [s.aujourdhui.connexions, L[5]]].forEach(function (x) {
        var d = document.createElement('div'), n = document.createElement('b'), t = document.createElement('small');
        n.textContent = String(x[0] | 0); t.textContent = x[1]; d.appendChild(n); d.appendChild(t); cp.appendChild(d);
      });
      cp.hidden = false;
    }).catch(function () {});
    if (dedans) {
      var qb = document.createElement('button'); qb.type = 'button'; qb.id = 'c3-apk-qr'; qb.className = 'fl';
      qb.textContent = {fr: '📷 Déjà connecté ? Ouvre l’appli connectée : QR code', en: '📷 Signed in? Open the app signed in: QR code', de: '📷 Angemeldet? App angemeldet öffnen: QR-Code'}[LG] || '📷 QR code';
      qb.addEventListener('click', qrOuvrir);
      document.body.insertBefore(qb, ab.nextSibling);
    }
  }
  if (CADRE && !MINI) {   // a narrow window of the split: the band wraps onto more lines, the page starts below it
    var hauteur = function () { document.body.style.setProperty('margin-top', nav.offsetHeight + 'px', 'important');
      document.documentElement.style.setProperty('scroll-padding-top', (nav.offsetHeight + 12) + 'px'); };
    if (window.ResizeObserver) new ResizeObserver(hauteur).observe(nav); else addEventListener('resize', hauteur);
    hauteur();
  }
  themeMettre();
  if (!CADRE) { TUILES = tuilesLire(); tuilesRendre(); }

  // [2026-12-17] THE APP'S SIGN-IN QR CODE, signed in on the site: the Worker (_auth/app/qr) draws a one-time
  // jeton of 2 minutes; scanned by the phone, Network Monitor opens signed in as this account.
  function qrOuvrir() {
    var TQ = {fr: ['Ouvre l’appli Network Monitor connectée', 'Scanne avec l’appareil photo du téléphone (ou « Scanner le QR code de la console » dans l’appli). Une seule fois, 2 minutes ; ne le montre à personne.', 'expire dans ', 'nouveau code', 'fermer', 'QR code indisponible : reconnecte-toi', 'pas encore l’appli ? télécharger l’APK'],
              en: ['Open Network Monitor signed in', 'Scan with the phone camera (or “Scan the console QR code” in the app). Once only, 2 minutes; show it to nobody.', 'expires in ', 'new code', 'close', 'QR code unavailable: sign in again', 'no app yet? download the APK'],
              de: ['Network Monitor angemeldet öffnen', 'Mit der Handykamera scannen (oder „QR-Code der Konsole scannen“ in der App). Einmalig, 2 Minuten; niemandem zeigen.', 'läuft ab in ', 'neuer Code', 'schließen', 'QR-Code nicht verfügbar: neu anmelden', 'noch keine App? APK herunterladen']}[LG] || null;
    TQ = TQ || {}; if (!TQ[0]) TQ = ['Ouvre l’appli Network Monitor connectée', '', 'expire dans ', 'nouveau code', 'fermer', 'QR code indisponible', 'télécharger l’APK'];
    var old = document.getElementById('c3-qr'); if (old) old.remove();
    var fond = document.createElement('div'); fond.id = 'c3-qr';
    fond.style.cssText = 'position:fixed;inset:0;z-index:2000;background:rgba(0,0,0,.6);display:flex;align-items:center;justify-content:center';
    var bo = document.createElement('div');
    bo.style.cssText = 'background:#fff;color:#111;border:3px solid #ff7a00;border-radius:16px;padding:18px 22px;max-width:360px;text-align:center;font-family:inherit';
    var h = document.createElement('b'); h.textContent = '📱 ' + TQ[0];
    var im = document.createElement('div'); im.style.cssText = 'width:240px;height:240px;margin:12px auto;background:#fff';
    var p = document.createElement('p'); p.style.cssText = 'margin:6px 0;font-size:.9em'; p.textContent = TQ[1];
    var et = document.createElement('div'); et.style.cssText = 'font-family:monospace;margin:6px 0';
    var dl = document.createElement('a'); dl.href = '/apk/'; dl.textContent = TQ[6]; dl.style.cssText = 'display:block;margin:6px 0;color:#c45c00';
    var bn = document.createElement('button'), bf = document.createElement('button');
    bn.type = bf.type = 'button'; bn.textContent = TQ[3]; bf.textContent = TQ[4];
    [bn, bf].forEach(function (b) { b.style.cssText = 'margin:4px;padding:6px 14px;border-radius:8px;border:2px solid #ff7a00;background:#ff7a00;color:#111;font:inherit;cursor:pointer'; });
    bo.appendChild(h); bo.appendChild(im); bo.appendChild(et); bo.appendChild(p); bo.appendChild(dl); bo.appendChild(bn); bo.appendChild(bf);
    fond.appendChild(bo); document.body.appendChild(fond);
    var fin = 0, tours = 0, minu = null;
    function fermer() { clearInterval(minu); fond.remove(); document.removeEventListener('keydown', esc); }
    function esc(e) { if (e.key === 'Escape') fermer(); }
    function compter() {
      var r = Math.round((fin - Date.now()) / 1000);
      if (r <= 0) { im.replaceChildren(); et.textContent = ''; clearInterval(minu); minu = null; if (tours < 5 && !document.hidden) tirer(); return; }
      et.textContent = TQ[2] + r + ' s';
    }
    function tirer() {
      et.textContent = '...';
      fetch('/web/_auth/app/qr', {credentials: 'same-origin', cache: 'no-store'}).then(function (r) { return r.json(); }).then(function (d) {
        if (!d.ok || !/^<svg[\s>]/.test(d.svg || '')) { et.textContent = TQ[5]; return; }
        im.innerHTML = d.svg; var sv = im.querySelector('svg'); if (sv) { sv.setAttribute('width', '240'); sv.setAttribute('height', '240'); }
        fin = d.expires; tours++; if (!minu) minu = setInterval(compter, 1000); compter();
      }).catch(function () { et.textContent = TQ[5]; });
    }
    bn.addEventListener('click', function () { tours = 0; tirer(); });
    bf.addEventListener('click', fermer);
    fond.addEventListener('click', function (e) { if (e.target === fond) fermer(); });
    document.addEventListener('keydown', esc);
    tirer();
  }
})();
