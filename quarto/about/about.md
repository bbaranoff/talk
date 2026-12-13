# Emulating the baseband — texte du talk (FR, v3)

Version du 13 décembre au soir, calée sur les 58 slides de c54x.org. Un bloc par slide, dans l'ordre du deck. Les titres sont ceux des slides. Les passages entre [crochets] sont à trancher ou à vérifier.

---

## Avant le chapitre 1

### 1. Emulating the baseband

Bonjour. Je m'appelle Bastien.

Vous êtes dans le track Hardware, et je n'ai apporté aucun matériel. C'est tout le sujet.

Une chose avant de commencer : tout ce que vous allez voir est enregistré. Pas par prudence : parce que tout est rejouable. La dernière slide vous donne les commandes pour le refaire chez vous.

### 2. State of the art

2010 : OsmocomBB. Une pile GSM libre, sur de vrais téléphones. Mais dans le téléphone, il reste une boîte noire : le DSP, avec son programme gravé par Texas Instruments.

2016, 2017 : trxcon, virt_phy. La couche 1 passe sur le PC. Mais sans le firmware du téléphone, et sans le DSP.

Et FreeCalypso a publié le contenu de cette ROM, lu sur un vrai téléphone.

Ce qui manquait : faire tourner le firmware d'un téléphone, avec son propre DSP, sur un PC. À ma connaissance, personne ne l'avait fait.

### 3. Nohl's demo, minus the airwaves

Vous reconnaissez cette démo. On capte le GSM, on décode, on écoute un appel.

Le problème : il faut des radios. Et sur les ondes, c'est illégal dans presque tous les pays.

Mon but : la même démo. Tout émulé. Sur un seul portable.

### 4. What is a baseband

Cinq mots, et vous pouvez suivre tout le talk.

Le baseband. Dans un téléphone, il y a deux ordinateurs. Celui que vous connaissez, avec l'écran et les applis. Et un autre, caché, qui ne fait que parler au réseau. C'est lui, le baseband. Ici : le Calypso, la puce des vieux Motorola.

Le DSP. Dans le baseband, il y a un chef et un ouvrier. Le chef, l'ARM, décide. L'ouvrier, le DSP, fait les calculs sur le signal, très vite, sans réfléchir.

L'IQ. C'est le signal radio tel qu'il arrive, avant que quiconque l'ait compris. Du son brut, pas encore des mots.

Le burst. Le GSM ne parle pas en continu. Il envoie des petits paquets, à des instants précis, comme des coups de sifflet. Un coup de sifflet, c'est un burst.

La BTS. L'antenne relais. Ici, elle est logicielle, sur le même PC. Personne n'émet rien.

Émuler le chef, c'est la moitié facile. L'ouvrier, c'est la moitié dure.

### 5. How it got here

Au départ, je voulais une seule chose : l'IQ. Le signal brut d'un téléphone GSM, sans téléphone et sans radio.

J'ai commencé à émuler le Calypso sous QEMU. En chemin, j'ai trouvé un raccourci : remplacer le DSP par gr-gsm. Un shunt. Et ça a marché.

J'aurais pu m'arrêter là. Mais j'ai continué le DSP. Parce que QEMU, je connaissais. Parce que le DSP, c'était classe. Et parce que je voulais quelque chose de plus fidèle que gr-gsm : le vrai code de la puce, qui tourne instruction par instruction.

Dix mois, du 7 février au 9 décembre. 3 509 commits.

Je l'ai fait avec l'IA. Je tiens à préciser : pas par l'IA.

### 6. One phone, three DSPs

Un seul téléphone émulé, avec le firmware OsmocomBB non modifié. Et trois DSP, dans l'ordre où je les ai construits.

Un : gr-gsm à la place du DSP. Deux : la ROM de TI, la vraie. Trois : une ROM libre.

Les trois sont dans un seul dépôt Ubuntu. Une commande : apt install osmo-all.

---

## Chapitre 1 : virt_calypso

### 7–8. A Calypso in QEMU

Première étape, modeste. Une machine QEMU pour le Calypso. L'ARM est émulé. Le DSP, lui, est juste simulé : il répond ce que l'ARM veut entendre, rien de plus.

