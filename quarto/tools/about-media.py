#!/usr/bin/env python3
"""tools/about-media.py - in about/index.html (the home page of c54x.org): the recorded demos of the talk (played
from /talk/demos/ where tools/deploy.sh sends them) and the photos of about/img/, NOT in one block: each one at the
end of the section of the text it goes with, or above it for some articles (HAUT) (WHERE below; a section is named by the beginning of its id).
Idempotent: a run replaces what the previous one put. tools/videos.py weaves the videos the same way.
Addresses are absolute (/about/img/..., /talk/demos/...): the same file is served as / and as /about/."""
import os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
P = "about/index.html"
VIDEOS = [  # file under demos/, title, what is seen
    ("demo1/videos/boot.mp4", "Le boot", "Le firmware OsmocomBB, non modifié, démarre sur le Calypso émulé dans QEMU."),
    ("grgsm-iq/videos/grgsm-iq.mp4", "Le shunt, et son I/Q", "gr-gsm à la place du DSP : le téléphone trouve la cellule, s'enregistre et appelle. Aucune antenne."),
    ("arm/videos/arm.mp4", "L'ARM, sous gdb", "L'ARM arrêté avec gdb : une phrase écrite dans sa mémoire, sa propre fonction d'affichage appelée, puis relancé. Le réseau n'est pas perdu."),
    ("dsp-onoff/videos/dsp-onoff.mp4", "Le DSP : allumé, éteint, rallumé", "Avec du son. La voix s'arrête quand le DSP s'arrête, et reprend là où elle s'était arrêtée."),
    ("dsp-dump/videos/dsp-dump.mp4", "Le DSP recopie sa propre ROM", "L'outil d'OsmocomBB qui demande au DSP de lire sa propre mémoire, lancé sans modification sur le téléphone émulé."),
    ("magnetite/videos/magnetite.mp4", "Le firmware de TI", "Pas OsmocomBB : le firmware de TI lui-même (FreeCalypso Magnetite), avec ses menus. Il démarre, lit sa SIM, trouve la cellule et s'enregistre."),
    ("toa23/videos/toa23.mp4", "Le « 23 magique »", "L'essai à froid, celui du chapitre 5 du talk."),
    ("uplink/videos/uplink.mp4", "Bonus : l'uplink", "« hello 40c3 » : la voix, codée par le vocodeur de la ROM de TI, envoyée vers le réseau."),
]
IMAGES = [  # file under about/img/, caption, credit
    ("hamburg-messe-halle.jpg", "Une halle de la Hamburg Messe pendant une conférence : c'est là que se tient le congrès.", "Photo : Hamburg Messe + Congress"),
    ("hamburg-messe-site.jpg", "Le parc des expositions de Hambourg (Hamburg Messe + Congress), lieu du 40C3.", "Capture du site hamburg-messe.de"),
    ("ccc-hackers.jpg", "Le Chaos Computer Club, vu par une illustration : des hackers, de vieux écrans à tube et le crâne du drapeau pirate.", "Illustration de l'article de Korben sur le CCC"),
    ("40c3-ticket.jpg", "Le 40ᵉ Chaos Communication Congress, « Model Citizens » — du 27 au 30 décembre 2026, à la Hamburg Messe.", "Visuel du billet 40C3"),
    ("ccc-batiment.jpg", "Le sigle du CCC allumé sur le bâtiment du congrès, un soir de Congress.", "Photo CCC"),
    ("ccc-fusee.jpg", "La fusée du CCC devant le Congress Centrum Hamburg, éclairé aux couleurs du congrès.", "Photo CCC"),
    ("ccc-grande-salle.jpg", "La grande salle pendant un Congress : la scène, l'écran géant pour une intervention à distance, et quelques milliers de places.", "Photo d'un Chaos Communication Congress"),
    ("ccc-event-blog.jpg", "Le blog officiel des événements du CCC, qui annonce le 40C3 à Hambourg.", "Capture de events.ccc.de"),
    ("billet-orateur.jpg", "Mon billet d\'orateur pour le 40C3, au nom de Bastien Baranoff.", ""),
    ("operator-logo.gif", "osmo-operator, le banc : « One operator, some ms and norf. »", ""),
]
CSS = '''<style>
.c3-demos{display:grid;grid-template-columns:minmax(0,1fr);max-width:1100px;gap:22px;margin:1.2em 0 2em}.c3-demos figure{display:flex;flex-wrap:wrap}.c3-demos figure video{flex:2 1 440px;width:auto;min-width:0}.c3-demos figure figcaption{flex:1 1 240px;min-width:0;align-self:center}
.c3-demos figure{margin:0;border:2px solid #75B54B;background:#031202}
.c3-demos video{display:block;width:100%;aspect-ratio:16/9;background:#000;object-fit:contain}
.c3-demos figcaption{padding:.6em .8em .7em;font-size:.85em;line-height:1.4;color:#9fc9a8;text-align:left}
.c3-demos figcaption b{display:block;color:#F28931;font-size:1.1em}
.c3-photos img{display:block;max-width:100%;height:auto;margin:0 auto;border:2px solid #75B54B}
.c3-photos figcaption{margin-top:.5em;font-size:.85em;color:#9fc9a8}
.c3-photos figcaption small{display:block;opacity:.8}
.c3-photos{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,440px));gap:18px;margin:1.4em 0;align-items:start;justify-content:start}
.c3-photos figure{margin:0}
.c3-demos-t{margin:1.6em 0 .2em;font:400 1.9rem/1.05 "Jersey 10",Hack,monospace;color:#F28931;letter-spacing:1px}
main pre.mermaid{max-width:340px;margin:1em auto!important;padding:0!important;border:0!important;background:none!important}
main pre.mermaid svg{max-width:100%!important;height:auto!important}
main .cell-output-display svg{max-width:340px!important;width:100%!important;height:auto!important;display:block;margin:0 auto}
@media print{.c3-demos{display:none}}
</style>'''
for f, _, _ in IMAGES: assert os.path.exists("about/img/" + f), f
for f, _, _ in VIDEOS: assert os.path.exists("demos/" + f), f
IMG = {f: (f, c, k) for f, c, k in IMAGES}
# section (beginning of its id, the whole id when it ends with $): what goes at its end - images (file names) and
# demos (indexes in VIDEOS), with the sentence that leads in the demos
WHERE = [
    ("le-chaos-computer-club$", ["ccc-batiment.jpg"], [], ""),
    ("le-chaos-communication-congress", ["hamburg-messe-halle.jpg", "hamburg-messe-site.jpg", "billet-orateur.jpg"], [], ""),
    ("mon-travail", ["operator-logo.gif"], [0, 1, 2, 3], "Ce que cela donne, enregistré sur le banc : quatre des démos du talk. Tout est émulé sur un seul PC, rien n'est émis sur les ondes."),
    ("sources-officielles", ["ccc-event-blog.jpg"], [], ""),
    ("korben", ["ccc-hackers.jpg"], [], ""),
    ("edri", ["40c3-ticket.jpg"], [], ""),
    ("wikip", ["ccc-grande-salle.jpg"], [], ""),
    ("heise", ["ccc-fusee.jpg"], [], ""),
    ("mon-projet-qemu-calypso", [], [4, 5, 6, 7], "Et les quatre autres démos du talk, celles qui vont dans la puce."),
]
assert sorted(f for _, fs, _, _ in WHERE for f in fs) == sorted(IMG), "an image has no place"
assert sorted(i for _, _, ds, _ in WHERE for i in ds) == list(range(len(VIDEOS))), "a demo has no place"

