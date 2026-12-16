#!/usr/bin/env python3
"""tools/about-visite.py [PAGE] - the big orange « visit console » (eyes that follow the pointer) above the intro of the
home page: signed in (marker cookie c54x_in), the console; otherwise the visitor's way in (read only, no mail). Idempotent."""
import re, sys
p = sys.argv[1] if len(sys.argv) > 1 else "about/index.html"
B = r'''<!--c3-visite--><style>
.c3-visite{display:inline-flex;align-items:center;gap:16px;margin:0 0 1.2em;padding:14px 26px;background:#F28931;color:#001300!important;
  font:400 3rem/1 "Jersey 10",Hack,monospace;text-decoration:none!important;border:0!important;box-shadow:8px 8px 0 #75b44b;transition:transform .12s}
.c3-visite:hover{background:#FAB93E;transform:translate(-2px,-2px)}
.c3-visite small{display:block;font:700 .85rem/1.3 Hack,monospace;color:#031202}
.c3-visite .yeux{display:inline-flex;gap:6px;flex:none}
.c3-visite .yeux i{position:relative;width:40px;height:46px;border-radius:50%;background:#fff;border:3px solid #001300;animation:c3-cligne2 4.5s infinite}
.c3-visite .yeux b{position:absolute;left:50%;top:50%;width:17px;height:17px;margin:-8.5px 0 0 -8.5px;border-radius:50%;background:#001300;transition:transform .08s}
@keyframes c3-cligne2{0%,93%,100%{transform:scaleY(1)}96%{transform:scaleY(.1)}}
@media(max-width:600px){.c3-visite{font-size:2.2rem;padding:10px 16px}}
.c3-yeux-vol{display:inline-flex;gap:6px;filter:drop-shadow(4px 6px 0 rgba(0,0,0,.45))}
.c3-yeux-vol i{position:relative;width:40px;height:46px;border-radius:50%;background:#fff;border:3px solid #001300}
.c3-visite .yeux{position:relative}
.c3-visite .yeux.etonne i{transform:scale(1.12,1.22);transition:transform .12s cubic-bezier(.3,1.8,.5,1);animation:none}
.c3-visite .yeux.etonne b{width:9px;height:9px;margin:-4.5px 0 0 -4.5px}
.c3-visite .yeux.etonne::after{content:"!";position:absolute;right:-12px;top:-16px;font:700 20px/1 Hack,monospace;color:#001300;animation:c3-hop .3s ease-out}
@keyframes c3-hop{from{transform:translateY(6px) scale(.3);opacity:0}}
.c3-yeux-vol{position:fixed}
.c3-yeux-vol .bulle{position:absolute;left:50%;bottom:calc(100% + 16px);transform:translateX(-30%);white-space:nowrap;max-width:none;padding:6px 10px;background:#fff;color:#001300;
  border:3px solid #001300;border-radius:14px;font:700 14px/1.2 Hack,monospace;box-shadow:3px 3px 0 #F28931}
.c3-yeux-vol .bulle::after{content:"";position:absolute;left:24%;top:100%;border:9px solid transparent;border-top-color:#001300}
.c3-yeux-vol.deni b{transform:translate(7px,-8px)!important}
.c3-yeux-vol.nego{animation:c3-supplie .6s ease-in-out infinite}
@keyframes c3-supplie{50%{transform:translateY(-6px)}}
.c3-yeux-vol.nego b{width:24px;height:24px;margin:-12px 0 0 -12px;transform:translate(0,-6px)!important}
.c3-yeux-vol.nego b::after{content:"";position:absolute;left:4px;top:4px;width:7px;height:7px;border-radius:50%;background:#fff}
.c3-yeux-vol.depr{filter:grayscale(.7) drop-shadow(4px 6px 0 rgba(0,0,0,.45))}
.c3-yeux-vol.depr i{background:#d5dbe6;overflow:visible}
.c3-yeux-vol.depr i::before{content:"";position:absolute;left:-3px;right:-3px;top:-3px;height:58%;background:#0b2a0b;border-radius:50% 50% 12% 12%;z-index:1}
.c3-yeux-vol.depr b{transform:translate(0,9px)!important}
.c3-yeux-vol.depr i:first-child::after{content:"";position:absolute;left:4px;top:70%;width:8px;height:12px;background:#3ad5ff;border-radius:50% 50% 50% 50%/60% 60% 40% 40%;animation:c3-larme 1.1s ease-in infinite}
@keyframes c3-larme{from{transform:translateY(0);opacity:1}to{transform:translateY(34px);opacity:0}}
.c3-yeux-vol.depr .bulle{color:#4a5a6a;font-style:italic}
.c3-yeux-vol.accept{animation:c3-supplie 1.6s ease-in-out infinite}
.c3-yeux-vol.soleil .bulle{background:#F28931;font-size:18px}.c3-yeux-vol.soleil::before{content:"";position:absolute;left:36px;right:36px;top:12px;height:5px;background:#111}
.c3-yeux-vol.soleil i{background:linear-gradient(160deg,#3a3a3a 0%,#050505 55%);border-color:#000;border-radius:18% 18% 50% 50%;height:38px;margin-top:6px;transition:all .15s}
.c3-yeux-vol.soleil i::after{content:"";position:absolute;left:7px;top:6px;width:12px;height:6px;border-radius:50%;background:rgba(255,255,255,.75);transform:rotate(-20deg)}
.c3-yeux-vol.soleil b{opacity:0}
.c3-yeux-vol.colere{animation:c3-rage .09s infinite}
@keyframes c3-rage{0%{transform:translate(0,0) rotate(0)}25%{transform:translate(-2px,1px) rotate(-2deg)}50%{transform:translate(2px,-1px) rotate(1deg)}75%{transform:translate(-1px,-2px) rotate(2deg)}}
.c3-yeux-vol.colere i{background:radial-gradient(circle,#fff 30%,#ffb3a8 75%,#ff5a4a 100%);border-color:#7a0000}
.c3-yeux-vol.colere i::before{content:"";position:absolute;top:-12px;left:-4px;width:46px;height:8px;background:#F28931;border:2px solid #001300;border-radius:3px}
.c3-yeux-vol.colere i:first-child::before{transform:rotate(22deg)}.c3-yeux-vol.colere i:last-child::before{transform:rotate(-22deg)}
.c3-yeux-vol.colere b{width:11px;height:11px;margin:-5.5px 0 0 -5.5px;background:#2a0000}
.c3-yeux-vol b{position:absolute;left:50%;top:50%;width:17px;height:17px;margin:-8.5px 0 0 -8.5px;border-radius:50%;background:#001300}
#c3-40c3{position:fixed;inset:0;z-index:2500;background:rgba(0,19,0,.82);display:flex;flex-direction:column;padding:4vh 4vw;box-sizing:border-box;animation:c3-40in .35s cubic-bezier(.3,1.3,.5,1)}
#c3-40c3.part{animation:c3-40out .25s ease-in forwards}
@keyframes c3-40in{from{transform:scale(.3) rotate(-6deg);opacity:0}}@keyframes c3-40out{to{transform:scale(.3) rotate(6deg);opacity:0}}
#c3-40c3 .barre{display:flex;align-items:center;justify-content:space-between;background:#75b44b;color:#001300;font:400 1.6rem/1 "Jersey 10",Hack,monospace;padding:6px 6px 6px 14px}
#c3-40c3 .barre button{font:700 18px/1 Hack,monospace;background:#001300;color:#75b44b;border:0;width:34px;height:30px;cursor:pointer}
#c3-40c3 .cadre{position:relative;flex:1;border:3px solid #75b44b;border-top:0;background:#e1f0d6}
#c3-40c3 iframe{width:100%;height:100%;border:0;display:block}
#c3-40c3 .yeux.gros{position:absolute;left:clamp(90px,10%,150px);top:48px;display:inline-flex;gap:8px;pointer-events:none}
#c3-40c3 .yeux.gros i{position:relative;width:54px;height:62px;border-radius:50%;background:#fff;border:4px solid #001300;animation:c3-cligne2 4.5s infinite}
#c3-40c3 .toque{position:absolute;left:50%;top:-30px;width:86px;height:14px;margin-left:-43px;background:#111;transform:perspective(90px) rotateX(48deg) translateY(-60px);opacity:0;transition:all .6s cubic-bezier(.3,1.5,.5,1)}
#c3-40c3 .toque::before{content:"";position:absolute;left:24px;top:10px;width:38px;height:18px;background:#111;border-radius:0 0 6px 6px}
#c3-40c3 .toque::after{content:"";position:absolute;right:6px;top:6px;width:3px;height:26px;background:#ffd23f;box-shadow:0 26px 0 2px #ffd23f}
#c3-40c3.remise .toque{opacity:1;transform:perspective(90px) rotateX(48deg)}
#c3-40c3 .diplome{position:absolute;left:30px;top:70px;width:230px;padding:14px 14px 18px;background:#fff8e1;color:#3a2a00;border:3px double #b8860b;
  box-shadow:4px 6px 0 rgba(0,0,0,.35);text-align:center;font:13px/1.35 Hack,monospace;transform:scale(.1) rotate(-30deg);opacity:0;pointer-events:none;z-index:2}
#c3-40c3 .diplome em{display:block;font:400 30px/1 "Jersey 10",Hack,monospace;font-style:normal;letter-spacing:2px;color:#7a5200}
#c3-40c3 .diplome strong{display:block;margin:6px 0;font:400 28px/1 "Jersey 10",Hack,monospace;color:#75b44b;text-shadow:1px 1px 0 #001300}
#c3-40c3 .diplome .univ{display:block;margin:4px 0 2px;font:italic 11px/1.3 Georgia,serif;color:#5a4200;letter-spacing:.5px}
#c3-40c3 .diplome .univ b{font:700 15px/1.2 Georgia,serif;font-style:italic;letter-spacing:1px;text-transform:uppercase}
#c3-40c3 .diplome .sceau{position:absolute;right:-14px;bottom:-14px;width:44px;height:44px;border-radius:50%;background:#c0392b;color:#fff;font:700 15px/44px Hack,monospace;font-style:normal;box-shadow:0 0 0 4px #e74c3c inset}
#c3-40c3.remise .diplome{animation:c3-tendre 1.4s cubic-bezier(.3,1.3,.5,1) .5s forwards}
@keyframes c3-tendre{0%{transform:translate(0,0) scale(.1) rotate(-30deg);opacity:0}30%{opacity:1}100%{transform:translate(clamp(120px,9vw,200px),90px) scale(1) rotate(-4deg);opacity:1}}
#c3-40c3 .ovation{position:absolute;left:50%;top:42%;transform:translate(-50%,-50%) scale(.2);opacity:0;padding:14px 26px;background:#001300;color:#ffd23f;border:3px solid #75b44b;
  font:400 clamp(28px,4vw,54px)/1 "Jersey 10",Hack,monospace;white-space:nowrap;box-shadow:8px 8px 0 #F28931;pointer-events:none;z-index:3}
#c3-40c3.remise .ovation{animation:c3-ovation 3.2s ease-out 1.6s forwards}
@keyframes c3-ovation{0%{transform:translate(-50%,-50%) scale(.2);opacity:0}15%{transform:translate(-50%,-50%) scale(1.1) rotate(-2deg);opacity:1}25%{transform:translate(-50%,-50%) scale(1) rotate(0)}80%{opacity:1}100%{transform:translate(-50%,-80%);opacity:0}}
#c3-40c3 .confetti{position:absolute;top:-12px;width:9px;height:14px;pointer-events:none;z-index:4;animation:c3-confetti 2.5s linear forwards;opacity:.95}
@keyframes c3-confetti{to{transform:translateY(calc(100vh - 8vh)) rotate(var(--r));opacity:.2}}
#c3-40c3 .yeux.gros b{position:absolute;left:50%;top:50%;width:23px;height:23px;margin:-11.5px 0 0 -11.5px;border-radius:50%;background:#001300;transition:transform .08s}
</style>
<a class="c3-visite" id="c3-visite-accueil" href="/web/_auth/visiteur"><span class="yeux" aria-hidden="true"><i><b></b></i><i><b></b></i></span><span>visit console<small>no need for a mail: read only as a visitor, or your own console when signed in</small></span></a>
<script>(function () {
  var a = document.getElementById('c3-visite-accueil'); if (!a) return;
  if (/(?:^|;\s*)c54x_in=1/.test(document.cookie)) { a.href = '/web/'; a.querySelector('small').textContent = 'signed in: your console'; }
  // pupils that look at a point (x, y of the window)
  function regarder(pp, x, y) { pp.forEach(function (p) { var r = p.parentNode.getBoundingClientRect(), dx = x - (r.left + r.width / 2), dy = y - (r.top + r.height / 2),
      d = Math.hypot(dx, dy) || 1, k = Math.min(r.width * .27, d / 12); p.style.transform = 'translate(' + (dx / d * k) + 'px,' + (dy / d * k) + 'px)'; }); }
  var yeux = a.querySelector('.yeux'), pup = a.querySelectorAll('.yeux b'), vol = null, fen = null;
  document.addEventListener('pointermove', function (e) { if (!vol) regarder(pup, e.clientX, e.clientY); });

  // THE EASTER EGG (hidden): the eyes can be pulled out of the button. Dropped on the 40C3 ticket further down the page,
  // they open the 40C3 in a window of this site, and go on watching there. Dropped anywhere else, they fly home.
  var y0page = 0, dernierY = 0, sur40 = false;
  var DEUIL = [['deni', 'on n\u2019a pas boug\u00e9. on est toujours dans le bouton.'], ['colere', 'L\u00c2CHE-MOI !!'],
               ['nego', 'ok\u2026 et si je regarde juste la console, tu me reposes ?'], ['depr', '\u00e0 quoi bon\u2026'],
               ['accept', 'bon. emm\u00e8ne-moi o\u00f9 tu veux.']];
  function etape() {
    if (!vol) return;
    var b = billet(), yb = b ? b.getBoundingClientRect().top + scrollY : y0page + 4000,
        f = (dernierY + scrollY - y0page) / Math.max(200, yb - y0page),       // 0 at the button, 1 at the ticket
        k = Math.max(0, Math.min(DEUIL.length - 1, Math.floor(f * DEUIL.length))), e = sur40 ? ['soleil', 'c3 \ud83d\ude0e'] : DEUIL[k];
    ['deni', 'colere', 'nego', 'depr', 'accept', 'soleil'].forEach(function (c) { vol.classList.toggle(c, c === e[0]); });
    var bu = vol.querySelector('.bulle'); if (bu.textContent !== e[1]) bu.textContent = e[1];
  }
  function billet() { return document.querySelector('img[src*="40c3-ticket"]'); }
  yeux.style.cursor = 'grab'; yeux.style.touchAction = 'none';
  yeux.addEventListener('click', function (e) { if (yeux.dataset.tire) { e.preventDefault(); e.stopPropagation(); delete yeux.dataset.tire; } }, true);
  a.addEventListener('click', function (e) { if (yeux.dataset.tire) { e.preventDefault(); delete yeux.dataset.tire; } });
  // BUBBLES (window.c3Bulles, from c3-nav.js): a stream while the pointer is on the button, a burst on a click
  var B = function (x, y, n, o) { if (window.c3Bulles) window.c3Bulles(x, y, n, o); }, flux = null;
  a.addEventListener('pointerenter', function () { if (flux) return; flux = setInterval(function () { var r = a.getBoundingClientRect();
    B(r.left + 20 + Math.random() * (r.width - 40), r.top + 6, 1, { taille: 22, monte: 120, ecart: 80 }); }, 160); });
  a.addEventListener('pointerleave', function () { clearInterval(flux); flux = null; });
  a.addEventListener('click', function () { if (yeux.dataset.tire) return; var r = a.getBoundingClientRect();
    B(r.left + r.width / 2, r.top + r.height / 2, 24, { zone: r.width * .8, taille: 30, monte: 200, ecart: 220, cadence: 15 }); });
  var traine = 0;
  yeux.addEventListener('pointerdown', function (e) {
    e.preventDefault(); var x0 = e.clientX, y0 = e.clientY, r0 = yeux.getBoundingClientRect(), parti = false;
    yeux.classList.add('etonne');                    // grabbed: discreetly, they are surprised
    yeux.setPointerCapture(e.pointerId);
    var bouge = function (ev) {
      if (!parti && Math.hypot(ev.clientX - x0, ev.clientY - y0) < 8) return;
      if (!parti) { parti = true; yeux.dataset.tire = '1'; vol = yeux.cloneNode(true); vol.className = 'yeux c3-yeux-vol';
        vol.style.cssText = 'position:fixed;z-index:3000;pointer-events:none;left:' + r0.left + 'px;top:' + r0.top + 'px;transition:none';
        vol.classList.remove('etonne'); var bu = document.createElement('span'); bu.className = 'bulle'; vol.appendChild(bu);
        document.body.appendChild(vol); yeux.style.visibility = 'hidden';
        // pulled out of their button, they go through the five stages of grief as they are taken DOWN the page, towards the ticket
        y0page = r0.top + scrollY; addEventListener('scroll', etape, { passive: true }); }
      dernierY = ev.clientY;
      if (Date.now() - traine > 90) { traine = Date.now();     // a trail of bubbles behind them (tears, in the depression)
        var dep = vol.classList.contains('depr'); B(ev.clientX, ev.clientY + (dep ? 10 : 0), dep ? 2 : 1, { taille: dep ? 12 : 20, monte: dep ? -60 : 90, ecart: 50, passif: 1, z: 3001 }); }
      vol.style.left = (r0.left + ev.clientX - x0) + 'px'; vol.style.top = (r0.top + ev.clientY - y0) + 'px';
      var b = billet(), vp = vol.querySelectorAll('b');                  // in flight they look for the ticket
      if (b) { var rb = b.getBoundingClientRect(); regarder(vp, rb.left + rb.width / 2, rb.top + rb.height / 2);
        var sur = ev.clientX >= rb.left && ev.clientX <= rb.right && ev.clientY >= rb.top && ev.clientY <= rb.bottom;
        b.style.outline = sur ? '4px dashed #F28931' : ''; sur40 = sur; etape(); }   // over the ticket: sunglasses
    };
    var fin = function (ev) {
      removeEventListener('scroll', etape); yeux.classList.remove('etonne');
      yeux.removeEventListener('pointermove', bouge); yeux.removeEventListener('pointerup', fin); yeux.removeEventListener('pointercancel', fin);
      if (!parti) return;
      var b = billet(), rb = b && b.getBoundingClientRect(); if (b) b.style.outline = '';
      var dessus = rb && ev.clientX >= rb.left && ev.clientX <= rb.right && ev.clientY >= rb.top && ev.clientY <= rb.bottom;
      var v = vol; vol = null;
      if (dessus) { B(ev.clientX, ev.clientY, 30, { zone: 120, taille: 30, monte: 220, ecart: 260, cadence: 12, z: 2600 });
        v.remove(); yeux.style.visibility = ''; ouvrir(); return; }
      v.style.transition = 'left .45s cubic-bezier(.3,1.4,.5,1),top .45s cubic-bezier(.3,1.4,.5,1)';   // back home, with a bounce
      var rr = yeux.getBoundingClientRect(); v.style.left = rr.left + 'px'; v.style.top = rr.top + 'px';
      setTimeout(function () { v.remove(); yeux.style.visibility = ''; }, 480);
    };
    yeux.addEventListener('pointermove', bouge); yeux.addEventListener('pointerup', fin); yeux.addEventListener('pointercancel', fin);
  });

  // the 40C3 window: an iframe of THIS site (/about/40c3.html: events.ccc.de refuses frames, so a capture of it there,
  // a click opens the real site), and the eyes on top, next to the congress's own little eyes, watching the pointer
  function ouvrir() {
    if (fen) return;
    fen = document.createElement('div'); fen.id = 'c3-40c3'; fen.setAttribute('role', 'dialog'); fen.setAttribute('aria-label', '40C3');
    fen.innerHTML = '<div class="barre"><span>40C3 · Model Citizens · 27-30.12.2026 · Hamburg Messe</span><button type="button" aria-label="fermer">✕</button></div>' +
      '<div class="cadre"><iframe src="/about/40c3.html" title="40C3, aperçu du site officiel"></iframe>' +
      '<span class="yeux gros" aria-hidden="true"><span class="toque"></span><i><b></b></i><i><b></b></i></span>' +
      '<div class="diplome" role="img" aria-label="Diplôme de citoyen modèle, 40C3"><em>DIPLÔME</em><small class="univ">Université<br><b>E Pluribus Unum</b></small><strong>Model Citizen</strong>' +
      '<span>décerné aux yeux de c54x.org<br>40C3 · Hamburg · 27-30.12.2026</span><i class="sceau">c3</i></div>' +
      '<div class="ovation">🎓 félicitations, citoyens modèles !</div></div>';
    document.body.appendChild(fen);
    // THE GRADUATION: the congress's mascot (top left of the capture) hands them their diploma, cap on, confetti
    setTimeout(function () { if (!fen) return; fen.classList.add('remise');
      for (var j = 0; j < 4; j++) setTimeout(function () { if (fen) B(innerWidth * (.15 + Math.random() * .7), innerHeight - 30, 14, { zone: 160, taille: 40, monte: innerHeight * .5, ecart: 200, cadence: 30, z: 2600 }); }, j * 500);
      var cad = fen.querySelector('.cadre'), cols = ['#75b44b', '#F28931', '#ffd23f', '#3ad5ff', '#ff4fa3', '#fff'];
      for (var i = 0; i < 70; i++) { var c = document.createElement('span'); c.className = 'confetti';
        c.style.left = (Math.random() * 100) + '%'; c.style.background = cols[i % cols.length];
        c.style.animationDelay = (Math.random() * 1.2) + 's'; c.style.animationDuration = (1.8 + Math.random() * 1.6) + 's';
        c.style.setProperty('--r', (Math.random() * 900 - 450) + 'deg'); cad.appendChild(c); }
    }, 700);
    var gp = fen.querySelectorAll('.yeux b'), f = fen.querySelector('iframe');
    var suivre = function (e) { regarder(gp, e.clientX, e.clientY); };
    document.addEventListener('pointermove', suivre);
    f.addEventListener('load', function () {          // the same site: the pointer over the frame is followed too
      try { f.contentDocument.addEventListener('pointermove', function (e) { var r = f.getBoundingClientRect(); regarder(gp, r.left + e.clientX, r.top + e.clientY); }); } catch (er) {}
    });
    var fermer = function () { document.removeEventListener('pointermove', suivre); document.removeEventListener('keydown', cle); fen.classList.add('part');
      var x = fen; fen = null; setTimeout(function () { x.remove(); }, 250); };
    var cle = function (e) { if (e.key === 'Escape') fermer(); };
    fen.querySelector('.barre button').addEventListener('click', fermer); document.addEventListener('keydown', cle);
    fen.addEventListener('click', function (e) { if (e.target === fen) fermer(); });
  }
})();</script><!--/c3-visite-->
'''
s = open(p, encoding="utf-8").read()
s = re.sub(r'<!--c3-visite-->.*?<!--/c3-visite-->\n?', '', s, flags=re.S)
i = s.index('<!--c3-mod--><section id="intro"')
open(p, "w", encoding="utf-8").write(s[:i] + B + s[i:]); print("visite:", p)
