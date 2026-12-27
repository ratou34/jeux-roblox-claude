# 🎵 Label Tycoon (nom provisoire)

Un tycoon Roblox où tu diriges un **label de musique** : tu pars d'un simple garage,
tu signes des artistes grâce à des **auditions au hasard** (comme les œufs de pets),
et tu construis un empire jusqu'au stade géant, au jet privé et à la statue de la gloire.

## 🚦 Par où commencer (dans l'ordre)

1. **Tester** : ouvre `LabelTycoon.rbxlx` dans Roblox Studio (voir « Ouvrir le jeu » plus bas) et suis [GUIDE_DE_TEST.md](GUIDE_DE_TEST.md).
   Si quelque chose ne marche pas, copie le message rouge de la fenêtre **Output** et envoie-le-moi.
2. **Publier en privé**, puis créer les **Game Pass** et **produits** Robux, et coller leurs ID dans `src/shared/Config.luau` ([PUBLIER.md](PUBLIER.md), étapes 1 à 5).
3. **Facultatif** : badges, groupe Roblox, vrais sons et musique (mêmes fichiers).
4. **Rendre le jeu public** et le faire connaître (PUBLIER.md, étapes 6 et 7).

## Contenu du jeu

### 🏗️ Construire ton empire
- **Un terrain par joueur** (6 par serveur), avec le nom de ton label à l'entrée.
- **12 bâtiments** à acheter dans l'ordre en marchant sur leur bouton vert :
  garage → coin micro → studio → salle de répétition → bureaux → scène → usine de vinyles
  → radio → tour du label → stade → jet privé → statue de la gloire.
- **Flèche guide** vers le prochain bâtiment quand tu as assez d'argent, et **confettis** à chaque construction.
- **Barre de progression** sous l'argent : le % vers le prochain bâtiment.
- **Bouton « Promouvoir »** : chaque clic rapporte de l'argent.

### 🎤 Signer des artistes (le système de « pets »)
- **7 castings** qui se débloquent avec les bâtiments, dont le **Casting cosmique** (après 1 rebirth) et le **Casting du Panthéon** (après 3 rebirths, avec la Statue).
  Chaque audition donne un artiste au hasard, du Commun au **Mythique**. Les chances sont affichées au-dessus de chaque machine,
  avec ✅ devant les artistes déjà découverts et ❓ devant ceux qui manquent.
  Un casting pas encore débloqué est remplacé par un socle gris « 🔒 » qui dit quoi construire (et combien de rebirths).
- **Auditions à suspense** : la carte tremble avant de révéler l'artiste.
- **Auto-audition** (touche F au casting) : les auditions s'enchaînent tant que tu restes à côté ; sans assez d'argent, elle se met en pause et reprend toute seule.
- **34 artistes inventés** (Kevin du Métro, MC Pigeon, Mamie Métal, Big Bang, Apollo Platine…).
  Ceux que tu équipes **te suivent comme des pets**, avec leur instrument (et lunettes, couronne ou auréole pour les plus rares).
- **Fusion dorée** : 5 exemplaires du même artiste donnent 1 artiste doré qui rapporte x6.
- **Vente d'artistes** contre une petite prime, bouton **🧹 Vendre doublons** (garde 1 exemplaire de chacun), et **vente automatique des doublons** Communs ou Peu communs (dans ⚙️ Options).
- **Index** : chaque artiste différent découvert donne +2 % de revenus pour toujours. L'index est rangé par casting, et compléter la collection d'un casting rapporte une prime unique 🏆.
- **⭐ Artiste du jour** : chaque jour, un artiste différent rapporte x2 (le même pour tous les joueurs).
- **Concerts** : avec la Scène de concert, tes artistes équipés dansent dessus devant un public qui saute.

### 🔁 Rejouer longtemps
- **Rebirth** : quand tu as le stade et assez d'argent, tu recommences à zéro (tu gardes tes artistes)
  avec +50 % de revenus pour toujours, et des emplacements d'artistes en plus. Un message prévient dès que c'est possible,
  et le panneau de rebirth annonce le casting que le prochain rebirth débloque.
- **3 quêtes du jour** différentes pour chaque joueur, chaque jour (tirées parmi 9 types : auditions, clics, ventes, fusions, concerts, frénésies, cadeaux…), avec un compte à rebours jusqu'aux suivantes.
  À minuit (UTC), les joueurs déjà connectés reçoivent les nouvelles quêtes et leur récompense quotidienne sans se reconnecter.