Le but : que le firmware démarre, et qu'on ait une console.

### 9. Demo: boot

[Vidéo boot.mp4.]

Il démarre. Mais un téléphone qui démarre, ça ne téléphone pas. Il lui faut un lien radio.

---

## Chapitre 2 : gr-gsm, le shunt

### 10–11. The shunt

Dans le Calypso, l'ARM ne fait pas de radio. Il donne des ordres au DSP, à travers une mémoire partagée. Un tableau blanc entre deux bureaux : l'ARM écrit sa question, le DSP écrit sa réponse en dessous.

Alors j'ai triché. À la place du DSP, j'ai mis gr-gsm. Il démodule sur le PC, et il écrit les réponses sur le tableau, dans le format exact du DSP. Le firmware ne voit pas la différence.

C'est un examen où le surveillant souffle les réponses. La copie est bonne. Elle ne dit rien sur l'élève.

### 12. One lock at a time

Ça n'a pas marché tout de suite. En juillet, le téléphone s'enregistrait sur le réseau une fois sur dix-neuf.

La cause : une seule case. Un seul slot descendant, écrasé par les trames suivantes qui arrivaient trop vite. Une lettre qu'on remplace dans la boîte avant que vous l'ayez lue.

La correction : une boîte par trame. Depuis, l'enregistrement passe en 2,7 secondes, du premier coup. En août : les SMS, puis la voix.

### 13. Demo: the shunt, and its I/Q

[Vidéo grgsm-iq.mp4.]

Regardez ce qui écoute. C'est gr-gsm, l'outil standard, branché sur ce qu'il croit être une clé radio. Il n'y a pas d'antenne : la clé, c'est mon banc.

Le téléphone trouve la cellule, s'enregistre, appelle le 600.

Et gr-gsm ne sait pas qu'il parle à un émulateur. S'il décode, c'est que c'est du vrai GSM.

### 14. Proof of I/Q

Voilà ce qu'il décode : l'identité de la cellule, et les messages d'information système.

J'avais mon IQ.

Mais soyons clairs : ça prouve ce que sort le firmware. Ça ne prouve rien sur le DSP. La partie dure n'est toujours pas là.

### 15. Nohl's demo, minus the airwaves

La démo de tout à l'heure. Sans les ondes.

[Pause.]

Et le DSP ?

---

## Chapitre 3 : TI, le vrai DSP

### 16–17. A C54x interpreter

Dans la puce, il y a un programme gravé à l'usine. La ROM. Personne n'a les sources. C'est une partition, sans le compositeur et sans le mode d'emploi.

Je ne pouvais pas la lire. Alors j'ai construit le musicien : c54x_exe. Un interpréteur du processeur, qui joue la partition note par note. Un simple programme Linux, synchronisé trame par trame avec QEMU.

La ROM vient du dump public de FreeCalypso : version 3606, lue sur un téléphone Pirelli. Je ne la redistribue pas : un script va la chercher. Je n'en change pas un octet.

### 18. Six months of walls

Six mois de murs. Ils sont tous à l'écran, je vous en raconte deux.

Juillet. Le DSP ne faisait rien. Rien du tout. L'ouvrier attendait la sonnerie de l'usine : l'interruption de trame. Je ne la sonnais pas. Donc il ne commençait jamais sa journée.

Août. Il travaille enfin. Il cherche le burst de synchro, et il me rend une réponse. Toujours la même. F8D8. Quel que soit le signal. Une calculatrice qui affiche le même nombre quoi que vous tapiez.

Pendant tout ce temps, le shunt m'a servi de correcteur : lui avait la bonne réponse.

### 19. The DSP finds the cell

18 septembre : je souffle encore la réponse.

20 septembre, 19h09 : la ROM trouve le burst de synchro toute seule. Dans le log : TOA 24. Retenez ce nombre, on y revient au chapitre 5.

21 septembre : les informations système. 22 septembre : le réseau accepte le téléphone.

### 20. Demo: the ARM, under gdb

[Vidéo arm.mp4. Dire que le démarrage est accéléré.]

