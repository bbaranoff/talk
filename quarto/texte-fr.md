<!-- Le texte à dire (français), slide par slide : la source de talk2 (tools/talk2.py).
     Un bloc par slide de talk.qmd, dans l'ordre, sous le même titre. Les [crochets] ne se lisent pas. -->

### (black slide)
[Écran noir. Attendre le silence. Chrono au début : ____ : ____]

### (cover) Emulating the baseband
Bonjour. Je m'appelle Bastien.

Vous êtes dans le track Hardware, et je n'ai apporté aucun matériel. C'est tout le sujet.

Une chose avant de commencer : tout ce que vous allez voir est enregistré. Pas par prudence : parce que tout est rejouable. À la fin, je vous donne les commandes pour le refaire chez vous.

### State of the art
2010 : OsmocomBB. Une pile GSM libre, sur de vrais téléphones. Mais dans le téléphone, il reste une boîte noire : le DSP, avec son programme gravé par Texas Instruments.

2016, 2017 : trxcon, virt_phy. La couche 1 passe sur le PC. Mais sans le firmware du téléphone, et sans le DSP.

Et FreeCalypso a publié le contenu de cette ROM, lu sur un vrai téléphone.

Ce qui manquait : faire tourner le firmware d'un téléphone, avec son propre DSP, sur un PC. À ma connaissance, personne ne l'avait fait.

### (statement) Nohl's demo, minus the airwaves
Vous reconnaissez cette démo. On capte le GSM, on décode, on écoute un appel.

Le problème : il faut des radios. Et écouter les appels des autres, c'est illégal presque partout.

Mon but : la même démo. Tout émulé. Sur un seul portable.

### What is a baseband
Cinq mots, et vous pouvez suivre tout le talk.

Le baseband. Dans un téléphone, il y a deux ordinateurs. Celui que vous connaissez, avec l'écran et les applis. Et un autre, caché, qui ne fait que parler au réseau. C'est lui, le baseband. Ici : le Calypso, la puce de vieux Motorola.

Le DSP. Dans le baseband, il y a un chef et un ouvrier. Le chef, l'ARM, décide. L'ouvrier, le DSP, fait les calculs sur le signal, très vite, sans réfléchir.

L'I/Q. C'est le signal radio tel qu'il arrive, avant que quiconque l'ait compris. Du son brut, pas encore des mots.

Le burst. Le GSM ne parle pas en continu. Il envoie des petits paquets, à des instants précis, comme des coups de sifflet. Un coup de sifflet, c'est un burst.

La BTS. L'antenne-relais. Ici, elle est logicielle, sur le même PC. Personne n'émet rien.

Émuler le chef, c'est la moitié facile. L'ouvrier, c'est la moitié dure.

### How it got here
Au départ, je voulais une seule chose : l'I/Q. Le signal brut d'un téléphone GSM, sans téléphone et sans radio.

J'ai commencé à émuler le Calypso sous QEMU. En chemin, j'ai trouvé un raccourci : remplacer le DSP par gr-gsm. Un shunt. Et ça a marché.

J'aurais pu m'arrêter là. Mais j'ai continué le DSP. Parce que QEMU, je connaissais. Parce que le DSP, c'était classe. Et parce que je voulais quelque chose de plus fidèle que gr-gsm : le vrai code de la puce, qui tourne instruction par instruction.

Un an de travail. 3 509 commits, tous dépôts confondus.

### One phone, three DSPs
Un seul téléphone émulé, avec le firmware OsmocomBB non modifié. Et trois DSP, dans l'ordre où je les ai construits.

Un : gr-gsm à la place du DSP. Deux : la ROM de TI, la vraie. Trois : une ROM libre.

Les trois s'installent sur Ubuntu 24.04, depuis un seul dépôt : apt install osmo-all. Seule la ROM de TI n'est pas dans les paquets : une commande va la chercher chez FreeCalypso.

### Chapter 1: virt_calypso
[Chrono au début : ____ : ____]

Chapitre un. Une machine QEMU qui se fait passer pour un Calypso.

### A Calypso in QEMU
Première étape, modeste. Une machine QEMU pour le Calypso. L'ARM est émulé. Le DSP, lui, est juste simulé : il répond ce que l'ARM veut entendre, rien de plus.

