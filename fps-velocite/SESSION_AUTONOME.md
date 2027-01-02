# Session autonome — HOOKSHOT

- **Début** : 22 décembre 2026, 22 h 16 (UTC)
- **Heure limite** : 23 décembre 2026, 8 h 16 (UTC), puis on continue jusqu'à ce que le propriétaire dise stop
- **Branche** : `claude/nice-newton-6qtfsr` (dédiée ; rien n'est publié sur Roblox)

## État initial

- Dernier commit : ID Roblox des fichiers HookshotSkins6 et 7, dépôt propre.
- 23 000 lignes de Luau, 5 cartes, 4 armes, 27 skins, bots, économie sauvegardée.
- Tests au départ : tous réussis (partie complète, tirs, bots, économie, 27 skins, 5 cartes).

## Ce que je ne peux pas vérifier ici

- Roblox Studio n'est pas accessible : je teste avec un simulateur (Lune) et des rendus Blender.

## Ce que l'audit a trouvé

1. **Mobile** : aucun bouton pour viser, changer d'arme, ouvrir le menu ou voir les scores.
2. **Sauvegarde** : pas de nouvel essai quand un joueur part, et 3 s d'attente fixes à la fermeture du serveur.
3. **Aucun tutoriel ni entraînement** : un débutant est jeté dans l'arène.
4. **Le mouvement ne rapporte rien** : un seul défi sur la maîtrise du mouvement.
5. **Un seul mode de jeu.**
6. **Confort** : pas de réglage pour l'inclinaison de la caméra, le champ de vision qui s'élargit ou les traits de vitesse.
7. **Performances** : pas de qualité automatique ; tout dépend d'un réglage que le joueur doit trouver.

## Plan (du plus utile au moins utile)

| # | Tâche | Plaisir | Stabilité | Coût | Risque |
|---|-------|---------|-----------|------|--------|
| 1 | Commandes tactiles complètes | fort (mobile) | moyen | moyen | faible |
| 2 | Sauvegarde plus solide | – | fort | faible | moyen |
| 3 | Style : enchaîner les mouvements rapporte, défis de mouvement | fort | – | moyen | faible |
| 4 | Confort et qualité automatique | moyen | moyen | faible | faible |
| 5 | Entraînement : tutoriel et parcours chronométrés | fort | – | fort | faible |
| 6 | Bots : meilleure navigation | moyen | moyen | moyen | moyen |
| 7 | Nouveau mode de jeu lié à la vitesse | fort | – | fort | moyen |
| 8 | Nouvelle carte et ses décors Blender | fort | – | très fort | moyen |
| 9 | Nouveaux effets d'élimination, traînées, cordes | moyen | – | moyen | faible |
| 10 | Tests complets, README, bilan | – | fort | moyen | – |

## Fait

| # | Tâche | État |
|---|-------|------|
| 1 | Commandes tactiles, manette dans les menus | ✅ |
| 2 | Sauvegarde plus solide (nouveaux essais, fermeture propre) | ✅ |
| 3 | Enchaînements de mouvements et défis de mouvement | ✅ |
| 4 | Confort et qualité automatique | ✅ |
| 5 | Centre d'entraînement : tutoriel et 2 parcours chronométrés | ✅ |
| 6 | Bots : cible partagée, fuite, soins, dash, glissade, niveau qui s'adapte | ✅ |
| 7 | Mode **Surtension** (le noyau : plus on va vite, plus on marque) | ✅ |
| 8 | Nouvelle carte **Base boréale** (canyon de glace, brise-glace, luge) | ✅ avec 34 modèles Blender (`HookshotDecors2.glb`) |
| 9 | 15 nouveaux cosmétiques : 6 éliminations, 5 traînées, 4 cordes | ✅ |
| 10 | README à jour ; bilan | en cours |
| 11 | Toutes les icônes refaites (45 dessins, scènes 3D, pièce d'or) | ✅ |
| 12 | **Duels 1V1 et 2V2 au cœur du jeu** : recherche, manches, mort subite, rangs, défis entre amis | ✅ |
| 13 | **6 arènes de duel** symétriques | ✅ |
| 14 | 5 nouveaux skins : Shogun, Phoenix, Géode, Pixel Arcade, Fenrir | ✅ (`HookshotSkins8.glb`) |
| 15 | Bots en duel : ils cherchent l'adversaire par un vrai chemin et le gardent en vue | ✅ |

## Journal

- **22 h 16** : audit et plan.
- **22 h 35** : tâches 1 à 5 finies et envoyées sur la branche.
- **Bots** : j'ai cru que 87 % des bots restaient immobiles. C'était faux : ils s'envolaient dans mon
  simulateur seulement. Le simulateur est corrigé. J'ai aussi essayé une navigation plus compliquée : elle
  coûtait deux à quatre fois plus de calculs sans rien apporter, je l'ai retirée.
- **23 h 15** : mode Surtension fini. Les tests de tir ont été adaptés, parce que les bots du simulateur
  bougent maintenant comme dans le jeu. Le simulateur range les murs dans une grille (tests plus rapides).
- **23 h 24** : 15 cosmétiques ajoutés (`tests/cosmetiques.luau` les joue tous). Suite complète réussie avant cet ajout.
- **23 h 43** : icônes refaites partout (demande du propriétaire).
- **23 h 55** : 6e carte construite avec des formes simples. Bots, apparitions, mouvement : OK dans le simulateur.
- **0 h 10** : décors Blender de la Base boréale (navire, glace, labos, dôme, montagnes) cuits et posés. C'est la carte
  la plus légère des six (592 000 triangles ; Temple : 1,67 million). README mis à jour. Suite complète relancée.

- **0 h 30** : duels écrits (serveur, écran, menu), 6 arènes construites et vues dans Blender.
- **0 h 50** : le test des bots en duel a trouvé un vrai bug : ils partaient pendant le compte à rebours, alors que le
  joueur était figé. Corrigé. Mon simulateur ne voyait pas les murs des arènes de duel : corrigé aussi.
- **1 h 00** : au Sanctuaire, les manches entre bots duraient 80 s, ils ne se trouvaient pas. Avec un vrai chemin et une
  distance de combat plus courte : 9 à 17 s.
- **1 h 10** : pendant un duel, l'écran ne garde que son arène (`Mondes.client.luau`). Suite complète relancée avec les duels.
- **Test de tir** : son résultat changeait au hasard d'un essai à l'autre (68 à 97 %) et j'avais baissé son seuil à 65 %.
  Cause trouvée ensuite (2 h 05) : il comptait comme ratés des tirs où le bot avait tourné ou était passé derrière un mur.
  Il mesure maintenant l'écart réel au moment du tir ; seuil remis à 90 %.
- **1 h 20** : classement mondial des trophées (onglet CLASSEMENT). Il ne s'écrit que dans le jeu publié.
- **1 h 30** : revanche contre un vrai joueur, vie restante de l'adversaire quand on est éliminé, liste des touches
  adaptée à la manette et au téléphone, lumières lointaines éteintes sur les grandes cartes.
- **1 h 40** : cadeaux de rang, et touche F pour montrer un ennemi à son coéquipier en 2V2.
- **1 h 50** : stand de tir (4e entraînement) : 45 secondes, trois cibles, médailles. Vu en 3D dans Blender.
- **2 h 10** : action finale au ralenti à la fin d'un duel (Espace ou clic pour passer), vue dans Blender : cadrage, arme et
  lumière corrigés. Éventail : ses 9 plombs au contact faisaient 99 dégâts sur 100 ; maintenant ils éliminent à moins de 8 studs,
  et il en faut toujours deux plus loin (calculé sur 3 000 tirs simulés par distance).
- **2 h 20** : duels à arme imposée (choix au-dessus des arènes, défi, revanche ; le serveur refuse les autres armes).
  `tests/arme_imposee.luau` : réussi.
- **Bots bloqués** : la suite complète a trouvé un vrai bug, dans la Fournaise. Un bot sous une plateforme voulait la rejoindre
  à pied, se croyait arrivé et ne bougeait plus (une manche de 89 s sur 6 parties). Il saute maintenant.
  Et quand il reste moins de 30 s, les bots blessés ne fuient plus. Vérifié sur 24 manches dans les 6 arènes : 9 à 48 s chacune,
  aucune en mort subite (avant : jusqu'à 89 s).
- **Suite complète (2 h 25)**, sur la version d'avant l'arme imposée : 43 tests réussis, 1 raté (ces bots bloqués, corrigés depuis).
- **2 h 35** : profil : le rang, et l'historique des 8 derniers duels (sauvegardé, sans le nom des autres joueurs). Les anciennes
  sauvegardes marchent toujours (`tests/economie.luau`).
- **2 h 50** : test 2V2 raté une fois dans la suite. Vrai défaut : F ratait un ennemi très proche, ou choisissait celui de
  derrière. Corrigé, puis 12 passages sur 12 réussis.
- **2 h 50** : faille de triche. Un point « NaN » passait tous les contrôles de tir : cinq triches sur dix touchaient. Fermée
  (tir, roquette, grappin, signal, stand). Nouveau test `tests/triche.luau` : raté avant, réussi après.
- **2 h 50** : action finale : les corps ont leurs vêtements, plus d'aura ni de traînée des vrais corps cachés, et rien de la
  manche d'avant. Choix de l'arme et onglets plus hauts, pour le doigt. À vérifier dans Studio : les vêtements.
- **2 h 58** : saisons d'un mois (décembre 2026 = saison 1). Cadeau selon le meilleur rang, moitié des trophées, classement
  neuf. Une vieille sauvegarde ne perd rien en arrivant. Test `tests/saisons.luau` : réussi. Suite complète d'avant : 43 bons,
  1 raté (2V2, corrigé depuis et repassé 12 fois).
- **3 h 11** : deux arènes de duel de plus. **L'Anneau** (mur à douze côtés, sans fin) et **Atrium** (trois étages de balcons).
  Mon vérificateur a trouvé quatre trampolines mal placés, corrigés. Six matchs de bots : manches de 5 à 23 s, aucun blocage.
  Vues en 3D dans Blender. À vérifier dans Studio : la lumière de l'Atrium et les anneaux qui tournent.
- **3 h 18** : la série de victoires se voit sur l'écran VS et sur l'écran de fin (record compris). Suite complète avant les
  deux nouvelles arènes : 47 tests sur 47. Au téléphone, les munitions ne touchent plus le bouton GLISSE.
- **3 h 33** : suite complète avec les deux nouvelles arènes : 51 sur 52. Le raté était un vrai trou : en annonçant une vitesse
  énorme, un tricheur pouvait tirer de n'importe où. L'écart accepté a maintenant un plafond. Triche 4 fois sur 4 réussie,
  tir et duels 1V1 et 2V2 réussis. **À vérifier en ligne, à deux** : que les tirs touchent bien avec du vrai délai internet.
- **3 h 41** : le faux Roblox signale maintenant ce que le vrai ne saurait ni envoyer ni sauvegarder (tables mélangées, objets
  dans une sauvegarde…) : rien de tel trouvé dans les 9 tests relancés. Le test 2V2 ratait parfois, car le bot coéquipier se faisait
  éliminer pendant l'attente : test corrigé et rendu plus strict, 12 fois sur 12.
- **4 h 08** : trois objets réservés aux saisons (Sacre, Branche d'or, Lauriers) : ni en vente, ni dans les coffres, ni sur les bots ;
  donnés en fin de saison selon le meilleur rang. Un test ne peut plus s'arrêter au milieu sans erreur (`F.demander`).
  Suite complète juste avant : 51 sur 51. Après : 9 tests relancés, tous réussis (partie complète comprise).
- **4 h 15** : fin de duel : panneau « Précision / D'habitude / Dans la tête », et précision en duel dans le profil. Compté par le
  serveur, tir par tir. 8 tests relancés, tous réussis. Ensuite : les petits textes sur téléphone.
- **4 h 36** : sur téléphone, les petits textes sont agrandis d'un quart (`UI.lisible`) dans tout le jeu. Vérifié écran par écran
  avec `ECRAN=844x390` devant n'importe quel test : aucun débordement nouveau. Suite complète lancée ensuite.
- **4 h 48** : manette. Le stick (et le doigt) suit maintenant les réglages de sensibilité et devient plus doux en visant ;
  avant, seule la souris le faisait. Aide à la visée au sol pour la manette et le téléphone (`VISEE_SOL_*`) : elle suit l'adversaire déjà
  visé, seulement si l'on bouge, et n'attire jamais la visée. Mesuré : écart moyen de 3,8° au lieu de 6,2° (un cône de 5° ne servait
  presque à rien, 8° gardé). Vibrations au tir, aux dégâts, à l'élimination et au dash (`Vibrations.luau`). Trois réglages liés.
  Nouveau test `tests/manette.luau` ; mouvement 10/10 et trois parcours OK. À sentir avec une vraie manette.
- **4 h 58** : suite complète sur la version « petits textes » : 51/51. Nouvelle option de duel, l'**arme surprise** (case « ? » à côté
  des armes) : à chaque manche, tout le monde reçoit la même arme, tirée au sort ; les quatre passent avant qu'une revienne. Marche en file,
  en défi et en revanche. 7 vérifications de plus dans `tests/arme_imposee.luau`. Duels, triche, saisons, économie : OK.
- **5 h 15** : suite complète avec la manette et l'arme surprise : 52 sur 53. L'échec (« 4 tirs, 3 touchés », 1 fois sur plusieurs) venait
  du test : direction vers la tête mais position sur le torse, un tir incohérent que le serveur refuse avec raison quand le bot est tout
  près. Test corrigé, puis 8 passages sur 8. Nouveau : quatre **phrases toutes faites** à l'écran de fin de duel (« Bien joué ! »…),
  affichées sous le nom chez tout le monde ; le client n'envoie qu'un numéro, vérifié et limité par le serveur ; les bots répondent.
- **5 h 21** : deuxième collection d'objets de saison : élimination **Éclipse** (Or), corde **Constellation** (Platine), traînée **Couronne
  solaire** (Diamant). Les collections alternent d'une saison à l'autre (`Saisons.collection`) ; l'arsenal et la fiche disent à quelle
  saison chaque objet se gagne. Scènes et vignettes regardées en 3D, deux vignettes corrigées. Saisons, cosmétiques, économie : OK.
- **5 h 55** : suite complète avec les nouveaux objets de saison : 52/52. Nouveau : le **survol**. Pendant la présentation d'un duel, la caméra
  montre l'arène de haut (34 studs, moins sous un plafond), puis plonge dans les yeux du joueur au compte à rebours. La vraie visée n'est
  jamais touchée, et le reste de l'affichage attend. Coupé par le mode confort. Nouveau test `tests/survol.luau` (8 arènes). Test
  Surtension capricieux (1 fois sur 9 : le joueur venait d'être éliminé par un bot) rendu fiable : 12 sur 12.
- **6 h 32** : suite complète avec le survol : 53/53. Nouveau : **20 titres à gagner** (`Titres.luau`), calculés sur les statistiques déjà
  sauvegardées (un ancien profil retrouve les siens), affichés sous le nom à la présentation des duels, choisis dans le Profil. Défaut
  corrigé : un niveau, un défi ou un titre gagné en fin de duel s'affichait derrière l'écran de résultat ; un bandeau (`Nouveautes.luau`)
  les montre maintenant dessus, l'un après l'autre, et jamais pendant le duel. Nouveau test `tests/titres.luau` ; 13 tests liés : OK.
- **6 h 51** : suite complète avec les titres : 54/54. Nouveau : **la Coupe** (`Modes.COUPE`, `Duels.luau`). Quart, demi, finale : trois duels 1V1 en
  3 manches gagnantes contre des bots de plus en plus forts, dans trois arènes différentes. Une défaite ou un abandon élimine ; on peut
  passer par le menu entre deux tours. La première gagnée du jour : 250 Éclats et un coffre, les suivantes 120. Deux titres en plus
  (« Champion », « Vitrine pleine »). Nouveau test `tests/coupe.luau`.
- **7 h 16** : suite complète avec la Coupe : 55/56, le seul échec venait du test « partie complète » (il visait un bot juste éliminé),
  rendu fiable. Nouveau : **les bots de duel ont un style** (`StylesBots.luau`) : Fonceur, Acrobate, Tireur, Malin. Il change leurs
  distances, leurs armes, leurs sauts et leur prudence, jamais leurs dégâts ni leur précision, et il est annoncé avant le duel avec un
  conseil. Mesuré sur 5 duels chacun : distance moyenne 25 (fonceur) contre 36 (tireur), en l'air 31 % (acrobate) contre 12 %.
- **7 h 42** : suite complète avec les styles : 56/56. Nouveau : à la présentation d'un duel, **l'arme de chacun en 3D avec son skin**
  (celle qui a le plus beau skin, ou l'arme imposée). 9 tests liés : OK. Version envoyée au joueur.
- **7 h 55** : nouveau : la **manche parfaite** (gagnée sans être touché : annonce dorée, bonus, titre « Fantôme »). Défis du jour : les deux
  qui obligeaient à quitter les duels (3 parties, 2 podiums) sont remplacés par trois défis de duel (gagner un 2V2, 2 manches parfaites,
  2 tours de la Coupe). 9 tests liés : OK.
- **8 h 04** : la Coupe existe aussi en **2V2**, avec un coéquipier bot : deux tuiles dorées à l'accueil, sous 1V1 et 2V2.
- **8 h 35** : monter de rang est fêté sur l'écran de fin (blason qui bondit, losanges et éclats, bandeau « RANG OR »). Le simulateur
  ne joue pas les animations : leur mouvement est à voir dans Studio. Nouveau test `longue_session` : plusieurs duels à la suite,
  on compte les objets, les écouteurs et les tâches pour repérer les fuites (stable de 3 à 33 duels).
  Test des enchaînements rendu fiable (le joueur pouvait être éliminé par un bot : 1 raté sur 8, puis 16/16).
  Suite complète sur la version de 8 h 05 : 56/56.
- **8 h 58** : relecture du code des duels. Faille corrigée : fermer le jeu en plein duel évitait la défaite ; maintenant ça compte
  comme « quitter », juste avant la sauvegarde (rien si c'est le serveur qui s'arrête). Nouveau test `depart` : échoue sur l'ancienne version,
  passe sur la nouvelle. À la fin du compte à rebours, le serveur rend tout de suite le contrôle du personnage au joueur (à sentir dans Studio).
  9 tests liés : OK.
- **9 h 05** : se blesser soi-même (saut à la Comète) n'annule plus une manche parfaite ; le classement mondial suit la défaite de celui
  qui ferme le jeu. Suite complète sur la version envoyée à 8 h 40 : 56/56.
- **9 h 41** : nouveau test `singe` : un faux joueur clique partout, appuie sur tout et envoie n'importe quoi au serveur, puis on vérifie
  qu'un duel normal marche encore. 7 essais (4 PC, 3 téléphone), 3 150 actions : aucune erreur. Suite complète avec les dernières corrections : 57/57.
- **9 h 47** : deux arènes de duel de plus : **Rebond** (huit trampolines réglés pour atterrir pile sur les plateformes) et **Dédale**
  (labyrinthe). Vérifiées : symétrie, départs cachés, soins, trampolines, bots (12 manches, aucun blocage, aucune chute). Le menu montre
  les dix arènes sur deux rangées. Suite complète : 62/62.
- **10 h 24** : boîtes invisibles des arènes de duel corrigées : 13 modèles (colonnes, stèles, ruines, citernes, lames de glace…) étaient
  bien plus fins que leur collision, les tirs pouvaient s'arrêter dans le vide à côté. Mesuré sur les modèles 3D, corrigé dans
  `ChantierDuel.boite`. Suite complète : 62/62.
- **11 h 02** : suite des boîtes invisibles, avec un nouvel outil (`tests/solides.py`) qui lance 40 000 rayons par carte et compare la collision
  au décor visible. Tirs arrêtés dans le vide : Fournaise 10 % → 1,8 %, Forge 14 % → 4,9 %, Temple 12 % → 4,2 %, Sanctuaire 4,1 % → 2,7 %.
  Falaises, stèle, enclume, serpents et voitures refaits en plusieurs morceaux. Suite complète : 62/62.
- **11 h 10** : **la Folie du jour**, un 1V1 en 3 manches avec une règle différente chaque jour de la semaine : Gravité lunaire, Fragiles,
  Vampires, Roquettes sur la Lune, Têtes seulement, Dash à gogo, Chaos total (une règle par manche). Sans trophées en jeu, +150 Éclats
  pour la première gagnée du jour. On peut aussi y défier un ami. Tuile violette sur l'accueil. Nouveau test `folie.luau` ; bots essayés
  avec 5 règles dans 4 arènes : aucun blocage. Écrans vus sur PC et téléphone. Suite complète : 63/63.
- **12 h 09** : troisième collection d'objets de saison, « papillons » : élimination **Envol**, corde **Nuée**, traînée **Ailes de papillon**
  (une collection revient donc tous les trois mois). Deux titres et un défi du jour pour la Folie du jour. Corrigé : la page des titres
  débordait de l'écran, les plus rares étaient invisibles ; elle défile, et les titres gagnés sont en haut. `tests/ecrans.js` signale maintenant
  les textes qui se chevauchent. Règles Dash et Chaos essayées par les bots seuls dans 3 arènes : aucun blocage.
  Suite complète : 62/63 ; l'échec (`tactile`) venait du test (un bot pouvait éliminer le joueur juste avant le dash : reproduit),
  corrigé puis 8/8.
- **12 h 09** : le propriétaire a demandé d'arrêter. Réveil automatique de chaque heure supprimé.
- **Après la session** : le propriétaire a importé `HookshotSkins8.glb` et `HookshotDecors2.glb`, ID mis dans `Config.luau`. Dans le simulateur :
  les 5 skins et les 155 décors sont tous disponibles, 8 tests liés OK. À confirmer dans Studio.
- **Poids des cartes** : compté sur les vrais modèles (Temple 1,55 million de triangles, Toits 1,5). Presque tout vient
  des façades répétées. Pas touché : il faudrait réimporter des modèles, et le gain ne se mesure que dans Studio.

### Deuxième session continue (24 décembre 2026, jeu en ligne ; règles identiques, jamais de publication)

- **02 h 23 UTC** : téléphone : tir automatique refait (`TirAuto.luau`). Avec le même pouce simulé, Pulsar à 30 studs : 0 → 4,2 touches
  par seconde. Bouton « Inviter un ami » (onglet JOUER ENTRE AMIS), message quand un ami arrive. Étapes des nouveaux joueurs
  envoyées aux Analyses (`Mesures.luau`). Les 2 premiers duels 1V1 d'un nouveau joueur sont toujours contre des bots doux.
  Étiquette « COMMENCE ICI » sur le 1V1. Nouveaux tests `tir_auto.luau` et `invitations.luau`. Pas essayé sur un vrai téléphone.
- **02 h 28** : vidéo 3 (coffre) envoyée. Fenêtre officielle « mettre en favori », une seule fois, après la 3e victoire en duel.
- **02 h 32** : conseils des premiers duels (`Conseils.luau`) : un geste jamais fait par manche, avec sa touche, « Bien joué ! » quand c'est fait.
  Écrans vus sur PC et téléphone. Nouveau test `conseils.luau`.
- **03 h 15** : retour du propriétaire après essai sur téléphone : le tir automatique lui plaît, mais la vue s'accroche trop. Suivi baissé
  d'un tiers (angle 14 → 10°, suivi 0,8 → 0,55, attirance 26 → 17°/s). Le panneau des touches ne s'ouvre plus tout seul au doigt.
- **03 h 55** : à sa demande, le compte propriétaire du jeu a tout débloqué (skins, effets, titres), sans rien écrire dans sa sauvegarde.
  Nouveau test `proprietaire.luau`.
- **04 h 28** : bonus entre amis (`Amis.luau`) : +20 % d'Éclats gagnés en jouant tant qu'un ami est sur le serveur (l'expérience ne change pas),
  affiché à côté du bouton « Inviter un ami ».
- **04 h 34** : record du monde des trois parcours et du stand de tir (`RecordsMonde.luau`), à la place du record du serveur ; annonce
  « RECORD DU MONDE ! ». Rangé à part des profils ; rien n'est écrit depuis Studio. Nouveau test `records_monde.luau`.
- **04 h 38** : fin d'un duel contre des bots, seul sur le serveur : bouton « Inviter un ami » à côté de « Menu ».
- **04 h 57** : « murs traversés » par les bots sur Néon : c'était surtout le simulateur des tests, qui poussait le bot sans regarder les murs
  à l'atterrissage (corrigé dans `faux_roblox.luau`). Il reste parfois un coin coupé de 0,2 stud en fin de vol ; dans Roblox, le corps bute dessus.

- **05 h 00** : codes cadeaux (`Codes.luau`) : une case dans la boutique, chaque code une fois par joueur, gardé dans la sauvegarde
  (`stats.code_…`). `HOOKSHOT` = 500 Éclats, `GRAPPIN` = un coffre d'arène. Nouveau test `codes.luau`.
- **05 h 20** : vidéo 5 (Folie du jour, 29 s) montée et envoyée. Suite complète : 84 tests sur 84.
- **05 h 31** : défi de la semaine, sous les défis du jour (du lundi au dimanche, 6 défis à tour de rôle, un coffre de la forge à gagner).
  Au téléphone, « COMMENCE ICI » ne cache plus « Face à face ». Nouveau test `semaine.luau`.
- **05 h 55** : tir automatique à la roquette : on vise les pieds seulement si on voit le sol, sinon le corps (au bord d'un toit, la roquette
  passait dessous). Mesuré sur 10 endroits : 5 → 7 bons au bord du vide, 10 → 10 sur un vrai sol. Le test `tir_auto.luau` échouait parfois :
  son personnage était poussé par les explosions des bots, et l'adversaire flottait à côté des toits ; les deux sont corrigés.
- **06 h 11** : suite complète : 85 tests sur 85, fichier envoyé.
- **06 h 31** : vidéo 4 (les 6 maps, 28 s) montée et envoyée. Les 5 vidéos sont faites.
- **06 h 38** : petits téléphones (16:9, 667 × 375) : tous les écrans regardés. Corrigé : les gains passaient sous le bouton VISER, « INVITER UN AMI »
  touchait les messages rapides, « NOUVEAU TITRE » cachait VICTOIRE, les noms de skins étaient coupés avant le duel, la recherche couvrait les trophées.
  Le test des duels se joue maintenant aussi au doigt (`ECRAN=667x375 TACTILE=1`). Tablette : rien à corriger.
- **06 h 46** : suite complète : 87 tests sur 87, fichier envoyé.
- **06 h 50** : les mêmes écrans en anglais : nombres à l'anglaise (« 0.45% »), boutons du haut de la boutique serrés sur petit téléphone,
  phrase du coffre sur deux lignes, le menu ne se devine plus derrière l'écran de fin.
- **06 h 58** : suite complète : 87 tests sur 87.
- **07 h 00** : coup de pouce : après 2 défaites de suite ou plus contre des bots, ceux du duel suivant frappent et visent un peu moins fort
  (−10 % de dégâts par défaite, 3 crans au plus). Jamais contre de vrais joueurs ni en Coupe ; tout redevient normal après une victoire.
- **07 h 09** : suite complète : 88 tests sur 88, fichier envoyé.
- **07 h 11** : relecture du code serveur de la nuit. Records du monde : au stand, le serveur croyait le score annoncé ; il compte maintenant les tirs reçus
  et refuse plus de 3 cibles par seconde. Parcours : le temps du joueur n'est cru qu'à 0,3 s près (avant : 0,7 s). Un tricheur qui tire dans le vide
  pourrait encore gonfler un peu son score au stand : les cibles n'existent que sur l'écran du joueur.
- **07 h 24** : suite complète : 85 sur 88 ; les 3 ratés étaient les tests des parcours, à qui il manquait un faux module `Combat` (pas un bug du jeu).
  Corrigés et rejoués : 88 bons sur cette version.
- **07 h 25** : fichier envoyé. 16 parties du « singe » (petit téléphone en anglais, ordinateur en français) : aucune erreur.
- **07 h 32** : trois Folies du jour de plus : Voltige, Snipers volants, Corps à corps. Il y en a dix : la même règle ne tombe plus toujours le même
  jour de la semaine. Celle d'aujourd'hui (24 décembre) ne change pas.
- **07 h 48** : vérification complète : 87 bons sur 88. Le raté était le test du tir automatique, pas le jeu : son joueur simulé commençait parfois
  dos à l'adversaire (`CFrame.lookAt` de Lune est faux vers +Z), ou avec un mur au milieu du trajet. Test corrigé : 80 mesures sur 80 bonnes,
  puis le test entier rejoué 4 fois.
- **07 h 56** : manette : à la fin d'un duel, le bouton choisi était celui du menu caché derrière (A pouvait le lancer sans qu'on le voie).
  Nouveau `client/Manette.luau` : l'écran du dessus garde le choix (fin de duel, fin de saison, menu, vote), et on attend une demi-seconde
  avant de choisir. LB, RB et B ne changent plus la page derrière l'écran de fin. Nouveau test `manette_menus.luau` (le faux Roblox ne retenait
  pas le bouton choisi : corrigé). 8 parties du « singe » sur iPad : aucune erreur. À essayer avec une vraie manette.
- **08 h 05** : vérification complète : 89 bons sur 89. Fichier envoyé.
- **08 h 08** : manette, suite : pendant le chargement, le nouveau module disputait la sélection au bouton PASSER. Il attend maintenant la fin (testé avant et après).
- **08 h 17** : vérification complète : 89 bons sur 89.
- **08 h 31** : `server/Duels.luau` relu en entier. Nouveau test `singe_duels.luau` : six joueurs qui cherchent, défient, abandonnent, quittent et
  reviennent n'importe quand. Trouvé et corrigé : quand l'adversaire partait entre deux manches, le serveur préparait la manche suivante pour rien
  avant d'annoncer la victoire. Le duel finit maintenant tout de suite (test `adversaire_parti.luau`, 3 cas). Ensuite : 12 parties à six, 0 souci.
- **08 h 50** : vérification complète : 90 bons sur 91. Le raté (bots de Glacier, « murs traversés : 2 ») venait du simulateur : un bot qui atterrissait
  avec beaucoup d'élan n'y butait pas contre les murs, alors que Roblox l'arrête. Corrigé, même exigence : 24 essais, tous bons (un frôlement au plus).
- `server/Rencontres.luau` relu en entier. Pendant le voyage vers le serveur d'un adversaire, la case 1V1 de l'accueil proposait encore d'annuler
  alors qu'il était trop tard : elle dit maintenant « On y va ! » et ne fait plus rien (testé dans `rencontres.luau`).
- **09 h 03** : vérification complète : 90 bons sur 91. Le raté (vibrations de la manette) : un bot touchait parfois le joueur pendant la mesure. Test
  corrigé (bots au loin) et rejoué 24 fois, tous bons. Le jeu n'a pas changé depuis. Fichier envoyé.
- **09 h 34** : `server/Combat.luau` et `server/Profil.luau` relus en entier. **Vrai bug corrigé** : tirer, changer d'arme et tirer tout de suite : le deuxième
  tir se voyait mais ne comptait pas (le serveur appliquait la cadence de la nouvelle arme depuis le tir de l'ancienne). Chaque arme a maintenant
  son propre délai, à l'écran comme au serveur ; changer d'arme ne permet plus non plus de tirer plus vite. Un tricheur qui demande des centaines
  de changements d'arme ne fait plus ramer le serveur. Test `changer_tirer.luau` (8 échecs sur l'ancienne version, 0 sur la nouvelle).
- **09 h 45** : vérification complète 92 sur 92, fichier envoyé.
- **10 h 12** : **les tirs avec une vraie connexion** (le simulateur sait maintenant retarder les messages). Trois vrais problèmes corrigés :
  1. après un rechargement, le message « chargeur plein » arrivait en retard et rendait des balles déjà tirées : elles se voyaient mais ne
     comptaient pas (2 à 8 balles de Pulsar sur 90) ;
  2. connexion irrégulière (wifi, 4G) : le serveur refusait des tirs honnêtes arrivés collés (15 à 40 % des balles du Pulsar dans le simulateur). Il accepte
     maintenant 0,2 s d'avance, qui ne se cumule pas : sur la durée la cadence est plus stricte qu'avant. En échange, trois balles au plus
     (au lieu d'une) peuvent compter au même instant ; `triche.luau` a été changé pour ça et vérifie en plus la cadence et le rechargement ;
  3. cible qui vient de dasher ou de finir un grappin : le serveur retient où chacun est passé pendant 0,45 s, un tir bien visé compte.
  Tests : `connexion_lente.luau`, `cible_rapide.luau` (10 cas ratés sur 20 avant, 0 maintenant). À confirmer en vrai : ce sont des retards simulés.
- **10 h 23** : vérification complète 94 sur 94, fichier envoyé.
- **10 h 29** : n'importe quel test peut maintenant tourner avec un mauvais internet (`INTERNET=200,150`). 20 tests essayés comme ça : aucun bug du jeu.
  Les vérifications ratées de `duels.luau` (5) et `rencontres.luau` (2) n'attendent pas assez longtemps pour ce réglage ; elles passent sans lui. « Singe » :
  8 parties au hasard (4 seul, 4 à six joueurs) avec ce mauvais internet, 0 erreur. Le jeu n'a pas changé depuis 10 h 23.
- **10 h 39** : **vieux téléphones** (15 à 30 images par seconde ; `IMAGES=15` pour n'importe quel test). Trois vrais défauts corrigés :
  1. à 30 images par seconde ou moins, sauter juste avant d'atterrir gâchait le double saut (le jeu ne laissait que 0,03 s pour décider, moins qu'une image) ;
  2. le Pulsar tirait 15 % moins vite à 15 images par seconde, 5 % à 20 : même cadence maintenant, de 15 à 240 ;
  3. à 15 images par seconde, la manette ne vibrait pas au tir.
  Le serveur accepte aussi un tir parti 12 studs (au lieu de 8) plus loin que là où il voit le joueur : au début d'un dash, il le voit en retard.
  `Partie.luau` et `Surtension.luau` relus : rien à corriger.
- **10 h 55** : vérification complète : 95 bons sur 96. Le raté (`bm_Temple`, bots qui traversent un mur dans le simulateur) est un hasard d'avant :
  sur 16 parties, 3 ratées avec la version de 10 h 23, 1 avec la nouvelle. À surveiller en vrai : un bot qui passe à travers un mur sur Temple.
  Fichier final envoyé. **Arrêt demandé par le propriétaire** : réveil automatique supprimé.

### Nuit du 25 décembre (priorité donnée par le propriétaire : jouer au téléphone)

- **Premier duel** (`PremierDuel.client.luau`) : à sa première arrivée, un joueur se voit proposer son duel, qui part tout seul en 6 s, sans
  recherche, contre un bot facile, dans une arène simple. Test `premier_duel.luau`.
- **Mouvements au doigt** : bouton SAUT à nous (gardé, il enchaîne), glissade d'un petit appui, tous les boutons tournent la vue, joystick à fond dès
  la moitié, grappin qui accroche en hauteur, murs et rebords plus tolérants, virages rapides, nom des boutons pour les débutants, astuces du téléphone.
  Dans le simulateur, un grappin lancé en regardant droit devant monte de 6 à 11 studs au lieu de 3 à 5. Test `mouvement_doigt.luau`, et `tactile.luau` complété.
  Vérification complète : 101 bons sur 102 ; le raté (un script qui attendait pour rien) est corrigé, et les 4 tests concernés sont rejoués, tous bons.
  À confirmer avec un vrai téléphone : le réglage des gestes ne se juge que sous le pouce.
- **Fin de 2V2** : le bloc « Précision » ne passe plus sous les boutons « Bien joué ! ».
- **Espagnol et portugais du Brésil** (`Espagnol.luau`, `Portugais.luau`, 1 010 textes chacun, comme l'anglais), parce que la publicité montre le jeu dans
  tous les pays. L'écran de chargement aussi. Choix dans les réglages, ou langue du compte Roblox. Écrans vérifiés sur PC et téléphone.
  Traductions non relues par quelqu'un dont c'est la langue.
  Vérification complète : 100 bons sur 101. Le raté (Surtension) venait du test, qui n'attendait pas la seconde pendant laquelle l'ancien porteur ne peut
  pas reprendre le noyau : il attend maintenant, rejoué 8 fois, tout bon.

### 25 décembre, matin : le premier duel

- Entonnoir de Roblox (version alors en ligne) : 55 arrivées, 26 premières manches, 6 premiers duels finis.
  Dans le simulateur, le bot « facile » éliminait un joueur immobile en 7 à 23 s à la première manche (6 essais sur 7), et le duel se jouait en 5 manches.
- Les trois premiers 1V1 sont courts, sans recherche, contre un bot vraiment facile (`Config.DUEL.DEBUTS`). Un joueur immobile tient maintenant 30 à 70 s
  par manche au premier duel (4 essais). Conseils : un différent à chaque manche, et le bouton AUTO expliqué au téléphone.
- Nouveaux chiffres dans `Mesures.luau` : durée du chargement, départ pendant le chargement, départ au milieu d'un duel.
  Vérification complète : 94 tests bons sur 101 ; les 7 ratés venaient de tests qui jouaient un duel normal avec un joueur tout neuf (6) et d'une
  présentation devenue trop courte (1, corrigé dans le jeu). Rejoués : tous bons.
  La vraie raison des départs n'est pas prouvée : à comparer dans l'entonnoir après la publication.

### 25 décembre, 11 h 05 : une heure d'analyse sur la conversion (3,23 % : 62 arrivées, 47 modes choisis, 30 premières manches, 6 premiers duels finis, 2 deuxièmes duels)

**Mesuré avec un faux débutant** (394 duels simulés avec le vrai code ; il ne voit que son écran, réagit en retard, tourne lentement, vise mal ;
trois niveaux : perdu, moyen, joueur correct). C'est un modèle, pas de vrais joueurs : il sert à comparer des réglages, pas à prédire un pourcentage.

| Premier duel | Duels gagnés | Durée moyenne |
|---|---|---|
| Réglages d'hier (premier à 5) | 0 sur 12 | 385 s |
| Réglages de ce matin | 13 sur 30 | 152 s |
| + flèche vers l'adversaire | 21 sur 30 | 130 s |
| + flèche, bot à 65 de vie, aide à la visée x2 (perdu et moyen seulement) | 11 sur 12 | 107 s |
| Tir automatique allumé, sans flèche | 11 sur 12 | 88 s |

- En duel, rien ne dit où est l'adversaire : le bot n'est à l'écran que 12 à 28 % du temps. Faire partir le bot plus près n'y change presque rien.
- **Une falaise** : au 4e duel (bot normal), 0 duel et 0 manche gagnés sur 12 (tir à la main). D'où un escalier qui monte d'une marche par victoire et redescend après une défaite.
  Simulé sur 12 joueurs, 6 duels de suite (72 duels) : premier duel gagné 12 fois sur 12, et ensuite le joueur correct arrive à la 6e marche, le moyen reste
  vers les marches 3-4, le perdu vers les marches 1-3, chacun avec des manches gagnées à chaque duel. Sur ordinateur, premier duel : 18 gagnés sur 18.
- Grande arène : un débutant fait 0 ou 1 élimination en 3 minutes. Avec des bots plus doux et plus d'aide à la visée, le débutant perdu passe de 2-5 morts à 0, le moyen de 0-4 à 0-2.
- Le premier conseil affiché était le grappin ; rien ne disait comment regarder et tirer. Sur ordinateur, 13 lignes de touches d'un coup.
- Après le premier duel : aucun cadeau, aucune raison de rejouer, et il faut cliquer. Son coffre gratuit n'est jamais annoncé.
- « Choisit un mode » compte aussi la Grande arène et l'Entraînement, l'étape suivante seulement les duels : une partie des 17 « perdus » joue ailleurs.
- La publicité amène aussi des visiteurs qui ne touchent à rien (45 % chez un autre créateur, forum Roblox, août 2026) : il faut mesurer qui a vraiment joué.

**Plan** : 1. flèche ; 2. escalier de difficulté et aide ; 3. conseils de base d'abord, bouton qui s'allume, aide courte sur ordinateur ; 4. cadeaux des trois
premiers duels et duel suivant qui s'enchaîne ; 5. choix du tir (à la main ou automatique) sur la première carte du téléphone, à la main par défaut ;
6. bots plus doux avec les débutants en Grande arène ; 7. qualité qui baisse plus vite quand ça rame beaucoup ; 8. mesures plus précises.

**Fait (12 h 05 - 13 h 30)** : les huit points du plan, et en plus « OUVRIR MON COFFRE » à la fin d'un duel qui donne un coffre, « Ton prochain
adversaire sera plus facile » après une défaite, les bots doux aussi en 2V2, la flèche aussi dans la Grande arène (couleur du contour des ennemis),
le 3e duel en 2 manches gagnantes. Défaut trouvé et corrigé : pendant une Coupe, le cadeau de début était donné sans être montré ; il attend le duel suivant.

**Mesuré dans la vraie version** (faux débutants sur téléphone, 21 joueurs, 6 duels de suite) : premier duel gagné **20 fois sur 21**, en 27 à 216 s ;
le perdu tourne autour des marches 1-3, le moyen 3-5, le joueur correct 4-6. Ces parties ont été jouées avec le 3e duel encore en 3 manches.
Toujours des simulations : le vrai taux se lira dans l'Entonnoir, sur les joueurs arrivés après la publication.

**Publié** par le propriétaire : il l'a dit le 25/12/2026 14:26 UTC. Pour l'Entonnoir du 30 décembre, ne comparer que les joueurs arrivés après.
Il garde l'écran de chargement complet (demandé, réponse : garder).

**Entonnoir juste avant la publication** (données du 25 décembre à 13:00, heure affichée par Roblox) : arrive 97, menu 94, mode 80, première manche 62,
premier duel fini 31, deuxième duel commencé 20, trois duels finis 5 (5,15 %). C'est le point de départ à soustraire le 30 décembre.
Depuis la capture d'avant (62, 60, 47, 30, 6, 2) : +35, +34, +33, +32, +25, +18. Premier duel fini : 6 sur 30 avant, environ 25 sur 32 ensuite
(environ : un joueur d'avant a pu avancer entre les deux captures ; le propriétaire confirme : le fichier de 10 h 16, premiers duels plus courts et plus faciles, était en ligne depuis le matin).

**Point de départ plus récent** (données du 25 décembre à 15:00, heure affichée ; publication vers 15:26 à la même heure, donc toujours la version du matin) :
113, 109, 95, 77, 42, 29, 9 (7,96 %). Depuis la capture de 13:00 : +16, +15, +15, +15, +11, +9, +4. C'est celui-ci qu'il faut soustraire le 30 décembre.

### 25 décembre, après-midi : faire revenir les joueurs

**Ce que disent les sources**
- Jeu médian sur Roblox : 10,3 % reviennent le lendemain, 1,6 % après 7 jours ; le meilleur 1 % : 22,2 % et 9,1 %
  ([résumé GameAnalytics 2026](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox)).
- Ce qui fait revenir : une raison de rentrer, une progression pendant l'absence, jouer avec des amis. Les séances courtes (moins de 6 minutes)
  donnent moins de 10 %, celles de 19 minutes et plus passent au-dessus ([GameAnalytics 2025](https://www.gameanalytics.com/reports/2025-roblox-report)).
- Roblox conseille d'amuser en 5 minutes et de montrer ce qui vient ensuite ([Retention](https://create.roblox.com/docs/en-us/production/analytics/retention)).

**Ce qui manquait** : rien ne disait au joueur ce qui l'attendait demain, le menu du deuxième jour était identique, un jour raté remettait les cadeaux à zéro.

**Fait** : forge, écran du retour, cadeaux, défis faciles, mesures, rappel par notification (éteint). Détails dans le README.

**Deux défauts signalés par le propriétaire, corrigés**
- Bouton MENU lent, arène vide : le serveur gardait tout le monde 6 secondes après la fin. Le joueur sort maintenant dès qu'il choisit,
  et l'écran de fin reste devant jusque-là.
- Skin en double au changement d'arme : l'arme que voient les autres arrive du serveur morceau par morceau, et les morceaux en retard
  restaient visibles jusqu'à une seconde. Chacun est caché dès son arrivée (test : 840 pièces visibles sur 1440 avant, 0 après).

**Outil de test** : le faux Roblox mélangeait l'ordre de deux messages partis au même instant ; il le garde maintenant, comme Roblox.

**Suite complète** : 110 tests, 108 réussis du premier coup. « duels amis » attendait 6 secondes pile (délai du test porté à 7, réussi ensuite).
« bots Anneau » : une manche de 80 s avec ce tirage au hasard ; trois autres tirages réussis, et la version d'avant a aussi des manches de 80 s.

**Publié** par le propriétaire (forge, écran du retour, bouton MENU, skin en double) : il l'a dit le 25/12/2026 16:15 UTC. La rétention des joueurs arrivés avant ne compte pas pour cette version.

### 25 décembre, soir : plus de joueurs en même temps, et de meilleurs achats

**Joueurs en même temps** = visites par jour × minutes par visite / 1440. Cent visites de 13 minutes donnent 0,9 joueur en moyenne. Le code
peut allonger les visites, faire revenir et réunir les gens à la même heure ; le nombre de visites vient surtout de la publicité et des vidéos.

**Ce que disent les sources**
- Roblox recommande un jeu selon le premier essai, les jours joués, le temps par joueur (60 minutes par jour au plus), le jeu entre amis voulu,
  les jours avec achat et les Robux par joueur ([Discovery](https://create.roblox.com/docs/en-us/discovery)).
- Dépense médiane 0,70 $ par payeur, 2,33 $ pour le meilleur dixième ; 3,8 % des joueurs ont payé dans l'année
  ([résumé GameAnalytics 2026](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox)).
- Petite offre de départ, prix variés, boutique visible ([Monetization](https://create.roblox.com/docs/en-us/production/analytics/monetization)) ;
  pas de fenêtre d'achat dès l'arrivée ([Contextual purchases](https://create.roblox.com/docs/en-us/production/game-design/contextual-purchases)).
- Un pass de saison se construit autour d'une piste gratuite ([Season pass design](https://create.roblox.com/docs/en-us/production/game-design/season-pass-design)).

**Ce qui manquait** : rien entre 39 et 119 Robux à part un coffre, rien à acheter une fois pour toutes, aucun but sur un mois, aucune raison
d'être là à la même heure que les autres, aucune récompense pour inviter.

**Fait** : pass de saison, heure dorée, quatre packs dont le VIP, parrainage, code dans un lien de partage, 12 effets réservés. Détails dans le README.
**Laissé de côté** : vendre des Éclats (tous les coffres deviendraient payants), sauter des niveaux du pass, fenêtres d'achat automatiques.

**Suite complète** : 117 tests, 113 réussis du premier coup. Les 4 autres : trois vérifications ne connaissaient pas la nouveauté (objets réservés, onglet PASS,
points du vieux pass) et ont été mises à jour ; « partie » signalait la boucle de `Annonces.client.luau`, mise à part. Puis 19 tests relancés, tous réussis.
**Pas essayé** : les vraies fenêtres d'achat, les passes, l'essai gratuit et le parrainage, qui n'existent que dans le jeu publié.

**À mesurer le 30 décembre** : temps de jeu moyen, D1, part des joueurs qui paient. Départ : 1 joueur en même temps, 3 par jour, D1 25 %, 13 minutes, 0 Robux
(accueil du créateur, 25 décembre 17:09, heure affichée ; très peu de joueurs, donc très imprécis).

**Numéros reçus** : Season Pass 3752159453, en place. Starter Pack, VIP, Sakura et Phoenix ont d'abord été créés comme produits développeur
(3752158227, 3752158645, 3752160049, 3752160384, vérifié auprès de Roblox) : le jeu ne s'en sert pas, ils sont à refaire dans « Passes ».

**Entonnoir, données du 25 décembre à 19:00** (heure affichée) : 157, 151, 135, 117, 73, 51, 20 (12,74 %). Depuis 15:00 : +44, +42, +40, +40, +31, +22, +11.
Premier duel fini : 37 % des arrivés avant, 70 % depuis ; trois duels : 8 % avant, 25 % depuis. Seulement 44 joueurs, et un joueur d'avant a pu avancer entre les deux.

**Les 4 passes sont créés et en place** : Starter Pack 2133377549 (79), VIP 2133325537 (199), Sakura 2133535009 (799), Phoenix 2133443297 (1 999) ; nom, prix et
mise en vente vérifiés auprès de Roblox. À ce moment-là, le produit Season Pass avait été retiré de la vente par erreur, et l'ancien produit Starter Pack y était encore.

**Publié** par le propriétaire (pass, heure dorée, packs, parrainage, vrais numéros) : il l'a dit le 25/12/2026 22:29 UTC.

### Mode auto du 25 décembre au soir (demandé à 22 h 30 UTC, « jusqu'à ce que je te dise d'arrêter »)

Plan : 1. relire le pass, les packs et le parrainage ; 2. le live de mercredi (serveur plein de vrais joueurs) ; 3. garder les joueurs entre le 2e et
le 3e duel ; 4. ensuite, le plus utile trouvé en route.

- **Fait : regarder un duel** (`Regarder.client.luau`, onglet JOUEURS) : la caméra suit un joueur, on change de joueur d'un clic, « LE DÉFIER APRÈS ».
  **Défis en attente** : plusieurs défis au même joueur passent un par un, dans l'ordre (avant, le nouveau effaçait l'autre) ; ils se voient aussi
  par-dessus l'écran de fin. L'onglet JOUEURS montre tout le monde (avant : cinq). Test `regarder.luau`.
- **Demandé à 22 h 50** : « améliore à fond les graphismes », avec « un mode spécial pour tel avec de moins bons graphismes ».

- **Fait : graphismes, 1re partie** (`Ambiance.client.luau`, `Traces.luau`, `Eclairage.luau`, `Decor.client.luau`) : ombres au pied des murs et des
  caisses, pluie dans la Ruelle, neige dans la Crevasse, braises, pollen, brume au sol, poussière quand on retombe, traces de balles, vraies ombres des
  cinq lampes les plus fortes en duel, lumière plus contrastée en qualité Haute. Tout est fabriqué sur l'écran du joueur.
  **Mode téléphone** (Réglages, Qualité, « Téléphone », choisi d'office) : rien de tout ça, lumière simple, sans halo ; un rond sombre sous les pieds.
  Test `ambiance.luau`. **À voir dans le vrai Roblox** : l'intensité de la pluie et de la brume, et les ombres au sol (couchées, jamais debout).

- **Fait : villes** : les fenêtres ne sont plus toutes de la même lumière, certaines sont chaudes (`server/Decors.luau`).
- **Fait : entre le 2e et le 3e duel**. Défaut trouvé : après le 2e duel, « OUVRIR MON COFFRE » menait à la page des coffres, et plus rien n'y proposait
  de rejouer. Maintenant le coffre s'ouvre tout de suite, puis « DUEL SUIVANT » est juste à côté de « ÉQUIPER ». En plus : la présentation du duel dit
  quel cadeau attend à la fin, gagné ou perdu ; au menu, pendant un duel, « Ton cadeau t'attend à la fin » ; et toucher l'écran de fin ne supprime plus
  le départ automatique, il redonne tout le temps (7 s, 10 s s'il y a un coffre ; avant : 10 s). Effet réel inconnu : à lire dans l'entonnoir après publication.
- **Fait : le ciel des arènes de duel** (`client/Ciel.luau`, qualité Haute seulement, rien sur téléphone) : nuages de la couleur du thème, aurores dans
  l'espace, projecteurs et étoiles filantes sur la ville, lueur de lave, rayons de soleil au temple. Test `ciel.luau`. Vu dans un rendu Blender, sans le
  vrai ciel ni les vrais nuages de Roblox. **À voir dans le vrai Roblox** : leur force, et la fluidité.
- **Fait : arme en main** : en qualité Haute, ses bords prennent la couleur de l'arène.
- **Fait : l'armure des bots** (`server/Armures.luau`) : casque, plastron, épaulières, sac à dos ; quatre modèles, un par façon de jouer (fonceur à cornes,
  acrobate à ailerons, tireur à un œil, malin masqué), jamais de la couleur du décor ; son buste en 3D est à la présentation. La zone à toucher ne change pas. Test `armures.luau`, vu dans un rendu Blender sur un corps en blocs.
  **À voir dans le vrai Roblox** : si tout tombe bien en place sur le vrai corps R15 et pendant les animations.
- **Fait : le live de mercredi**. Le créateur est reconnaissable (carte dorée en premier dans JOUEURS, petit message quand il arrive, « Créateur du jeu » à la
  présentation des duels). **Mode live** (`server/Live.luau`) : lui seul peut l'allumer (accueil, onglet JOUER ENTRE AMIS / JOUEURS), éteint au départ ;
  les joueurs des autres serveurs voient alors « REJOINDRE » et arrivent sur le sien s'il reste de la place. Tests `live.luau`, `proprietaire.luau`.
  **À vérifier dans le vrai jeu publié** : la téléportation (elle ne marche jamais dans Studio) ; il faut deux serveurs ouverts.
- **Fait : action finale** : l'armure des bots suit leur corps sans être enregistrée 30 fois par seconde.
- **Fait : écran de victoire** : ton personnage en 3D avec ses habits et son arme, entre « VICTOIRE » et le score, sur la couleur de l'arène
  (`Vignettes.figer`, `Vignettes.heros`). Pas sur téléphone, ni en Coupe (la place est prise). **À voir dans le vrai Roblox** : sa pose et ses habits.
- **Fait : accueil** : au milieu, le joueur voit son propre personnage avec ses habits, l'arme (skin et aura) en main (`Vitrine.combattant`). S'il ne se
  charge pas, l'arme seule comme avant. Test `avatar.luau`. **À voir dans le vrai Roblox** : sa pose, et l'arme bien dans la main.
- **Fait : toucher quelqu'un** : son contour (seulement le contour) flashe en blanc un court instant.
- **Fait : admirer son arme** (V, ou RECHARGER avec un chargeur plein, donc aussi au doigt et à la manette) : on voit ses deux côtés et son aura en entier. Tirer, viser, recharger ou changer d'arme l'arrête aussitôt. `tests/admirer.luau`. À vérifier en vrai : que l'arme ne coupe pas l'écran avec les gros skins.
- **Fait : étincelles de glissade et de course au mur**, pour soi et pour les autres (à moins de 90 studs ; rien au téléphone ni en Basse). Avant, seuls le son et la caméra le disaient. À vérifier en vrai : que celles du joueur ne gênent pas la visée.
- **Fait : les bras** (`client/Bras.luau`) : plaques, sangles, coque de la main, petit écran au poignet gauche ; leurs lumières prennent la couleur du skin et battent avec l'arme (avant : toujours bleues). Seulement la manche au téléphone et en Basse. Corrigé au passage : la rallonge du bras droit partait un peu de travers.
- **Fait : l'arme tenue à deux mains** (`client/Tenue.luau`, `client/Tenues.client.luau`), joueurs et bots. Avant : la pose des objets de Roblox, un bras tendu.
  Maintenant : corps de trois quarts, crosse à l'épaule, main gauche sous le canon, tête droite. Calcul fait une fois par arme, puis articulations
  reposées après l'animation (`RunService.PreSimulation`, anciens corps Motor6D et nouveaux AnimationConstraint). À l'accueil, une pose de vitrine :
  l'arme en travers de la poitrine. Écran de victoire filmé de l'autre côté (l'arme se voit). Le portrait des bots garde les bras au repos.
  Quand quelqu'un tire, son buste suit son tir (haut ou bas) et son arme recule un peu.
  Postures des mouvements : couché en glissade (avant, un vrai joueur qui glissait restait debout en courant), penché sur un mur, tendu au bout
  du grappin. Rien à envoyer de plus : tout vient des messages qui servaient déjà aux sons et aux cordes.
  `tests/tenue.luau`. **À vérifier dans le vrai Roblox** : la pose sur un vrai personnage (un corps R6 garde l'ancienne pose).
- **Fait : les dashs et doubles sauts des autres se voient** (avant : on les entendait seulement). Dash : deux traits fins de la couleur du
  contour, 0,2 s. Double saut : un petit anneau sous les pieds (pas en qualité Basse). Astuce du menu : recharger à plein pour admirer son arme.
  **À vérifier dans le vrai Roblox** : que le sillage aide à suivre l'adversaire sans gêner le tir.
- **Fait : les explosions brûlent le sol ou le mur** (`client/Traces.luau`) : suie, traits projetés, braises qui refroidissent, effacé en 14 s.
  5 au maximum en Haute, 2 en Moyenne, aucune sur téléphone ni en Basse.
- **Fait : une balle qui te frôle s'entend** (son `sifflement`, bibliothèque Roblox) : un souffle sec, du côté où elle passe (moins de 6 studs).
  Rien si elle te touche. **À écouter dans le vrai Roblox** : le volume (dans `sons/choisir_sons.py`, premier nombre).
- **Fait : ce qui passe dans le ciel des arènes** (`client/Passants.luau`, qualité Haute seulement) : voitures volantes (thème néon), navettes et cargos
  (espace), dirigeable et oiseaux (toits), oiseaux (temple, glacier). Les engins sont les modèles 3D des grandes cartes, qui avaient déjà les leurs. À plus de 75 studs de haut : jamais devant un adversaire.
- **Fait : un fond sonore par arène** (`client/AmbianceSonore.client.luau`) : rue, ville au loin, vent, jungle, lave, station. Pas de musique.
  Plus faible que les pas ; rien au menu. **À écouter dans le vrai Roblox** : la force (`sons/choisir_sons.py`, « ambiance_… »).
- **Fait : chargement plus léger** : les sons du démarrage passent de 11 à 8,5 Mo (la traction du grappin, 2,4 Mo, se charge après les autres).
- **Fait : écran de victoire animé** : la caméra arrive de près puis tourne tout doucement autour du vainqueur ; le cadre laisse
  la place aux cheveux et aux chapeaux.
- **Fait : une ville derrière le personnage à l'accueil** (`client/VilleAccueil.luau`) : avenue néon en miniature, floue, avec des voitures qui
  volent ; lumières douces et ombrage à gauche pour garder les textes lisibles. Le studio neutre reste à l'arsenal, à la boutique, sur téléphone et en
  qualité Basse. `client/Modeles3D.luau` copie les modèles des grandes cartes (aussi pour `Passants.luau`).
  **À voir dans le vrai Roblox** : la force du flou et la couleur du ciel.
- **Fait : la qualité automatique a une deuxième chance**. Avant : quelques secondes de lenteur au chargement, et l'image restait allégée toute la
  partie. Maintenant, après 40 s bien fluides, elle remonte d'un cran, une seule fois, au menu ou à l'écran de fin. Et rien ne s'affiche en duel
  quand elle baisse.
- **Fait : écran de fin** : quand on perd, on voit en 3D l'adversaire qui a gagné (envie de revanche) ; le fond prend la couleur de l'arène (victoire)
  ou du rouge (défaite) au lieu du noir uni ; les bandeaux de nouvelles ne cachent plus le visage. Test `fin_duel.luau`.
- **Fait : la présentation d'un 1V1** (ordinateur) : les deux combattants en grand, en 3D, arme en main et face à face ; ils dépassent des bandeaux.
  Si l'un n'est pas prêt à temps : la carte simple d'avant, qui reste aussi sur téléphone et en 2V2. **À voir dans le vrai Roblox** : le cadrage.
- **Corrigé : le regard au début d'une manche** : la caméra de Roblox repart penchée de 15° vers le sol à chaque nouveau corps, et de travers si le
  corps arrive avant sa place. On regarde maintenant droit devant, une seule fois, dès que le serveur l'a posé. Test `regard_manche.luau`.
- **Fait : annonces lisibles** (« MANCHE 2 », « MANCHE PERDUE »…) : un voile doux derrière, qui s'efface sur les côtés et part avec le texte.
- **Fait : fond de la vitrine** (arsenal, boutique, coffres) : le mur prend un dégradé de la couleur de l'objet montré, au lieu du gris uni.
- **Fait : Temple et Orbite un peu plus clairs** (et leurs arènes : Sanctuaire, Dédale, Sas, Anneau) : exposition +0,13 à +0,18, lumière d'ambiance
  un peu plus forte. C'étaient les deux thèmes les moins éclairés. **À voir dans le vrai Roblox** : si c'est trop clair en plein jour au temple.
- **Fait : fluidité avec un serveur plein** : mesuré, 10 duels en même temps coûtent presque pareil qu'un seul au serveur (24 rayons par image).
  Côté joueur, les néons qui clignotent étaient redessinés 20 fois par seconde dans toutes les arènes ; maintenant à moins de 140 studs seulement, et
  aucun sur téléphone ni en Basse. Test `clignote.luau`.
  Et la carte entière (5 000 objets) n'est plus relue toutes les 12 s, mais seulement quand elle change : un petit à-coup de moins.
- **Fait : deux arènes de duel de plus** : **Fonderie** (lave) et **L'Arche** (glace). Il y en a 12, deux par thème. Aucun modèle à importer : ce sont ceux
  des grandes cartes. Étiquette « NOUVEAU » au menu jusqu'au 15 janvier 2027 (`ArenesDuel.NOUVELLES`).
- **Fait : « Au hasard » change vraiment d'arène** : les 5 dernières jouées ne reviennent pas tout de suite. Le choix d'un joueur passe toujours avant.
  Test `arenes_hasard.luau`.
- **Fait : le tour des arènes** : la première victoire dans chaque arène de duel rapporte 75 Éclats (une seule fois) et une coche verte au menu ;
  les 12 gagnées : un coffre de la forge et le titre « Globe-trotteur ». Gardé dans les statistiques (`arene_<Id>`) : les vieilles sauvegardes marchent
  telles quelles. La présentation du duel rappelle le bonus tant qu'il reste à prendre. Montants dans `Economie.TOUR`. Test `tour_arenes.luau`.
- **Fait : les cases des arènes au menu** prennent la couleur de leur arène (un dégradé doux, au lieu du noir uni).
- **Fait : la vie des deux nouvelles arènes** : à la Fonderie, le métal en fusion coule de la gueule des crânes dans une rigole grillagée qui traverse
  l'arène (il ne blesse pas) ; à L'Arche, un lac gelé sous l'arche (il ne fait pas glisser). Du décor seulement : aucune collision.

- **Fait : Crevasse, les bouts des corniches** : deux gros cubes lisses se voyaient dès le départ ; ils ont maintenant la même falaise de glace que le
  long. Un relevé de tous les gros blocs simples visibles dans les 12 arènes n'en trouve plus d'autre à découvert.

- **Fait : de la vie dans les autres arènes**, chacune la sienne : Ruelle (vapeur des égouts, hologramme géant dans la ville), Sanctuaire (l'eau sort de la
  gueule et file jusqu'à la pyramide), Dédale (une cascade), Terrasse et Rebond (les ventilateurs tournent), Atrium (la lumière monte le long du pilier),
  Sas 7 (des conteneurs passent au-dessus sur un rail), Fournaise (le marteau bouge au bout de ses chaînes), Crevasse (la neige tombe des corniches).
  Du décor seulement, sans collision, animé par l'écran de chacun. Outils : `Chantier.cascade`, `Chantier.ventilos`.

- **Fait : « 2 nouvelles arènes »** : un joueur qui revient (3 duels ou plus) voit un petit bandeau au menu, une fois par visite, jusqu'à sa première
  victoire dans l'une des deux ou au 15 janvier. Rien pour les nouveaux joueurs.

- **Fait : le bruit des cascades** (`ambiance_eau`, bibliothèque Roblox) : posé dans le bassin, on ne l'entend que de près, plus bas que les pas. Rien
  sur téléphone.

- **Fait : les feux d'artifice du Nouvel An** (`client/Feux.luau`) : du 27 décembre au 3 janvier, dans le ciel des arènes de duel (qualité Haute) et derrière
  la ville de l'accueil. Au-dessus des murs, sans bruit (pour ne pas les confondre avec une roquette), jamais sur téléphone. Ils s'arrêtent tout seuls.
- **Fait : le code `BONNEANNEE`** : 1 000 Éclats, une fois par joueur, jusqu'au 7 janvier.

- **Fait : mode téléphone encore plus léger** : fumée, vapeur et poussière d'eau seulement à moins de 45 studs, décor animé à moins de 110.

- **Fait : relecture avant le live** (26 décembre) de tout ce qui n'a pas encore été publié : aucune erreur trouvée. Chaque propriété, fonction et valeur
  utilisée a été comparée à la liste officielle de Roblox : rien d'interdit, rien en lecture seule. Les 6 grandes cartes : aucun gros bloc nu visible.
- **Fait : battre le créateur** : un titre exclusif (« A battu le créateur », Mythique), annoncé à la présentation du duel et à tout le serveur la première
  fois. Ne compte pas s'il abandonne. Statistique `bat_createur`. Test `bat_createur.luau`.
- **Corrigé** : « Défi envoyé à… » cachait le nom de l'arène quand l'autre acceptait vite.

### 26 décembre — des boutons assez grands pour un doigt (téléphone)
- Mesuré tous les boutons du menu sur un petit écran : certains n'avaient que 13 points de haut (Réglages, Profil, Coffres). Au téléphone, lignes et boutons des Réglages plus hauts (toute la ligne répond), OUVRIR/ACHETER des coffres sur deux rangées, onglets du Profil, de l'accueil, code cadeau et fiches d'objet agrandis. Rien ne change sur ordinateur.
- `tests/boutons_doigt.luau` mesure chaque bouton de chaque page (l'ancienne version échoue : 9 trop petits).

### 26 décembre — les coins moches des arènes
- 72 photos à hauteur d'yeux, à des endroits au hasard dans les 12 arènes. Corrigé : les trous noirs du dallage (Fournaise, Fonderie, La Forge) et les flancs tout nus des rampes néon (Atrium, Ruelle), qui ont maintenant trois chevrons lumineux montrant par où ça monte. Aucun modèle à réimporter.

- Mesuré la clarté de chaque arène sur ces photos : Ruelle et Atrium étaient les plus sombres. Lumière du thème néon remontée (exposition +0,12, ambiance +12 %). **À voir dans le vrai Roblox** : si les néons éblouissent.
- Les 6 grandes maps photographiées aussi (36 vues) : rien à corriger.

### 26 décembre — répétition générale du live
- Nouveau test `live_plein.luau` : le créateur en mode live sur un serveur plein, 9 fans qui le défient, annulent, regardent, quittent en plein duel et sont remplacés. 36 minutes simulées, 68 départs : aucun joueur coincé, aucune erreur, personne emmené ailleurs, le live reste allumé.
- 15 duels à la suite (`longue_session`) : rien ne s'accumule.

### 26 décembre — l'action finale, plus cinéma
- À la fin d'un duel, la dernière élimination revue au ralenti : décor flou derrière les deux joueurs, image qui se resserre doucement (champ 62 → 50), petite impulsion d'image au moment du coup. Rien au téléphone ni en qualité basse. **À voir dans le vrai Roblox** : la force du flou.

### 26 décembre — frapper le sol se voit
- Plonger et frapper le sol faisait un bruit, sans rien à l'écran. Maintenant : une onde de choc à ras du sol, de la poussière et des éclats, chez soi et chez les autres (un seul anneau au téléphone). Test `frappe.luau`.
- Pareil pour ce qui n'avait qu'un son : le grappin qui mord un mur (étincelles, chez les autres aussi), le trampoline (un cercle monte avec toi), la croix de soin prise (un cercle vert s'ouvre) ou de retour (il se referme).

### 26 décembre — mon public
- Quand des joueurs regardent mon duel depuis le menu, un œil et leur nombre s'affichent sous le score (utile en live). Test dans `regarder.luau`.
- `publication/memo_live.md` : ce qu'il faut faire avant, pendant et après le live.

### 26 décembre (soir) — demandes du propriétaire
- Téléphone et tablette : grappin malin (flèche sur le toit, un appui, on est debout dessus : 98 % des essais sur les 18 cartes) et escalade des murs en courant dessus.
- Bots immobiles au début des manches : leur `FloorMaterial` arrive en retard quand on les libère. Un rayon vers le sol prend le relais, et ils partent en 0,2 s (1,7 s avant, dans le simulateur avec ce retard).
- Vue bouchée contre les murs : la caméra s'écarte du modèle 3D (Sanctuaire : 13,9 % des contacts avant, 0,1 % après). Reste la falaise du bord du Temple (6 %).
- Ordinateur trop lumineux et ombres ratées : retiré le soleil +30 %, les ombres peintes au pied des murs et les ombres des lampes, ajoutés le 25 au soir.

### 26 décembre, 23 h 30 — plus de deuxièmes duels (demande du propriétaire)
**Il a publié la version du soir vers 22:27 UTC le 26** (grappin malin, escalade, bots, lumière). Entonnoir juste avant (21:00 affiché) :
366, 350, 327, 305, 221, 152, 88 (24,04 %). Entre le premier duel fini et le deuxième commencé : 65 à 70 % depuis le 25, sans bouger malgré les changements de la nuit.
- **Défaut trouvé** : toucher l'écran de fin remettait le compte à rebours à zéro. En tapotant toutes les 2 s, le deuxième duel n'était toujours pas parti après 77 s.
- Chronométré (simulateur) du dernier coup au « GO » du deuxième duel : 17,4 s avant, 14,4 s maintenant, tapoter ou pas.
- L'écran de fin montrait une dizaine de choses à un débutant. Après le premier duel : les trois cadeaux en grand et un gros bouton.
- Un joueur qui avait couru sans tirer restait sur l'écran de fin : il part aussi maintenant. Au menu, la case 1V1 annonce « Un coffre à gagner ».
- Nouveaux chiffres dans `Mesures.luau` : où s'arrêtent ceux qui partent après un duel (écran de fin ou menu). Effet réel inconnu avant publication.

### 27 décembre — cadeau du jour et photos des maps (demandes du propriétaire)
- Cadeau du jour : coffre prisme le jour 2, coffre astral le jour 7, contour qui brille, plus aucun autre coffre ; les sept jours en grand.
- Photos des maps dans les menus : deux images à envoyer sur Roblox, ID dans `Config.PHOTOS_CARTES`.
- Publié le 27 à 3 h 20 (heure de France). Les photos s'affichent dans Studio, **pas dans le jeu en ligne**. Cause inconnue (permission ? ancien serveur ?).
  À faire : envoyer la version avec la miniature publique dessous (`rbxthumb`, déjà codée, pas encore livrée) ; la console (F9) dit alors quelles images arrivent.
- Temps de jeu moyen (page Engagement) : 2,6 min, courbe arrêtée au 25 décembre. À revoir le 29.

## Problèmes connus

- Rien n'a été essayé dans le vrai Roblox Studio pendant cette session.

## Prochaine action

1. Le propriétaire a dit d'arrêter (26 décembre) : le mode auto est fini, la relance automatique est supprimée.
2. 30 décembre : bilan de la publicité, de l'entonnoir et du retour des joueurs.

### 2 janvier 2027 — enchaîner les duels et revenir le lendemain (demande du propriétaire)
**Entonnoir du 2 janvier, 15:00** : 663, 634, 604, 578, 443, 337, 184 (27,75 %). Sans ceux du 26 décembre à 21:00 (366, 350, 327, 305, 221, 152, 88) :
297, 284, 277, 273, 222, 185, 96 (32 %). Premier duel commencé → fini : 72 % avant, 81 % maintenant ; deuxième commencé : 69 % → 83 % ;
puis trois finis : 58 % → 52 %. Retour le lendemain : 3,03 % (jeux comparables : 8 à 15 %). Publicité finie : 19,98 $, 715 parties, 2,7 min par partie.
Presque personne depuis le 28 décembre.
- **Ce qui manquait** : plus aucun cadeau et plus de départ automatique après le 3e duel ; le skin du lendemain n'existait que pour qui le choisissait
  (un petit bloc de l'écran complet, jamais montré après le premier duel).
- **Fait** : six cadeaux, duel suivant automatique jusqu'au sixième (pas pour un habitué de plus de 12 duels) ; la forge commence toute seule dès le
  premier duel fini, et l'écran de fin montre ce skin sous « Demain » ; au menu, « À toi demain, gratuit », CHANGER.
- **Mesures** : `Première visite : N duels finis` (2 à 8), `Forge : toute seule`. Effet réel inconnu avant publication.
- **Reste** : allumer le rappel par notification (marche à suivre dans le README ; 753 visites, il en faut 100).
- **Suite complète** : 195 tests, 192 réussis du premier coup. « invitations » ne connaissait pas la forge qui commence seule (mis à jour, réussi) ;
  « bots Rebond » et « bots Orbite » dépendent du hasard : relancés 4 et 3 fois, tous réussis.
- Fichier envoyé le 2 janvier (`Hookshot_2_janvier.rbxlx`), avec aussi la photo de secours des maps.

### 2 janvier 2027, soir — accueil allégé et maps en 3D (demande du propriétaire)
- **Photos des maps** : publiées (jeu mis à jour à 17:06 UTC), visibles dans Studio, jamais en ligne. Cause non prouvée. Remplacées par de vraies vues 3D
  faites avec les morceaux du décor (`src/shared/VuesCartes/`, 18 cartes), comme les coffres. Plus d'image ni de permission.
- **Accueil** : un seul grand bouton, JOUER (1V1). À côté : 2V2, AUTRES MODES, l'arène choisie ; à droite, trois lignes au plus. Le reste est rangé dans
  quatre pages avec RETOUR : autres modes, arènes, joueurs et classement, cadeaux et défis. Avant son premier duel, un joueur ne voit que de quoi jouer.
- **Tests** : chemins mis à jour dans les menus ; `photos_cartes` remplacé par `vues_cartes`.
- **À vérifier dans le vrai Roblox** : les vues 3D en ligne, et l'accueil sur un téléphone.
- **Suite complète** : 196 tests, 194 réussis du premier coup. `economie` (tirages au hasard, 1 point d'écart) : relancé 2 fois, réussi 2 fois.
  `live_plein` graine 6 dépend du hasard : 4 échecs sur 7 (un seul long duel en 4 minutes), et 1 sur 4 avec la version d'avant. Le code du live
  n'a pas changé. Ce test est à rendre stable.
- Fichier envoyé : `Hookshot_2_janvier_v2.rbxlx`.
- **Retour du propriétaire (19 h 30)** : la v2 marche en ligne. Elle a été publiée à 18:12 UTC, l'ancien accueil se voyait encore à 18:18, puis
  le nouveau est apparu sans autre publication (même date de mise à jour) : sans doute un ancien serveur encore ouvert. À sa demande, l'accueil remontre à droite de quoi revenir demain : les sept cadeaux et leur bouton, la forge, les trois défis.
- Fichier envoyé : `Hookshot_2_janvier_v3.rbxlx`. Suite complète arrêtée à la demande du propriétaire (7 tests réussis avant l'arrêt), plus 6 tests ciblés réussis avant : à relancer.
- v4 (`Hookshot_2_janvier_v4.rbxlx`) : les cadeaux et les défis se voient dès l'arrivée, même avant le premier duel (demande du propriétaire) ; les coffres des jours 2 et 7
  se mettent à jour quand Roblox répond. 9 tests ciblés réussis ; la suite complète n'a pas été relancée (le propriétaire a demandé de la sauter).
- v4 publiée à 19:21 UTC ; à 19:25, le propriétaire ne voit encore rien de nouveau en ligne : même délai probable, à confirmer.