Ce que l'émulation permet, et qu'un vrai téléphone ne permet pas. J'arrête l'ARM avec gdb. J'écris une phrase dans sa mémoire. J'appelle sa propre fonction d'affichage. Et je le relance.

Le téléphone dit bonjour au 40C3. Et il n'a pas perdu le réseau.

### 21. Stop the DSP. In the middle of a call.

Maintenant, plus fort. On va arrêter le DSP. Au milieu d'un appel.

Pas besoin de connaître le GSM pour celle-ci. Écoutez.

### 22. Demo: the DSP, on, off, on

[Vidéo dsp-onoff.mp4, 1 min 06. SE TAIRE : il y a du son.]

[Après la vidéo.] La voix s'arrête. Elle revient, là où elle s'était arrêtée. Et à la fin, c'est ma voix, qui passe par le vocodeur de la ROM de TI.

### 23. The pause, in the logs

Dans les logs : pause à la trame 6500. Reprise à la trame 6500. Même adresse.

Pendant la pause, le son vaut zéro. Parce que QEMU attend le DSP : quand l'ouvrier s'arrête, toute l'usine s'arrête.

---

## Chapitre 4 : TI, qui fait le travail ?

### 24–25. Original firmware

Ça marche. Mais qui travaille ? La ROM, ou mon PC qui triche encore ?

D'abord, le firmware. C'est celui d'OsmocomBB, non modifié. SMS et appels fonctionnent. Le Motorola que vous voyez, c'est juste l'habillage de la fenêtre.

### 26. TI's own firmware

Et celui-ci n'est pas OsmocomBB. C'est le firmware de TI lui-même, avec ses menus, pour un autre Motorola.

Il démarre, il lit sa carte SIM, il trouve la cellule, il s'enregistre. Première réponse du réseau au bout de 12 secondes.

L'appel avec la voix, c'est la prochaine étape. Pas encore fait.

### 27. Demo: the DSP dumps its own ROM

Voilà le test que je préfère. OsmocomBB a un outil qui demande au DSP de lire sa propre mémoire, mot par mot. Je le lance, sans le modifier, sur le téléphone émulé.

Et je compare le résultat avec ce qu'a donné un vrai téléphone.

[Vidéo dsp-dump.mp4, 13 secondes. Tout dire AVANT de lancer.]

### 28. The dump, diffed

Première fois : un mot de différent. Un seul.

Ce n'était pas la ROM. C'était moi : un bout de code côté PC, qui mettait un bit là où il ne fallait pas.

Corrigé. 6 917 lignes sur 6 917.

C'est à ça que sert un dump : il attrape ce que vous avez ajouté.

### 29. The verdict

Un script, sur un Ubuntu vierge. Verdict : OK. Le téléphone est accepté, deux appels établis, la voix descend, la voix remonte.

Ça dit que la chaîne marche. Ça ne dit pas encore qui fait le travail.

### 30. What the ROM hands back

Alors on lit ce que la ROM écrit elle-même sur le tableau blanc.

Le burst de synchro : décodé. Les blocs de contrôle : 186 bons, 14 ratés. Le canal d'appel : 22 sur 22. Et 3 800 blocs de parole.

Et quand on regarde où est le processeur à ces moments-là : il est dans la ROM de TI.

### 31. ROM or host, step by step

Le banc note, pour chaque étape, qui l'a faite.

Quatorze étapes par la ROM. Zéro par le PC. Trois que je n'ai pas observées, je vous les montre.

### 32–34. A5/1

Une surprise. Je cherchais le chiffrement A5/1 dans la ROM. Il n'y est pas.

La ROM donne la clé et le numéro de trame à une porte. Et par cette porte, elle reçoit le flux de chiffrement tout fait.

Le chiffrement est très probablement un bloc matériel, dans le silicium. La ROM ne chiffre pas : elle sous-traite.

[Les deux désassemblages peuvent passer en réserve pour les questions.]

---

## Chapitre 5 : le 23

### 35–36. 23

Chapitre cinq. Encore une preuve tirée de la ROM. Et un FIXME qui a seize ans.

[Slide « 23 ». Silence.]

### 37. The FIXME