Le but : que le firmware démarre, et qu'on ait une console.

### Demo: boot
[Vidéo boot.mp4, 19 secondes.]

Regardez la dernière ligne : « entering interrupt loop ». Il démarre, et il attend ses interruptions, comme dans un vrai téléphone.

Mais un téléphone qui démarre, ça ne téléphone pas. Il lui faut un lien radio.

### Chapter 2: gr-gsm mode, the shunt
[Chrono au début : ____ : ____]

Chapitre deux. Faire parler ce téléphone à un vrai réseau Osmocom.

### The shunt
Dans le Calypso, l'ARM ne fait pas de radio. Il donne des ordres au DSP, à travers une mémoire partagée. Un tableau blanc entre deux bureaux : l'ARM écrit sa question, le DSP écrit sa réponse en dessous.

Alors j'ai triché. À la place du DSP, j'ai mis gr-gsm. Il démodule sur le PC, et il écrit les réponses sur le tableau, dans le format exact du DSP. Le firmware ne voit pas la différence.

C'est un examen où le surveillant souffle les réponses. La copie est bonne. Elle ne dit rien sur l'élève.

### One lock at a time
Ça n'a pas marché tout de suite. En juillet, le téléphone s'enregistrait sur le réseau une fois sur dix-neuf.

La cause : une seule case. Chaque trame qui arrivait écrasait la précédente. Une lettre qu'on remplace dans la boîte avant que vous l'ayez lue.

La correction : une boîte par trame. Depuis, l'enregistrement passe en 2,7 secondes, du premier coup. Ensuite les SMS, et en août, la voix.

### Demo: the shunt, and its I/Q
[Vidéo grgsm-iq.mp4, 1 min 12.]

Le téléphone démarre, trouve la cellule, s'enregistre.

Regardez ce qui écoute. C'est gr-gsm, l'outil standard, branché sur ce qu'il croit être une clé radio. Il n'y a pas d'antenne : la clé, c'est mon banc. À gauche, l'antenne-relais. À droite, le téléphone.

Et maintenant, il appelle le 600.

gr-gsm ne sait pas qu'il écoute un émulateur. S'il décode, c'est que c'est du vrai GSM.

### Proof of I/Q
Regardez la ligne 2 : BSIC 7. Voilà ce qu'il décode : l'identité de la cellule, et en dessous, les messages d'information système.

J'avais mon I/Q.

[Clic.]

Mais soyons clairs : ça prouve ce que fait le firmware. Ça ne prouve rien sur le DSP. La partie dure n'est toujours pas là.

### (statement) Nohl's demo, minus the airwaves
La démo de tout à l'heure. Sans les ondes.

[Clic : « … moved to infra ». Pause.]

Et le DSP ?

### Chapter 3: TI mode, the real DSP
[Chrono au début : ____ : ____]

Chapitre trois. La moitié dure : la ROM de TI.

### A C54x interpreter
Dans la puce, il y a un programme gravé à l'usine. La ROM. Je n'ai pas ses sources. C'est une partition, sans le compositeur et sans le mode d'emploi.

Alors j'ai construit le musicien : c54x_exe. Un interpréteur du processeur, qui joue la partition note par note. Un simple programme Linux, synchronisé trame par trame avec QEMU.

La ROM vient du dump public de FreeCalypso : version 3606, lue sur un vrai téléphone, un Pirelli. C'est la ligne encadrée. Je ne la redistribue pas : un script va la chercher. Je n'en change pas un octet.

### Six months of walls
Six mois de murs. Ils sont tous à l'écran, je vous en raconte deux.

Juillet. Le DSP ne traitait rien. L'ouvrier attendait la sonnerie de l'usine : l'interruption de trame. Je ne la sonnais pas. Donc il ne commençait jamais sa journée.

Fin août. Il travaille enfin. Il cherche le burst de synchro, et il me rend une réponse. Toujours la même. F8D8. 21 fois sur 21, quel que soit le signal. Une calculatrice qui affiche le même nombre quoi que vous tapiez.

Pendant tout ce temps, le shunt m'a servi de correcteur : lui avait la bonne réponse.

