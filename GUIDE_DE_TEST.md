# 🧪 Guide de test dans Roblox Studio

Le code a été vérifié automatiquement (aucune erreur de syntaxe ni de type),
mais **personne n'y a encore joué dans Roblox**. Voici quoi vérifier, dans l'ordre.
Coche au fur et à mesure, et note tout ce qui cloche.

**Avant de commencer :** ouvre la fenêtre **Output** (onglet **View > Output**).
Les messages **rouges** sont des erreurs : copie-les et envoie-les à Claude.
Le message jaune « [Sauvegarde] Désactivée… » est normal tant que le jeu n'est pas publié.

## 1. Le démarrage
- [ ] En cliquant sur Play, tu apparais sur un terrain (pas dans le vide).
- [ ] Le panneau à l'entrée affiche « 🎵 TonPseudo Records ».
- [ ] En haut : l'argent (💵 0 $) et le revenu (+0 $/s).
- [ ] Des messages de bienvenue apparaissent en haut de l'écran.
- [ ] Une flèche lumineuse verte va vers le bouton « Garage du label » (GRATUIT).

- [ ] Avec une sauvegarde neuve, un écran « Bienvenue dans ton label ! » explique le jeu ; « C'est parti ! » le ferme.

## 2. Les bâtiments
- [ ] Marcher sur le bouton vert construit le garage avec une petite animation.
- [ ] L'argent augmente tout seul chaque seconde.
- [ ] Le bouton du bâtiment suivant apparaît (Coin micro, 100 $).
- [ ] S'il manque de l'argent, un message « Il te manque … » s'affiche.

## 3. Les auditions
- [ ] Après le garage, la machine « Casting de quartier » apparaît devant toi.
- [ ] Les chances de chaque artiste sont écrites au-dessus.
- [ ] En t'approchant, « Auditionner (40 $) » apparaît : appuie sur **E**.
- [ ] Une carte avec l'artiste obtenu s'affiche au centre de l'écran.
- [ ] L'artiste te **suit** comme un pet, avec son nom au-dessus.
- [ ] Touche **F** au casting : « Lancer l'auto » fait une audition toutes les 2,5 s. Elle s'arrête si tu t'éloignes, si tu n'as plus d'argent ou si tu réappuies sur F.

## 4. Le menu à gauche
- [ ] **🎵 Artistes** : tes artistes, cliquer sur une carte équipe/retire l'artiste.
- [ ] « ⭐ Équiper les meilleurs » marche.
- [ ] 💰 puis « Vendre ? » vend un artiste et donne un peu d'argent.
- [ ] Avec 5 exemplaires normaux du même artiste, un bouton « ✨5→1 » apparaît et donne un artiste doré.
- [ ] **🎯 Objectifs** : 3 quêtes du jour (📅, sur fond bleu) sont en haut de la liste, et changent chaque jour.
- [ ] **🎯 Objectifs** : « Réclamer » donne de l'argent ; un point rouge apparaît quand un objectif est fini.
- [ ] **📖 Index** : les artistes découverts sont en couleur, les autres en « ??? ».
- [ ] **🛒 Boutique** : les boutons affichent « Bientôt » (normal tant que les ID valent 0).
- [ ] **🎟️ Codes** : le code `LANCEMENT` donne 500 $, une 2e fois il est refusé.
- [ ] **⚙️ Options** : en bas, « Tes statistiques » affiche l'argent gagné, les auditions, le temps de jeu…
- [ ] **⚙️ Options** : mettre « Flèche guide » sur NON cache la flèche ; « Artistes des autres joueurs » sur NON cache leurs pets.
- [ ] Avec la **Scène de concert** construite, tes artistes équipés dansent dessus, avec leur instrument.
- [ ] Pendant une audition, la carte « ? » tremble avant de montrer l'artiste.
- [ ] 🍀 Toutes les 20 minutes, un bandeau « Heure de chance » apparaît sous l'argent pendant 3 minutes (pour tester plus vite, mets `CHANCE_INTERVALLE_MINUTES = 1` dans Config).

- [ ] À droite, le bouton 🎁 compte 5:00 ; à zéro il devient vert « Ouvrir ! » et donne de l'argent (pour tester vite, mets `CADEAUX_MINUTES = { 1, 2, 3 }` dans Config).

- [ ] **Téléphone** : dans Studio, onglet Test > Device, choisis un téléphone. Le menu devient 2 colonnes d'emojis en haut à gauche et ne gêne pas le joystick.

## 5. Tester toute la progression vite
- [ ] Après 1 rebirth, acheter le Jet privé fait apparaître un 6e casting rose : le **Casting cosmique** (sans rebirth, un message dit qu'il viendra après le premier rebirth).
- [ ] Clique plusieurs fois sur **🧪 Argent x10 (test Studio)** en bas à droite.
- [ ] Achète tous les bâtiments jusqu'au **Stade géant** : vérifie qu'ils s'affichent bien
      (pas de bâtiment qui flotte, qui traverse un autre ou qui est tourné à l'envers).
- [ ] Les 5 machines de casting apparaissent au fur et à mesure.
- [ ] **🔁 Rebirth** : avec le stade et 100M $, le rebirth remet le terrain à zéro,
      tu gardes tes artistes, et un grand « REBIRTH 1 ! » s'affiche.

## 6. Le reste
- [ ] Le jour et la nuit alternent (une journée dure 15 minutes).
- [ ] Le grand panneau du classement est en face des terrains, de l'autre côté de la route
      (dans Studio, il affiche « disponible une fois le jeu publié »).
- [ ] Test à plusieurs : onglet **Test**, choisis 2 joueurs puis **Start** : chacun a son terrain
      et voit les artistes de l'autre.

## 7. Après publication
- [ ] Quitter puis revenir : l'argent, les bâtiments et les artistes sont toujours là.
- [ ] Revenir après une absence : message « Pendant ton absence, ton label a gagné … ».
