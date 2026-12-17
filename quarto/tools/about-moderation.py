#!/usr/bin/env python3
"""tools/about-moderation.py - at the very beginning of about/index.html (the home page of c54x.org): the INTRO box (since 2026-12-16, at the user's request: it replaced the « Pourquoi faut-il se
connecter ? » box, whose text lives on in the FAQ, /faq/#web-pourquoi), and the layout of the whole page (margins
10% - 80% - 10%, the dossier in two columns). Put right after the « voir aussi » band; idempotent (markers <!--c3-mod-->...<!--/c3-mod-->).

    python3 -I tools/about-moderation.py          (from quarto/)"""
import re
P = "about/index.html"
B = '''<!--c3-mod--><section id="intro" class="c3-mod">
<style>
html{font-size:120%}   /* the text two sizes up */
/* the page: 10% - 80% - 10% of the window (the table of contents and the text share the 80%) */
@media(min-width:992px){
#quarto-content.page-columns{display:grid!important;grid-template-columns:10vw minmax(170px,15vw) minmax(0,1fr) 10vw!important;column-gap:0!important}
#quarto-content>#quarto-sidebar-toc-left{grid-column:2!important;padding-right:1.5em}
#quarto-content>main.content{grid-column:3!important;max-width:none!important;width:auto!important}
#quarto-content>#quarto-margin-sidebar{display:none!important}
#title-block-header .quarto-title-banner.page-columns{display:block!important;padding-left:calc(10vw + max(170px,15vw))!important;padding-right:10vw!important}
}
@media(max-width:991.98px){#quarto-content>main.content{padding-left:5vw!important;padding-right:5vw!important}}
/* the dossier laid out like a page of a magazine (a desktop-publishing page: two columns with a rule between
   them, hyphenated text (not justified: the type is monospaced), a drop cap at the head of each part, pictures set in the column with a
   hairline frame, and what is wide - videos, demos, diagrams, boxes - across both columns) */
@media(min-width:1100px){
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2{column-count:2;column-gap:2.6em;column-rule:1px solid rgba(117,180,75,.45);margin-bottom:2.2em;padding-bottom:1.4em;border-bottom:1px solid rgba(117,180,75,.45)}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>h2,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-yt,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-demos,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-demos-t,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-demos-t+p,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-adm,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>.cell{column-span:all}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-photos{display:block;margin:0}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-photos figure,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-slide{break-inside:avoid;margin:0 0 1.2em;max-width:none}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 .c3-repos li,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 li,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 section.level3>h3{break-inside:avoid;break-after:avoid}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2 section.level3{break-inside:auto}
}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>h2{display:block!important;width:fit-content;margin-bottom:.8em}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>p{text-align:left;hyphens:auto;-webkit-hyphens:auto;margin-bottom:.9em;orphans:3;widows:3}
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>h2+p::first-letter,
#le-chaos-computer-club-et-mon-travail-sur-le-calypso>section.level2>h2+.c3-slide+p::first-letter{float:left;font:400 4.6em/.74 "Jersey 10",Hack,monospace;color:#F28931;padding:.08em .1em 0 0}
/* the articles: short items set on a grid, each under a rule, like the news in brief of a magazine */
@media(min-width:1100px){
#articles{display:block;column-count:2;column-gap:2.6em}#articles .c3-yt article{break-inside:avoid}@media(max-width:900px){#articles{column-count:1}}
#articles>h1,#articles>#mon-projet-qemu-calypso{column-span:all}
}
#articles>section.level2{border-top:3px solid #75b44b;padding-top:.6em;margin-top:1.6em;min-width:0}
#articles>section.level2>p{hyphens:auto;-webkit-hyphens:auto}
#articles>section.level2>ul{font-size:.85em;color:#9fc9a8;padding-left:1.1em}
.c3-yt p.lien{font-size:1.08em}
.c3-mod{margin:1.2em 0 1.8em;padding:.9em 1.1em;border:2px solid #75b44b;box-shadow:6px 6px 0 #F28931;font-family:"Hack",monospace;font-size:.92rem;line-height:1.55;text-align:left}
.c3-mod h2{margin:0 0 .5em!important;padding:0!important;border:0!important;background:none!important;font:400 1.9rem/1 "Jersey 10","Hack",monospace;color:#F28931!important}
.c3-mod p{margin:.55em 0}.c3-mod ul{margin:.3em 0 .5em 1.2em;padding:0}.c3-mod li{margin:.2em 0}
.c3-mod .b{display:inline-block;margin:.3em .5em 0 0;padding:.15em .7em;background:#F28931;color:#031202!important;font-weight:700;text-decoration:none!important;border:0!important}
.c3-mod .b:hover{background:#FAB93E}
</style>
<p>Au départ, je voulais une seule chose : l'IQ. Le signal brut d'un téléphone GSM, sans téléphone et sans radio.</p>
<p>J'ai commencé à émuler le baseband sous QEMU : le Calypso, la puce des vieux Motorola. Dedans, il y a un ARM et un DSP. Et c'est le DSP qui traite l'IQ.</p>
<p>En chemin, j'ai trouvé un raccourci : remplacer le DSP par gr-gsm. Un shunt. Et ça a marché.</p>
<p>J'aurais pu m'arrêter là. Mais après gr-gsm, j'ai continué le DSP sous QEMU. Parce que QEMU, je connaissais. Parce que le DSP, c'était classe. Et parce que je voulais quelque chose de plus fidèle que gr-gsm : le vrai code de la puce, qui tourne instruction par instruction.</p>
<p>Et ça a fini là où je ne pensais pas aller : une ROM DSP libre, réécrite de manière lisible, en code et en assembleur, qui passe un appel voix complet.</p>
<p>Donc aujourd'hui, trois DSP : gr-gsm à la place du DSP, la ROM d'origine émulée, et la ROM libre. Un chapitre chacun.</p>
<p>Tout ça, je l'ai fait avec l'IA. Je tiens à préciser : pas par l'IA.</p>
</section><!--/c3-mod-->
'''
s = open(P, encoding="utf-8").read()
t = re.sub(r'<!--c3-mod-->.*?<!--/c3-mod-->\n?', '', s, flags=re.S)
i = t.find('id="quarto-document-content"'); assert i > 0
k = t.find('<!--/c3-refs-->', i)
k = k + len('<!--/c3-refs-->') if 0 < k - i < 20000 else t.find('>', i) + 1
t = t[:k] + '\n' + B + t[k:].lstrip('\n')
if t != s: open(P, "w", encoding="utf-8").write(t)
print("about-moderation:", P)
