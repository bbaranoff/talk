#!/usr/bin/env python3
"""tools/about-repos.py - in about/index.html (the home page of c54x.org): « Le code », the public repositories of
github.com/bbaranoff that make the project, one under the other: an orange link, what the repository holds, then
(when the site has a page about it) an orange link to that page. Put in the section
« Mon travail », right after its list of links. Idempotent (markers <!--c3-repos-->...<!--/c3-repos-->).
The private repositories (talk, demos, sms) are not listed.

    python3 -I tools/about-repos.py          (from quarto/)"""
import html, re
P = "about/index.html"
G = "https://github.com/bbaranoff/"
REPOS = [  # name, what it is (the description of the repository on GitHub, in French; written here when it has none)
    ("c54x_exe", "L'émulateur du DSP TMS320C54x du Calypso : il exécute la ROM de TI instruction par instruction, synchronisé trame par trame avec QEMU.", "/c54x_exe/"),
    ("qosmo", "Le Calypso dans QEMU : la partie ARM du téléphone, qui fait tourner le firmware OsmocomBB non modifié.", "/qosmo/"),
    ("osmo-operator", "Le banc : un opérateur GSM complet sur un seul PC, sans radio.", ""),
    ("osmo-gtk", "La fenêtre GTK du banc GSM et du Motorola C123 émulé ; elle contient aussi la console web de ce site.", "/web/"),
    ("interface", "Les réglages partagés par no_rf, dspcon et qosmocon : ce qui relie le réseau, le DSP et l'ARM du banc.", ""),
    ("operator", "Le réseau Osmocom du banc : configurations, lanceur, operator et op_norf.", ""),
    ("operator-full", "Le banc en une commande : installer (operator-dsp, operator-grgsm, operator-full), choisir ses outils un par un, le lancer.", "/tp/"),
    ("operator-iso", "La construction de l'ISO live du banc à partir des paquets du PPA.", ""),
    ("osmo-ppa", "CI/CD : les dépôts du banc en paquets sources, envoyés à un PPA Launchpad (Ubuntu 24.04).", ""),
]
GITEA = {"c54x_exe", "qosmo", "osmo-gtk", "interface", "operator", "operator-full", "operator-iso", "osmo-ppa"}   # the pull mirrors in the Gitea of the site (/git/c54x/)
e = html.escape
B = '''<!--c3-repos--><div class="c3-repos" id="code">
<style>
.c3-repos{margin:1.6em 0;text-align:left}
.c3-repos .t{font:400 1.9rem/1.05 "Jersey 10",Hack,monospace;color:#F28931;letter-spacing:1px;margin:0 0 .4em}
.c3-repos ul{list-style:none;margin:0;padding:0}
.c3-repos li{margin:0 0 1.1em;padding:0;font-family:Hack,monospace;font-size:.9rem;line-height:1.5}
.c3-repos li::before,.c3-repos li::marker{content:none}
.c3-repos a.r{display:inline-block;padding:.15em .6em;margin:0 0 .35em;background:#F28931;color:#031202!important;font-weight:700;text-decoration:none!important;border:0!important;overflow-wrap:anywhere}
.c3-repos a.r:hover{background:#FAB93E}
.c3-repos span{display:block;color:#ebedf0;margin:0 0 .35em}
.c3-repos a.p{display:inline-block;padding:.15em .6em;background:#F28931;color:#031202!important;font-weight:700;text-decoration:none!important;border:0!important}
.c3-repos a.p:hover{background:#FAB93E}
</style>
<div class="t" role="heading" aria-level="3">Le code</div>
<p>Tout est libre et public. Les dépôts du projet, sur GitHub et sur le <a href="/git/c54x/">Gitea</a> de ce site :</p>
<ul>
%s</ul>
<div style="margin:1.2em 0;border:2px solid #75b44b;background:rgba(0,0,0,.28);font-family:Hack,monospace;font-size:.88rem;line-height:1.5"><b style="display:block;padding:.3em .8em;background:#75b44b;color:#031202">Astuce</b><div style="padding:.6em .8em">Pas besoin de compiler pour essayer : les paquets sont dans le dépôt apt de c54x.org, sur son <a href="/git/c54x/">Gitea</a> (Ubuntu 24.04). Le <a href="/tp/">TP</a> part de là.</div></div>
<p><a class="p" href="https://github.com/bbaranoff?tab=repositories">tous les dépôts : github.com/bbaranoff →</a></p>
</div><!--/c3-repos-->
''' % "".join('<li><a class="r" href="%s%s">github.com/bbaranoff/%s</a><span>%s</span>%s%s</li>\n' % (
    G, n, n, e(d), '<a class="p" href="/git/c54x/%s">sur le Gitea →</a> ' % n if n in GITEA else "", '<a class="p" href="%s">sur ce site : %s →</a>' % (u, u) if u else "") for n, d, u in REPOS)
s = open(P, encoding="utf-8").read()
s = re.sub(r'<!--c3-repos-->.*?<!--/c3-repos-->\n?', '', s, flags=re.S)
i = s.index('<section id="mon-travail'); k = s.index('github.com/bbaranoff/qemu-calypso', i); j = s.index('</ul>', k) + 5
s = s[:j] + '\n' + B + s[j:].lstrip('\n')
open(P, "w", encoding="utf-8").write(s); print("about-repos: %d repositories" % len(REPOS))