- **27 objectifs** avec des récompenses.
- **Cadeaux de temps de jeu** à 5, 10, 15, 25, 40 et 60 minutes (bouton 🎁 à droite).
- **🎡 Roue de la chance** gratuite toutes les 4 heures (bouton à droite, près du cadeau) : de l'argent ou un boost x2, avec une animation qui défile.
- **Récompense quotidienne** (série de jours) et **gains hors ligne** (25 % de tes revenus, 4 h maximum).
- **Week-end x2** : le samedi et le dimanche, tous les revenus sont doublés.
- **🎆 Jours de fête x3** : Noël, Réveillon, Nouvel An, Saint-Valentin et Halloween (liste modifiable dans Config), avec des feux d'artifice dans le ciel.
- **Heure de chance** : toutes les 20 minutes, les artistes rares sont 2 fois plus fréquents pendant 3 minutes.
- **🔥 Frénésie** : toutes les 13 minutes, les clics sur « Promouvoir » rapportent x3 pendant 60 secondes (le bouton devient rouge avec un compte à rebours).
- **Codes promo** (à donner sur Discord, TikTok…), avec une date de fin facultative (`finLe`).

### 👥 Jouer avec les autres
- **Classement mondial** des plus gros labels sur un grand panneau en face des terrains.
- **Titre au-dessus de la tête** : nom du label, une ⭐ par rebirth et un badge 👑 VIP.
- **Annonces** : tout le serveur est prévenu quand quelqu'un signe un artiste Légendaire ou Mythique.
- **🎤 Concert du serveur** : les clics sur « Promouvoir » de tous les joueurs remplissent une barre commune ; pleine, elle donne 1 minute de revenus à chacun.
- **Bonus d'amis** : chaque ami Roblox sur le même serveur donne +10 % de revenus (jusqu'à 3 amis), avec un bouton **📨 Inviter des amis** dans ⚙️ Options.
- **Badges Roblox** (facultatif) : premier artiste, Légendaire, Mythique, premier rebirth, index complet, Disque d'or, Légende de la musique.
- **Bonus de groupe** (facultatif) : +10 % pour les membres de ton groupe Roblox, une fois `ID_GROUPE` réglé dans Config.
- **💿 Distinctions** : Premier disque, Disque d'or, de platine, de diamant, Légende de la musique, fêtées quand l'argent gagné au total dépasse 10K, 1M, 100M, 10B et 1T $ (`DISTINCTIONS` dans Config). La dernière s'affiche dans les stats et, en emoji, au-dessus de la tête du joueur.
- **💎 Bonus Premium** : +10 % de revenus pour les membres Roblox Premium (`BONUS_PREMIUM` dans Config, 0 = désactivé). Roblox reverse de l'argent aux jeux selon le temps qu'y passent les membres Premium. La boutique affiche une ligne « 💎 Roblox Premium » (« ✅ Actif » pour eux). ⚠️ Roblox renomme son abonnement en « Roblox Plus » : vérifie dans Studio que le bonus marche toujours pour les abonnés.

### 🎨 Ambiance et confort
- **Cycle jour/nuit** : la nuit, les enseignes, les vitrines et les lampadaires s'allument. Arbres, route, décor.
- **Neige en hiver** (décembre et janvier, désactivable dans les Options), un **sapin lumineux** près du spawn et des **bonnets de Noël** sur les artistes.
- **Écran de chargement** aux couleurs du jeu, **écran de bienvenue** pour les nouveaux joueurs, et fenêtre **« Quoi de neuf ? »** pour les anciens après une mise à jour.
- **Récompenses qui font plaisir** : une pluie de billets 💸 jaillit de ton argent quand tu réclames un objectif, une quête, un cadeau ou un code.
- **Messages clairs** : pas de doublons, apparition en fondu, rappels espacés (cadeau à 5 min, groupe à 7 min, amis à 10 min).
- **Options et statistiques** : couper les sons, la flèche, les concerts, les artistes des autres joueurs ou les feux d'artifice (gardé dans la sauvegarde) ; voir ton temps de jeu, tes auditions, tes collections complètes, ton meilleur artiste…
- **Téléphone** : menu compact qui ne gêne pas le joystick, textes qui passent sur deux lignes au lieu de devenir minuscules, consignes sans « touche E » quand il n'y a pas de clavier.
- **Ordinateur** : raccourcis clavier (1 à 7 pour les fenêtres, P pour Promouvoir, H pour cacher l'interface, Entrée pour valider un code) et boutons qui grossissent au survol de la souris.
- **Manette** : la gâchette R1 fait « Promouvoir » (le bouton affiche « (R1) »). X = auditionner, Y = triple audition, B = audition auto, près d'une machine de casting.
- **❓ Comment jouer** : un petit guide en 7 points tout en bas de la fenêtre ⚙️ Options.
- **Sauvegarde automatique**, protégée contre les pertes quand on change de serveur.

### 🛡️ Solide et fluide
- **Anti-triche** : le serveur décide de tout (argent, achats, auditions) et chaque action est limitée contre le spam.
- **Léger sur un serveur plein** : les concerts et les artistes des joueurs lointains ne sont pas animés, les contours animés s'arrêtent quand la fenêtre est fermée, et le serveur ne recalcule pas tout à chaque clic.

### 💰 Robux (prêt à activer)
- Game Pass : Argent x2, VIP, Oreille d'or, Triple audition, Manager (Promouvoir automatique).
- Produits : Boost x2 (le temps restant s'affiche dans la boutique, un nouvel achat s'y ajoute), Sac d'argent, Tour de roue (proposé quand on clique sur la roue avant l'heure).
- Achats protégés : une récompense est sauvegardée avant que l'achat soit confirmé, et n'est jamais donnée deux fois.

