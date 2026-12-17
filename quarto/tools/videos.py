#!/usr/bin/env python3
"""tools/videos.py - the videos of the YouTube channel @bastien.baranoff, hosted on c54x.org itself (no player of
YouTube, no third party): builds hosted/videos/index.html from what yt-dlp left in hosted/videos/v/
(<id>.mp4, <id>.jpg, <id>.info.json), and puts a band « en vidéo » with the videos that belong there in the other
pages (PLACES below, after their « voir aussi » band), and in the home page (about/index.html) the section
« Vidéos »: every video, one by one, with the description it has on YouTube. Idempotent. Each player has the browser's own controls and
a « PiP » button (picture in picture) where the browser has it.

To fetch the videos again (pip install yt-dlp), from hosted/videos/v/:
    yt-dlp --playlist-end 20 -f 'bv*[vcodec^=avc1][height<=1080]+ba[ext=m4a]/b[ext=mp4]/b' --merge-output-format mp4 \\
      --write-thumbnail --convert-thumbnails jpg --write-info-json -o '%(id)s.%(ext)s' \\
      --postprocessor-args 'Merger:-movflags +faststart' https://www.youtube.com/@bastien.baranoff/videos
then tools/videos.py, tools/cookies.py and tools/nav.py on hosted/videos/index.html, and rsync (not the .info.json)."""
import glob, hashlib, html, json, os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
D = "hosted/videos/v/"
PLACES = {  # page: the videos shown there (ids), where they fit what the page is about
    "hosted/c54x_exe/index.html": ["-UY50ZZ_mLc", "g6isX3pFa6g", "8nyrx9uo-ic", "94yr3t3wzy4", "GlUOLXBPeJc", "XIVsTOBMrZU", "1DBcFHerwsg"],
    "hosted/qosmo/index.html":    ["49jOSXcyOJI", "ODNSJxn5v6o", "ycXS-huJhe4", "IxR9mf-3rqQ", "0tQz19_6sg8", "OUNHvZf6maM"],
    "hosted/tp/index.html":       ["8nyrx9uo-ic", "g6isX3pFa6g", "O0rcIi3rhE4", "E3IW3HY1tBE", "ZSz0gDkalkQ", "YKczQfoCVMU"],
    "hosted/tp_real/index.html":  ["8nyrx9uo-ic", "g6isX3pFa6g", "O0rcIi3rhE4"],
    "hosted/dm/index.html":       ["Cyx0zwTriBA", "SabE205iqBg", "sQ3MSYnGc-I", "GOt0Hav3Np8", "WWdUX66lsnU"],
    "hosted/fight/index.html":    ["s13TDfBw5v4", "gwXdmwdqZqs", "NlVGCBQXEF4", "sQ3MSYnGc-I"],
    "hosted/telnet/index.html":   ["YKczQfoCVMU", "0tQz19_6sg8", "7fTTiRHItoI"],
    "hosted/faq/index.html":      ["-UY50ZZ_mLc", "O0rcIi3rhE4", "7fTTiRHItoI"],
    # /me (the mirror of bbaranoff.github.io): the projects and the lessons
    "hosted/me/index.html":                 ["-UY50ZZ_mLc", "rA95eVrLz5U", "gwXdmwdqZqs"],
    "hosted/me/projects/index.html":        ["-UY50ZZ_mLc", "gwXdmwdqZqs", "wDtq5AQ6RM8"],
    "hosted/me/projects/qemu-calypso.html": ["94Q_3NAvYM8", "9lTHY-riE80", "GStHswf25Ac", "OUNHvZf6maM", "XIVsTOBMrZU", "ycXS-huJhe4"],
    "hosted/me/projects/telco.html":        ["wDtq5AQ6RM8", "ZSz0gDkalkQ", "9oZVPRsaMN8", "3cZM96enpFw", "v737GwK24GY"],
    "hosted/me/projects/cryptanalyse.html": ["SabE205iqBg", "WWdUX66lsnU", "39nY4-2f3ts", "eg1LXAH8EDA", "jvBuuLbOpTI", "aXoWpTccLAk"],
    "hosted/me/projects/radio_stuff.html":  ["yzgKKJ4b3JQ", "Wt3Up5A56ns", "ZR0HsDPNGxs", "okvXoV0f5P8"],
    "hosted/me/cours/index.html":           ["SabE205iqBg", "rA95eVrLz5U"],
    "hosted/me/cours/telco/index.html":     ["SabE205iqBg", "rA95eVrLz5U", "XIVsTOBMrZU"],
    "hosted/me/cours/telco/1-Lab-GSM-multiPLMN.html":   ["wDtq5AQ6RM8", "v9z-jreuFqw", "8Q6De7mv_ig"],
    "hosted/me/cours/telco/2-QEMU-Calypso.html":        ["94Q_3NAvYM8", "XjhaP6O2xf0", "0tQz19_6sg8", "XIVsTOBMrZU"],
    "hosted/me/cours/telco/3-GSM-etape-par-etape.html": ["GOt0Hav3Np8", "gwXdmwdqZqs", "rA95eVrLz5U"],
    "hosted/me/cours/telco/4-A5-1-cracking.html":       ["SabE205iqBg", "sQ3MSYnGc-I", "WWdUX66lsnU", "pIQK9ponL6c"],
    # the courses (/cours): each chapter gets the videos of its subject
    "hosted/cours/2G/a51.html":        ["SabE205iqBg", "sQ3MSYnGc-I", "GOt0Hav3Np8", "WWdUX66lsnU", "Cyx0zwTriBA", "pIQK9ponL6c", "gwXdmwdqZqs", "s13TDfBw5v4", "NlVGCBQXEF4"],
    "hosted/cours/2G/gsm-basics.html": ["rA95eVrLz5U", "tF4axhj-H9M", "wDtq5AQ6RM8", "ZSz0gDkalkQ", "LPRLLKoSKKY"],
    "hosted/cours/2G/osmocombb.html":  ["49jOSXcyOJI", "ODNSJxn5v6o", "XjhaP6O2xf0", "9lTHY-riE80", "0tQz19_6sg8", "GStHswf25Ac"],
    "hosted/cours/4G/srsran.html":     ["PXLblq6JDss", "Zn2KkymDGe0", "v737GwK24GY", "X2NrNWfmvFM"],
    "hosted/cours/5G/tutorial.html":   ["ZR0HsDPNGxs"],
    "hosted/cours/index.html":         ["SabE205iqBg", "rA95eVrLz5U", "ZR0HsDPNGxs"],
    "hosted/cours/2G/index.html":      ["wDtq5AQ6RM8", "gwXdmwdqZqs", "LPRLLKoSKKY"],
    "hosted/cours/2G/edge.html":       ["v737GwK24GY", "X2NrNWfmvFM"],
    "hosted/cours/4G/index.html":      ["PXLblq6JDss", "VJNy2I-ZTfs", "o_UBszip8LA", "3cZM96enpFw"],
    "hosted/cours/5G/index.html":      ["ZR0HsDPNGxs", "PXLblq6JDss"],
    "hosted/cours/sdr/sdr.html":       ["yzgKKJ4b3JQ", "Wt3Up5A56ns", "Cyx0zwTriBA"],
}
# What each video shows (they have almost no description on YouTube): written from the pictures.
DESC = {
    "-UY50ZZ_mLc": "Six terminaux côte à côte : le mobile OsmocomBB appelle le 600, le layer1 tourne sous QEMU, le DSP C54x est arrêté puis relancé pendant l'appel, et gdb écrit une phrase dans la mémoire de l'ARM. Le firmware affiche « hello 40c3 ».",
    "Cyx0zwTriBA": "La démo de Karsten Nohl (« attacking phone privacy », Black Hat 2010) refaite sans les ondes : l'I/Q est forgé par le banc. À l'écran, le spectre de la cellule et les terminaux qui captent et décodent.",
    "a8Iphw75OBw": "Un essai avec FirmWire, dans la suite du travail de pont entre le DSP du Calypso et un baseband Shannon : les journaux à gauche, une interface de smartphone à droite.",
    "rA95eVrLz5U": "« Telecom Operator : Open Source. No RF. Full Stack. » Le banc complet sur un bureau Ubuntu : BTS, BSC, MSC et cœur de réseau, le spectre et la cascade des porteuses, un appel vers le 600 depuis un softphone, puis l'écran du Motorola émulé.",
    "5DmPsyy1tmY": "Une capture d'écran du même soir, sans montage : l'appel en cours sur le softphone, la cascade du signal, puis le Motorola émulé qui démarre et s'inscrit.",
    "-66sLPYrbYs": "La suite, un quart d'heure plus tard : le banc relancé, le téléphone émulé qui cherche le réseau, la liste des appels.",
    "O0rcIi3rhE4": "Sur une Ubuntu 24.04 live, dans une VM : on clone osmo-minioperator, on construit l'image Docker, on lance la chaîne DSP et on attend le « LOCATION UPDATING ACCEPT ». Les commandes à coller sont dans la description d'origine de la vidéo.",
    "gKLPqoSoLIs": "Le banc dans un notebook JupyterLab : la construction de zéro, le verdict de verif.sh, la comparaison avec le README, les enregistrements.",
    "49jOSXcyOJI": "En accéléré : les paquets, QEMU repris à un commit précis, la configuration, la compilation, puis le Calypso qui démarre et le « Hello World » d'OsmocomBB.",
    "HHnZAG-Mjc8": "osmo-operator dans un navigateur : la constellation, le diagramme de l'œil, le spectre et la cascade, la liste des trames, le journal du démarrage.",
    "ODNSJxn5v6o": "Dans l'application, l'onglet Firmware : le firmware rssi d'OsmocomBB tourne sur l'ARM émulé, et l'écran du Motorola C123 affiche les canaux et leur puissance.",
    "tF4axhj-H9M": "Le tour de l'application de bureau : l'air (I/Q, constellation, œil, grille des bursts), le cœur de réseau et ses terminaux, les couches 2 et 3, la configuration, le wiki.",
    "T_h4Jzwpppw": "Dix minutes sur la version 0.2-2-rc0 : les puces du téléphone, les trames, les téléphones émulés et leurs firmwares, les notebooks.",
    "g6isX3pFa6g": "Le test des paquets .deb sur une Ubuntu propre, en quatre terminaux : le réseau et le PBX, dspcon (le DSP), qosmocon (l'ARM), puis mobile. L'appel vers le 600 est décroché.",
    "8nyrx9uo-ic": "L'installation depuis le PPA Launchpad, puis le banc qui tourne : les journaux du DSP et de la couche 1, et l'appel.",
    "ycXS-huJhe4": "Le firmware d'origine d'un Motorola C139 (FreeCalypso Magnetite) sur le banc : il s'inscrit au réseau 00101, tient un appel de 20 s vers le 600 qui renvoie l'écho, reçoit le SMS « hello from bastien » et l'ouvre.",
    "xI86tBkT5wE": "Le schéma de la puce Calypso, vivant : pendant un appel puis un retrait de la carte SIM, les blocs et leurs registres s'allument (ici l'interface SIM, ISO 7816).",
    "El-Z2wMLljQ": "La page « Puces du téléphone » en détail : le TPU, séquenceur de trame ; le TWL3025 « Iota », la bande de base analogique (AFC, bursts, voix) ; les registres qui bougent pendant un appel.",
    "IxR9mf-3rqQ": "La même vue avec gdb branché sur l'ARM émulé : un point d'arrêt, les registres lus, puis on continue.",
    "7fTTiRHItoI": "La console web de c54x.org, page Messager : deux abonnés du banc s'écrivent comme sur une messagerie des années 2000, par SMS, puis s'appellent ; sur la page Spectres, la voie montante apparaît.",
}
# The older videos (before October 2026): what the title and the description on YouTube say, no more.
DESC.update({
    "GOt0Hav3Np8": "Décoder une capture GSM publique avec gr-gsm quand la clé Kc est déjà connue : le BCCH, puis le SDCCH, puis le canal de voix. Ni radio ni tables : un PC suffit.",
    "WWdUX66lsnU": "La suite : retrouver Kc sur une capture chiffrée, avec deka (la version OpenCL de Kraken) et les tables arc-en-ciel d'A5/1.",
    "LPRLLKoSKKY": "Ce que permet une clé Kc connue en 2G : se faire passer pour l'abonné auprès du réseau, sur un banc de test.",
    "FLUPr-bv35w": "Un trunk SIP qui passe par une liaison LoRa : le premier essai, filmé au téléphone.",
    "yzgKKJ4b3JQ": "Le même trunk SIP, cette fois de LoRa jusqu'à un réseau GSM de laboratoire.",
    "PXLblq6JDss": "Banc de test 4G LTE / 5G NSA : la redirection d'un téléphone de test vers une autre cellule. Recherche en laboratoire, sur son propre matériel.",
    "Zn2KkymDGe0": "Sur le même banc : capturer le trafic réseau d'un téléphone Android de test accroché à la cellule 4G LTE / 5G NSA du laboratoire.",
    "X2NrNWfmvFM": "Une mesure : combien de temps un téléphone reste en 2G après un repli, et comment cette durée tombe à dix minutes.",
    "3cZM96enpFw": "Quarante minutes : monter de zéro un banc d'étude des IMSI-catchers avec des logiciels libres, pour comprendre comment ces appareils fonctionnent et comment s'en protéger.",
    "v737GwK24GY": "La chaîne complète sur le banc : redirection 4G LTE / 5G NSA, itinérance, puis repli vers EDGE, sur un Android de test.",
    "VJNy2I-ZTfs": "Le même repli par redirection, sur un iPhone 11 de test sous iOS 18.5.",
    "o_UBszip8LA": "Ce qu'un iPhone accepte ou refuse côté réseau d'accès radio, essai après essai.",
    "ZR0HsDPNGxs": "Un réseau 5G de laboratoire en logiciels libres : srsRAN Project pour la radio, Open5GS pour le cœur.",
    "sQ3MSYnGc-I": "L'attaque d'A5/1 du début à la fin, en accéléré : la bande-annonce du chapitre du cours.",
    "SabE205iqBg": "Le chapitre A5/1 du cours, en vidéo : de la capture à la clé. L'attaque est simplifiée à une seule table ; il en faut quarante en vrai.",
    "ZSz0gDkalkQ": "Six minutes pour envoyer un SMS sur un réseau GSM entier, légal parce que sans radio : tout tourne sur une machine.",
    "9oZVPRsaMN8": "Un appel entre le réseau GSM sans radio et un téléphone SIP.",
    "IwHX-HgcbU8": "Premier signe de vie du Calypso virtuel : son chargeur répond « pong » à osmoload.",
    "wDtq5AQ6RM8": "Un réseau GSM virtuel à grande échelle : 18 BTS et 144 mobiles Osmocom sur une seule machine.",
    "YdK2Mco4OSw": "Un client web pour piloter le réseau Osmocom depuis le navigateur : l'ancêtre de la console web de ce site.",
    "v9z-jreuFqw": "Le réseau virtuel sort de la machine : du local au distant.",
    "8Q6De7mv_ig": "Le réseau virtuel porte maintenant la voix, avec osmo-gapk.",
    "XjhaP6O2xf0": "Le « Hello World » d'OsmocomBB sur le Calypso émulé.",
    "Wt3Up5A56ns": "Un SMS qui passe par LoRa.",
    "pez7A6uYUwY": "qemu-calypso, un point d'étape : ça avance, ce n'est pas fini.",
    "94Q_3NAvYM8": "qemu-calypso installé par un script et lancé : le firmware reçoit ses premières System Information.",
    "9lTHY-riE80": "Le firmware émulé lit l'identité de la cellule (cell_id) dans les System Information : le « drapeau » est attrapé.",
    "ugTJCB1q0v8": "La preuve de concept du SABM : le mobile émulé ouvre une liaison de couche 2 avec la BTS. Les commandes sont dans la description d'origine.",
    "0tQz19_6sg8": "Le premier SMS sur le baseband virtuel.",
    "JZwI4ULVlfg": "Le SMS reçu par le mobile (MT) passe, mais pas à chaque fois.",
    "FbwVb6BkNyo": "Le banc commence à être utilisable : on s'amuse avec.",
    "GStHswf25Ac": "Le SMS dans les deux sens, reçu (MT) et envoyé (MO), sur qemu-calypso.",
    "79JFHWYjTek": "Le mode « shunt » de qemu-calypso : le chemin court-circuité, assumé comme tel, avant que le DSP soit émulé.",
    "menmwre8sVw": "La voix passe sur qemu-calypso.",
    "30LJZB8Wxbk": "Le réseau Osmocom et qemu-calypso dans une image ISO : le banc dans une boîte.",
    "NlVGCBQXEF4": "Un SMS chiffré en A5/1, forgé par le banc.",
    "OUNHvZf6maM": "La voix chiffrée en A5/1 sur qemu-calypso.",
    "gwXdmwdqZqs": "Le parcours complet sur le banc sans radio : deux Calypso émulés s'enregistrent, reçoivent un SMS et un appel ; la capture A5/1 est faite en direct, puis déchiffrée, voix et SMS.",
    "s13TDfBw5v4": "Forger puis casser une conversation chiffrée en A5/1, de bout en bout, sans rien émettre.",
    "UJ1aw4P7SKE": "Le mobile OsmocomBB sans radio appelle un iPhone, par un trunk SIP.",
    "pIQK9ponL6c": "La démo A5/1 de Karsten Nohl (Black Hat) avec qemu-calypso : un Motorola C123 virtualisé et le réseau Osmocom sans radio, dans une boîte.",
    "kJr8B2xkvL4": "Le drapeau attrapé sous gdb, dans le firmware OsmocomBB émulé.",
    "aJRNoW1p7BI": "La « noRF box » : le banc sans radio, prêt à lancer.",
    "fQ6IiJT433A": "A5/1 et l'ISO du banc sans radio, à télécharger sur pl4y.store.",
    "94yr3t3wzy4": "26 secondes : l'émulateur du DSP C54x exécute ses premières instructions.",
    "uJdDcKQurfE": "Le corrélateur du DSP C54x tourne : c'est lui qui trouve les bursts.",
    "GlUOLXBPeJc": "Le BSIC de la cellule est lu avec le DSP C54x émulé : la synchronisation passe par la vraie ROM.",
    "XIVsTOBMrZU": "« Location Updating Accept » : le mobile est enregistré, avec le DSP C54x émulé et le layer1 d'OsmocomBB.",
    "xRu6VHFzdhs": "Le DSP C54x émulé avec QEMU et layer1.highram.elf : jusqu'aux System Information.",
    "oB0RBw7ibqw": "Le C54x au travail, vu depuis ses journaux.",
    "1DBcFHerwsg": "La voix passe avec le C54x maison.",
    "Vg5hdkcQmSY": "L'image osmo-operator v0.1-4 démarre.",
    "HhoW_LLW_Rk": "Une capture d'écran brute du 30 septembre : douze minutes de travail sur le banc.",
    "E3IW3HY1tBE": "Une installation fraîche d'osmo-operator depuis l'ISO v0.1-6, pour vérifier qu'elle marche ailleurs que chez son auteur.",
    "BtoItXvEmHw": "Une capture d'écran brute du 2 octobre.",
    "ka1ULDzbcR8": "Les tests du DSP et de la pile Osmocom émulés, ensemble.",
    "YKczQfoCVMU": "Changer le LAC du mobile pendant une session sans radio, en local, et voir le réseau réagir.",
    # à côté
    "okvXoV0f5P8": "Cloner une carte NFC Mifare de test.",
    "awiWaB0isIk": "Du rétrogaming sur une OrangePi 5 Plus.",
    "39nY4-2f3ts": "TETRA : la faiblesse de TEA1 (CVE-2022-24402).",
    "eg1LXAH8EDA": "Un casseur de TEA1.",
    "X0jir2wqcZI": "Retrouver le mot de passe d'une Ubuntu de test par force brute.",
    "ex3JXJ-YPs4": "Changer un mot de passe Ubuntu par chroot, avec un accès physique à la machine.",
    "_iFvAZoXIqI": "Force brute sur le mot de passe d'une Ubuntu de test.",
    "TiEYapGeJmU": "Force brute sur sudo.",
    "vibcq9lJnPI": "Force brute sur sudo, encore.",
    "TvlpHROJdBo": "L'attaque des touches rémanentes sur un Windows 11 de test, avec un accès physique. Ne marche pas avec BitLocker.",
    "usViw3G2VYw": "Dolores, une IA pour la sécurité offensive : premiers essais.",
    "qlN9KafGbpo": "Dolores AI, la présentation.",
    "09n56o4VZrU": "BadUSB, de nouveau.",
    "ti1oQ6LwPFE": "Un Windows 11 de laboratoire compromis avec le framework Havoc.",
    "jvBuuLbOpTI": "DST80 : remonter du défi/réponse à la clé (un octet est donné, le vrai calcul est 256 fois plus long).",
    "aXoWpTccLAk": "DST80, la suite.",
    "7yEhc6XRVpc": "Casser de la cryptographie : une séance.",
    "XprLmHSvaAU": "Convertir une réponse de GPT en document LibreOffice / Word.",
})
PLUS = {
    'Wt3Up5A56ns': 'Un message texte qui voyage sur une liaison LoRa, la radio longue portée à très faible débit, avant de rejoindre le réseau : un essai court, filmé tel quel.',
    '0tQz19_6sg8': "C'est la première fois qu'un SMS traverse le baseband virtuel de bout en bout : la BTS l'envoie, le Calypso émulé le reçoit et le firmware l'affiche. Tout ce qui suit (appels, voix, chiffrement) part de là.",
    'menmwre8sVw': "La voix demande beaucoup plus que le signal : un canal de trafic, un codec, de l'audio dans les deux sens, et l'émulation doit suivre le rythme des trames. C'est la première fois qu'on l'entend passer.",
    '1DBcFHerwsg': "« Maison » veut dire que le DSP n'est plus celui du fabricant : c'est notre émulateur C54x qui exécute le code, instruction par instruction, et la voix passe quand même.",
    'Vg5hdkcQmSY': 'Le banc est empaqueté dans une image ISO : on la démarre sur une machine ou dans une VM, et le réseau, le DSP et le mobile émulé se lancent sans rien installer à la main.',
    'BtoItXvEmHw': 'Une séance de travail enregistrée telle quelle, sans montage ni commentaire : on y voit surtout les terminaux du banc et leurs journaux défiler.',
    'okvXoV0f5P8': 'Les cartes Mifare Classic sont connues pour leurs clés faibles. Ici, sur une carte de test à soi, une démonstration de ce que cela permet : lire une carte puis en écrire une copie.',
    'awiWaB0isIk': "Rien à voir avec les télécoms, juste une pause : la carte OrangePi 5 Plus, un petit ordinateur ARM, fait tourner des jeux d'arcade rétro.",
    '39nY4-2f3ts': "TETRA est la radio numérique des services de secours et de la police. Son chiffrement TEA1, public depuis 2023, a une clé effective réduite qui se casse en quelques minutes : c'est la faille CVE-2022-24402.",
    'eg1LXAH8EDA': "L'outil qui exploite cette faiblesse : à partir d'un échantillon de flux chiffré en TEA1, il retrouve la clé effective, bien plus courte que les 80 bits annoncés.",
    'X0jir2wqcZI': "Essai sur une machine de test à soi : un programme essaie les mots de passe l'un après l'autre jusqu'à trouver le bon. Un mot de passe long et aléatoire rend cette méthode inutile.",
    '_iFvAZoXIqI': 'Une autre séance de la même expérience : le temps que prend la force brute dépend entièrement de la longueur et du hasard du mot de passe.',
    'TiEYapGeJmU': "sudo demande le mot de passe de l'utilisateur : sur une machine de test, un essai automatique de mots de passe pour voir à quelle vitesse il tombe.",
    'vibcq9lJnPI': "Une seconde passe de l'expérience, avec d'autres réglages, sur la même machine de test.",
    '09n56o4VZrU': "Une clé USB qui se fait passer pour un clavier et tape toute seule des commandes : l'attaque BadUSB, ici sur une machine de test. La parade est de ne pas brancher une clé dont on ne connaît pas l'origine.",
    'aXoWpTccLAk': "La suite de l'étude du DST80, le chiffrement de transpondeurs d'immobilisation de voitures : comment on remonte du défi/réponse à la clé quand la structure du calcul est connue.",
    '7yEhc6XRVpc': "Une séance de cryptanalyse enregistrée en direct : on part d'un chiffrement faible, on cherche où il fuit, puis on le casse.",
    'qlN9KafGbpo': "La présentation de Dolores, une IA pensée pour assister les tests d'intrusion : à quoi elle sert, comment elle s'intègre au travail d'un auditeur, et ce qu'elle ne fait pas à sa place.",
    'usViw3G2VYw': "Les premiers essais de Dolores sur des machines de laboratoire : l'IA propose des pistes, l'humain décide de ce qui est testé.",
    'ti1oQ6LwPFE': "Havoc est un framework de commande et contrôle libre, utilisé par les équipes de test d'intrusion. Ici, sur un Windows 11 de laboratoire, la démonstration de ce que voit un défenseur.",
    'ex3JXJ-YPs4': "Avec un accès physique, on démarre la machine sur un autre système, on monte le disque et on change le mot de passe en chroot : c'est pourquoi le chiffrement du disque compte.",
    'XprLmHSvaAU': 'Une petite astuce de bureau : récupérer une réponse de GPT et la convertir proprement en document LibreOffice ou Word, avec ses titres et ses listes.',
    'FLUPr-bv35w': "SIP est le protocole de la téléphonie sur IP, LoRa une radio à très faible débit : faire passer l'un sur l'autre est un défi, tant la bande passante est étroite.",
    'yzgKKJ4b3JQ': "Le même lien, mais l'appel va jusqu'à un réseau GSM de laboratoire : un téléphone SIP d'un côté, un mobile GSM de l'autre, avec de la radio longue portée au milieu.",
    '9oZVPRsaMN8': "Une passerelle SIP entre le réseau GSM sans radio du banc et un softphone : on compose, ça sonne de l'autre côté, la voix passe dans les deux sens.",
    'UJ1aw4P7SKE': 'Le mobile OsmocomBB émulé, sans la moindre onde, appelle un iPhone réel grâce à une passerelle SIP : le pont entre le banc et le téléphone de tous les jours.',
    'IwHX-HgcbU8': "osmoload est l'outil qui charge un programme dans un Calypso. Son « ping/pong » prouve que le chargeur du Calypso virtuel est vivant, c'était la première marche de tout le reste.",
    'v9z-jreuFqw': "Le réseau virtuel n'est plus enfermé dans une seule machine : les mobiles et la BTS peuvent maintenant se parler à travers un réseau, d'un poste à l'autre.",
    '8Q6De7mv_ig': "osmo-gapk est la brique qui encode et décode la voix : en l'ajoutant au réseau virtuel, les appels transportent enfin du son et plus seulement de la signalisation.",
    'XjhaP6O2xf0': "Le « Hello World » d'OsmocomBB : le firmware du mobile démarre sur le Calypso émulé et affiche son message. Pour un firmware de téléphone, c'est le premier signe qu'il vit.",
    'pez7A6uYUwY': "Un point d'étape dans la construction de qemu-calypso : ce qui marche, ce qui ne marche pas encore, et ce qu'il reste à émuler avant de pouvoir appeler.",
    'JZwI4ULVlfg': "Un bogue qu'on traque : le SMS reçu par le mobile (MT) arrive, mais seulement une fois sur deux. Les essais ici servent à voir quand ça casse.",
    'FbwVb6BkNyo': "Le moment où le banc arrête d'être un chantier : le réseau démarre, le mobile s'inscrit, on peut enfin essayer des choses sans tout redémarrer.",
    'GStHswf25Ac': 'Le SMS dans les deux sens : MO (envoyé par le mobile) et MT (reçu par lui). Les deux chemins passent par la couche 2 et par le centre de messages du réseau.',
    '30LJZB8Wxbk': "Tout le banc, réseau Osmocom et qemu-calypso, est gravé dans une image ISO bootable : l'idée est que n'importe qui puisse le reproduire sans passer par la compilation.",
    'NlVGCBQXEF4': "Un SMS dont les bursts sont chiffrés en A5/1, le chiffrement du GSM : le banc le fabrique de bout en bout, de quoi ensuite l'attaquer sur une capture.",
    'OUNHvZf6maM': 'La voix elle-même chiffrée en A5/1 : le flux du codec est mélangé à la suite pseudo-aléatoire, trame par trame, et le mobile émulé le déchiffre comme un vrai.',
    's13TDfBw5v4': "Forger un appel chiffré, puis le casser : la capture est faite sur le banc lui-même, donc sans rien émettre, et l'attaque retrouve la clé à partir des tables arc-en-ciel.",
    'kJr8B2xkvL4': "Un « drapeau » est ici une valeur que le firmware doit lire : avec gdb branché sur l'ARM émulé, on pose un point d'arrêt et on l'attrape en plein vol.",
    'aJRNoW1p7BI': 'La « noRF box » est le nom de la boîte : tout le banc GSM, sans antenne ni SDR, sur une seule machine. La vidéo montre son démarrage et ses premiers résultats.',
    'fQ6IiJT433A': "L'image du banc sans radio et la démo d'A5/1, mises à disposition sur pl4y.store : on la télécharge, on la démarre et on refait l'expérience chez soi.",
    '94yr3t3wzy4': "Quelques secondes d'émulation, mais c'est le moment où le DSP du Calypso, un TMS320C54x, exécute pour la première fois les instructions de sa propre ROM dans notre émulateur.",
    'uJdDcKQurfE': "Le corrélateur est la partie du DSP qui cherche la séquence d'apprentissage dans le signal reçu : c'est lui qui dit où commence un burst, donc c'est lui qui rend la réception possible.",
    'oB0RBw7ibqw': "Les journaux de l'émulateur C54x : adresses, instructions décodées, accès mémoire. C'est la vue d'un développeur d'émulateur plutôt que celle d'un utilisateur.",
    'HhoW_LLW_Rk': "Douze minutes de travail brut sur le banc, avec ses essais et ses retours en arrière : pas de montage, c'est la manière dont le projet avance au quotidien.",
    'ka1ULDzbcR8': "Les tests de non-régression : le DSP émulé et la pile Osmocom tournent ensemble, et on vérifie que le mobile s'inscrit encore après chaque changement.",
    'VJNy2I-ZTfs': 'Un iPhone 11 sous iOS 18.5 est redirigé de la 4G vers un réseau plus ancien : le test sert à comprendre quelles redirections un iPhone accepte et lesquelles il ignore.',
    'o_UBszip8LA': "Une série d'essais côté réseau d'accès radio sur un iPhone de test : on change un paramètre de la cellule, on observe si le téléphone suit, on note.",
    'sQ3MSYnGc-I': "Une version courte de l'attaque : capture, recherche de la clé Kc dans les tables, déchiffrement. La version complète est dans le chapitre A5/1 du cours.",
    'X2NrNWfmvFM': 'Un téléphone ramené en 2G ne repasse pas toujours en 4G tout de suite : la mesure compte combien de temps il reste en 2G, et comment un réglage de la cellule ramène cette durée à dix minutes.',
    'LPRLLKoSKKY': "Avec la clé Kc, on peut se faire passer pour l'abonné : le réseau reconnaît le chiffrement et ne voit pas la différence. Une raison de plus pour laquelle A5/1 est abandonné.",
    'WWdUX66lsnU': "Retrouver Kc : on cherche dans des tables arc-en-ciel calculées à l'avance le bout de suite pseudo-aléatoire connu de la capture, avec une carte graphique via OpenCL.",
}
for _k, _v in PLUS.items():
    DESC[_k] = DESC[_k] + " " + _v
