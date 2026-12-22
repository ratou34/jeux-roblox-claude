# ⚡ VÉLOCITÉ (nom provisoire)

Un **FPS Roblox basé sur le mouvement** : glissades, courses sur les murs, double saut, dash,
grappin, escalade, frappe au sol, bunny hop et rocket jump, dans une arène néon où celui qui
bouge le mieux gagne.

- **Tous les modèles 3D et toutes les lumières de l'arène sont faits dans Blender**, par un script
  Python (`blender/generer_modeles.py`).
- **Tous les sons sont fabriqués par un script** (`sons/generer_sons.py`) : 37 bruitages futuristes
  (64 variantes), rien d'enregistré, rangés dans **un seul fichier** à importer. Pas de musique :
  on entend mieux les ennemis arriver.
- Menu principal, réglages (sensibilité, champ de vision, volume des effets…), compte à rebours, séries
  d'éliminations, podium.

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
| R                      | recharger                                                               |
| H                      | afficher / cacher l'aide                                                |
| P                      | réglages (aussi dans le menu)                                           |
| K                      | **skins d'armes** (aussi dans le menu)                                  |

Manette : A saut, B glissade, X dash, Y grappin, L3 sprint, gâchettes tir / visée, R1/L1 armes,
croix gauche recharge, Start réglages. Sur mobile, boutons Glisse / Dash / Grappin / Tir à l'écran.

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
- **Rocket jump** : tire une roquette de la Comète à tes pieds en sautant (ça ne coûte qu'un peu de vie).
- **Trampolines** (ronds verts) : ils t'envoient vers la tour centrale, les plateformes hautes ou le centre.

## Les armes

| Arme           | Type                         | Particularité                                      |
| -------------- | ---------------------------- | -------------------------------------------------- |
| 1. **Pulsar**   | fusil automatique            | précis, 30 balles                                  |
| 2. **Éventail** | fusil à pompe                | 9 plombs, dévastateur de près                      |
| 3. **Comète**   | lance-roquettes              | explosion, souffle qui projette (rocket jump !)    |
| 4. **Aiguille** | fusil de précision (railgun) | 80 dégâts, tir dans la tête = élimination          |

## La partie

- Le jeu commence sur le **menu principal** (JOUER · RÉGLAGES · COMMENT JOUER), la caméra
  tourne autour de l'arène.
- **Chacun pour soi** : le premier à **25 éliminations** gagne (ou le meilleur au bout de 8 minutes).
- Chaque partie commence par un **compte à rebours** (3, 2, 1, GO !) : on peut déjà bouger.
- **Séries** : double / triple élimination, « inarrêtable » à 5 éliminations sans mourir…
- Podium à la fin, puis une nouvelle partie démarre automatiquement.
- Réapparition en 3 s, loin des autres joueurs, avec 2 s de protection.
- La vie remonte toute seule après 5 s sans dégâts ; les **croix vertes** soignent de 50.
- Tomber dans une **fosse** élimine (et compte pour le dernier joueur qui t'a touché !).

## Les sons

Tous les bruitages viennent de **vrais enregistrements libres de droits (CC0)** : de vraies armes
enregistrées au stand de tir (AR-15, AK-47, fusils à pompe, Mosin-Nagant), de vrais mécanismes, des pas,
des chocs et du métal. La liste des sources est dans `sons/sources/SOURCES.md`. `sons/generer_sons.py` les découpe,
les superpose et les mixe : claquement réel + grave d'une plus grosse arme + écho de l'arène.
Aucune note qui monte ou descend (« piou », « boing »).

- **armes** : tirs des 4 armes, explosion, moteur de la roquette, chargeur vide, changement d'arme ;
- **recharge** : chargeur retiré, enclenché, culasse, verrou, pompe, cartouche, roquette, chacun joué
  **au bon moment de l'animation** ;
- **mouvement** : pas, saut, double saut, atterrissage, glissade, course murale, saut mural, dash,
  grappin, trampoline, escalade, frappe au sol, vent ;
- **combat et interface** : touche, tir dans la tête, élimination, dégâts, soin, séries,
  compte à rebours, début et fin de partie, menus.

Les sons joués souvent ont **plusieurs variantes** (6 tirs de Pulsar, 8 pas, 6 impacts…) : le jeu
en tire une au hasard. On entend aussi **les pas des autres joueurs**, en 3D.

Tout est rangé dans **un seul fichier**, `sons/VelociteAudio.ogg` (1 min 13) ; chaque variante en
est une « région » (`src/shared/SonsAtlas.luau`). Chaque son existe aussi à part dans `sons/separes/`.

### Activer les sons dans ton jeu (une seule fois)

> **Déjà fait** pour la version actuelle : audio `123254778108223`, déjà mis dans `default.project.json`
> (attribut IdAudio) et `Config.SONS.ID_AUDIO`. Refais ces étapes seulement si tu modifies les sons.

1. Dans Studio : **Fenêtre > Gestionnaire de ressources** (*Asset Manager*) > **Importer**
   (ou sur [create.roblox.com](https://create.roblox.com/) > Créations > **Audio** > Importer).
2. Choisis `sons/VelociteAudio.ogg`. Une fois l'audio validé par Roblox, fais clic droit > **Copier l'ID**.
3. Dans l'**Explorateur**, sélectionne **SoundService**, et dans les **Propriétés**, tout en bas
   (*Attributs*), colle l'ID dans **IdAudio** (le nombre seul, `rbxassetid://…` ou même le lien
   de la page : le jeu trouve le numéro). Ou mets-le dans `Config.SONS.ID_AUDIO`.
4. **Enregistre** le jeu (Ctrl+S), puis **Play** : tout le jeu a ses sons.

**Pourquoi c'est obligatoire** : Roblox ne peut pas lire un fichier audio rangé dans le `.rbxlx` ;
il ne joue que les sons importés sur un compte Roblox. Le bas du **menu principal** dit toujours
où en sont les sons :

| Message du menu                 | Ce qu'il faut faire                                                       |
| ------------------------------- | ------------------------------------------------------------------------- |
| 🔇 Sons désactivés              | l'ID n'est pas mis : étapes 1 à 3                                         |
| 🔇 Roblox refuse l'audio        | attends quelques minutes (vérification de Roblox), ou publie le jeu avec le même compte que l'audio |
| 🔇 … n'est pas la version actuelle | c'est un ancien fichier (ou un autre) : importe le nouveau `VelociteAudio.ogg` |
| 🔊 Sons chargés                  | tout marche                                                               |

Tant que les sons ne sont pas chargés, le jeu utilise quelques sons intégrés à Roblox
(sauts, atterrissages, touches). Si Roblox refuse le fichier unique, tu peux importer les fichiers de
`sons/separes/` un par un et mettre leurs ID dans `Config.SONS.SEPARES`.

Pour changer un son : modifie sa fonction dans `sons/generer_sons.py`, relance
`python sons/generer_sons.py`, puis réimporte le fichier (et remplace l'ID).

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

Chaque arme a **6 skins**, peints en procédural puis **cuits en textures PBR** (couleur, métal, rugosité,
relief) avec usure sur les arêtes, saleté dans les creux, lignes de panneaux, rivets et marquages :

| Skin              | Rareté     | Look                                                                         |
| ----------------- | ---------- | ---------------------------------------------------------------------------- |
| Usine             | Commun     | aluminium anodisé gris acier, poignée granuleuse, néons cyan                 |
| Fibre de carbone  | Rare       | tissage carbone verni, titane brossé, liserés orange                         |
| Néon digital      | Épique     | camouflage urbain pixelisé écaillé, touches magenta                          |
| Or royal          | Légendaire | or poli gravé de rinceaux, chrome noir, crosse en noyer                      |
| Dragon            | Mythique   | écailles rouge sang, acier martelé, cuir, liserés d'or gravé                 |
| Démoniaque        | Ultime     | acier calciné fendu de lave, crosse en os, **cercle rituel** (pentagramme, couronne de runes) et rangées de runes qui brûlent sur les flancs |

![Les skins](blender/apercus/armes/Planche_skins.png)
![Démoniaque](blender/apercus/armes/Detail_Pulsar_Demon.png)

Dans le jeu : menu **SKINS D'ARMES** (ou touche **K**) → choisis l'arme, clique sur un skin pour le voir
tourner en 3D, puis **ÉQUIPER**. Tout le monde voit ton skin, et il est gardé d'une partie à l'autre
(si le jeu est publié).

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
| Démoniaque       | cercle rituel qui tourne au canon, éclair rouge          | sceau qui brûle sur le mur      | grand pentagramme et 5 piliers de feu  |

Tout est dans `src/client/EffetsSkins.luau` (table `STYLES`).

### Les animations de recharge

Chaque arme a sa vraie recharge à la première personne (`src/client/AnimationsArmes.luau`, décrite avec des clés) :

- **Pulsar** : la main retire le chargeur, en remet un, puis tire le levier ;
- **Éventail** : trois cartouches glissées une par une, puis un coup de pompe ;
- **Comète** : une nouvelle roquette poussée dans le tube, puis un quart de tour pour la verrouiller ;
- **Aiguille** : chargeur changé, puis verrou manœuvré de la main droite.

La pompe, le verrou et la culasse bougent aussi **après chaque tir**. Chaque skin ajoute sa touche : le chargeur
Démoniaque sort d'un cercle rituel, le Néon se forme en pixels, l'arme en Or fait un tour sur elle-même…

Pour voir bouger les chargeurs, il faut la **deuxième version** de `VelociteArmes.glb` (chargeur, pompe, culasse et
ogive séparés). Avec la première, tout marche, mais la main apporte une cellule à la place.

### Importer les armes dans Studio (une seule fois)

1. Onglet **Accueil** : **Importer 3D** → choisis `blender/export/VelociteArmes.glb` → **Importer**
   (garde les réglages par défaut).
2. C'est tout : le modèle **`VelociteArmes`** apparaît dans Workspace, le jeu le trouve tout seul
   et le range dans ReplicatedStorage. Appuie sur **Play**.
3. Pour qu'il reste même si tu rouvres un nouveau fichier du jeu : clic droit sur `VelociteArmes` →
   **Enregistrer sur Roblox**, puis mets l'ID dans `Config.ARMES_3D.ID_MODELE`
   (ou dans l'attribut **`IdArmes`** de ReplicatedStorage).

> ✅ L'ID `73733176316301` (deuxième version, pièces mobiles séparées) est dans `Config.luau`. Le jeu charge les armes tout seul,
> à condition d'être ouvert avec le **compte Roblox qui possède ce modèle**.

Le menu principal affiche l'état des armes (🔫 chargées, ⏳ en cours, ⚠ avec l'explication). Le jeu retrouve
les pièces par leur nom : peu importe le nom du modèle importé ou le dossier où il est rangé.
Si l'ID est refusé, tu peux aussi poser le modèle dans Workspace depuis la **Boîte à outils** (Inventaire > Mes modèles).

Tant que ce n'est pas fait, les armes sont des formes simples aux couleurs du skin choisi.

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

![Une arme](blender/apercus/armes/Detail_Eventail_Demon.png)

Il exporte :

| Fichier                                  | Contenu                                                      |
| ---------------------------------------- | ------------------------------------------------------------ |
| `blender/export/VelociteModeles.fbx`     | les 43 meshes, à importer dans Roblox Studio                 |
| `blender/export/VelociteModeles.obj`     | les mêmes meshes au format OBJ (si le FBX pose problème)      |
| `blender/export/VelociteModeles.blend`   | la scène Blender : le catalogue des modèles et l'arène montée |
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

1. Ouvre `Velocite.rbxlx` dans [Roblox Studio](https://create.roblox.com/).
2. Clique sur **Play** ▶️, puis sur **JOUER**. Le jeu marche tout de suite : tant que le FBX
   n'est pas importé, les modèles sont construits avec des formes simples aux **mêmes dimensions**
   que dans Blender (et tant que l'audio n'est pas importé, avec les sons de secours).

### Option 2 : avec Rojo

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans le dossier `fps-velocite` : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/Velocite.rbxlx`.

## Importer les modèles Blender dans Studio (une seule fois)

1. Dans Studio, onglet **Accueil** (ou **Avatar**) : **Importer 3D** (*Import 3D*).
2. Choisis `blender/export/VelociteModeles.fbx` et garde les réglages par défaut
   (ne coche pas d'option qui **fusionne** les meshes : il faut garder les 43 pièces séparées).
3. Le modèle importé apparaît dans **Workspace**. Renomme-le **`ModelesBlender`**
   et glisse-le dans **ReplicatedStorage** (s'il reste dans Workspace, le jeu l'y range tout seul).
4. **Play** : l'arène, les bras et les objets utilisent maintenant les vrais meshes Blender
   (les armes, elles, viennent de `VelociteArmes.glb` : voir plus haut).

Bon à savoir :

- Les **collisions** restent les formes simples (invisibles) : les mouvements marchent pareil avec ou sans meshes.
- Si un mesh a été tourné pendant l'import, le jeu l'écrit dans la fenêtre **Output**
  et utilise la forme simple à la place pour cette pièce.
- Les couleurs et les matériaux (néon, métal…) viennent du manifeste : pas besoin de textures.

## Publier le jeu

1. **File > Publish to Roblox**.
2. **Game Settings > Avatar** : choisis **R15** (le personnage tient l'arme avec l'animation d'outil).
3. **Game Settings > Places** : 8 à 10 joueurs maximum (il y a 8 zones d'apparition).

## Où modifier quoi

| Je veux changer…                                       | Fichier                               |
| ------------------------------------------------------ | ------------------------------------- |
| Vitesses, glissade, course murale, dash, grappin, FOV  | `src/shared/Config.luau` (MOUVEMENT)  |
| Durée de la partie, score à atteindre, vie, soins      | `src/shared/Config.luau` (PARTIE)     |
| L'ID du fichier audio, les réglages par défaut         | `src/shared/Config.luau` (SONS, REGLAGES) |
| Les sons                                               | `sons/generer_sons.py`                |
| Les lumières de l'arène                                | `blender/generer_modeles.py`          |
| Ciel, brume, halo, couleurs                            | `src/server/Arene.luau` (eclairage)   |
| Les armes (dégâts, cadence, chargeur, dispersion…)     | `src/shared/Armes.luau`               |
| Les modèles 3D et la disposition de l'arène            | `blender/generer_modeles.py`          |
| Le comportement du mouvement                           | `src/client/Mouvement.client.luau`    |
| L'interface (menu, réglages, viseur, vie, podium…)     | `src/client/Interface.client.luau`    |

## Organisation du code

```
fps-velocite/
├── blender/
│   ├── generer_armes.py        les 4 armes détaillées + les 6 skins (textures cuites) → .glb
│   ├── generer_modeles.py      roquette, bras, arène et objets → FBX
│   ├── export/                 VelociteArmes.glb, FBX, OBJ, .blend, textures des skins
│   └── apercus/                rendus des modèles (armes/ : chaque arme dans chaque skin)
├── sons/
│   ├── sources/                vrais enregistrements CC0 (voir SOURCES.md)
│   ├── generer_sons.py         les découpe, les superpose et les mixe
│   ├── VelociteAudio.ogg       le fichier unique à importer dans Roblox
│   └── separes/                chaque son à part
└── src/
    ├── shared/   (ReplicatedStorage > Shared)
    │   ├── Config.luau          réglages
    │   ├── Armes.luau           les 4 armes
    │   ├── Modeles3D.luau       manifeste généré par Blender (ne pas modifier à la main)
    │   ├── Armes3D.luau         manifeste des armes détaillées et des skins (généré)
    │   ├── Assembleur.luau      construit un modèle (meshes Blender ou formes simples) + ses lumières
    │   ├── Sons.luau            joue les sons (variantes du fichier unique), boucles
    │   ├── SonsAtlas.luau       position de chaque son dans le fichier (généré)
    │   └── Reseau.luau          les RemoteEvents
    ├── server/   (ServerScriptService > Serveur)
    │   ├── Main.server.luau     démarre tout
    │   ├── Arene.luau           construit l'arène, éclairage néon
    │   ├── Combat.luau          tirs vérifiés (anti-triche), roquettes, dégâts, sons des mouvements
    │   ├── Skins.luau           skins choisis (vérifiés, sauvegardés)
    │   └── Partie.luau          menu → arène, compte à rebours, score, séries, vie, soins
    ├── client/   (StarterPlayerScripts > Client)
    │   ├── Mouvement.client.luau    tout le mouvement, la caméra et ses sons
    │   ├── Armes.client.luau        tir, visée, rechargement, arme à l'écran
    │   ├── Interface.client.luau    menu, réglages, interface
    │   ├── Reglages.luau            réglages du joueur
    │   ├── Effets.client.luau       effets et sons 3D des autres joueurs, soins animés
    │   ├── AnimationsArmes.luau     recharges, pompe, verrou et culasse
    │   ├── EffetsSkins.luau         effets de tir de chaque skin (éclair, balle, impact, explosion, lumières)
    │   ├── EffetsVisuels.luau       corde de grappin des autres joueurs
    │   └── Etat.luau                état partagé entre les scripts du joueur
    └── personnage/Health.server.luau  désactive la régénération par défaut de Roblox
```

## Idées pour la suite

- Mode **par équipes** et mode **capture de drapeau** (parfait pour le mouvement).
- **Classement des vitesses** et contre-la-montre sur un parcours.
- Débloquer les skins en jouant (pour l'instant ils sont tous disponibles).
- Commandes tactiles complètes pour mobile.
