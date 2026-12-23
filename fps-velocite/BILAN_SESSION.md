# Bilan de la session — VÉLOCITÉ

Travail commencé le 22 décembre à 22 h 16 (UTC). Ce bilan est mis à jour au fur et à mesure ; la dernière mise à jour
date du 23 décembre, 11 h 31 (UTC), environ 13 h 15 après le début.

## Ce qui est nouveau dans le jeu

**Les duels (le cœur du jeu)**
- Modes **1V1** et **2V2**, en 5 manches gagnantes, avec **10 petites arènes** faites exprès.
- Des **rangs** et des trophées, des cadeaux quand on monte de rang, et un **classement mondial**.
- Des **saisons** d'un mois : à la fin, un cadeau selon ton meilleur rang, puis tu repars avec la moitié de tes trophées.
- **6 objets de saison** qui ne s'achètent pas, 3 par saison, à gagner aux rangs Or, Platine et Diamant. Une saison c'est
  Sacre, Branche d'or et Lauriers ; la suivante Éclipse, Constellation et Couronne solaire.
- On peut défier un ami, demander une **revanche**, et montrer un ennemi à son coéquipier (touche F).
- On peut imposer **une arme à tout le monde** : duel au sniper, au fusil à pompe…
- Ou une **arme surprise** : elle change à chaque manche, la même pour tous.
- Avant le duel, la caméra **survole l'arène** puis plonge dans tes yeux.
- **La Coupe** (en 1V1 ou en 2V2) : quart, demi, finale, contre des adversaires de plus en plus forts. La première gagnée chaque jour offre un coffre.
- **La Folie du jour** : un 1V1 avec une règle folle qui change chaque jour (gravité lunaire, vampires, têtes seulement…).
  On n'y perd jamais de trophées, et la première victoire du jour rapporte 150 Éclats.
- **Les bots de duel ont un style** : Fonceur, Acrobate, Tireur ou Malin, annoncé avant le combat avec un conseil pour le battre.
- L'écran « VS » montre **ton plus beau skin en 3D**, et celui de l'adversaire.
- **Manche parfaite** : gagne sans être touché, tu as une annonce dorée et un bonus. Les défis du jour peuvent tous se faire en duel.
- **Triche corrigée** : fermer le jeu en plein duel pour ne pas perdre ses trophées ne marche plus.
- **Deux arènes de plus** : Rebond (plein de trampolines) et Dédale (un labyrinthe). Le menu les montre sur deux rangées.
- **Tirs près des colonnes** : dans les arènes de duel, les balles ne s'arrêtent plus dans le vide à côté du décor.
- **Monter de rang** est fêté à la fin du duel : le blason éclate en lumière.
- **23 titres à gagner** (« Faucon », « Intouchable »…), affichés sous ton nom avant le duel. Ils se choisissent dans PROFIL, onglet TITRES.
- À la fin, on revoit **l'action finale au ralenti**.
- Le profil montre ton rang et tes **8 derniers duels**.
- Ta **série de victoires** s'affiche avant et après chaque duel.
- L'écran de fin montre ta **précision**, comparée à d'habitude, et ta part de tirs dans la tête.
- À la fin, tu peux dire « Bien joué ! » ou « Merci ! » : des phrases toutes prêtes, donc pas d'insultes.
- S'il n'y a personne, un bot de ton niveau prend la place.

**La grande arène**
- Une 6e carte, la **Base boréale** (glace, brise-glace, base polaire).
- Un nouveau mode, **Surtension** : porte le noyau, plus tu vas vite, plus tu marques.
- Des bots plus malins, qui s'adaptent à ton niveau.

**S'entraîner**
- Un tutoriel, 2 parcours chronométrés et un **stand de tir**, avec des médailles.

**À gagner**
- 5 nouveaux skins : Shogun, Phoenix, Géode, Pixel Arcade, Fenrir.
- 15 cosmétiques : 6 effets d'élimination, 5 traînées, 4 cordes de grappin.
- Enchaîner des mouvements différents rapporte plus d'Éclats.

**Le confort**
- Toutes les icônes sont refaites.
- Le jeu se joue au **téléphone** et à la **manette**, même dans les menus.
- Sur téléphone, les petits textes sont plus grands, donc lisibles.
- À la manette : le stick est plus doux quand tu vises, une petite aide garde le viseur sur l'adversaire, et la manette vibre.
  L'aide marche aussi au téléphone. Tout se coupe dans RÉGLAGES.
- La qualité baisse toute seule si le jeu rame.
- La sauvegarde réessaie si elle échoue.
- Deux **failles de triche** sont fermées : avec un faux message, on pouvait toucher n'importe qui, même à travers les murs.
- En 2V2, la touche F montre bien l'ennemi visé, même de tout près (avant : parfois le mur derrière lui).
- L'Éventail élimine enfin d'un seul tir quand on est collé à l'ennemi (avant, il lui laissait 1 point de vie).

## Ce que j'ai testé

Je n'ai **pas** accès à Roblox Studio. J'ai testé avec un faux Roblox qui fait tourner le vrai code du jeu, et j'ai
regardé les écrans et les arènes en images. Résultat de la dernière suite complète : voir `SESSION_AUTONOME.md`.

## Ce qu'il reste à vérifier dans Studio

- La fluidité réelle (images par seconde) sur ton ordinateur et sur un téléphone.
- L'action finale au ralenti : la caméra, et le retour normal ensuite.
- Un vrai duel entre deux joueurs, avec du vrai délai internet.
- Le classement mondial : il ne se remplit que dans le jeu **publié**, jamais dans Studio.

## Ce que toi, tu dois faire

Deux fichiers attendent d'être envoyés sur Roblox. Sans eux le jeu marche, mais ces objets restent en formes simples :

1. `VelociteDecors2.glb` : les décors de la Base boréale.
2. `VelociteSkins8.glb` : les 5 nouveaux skins.

Pour chacun : dans Studio, **Importer 3D**, puis clic droit sur le modèle, **Enregistrer sur Roblox**, et envoie-moi le numéro.

## Essayer en 5 minutes

1. Ouvre `Velocite.rbxlx` dans Studio et appuie sur **Jouer**.
2. Choisis **1V1** : au bout de quelques secondes, un bot arrive.
3. Gagne ou perds les manches, et regarde l'action finale.
4. Dans le menu, **APPRENDRE À JOUER**, puis le stand de tir.
5. Si tu vois du texte rouge dans la fenêtre « Sortie », copie-le-moi.

## Les fichiers importants

- `src/server/Duels.luau` et `src/client/Duel.client.luau` : les duels.
- `src/shared/Rangs.luau` et `src/shared/Saisons.luau` : les rangs, les saisons et leurs cadeaux.
- `src/client/ActionFinale.luau` : le ralenti.
- `src/server/Entrainement.luau` et `src/client/Stand.client.luau` : l'entraînement et le stand de tir.
- `src/shared/Armes.luau` : la force de chaque arme.

## Idées pour la suite

- Une troisième collection d'objets de saison.
- Alléger les façades des plus grandes cartes si ça rame sur téléphone.