# Before the story of the autumn: the older videos, by period (oldest first), each period led in by a sentence.
AVANT = [
    ("2024 : déchiffrer le GSM", "Le point de départ, deux ans avant le talk : comprendre A5/1 en le cassant, sur des captures publiques.", ["GOt0Hav3Np8", "WWdUX66lsnU", "LPRLLKoSKKY"]),
    ("2025 : LoRa, la 4G et le repli vers la 2G", "Un détour par LoRa, puis par le réseau d'accès : pourquoi la 2G compte encore. Un téléphone moderne peut y être ramené.", ["FLUPr-bv35w", "yzgKKJ4b3JQ", "PXLblq6JDss", "Zn2KkymDGe0", "X2NrNWfmvFM", "3cZM96enpFw", "v737GwK24GY", "VJNy2I-ZTfs", "o_UBszip8LA", "ZR0HsDPNGxs"]),
    ("Automne 2025 : A5/1, le cours", "Retour à A5/1, cette fois pour l'enseigner : c'est le chapitre du cours et le sujet du DM.", ["sQ3MSYnGc-I", "SabE205iqBg"]),
    ("Hiver 2025-2026 : un réseau sans radio", "Tout cela demandait des radios, donc des autorisations. D'où l'idée qui mène au talk : garder le réseau, enlever les ondes.", ["ZSz0gDkalkQ", "9oZVPRsaMN8", "IwHX-HgcbU8", "wDtq5AQ6RM8", "YdK2Mco4OSw", "v9z-jreuFqw", "8Q6De7mv_ig", "XjhaP6O2xf0", "Wt3Up5A56ns"]),
    ("Printemps 2026 : qemu-calypso", "Le réseau est virtuel, mais le téléphone est encore un programme de PC. L'étape suivante : émuler le vrai téléphone, et y faire tourner son firmware.", ["pez7A6uYUwY", "94Q_3NAvYM8", "9lTHY-riE80", "ugTJCB1q0v8", "0tQz19_6sg8", "JZwI4ULVlfg", "FbwVb6BkNyo", "GStHswf25Ac"]),
    ("Été 2026 : la voix, puis A5/1 sans les ondes", "Le SMS passe. Viennent la voix, le chiffrement, et la démo de Nohl refaite sans rien émettre.", ["79JFHWYjTek", "menmwre8sVw", "30LJZB8Wxbk", "NlVGCBQXEF4", "OUNHvZf6maM", "gwXdmwdqZqs", "s13TDfBw5v4", "UJ1aw4P7SKE", "pIQK9ponL6c", "kJr8B2xkvL4", "aJRNoW1p7BI", "fQ6IiJT433A"]),
    ("Juillet à octobre 2026 : le DSP C54x", "Il restait un raccourci : le DSP était contourné. En juillet, son émulateur exécute ses premières instructions ; en septembre, le mobile s'enregistre avec la vraie ROM.", ["94yr3t3wzy4", "uJdDcKQurfE", "GlUOLXBPeJc", "XIVsTOBMrZU", "xRu6VHFzdhs", "oB0RBw7ibqw", "1DBcFHerwsg", "Vg5hdkcQmSY", "HhoW_LLW_Rk", "E3IW3HY1tBE", "BtoItXvEmHw", "ka1ULDzbcR8", "YKczQfoCVMU"]),
]
# Boxes in the manner of Sphinx (note, warning, tip), under the sentence that leads in a period: title of the period -> (kind, title, text)
def adm(kind, titre, texte): return '<div class="c3-adm %s"><b>%s</b><div>%s</div></div>\n' % (kind, e(titre), texte)
ADM = {
    "2024 : déchiffrer le GSM": ("note", "Note", "Ces captures sont publiques et faites pour s'exercer. Le même exercice, pas à pas : le <a href=\"/dm/\">DM</a> et le <a href=\"/cours/2G/a51.html\">cours A5/1</a>."),
    "2025 : LoRa, la 4G et le repli vers la 2G": ("warning", "Avertissement", "Ces vidéos montrent de la recherche en laboratoire : mon matériel, mes téléphones de test, mes cartes SIM. Intercepter les communications de quelqu'un d'autre, ou émettre sur des fréquences sous licence, est illégal. C'est justement pour ne plus rien émettre que la suite du projet se passe sans radio."),
    "Hiver 2025-2026 : un réseau sans radio": ("note", "Note", "À partir d'ici, plus rien n'est émis sur les ondes : le signal I/Q circule entre des programmes, sur une seule machine."),
    "Printemps 2026 : qemu-calypso": ("tip", "Astuce", "Pour refaire ces étapes sur sa propre machine : le <a href=\"/tp/\">TP</a> installe le banc sur Ubuntu 24.04 en suivant le même chemin."),
    "Juillet à octobre 2026 : le DSP C54x": ("note", "Note", "La ROM du DSP n'est pas distribuée ici : elle vient du dump public de FreeCalypso, et pas un octet n'en est modifié. Le détail : <a href=\"/c54x_exe/\">c54x_exe</a>."),
    "À côté": ("warning", "Avertissement", "Sécurité offensive sur des machines de test qui m'appartiennent. À ne refaire que sur son propre matériel, ou avec une autorisation écrite."),
}
# The periods as a diagram (mermaid): on the home page Quarto's own mermaid draws it (class mermaid-js), on
# /videos/ the one tools/c3-nav.js loads from /mermaid.min.js
FRISE = """flowchart LR
  A["2024<br>déchiffrer le GSM"] --> B["2025<br>4G, repli vers la 2G"] --> C["hiver 2025-26<br>un réseau sans radio"] --> D["printemps 2026<br>qemu-calypso"]
  D --> E["été 2026<br>la voix, A5/1"] --> F["juil. - oct. 2026<br>le DSP C54x"] --> G["automne 2026<br>le banc, le 40C3"]
"""
# the same periods in plain HTML, for the home page (Quarto's mermaid there has its own, dimmer, colours)
FRISE_HTML = '<ol class="c3-frise">%s</ol>\n' % "".join('<li><b>%s</b>%s</li>' % x for x in [
    ("2024", "déchiffrer le GSM"), ("2025", "4G, repli vers la 2G"), ("hiver 2025-26", "un réseau sans radio"), ("printemps 2026", "qemu-calypso"),
    ("été 2026", "la voix, A5/1"), ("juil. - oct. 2026", "le DSP C54x"), ("automne 2026", "le banc, le 40C3")])