### The DSP finds the cell
18 septembre : je souffle encore la réponse. Le 20, à 18 h 54 : encore.

20 septembre, 19 h 09 : la ROM trouve le burst de synchro toute seule. Dans le log : TOA 24. Retenez ce nombre, on y revient au chapitre 5.

21 septembre : les informations système. 22 septembre : le réseau accepte le téléphone.

### Demo: the ARM, under gdb
[Vidéo arm.mp4, 33 secondes. Dire que le démarrage est accéléré.]

Ce que l'émulation permet, et qu'un vrai téléphone ne permet pas. J'arrête l'ARM avec gdb. J'écris une phrase dans sa mémoire. J'appelle sa propre fonction d'affichage. Et je le relance.

Regardez sa console : le firmware dit bonjour au 40C3. Et il n'a pas perdu le réseau.

### (statement) Stop the DSP. In the middle of a call.
Maintenant, plus fort. On va arrêter le DSP. Au milieu d'un appel.

Pas besoin de connaître le GSM pour celle-ci. Écoutez.

### Demo: the DSP, on, off, on
[Vidéo dsp-onoff.mp4, 1 min 06. SE TAIRE : il y a du son.]

[Après la vidéo.]

La voix s'arrête. Elle revient, là où elle s'était arrêtée. Et à la fin, c'est ma voix, qui passe par le vocodeur de la ROM de TI.

### The pause, in the logs
Dans les logs : pause à la trame 6500. Reprise à la trame 6500. Même adresse : A6A0.

Pendant la pause, le son vaut zéro. Parce que QEMU attend le DSP : quand l'ouvrier s'arrête, toute l'usine s'arrête.

### Chapter 4: TI mode, who does the work
[Chrono au début : ____ : ____]

Ça marche. Mais qui travaille ? La ROM, ou mon PC qui triche encore ?

### Original firmware
D'abord, le firmware. C'est celui d'OsmocomBB, non modifié. Ici, celui qui mesure le signal : il voit la cellule, BSIC 0/7, moins 63 dBm.

SMS et appels fonctionnent. Le Motorola que vous voyez, c'est juste l'habillage de la fenêtre.

### TI's own firmware
[Vidéo magnetite.mp4, 1 min 26 : elle part toute seule. Parler dessus.]

Et celui-ci n'est pas OsmocomBB. C'est le firmware de TI lui-même, avec ses menus, pour un autre Motorola, le C139. C'est FreeCalypso qui le maintient, sous le nom de Magnetite.

Il démarre, il lit sa carte SIM, il trouve la cellule, il s'enregistre. Le réseau répond à sa première demande 12 secondes après le démarrage.

Puis il appelle le 600, il raccroche, et il ouvre un SMS. C'était le 14 décembre, et certains appels plantaient encore le DSP. Corrigé le 20.

### Demo: the DSP dumps its own ROM
Voilà le test que je préfère. OsmocomBB a un outil qui demande au DSP de lire sa propre mémoire, mot par mot. Je le lance, sans le modifier, sur le téléphone émulé.

Et je compare le résultat avec ce qu'a donné un vrai téléphone.

[Vidéo dsp-dump.mp4, 13 secondes. Elle part 1,5 seconde après le titre : tout dire AVANT, sur la slide précédente.]

### The dump, diffed
Première fois : un mot de différence. Un seul. 13CC au lieu de 11CC.

Ce n'était pas la ROM. C'était moi : un bout de code côté PC, qui mettait un bit là où il ne fallait pas.

Corrigé. 6 917 lignes sur 6 917.

Bien sûr, la ROM que je charge vient de ce même dump. Ce que ça prouve : le DSP émulé la rend intacte, par le même chemin que sur un vrai téléphone.

C'est à ça que sert un dump : il attrape ce que vous avez ajouté.

### The verdict
Regardez la dernière ligne. Un script, sur un Ubuntu vierge. Verdict : OK. Le téléphone est accepté, deux appels sont établis, la voix descend, la voix remonte.

Ça dit que la chaîne marche. Ça ne dit pas encore qui fait le travail.

### What the ROM hands back
Alors on lit ce que la ROM écrit elle-même sur le tableau blanc.