L'économie a été équilibrée par simulation (avec les cadeaux, les quêtes et le concert du serveur) : environ **1 h à 2 h**
pour le premier rebirth (le plus rapide pour ceux qui cliquent beaucoup), puis chaque rebirth coûte 4 fois plus cher.

## Ouvrir le jeu dans Roblox Studio

### Option 1 : le fichier tout prêt (le plus simple)

1. Installe [Roblox Studio](https://create.roblox.com/) (gratuit) et connecte-toi.
2. Dans Studio : **File > Open from File…** et choisis `LabelTycoon.rbxlx`.
3. Clique sur **Play** ▶️.

👉 Dans Studio, des boutons gris de test apparaissent en bas à droite. Ils n'existent **pas** dans le vrai jeu publié :
- **🧪 Argent x10** : pour tester toute la progression rapidement ;
- **🧪 Frénésie** : lance une frénésie tout de suite ;
- **🧪 Concert** : réussit le concert du serveur tout de suite ;
- **🧪 Fête oui/non** : active (ou arrête) un jour de fête, avec les feux d'artifice.

(`BOUTON_TEST_STUDIO = false` dans Config les cache aussi dans Studio.)

Regarde aussi [GUIDE_DE_TEST.md](GUIDE_DE_TEST.md) : la liste de ce qu'il faut vérifier.

### Option 2 : avec Rojo (pour suivre les mises à jour du code)

1. Installe [Rokit](https://github.com/rojo-rbx/rokit), puis dans ce dossier : `rokit install`.
2. Installe le plugin Rojo dans Studio (`rojo plugin install`).
3. Lance `rojo serve`, puis clique sur **Connect** dans le plugin Rojo de Studio.
4. Pour fabriquer le fichier du jeu : `rojo build -o build/LabelTycoon.rbxlx`.

## Publier le jeu et activer la boutique Robux

Tout est expliqué pas à pas dans **[PUBLIER.md](PUBLIER.md)** : publication, réglages,
création des Game Pass (avec des prix conseillés), mise en public et premiers joueurs.

## Ajouter des sons et de la musique

Le jeu utilise pour l'instant deux petits sons fournis avec Roblox (un clic et un « ping »), réutilisés partout.
Pour de vrais sons, dans `Config`, partie `SONS`, colle des ID de sons trouvés dans le **Creator Store**
(onglet Audio de la Toolbox de Studio), par exemple `"rbxassetid://123456789"`.
Utilise uniquement des sons que Roblox autorise dans ton jeu.

| Ligne de `SONS` | Quand on l'entend |
|---|---|
| `CLIC` | à chaque « Promouvoir » |
| `ACHAT` | achat, récompense, cadeau du jour, roue |
| `AUDITION` / `AUDITION_RARE` | résultat d'une audition (rare = Épique ou mieux), fusion dorée |
| `REBIRTH` | après un Rebirth |
| `FRENESIE` | début d'une 🔥 frénésie |
| `CONCERT` | 🎤 concert du serveur réussi |
| `MUSIQUE_DE_FOND` | musique en boucle (vide = pas de musique) |

## Où modifier quoi

| Je veux changer…                                     | Fichier                              |
| ---------------------------------------------------- | ------------------------------------ |
| Les réglages (argent, rebirth, codes, sons, ID Robux) | `src/shared/Config.luau`             |
| Les artistes (noms, raretés, couleurs)               | `src/shared/Artistes.luau`           |
| Les castings (prix, chances)                         | `src/shared/Castings.luau`           |
| Les bâtiments (prix, revenus, positions)             | `src/shared/Batiments.luau`          |
| Les objectifs et leurs récompenses                   | `src/shared/Objectifs.luau`          |
| Les quêtes du jour                                   | `src/shared/Quetes.luau`             |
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
│   ├── Config, Artistes, Castings, Batiments, Raretes, Objectifs, Quetes (quêtes du jour)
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
    ├── Neige.client.luau      la neige en hiver
    ├── Feux.client.luau       les feux d'artifice des jours de fête
    └── Guide.client.luau      la flèche vers le prochain bâtiment
src/first/Chargement.client.luau  l'écran de chargement (ReplicatedFirst)
```

## Idées pour la suite

- De vrais **modèles 3D** pour les bâtiments et les artistes (Toolbox ou faits main).
- D'autres **événements** saisonniers (artiste limité de Noël, Halloween…).
- Un **échange** d'artistes entre joueurs.
- Des **mondes** supplémentaires après la statue (ville, planète…).
- De la **musique** et des **sons** (voir plus haut).