# Not about the talk: on /videos/ only, not in the story of the home page.
ACOTE = ["okvXoV0f5P8", "awiWaB0isIk", "39nY4-2f3ts", "eg1LXAH8EDA", "X0jir2wqcZI", "ex3JXJ-YPs4", "_iFvAZoXIqI", "TiEYapGeJmU", "vibcq9lJnPI",
         "TvlpHROJdBo", "usViw3G2VYw", "qlN9KafGbpo", "09n56o4VZrU", "ti1oQ6LwPFE", "jvBuuLbOpTI", "aXoWpTccLAk", "7yEhc6XRVpc", "XprLmHSvaAU"]
# The home page: the videos in the order they were made, in four chapters, each one led in by a sentence.
STORY = [
    ("Octobre : la preuve que ça marche", "Tout part d'une démo de 45 secondes, tournée début octobre pour la soumission au 40C3.", "-UY50ZZ_mLc"),
    (None, "Le téléphone émulé tient un appel. Reste à montrer que ce qu'il échange est du vrai GSM : le lendemain, la démo de Nohl est rejouée dessus.", "Cyx0zwTriBA"),
    (None, "Le même jour, un pas de côté : et si le pont vers le DSP servait à un autre baseband que le Calypso ?", "a8Iphw75OBw"),
    ("Fin octobre : un opérateur entier, sans radio", "Trois semaines plus tard, le téléphone n'est plus seul : il a un réseau complet autour de lui.", "rA95eVrLz5U"),
    (None, "Le soir même, deux captures brutes du banc au travail.", "5DmPsyy1tmY"),
    (None, "", "-66sLPYrbYs"),
    (None, "Un banc qui ne tourne que chez son auteur ne prouve rien. Cinq jours après, il tient dans un conteneur que chacun peut lancer en trois minutes.", "O0rcIi3rhE4"),
    (None, "Et pour qui veut vérifier plutôt que croire : le même banc, pas à pas, dans un notebook.", "gKLPqoSoLIs"),
    (None, "Dernière vérification de l'automne : tout reconstruire depuis les sources, sur une machine vierge.", "49jOSXcyOJI"),
    ("Début décembre : le banc devient une application", "Jusque-là, le banc était une poignée de terminaux. Fin novembre, il reçoit une interface : osmo-operator.", "HHnZAG-Mjc8"),
    (None, "L'interface montre aussi le téléphone lui-même, avec son écran.", "ODNSJxn5v6o"),
    (None, "Puis l'application de bureau, onglet par onglet.", "tF4axhj-H9M"),
    (None, "Le même jour, la visite complète de la version candidate.", "T_h4Jzwpppw"),
    (None, "Une application ne sert à rien si elle ne s'installe pas. Deux jours plus tard, les paquets sont testés sur une machine propre.", "g6isX3pFa6g"),
    (None, "Le lendemain, la même chose depuis le dépôt public : c'est le chemin que suit le TP.", "8nyrx9uo-ic"),
    ("14 décembre : à l'intérieur de la puce", "Le banc est installable. Il peut alors recevoir autre chose qu'OsmocomBB : le firmware d'origine d'un Motorola.", "ycXS-huJhe4"),
    (None, "Puisque toute la puce est émulée, on peut la regarder travailler.", "xI86tBkT5wE"),
    (None, "La même vue, bloc par bloc.", "El-Z2wMLljQ"),
    (None, "Et ce qu'aucun vrai téléphone ne permet : arrêter la puce au milieu d'un appel.", "IxR9mf-3rqQ"),
    (None, "Pour finir, le banc ouvert à tous dans le navigateur. C'est la console web de ce site.", "7fTTiRHItoI"),
]
V = []
for p in glob.glob(D + "*.info.json"):
    j = json.load(open(p, encoding="utf-8"))
    if j.get("_type") == "playlist" or not os.path.exists(D + j["id"] + ".mp4"): continue
    V.append(j)
