# ⚡ VÉLOCITÉ (nom provisoire)

Un **FPS Roblox basé sur le mouvement** : glissades, courses sur les murs, double saut, dash,
grappin, bunny hop et rocket jump, dans une arène néon où celui qui bouge le mieux gagne.
**Tous les modèles 3D sont faits dans Blender**, par un script Python (`blender/generer_modeles.py`).

![Vue aérienne de l'arène](blender/apercus/Arene_vue_aerienne.png)

## Les touches

Les touches sont données pour un clavier **AZERTY** (entre parenthèses : QWERTY).
L'aide à l'écran (touche H) affiche toujours les bonnes lettres pour ton clavier.

| Touche                 | Action                                                         |
| ---------------------- | -------------------------------------------------------------- |
| ZQSD (WASD)            | se déplacer                                                    |
| Maj                    | sprint                                                         |
| Espace                 | saut, **double saut** en l'air, **saut mural** sur un mur      |
| C ou Ctrl              | **glissade** quand tu cours (accroupi sinon)                   |
| A (Q)                  | **dash** (2 charges qui se rechargent)                         |
| E                      | **grappin** (E ou Espace pour lâcher, Espace donne un bonus)   |
| Clic gauche / droit    | tirer / viser (lunette pour l'Aiguille)                        |
| 1 2 3 4, molette       | changer d'arme                                                 |
| R                      | recharger                                                      |
| H                      | afficher / cacher l'aide                                       |

## Les techniques de mouvement

- **Garder son élan** : au sol tu ralentis doucement au lieu de t'arrêter net. Plus tu enchaînes,
  plus tu vas vite (jusqu'à 120 studs/s, affiché en bas de l'écran).
- **Bunny hop** : ressaute juste en touchant le sol (ou garde Espace enfoncé) pour ne rien perdre.
- **Air strafe** : en l'air, tourne la souris en tenant Q ou D (A ou D en QWERTY) pour prendre de la vitesse.
- **Glissade** : C en courant donne un coup de boost. Dans les **rampes qui descendent**, tu accélères.
  **Saute pendant la glissade** pour garder toute la vitesse. Appuie sur C en l'air pour glisser dès l'atterrissage.
- **Course murale** : saute le long d'un mur en tenant Z (W en QWERTY), tu cours dessus. Espace pour un **saut mural** ;
  enchaîne d'un mur à l'autre au-dessus des fosses (le double saut est rechargé à chaque mur).
- **Dash** : un coup de vitesse dans la direction où tu vas, même en l'air.
- **Grappin** : accroche-toi à n'importe quelle surface (les boules jaunes montrent les bons endroits).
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

- **Chacun pour soi** : le premier à **25 éliminations** gagne (ou le meilleur au bout de 8 minutes).
- Podium à la fin, puis une nouvelle partie démarre automatiquement.
- Réapparition en 3 s, loin des autres joueurs, avec 2 s de protection.
- La vie remonte toute seule après 5 s sans dégâts ; les **croix vertes** soignent de 50.
- Tomber dans une **fosse** élimine (et compte pour le dernier joueur qui t'a touché !).

## Les modèles Blender

Le script `blender/generer_modeles.py` fabrique tout avec du code Blender :

- les **4 armes**, la **roquette** et les **bras** vus à la première personne ;
- les **modules de l'arène** : dalle, mur de course, pilier, bloc, rampe, plateforme, caisse, barrière ;
- les **objets de jeu** : trampoline, point de grappin, soin (croix + socle), zone d'apparition ;
- la **disposition complète de l'arène** (189 éléments).

![Les modèles](blender/apercus/Pulsar.png)

Il exporte :

| Fichier                                  | Contenu                                                      |
| ---------------------------------------- | ------------------------------------------------------------ |
| `blender/export/VelociteModeles.fbx`     | les 55 meshes, à importer dans Roblox Studio                 |
| `blender/export/VelociteModeles.obj`     | les mêmes meshes au format OBJ (si le FBX pose problème)      |
| `blender/export/VelociteModeles.blend`   | la scène Blender : le catalogue des modèles et l'arène montée |
| `src/shared/Modeles3D.luau`              | le « manifeste » lu par le jeu (tailles, couleurs, arène…)   |
| `blender/apercus/*.png`                  | un rendu de chaque modèle et de l'arène                      |

Pour **modifier un modèle ou l'arène**, change le script puis relance-le :

```bash
blender --background --python blender/generer_modeles.py
```

(ajoute `-- --sans-rendu` à la fin pour ne pas refaire les images, c'est beaucoup plus rapide).
Ensuite réimporte le FBX dans Studio (voir plus bas).

## Ouvrir le jeu dans Roblox Studio

### Option 1 : le fichier tout prêt

1. Ouvre `Velocite.rbxlx` dans [Roblox Studio](https://create.roblox.com/).
2. Clique sur **Play** ▶️. Le jeu marche tout de suite : tant que le FBX n'est pas importé,
   les modèles sont construits avec des formes simples aux **mêmes dimensions** que dans Blender.

### Option 2 : avec Rojo

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans le dossier `fps-velocite` : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/Velocite.rbxlx`.

## Importer les modèles Blender dans Studio (une seule fois)

1. Dans Studio, onglet **Accueil** (ou **Avatar**) : **Importer 3D** (*Import 3D*).
2. Choisis `blender/export/VelociteModeles.fbx` et garde les réglages par défaut
   (ne coche pas d'option qui **fusionne** les meshes : il faut garder les 55 pièces séparées).
3. Le modèle importé apparaît dans **Workspace**. Renomme-le **`ModelesBlender`**
   et glisse-le dans **ReplicatedStorage** (s'il reste dans Workspace, le jeu l'y range tout seul).
4. **Play** : l'arène, les armes, les bras et les objets utilisent maintenant les vrais meshes Blender.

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
| Les armes (dégâts, cadence, chargeur, dispersion…)     | `src/shared/Armes.luau`               |
| Les modèles 3D et la disposition de l'arène            | `blender/generer_modeles.py`          |
| Le comportement du mouvement                           | `src/client/Mouvement.client.luau`    |
| L'interface (viseur, vie, vitesse, podium…)            | `src/client/Interface.client.luau`    |

## Organisation du code

```
fps-velocite/
├── blender/
│   ├── generer_modeles.py      fabrique tous les modèles + l'arène et exporte tout
│   ├── export/                 FBX, OBJ et .blend
│   └── apercus/                rendus des modèles
└── src/
    ├── shared/   (ReplicatedStorage > Shared)
    │   ├── Config.luau          réglages
    │   ├── Armes.luau           les 4 armes
    │   ├── Modeles3D.luau       manifeste généré par Blender (ne pas modifier à la main)
    │   ├── Assembleur.luau      construit un modèle (meshes Blender ou formes simples)
    │   └── Reseau.luau          les RemoteEvents
    ├── server/   (ServerScriptService > Serveur)
    │   ├── Main.server.luau     démarre tout
    │   ├── Arene.luau           construit l'arène, éclairage néon
    │   ├── Combat.luau          tirs vérifiés (anti-triche), roquettes, dégâts
    │   └── Partie.luau          parties, score, apparitions, vie, soins
    ├── client/   (StarterPlayerScripts > Client)
    │   ├── Mouvement.client.luau    tout le mouvement + caméra
    │   ├── Armes.client.luau        tir, visée, rechargement, arme à l'écran
    │   ├── Interface.client.luau    l'interface
    │   ├── Effets.client.luau       effets des autres joueurs, soins animés
    │   ├── EffetsVisuels.luau       traînées, impacts, explosions
    │   └── Etat.luau                état partagé entre les scripts du joueur
    └── personnage/Health.server.luau  désactive la régénération par défaut de Roblox
```

## Idées pour la suite

- Sons (tirs, pas, glissade, explosions) et musique.
- Mode **par équipes** et mode **capture de drapeau** (parfait pour le mouvement).
- **Classement des vitesses** et contre-la-montre sur un parcours.
- Skins d'armes (couleurs du néon) à débloquer.
- Animations des bras (rechargement détaillé) faites dans Blender.
- Commandes tactiles complètes pour mobile.
