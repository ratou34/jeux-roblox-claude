# ⚡ HOOKSHOT

Un **FPS Roblox basé sur le mouvement** : glissades, courses sur les murs, double saut, dash,
grappin, escalade, frappe au sol, bunny hop et rocket jump. Celui qui bouge le mieux gagne.

- **Le cœur du jeu : les duels 1V1 et 2V2**, en 5 manches gagnantes, sur **8 petites arènes** faites pour ça, avec un
  **rang** (de Bronze à Hookshot) et des trophées. On défie ses amis, ou on tombe sur un bot de son niveau.
  On peut aussi imposer **une seule arme** à tout le monde (duel au sniper, au fusil à pompe…).
- **La grande arène** : 6 grandes cartes et 2 modes, Mêlée et Surtension (porte le noyau : plus tu vas vite, plus tu marques).
- **Un centre d'entraînement** : un tutoriel, des parcours chronométrés et un stand de tir, avec médailles.
- **32 skins par arme**, avec leurs sculptures 3D, leurs effets de tir et leur **aura** animée.
- **Boutique, coffres, niveaux, défis du jour** : tout se gagne **en jouant**. On peut aussi vendre des coffres et des
  skins **en Robux**, sans jamais donner d'avantage en combat (voir « Vendre en Robux »).
- **Des bots** complètent la partie quand il n'y a pas assez de joueurs.

- **Tous les modèles 3D et toutes les lumières de l'arène sont faits dans Blender**, par un script
  Python (`blender/generer_modeles.py`).
- **Les sons** viennent de la bibliothèque professionnelle offerte par Roblox (rien à importer).
  Pas de musique : on entend mieux les ennemis arriver.

![Les écrans du jeu](blender/apercus/Planche_ecrans.jpg)