Dans le firmware OsmocomBB, le DSP donne l'instant d'arrivée d'un burst, et le firmware lui enlève 23. Avec un commentaire de Harald Welte, mai 2010 : « d'où sort ce 23 magique ? »

### 38. The window

Le téléphone ne sait pas exactement quand le burst va arriver. Alors il ouvre sa fenêtre d'écoute en avance. Pour le burst de synchro, celui qu'il cherche quand il ne connaît pas encore le réseau, il prend large : 23 avant, 23 après.

Le DSP cherche le burst dans cette fenêtre, et il répond : « je l'ai trouvé à telle position ».

Si le burst est parfaitement à l'heure, il n'est pas à la position zéro. Il est à la position 23. Parce que la fenêtre a commencé 23 trop tôt. Exprès.

C'est comme attendre quelqu'un à midi en se postant à la porte à 11h37. S'il est pile à l'heure, vous le voyez arriver au bout de 23 minutes.

Donc le firmware enlève 23 pour retrouver le vrai retard. Le nombre magique, c'est la marge.

### 39. The proof in the ROM

Ça, c'est une belle histoire. Maintenant la preuve. On ouvre la ROM, à deux adresses : b21d et b2b1.

Aux deux endroits, la même instruction : STM. En clair : « range ce nombre dans ce tiroir ».

Le tiroir, c'est AR3. Un des huit registres auxiliaires du C54x. Ils servent de pointeurs, et très souvent de compteurs : une taille de bloc.

L'instruction tient en deux mots. Le premier, 7713, c'est l'opcode : 77 pour STM, 13 pour l'adresse de AR3. C'est pour ça qu'il est identique aux deux adresses. Le second mot, c'est le nombre. Et lui, il change.

À b21d : 191. À b2b1 : 151.

Deux tailles de fenêtre. 151, c'est 3 + 145 + 3 : le burst normal. Et 191, c'est 23 + 145 + 23 : le burst de synchro.

Le voilà, le 23. Gravé dans la ROM.

Et le plus drôle : la même marge est dans OsmocomBB. Dans un autre fichier, écrit trois mois avant le FIXME.

[La slide ne montre pas encore le désassemblage : ajouter les deux lignes STM si tu gardes ce passage.]

### 40. TI wrote it down

Et TI l'a écrit noir sur blanc. Sources de 2003 : une marge de 23 bits pour le burst de synchro. Et la même soustraction, avec un commentaire : 23 bits de garde pour la fenêtre de réception.

### 41. What the firmware does with it

Après la synchro, le firmware n'a plus besoin de prendre large. Il décale son horloge pour se recentrer sur la petite marge, celle de 3.

Et il y a un chemin dans le code qui enlève 23 deux fois. Voulu, ou pas ? Je pose la question, je n'ai pas la réponse.

### 42. Real phones agree

Dernière vérification : des logs de vrais téléphones, publiés sur la liste baseband-devel en 2011 et en 2024. 12 lignes sur 12 collent avec une marge de 23.

Et souvenez-vous du 20 septembre : TOA 24. C'est 23, plus un bit de retard. [À vérifier : 24 − 23 = 1 bit = les « qbits 4 » du log.]

### 43. Demo: the proof, cold

[Vidéo toa23.mp4, temps réel. Regarder la fin : code de sortie zéro.]

Une commande, dans un Ubuntu vierge. Elle va chercher la ROM, construit un désassembleur de 2011, clone OsmocomBB, lit les deux messages de la liste. Et elle vérifie tout.

### 44. Check it yourself

Le script est public. Si j'ai tort, il vous le dira.

---

## Chapitre 6 : le libre

### 45–46. A free ROM

La ROM de TI marche. Mais elle est propriétaire.

Alors j'ai fait ce qu'on fait avec un plat dont on n'a pas la recette : on goûte, et on recuisine.

Je n'ai pas copié une ligne de TI. J'ai pris les normes GSM, qui sont publiques, et libgsm. Le résultat : une ROM en assembleur C54x, que vous pouvez lire, et reconstruire chez vous.

