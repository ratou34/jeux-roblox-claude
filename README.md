# 🎵 Label Tycoon (nom provisoire)

Un tycoon Roblox où tu diriges un **label de musique** : tu pars d'un simple garage,
tu signes des artistes grâce à des **auditions au hasard** (comme les œufs de pets),
et tu construis un empire jusqu'au stade géant, au jet privé et à la statue de la gloire.

## Contenu du jeu

- **Écran de bienvenue** qui explique le jeu aux nouveaux joueurs.
- **Un terrain par joueur** (6 par serveur), avec le nom de ton label à l'entrée.
- **12 bâtiments** à acheter dans l'ordre en marchant sur leur bouton vert :
  garage → coin micro → studio → salle de répétition → bureaux → scène → usine de vinyles
  → radio → tour du label → stade → jet privé → statue de la gloire.
- **6 castings** (dont le Casting cosmique, réservé aux joueurs qui ont fait un rebirth) qui se débloquent avec les bâtiments. Chaque audition donne un artiste au hasard,
  du Commun au **Mythique**. Les chances sont affichées au-dessus de chaque machine.
- **29 artistes inventés** (Kevin du Métro, MC Pigeon, Mamie Métal, Diva Galaxia…).
  Ceux que tu équipes **te suivent comme des pets** et augmentent tes revenus.
- **Vente d'artistes** contre une petite prime, pour faire de la place.
- **Fusion dorée** : 5 exemplaires du même artiste donnent 1 artiste doré qui rapporte x6.
- **Index** : chaque artiste différent découvert donne +2 % de revenus pour toujours.
- **Rebirth** : quand tu as le stade et assez d'argent, tu recommences à zéro (tu gardes tes artistes)
  avec +50 % de revenus pour toujours, et des emplacements d'artistes en plus.
- **3 quêtes du jour** différentes pour chaque joueur, chaque jour (auditions, clics, ventes, fusions, temps de jeu…).
- **23 objectifs** avec des récompenses (première audition, 10 auditions, première fusion, rebirth…).
- **Bouton « Promouvoir »** : chaque clic rapporte de l'argent.
- **Cadeaux de temps de jeu** à 5, 10, 15, 25, 40 et 60 minutes de jeu (bouton 🎁 à droite).
- **Gains hors ligne** (25 % de tes revenus pendant 4 h maximum) et **récompense quotidienne** (série de jours).
- **Codes promo** (à donner sur Discord, TikTok…).
- **Classement mondial** des plus gros labels sur un grand panneau en face des terrains.
- **Flèche guide** qui montre le prochain bâtiment à acheter quand tu as assez d'argent.
- **Confettis** quand un nouveau bâtiment apparaît.
- **Cycle jour/nuit** : la nuit, les enseignes, les vitrines et les lampadaires s'allument.
- **Annonces** : tout le serveur est prévenu quand quelqu'un signe un artiste Légendaire ou Mythique.
- Arbres, lampadaires, route.
- **Concerts** : avec la Scène de concert, tes artistes équipés dansent dessus avec leur instrument, devant un public qui saute.
- **Figurines détaillées** : guitare, micro, platines… et lunettes, couronne ou auréole pour les plus rares.
- **Auditions à suspense** : la carte tremble avant de révéler l'artiste.
- **Auto-audition** (touche F au casting) : les auditions s'enchaînent toutes seules tant que tu restes à côté.
- **Heure de chance** : toutes les 20 minutes, les artistes rares sont 2 fois plus fréquents pendant 3 minutes.
- **Options et statistiques** : couper les sons, la flèche guide, les concerts ou les artistes des autres joueurs.
- **Sauvegarde automatique**.
- **Boutique Robux prête à activer** : Argent x2, VIP, Oreille d'or, Triple audition, Boost x2, Sac d'argent.

L'économie a été équilibrée par simulation : environ **1 h 30 à 2 h** pour le premier rebirth,
puis chaque rebirth coûte 4 fois plus cher.

## Ouvrir le jeu dans Roblox Studio

### Option 1 : le fichier tout prêt (le plus simple)