V.sort(key=lambda j: (j.get("upload_date", ""), -(j.get("playlist_index") or 0)), reverse=True)
BY = {j["id"]: j for j in V}
e = lambda s: html.escape(str(s), quote=True)
dur = lambda s: "%d:%02d" % (int(s) // 60, int(s) % 60)
date = lambda d: "%s-%s-%s" % (d[:4], d[4:6], d[6:]) if d else ""

def ver(i):   # ?v= for a video and its picture: Cloudflare keeps them 4 hours; a re-encoded file is a new address
    return hashlib.md5(("%d" % os.path.getsize(D + i + ".mp4")).encode()).hexdigest()[:8]

def fig(j):
    i = j["id"]; poster = ' poster="/videos/v/%s.jpg?v=%s"' % (i, ver(i)) if os.path.exists(D + i + ".jpg") else ""
    return ('<figure><video controls preload="none" playsinline%s src="/videos/v/%s.mp4?v=%s"></video>'
            '<figcaption><b>%s</b><span>%s · %s</span><span class="d">%s</span></figcaption></figure>\n') % (poster, i, ver(i), e(j["title"]), date(j.get("upload_date", "")), dur(j.get("duration") or 0), e(DESC.get(i, "")))

CSS = '''<style>
.c3-vids{display:grid;grid-template-columns:minmax(0,1fr);max-width:1100px;gap:20px;margin:1.2em 0 2em;text-align:left}.c3-vids figure{display:flex;flex-wrap:wrap}.c3-vids figure video{flex:2 1 440px;width:auto;min-width:0}.c3-vids figure figcaption{flex:1 1 240px;min-width:0;align-self:center}
.c3-vids figure{margin:0;border:2px solid #75b44b;background:#031202;position:relative;min-width:0}
.c3-vids video{display:block;width:100%;aspect-ratio:16/9;background:#000;object-fit:contain}
.c3-vids figcaption{padding:.55em .8em .65em;font:400 .85rem/1.4 Hack,monospace;color:#9fc9a8}
.c3-vids figcaption span.d{display:block;margin-top:.35em;color:#ebedf0}
.c3-vids figcaption b{display:block;color:#F28931!important;font-size:1.05em;overflow-wrap:anywhere}
.c3-vids button.pip{position:absolute;top:8px;right:8px;font:700 12px/1 Hack,monospace;padding:6px 8px;background:#001300;color:#F28931;border:2px solid #F28931;cursor:pointer;opacity:.85}
.c3-vids button.pip:hover{background:#F28931;color:#001300;opacity:1}
.c3-adm{--c:#15ada3;margin:1.2em 0;border:2px solid var(--c);background:rgba(0,0,0,.28);font-family:Hack,monospace;font-size:.88rem;line-height:1.5;text-align:left;color:#ebedf0}
.c3-adm>b{display:block;padding:.3em .8em;background:var(--c);color:#031202;font-weight:700}
.c3-adm>div{padding:.6em .8em}.c3-adm>div>p{margin:.3em 0}
.c3-adm.warning{--c:#ffbc40}.c3-adm.danger{--c:#F28931}.c3-adm.tip{--c:#75b44b}
.c3-adm{--c:#15ada3;margin:1.2em 0;border:2px solid var(--c);background:rgba(0,0,0,.28);font-family:Hack,monospace;font-size:.88rem;line-height:1.5;text-align:left;color:#ebedf0}
.c3-adm>b{display:block;padding:.3em .8em;background:var(--c);color:#031202;font-weight:700}
.c3-adm>div{padding:.6em .8em}.c3-adm>div>p{margin:.3em 0}
.c3-adm.warning{--c:#ffbc40}.c3-adm.danger{--c:#F28931}.c3-adm.tip{--c:#75b44b}
pre.mermaid{background:none!important;border:0!important;padding:0!important;margin:1.2em auto!important;text-align:center;white-space:pre;overflow:visible}
pre.mermaid:not([data-processed]):not(.mermaid-js){visibility:hidden;max-height:120px}
pre.mermaid svg{max-width:100%!important;height:auto!important}
.c3-vidband{border:2px solid #F28931;padding:.7em .9em 0;margin:1.2em 0 1.6em}
.c3-vidband>.t{font:400 1.5rem/1 "Jersey 10",Hack,monospace;color:#F28931;letter-spacing:1px}
.c3-vidband>a{float:right;font:700 .85rem/1.6 Hack,monospace;padding:.1em .6em;background:#F28931;color:#031202!important;text-decoration:none!important;border:0!important}
.c3-vidband .c3-vids{margin:.8em 0 .9em}
@media print{.c3-vidband,.c3-vids{display:none}}
</style>'''
JS = '''<script>
(function () {   // « PiP »: the video in a small window that stays above the others, where the browser can
  if (!document.pictureInPictureEnabled) return;
  document.querySelectorAll('.c3-vids figure').forEach(function (f) {
    var v = f.querySelector('video'); if (!v || f.querySelector('.pip')) return;
    var b = document.createElement('button'); b.type = 'button'; b.className = 'pip'; b.textContent = 'PiP'; b.title = 'image dans l\\u2019image';
    b.addEventListener('click', function () {
      if (document.pictureInPictureElement === v) { document.exitPictureInPicture(); return; }
      (v.readyState ? Promise.resolve() : new Promise(function (ok) { v.addEventListener('loadedmetadata', ok, { once: true }); v.preload = 'metadata'; v.load(); }))
        .then(function () { return v.requestPictureInPicture(); }).then(function () { v.play(); }).catch(function () {});
    });
    f.appendChild(b);
  });
})();
</script>'''

# ---- /videos/
TEASER = ('<div class="c3-vids" style="grid-template-columns:minmax(0,1fr);max-width:760px"><figure><video controls preload="none" playsinline poster="/videos/bande-annonce.jpg" src="/videos/bande-annonce.mp4"></video>'
          '<figcaption><b>La bande-annonce</b><span>1:00 · trois secondes de chacune, dans l\'ordre, sans le son</span></figcaption></figure></div>\n') if os.path.exists("hosted/videos/bande-annonce.mp4") else ""
def groupe(titre, intro, ids, n):
    ids = [i for i in ids if i in BY]
    return ('<h2 id="p%d">%s</h2>\n%s<div class="c3-vids">\n%s</div>\n' % (n, e(titre), ('<p>%s</p>\n' % e(intro) if intro else "") + (adm(*ADM[titre]) if titre in ADM else ""), "".join(fig(BY[i]) for i in ids))) if ids else ""
RECENT = [x[2] for x in STORY][::-1]
SECTIONS = [("Automne 2026 : le chemin vers le 40C3", "Le téléphone entièrement émulé, du premier appel à la console web de ce site.", RECENT)] + \
           [(t, l, ids[::-1]) for t, l, ids in AVANT[::-1]] + [("À côté", "D'autres sujets, sans rapport avec le talk.", ACOTE[::-1])]
GROUPES = '<pre class="mermaid">%s</pre>\n' % e(FRISE) + '<nav class="som" aria-label="Périodes">%s</nav>\n' % "".join('<a href="#p%d">%s</a>' % (n, e(t.split(" : ")[0])) for n, (t, l, ids) in enumerate(SECTIONS)) + \
          "".join(groupe(t, l, ids, n) for n, (t, l, ids) in enumerate(SECTIONS))
cv = hashlib.md5(open("tools/c3-page.css", "rb").read()).hexdigest()[:10]
page = '''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Vidéos — c54x.org</title>
<meta name="description" content="Les vidéos du projet, hébergées sur c54x.org : le Calypso émulé, le DSP, le banc GSM, osmo-operator.">
<!-- built by tools/videos.py: do not edit by hand -->
<link rel="stylesheet" href="/fonts/fonts.css">
<link rel="stylesheet" href="/c3-page.css?v=%s">
%s
<style>
nav.som{display:flex;flex-wrap:wrap;gap:8px;margin:1.2em 0}
nav.som a{padding:.25em .7em;background:#F28931;color:#031202!important;font-weight:700;border:0!important;text-decoration:none!important}
nav.som a:hover{background:#FAB93E}</style>
</head>
<body>
<h1>Vidéos</h1>
<p>Les %d vidéos de la chaîne <a href="https://www.youtube.com/@bastien.baranoff">YouTube</a>, hébergées ici : elles se lisent sans YouTube, sans traceur. Le bouton <strong>PiP</strong> détache une vidéo dans une petite fenêtre qui reste au-dessus des autres. Les démos du talk sont <a href="/about/#demos">dans le dossier</a>, et la page d'accueil <a href="/#videos">raconte ces vidéos dans l'ordre</a>.</p>
%s%s
%s
</body>
</html>
''' % (cv, CSS, len(V), TEASER, GROUPES, JS)
open("hosted/videos/index.html", "w", encoding="utf-8").write(page)
print("videos: %d on /videos/" % len(V))

# ---- the band « en vidéo » in the other pages
RX = re.compile(r'\n?<!--c3-vidband-->.*?<!--/c3-vidband-->\n?', re.S)
for p, ids in PLACES.items():
    if not os.path.exists(p): print("videos: no such page, skipped:", p); continue
    s = RX.sub("", open(p, encoding="utf-8").read())
    ids = [i for i in ids if i in BY]
    if ids:
        # where: /cours (Sphinx) before its footer; /me at the end of the article; a page with a « voir aussi »
        # band right after it; any other page at the end, before the cookie banner
        if "hosted/cours/" in p: m = re.search(r'<footer>', s); at = m and m.start()
        elif "hosted/me/" in p:  m = re.search(r'</article>', s) or re.search(r'</main>', s); at = m and m.start()
        else:
            m = re.search(r'<nav class="c3-refs[^>]*>.*?</nav><!--/c3-refs-->', s, re.S); at = m and m.end()
            if not m: m = re.search(r'<script>\s*\(function|<!--c3-cookies-->|</body>', s); at = m and m.start()
        assert m, p
        b = '\n<!--c3-vidband-->%s<div class="c3-vidband"><a href="/videos/">toutes les vidéos →</a><span class="t">en vidéo</span><div class="c3-vids">\n%s</div></div>%s<!--/c3-vidband-->\n' % (
            CSS, "".join(fig(BY[i]) for i in ids), JS)
        s = s[:at] + b + s[at:]
    open(p, "w", encoding="utf-8").write(s); print("videos: %d in %s" % (len(ids), p))

# ---- the home page (about/index.html): every video, one by one, with its description
def orig(j):   # the description the video has on YouTube, when it has one
    t = (j.get("description") or "").strip().replace("https(://", "https://")
    return '<pre class="orig">%s</pre>' % e(t) if t else ""
CSS1 = '''<style>
.c3-yt article{display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:22px;margin:0 0 28px;padding:0 0 28px;border-bottom:2px solid rgba(117,180,75,.3);align-items:start}
.c3-yt article:last-child{border-bottom:0}
.c3-yt .c3-vids{display:block;margin:0;max-width:none;width:auto}.c3-yt .c3-vids figure{display:block}.c3-yt .c3-vids figure video{width:100%}
.c3-yt h3{margin:0 0 .3em;font:700 1.05rem/1.35 Hack,monospace;color:#F28931;border:0;overflow-wrap:anywhere}
.c3-yt .quand{font-size:.8rem;color:#9fc9a8;margin:0 0 .7em}
.c3-yt .desc{font-size:.9rem;line-height:1.5;margin:0}
.c3-yt pre.orig{font-size:.75rem;line-height:1.4;margin:.8em 0 0;padding:.7em;white-space:pre-wrap;overflow-wrap:anywhere;border-left:3px solid #15ada3;background:rgba(117,180,75,.07);color:#ebedf0}
.c3-yt div.ch{margin:1.8em 0 .6em;font:400 2.1rem/1.05 "Jersey 10",Hack,monospace;color:#75b44b;letter-spacing:1px}
.c3-yt p.lien{margin:0 0 14px;padding:.5em .9em;border-left:6px solid #F28931;font-size:.95rem;line-height:1.5;color:#ebedf0}
.c3-frise{list-style:none;display:flex;flex-wrap:wrap;gap:8px 26px;margin:1.2em 0 1.6em;padding:0}
.c3-frise li{position:relative;margin:0;padding:.4em .7em;border:2px solid #75b44b;background:#0c2a0c;font:400 .8rem/1.35 Hack,monospace;color:#ebedf0}
.c3-frise li::before,.c3-frise li::marker{content:none}
.c3-frise li b{display:block;color:#ffbc40}
.c3-frise li+li::after{content:"→";position:absolute;left:-21px;top:50%;transform:translateY(-50%);color:#F28931;font-weight:700}
.c3-yt .teaser{margin:0 0 1.5em}.c3-yt .teaser figure{max-width:760px}
.c3-yt{container-type:inline-size}
@media(max-width:900px){.c3-yt article{grid-template-columns:1fr;gap:12px}}
@container (max-width:700px){.c3-yt article{grid-template-columns:1fr;gap:12px}}
@media print{.c3-yt{display:none}}
</style>'''
def art(j):
    i = j["id"]; poster = ' poster="/videos/v/%s.jpg?v=%s"' % (i, ver(i)) if os.path.exists(D + i + ".jpg") else ""
    return ('<article><div class="c3-vids"><figure><video controls preload="none" playsinline%s src="/videos/v/%s.mp4?v=%s"></video></figure></div>'
            '<div><h3>%s</h3><p class="quand">%s · %s</p><p class="desc">%s</p>%s</div></article>\n') % (
            poster, i, ver(i), e(j["title"]), date(j.get("upload_date", "")), dur(j.get("duration") or 0), e(DESC.get(i, "")), orig(j))
TOUS = [x[2] for x in STORY] + [i for _, _, ids in AVANT for i in ids] + ACOTE
assert sorted(TOUS) == sorted(BY), "STORY + AVANT + ACOTE and the videos on disk differ: %s" % (set(BY) ^ set(TOUS))
assert not set(BY) - set(DESC), "no description: %s" % (set(BY) - set(DESC))
# The story is NOT one block: it is cut in pieces (a period, or half of a long one), and each piece goes at the end
# of a section of the text, in the order of the page - so there is text, and the photos of tools/about-media.py,
# between the videos. PIECES: (title, sentence that leads in, html of the videos).
PIECES = []
for ch, lien, ids in AVANT:
    n = (len(ids) + 1) // 2 if len(ids) >= 9 else len(ids)
    PIECES.append((ch, lien, (adm(*ADM[ch]) if ch in ADM else "") + "".join(art(BY[i]) for i in ids[:n])))
    if ids[n:]: PIECES.append((ch + " (suite)", "", "".join(art(BY[i]) for i in ids[n:])))
for ch, lien, i in STORY:
    if ch: PIECES.append((ch, "", ""))
    t, l, h = PIECES[-1]
    PIECES[-1] = (t, l, h + ('<p class="lien">%s</p>\n' % e(lien) if lien else "") + art(BY[i]))
SLOTS = ["en-fran", "sources-officielles", "presse-et-encyclop", "photos-du-congr", "le-contexte-technique", "korben", "slate", "ccc-pr", "edri",
         "wikip", "euronews", "heise", "bpb", "osmocombb", "mon-projet-qemu-calypso"]   # sections of about/index.html, by the beginning of their id
assert len(PIECES) == len(SLOTS), "%d pieces of story for %d sections" % (len(PIECES), len(SLOTS))
teaser = ('<div class="teaser c3-vids"><figure><video controls preload="none" playsinline poster="/videos/bande-annonce.jpg" src="/videos/bande-annonce.mp4"></video>'
          '<figcaption><b>La bande-annonce</b><span>1:00 · trois secondes de chacune, dans l\'ordre, sans le son</span></figcaption></figure></div>\n') if os.path.exists("hosted/videos/bande-annonce.mp4") else ""

def fin_de_section(s, cle):   # index of the </section> that closes the section whose id begins with cle
    m = re.search(r'<section id="%s[^"]*"' % re.escape(cle), s); assert m, cle
    n, i = 0, m.start()
    for t in re.finditer(r'<section\b|</section>', s[i:]):
        n += 1 if t.group(0) != "</section>" else -1
        if n == 0: return i + t.start()
    raise AssertionError(cle)

INTRO = ('<div class="c3-yt" id="videos"><div class="ch" role="heading" aria-level="2">Le chemin, en vidéos</div>\n'
         '<p>Entre les parties de ce dossier, le chemin jusqu\'au talk en %d vidéos, de 2024 à décembre 2026, dans l\'ordre où elles ont été tournées. '
         'Elles viennent de la chaîne <a href="https://www.youtube.com/@bastien.baranoff">YouTube</a> et sont hébergées ici : pas de lecteur YouTube, pas de traceur. '
         'Le bouton PiP détache une vidéo dans une petite fenêtre. Toutes les vidéos, par période : <a href="/videos/">c54x.org/videos</a>.</p>\n%s%s</div>\n') % (len(V) - len(ACOTE), FRISE_HTML, teaser)
def debut_de_section(s, cle):   # index right after the heading of the section whose id begins with cle: above its text
    m = re.search(r'<section id="%s[^"]*"' % re.escape(cle), s); assert m, cle
    h = re.search(r'</h[1-4]>', s[m.end():]); assert h, cle
    return m.end() + h.end()

HAUT = ("slate", "ccc-pr", "euronews", "bpb")   # here the piece of story goes above the article, not under it
P = "about/index.html"
s = open(P, encoding="utf-8").read()
for k in ("c3-yt-toc", "c3-yt"):
    s = re.sub(r'<!--%s-->.*?<!--/%s-->\n? *' % (k, k), "", s, flags=re.S)
for n, (cle, (ch, lien, h)) in enumerate(zip(SLOTS, PIECES)):
    b = '<!--c3-yt-->' + (CSS + CSS1 + INTRO if n == 0 else "")
    b += '<div class="c3-yt"><div class="ch" role="heading" aria-level="3">%s</div>\n%s%s</div>\n' % (e(ch), '<p class="lien">%s</p>\n' % e(lien) if lien else "", h)
    b += (JS if n == len(SLOTS) - 1 else "") + '<!--/c3-yt-->\n'
    i = debut_de_section(s, cle) if cle in HAUT else fin_de_section(s, cle)
    s = s[:i] + b + s[i:]
t = '<li><a href="#illustrations" id="toc-illustrations"'; assert s.count(t) == 1
s = s.replace(t, '<!--c3-yt-toc--><li><a href="#videos" id="toc-videos" class="nav-link" data-scroll-target="#videos">Vidéos</a></li><!--/c3-yt-toc-->\n  ' + t)
open(P, "w", encoding="utf-8").write(s); print("videos: %d in the home page, in %d pieces between the sections" % (len(V) - len(ACOTE), len(PIECES)))

# /videos/ was written anew: its cookie banner and its band again
import subprocess, sys
for t in ("cookies.py", "nav.py"):
    subprocess.run([sys.executable, "-I", os.path.join("tools", t), "hosted/videos/index.html"], check=True, stdout=subprocess.DEVNULL)