![Vue aérienne de l'arène](blender/apercus/Arene_vue_aerienne.png)

## Les touches

Les touches sont données pour un clavier **AZERTY** (entre parenthèses : QWERTY).
L'aide à l'écran (touche H) affiche toujours les bonnes lettres pour ton clavier.

| Touche                 | Action                                                                  |
| ---------------------- | ----------------------------------------------------------------------- |
| ZQSD (WASD)            | se déplacer — le **sprint est automatique** quand tu avances            |
| Maj                    | sprint dans toutes les directions                                       |
| Espace                 | saut, **double saut** en l'air, **saut mural** sur un mur               |
| Espace maintenu        | **sauts enchaînés** : tu rebondis à chaque atterrissage sans rien perdre |
| C ou Ctrl              | **glissade** quand tu cours · en l'air : **frappe au sol**              |
| A (Q)                  | **dash** (2 charges qui se rechargent)                                  |
| E                      | **grappin** (E pour lâcher, Espace pour lâcher avec un bond)            |
| Clic gauche / droit    | tirer / viser (lunette pour l'Aiguille)                                 |
| 1 2 3 4, molette       | changer d'arme                                                          |
| V                      | **admirer ton arme** et son skin (ou R avec un chargeur plein)          |
| R                      | recharger                                                               |
| H                      | afficher / cacher l'aide                                                |
| Tab                    | tableau des scores                                                      |
| M                      | menu (et retour au jeu)                                                 |
| T                      | à l'entraînement : recommencer le parcours                              |
| F                      | en 2V2 : montrer un ennemi ou un endroit à son coéquipier               |
| K / B / P              | arsenal / boutique / réglages                                           |
| 1 2 3 à la fin         | voter pour la carte suivante                                            |

Manette : A saut, B glissade, X dash, Y grappin, L3 sprint, gâchettes tir / visée, R1/L1 armes,
croix gauche recharge, Select scores, Start menu (L1 et R1 changent d'onglet, B referme). Sur mobile, tous
les boutons sont à l'écran autour du saut : tir (à droite et à gauche), visée, dash, grappin, glissade, recharge,
menu et scores, et une case par arme en bas ; le doigt posé sur n'importe quel bouton d'action tourne aussi la vue.

**Sur téléphone et tablette** (Réglages, TÉLÉPHONE ET TABLETTE) :

- **Mouvements au pouce** (`Config.MOUVEMENT.DOIGT_…`, rien ne va plus vite que sur ordinateur) : le bouton SAUT est à nous et
  enchaîne les sauts si on le garde ; un petit appui sur GLISSE fait toute la glissade ; on court à fond avec le joystick à moitié
  poussé ; le grappin accroche le mur d'en face en hauteur, et trouve un mur même en visant le sol ou le vide ; les murs, les
  rebords et les sauts pardonnent plus.
- **Grappin malin** : une flèche jaune montre le toit (ou la plateforme d'en face) le plus proche du regard ; un appui sur GRAPPIN et on
  est posé debout dessus, sans lever les yeux. Pas de toit atteignable : il accroche le mur, comme avant.
- **Escalade** : courir tout droit contre un mur le fait monter jusqu'en haut (`GRIMPE_…`) ; SAUT s'en repousse, lâcher le joystick descend.
- **Virages rapides** : un geste vif tourne la vue plus loin (jamais en visant). Réglable.
- Le nom des boutons est écrit dessus pendant les trois premiers duels.
- **PLACER** : chaque bouton se déplace et change de taille, même celui du saut ; tout est sauvegardé.
- **Tir automatique** (bouton AUTO, éteint au départ) : l'arme tire dès qu'un ennemi est près du viseur, reprend sans attendre
  s'il en sort un instant, et se recharge quand il n'y a personne. La vue accompagne doucement l'ennemi visé (`TirAuto.luau`).
- **Double appui** : toucher deux fois l'écran, sans lâcher la deuxième fois, tire.
- Taille et opacité des boutons, sensibilité au doigt, force de l'aide à la visée.
- **Qualité** (Auto, Haute, Moyenne, Basse) : Auto part de Moyenne sur téléphone (affiché « Téléphone » : lumière simple,
  sans pluie ni brume), de Haute sur ordinateur (tous les effets), et baisse d'un cran si le jeu rame. Moins de lumières, de particules et de petits décors au loin ; rien de solide
  ne disparaît jamais, donc les cachettes sont les mêmes pour tout le monde.

## Les techniques de mouvement

Le mouvement garde **une seule vitesse** d'un état à l'autre (course, saut, glissade, mur, dash,
grappin, escalade) : tu ne perds jamais ton élan en changeant de technique, tout s'enchaîne.

- **Garder son élan** : au-dessus de la vitesse de course, tu ralentis doucement et tu peux
  **tourner sans freiner**. Plus tu enchaînes, plus tu vas vite (jusqu'à 125 studs/s).
- **Bunny hop** : garde Espace enfoncé (ou ressaute en touchant le sol) : tu gardes toute ta vitesse.
  Un saut demandé un peu trop tôt part quand même à l'atterrissage, et tu peux encore sauter
  un court instant après avoir quitté un rebord.
- **Contrôle en l'air** : en l'air, tiens une direction pour faire tourner ton élan vers elle ;
  tire vers l'arrière pour freiner.
- **Double saut** : il réoriente **tout ton élan** dans la direction que tu tiens.
- **Glissade** : C en courant donne un coup de boost ; tiens Q ou D pour la diriger.
  Dans les **rampes qui descendent**, tu accélères. **Saute pendant la glissade** pour garder la vitesse.
- **Frappe au sol** : C en l'air te fait plonger ; garde C enfoncé et la vitesse de la chute
  est rendue en glissade à l'atterrissage.
- **Course murale** (automatique) : saute le long d'un mur, tu cours dessus sans rien tenir.
  Avance pour accélérer, recule pour freiner, éloigne-toi ou appuie sur C pour te détacher.
  Espace = **saut mural** (vers là où tu regardes) ; chaque saut mural ajoute un peu de vitesse
  et recharge le double saut : enchaîne les murs au-dessus des fosses.
- **Escalade** (automatique) : saute vers un rebord (caisse, bloc, plateforme), tu montes dessus.
- **Glisser le long des murs** : foncer dans un mur en biais ne t'arrête plus, tu le longes.
- **Dash** : un coup de vitesse dans la direction où tu vas, même en l'air (il garde ton altitude).
- **Grappin** : vise près d'un **point jaune** : il s'accroche tout seul (un losange ◆ le montre).
  Sinon il s'accroche à la surface visée (un petit trait jaune sous le viseur = à portée).
  **Tant que tu ne touches pas le sol, il n'a aucune recharge** : enchaîne-les ! Après le sol, 1,5 s.
- **Rocket jump** : tire une roquette de la Comète à tes pieds en sautant (ça ne coûte qu'un peu de vie).
- **Trampolines** (ronds lumineux) : ils t'envoient vers le centre, les plateformes hautes ou en haut des murs.

### Les enchaînements

Varie les mouvements sans t'arrêter (moins de 3 s entre deux) : un compteur monte, de **FLUIDE** (3) à
**RAPIDE** (6), **INSAISISSABLE** (9) puis **HOOKSHOT** (14). Répéter le même mouvement ne le fait pas monter.
Une élimination en plein enchaînement rapporte jusqu'à 30 Éclats de plus. Tout est dans `src/shared/Style.luau`.

### S'entraîner

Dans le menu, **APPRENDRE À JOUER** ouvre le centre d'entraînement : « Premiers pas » apprend chaque mouvement
avec les bonnes touches, puis les parcours se courent contre la montre (médailles d'or, d'argent et de bronze,
qui rapportent des Éclats la première fois). Les temps sont dans `src/shared/Parcours.luau`.

## Les armes

| Arme           | Type                         | Particularité                                      |
| -------------- | ---------------------------- | -------------------------------------------------- |
| 1. **Pulsar**   | fusil automatique            | précis, 30 balles                                  |
| 2. **Éventail** | fusil à pompe                | 9 plombs : un seul tir suffit au contact           |
| 3. **Comète**   | lance-roquettes              | explosion, souffle qui projette (rocket jump !)    |
| 4. **Aiguille** | fusil de précision (railgun) | 80 dégâts, tir dans la tête = élimination          |

## Les langues

Le jeu est en **français**, en **anglais**, en **espagnol** et en **portugais du Brésil**. Il prend la langue du compte Roblox du
joueur, et montre l'anglais à tous les autres pays. On peut choisir dans **Réglages > Langue / Language**.

Le code reste écrit en français. `src/shared/Anglais.luau`, `Espagnol.luau` et `Portugais.luau` sont les dictionnaires (mêmes phrases dans les trois) : pour corriger une traduction, change le texte
de droite. Un nouveau texte ajouté au jeu doit y être ajouté aussi, sinon il reste en français
(`lune run tests/anglais.luau build/Hookshot.rbxlx` dit lesquels manquent). `src/client/Langue.luau` fait le remplacement à l'écran.

## L'écran de chargement

Avant le menu, le jeu prépare **tout** : la carte, les armes, les skins, les décors et les sons. Rien n'apparaît
en retard pendant un duel. Une barre montre le vrai avancement, et les skins déjà prêts défilent en 3D.

- **Ordinateur et console** : tout est préparé (les 128 skins et tous les décors).
- **Téléphone et tablette** : la carte en cours, les armes et les skins équipés, pour ne pas remplir la mémoire. Les autres
  skins se chargent quand on les regarde.
- **On n'est jamais bloqué** : le bouton **PASSER** arrive au bout de 10 secondes, et le jeu s'ouvre au bout de 90 secondes
  même si un fichier manque. Si un duel commence, l'écran s'en va tout de suite.

Les durées et les astuces sont en haut de `src/premier/Chargement.client.luau`.

## Les duels

- Dans le menu, **1V1** ou **2V2** lance la recherche. S'il n'y a personne après quelques secondes, des bots
  de ton niveau prennent la place (ils rapportent moins).
- Une **manche** se gagne en éliminant l'équipe d'en face : pas de réapparition, pas de protection. On change de côté à
  chaque manche. Au bout d'une minute (1 min 15 en 2V2), c'est la **mort subite** : la vie de tout le monde descend.
- **Premier à 5 manches** : la victoire donne des **trophées**, la défaite en retire. Les rangs sont dans `src/shared/Rangs.luau`.
- **Objets de saison** : trois collections, à tour de rôle : Sacre (rang Or), Branche d'or (Platine), Lauriers (Diamant) ;
  puis Éclipse, Constellation, Couronne solaire ; puis Envol, Nuée, Ailes de papillon. Ils ne s'achètent pas : on les reçoit en
  finissant une saison à ce rang ou mieux (`saison = …`, `collection = …` dans `src/shared/Economie.luau`).
- **Classement mondial** : menu, onglet CLASSEMENT, les 15 meilleurs joueurs (`src/server/Classement.luau`). Il se remplit
  quand le jeu est publié ; dans Studio, il montre seulement les joueurs présents.
- **Revanche** : après un duel contre un vrai joueur, bouton REVANCHE. Si tout le monde dit oui (30 s), les mêmes équipes repartent.
- **Saisons** : une par mois. À la fin, un cadeau selon ton meilleur rang (il faut 3 duels joués), puis tu repars avec la
  moitié de tes trophées et le classement mondial recommence. Les règles et les cadeaux sont dans `src/shared/Saisons.luau`.
- **La Folie du jour** : un 1V1 en 3 manches avec une règle spéciale qui change chaque jour (gravité lunaire, têtes seulement, vampires…).
  Aucun trophée en jeu ; la première gagnée chaque jour rapporte un bonus (`src/shared/Folies.luau` pour les règles, `Economie.FOLIE` pour le bonus).
- **La Coupe** : trois duels (1V1 ou 2V2) à la suite contre des bots de plus en plus forts (`Modes.COUPE`, gains dans `Economie.COUPE`).
- **Styles des bots** : en duel, chaque bot est Fonceur, Acrobate, Tireur ou Malin (`src/shared/StylesBots.luau`).
- **Titres** : gagnés avec les statistiques, affichés avant chaque duel, choisis dans le Profil (`src/shared/Titres.luau`).
- **Cadeaux de rang** : la première fois qu'on atteint un rang, des Éclats et un coffre (`src/shared/Rangs.luau`).
- **Montrer un ennemi (2V2)** : `F` (stick droit de la manette, bouton MONTRER au téléphone). Un coéquipier bot écoute aussi.
- **Défier un ami** : menu, onglet JOUEURS, « DÉFIER EN 1V1 » ou « ÉQUIPE 2V2 ». Il accepte avec Y, refuse avec N.
- **Regarder un duel** : menu, onglet JOUEURS, bouton REGARDER sur quelqu'un qui joue (`src/client/Regarder.client.luau`). « DÉFIER APRÈS »
  met ton défi en attente : ils passent un par un dès qu'il est libre. Pratique en live.
- En 2V2, pas de tir ami : le coéquipier a un contour bleu qu'on voit à travers les murs. Éliminé, on regarde jouer son coéquipier.
- Abandonner compte comme une défaite.

| Arène de duel | Décor             | Le terrain                                                            |
| ------------- | ----------------- | --------------------------------------------------------------------- |
| Ruelle néon   | Arène Néon        | deux immeubles, une passerelle, des murs partout                      |
| Terrasse      | Toits de Néo-Cité | deux toits face à face, une rue entre les deux                        |
| Fournaise     | Forge infernale   | une enclume au centre, des colonnes de basalte autour                 |
| Sas 7         | Station orbitale  | un quai de chargement dans l'espace, deux coursives                   |
| Sanctuaire    | Temple perdu      | une pyramide, le soin au sommet                                       |
| Crevasse      | Base boréale      | un couloir de glace étroit, un pont suspendu                          |
| L'Anneau      | Station orbitale  | une centrifugeuse à douze côtés : un mur sans fin, le soin au centre  |
| Atrium        | Arène Néon        | trois étages de balcons : petit au sol, immense en hauteur            |
| Rebond        | Toits de Néo-Cité | huit trampolines, une piste ronde sur un pilier : on se bat en l'air  |
| Dédale        | Temple perdu      | un labyrinthe de murs bas : à l'affût en bas, ou en courant dessus    |
| Fonderie      | Forge infernale   | un pont entre deux galeries, le soin au milieu ; à couvert dessous    |
| L'Arche       | Base boréale      | une arche de glace géante : on passe dessous ou on monte dessus       |

Chaque arène est un fichier de `src/server/CartesDuel/`. On ne dessine qu'**une moitié** : l'autre est la même, tournée d'un
demi-tour, donc c'est toujours équitable. Le déroulement est dans `src/server/Duels.luau`, les réglages dans `Config.DUEL`.

**Des adversaires sur tous les serveurs** (`src/server/Rencontres.luau`) : si personne ne cherche sur le même serveur, le jeu
regarde les autres serveurs et **téléporte** le joueur chez celui qui attend depuis le plus longtemps, au niveau le plus proche.
Sans personne après 10 s (`ATTENTE_MONDE`), des bots prennent la place. Ça ne marche que sur le **jeu publié** : ni dans Studio, ni
sur un serveur privé.
Plusieurs duels peuvent se jouer en même temps ; chaque écran n'affiche que le sien (`src/client/Mondes.client.luau`).

## La grande arène

- Le jeu commence sur le **menu principal** (jouer, arsenal, boutique, coffres, profil, réglages),
  avec l'arme équipée au centre et le choix de l'arène en bas.
- **Mêlée** : chacun pour soi, le premier à **25 éliminations** gagne (ou le meilleur au bout de 8 minutes).
- **Surtension** : un noyau d'énergie apparaît sur la carte. Celui qui le porte marque 1, 2 ou 3 points par
  seconde **selon sa vitesse** ; éliminer le porteur en rapporte 5. Le premier à **100 points** gagne (7 minutes).
  Le mode se choisit dans le menu, au-dessus des arènes (`src/shared/Modes.luau`).
- Chaque partie commence par un **compte à rebours** (3, 2, 1, GO !) : on peut déjà bouger.
- **Séries** : double / triple élimination, « inarrêtable » à 5 éliminations sans mourir…
- Résultats et classement à la fin, puis **vote** entre 3 cartes. Seul sur le serveur, tu changes de carte depuis le menu.
- **Bots** : ils complètent la partie jusqu'à 10 combattants (`Config.BOTS`) et rapportent moitié moins.
- **Déplacement des bots** : chaque carte devient un réseau de chemins (`src/server/NavBots.luau`), calculé en quelques
  secondes au chargement. Ils y trouvent la route la plus rapide, gardent leur élan, glissent, courent sur les murs,
  enchaînent doubles sauts et grappins, et font des pas de côté en combat. Plus un bot est fort, mieux il bouge.
  Au sniper ils sont faibles exprès : un seul à la fois, lents, peu précis (`SNIPER_…`).
- **Mode sangsue** : éliminer quelqu'un te rend 40 points de vie (`Config.PARTIE.SANGSUE`, 0 pour le couper).
- **Adversaires** : contour lumineux (le contour seulement) et barre de vie maison (`src/client/Adversaires.client.luau`),
  jamais à travers les murs. Sa couleur change selon la carte pour trancher avec le décor ; on peut aussi la choisir dans RÉGLAGES.
- **Scores** (`src/client/Scores.luau`) : portraits en haut de l'écran, et le grand tableau avec **Tab** (ping, arme,
  éliminations, assistances, morts, ratio, tirs à la tête, dégâts, niveau).
- **Viser en l'air** : le clic droit fait planer un instant, et la visée reste posée sur l'adversaire visé sans jamais être
  attirée vers lui (`src/client/ViseeAir.luau`, constantes `PLANE_…` et `VISEE_AIR_…` de `Config.luau`).
  Une exception : le tir automatique au doigt, où la vue accompagne doucement l'adversaire (`TirAuto.luau`).
- **Image** : luminosité, halo et contours se règlent dans RÉGLAGES (`src/client/Eclairage.luau`).
- **Confort** : « Mode confort » coupe d'un coup ce qui peut donner mal à la tête (caméra penchée, champ de vision
  qui s'élargit, traits de vitesse). Si le jeu rame, la qualité baisse toute seule (`src/client/Qualite.client.luau`).
- Réapparition en 3 s, loin des autres joueurs, avec 2 s de protection.
- La vie remonte toute seule après 5 s sans dégâts ; les **croix vertes** soignent de 50.
- **On ne meurt jamais d'une chute** : il y a un sol partout et des murs invisibles au bord des cartes.
- Une **mini-carte** (en haut à gauche) montre l'arène et les adversaires proches, en rouge.

## Les cartes

Elles font environ 500 × 500 studs. Les plans du menu et de la mini-carte sont dessinés à partir des
vraies cartes : après avoir modifié une carte, relance `tests/cartes.luau` puis `tests/plans_cartes.py`.

| Carte             | Ce qui la rend spéciale                                                  |
| ----------------- | ------------------------------------------------------------------------ |
| Arène Néon        | la nuit violette : torii, enseignes, démon en hologramme, sol mouillé    |
| Toits de Néo-Cité | vingt-cinq toits au coucher du soleil et les rues de la ville en dessous |
| Forge infernale   | un volcan, des chaînes, une enclume géante, des mines et des fourneaux   |
| Station orbitale  | gravité faible : on vole de module en module au-dessus d'une planète     |
| Temple perdu      | une pyramide dans la jungle, des cascades et un passage secret           |
| Base boréale      | un brise-glace dans un canyon de glace, une grotte et des pistes de luge |

Chaque carte est un fichier de `src/server/Cartes/`. La carte de départ se choisit dans `Config.CARTE_DEPART`.

### Importer les décors 3D des cartes (une seule fois)

Chaque carte a ses propres modèles Blender (155 en tout), avec des textures peintes par `blender/generer_decors.py`.
Ils sont dans deux fichiers de `blender/export/` :

| Fichier               | Cartes                                  | Où mettre l'ID dans `Config.DECORS_3D` |
| --------------------- | --------------------------------------- | -------------------------------------- |
| `HookshotDecors.glb`  | Néon, Toits, Forge, Station et Temple   | `ID_MODELE` (✅ déjà fait)              |
| `HookshotDecors2.glb` | Base boréale                            | `ID_PLUS`, à la ligne `[2]`            |

1. **Importer 3D** → choisis le fichier → **Importer**. Clique sur **Play** : la carte est habillée.
2. Clic droit sur le modèle importé → **Enregistrer sur Roblox** → copie l'ID dans `Config.luau`.
   Le jeu le téléchargera tout seul, et tu peux effacer le modèle.

Sans ces fichiers, le jeu marche quand même : les cartes sont construites avec des formes simples, et le menu le signale.

Pour changer un modèle : modifie `blender/decors_<carte>.py`, puis

```bash
blender --background --python blender/generer_decors.py -- Forge
blender --background --python blender/generer_decors.py -- assembler
```

(la première ligne refait une carte, la deuxième réunit les cinq ; il faut avoir cuit les cinq au moins une fois).

## Éclats, boutique et coffres

- Les **Éclats** ◈ se gagnent **uniquement en jouant** : éliminations (20, moitié pour un bot), tirs dans la
  tête, séries, victoire (180), podium, temps de jeu, niveaux, 3 défis par jour et le cadeau du jour.
- **Un skin ne s'achète jamais en Éclats** : il sort d'un coffre, ou s'achète en Robux. Les Éclats servent à
  acheter des coffres.
- **Boutique** : 6 objets mis en avant chaque jour (en Robux), et les coffres.
- **Arsenal** : skins, effets d'élimination, traînées et cordes de grappin, avec un essai de chaque effet. Un objet qu'on n'a pas
  y affiche son prix en Robux, et « Disponible aussi dans les coffres ».
- **Coffres** : les plus beaux skins y sont **très rares**. Les chances affichées sont exactement celles du tirage, et le
  bouton DÉTAILS donne celle de chaque objet. Garantie : au bout d'un certain nombre de coffres du même type sans
  Légendaire (ou mieux), le suivant en donne un. Un doublon rend des Éclats (les coffres en Robux n'en donnent jamais).

| Coffre      | Prix  | Commun | Rare | Épique | Légendaire | Mythique | Ultime | Garantie |
| ----------- | ----- | ------ | ---- | ------ | ---------- | -------- | ------ | -------- |
| d'arène     | 600   | 72 %   | 24 % | 3,5 %  | 0,45 %     | 0,04 %   | 0,01 % | 50       |
| de la forge | 1 600 | –      | 90 % | 9 %    | 0,85 %     | 0,12 %   | 0,03 % | 40       |
| du rituel   | 4 000 | –      | –    | 96 %   | 3,5 %      | 0,4 %    | 0,1 %  | 25       |
| **prisme**  | Robux | –      | 60 % | 30 %   | 8 %        | 1,6 %    | 0,4 %  | 15       |
| **astral**  | Robux | –      | –    | 62 %   | 28 %       | 7,5 %    | 2,5 %  | 8        |

Dans Studio, tu reçois une fois 60 000 Éclats et 3 coffres de chaque pour tout essayer
(`Config.ECONOMIE.BONUS_STUDIO`). La progression n'est **sauvegardée** que si le jeu est **publié**
(pour la tester dans Studio : Game Settings > Security > *Enable Studio Access to API Services*).

## Vendre en Robux

Les 8 produits existent et leurs numéros sont dans `Config.ROBUX` (`src/shared/Config.luau`). Un numéro remis à 0 retire le
produit de la vente (dans Studio, il s'affiche alors « À CRÉER »). Pour refaire un produit :

1. [create.roblox.com](https://create.roblox.com) > ton jeu > **Monétisation** > **Produits développeur** > les 8 produits :

| Produit          | Prix conseillé | Ligne dans `Config.ROBUX` |
| ---------------- | -------------- | ------------------------- |
| Coffre prisme    | 39             | `COFFRES.Prisme`          |
| Coffre astral    | 99             | `COFFRES.Astral`          |
| Objet Commun     | 119            | `OBJETS.Commun`           |
| Objet Rare       | 149            | `OBJETS.Rare`             |
| Objet Épique     | 249            | `OBJETS["Épique"]`        |
| Objet Légendaire | 499            | `OBJETS["Légendaire"]`    |
| Objet Mythique   | 899            | `OBJETS.Mythique`         |
| Objet Ultime     | 1 499          | `OBJETS.Ultime`           |

2. Copier le numéro de chaque produit dans `Config.ROBUX`. Le prix, lui, se change sur le site : le jeu affiche toujours le vrai.
3. Dans le **questionnaire** du jeu, répondre **oui** à la question sur les objets aléatoires payants.

Un produit « Objet » sert pour **tous** les skins et effets de sa rareté : le jeu retient celui que le joueur a choisi.

Les coffres en Robux suivent les [règles de Roblox](https://create.roblox.com/docs/production/monetization/randomized-virtual-items-policy) :
la chance de chaque objet est affichée avant l'achat, un objet déjà possédé n'y est plus, et les joueurs qui n'y ont pas droit
(pays, âge) ne les voient pas. Les Éclats ne se vendent pas : tous les coffres deviendraient alors des coffres payants.

Chaque achat est livré, sauvegardé, **puis** confirmé à Roblox (`src/server/Ventes.luau`). Si la sauvegarde est en panne, Roblox
représente le reçu plus tard : rien n'est perdu, rien n'est donné deux fois. Si l'objet choisi n'est plus à donner, le joueur
reçoit un bon pour un autre objet de la même rareté.

### Le pass premium et les packs

Tant qu'un numéro vaut 0 dans `Config.ROBUX`, la chose n'apparaît pas dans le jeu publié. Images : `publication/produits/`.

| Nom sur Roblox    | Où le créer               | Prix conseillé | Ligne dans `Config.ROBUX` | Image                       |
| ----------------- | ------------------------- | -------------- | ------------------------- | --------------------------- |
| Season Pass       | **Produits développeur**  | 249            | `PASS_SAISON`             | `9_Season_Pass.png`         |
| Starter Pack      | **Passes**                | 79             | `PASSES.DEPART`           | `P1_Starter_Pack.png`       |
| VIP               | **Passes**                | 199            | `PASSES.VIP`              | `P2_VIP.png`                |
| Sakura Collection | **Passes**                | 799            | `PASSES.SAKURA`           | `P3_Sakura_Collection.png`  |
| Phoenix Collection| **Passes**                | 1 999          | `PASSES.PHOENIX`          | `P4_Phoenix_Collection.png` |

- **Pass premium** : à racheter chaque mois, donc un produit et pas un passe. Il ne contient ni Éclats ni coffre : ce seraient des objets
  aléatoires payants, avec d'autres règles. Payé deux fois le même mois, le deuxième vaut pour la saison suivante.
- **Packs** (`VentesRobux.PACKS`) : achetés une fois ; tout le contenu est montré avant le prix. Un objet déjà possédé devient un bon pour un
  autre de la même rareté. Un pack acheté sur le site de Roblox est livré à l'arrivée dans le jeu.
- **VIP** : nom en or (présentation, scores, au-dessus du joueur), « [VIP] » dans la discussion, trois effets à lui. Rien n'est sauvegardé :
  le jeu redemande à Roblox toutes les 5 minutes, donc l'essai gratuit de Roblox (à allumer sur le site, passe VIP seulement) marche.

## Le pass de saison et l'heure dorée

- **Pass** (`src/shared/PassSaison.luau`) : 30 niveaux, un nouveau chaque mois (le premier va jusqu'à fin janvier 2027). Points : duel fini 30,
  victoire +20, première partie du jour +50, défi du jour 60, défi de la semaine 200, une minute de grande arène 4. Environ dix jours de jeu.
  Ce qui n'a pas été récupéré est donné tout seul à la fin. Les couleurs des objets réservés tournent sur trois saisons.
- **Heure dorée** (`Economie.HEURES_DOREES`) : de 18 h à 19 h et de minuit à 1 h, heure universelle (19 h et 1 h en France l'hiver), Éclats et
  points du pass comptent double pour tout le monde. Elle sert à réunir les joueurs au même moment.

## Mode live (pour le créateur)

- Dans le menu, onglet JOUEURS (ou JOUER ENTRE AMIS), le créateur du jeu a une carte MODE LIVE : ALLUMER, puis ÉTEINDRE à la fin. Personne
  d'autre ne la voit. Elle s'éteint seule quand il quitte le jeu.
- Tant qu'elle est allumée, les joueurs des autres serveurs publics voient REJOINDRE et arrivent sur le sien, s'il reste de la place
  (`src/server/Live.luau`). Ça ne marche ni dans Studio ni sur un serveur privé.

## Inviter des amis

- Un nouveau joueur arrivé par une invitation Roblox finit son premier duel : 300 Éclats pour lui, 500 Éclats et un coffre d'arène pour celui
  qui l'a invité, même s'il n'est pas là (`src/server/Parrains.luau`, 20 invités payés au plus).
- Un **lien de partage** peut contenir un code cadeau : sur create.roblox.com, « Use custom LaunchData », écrire `HOOKSHOT`. Le code
  s'applique tout seul en arrivant.

## Le compte propriétaire a tout

Le compte Roblox qui possède le jeu a tous les skins, effets, cordes, traînées et titres (`src/server/Profil.luau`, `proprietaire`).
Rien n'est écrit dans sa sauvegarde ; ses trophées, son niveau et ses Éclats sont les vrais. Dans un fichier ouvert dans Studio
sans être publié, Roblox ne connaît pas le propriétaire : ça ne marche que dans le jeu publié.

## Savoir où les nouveaux joueurs s'arrêtent

`src/server/Mesures.luau` envoie quelques étapes aux Analyses de Roblox (gratuit, rien de personnel) : arrive, voit le menu,
choisit un mode, joue sa première manche, finit son premier duel, en commence un deuxième, en finit trois.
Pour les voir : create.roblox.com > Hookshot > **Analyses** > **Entonnoirs** (Funnels). Il faut quelques jours de joueurs.
Seulement dans le jeu publié, jamais dans Studio. « Voit le menu » compte à partir de la fin de l'écran de chargement.
D'autres chiffres sur les nouveaux joueurs, dans les événements personnalisés (Custom events) : `Chargement en secondes`,
`Part pendant le chargement` (après combien de secondes), `Quitte son premier duel` et `Quitte un duel suivant` (à quelle manche),
`Après le premier duel : MENU`, `Part après un duel : écran de fin` ou `menu` (combien de secondes après la fin de son premier duel),
`Premier choix : …` (1V1, grande arène, entraînement…) et `Premier duel : bouge / tire / touche` (1 ou 0).

## Les premiers duels d'un nouveau joueur

Ses premiers 1V1 se jouent tout de suite contre un bot facile, et ils sont courts. C'est un **escalier de 6 marches** : une de plus
à chaque duel gagné, une de moins à chaque duel perdu. En bas, 2 manches à gagner contre un bot lent, qui a moins de vie ; en haut,
un bot presque normal. Après la dernière marche (ou 20 duels), ce sont les duels normaux, premier à 5. Tout se règle dans `Config.DUEL.DEBUTS`.

- **La flèche** (`Boussole.client.luau`) montre où est l'adversaire quand il ne le voit pas ; aussi dans la grande arène, jusqu'à ses
  premières éliminations. Jamais vers un vrai joueur.
- **La visée** est plus aidée, seulement contre des bots, et de moins en moins.
- **Les conseils** commencent par l'essentiel (courir, regarder, tirer) ; au doigt, le bouton dont on parle s'allume.
- **Six cadeaux** (`Economie.DEBUTS`) : 200 Éclats, un coffre d'arène, un coffre de la forge, 400 Éclats, un coffre d'arène, un coffre du rituel,
  même en cas de défaite. L'écran de fin en montre trois à la fois.
- **Après le tout premier duel**, un écran court : les trois premiers cadeaux et le skin de demain en grand, DUEL SUIVANT, MENU, et rien d'autre. Le duel suivant part
  tout seul en 4 secondes, même si on tapote l'écran. L'écran complet (rang, pass, précision, forge) arrive au deuxième duel.
- **Après les suivants, jusqu'au cinquième** : 7 secondes (10 avec un coffre à ouvrir) ; toucher l'écran en redonne, 14 au plus.
- Rien ne part tout seul pour qui n'a ni couru ni tiré : il n'est peut-être plus là.

## Faire revenir les joueurs le lendemain

- **La forge** : dès la fin de son premier duel, elle prépare toute seule un skin gratuit, prêt le lendemain (jamais avant 6 heures). Tant qu'il
  n'est pas prêt, le joueur peut en choisir un autre parmi trois.
  Les suivants sont Épiques : 5 jours joués, puis 8, pas forcément à la suite. Jamais de Légendaire. S'il a déjà le skin, il reçoit des Éclats.
  Tout se règle dans `Economie.FORGE` ; le serveur vérifie tout (`Profil.luau`).
- **L'écran « Te revoilà »** (`Retour.client.luau`) s'ouvre une fois par jour dans le menu : le skin prêt, le cadeau du jour, et ce qui
  l'attend demain. Jamais le tout premier jour.
- **Le cadeau du jour** : sept cases, montrées en grand quand le joueur revient. Le deuxième jour donne un coffre prisme, le septième un coffre
  astral, tous deux entourés d'un contour qui brille (`UI.briller`) ; les autres jours, des Éclats. Rater un jour ne remet pas à zéro.
  Là où Roblox interdit les coffres payants (pays, âge), le joueur reçoit un coffre d'arène et un coffre du rituel, qu'il a le droit d'ouvrir.
  Tout se règle dans `Economie.CADEAUX`.
- **Les défis** des trois premiers jours sont faciles (`Economie.DEFIS_DEBUT`).
- **Ce qu'on mesure** (Custom events) : `Revient, jours après`, `Forge : toute seule`, `Forge : commande` (il a choisi), `Forge : récupéré`,
  et `Première visite : 2 duels finis` … `8 duels finis`. Le vrai chiffre est dans
  **Analyses > Rétention** : il faut attendre le lendemain pour connaître celui d'un jour donné.

### Le rappel sur le téléphone (facultatif, éteint)

Roblox peut envoyer une notification « ton skin est prêt » aux joueurs de 13 ans et plus qui l'ont acceptée. Le code est écrit
(`Rappels.luau`) mais **n'a jamais été essayé avec le vrai service de Roblox**. Pour l'allumer :

1. create.roblox.com > Hookshot > **Engagement > Notifications** : créer le texte « Ton skin est prêt ! Viens le chercher à la forge. »,
   puis copier son **Asset ID**.
2. create.roblox.com > **Open Cloud > API Keys** : créer une clé avec le droit d'écrire `user.user-notification` pour Hookshot.
   Cette clé est un secret : ne l'envoyer à personne, ne jamais la mettre dans le code.
3. Hookshot > **Secrets > Create Secret** : nom `API_KEY`, domaine `apis.roblox.com`, et la clé.
4. Studio > **File > Experience Settings > Security** : allumer « Allow HTTP Requests ».
5. Mettre l'Asset ID dans `Config.RAPPELS.MESSAGE`, puis republier.

Documentation : [Experience notifications](https://create.roblox.com/docs/en-us/production/promotion/experience-notifications).

## Jouer à 240 images par seconde

Roblox limite chaque joueur à 60 FPS par défaut, et un jeu n'a pas le droit de changer ce réglage à sa place. Dans le jeu
**Roblox** : Échap > **Paramètres** > **Fréquence d'images maximale** (*Maximum Frame Rate*) > **240**. Maj + F5 affiche les FPS.
HOOKSHOT se comporte pareil à 60, 144 et 240 : déplacements (`IMAGES=240 lune run tests/mouvement.luau …`), cadence et recul
(`tests/cadence.luau`, `tests/tir.luau`).

## Les sons

Les sons viennent de **Pro Sound Effects**, une bibliothèque professionnelle que Roblox offre gratuitement à
tous les jeux. **Il n'y a rien à importer** : le jeu les joue directement avec leur numéro.

- **armes** : AK-47 (Pulsar), calibre 12 (Éventail), Barrett .50 (Aiguille), souffle de lancement (Comète) ;
- **recharge** : chargeur, culasse, verrou, pompe, cartouche, roquette, au bon moment de l'animation ;
- **mouvement** : pas, sauts, dash, glissade, grappin, escalade, vent… courts et discrets ;
- **combat et interface** : touche, tir dans la tête, élimination, dégâts, compte à rebours, menus.

Trois règles pour que ça reste réaliste :

1. un son n'est presque **jamais accéléré ni ralenti** (`hauteurNaturelle` dans `src/shared/Sons.luau`) ;
2. **les armes dominent** : les pas et les sauts sont nettement moins forts que les tirs ;
3. les sons fréquents ont **plusieurs variantes**, jamais deux fois de suite la même.

### Changer un son

- **Le plus simple** : dans `Config.SONS.SEPARES`, écris le nom du son et le numéro Roblox du tien, par exemple
  `pulsar_tir = 1234567890`. Les noms sont dans `src/shared/SonsPro.luau`.
- Pour changer le choix de base : remplace les numéros dans `CHOIX` (`sons/choisir_sons.py`), puis lance
  `python sons/choisir_sons.py`. Il mesure chaque son et règle son départ, sa durée et son volume.

### Le secours

Si Roblox refuse un son, le jeu prend une autre variante, puis l'ancien fichier `sons/HookshotAudio.ogg`
(audio `123254778108223`, fait par `sons/generer_sons.py` avec des enregistrements CC0, voir `sons/sources/SOURCES.md`).
Pour revenir entièrement à cet ancien fichier : `Config.SONS.BIBLIOTHEQUE = false`.
Si aucun son ne se charge, le menu principal affiche un message.

## Les lumières

L'arène est de nuit : la lumière vient des **néons et projecteurs placés dans Blender** avec les
modèles (`a.lumiere(...)` dans `generer_modeles.py`) : chaque mur, pilier, bloc, rampe, caisse et
barrière a sa lueur, les plateformes hautes projettent un cercle de lumière au sol (avec ombres),
les trampolines, points de grappin, soins et apparitions brillent de leur couleur (131 lumières).
Elles sont dans le manifeste et recréées dans Roblox (PointLight / SpotLight), et elles éclairent
aussi les rendus Blender. En jeu, les trampolines s'illuminent quand on rebondit, les soins
s'éteignent quand ils sont ramassés, et l'arme a une petite lumière douce pour rester visible.
Le reste (ciel étoilé, brume, halo, couleurs) est réglé dans `src/server/Arene.luau`.

![Vue de joueur](blender/apercus/Arene_vue_joueur.png)

## Les armes détaillées et les skins

Le script `blender/generer_armes.py` modélise les 4 armes dans Blender, façon **futuriste réaliste /
cyberpunk** : boîtiers à pans coupés, **plaques de blindage vissées**, nervures, **câbles gainés** avec
connecteurs, **écrans de munitions** lumineux, culasses visibles, canons cannelés, dissipateurs à ailettes,
cellules d'énergie, modules laser, mires repliées, prises « neurales »… (19 000 à 25 000 triangles par arme,
découpées en plusieurs meshes pour respecter la limite de Roblox).

Chaque arme a **32 skins**, peints en procédural puis **cuits en textures PBR** (couleur, métal, rugosité,
relief), avec leurs **sculptures 3D** (`blender/ornements.py`) : cornes, crânes, cristaux, fleurs, engrenages…

| Rareté     | Skins                                                  |
| ---------- | ------------------------------------------------------ |
| Commun     | Usine, Tempête de sable, Tigre des forêts              |
| Rare       | Fibre de carbone, Fuite toxique, Mur de rue            |
| Épique     | Néon digital, Givre éternel, Circuit vivant            |
| Légendaire | Or royal, Fleur de cerisier, Machine à vapeur          |
| Mythique   | Dragon, Cosmos, Abysses, Candy Pop, Pixel Arcade       |
| Ultime     | Infernal Wrath, Céleste, Frostbite, Cyber Core, Abyss Galaxy, Golden Sun, Toxic Mutation, Steampunk, Stormbreaker, Jade Serpent, Phantom Reaper, Shogun, Phoenix, Géode, Fenrir |

![Les sculptures](blender/apercus/Planche_reliefs.jpg)

Dans le jeu : **ARSENAL** (touche **K**) → choisis l'arme, clique sur un skin pour le voir tourner en 3D,
puis achète-le ou équipe-le. Tout le monde voit ton skin.

Chaque skin a aussi son **aura** autour de l'arme (`src/client/Auras.luau`) ; on peut la couper dans les réglages.

### Des effets de tir pour chaque skin

Le skin change tout ce qu'on voit quand on tire : l'éclair au canon, la balle, l'impact, l'explosion de la
Comète, le mouvement de l'arme, ses lumières et la hauteur du son. Les autres joueurs voient aussi tes effets.

| Skin             | Tir                                                      | Impact                          | Explosion de la Comète                 |
| ---------------- | -------------------------------------------------------- | ------------------------------- | -------------------------------------- |
| Usine            | étoile et onde de plasma cyan                            | anneau cyan                     | onde de choc                           |
| Fibre de carbone | jets de gaz, étincelles, douilles brûlantes              | gerbe d'étincelles              | pluie d'éclats brûlants                |
| Néon digital     | carrés et pixels saccadés, rayons décalés cyan / magenta | cubes qui sautent               | nuage de pixels                        |
| Or royal         | étoile à 8 branches, paillettes                          | étoile et éclats d'or           | anneaux et pluie d'or                  |
| Dragon           | gueule de feu, flammes enroulées autour de la balle      | trois griffures brûlantes       | tornade de feu                         |
| Infernal Wrath   | cercle rituel qui tourne au canon, éclair rouge          | sceau qui brûle sur le mur      | grand pentagramme et 5 piliers de feu  |
| Frostbite        | flocon géant devant le canon                             | stalagmites de glace            | cercle de pics et flocon au sol        |
| Cyber Core       | hexagones holographiques                                 | bouclier de tuiles              | hexagones empilés                      |
| Abyss Galaxy     | petite galaxie qui tourne                                | planète et ses anneaux          | grande galaxie                         |
| Golden Sun       | rayons de soleil                                         | soleil gravé                    | un astre se lève                       |
| Toxic Mutation   | bulbes visqueux                                          | flaque et tentacules            | tentacules et bulles géantes           |
| Steampunk        | deux engrenages emboîtés, vapeur                         | rouages et boulons              | grande horloge et jets de vapeur       |
| Stormbreaker     | arcs électriques                                         | éclairs sur le mur              | la foudre tombe du ciel                |
| Candy Pop        | sucette et bonbons                                       | taches de glaçage               | pluie de bonbons, anneaux arc-en-ciel  |
| Jade Serpent     | serpent de lumière                                       | serpent et crocs d'or           | deux serpents géants                   |
| Phantom Reaper   | coup de faux                                             | croix de faux, une âme s'envole | trois faux et des âmes                 |
| Shogun           | deux coups de sabre                                      | croix de sabres et fleur        | trois sabres, une fleur géante         |
| Phoenix          | deux ailes de feu                                        | ailes et flammes                | le phénix s'élève                      |
| Géode            | couronne de cristaux                                     | le mur se fend d'or             | améthystes géantes                     |
| Pixel Arcade     | cubes de couleur                                         | un cœur en gros pixels          | explosion en damier                    |
| Fenrir           | trois griffures                                          | griffures et givre              | cercle de runes                        |

Les quinze derniers sont dans `src/client/StylesCollection.luau`. Les 11 autres skins ont aussi leurs effets (`src/client/StylesPlus.luau`). Le reste est dans `src/client/EffetsSkins.luau`.

### Les animations de recharge

Chaque arme a sa vraie recharge à la première personne (`src/client/AnimationsArmes.luau`, décrite avec des clés) :

- **Pulsar** : la main retire le chargeur, en remet un, puis tire le levier ;
- **Éventail** : trois cartouches glissées une par une, puis un coup de pompe ;
- **Comète** : une nouvelle roquette poussée dans le tube, puis un quart de tour pour la verrouiller ;
- **Aiguille** : chargeur changé, puis verrou manœuvré de la main droite.

La pompe, le verrou et la culasse bougent aussi **après chaque tir**. Chaque skin ajoute sa touche : le chargeur
d'Infernal Wrath sort d'un cercle rituel, le Néon se forme en pixels, l'arme en Or fait un tour sur elle-même…

Pour voir bouger les chargeurs, il faut la **deuxième version** de `HookshotArmes.glb` (chargeur, pompe, culasse et
ogive séparés). Avec la première, tout marche, mais la main apporte une cellule à la place.

### Importer les armes dans Studio (une seule fois)

1. Onglet **Accueil** : **Importer 3D** → choisis `blender/export/HookshotArmes.glb` → **Importer**
   (garde les réglages par défaut).
2. C'est tout : le modèle **`HookshotArmes`** apparaît dans Workspace, le jeu le trouve tout seul
   et le range dans ReplicatedStorage. Appuie sur **Play**.
3. Pour qu'il reste même si tu rouvres un nouveau fichier du jeu : clic droit sur `HookshotArmes` →
   **Enregistrer sur Roblox**, puis mets l'ID dans `Config.ARMES_3D.ID_MODELE`
   (ou dans l'attribut **`IdArmes`** de ReplicatedStorage).

> ✅ L'ID `73733176316301` (deuxième version, pièces mobiles séparées) est dans `Config.luau`. Le jeu charge les armes tout seul,
> à condition d'être ouvert avec le **compte Roblox qui possède ce modèle**.
> Pareil pour les skins et les décors. Avec un autre compte, on ne voit que les formes simples, et le menu écrit en jaune
> quel compte il faut (`src/server/Modeles.luau`).

Le menu principal n'affiche un message sur les armes que s'il y a un problème. Le jeu retrouve
les pièces par leur nom : peu importe le nom du modèle importé ou le dossier où il est rangé.
Si l'ID est refusé, tu peux aussi poser le modèle dans Workspace depuis la **Boîte à outils** (Inventaire > Mes modèles).

Tant que ce n'est pas fait, les armes sont des formes simples aux couleurs du skin choisi.

### Importer les nouveaux skins (une seule fois)

Même méthode que pour les armes, avec six fichiers de plus :

| Fichier                            | Contenu                                                        | Où mettre l'ID       |
| ---------------------------------- | -------------------------------------------------------------- | -------------------- |
| `blender/export/HookshotSkins2.glb` | nouveaux skins (1re partie)                                    | `ID_SKINS[2]`        |
| `blender/export/HookshotSkins3.glb` | nouveaux skins (2e partie)                                     | `ID_SKINS[3]`        |
| `blender/export/HookshotSkins4.glb` | sculptures de Carbone, Néon, Or et Dragon                      | `ID_SKINS[4]`        |
| `blender/export/HookshotSkins5.glb` | **Infernal Wrath** et les lunettes en rectangle                | `ID_SKINS[5]`        |
| `blender/export/HookshotSkins6.glb` | Frostbite, Cyber Core, Abyss Galaxy, Golden Sun, Toxic Mutation | `ID_SKINS[6]`        |
| `blender/export/HookshotSkins7.glb` | Steampunk, Stormbreaker, Candy Pop, Jade Serpent, Phantom Reaper | `ID_SKINS[7]`        |
| `blender/export/HookshotSkins8.glb` | Shogun, Phoenix, Géode, Pixel Arcade, Fenrir                    | `ID_SKINS[8]`        |

**Importer 3D** → clic droit sur le modèle → **Enregistrer sur Roblox** → copie l'ID dans
`Config.ARMES_3D.ID_SKINS` (ou dans les attributs `IdSkins2` à `IdSkins8` de ReplicatedStorage).

> ✅ **Déjà fait** : `76772061929357`, `89293941951365`, `125704890052906`, `78193664100579`,
> `130301752526858` et `107990179184664` sont dans `Config.luau`.

### Infernal Wrath

![Infernal Wrath](blender/apercus/Planche_Infernal.jpg)

Il remplace l'ancien Démoniaque (ceux qui l'avaient le reçoivent à la place). Tout est dans `blender/infernal.py` :

- **sculpté** : crâne cornu, plaques d'obsidienne superposées bordées d'acier, pointes gothiques, cage thoracique
  autour du chargeur, griffes sur la poignée, couronne de crocs au canon ;
- **lumineux** (pièces `OrneLum_…`, en néon) : lave sous les plaques, fissures, symboles, yeux et gueule ;
- **aura** : quelques braises et une lueur rouge (`RECETTES.Infernal` dans `Auras.luau`). Elle se coupe dans
  RÉGLAGES > *Auras autour des armes*, et s'allège avec *Effets réduits*.

Les sculptures sont posées sur l'arme d'origine, qui n'est pas modifiée : mêmes dégâts, même visée, même recharge.
`HookshotSkins5.glb` contient aussi les **lunettes en rectangle** du Pulsar et de l'Éventail, pour tous les skins
(`lunettes_larges` dans `ornements.py`). Sans ce fichier, le jeu garde les anciennes.

Moins de 16 000 triangles par arme pour le skin, avec une seule texture de 512 pixels pour les sculptures.

### La collection : dix skins sculptés

![La collection](blender/apercus/Planche_Collection.jpg)

Tout est dans `blender/collection.py`. Une fonction commune (`habiller`) pose les pièces au bon endroit sur chaque
arme, et chaque skin décide de ses formes :

| Skin           | Sculpture centrale                         | Autour                                              |
| -------------- | ------------------------------------------ | --------------------------------------------------- |
| Frostbite      | étoile de givre et cœur de glace           | cristaux transparents, neige, stalactites           |
| Cyber Core     | réacteur holographique sous verre          | blindage, circuits et puces en relief               |
| Abyss Galaxy   | planète et anneaux flottants               | constellations, éclats qui flottent                 |
| Golden Sun     | masque du soleil                           | plaques d'ivoire, rayons d'or                       |
| Toxic Mutation | œil mutant et tentacules                   | bulbes d'acide, chair, coulures                     |
| Steampunk      | hibou mécanique aux yeux de verre          | engrenages, tuyaux, cheminées                       |
| Stormbreaker   | éclair géant sur une bobine                | électrodes, plaques en éclair                       |
| Candy Pop      | sucette et ourson                          | donuts, vermicelles, glaçage qui coule              |
| Jade Serpent   | cobra au capuchon ouvert                   | son corps s'enroule le long du canon                |
| Phantom Reaper | faucheur sous sa capuche, avec sa faux     | chaînes, lunes, voile de fantôme transparent        |

![Les cinq derniers](blender/apercus/Planche_Collection2.jpg)

| Skin (`blender/collection2.py`) | Sculpture centrale               | Autour                                       |
| -------------- | ------------------------------------------ | --------------------------------------------------- |
| Shogun         | masque de démon et sa barbe blanche        | laque rouge, fleurs de cerisier, sabres             |
| Phoenix        | oiseau de feu aux ailes ouvertes           | plumes et flammes en or                             |
| Géode          | roche ouverte pleine d'améthystes          | veines d'or, cristaux                               |
| Pixel Arcade   | fantôme couronné sur l'écran d'une borne   | cœurs, pièces et cubes                              |
| Fenrir         | loup sur un bouclier rond                  | bois, fer forgé, runes gelées, chaîne brisée        |

Trois sortes de pièces : `Orne_…` (plein, texturé), `OrneLum_…` (néon) et `OrneVerre_…` (verre transparent, couleur
`verre` du skin). Leurs auras sont volontairement légères et se coupent dans les réglages.

Pour refaire un skin sans tout recuire (moins de 3 minutes par arme) :

```bash
cd blender
python generer_armes.py -- --ornements=Pulsar:Frostbite                                     # la forme seule
python generer_armes.py -- --paquet=6 --arme=Pulsar --skin=Frostbite --cuire-seulement      # la peinture
python generer_armes.py -- --paquet=6 --arme=Pulsar --cuire-ornements=Frostbite             # la sculpture
python generer_armes.py -- --exporter-paquets --numeros=6                                   # le fichier .glb
```

Pour modifier une arme ou un skin, change le script puis relance-le (environ 30 minutes, les textures
sont cuites par Cycles) :

```bash
blender --background --python blender/generer_armes.py
```

(`-- --modeles-seuls` pour ne refaire que les formes, avec des rendus rapides.)

## Les modèles Blender

Le script `blender/generer_modeles.py` fabrique le reste avec du code Blender :

- la **roquette** et les **bras** vus à la première personne ;
- les **modules de l'arène** : dalle, mur de course, pilier, bloc, rampe, plateforme, caisse, barrière ;
- les **objets de jeu** : trampoline, point de grappin, soin (croix + socle), zone d'apparition ;
- la **disposition complète de l'arène** (189 éléments) et ses **131 lumières**.

![Une arme](blender/apercus/armes/Detail_Pulsar_Infernal.png)

Il exporte :

| Fichier                                  | Contenu                                                      |
| ---------------------------------------- | ------------------------------------------------------------ |
| `blender/export/HookshotModeles.fbx`     | les 43 meshes, à importer dans Roblox Studio                 |
| `blender/export/HookshotModeles.obj`     | les mêmes meshes au format OBJ (si le FBX pose problème)      |
| `blender/export/HookshotModeles.blend`   | la scène Blender : le catalogue des modèles et l'arène montée |
| `src/shared/Modeles3D.luau`              | le « manifeste » lu par le jeu (tailles, couleurs, lumières, arène…) |
| `blender/apercus/*.png`                  | un rendu de chaque modèle et de l'arène                      |

Pour **modifier un modèle ou l'arène**, change le script puis relance-le :

```bash
blender --background --python blender/generer_modeles.py
```

(ajoute `-- --sans-rendu` à la fin pour ne pas refaire les images, c'est beaucoup plus rapide,
ou `-- --arene-seule` pour ne refaire que les deux vues de l'arène).
Ensuite réimporte le FBX dans Studio (voir plus bas).

## Ouvrir le jeu dans Roblox Studio

### Option 1 : le fichier tout prêt

1. Ouvre `Hookshot.rbxlx` dans [Roblox Studio](https://create.roblox.com/).
2. Clique sur **Play** ▶️, puis sur **JOUER**. Le jeu marche tout de suite : tant que le FBX
   n'est pas importé, les modèles sont construits avec des formes simples aux **mêmes dimensions**
   que dans Blender (et tant que l'audio n'est pas importé, avec les sons de secours).

### Option 2 : avec Rojo

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans le dossier `fps-velocite` : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/Hookshot.rbxlx`.

## Importer les modèles Blender dans Studio (une seule fois)

1. Dans Studio, onglet **Accueil** (ou **Avatar**) : **Importer 3D** (*Import 3D*).
2. Choisis `blender/export/HookshotModeles.fbx` et garde les réglages par défaut
   (ne coche pas d'option qui **fusionne** les meshes : il faut garder les 43 pièces séparées).
3. Le modèle importé apparaît dans **Workspace**. Renomme-le **`ModelesBlender`**
   et glisse-le dans **ReplicatedStorage** (s'il reste dans Workspace, le jeu l'y range tout seul).
4. **Play** : l'arène, les bras et les objets utilisent maintenant les vrais meshes Blender
   (les armes, elles, viennent de `HookshotArmes.glb` : voir plus haut).

Bon à savoir :

- Les **collisions** restent les formes simples (invisibles) : les mouvements marchent pareil avec ou sans meshes.
- Si un mesh a été tourné pendant l'import, le jeu l'écrit dans la fenêtre **Output**
  et utilise la forme simple à la place pour cette pièce.
- Les couleurs et les matériaux (néon, métal…) viennent du manifeste : pas besoin de textures.

## Publier le jeu

1. **File > Publish to Roblox**.
2. **Game Settings > Avatar** : choisis **R15** (le personnage tient l'arme avec l'animation d'outil).
3. **Game Settings > Places** : 8 à 10 joueurs maximum (il y a 8 zones d'apparition).

L'icône, l'image, les images des 8 produits Robux et la description (anglais et français) sont dans `publication/`. L'icône et l'image sont faites avec les
modèles du jeu : `blender/affiche/faire.sh` les refait.

### Les photos des maps

Les menus montrent une vraie photo de chaque map. Elles sont sur deux images, dans `publication/photos_maps/`, à envoyer une fois sur Roblox :

1. Dans Studio, **Window > Asset Manager**, bouton d'import, choisir les deux images.
2. Clic droit sur chacune > **Copy Asset ID**, et coller les numéros dans `Config.PHOTOS_CARTES` (l'ID d'un « Decal » marche aussi).

Sans ID, ou tant que Roblox n'a pas accepté l'image, le menu montre le plan dessiné de la map.

## Où modifier quoi

| Je veux changer…                                       | Fichier                               |
| ------------------------------------------------------ | ------------------------------------- |
| Vitesses, glissade, course murale, dash, grappin, FOV  | `src/shared/Config.luau` (MOUVEMENT)  |
| Durée de la partie, score à atteindre, vie, soins      | `src/shared/Config.luau` (PARTIE)     |
| L'ID du fichier audio, les réglages par défaut         | `src/shared/Config.luau` (SONS, REGLAGES) |
| Les sons                                               | `sons/generer_sons.py`                |
| Les lumières de l'arène                                | `blender/generer_modeles.py`          |
| Ciel, brume, halo, couleurs d'une carte                | `src/server/Cartes/<carte>.luau`      |
| Les armes (dégâts, cadence, chargeur, dispersion…)     | `src/shared/Armes.luau`               |
| Les modèles 3D et la disposition de l'arène            | `blender/generer_modeles.py`          |
| Le comportement du mouvement                           | `src/client/Mouvement.client.luau`    |
| Les menus                                              | `src/client/Menu.client.luau` et `src/client/Pages/` |
| L'affichage en jeu (vie, viseur, scores…) / la fin     | `src/client/HUD.client.luau` / `Bilan.client.luau` |
| Prix, gains, chances des coffres, défis                | `src/shared/Economie.luau`            |
| Les ventes en Robux                                    | `src/shared/Config.luau` (ROBUX)      |
| Les bots (nombre, précision, dégâts)                   | `src/shared/Config.luau` (BOTS)       |
| Une carte                                              | `src/server/Cartes/`                  |

## Organisation du code

```
fps-velocite/
├── blender/
│   ├── generer_armes.py        les 4 armes détaillées + les skins (textures cuites) → .glb
│   ├── skins_plus.py           les 11 nouveaux skins
│   ├── ornements.py            les sculptures 3D de chaque skin
│   ├── infernal.py             le skin Infernal Wrath
│   ├── collection.py           les dix skins de la collection (Frostbite… Phantom Reaper)
│   ├── collection2.py          Shogun, Phoenix, Géode, Pixel Arcade, Fenrir
│   ├── generer_decors.py       les décors 3D des cartes (textures cuites) → HookshotDecors.glb et HookshotDecors2.glb
│   ├── decors_*.py             les modèles de chaque carte, et decors_outils.py (les formes de base)
│   ├── generer_modeles.py      roquette, bras, arène et objets → FBX
│   ├── export/                 HookshotArmes.glb, HookshotSkins2 à 8.glb, HookshotDecors.glb et 2, FBX, OBJ, .blend, textures des skins
│   └── apercus/                rendus des modèles (armes/ : chaque arme dans chaque skin)
├── sons/
│   ├── sources/                vrais enregistrements CC0 (voir SOURCES.md)
│   ├── generer_sons.py         les découpe, les superpose et les mixe
│   ├── HookshotAudio.ogg       le fichier unique à importer dans Roblox
│   └── separes/                chaque son à part
└── src/
    ├── premier/  (ReplicatedFirst > Premier)
    │   └── Chargement.client.luau  l'écran de chargement : prépare tout avant le menu
    ├── shared/   (ReplicatedStorage > Shared)
    │   ├── Config.luau          réglages
    │   ├── Anglais.luau         le dictionnaire français → anglais
    │   ├── Espagnol.luau        le dictionnaire français → espagnol
    │   ├── Portugais.luau       le dictionnaire français → portugais du Brésil
    │   ├── Armes.luau           les 4 armes
    │   ├── Modeles3D.luau       manifeste généré par Blender (ne pas modifier à la main)
    │   ├── Armes3D.luau         manifeste des armes détaillées et des skins (généré)
    │   ├── Ornements3D.luau     manifeste des sculptures (généré)
    │   ├── Folies.luau          les règles de la Folie du jour
    │   ├── Modes.luau           les modes de jeu et leurs règles
    │   ├── Style.luau           les enchaînements de mouvements
    │   ├── ArenesDuel.luau      le nom et les couleurs des arènes de duel
    │   ├── PhotosCartes.luau    où est la photo de chaque map, sur les deux grandes images
    │   ├── Rangs.luau           les rangs et les trophées
    │   ├── Titres.luau             les titres à gagner et à porter
    │   ├── Saisons.luau         les saisons : dates, cadeaux, ce qu'on garde
    │   ├── Parcours.luau        les parcours d'entraînement : temps et médailles
    │   ├── Economie.luau        prix, raretés, coffres, sélection et défis du jour, niveaux
    │   ├── VentesRobux.luau     ce qui se vend en Robux, et à qui
    │   ├── Combattants.luau     joueurs et bots vus de la même façon
    │   ├── Assembleur.luau      construit un modèle (meshes Blender ou formes simples) + ses lumières
    │   ├── Sons.luau            joue les sons (variantes du fichier unique), boucles
    │   ├── SonsAtlas.luau       position de chaque son dans le fichier (généré)
    │   └── Reseau.luau          les RemoteEvents
    ├── server/   (ServerScriptService > Serveur)
    │   ├── Main.server.luau     démarre tout
    │   ├── Amis.luau            le bonus d'Éclats quand un ami est sur le serveur (`Economie.BONUS_AMIS`)
    │   ├── Arene.luau           charge une carte et son éclairage
    │   ├── Cartes/              les 6 cartes, et Kit.luau (les briques communes)
    │   ├── PhotosCartes.luau    trouve l'adresse des photos des maps
    │   ├── Decors.luau          range les décors 3D importés et les pose sur les cartes
    │   ├── Bots.luau            les bots : mouvement, combat
    │   ├── NavBots.luau         les chemins des bots (courir, sauter, longer un mur, grappin)
    │   ├── Duels.luau           les duels : recherche, invitations, manches, trophées
    │   ├── Rencontres.luau      cherche des adversaires sur tous les serveurs du jeu
    │   ├── Signaux.luau         montrer un ennemi à son équipe
    │   ├── Classement.luau      le classement mondial des trophées
    │   ├── ChantierDuel.luau    les outils pour construire une arène de duel
    │   ├── CartesDuel/          les 12 arènes de duel
    │   ├── Surtension.luau      le noyau : qui le porte, les points
    │   ├── Entrainement.luau    construit les parcours et vérifie les temps
    │   ├── Combat.luau          tirs vérifiés (anti-triche), roquettes, dégâts, sons des mouvements
    │   ├── Mesures.luau         les étapes d'un nouveau joueur, envoyées aux Analyses
    │   ├── Profil.luau          Éclats, objets, coffres, défis, statistiques (vérifiés, sauvegardés)
    │   ├── Rappels.luau         la notification « ton skin est prêt » (éteinte tant qu'elle n'est pas réglée)
    │   ├── Codes.luau           les codes cadeaux à taper dans la boutique (la liste est là, une ligne par code)
    │   ├── RecordsMonde.luau    le record du monde de chaque parcours et du stand de tir
    │   ├── Modeles.luau         télécharge les modèles 3D, et dit pourquoi si Roblox refuse
    │   ├── Ventes.luau          les achats en Robux : reçus, livraison, joueurs qui y ont droit
    │   └── Partie.luau          menu → arène, compte à rebours, score, séries, vie, soins, vote
    ├── client/   (StarterPlayerScripts > Client)
    │   ├── Mouvement.client.luau    tout le mouvement, la caméra et ses sons
    │   ├── Armes.client.luau        tir, visée, rechargement, arme à l'écran
    │   ├── Menu.client.luau         le menu, avec ses pages dans Pages/
    │   ├── HUD.client.luau          l'affichage pendant la partie
    │   ├── Bilan.client.luau        résultats, classement et vote
    │   ├── Entrainement.client.luau le tutoriel et le chronomètre
    │   ├── Retour.client.luau   l'écran du retour et de la forge (ForgeLocal.luau : où elle en est)
    │   ├── Stand.client.luau    le stand de tir : cibles, score, précision
    │   ├── Signaux.client.luau  2V2 : montrer un ennemi à son coéquipier
    │   ├── Nouveautes.luau         bandeau des bonnes nouvelles (niveau, défi, titre) hors de la grande arène
    │   ├── Survol.luau             la caméra au-dessus de l'arène, avant un duel
    │   ├── Duel.client.luau        le duel à l'écran : présentation, score, résultat, invitations
    │   ├── Saison.client.luau      l'écran de fin de saison
    │   ├── ActionFinale.luau       fin de duel : la dernière élimination revue au ralenti
    │   ├── DuelLocal.luau          lancer une recherche, défier un ami
    │   ├── RangUI.luau             les blasons des rangs
    │   ├── Mondes.client.luau      range les arènes où l'on n'est pas
    │   ├── Surtension.client.luau   le noyau à l'écran
    │   ├── Tactile.client.luau      les boutons du téléphone
    │   ├── Entrees.luau             le nom des touches (clavier, manette ou tactile)
    │   ├── Qualite.client.luau      baisse la qualité d'un cran si le jeu rame
    │   ├── Icones.luau              toutes les icônes, dessinées par le code
    │   ├── ScenesObjets.luau        les vignettes 3D des effets, traînées et cordes
    │   ├── UI.luau                  boutons, panneaux et couleurs communs
    │   ├── Vitrine.luau             la scène 3D de l'arsenal et des coffres
    │   ├── Auras.luau               l'aura de chaque skin
    │   ├── Eliminations.luau        les effets d'élimination
    │   ├── Papillon.luau            la forme des ailes de papillon (traînée, élimination, images)
    │   ├── Decor.client.luau        le décor animé des cartes, les soins
    │   ├── Langue.luau              affiche le jeu dans la langue du joueur (lancé par Traduction.client.luau)
    │   ├── Reglages.luau            réglages du joueur
    │   ├── Degager.luau             la caméra s'écarte du décor quand on est collé à un mur (Reliefs.luau : où il dépasse,
    │   │                            calculé par blender/reliefs.py ; à refaire si un décor ou une carte change)
    │   ├── Ambiance.client.luau     pluie, neige, brume, poussière, ronds sous les pieds
    │   ├── Eclairage.luau           luminosité, halo, lumière du studio
    │   ├── Traces.luau              traces de balles sur les murs
    │   ├── Regarder.client.luau     regarder le duel d'un autre joueur
    │   ├── Scores.luau              portraits et tableau des scores
    │   ├── ViseeAir.luau            aide à la visée en l'air
    │   ├── TirAuto.luau             tir automatique au doigt (téléphone)
    │   ├── Boussole.client.luau     la flèche vers l'adversaire, pour les débutants
    │   ├── Conseils.luau            un conseil par manche pendant les trois premiers duels
    │   ├── Invitation.luau          inviter un ami (la fenêtre de Roblox)
    │   ├── Adversaires.client.luau  contour et barre de vie des adversaires
    │   ├── Effets.client.luau       effets et sons 3D des autres joueurs, soins animés
    │   ├── AnimationsArmes.luau     recharges, pompe, verrou et culasse
    │   ├── EffetsSkins.luau         effets de tir de chaque skin (éclair, balle, impact, explosion, lumières)
    │   ├── EffetsVisuels.luau       corde de grappin des autres joueurs
    │   └── Etat.luau                état partagé entre les scripts du joueur
    └── personnage/Health.server.luau  désactive la régénération par défaut de Roblox
```

## Les tests (sans Roblox)

Le dossier `tests/` contient un faux Roblox qui fait tourner les vrais scripts du jeu, avec [Lune](https://github.com/lune-org/lune) :

```bash
lune run tests/partie_complete.luau build/Hookshot.rbxlx
lune run tests/effets_skins.luau build/Hookshot.rbxlx     # tous les effets de tir et les auras
```

| Test                      | Ce qu'il vérifie                                                                 |
| ------------------------- | -------------------------------------------------------------------------------- |
| `partie_complete.luau`    | une session entière : menus, achats, coffres, combat, bots, mort, fin, vote       |
| `tir.luau`                | le recul revient, la visée ne se décale pas, les balles touchent                  |
| `visee_air.luau`          | la visée tient en l'air, assistances et dégâts comptés                            |
| `rendu_skin.py`           | dessine un skin à partir des fichiers `.glb` exportés                             |
| `economie.luau`           | chances des coffres, garantie, triche, sauvegarde                                 |
| `modeles_refuses.luau`    | modèles 3D refusés (mauvais compte) ou ratés de Roblox : nouveaux essais, message   |
| `anglais.luau`            | les quatre langues : celle du joueur, le choix dans les réglages, les textes oubliés |
| `chargement.luau`         | écran de chargement : tout est préparé, connexion lente, téléphone, duel qui commence |
| `achats.luau`             | ventes en Robux : reçus en double, pannes, bons, joueurs protégés                  |
| `rencontres.luau`         | deux serveurs à la fois : leurs joueurs se trouvent et jouent ensemble            |
| `mouvement.luau`          | course, sauts, glissade, dash, grappins enchaînés, murs, jeu au hasard             |
| `cartes.luau`, `bots.luau` | apparitions, soins, blocs qui flottent ; bots qui se déplacent partout             |
| `duels.luau`              | un duel entier : manches, mort subite, trophées, abandon, défi entre amis, 2V2    |
| `stand.luau`              | le stand de tir : cibles, score, médaille, scores inventés refusés                |
| `triche.luau`            | un tricheur envoie n'importe quoi au serveur : aucun dégât, aucun gain, pas de plantage |
| `saisons.luau`           | fin de saison : cadeau unique, moitié des trophées, vieille sauvegarde, absence, mois qui change en plein jeu |
| `arme_imposee.luau`       | duel à arme imposée ou surprise : menu, triche refusée, bots, défi, retour à son arme |
| `classement.luau`         | le classement mondial : lecture, tri, envoi des trophées                          |
| `arenes_duel.luau`        | arènes équitables, départs cachés, trampolines dégagés                            |
| `solides.py`              | compare ce qui arrête les balles et ce qu'on voit (des milliers de rayons, avec bpy) |
| `bots_duel.luau`          | des bots se battent dans une arène : ils se trouvent et finissent les manches     |
| `surtension.luau`         | le mode Surtension : prise, points selon la vitesse, victoire                     |
| `entrainement.luau`, `parcours.luau` | le tutoriel, le chronomètre et un parcours couru en entier             |
| `proprietaire.luau`       | le propriétaire du jeu a tout débloqué, les autres non, et sa sauvegarde n'est pas modifiée |
| `conseils.luau`           | les conseils des trois premiers duels : seulement les gestes jamais faits |
| `debutants.luau`          | les premiers duels : la flèche, l'escalier de difficulté, les cadeaux, le duel suivant |
| `pass.luau`               | le pass, le changement de saison, les packs, l'essai VIP, le parrainage : rien donné deux fois |
| `pass_ecrans.luau`        | le pass et les packs à l'écran, avec ou sans numéros de vente (`SANSID=1`)             |
| `toits_doigt.luau`        | au doigt : le grappin pose debout sur le toit montré, on grimpe les murs ; rien ne change au clavier |
| `degager.luau`            | collé à un mur, la caméra s'écarte du décor qui dépasse (jamais à travers un mur)   |
| `depart_bots.luau`        | les bots partent au signal, même si Roblox tarde à dire qu'ils touchent le sol      |
| `ambiance.luau`           | pluie, traces de balles, mode téléphone, et la lumière jamais plus forte sur ordinateur    |
| `regarder.luau`           | regarder le duel d'un autre, et les défis qui attendent leur tour                         |
| `photos_cartes.luau`      | les photos des maps dans les menus, et le plan dessiné tant qu'elles ne sont pas là |
| `retour.luau`             | la forge, les sept cadeaux, l'écran du lendemain, les jours ratés, le skin préparé sans rien choisir, et quitter un duel fini sans revoir l'arène vide |
| `changer_tirer.luau`      | tirer juste après avoir changé d'arme, et jamais deux fois la même arme à l'écran |
| `invitations.luau`        | inviter un ami, son arrivée, et les étapes d'un nouveau joueur envoyées aux Analyses |
| `tir_auto.luau`           | le tir automatique au doigt, avec un pouce qui tremble : temps avant le tir, touches par seconde |
| `tactile.luau`            | tous les boutons du téléphone, tir automatique, double appui, boutons déplacés    |
| `qualite.luau`            | ce qui s'éteint à chaque qualité, et la baisse automatique (`TACTILE=1`)          |
| `cosmetiques.luau`        | joue chaque élimination, traînée et corde                                         |
| `performances.luau`       | nombre d'objets par carte et travail à chaque image                               |
| `manette.luau`                 | la manette : stick, aide à la visée au sol, vibrations                        |
| `folie.luau`             | la Folie du jour : chaque règle, le bonus une fois par jour, aucun trophée en jeu |
| `coupe.luau`             | les trois tours de la Coupe, la récompense, la défaite, l'abandon |
| `styles_bots.luau`       | chaque style de bot joue vraiment différemment (distance, sauts, armes) |
| `titres.luau`            | gagner, porter et enlever un titre ; annonce en fin de duel ; sauvegarde |
| `survol.luau`            | la caméra au-dessus de l'arène pendant la présentation, puis le retour sans toucher à la visée |
| `ecrans.js`, `rendu_scene.py` | dessinent les écrans et les scènes 3D de la partie simulée                    |

Ils ne remplacent pas un essai dans Roblox : la physique, les lumières et le réseau y sont imités.

## Idées pour la suite

- Mode **par équipes** et mode **capture de drapeau** (parfait pour le mouvement).
- **Classement mondial** des temps sur les parcours.
