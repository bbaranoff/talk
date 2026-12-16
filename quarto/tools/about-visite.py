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
</style>
<a class="c3-visite" id="c3-visite-accueil" href="/web/_auth/visiteur"><span class="yeux" aria-hidden="true"><i><b></b></i><i><b></b></i></span><span>visit console<small>no need for a mail: read only as a visitor, or your own console when signed in</small></span></a>
<script>(function () {
  var a = document.getElementById('c3-visite-accueil'); if (!a) return;
  if (/(?:^|;\s*)c54x_in=1/.test(document.cookie)) { a.href = '/web/'; a.querySelector('small').textContent = 'signed in: your console'; }
  var pup = a.querySelectorAll('.yeux b');
  document.addEventListener('pointermove', function (e) {
    pup.forEach(function (p) { var r = p.parentNode.getBoundingClientRect(), dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2),
      d = Math.hypot(dx, dy) || 1, k = Math.min(11, d / 12); p.style.transform = 'translate(' + (dx / d * k) + 'px,' + (dy / d * k) + 'px)'; });
  });
})();</script><!--/c3-visite-->
'''
s = open(p, encoding="utf-8").read()
s = re.sub(r'<!--c3-visite-->.*?<!--/c3-visite-->\n?', '', s, flags=re.S)
i = s.index('<!--c3-mod--><section id="intro"')
open(p, "w", encoding="utf-8").write(s[:i] + B + s[i:]); print("visite:", p)