Les blocs de contrôle : 186 bons, 14 ratés. La signalisation pendant l'appel : 22 sur 22. Et 3 800 blocs de parole, dont 144 que la ROM marque elle-même comme mauvais.

Et quand on regarde où est le processeur à ces moments-là : il est dans la ROM de TI.

### ROM or host, step by step
Le banc note, pour chaque étape, qui l'a faite. Regardez la dernière ligne.

Quatorze étapes par la ROM. Zéro par le PC. Et trois que je n'ai pas observées : elles sont à l'écran aussi. Deux, c'est le GPRS.

### Chapter 5: the magic 23
[Chrono au début : ____ : ____]

Chapitre cinq. Encore une preuve tirée de la ROM. Et un FIXME qui a seize ans.

### (statement) 23
[Slide « 23 ». Silence, deux secondes.]

### The FIXME
Dans le firmware OsmocomBB, le DSP donne l'instant d'arrivée d'un burst, et le firmware lui enlève 23. Avec un commentaire de Harald Welte, mai 2010. En gros : d'où sort ce 23 magique ?

### The window
Le téléphone ne sait pas exactement quand le burst va arriver. Alors il ouvre sa fenêtre d'écoute en avance. Pour le burst de synchro, celui qu'il cherche quand il ne connaît pas encore le réseau, il prend large : 23 bits avant, 23 bits après.

Le DSP cherche le burst dans cette fenêtre, et il répond : « je l'ai trouvé à telle position ».

Si le burst est parfaitement à l'heure, il n'est pas à la position zéro. Il est à la position 23. Parce que la fenêtre a commencé 23 bits trop tôt. Exprès.

C'est comme attendre quelqu'un à midi en se postant à la porte à 11 h 37. S'il est pile à l'heure, vous le voyez arriver au bout de 23 minutes.

Donc le firmware enlève 23 pour retrouver le vrai retard. Le nombre magique, c'est la marge.

### One command, cold
Ça, c'est une belle histoire. Maintenant, la preuve.

Une commande, dans un Ubuntu vierge, en quatre étapes. Elle va chercher la ROM, elle la désassemble, elle lit le code d'OsmocomBB et les logs de vrais téléphones. Et elle vérifie tout.

Étape un, à l'écran : la ROM, et un contrôle. Elle contient la séquence de synchro de la norme GSM : 64 bits sur 64. On lit la bonne ROM, dans le bon sens.

### The ROM, disassembled
Étape deux. On ouvre la ROM, à deux adresses : B21D et B2B1.

Aux deux endroits, la même instruction : STM. En clair : « range ce nombre dans ce tiroir ». Le tiroir, c'est AR3, un registre du processeur.

L'instruction est la même. Le nombre, lui, change. À B21D : 191. À B2B1 : 151.