Celle-là, je l'ai écrite avec une IA, en moins de 48 heures. La ROM de TI comme correcteur, le banc comme juge. Mais ces 48 heures n'existent que parce qu'il y a eu les dix mois d'avant.

### 47. The contract

Ce que la ROM libre doit respecter, ce n'est pas le code de TI. C'est le contrat : quelles portes, quelles tailles, quelle interruption à la fin.

Et regardez la taille pour le burst de synchro : 191 échantillons. Le même 191.

### 48. Same bench, other ROM

Même banc, autre ROM. 30 tests réussis. 1 échec : la parole EFR montante. Je vous le dis avant que vous le trouviez.

Le vocodeur rend la même chose que libgsm, bit pour bit, sur 5 000 trames dans chaque sens.

### 49. The price

Le prix. Elle est plus lente : sur le burst de synchro, quatre fois plus de calcul que TI.

Et elle entend moins bien dans le bruit. À 3 décibels : 21 blocs décodés sur 100. TI en décode 57.

TI a eu des années et des ingénieurs. La suite, c'est de rattraper ça.

---

## Fin

### 50. State of the art (now)

Où on en est. Avec la ROM et le firmware de TI, non modifiés : enregistrement, SMS, appels, chiffrement, voix.

La ROM libre : 30 sur 31.

Ce qui reste ouvert, et je préfère le dire moi-même : le téléphone complet avec la ROM libre, de l'enregistrement à l'appel. La preuve que chaque bloc passe bien par la ROM de TI. Et le GPRS. [À METTRE À JOUR si l'appel complet en ROM libre est fait d'ici le 30.]

### 51. Next

La suite, en trois lignes. Une interface graphique, pour voir l'IQ et les téléphones. Du GSM sur LoRa, entre deux bancs. Et sept téléphones aujourd'hui : j'en veux d'autres.

### 52. Who is it for

Pour qui ? Les chercheurs en sécurité : gdb sur le baseband, sans licence radio. Les opérateurs qui tournent sur Osmocom. L'enseignement : trente téléphones, un PC par étudiant. Je l'ai fait en cours.

Et la préservation.

### 53. A MAME for mobile phones?

Quand le matériel disparaît, l'émulation le garde vivant. MAME l'a fait pour les bornes d'arcade.

Un MAME pour les téléphones ? Ce n'est pas un projet. C'est un souhait. Si vous avez de vieux téléphones dans un tiroir, venez me voir.

MAME. QEMU. VirtualBox. And proud to present: qosmo, c54x_exe.

### 54. Bonus: the uplink, hello 40c3 by voice

Un dernier pour la route. Ma voix, codée par le vocodeur de la ROM de TI, envoyée vers le réseau, décodée de l'autre côté.

[Audio. SE TAIRE. La slide avance toute seule à la fin.]

### 55. Thank you

Merci au C3. À l'équipe Osmocom : Harald Welte, Vadim Yanitskiy, Sylvain Munaut. À Mychaela Falconia et FreeCalypso, pour le dump. À Piotr Krysik pour gr-gsm. Aux auteurs de libgsm. À QEMU. À TI, pour la puce. Et à Karsten Nohl, pour la démo.

### 56–58. Questions, Do it yourself, Want to create my talk?

[Rien à dire. Laisser « Do it yourself » à l'écran pendant les questions.]

---

## Points ouverts

1. **Appel complet en ROM libre.** La slide 46 dit « de rien à un appel en 48 heures », la slide 50 dit que le téléphone complet en ROM libre reste ouvert. Les deux phrases doivent dire la même chose le 30.
2. **Slide 39.** Le désassemblage STM n'est pas sur la slide. L'ajouter, ou raccourcir le passage.
3. **TOA 24 (slides 19 et 42).** Vérifier que 24 − 23 = 1 bit correspond bien aux « qbits 4 » du log.
4. **Slide 13.** Je dis « ce qu'il croit être une clé radio » : c'est grgsm_livemon sur un serveur rtl_tcp local. Corrige si le montage est différent.
5. **Pour les questions.** TI écrit 142 dans son en-tête là où le schéma dit 145 : avoir la réponse prête. Et l'ARM émulé (ARM946 dans l'ancien dépôt, ARM7 sur la slide 4).
