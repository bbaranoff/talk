#!/usr/bin/env python3
"""tools/about-slides.py [--shoot] - slides of the talk, spread over the home page (about/index.html): each one a
picture that opens the deck at that slide (/talk/#/<id>), with a sentence in French, above or under the section of
the text it goes with (WHERE). Idempotent (markers <!--c3-slides-->...<!--/c3-slides-->).

--shoot takes the pictures again from talk.html (after quarto render): it serves this folder on 127.0.0.1 and
drives chromium headless, one 1280x720 picture a slide, into about/img/slides/<id>.jpg (needs chromium, ffmpeg).

    python3 -I tools/about-slides.py [--shoot]          (from quarto/; then the other about-*.py and videos.py)"""
import functools, http.server, os, re, shutil, subprocess, sys, tempfile, threading
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
P = "about/index.html"; D = "about/img/slides/"
WHERE = [  # section (beginning of its id), "haut" (above its text) or "bas", id of the slide, caption
    ("mon-travail", "haut", "what-is-a-baseband", "Slide « What is a baseband » : dans un téléphone, il y a un second ordinateur, caché, qui ne fait que parler au réseau. Ici : le Calypso des vieux Motorola."),
    ("en-fran", "haut", "section-1", "La première slide du talk : « Emulating the baseband », track Hardware, sans aucun matériel sur la table."),
    ("presse-et-encyclop", "haut", "one-phone-three-dsps", "Slide « One phone, three DSPs » : le même téléphone émulé, avec trois façons de faire le travail du DSP. Ce sont les trois modes du talk."),
    ("photos-du-congr", "haut", "section-2", "Slide « Nohl's demo, minus the airwaves » : le but du projet. La démo de 2010, sans radio, sur un seul portable."),
    ("le-contexte-technique", "haut", "state-of-the-art", "Slide « State of the art » : OsmocomBB en 2010, trxcon et virt_phy ensuite, et ce qui manquait : le firmware avec son propre DSP, sur un PC."),
    ("slate", "bas", "a-calypso-in-qemu", "Chapitre 1 du talk, slide « A Calypso in QEMU » : la puce, composant par composant, dans l'émulateur."),
    ("ccc-pr", "bas", "the-shunt", "Chapitre 2, slide « The shunt » : gr-gsm à la place du DSP, pour avancer une serrure à la fois."),
    ("euronews", "bas", "a-c54x-interpreter", "Chapitre 3, slide « A C54x interpreter » : le vrai DSP, exécuté instruction par instruction."),
    ("bpb", "bas", "the-verdict", "Chapitre 4, slide « The verdict » : qui fait le travail, la ROM ou la machine hôte ?"),
    ("osmocombb", "haut", "a-free-rom", "Chapitre 6, slide « A free ROM » : une ROM libre, écrite pour remplacer celle de TI."),
    ("mon-projet-qemu-calypso", "haut", "do-it-yourself", "La dernière slide, « Do it yourself » : les commandes pour tout refaire chez soi."),
]
if "--shoot" in sys.argv:
    chrome = next(c for c in ("chromium", "chromium-browser", "google-chrome") if shutil.which(c))
    os.makedirs(D, exist_ok=True)
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(type("H", (http.server.SimpleHTTPRequestHandler,), {"log_message": lambda *a: None}), directory="."))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory() as t:
        for _, _, i, _ in WHERE:
            png = os.path.join(t, "s.png")
            subprocess.run([chrome, "--headless=new", "--no-sandbox", "--hide-scrollbars", "--window-size=1280,720", "--virtual-time-budget=6000", "--screenshot=" + png,
                            "http://127.0.0.1:%d/talk.html?fragments=false&transition=none&controls=false&progress=false#/%s" % (srv.server_address[1], i)],
                           cwd=t, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", png, "-q:v", "3", D + i + ".jpg"], check=True); print("slide:", i)
    srv.shutdown()
for _, _, i, _ in WHERE: assert os.path.exists(D + i + ".jpg"), "no picture of the slide %s: run with --shoot" % i

def place(s, cle, ou):
    m = re.search(r'<section id="%s[^"]*"' % re.escape(cle), s); assert m, cle
    if ou == "haut":
        h = re.search(r'</h[1-4]>', s[m.end():]); return m.end() + h.end()
    n = 0
    for t in re.finditer(r'<section\b|</section>', s[m.start():]):
        n += 1 if t.group(0) != "</section>" else -1
        if n == 0: return m.start() + t.start()
CSS = '''<style>
.c3-slide{margin:1.4em 0;max-width:640px;border:2px solid #75b44b;background:#031202;text-align:left}
.c3-slide a{display:block;border:0!important;position:relative}
.c3-slide img{display:block;width:100%;height:auto;margin:0!important;border-radius:0!important;box-shadow:none!important}
.c3-slide a::after{content:"slide du talk →";position:absolute;right:8px;top:8px;padding:.2em .6em;background:#F28931;color:#031202;font:700 .75rem/1.4 Hack,monospace}
.c3-slide a:hover::after{background:#FAB93E}
.c3-slide figcaption{padding:.55em .8em .65em;font:400 .85rem/1.45 Hack,monospace;color:#ebedf0}
@media print{.c3-slide a::after{display:none}}
</style>'''
s = open(P, encoding="utf-8").read()
s = re.sub(r'<!--c3-slides-->.*?<!--/c3-slides-->\n?', '', s, flags=re.S)
for n, (cle, ou, i, c) in enumerate(WHERE):
    b = '<!--c3-slides-->%s<figure class="c3-slide"><a href="/talk/#/%s"><img src="/about/img/slides/%s.jpg" alt="%s" loading="lazy" width="1280" height="720"></a><figcaption>%s</figcaption></figure><!--/c3-slides-->\n' % (
        CSS if n == 0 else "", i, i, c.replace('"', "&quot;"), c)
    k = place(s, cle, ou); s = s[:k] + b + s[k:]
# the style sheet is in the first figure of the list; it must also be the first of the page
k = s.index('<!--c3-slides-->'); assert '<style>' in s[k:k + 40], "the first slide of the page is not the first of WHERE: put WHERE in the order of the page"
open(P, "w", encoding="utf-8").write(s); print("about-slides: %d slides of the talk in the home page" % len(WHERE))