[En réserve pour les questions : 7713 est l'opcode, 77 pour STM, 13 pour AR3. Le mot suivant est le nombre.]

### The proof in the ROM
Deux tailles de fenêtre. 151, c'est 3 + 145 + 3 : le burst normal. Et 191, c'est 23 + 145 + 23 : le burst de synchro.

Le voilà, le 23. La taille est gravée dans la ROM ; la marge s'en déduit.

Et le plus drôle : la même marge est dans OsmocomBB. Dans un autre fichier, écrit trois mois avant le FIXME.

### TI wrote it down
Et TI l'a écrit noir sur blanc. Sources de 2003 : une marge de 23 bits pour le burst de synchro. Elle a un nom : SB_MARGIN. Et la même soustraction, avec un commentaire qui l'explique.

### What the firmware does with it
Étape trois : le code d'OsmocomBB. Après la synchro, le firmware n'a plus besoin de prendre large. Il décale son horloge pour se recentrer sur la petite marge, celle de 3. C'est le « + 75 », en quarts de bit.

Et il y a un chemin dans le code qui enlève 23 deux fois. Voulu, ou pas ? Je pose la question, je n'ai pas la réponse.

### Real phones, 2011 and 2024
Étape quatre : de vrais téléphones. Deux personnes ont publié leurs logs sur la liste baseband-devel, en 2011 et en 2024.

2011 : le DSP dit 29. 29 moins 23, 6. Fois quatre, en quarts de bit : 24. C'est ce que le firmware affiche.

2024 : le DSP dit 24. Il reste 1, fois quatre : 4.

Et souvenez-vous du 20 septembre, dans l'émulateur : TOA 24. C'est 23, plus un bit de retard. Comme ce téléphone-là.

### Real phones agree
Et pas seulement ces deux lignes. Toutes : 12 sur 12 collent avec une marge de 23.

Le premier burst de synchro, lui, arrive en moyenne à un quart de bit de la position prévue. Six mesures : c'est une observation, pas une preuve.

### The run, in six lines
La fin du script, en six lignes. Les deux constantes de la ROM. Les vrais téléphones. Et code de sortie : zéro.

Une commande, un Ubuntu vierge, 36 secondes.

### Check it yourself
Le script est public. Si j'ai tort, il vous le dira.

### Chapter 6: free mode, a ROM of our own
[Chrono au début : ____ : ____]

Chapitre six. On sait ce que fait la ROM de TI. Est-ce qu'on peut écrire la nôtre ?

### A free ROM
La ROM de TI marche. Mais elle est propriétaire.

Alors j'ai fait ce qu'on fait avec un plat dont on n'a pas la recette : on goûte, et on recuisine.

Pas une ligne copiée de TI. J'ai pris les normes GSM, qui sont publiques, et libgsm. Le résultat : une ROM en assembleur C54x, que vous pouvez lire, et reconstruire chez vous.

Celle-là, je l'ai faite avec une IA, en moins de 48 heures. La ROM de TI comme correcteur, le banc comme juge. Mais ces 48 heures n'existent que parce qu'il y a eu tous les mois d'avant.

### The contract
Ce que la ROM libre doit respecter, ce n'est pas le code de TI. C'est le contrat : quelles portes, quelles tailles, quelle interruption à la fin.

Et regardez la taille pour le burst de synchro : 02FC, 764 octets. Ça fait 191 échantillons. Le même 191.

### Same bench, other ROM
Même banc, autre ROM. 30 tests réussis. 1 échec : un codec de parole, l'EFR, dans le sens montant. Je vous le dis avant que vous le trouviez.

Le vocodeur rend la même chose que libgsm, bit pour bit, sur 5 000 trames dans chaque sens.

### The whole phone, on the free ROM
Et le téléphone complet ? Regardez la dernière ligne : VERDICT OK.

C'est le même test que pour la ROM de TI. Une seule chose change : la ROM. Il n'y a plus de code de TI dans le DSP. Le téléphone s'enregistre, il appelle deux fois, et la voix passe dans les deux sens, sur un réseau Osmocom standard.

Deux limites, je vous les donne : c'est de la parole Full Rate, et c'est émulé. Cette ROM n'a jamais tourné sur une vraie puce.

Tout est dans les paquets. Vous pouvez l'installer, et vérifier vous-mêmes.

### Demo: chaos, on the free ROM
[Vidéo chaos.mp4, 1 min 40. La laisser tourner : l'appel est en temps réel.]

La ROM libre, vérifiée mot par mot avant de commencer. Puis un appel au 600, et trente ordres au hasard : faux SMS, faux appels, USSD, refus de mise en attente, messages que le firmware n'a jamais vus, n'importe quoi sur le SACCH, erreurs du DSP. Chaque champ porte la même signature : 40c3deadbeef.

D'où ça vient ? Pas du réseau. D'un code greffé sur la ROM libre, dans le DSP : il donne à l'ARM des blocs qui ne sont jamais passés par la radio. Ce que vous lisez, c'est le log du mobile. Il refuse, il jette, il dit « inconnu ». Il ne plante jamais.

À la fin, la ROM est remise en place et revérifiée : identique. Et le mobile est de nouveau au repos, sur sa cellule.

Pour être honnête : la ROM a été modifiée depuis le PC, le temps du test. Le but n'est pas une attaque. C'est de montrer que la réalité de l'ARM s'écrit dans le DSP.

### Demo: the DSP lies about the cell
[Vidéo fake-cell.mp4, 1 min 20. La laisser tourner.]

D'abord, la cellule vue de trois façons : ce que voit le mobile, ce qu'a le réseau, ce que force le DSP. Rien pour l'instant : les trois sont d'accord.

Puis cgi 1 2 3 4. Le DSP réécrit l'identité de la cellule avant que l'ARM ne la lise. Et le firmware fait son travail de firmware : il s'enregistre sur sa nouvelle cellule. Sa propre console le dit : 001-02-3-4. Le réseau, lui, voit toujours le téléphone là où il était.

Puis keep : le mensonge tient, et la prise s'arrête là. Le firmware vit sur une cellule qui n'existe pas, et rien au-dessus ne peut le savoir.

Sur un vrai téléphone, c'est la couche que vous ne voyez pas. Tout ce qui est au-dessus, le firmware, le système, les applis, croit le DSP sur parole. Ici, vous pouvez écrire cette parole vous-mêmes, et regarder ce que le reste en croit.

### The price
Le prix. Elle est plus lente : sur le burst de synchro, quatre fois plus de calcul que TI. Ça tient quand même dans un quart de la trame.

Et elle entend moins bien dans le bruit. À 3 décibels : 21 blocs décodés sur 100. TI en décode 57.

TI a eu des années et des ingénieurs. La suite, c'est de rattraper ça.

### State of the art (now)
[Chrono au début de la fin : ____ : ____]

Où on en est. Avec la ROM de TI et le firmware d'OsmocomBB, non modifiés : enregistrement, SMS, appels, chiffrement, voix.

Avec la ROM libre : 35 tests sur 36. Et le téléphone complet tourne dessus : enregistrement, appels, voix dans les deux sens. Depuis le 20 décembre, le firmware de TI aussi : il s'enregistre, et il appelle, sans chiffrement.

À ma connaissance, c'est le premier firmware DSP libre pour un baseband GSM, et la première émulation libre d'un tel DSP qui va jusqu'à l'appel.

Ce qui reste ouvert, et je préfère le dire moi-même. Le temps : l'ARM et le DSP sont cohérents entre eux, pas dans l'absolu. La preuve que chaque bloc passe toujours par la ROM. Les appels du firmware de TI en A5/1 : ils ne passent pas tous. Et le GPRS.

### Next
La suite, en trois lignes. Une interface graphique, osmo-gtk, pour voir l'I/Q et les téléphones. Du GSM sur LoRa, entre deux bancs. Et de nouveaux téléphones : il y en a sept à l'écran aujourd'hui, j'en veux d'autres.

### Who is it for
Pour qui ? Les chercheurs en sécurité : gdb sur le baseband, sans licence radio. Les opérateurs qui tournent sur Osmocom. Les chemins de fer : le GSM-R, c'est du GSM, et il est encore là pour des années.

L'enseignement : trente étudiants, trente téléphones, un PC chacun.

Et la préservation.

### (statement) A MAME for mobile phones?
Quand le matériel disparaît, l'émulation le garde vivant. MAME l'a fait pour les bornes d'arcade.

Un MAME pour les téléphones ? Ce n'est pas un projet. C'est un souhait. Si vous avez de vieux téléphones dans un tiroir, venez me voir.

[Clic.] MAME. QEMU. VirtualBox.

[Clic.] And proud to present: qosmo, c54x_exe.

### Bonus: the uplink, hello 40c3 by voice
Un dernier pour la route. Ma voix, codée par le vocodeur de la ROM de TI, envoyée vers le réseau, décodée de l'autre côté.

[Vidéo uplink.mp4, moins de 3 secondes. Elle part 1,5 seconde après le titre : présenter AVANT, puis SE TAIRE. La slide suivante arrive toute seule.]

### (Thank you)
Merci au C3. À l'équipe Osmocom : Harald Welte, Vadim Yanitskiy, Sylvain Munaut. À Mychaela Falconia et FreeCalypso, pour le dump. À Piotr Krysik, pour gr-gsm. À Jutta Degener et Carsten Bormann, pour libgsm. À QEMU. À TI, pour la puce.

[Clic.] Et à Karsten Nohl, pour la démo.

Merci à vous. Vos questions ?

### Do it yourself
[Rien à dire. Laisser à l'écran pendant les questions.]

### Want to create my talk?
[Rien à dire. À montrer pendant les questions : comment ce deck est fabriqué.]

### Go further
[Rien à dire. Dernier écran : les pages de c54x.org.]
