> 📁 Ce dépôt contient deux jeux : **Label Tycoon** (ce dossier) et
> **[⚡ VÉLOCITÉ](fps-velocite/README.md)**, un FPS basé sur le mouvement avec des modèles faits dans Blender
> (dossier `fps-velocite/`).

# 🎵 Label Tycoon (nom provisoire)

Un tycoon Roblox où tu diriges un **label de musique** : tu pars d'un simple garage,
tu signes des artistes grâce à des **auditions au hasard** (comme les œufs de pets),
et tu construis un empire jusqu'au stade géant et au jet privé.

## Ce qu'il y a dans la version 1

- **Un terrain par joueur** (6 par serveur), avec le nom de ton label à l'entrée.
- **12 bâtiments** à acheter dans l'ordre en marchant sur leur bouton vert :
  garage → coin micro → studio → salle de répétition → bureaux → scène → usine de vinyles
  → radio → tour du label → stade → jet privé → statue de la gloire.
  Chaque bâtiment rapporte de l'argent par seconde, même quand tu ne fais rien.
- **5 castings** (quartier, bars, national, international, légendes) qui se débloquent
  avec les bâtiments. Chaque audition donne un artiste au hasard, du Commun au **Mythique**.
  Les chances sont affichées au-dessus de chaque machine.
- **24 artistes inventés** (Kevin du Métro, MC Pigeon, Mamie Métal, Diva Galaxia…).
  Ceux que tu équipes **te suivent comme des pets** et augmentent tes revenus.
- **Bouton « Promouvoir »** : chaque clic rapporte de l'argent (plus ton label est gros, plus ça rapporte).
- **Inventaire** : équiper, retirer, « Équiper les meilleurs », relâcher un artiste.
- **Sauvegarde automatique** de la progression.
- **Boutique Robux prête à activer** : Argent x2, VIP (+2 artistes équipés), Oreille d'or
  (artistes rares 2x plus fréquents), Boost x2 pendant 15 min, Sac d'argent.

## Comment ouvrir le jeu dans Roblox Studio

### Option 1 : le fichier tout prêt (le plus simple)

1. Installe [Roblox Studio](https://create.roblox.com/) (gratuit).
2. Ouvre le fichier `LabelTycoon.rbxlx` que je t'ai envoyé (double-clic, ou Fichier > Ouvrir dans Studio).
3. Clique sur **Play** ▶️ pour tester.

### Option 2 : avec Rojo (pour suivre les mises à jour du code)

Rojo synchronise les fichiers de ce dépôt avec Roblox Studio.

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans ce dossier : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/LabelTycoon.rbxlx`.

## Publier le jeu et activer la sauvegarde

1. Dans Studio : **File > Publish to Roblox**.
2. **Game Settings > Security** : active **Enable Studio Access to API Services**
   (sinon la sauvegarde ne marche pas pendant les tests dans Studio).
3. **Game Settings > Places** (ou sur le Creator Hub) : mets le **nombre max de joueurs à 6**,
   car il y a 6 terrains par serveur.

## Activer la boutique Robux

1. Sur le [Creator Hub](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Monetization** :
   - crée les **Passes** : Argent x2, VIP, Oreille d'or ;
   - crée les **Developer Products** : Boost x2, Sac d'argent.
2. Copie l'**ID** de chacun dans `src/shared/Config.luau` (dans Studio :
   ReplicatedStorage > Shared > Config), à la place des `0`.
3. Republie le jeu. Les boutons de la boutique affichent alors le prix en Robux.

## Où modifier quoi

| Je veux changer…                               | Fichier                    |
| ---------------------------------------------- | -------------------------- |
| Les réglages (argent de départ, emplacements, ID Robux) | `src/shared/Config.luau`   |
| Les artistes (noms, raretés, couleurs)         | `src/shared/Artistes.luau` |
| Les castings (prix, chances)                   | `src/shared/Castings.luau` |
| Les bâtiments (prix, revenus, positions)       | `src/shared/Batiments.luau`|
| Les raretés (couleurs, multiplicateurs)        | `src/shared/Raretes.luau`  |
| L'apparence des bâtiments                      | `src/server/Modeles.luau`  |
| L'interface (boutons, fenêtres)                | `src/client/Interface.client.luau` |
| L'apparence des artistes qui te suivent        | `src/client/Suiveurs.client.luau`  |

⚠️ Changer `NOM_SAUVEGARDE` dans la config remet la progression de **tout le monde** à zéro.

## Organisation du code

```
src/
├── shared/   (ReplicatedStorage > Shared) : catalogues et réglages, lus par le serveur ET les joueurs
├── server/   (ServerScriptService > Serveur)
│   ├── Main.server.luau   démarre tout et reçoit les demandes des joueurs
│   ├── Label.luau         argent, achats, auditions, artistes équipés (anti-triche)
│   ├── Terrains.luau      terrains, boutons, bâtiments, machines de casting
│   ├── Modeles.luau       formes 3D des bâtiments
│   ├── Donnees.luau       sauvegarde
│   └── Boutique.luau      Game Pass et produits Robux
└── client/   (StarterPlayerScripts > Client)
    ├── Interface.client.luau  tout l'affichage à l'écran
    └── Suiveurs.client.luau   les artistes qui suivent les joueurs
```

## Idées pour la suite

- **Rebirth** : tout recommencer contre un bonus permanent.
- **Fusion** : 3 artistes identiques donnent une version « Or » plus forte.
- Des **concerts** sur ta scène avec tes artistes équipés.
- De vrais **modèles 3D** pour les bâtiments et les artistes.
- **Gains hors ligne**, quêtes quotidiennes, classement des plus gros labels.
- Musique et effets sonores.