NOTE = ('<div class="c3-adm note" style="margin:1.2em 0;border:2px solid #15ada3;background:rgba(0,0,0,.28);font-family:Hack,monospace;font-size:.88rem;line-height:1.5">'
        '<b style="display:block;padding:.3em .8em;background:#15ada3;color:#031202">Note</b><div style="padding:.6em .8em">Ces enregistrements ne sont pas des montages : '
        'chaque démo est rejouable. Les commandes pour la refaire sont sur la dernière slide du <a href="/talk/">talk</a> et dans le <a href="/tp/">TP</a>.</div></div>\n')

def fin_de_section(s, cle):   # index of the </section> closing the section whose id begins with cle (is cle, if it ends with $)
    m = re.search(r'<section id="%s"' % re.escape(cle[:-1]) if cle.endswith("$") else r'<section id="%s[^"]*"' % re.escape(cle), s)
    assert m, cle
    n, i = 0, m.start()
    for t in re.finditer(r'<section\b|</section>', s[i:]):
        n += 1 if t.group(0) != "</section>" else -1
        if n == 0: return i + t.start()
    raise AssertionError(cle)

def debut_de_section(s, cle):   # index right after the heading of the section whose id begins with cle: above its text
    m = re.search(r'<section id="%s[^"]*"' % re.escape(cle), s); assert m, cle
    h = re.search(r'</h[1-4]>', s[m.end():]); assert h, cle
    return m.end() + h.end()

HAUT = ("korben", "edri", "wikip", "heise")   # here the photo goes above the article, not under it
s = open(P, encoding="utf-8").read()
for k in ("c3-demos-toc", "c3-demos", "c3-photos"):
    s = re.sub(r'<!--%s-->.*?<!--/%s-->\n? *' % (k, k), "", s, flags=re.S)
premier = True
for cle, fs, ds, lien in WHERE:
    b = ""
    if fs:
        b += '<!--c3-photos--><div class="c3-photos">\n' + "".join(
            '<figure class="figure"><img src="/about/img/%s" alt="%s" loading="lazy" class="img-fluid figure-img"><figcaption>%s%s</figcaption></figure>\n'
            % (f, c.replace('"', "&quot;"), c, "<small>%s</small>" % k if k else "") for f, c, k in (IMG[f] for f in fs)) + '</div><!--/c3-photos-->\n'
    if ds:
        b += '<!--c3-demos--><div class="c3-demos-t"%s role="heading" aria-level="3">Démos</div>\n<p>%s</p>\n%s<div class="c3-demos">\n' % (
            ' id="demos"' if premier else "", lien, NOTE if premier else "") + "".join(
            '<figure><video controls preload="metadata" playsinline src="/talk/demos/%s#t=0.5"></video><figcaption><b>%s</b>%s</figcaption></figure>\n' % VIDEOS[i] for i in ds) + '</div>\n<!--/c3-demos-->\n'
        premier = False
    i = debut_de_section(s, cle) if cle in HAUT else fin_de_section(s, cle)
    s = s[:i] + b + s[i:]
# the style sheet: once, above the first section
a = '<section id="le-chaos-computer-club-et-mon-travail-sur-le-calypso" class="level1">'; assert s.count(a) == 1
s = s.replace(a, '<!--c3-photos-->' + CSS + '<!--/c3-photos-->\n' + a)
TOC = '<!--c3-demos-toc--><li><a href="#demos" id="toc-demos" class="nav-link" data-scroll-target="#demos">Démos</a></li><!--/c3-demos-toc-->\n  '
t = '<li><a href="#illustrations" id="toc-illustrations"'; assert s.count(t) == 1
s = s.replace(t, TOC + t)
open(P, "w", encoding="utf-8").write(s); print("about: %d demos, %d images, woven into %d sections" % (len(VIDEOS), len(IMAGES), len(WHERE)))
