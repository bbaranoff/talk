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
.c3-yeux-vol{position:fixed}.c3-yeux-vol.soleil::before{content:"";position:absolute;left:36px;right:36px;top:12px;height:5px;background:#111}
.c3-yeux-vol.soleil i{background:linear-gradient(160deg,#3a3a3a 0%,#050505 55%);border-color:#000;border-radius:18% 18% 50% 50%;height:38px;margin-top:6px;transition:all .15s}
.c3-yeux-vol.soleil i::after{content:"";position:absolute;left:7px;top:6px;width:12px;height:6px;border-radius:50%;background:rgba(255,255,255,.75);transform:rotate(-20deg)}
.c3-yeux-vol.soleil b{opacity:0}
.c3-yeux-vol b{position:absolute;left:50%;top:50%;width:17px;height:17px;margin:-8.5px 0 0 -8.5px;border-radius:50%;background:#001300}
#c3-40c3{position:fixed;inset:0;z-index:2500;background:rgba(0,19,0,.82);display:flex;flex-direction:column;padding:4vh 4vw;box-sizing:border-box;animation:c3-40in .35s cubic-bezier(.3,1.3,.5,1)}
#c3-40c3.part{animation:c3-40out .25s ease-in forwards}
@keyframes c3-40in{from{transform:scale(.3) rotate(-6deg);opacity:0}}@keyframes c3-40out{to{transform:scale(.3) rotate(6deg);opacity:0}}
#c3-40c3 .barre{display:flex;align-items:center;justify-content:space-between;background:#75b44b;color:#001300;font:400 1.6rem/1 "Jersey 10",Hack,monospace;padding:6px 6px 6px 14px}
#c3-40c3 .barre button{font:700 18px/1 Hack,monospace;background:#001300;color:#75b44b;border:0;width:34px;height:30px;cursor:pointer}
#c3-40c3 .cadre{position:relative;flex:1;border:3px solid #75b44b;border-top:0;background:#e1f0d6}
#c3-40c3 iframe{width:100%;height:100%;border:0;display:block}
#c3-40c3 .yeux.gros{position:absolute;left:clamp(90px,10%,150px);top:22px;display:inline-flex;gap:8px;pointer-events:none}
#c3-40c3 .yeux.gros i{position:relative;width:54px;height:62px;border-radius:50%;background:#fff;border:4px solid #001300;animation:c3-cligne2 4.5s infinite}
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
  function billet() { return document.querySelector('img[src*="40c3-ticket"]'); }
  yeux.style.cursor = 'grab'; yeux.style.touchAction = 'none';
  yeux.addEventListener('click', function (e) { if (yeux.dataset.tire) { e.preventDefault(); e.stopPropagation(); delete yeux.dataset.tire; } }, true);
  a.addEventListener('click', function (e) { if (yeux.dataset.tire) { e.preventDefault(); delete yeux.dataset.tire; } });
  yeux.addEventListener('pointerdown', function (e) {
    e.preventDefault(); var x0 = e.clientX, y0 = e.clientY, r0 = yeux.getBoundingClientRect(), parti = false;
    yeux.setPointerCapture(e.pointerId);
    var bouge = function (ev) {
      if (!parti && Math.hypot(ev.clientX - x0, ev.clientY - y0) < 8) return;
      if (!parti) { parti = true; yeux.dataset.tire = '1'; vol = yeux.cloneNode(true); vol.className = 'yeux c3-yeux-vol';
        vol.style.cssText = 'position:fixed;z-index:3000;pointer-events:none;left:' + r0.left + 'px;top:' + r0.top + 'px;transition:none';
        document.body.appendChild(vol); yeux.style.visibility = 'hidden'; }
      vol.style.left = (r0.left + ev.clientX - x0) + 'px'; vol.style.top = (r0.top + ev.clientY - y0) + 'px';
      var b = billet(), vp = vol.querySelectorAll('b');                  // in flight they look for the ticket
      if (b) { var rb = b.getBoundingClientRect(); regarder(vp, rb.left + rb.width / 2, rb.top + rb.height / 2);
        var sur = ev.clientX >= rb.left && ev.clientX <= rb.right && ev.clientY >= rb.top && ev.clientY <= rb.bottom;
        b.style.outline = sur ? '4px dashed #F28931' : ''; vol.classList.toggle('soleil', sur); }   // over the ticket: sunglasses
    };
    var fin = function (ev) {
      yeux.removeEventListener('pointermove', bouge); yeux.removeEventListener('pointerup', fin); yeux.removeEventListener('pointercancel', fin);
      if (!parti) return;
      var b = billet(), rb = b && b.getBoundingClientRect(); if (b) b.style.outline = '';
      var dessus = rb && ev.clientX >= rb.left && ev.clientX <= rb.right && ev.clientY >= rb.top && ev.clientY <= rb.bottom;
      var v = vol; vol = null;
      if (dessus) { v.remove(); yeux.style.visibility = ''; ouvrir(); return; }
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
      '<span class="yeux gros" aria-hidden="true"><i><b></b></i><i><b></b></i></span></div>';
    document.body.appendChild(fen);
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