1. Installe [Roblox Studio](https://create.roblox.com/) (gratuit) et connecte-toi.
2. Dans Studio : **File > Open from File…** et choisis `LabelTycoon.rbxlx`.
3. Clique sur **Play** ▶️.

👉 Dans Studio, un bouton **« 🧪 Argent x10 »** apparaît en bas à droite pour tester toute la
progression rapidement. Il n'existe **pas** dans le vrai jeu publié.

Regarde aussi [GUIDE_DE_TEST.md](GUIDE_DE_TEST.md) : la liste de ce qu'il faut vérifier.

### Option 2 : avec Rojo (pour suivre les mises à jour du code)

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans ce dossier : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/LabelTycoon.rbxlx`.

## Publier le jeu

1. Dans Studio : **File > Publish to Roblox**.
2. **Game Settings > Security** : active **Enable Studio Access to API Services**
   (pour que la sauvegarde et le classement marchent aussi dans Studio).
3. Sur le Creator Hub : mets le **nombre max de joueurs à 6** (il y a 6 terrains par serveur).
4. Ajoute une belle **icône**, des **miniatures** et une **description** : c'est ce qui donne
   envie de cliquer sur ton jeu.

## Activer la boutique Robux

1. Sur le [Creator Hub](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Monetization** :
   - **Passes** : Argent x2, VIP, Oreille d'or, Triple audition ;
   - **Developer Products** : Boost x2, Sac d'argent.
2. Copie l'**ID** de chacun dans `src/shared/Config.luau` (dans Studio :
   ReplicatedStorage > Shared > Config), à la place des `0`.
3. Republie le jeu.

## Ajouter des sons et de la musique

Dans `Config`, partie `SONS`, colle des ID de sons trouvés dans le **Creator Store**
(onglet Audio de la Toolbox de Studio), par exemple `"rbxassetid://123456789"`.
Utilise uniquement des sons que Roblox autorise dans ton jeu.

## Où modifier quoi

| Je veux changer…                                     | Fichier                              |
| ---------------------------------------------------- | ------------------------------------ |
| Les réglages (argent, rebirth, codes, sons, ID Robux) | `src/shared/Config.luau`             |
| Les artistes (noms, raretés, couleurs)               | `src/shared/Artistes.luau`           |
| Les castings (prix, chances)                         | `src/shared/Castings.luau`           |
| Les bâtiments (prix, revenus, positions)             | `src/shared/Batiments.luau`          |
| Les objectifs et leurs récompenses                   | `src/shared/Objectifs.luau`          |
| Les raretés (couleurs, multiplicateurs)              | `src/shared/Raretes.luau`            |
| L'apparence des bâtiments                            | `src/server/Modeles.luau`            |
| Le décor, les terrains                               | `src/server/Terrains.luau`           |
| L'interface (boutons, fenêtres)                      | `src/client/Interface.client.luau`   |
| L'apparence des artistes qui te suivent              | `src/client/Suiveurs.client.luau`    |

⚠️ Changer `NOM_SAUVEGARDE` dans la config remet la progression de **tout le monde** à zéro.

## Organisation du code

```
src/
├── shared/   (ReplicatedStorage > Shared) : catalogues et réglages, lus par le serveur ET les joueurs
│   ├── Config, Artistes, Castings, Batiments, Raretes, Objectifs
│   ├── Calculs.luau        petits calculs communs (revenus, bonus, prix du rebirth)
│   └── Format.luau         affichage des grands nombres (1.5K, 2.3M…)
├── server/   (ServerScriptService > Serveur)
│   ├── Main.server.luau    démarre tout et reçoit les demandes des joueurs
│   ├── Label.luau          argent, achats, auditions, fusion, rebirth, objectifs (anti-triche)
│   ├── Terrains.luau       terrains, boutons, bâtiments, castings, décor
│   ├── Modeles.luau        formes 3D des bâtiments
│   ├── Donnees.luau        sauvegarde
│   ├── Boutique.luau       Game Pass et produits Robux
│   └── Classement.luau     classement mondial
└── client/   (StarterPlayerScripts > Client)
    ├── Interface.client.luau  tout l'affichage à l'écran
    ├── Suiveurs.client.luau   les artistes qui suivent les joueurs
    └── Guide.client.luau      la flèche vers le prochain bâtiment
```

## Idées pour la suite

- Des **concerts** sur ta scène avec tes artistes équipés.
- De vrais **modèles 3D** pour les bâtiments et les artistes (Toolbox ou faits main).
- Des **événements** (week-end x2, artiste limité de Noël…).
- Un **échange** d'artistes entre joueurs.
- Des **mondes** supplémentaires après la statue (ville, planète…).
