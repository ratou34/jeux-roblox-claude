# 🧪 Guide de test dans Roblox Studio

Le code a été vérifié automatiquement (aucune erreur de syntaxe ni de type),
mais **personne n'y a encore joué dans Roblox**. Voici quoi vérifier, dans l'ordre.
Coche au fur et à mesure, et note tout ce qui cloche.

**Avant de commencer :** ouvre la fenêtre **Output** (onglet **View > Output**).
Les sections 1 à 7 se testent dans Studio ; la section 8 seulement une fois le jeu publié.
Les messages **rouges** sont des erreurs : copie-les et envoie-les à Claude.
Le message jaune « [Sauvegarde] Désactivée… » est normal tant que le jeu n'est pas publié.

## 1. Le démarrage
- [ ] Pendant le chargement, un écran violet « LABEL TYCOON » avec une note qui se balance et une astuce 💡 en bas, puis un fondu.
- [ ] En cliquant sur Play, tu apparais sur un terrain (pas dans le vide).
- [ ] Avec une sauvegarde neuve, un écran « Bienvenue dans ton label ! » explique le jeu ; « C'est parti ! » le ferme.
- [ ] Le panneau à l'entrée affiche « 🎵 TonPseudo Records ».
- [ ] Au-dessus de ta tête : « 🎵 TonPseudo Records » (des ⭐ s'ajoutent après un rebirth, « 👑 VIP » avec le Game Pass VIP).
- [ ] En haut : l'argent (💵 0 $) et le revenu (+0 $/s) ; avec des bonus, le multiplicateur s'affiche à côté (ex. « x2.5 »).
- [ ] Des messages de bienvenue apparaissent en haut de l'écran.
- [ ] Une flèche lumineuse verte va vers le bouton « Garage du label » (GRATUIT).
- [ ] À droite, le bouton 🎁 compte à rebours depuis 5:00.
- [ ] Une allée en pierre va du spawn à la rangée des castings, avec des bancs, des jardinières fleuries et une fontaine à gauche du chemin.
- [ ] Cliquer sur **🎤 PROMOUVOIR** fait monter « +X $ » et une note de musique qui s'envole.
- [ ] Au-dessus du bouton, la barre « 🎤 Concert du serveur : x/400 » se remplit en cliquant ; pleine, elle donne 1 minute de revenus à tout le monde (pour tester vite : bouton gris « 🧪 Concert (test Studio) » en bas à droite).
- [ ] On entend un petit clic en promouvant, et un « ping » à chaque achat (l'option « Sons » les coupe). Si l'Output affiche une erreur de son, remplace la ligne concernée de `SONS` dans `Config` par "".

## 2. Les bâtiments
- [ ] Marcher sur le bouton vert construit le garage avec une animation et des confettis.
- [ ] Tu n'es pas coincé dans le bâtiment : tu es posé juste devant.
- [ ] L'argent augmente tout seul chaque seconde.
- [ ] Le bouton du bâtiment suivant apparaît (Coin micro, 100 $).
- [ ] Sous l'argent, une barre montre le % vers le prochain bâtiment ; quand tu as assez, elle devient jaune, rebondit et affiche « prêt ! ✅ ».
- [ ] S'il manque de l'argent, un message « Il te manque … (environ N min de revenus) » s'affiche.

## 3. Les auditions
- [ ] Après le garage, la machine « Casting de quartier » apparaît devant toi.
- [ ] Les chances de chaque artiste sont écrites au-dessus : ❓ devant ceux pas encore découverts, ✅ devant les autres (mis à jour juste après l'audition). Un casting complet affiche « 🏆 Complet ! » à côté de son prix.
- [ ] En t'approchant, « Auditionner (40 $) » apparaît : appuie sur **E**.
- [ ] Une carte « ? » tremble puis révèle l'artiste obtenu, au centre de l'écran.
- [ ] L'artiste te **suit** comme un pet, avec son nom et son instrument.
- [ ] Un Légendaire a un contour doré qui tourne, un Mythique un contour arc-en-ciel (sur la carte, dans l'inventaire et dans l'index).
- [ ] Touche **F** au casting : « Lancer l'auto » fait une audition toutes les 2,5 s. Une carte Légendaire ou Mythique reste affichée au moins 4 s (pas remplacée par un Commun).
- [ ] Sans assez d'argent, l'auto se met en pause (« ⏳ Auto-audition en pause (il manque …) », un seul message) et reprend toute seule quand l'argent revient.
      Elle s'arrête si tu t'éloignes, si tu n'as plus d'argent ou si tu réappuies sur F.

## 4. Le menu à gauche
- [ ] Sur ordinateur, les boutons et les cartes d'artistes grossissent un peu au survol de la souris.
- [ ] Sur ordinateur, les touches **1 à 7** ouvrent/ferment les fenêtres du menu (le chiffre est écrit sur chaque bouton), mais pas quand tu écris dans le chat. La touche **P** fait « Promouvoir ».
- [ ] 🎮 Avec une manette branchée (facultatif) : **R1** fait Promouvoir, et près d'un casting **X** fait une audition sans déclencher Promouvoir en même temps. Le bouton affiche « (R1) ».
- [ ] Il n'y a pas de barre d'inventaire Roblox en bas de l'écran (le jeu n'utilise pas d'outils).
- [ ] 📸 La touche **H** cache toute l'interface (mode photo) ; un 2e appui la réaffiche.
- [ ] **🎵 Artistes** : tes artistes ; cliquer sur une carte équipe/retire l'artiste.
- [ ] « ⭐ Équiper les meilleurs » marche.
- [ ] ⭐ Artiste du jour : 20 s après l'arrivée, un message l'annonce ; le message dit dans quel casting le trouver ; s'il est dans ton label, sa carte affiche « ⭐ » et un revenu doublé (dans l'Index aussi, son nom a une ⭐).
- [ ] 💰 puis « +X $ ? » vend un artiste et donne exactement la somme affichée.
- [ ] « 🧹 Vendre doublons » : le 1er clic annonce combien d'artistes partiront et pour combien (« +X $ ? »), le 2e clic vend les Communs et Peu communs en double : il reste 1 exemplaire de chacun, et les équipés, les dorés et les Rares ou mieux ne bougent pas.
- [ ] Avec 5 exemplaires normaux du même artiste, un bouton « ✨5→1 » apparaît et donne un artiste doré (le message dit combien il rapporte par seconde).
- [ ] **🎯 Objectifs** : 3 quêtes du jour (📅, sur fond bleu) sont en haut de la liste, sous « 📅 Nouvelles quêtes du jour dans … » (elles changent à 1 h du matin en hiver, heure de Paris).
- [ ] **🎯 Objectifs** : « Réclamer » donne de l'argent, avec une petite pluie de billets autour de ton argent ; un point rouge apparaît sur le bouton quand il y a quelque chose à réclamer. Réclamer trop tôt affiche la progression (« Pas encore terminée ! (3/10) »).
- [ ] **📖 Index** : les artistes découverts sont en couleur, les autres en « ??? ». Les artistes sont rangés par casting (« 🎤 Casting de quartier : 2/4 », ✅ quand il est complet) ; découvrir le dernier artiste d'un casting affiche « 🏆 Collection complète » et donne une prime et chaque carte montre sa rareté et sa chance (ex. « Rare • 15 % »).
- [ ] **🛒 Boutique** : les boutons affichent « Bientôt » (normal tant que les ID valent 0) ; un clic explique quoi faire (message réservé à Studio).
      Pour tester de vrais achats, suis la liste « Pour vérifier que les achats marchent » dans [PUBLIER.md](PUBLIER.md).
- [ ] **🎟️ Codes** : le code `LANCEMENT` donne 500 $, une 2e fois il est refusé. La touche Entrée valide aussi le code.
- [ ] **⚙️ Options** : mettre « Flèche guide » sur NON cache la flèche ; « Artistes des autres joueurs » sur NON cache leurs pets.
- [ ] **⚙️ Options** : « Vente auto des doublons » sur « Communs » : un Commun déjà découvert est vendu tout de suite (la carte affiche « 🤖 Vendu : +… »).
- [ ] **⚙️ Options** : en bas, « Tes statistiques » affiche le détail du multiplicateur (Rebirths, Index, Boost…), l'argent gagné, les artistes découverts (x/34), les collections complètes (x/7), ton meilleur artiste, les jours de suite, les auditions, le temps de jeu… (tout est lisible, rien n'est coupé en bas).

## 5. Tester toute la progression vite
- [ ] Clique plusieurs fois sur **🧪 Argent x10 (test Studio)** en bas à droite.
- [ ] Achète tous les bâtiments jusqu'au **Stade géant** : vérifie qu'ils s'affichent bien
      (pas de bâtiment qui flotte, qui traverse un autre ou qui est tourné à l'envers).
      La scène (« LIVE »), l'usine (« VINYLES ») et le stade (« STADE ») ont leur enseigne.
- [ ] Les 5 premières machines de casting apparaissent au fur et à mesure.
- [ ] Avec la **Scène de concert**, tes artistes équipés dansent dessus, devant un public qui saute.
- [ ] Dès que le rebirth est possible, un message « 🔁 Rebirth disponible ! » apparaît et le bouton 🔁 rebondit.
- [ ] **🔁 Rebirth** : avec le stade et 100M $, le rebirth remet le terrain à zéro,
      tu gardes tes artistes, et un grand « REBIRTH 1 ! » s'affiche.
- [ ] Après 1 rebirth, acheter le Jet privé fait apparaître un 6e casting rose : le **Casting cosmique**
- [ ] Après 3 rebirths, acheter la Statue fait apparaître un 7e casting blanc : le **Casting du Panthéon** (2 Md), entre deux colonnes de marbre. Les 7 machines tiennent sur le terrain sans dépasser des bords.
- [ ] Le Casting cosmique a des étoiles lumineuses autour de son enseigne ; la Statue de la gloire porte le nom de ton label en lettres d'or.
- [ ] Avant un rebirth, le panneau 🔁 dit quel casting il débloque (au 1er et au 3e) ; l'Index affiche « 🔒 après N rebirths » pour ces castings.
- [ ] Les castings pas encore débloqués sont remplacés par un socle gris « 🔒 Casting … » qui dit quoi construire (et combien de rebirths). Le socle disparaît quand le vrai casting apparaît.
      (sans rebirth, un message dit qu'il viendra après le premier rebirth).

## 6. Les événements (pour tester vite, change les valeurs dans `src/shared/Config.luau`)
- [ ] 🎁 À zéro, le bouton cadeau devient vert « Ouvrir ! » et donne de l'argent (`CADEAUX_MINUTES = { 1, 2, 3 }`) ; le message dit dans combien de minutes arrive le suivant, et « le dernier de la session » après le 3e.
- [ ] 🎡 Le bouton « 🎡 Tourner ! » (sous le cadeau, au-dessus sur téléphone) fait défiler les lots puis s'arrête ; le gain arrive avec la pluie de billets, puis le bouton affiche « 🎡 3 h 59 ». (Pour retester : `ROUE_HEURES = 0.01` dans Config, soit 36 secondes.)
- [ ] 🍀 Un bandeau « Heure de chance » apparaît sous l'argent pendant 3 minutes (`CHANCE_INTERVALLE_MINUTES = 1`).
- [ ] 🔥 Le bouton Promouvoir devient rouge « 🔥 x3 • 60 s » et chaque clic rapporte 3 fois plus, avec un « ping » au début (pour tester tout de suite : bouton gris « 🧪 Frénésie (test Studio) » en bas à droite). À la fin, une notification donne le bilan : « 🔥 Frénésie terminée : 42 clics, +1.2K $ ! ».
- [ ] ❄️ En décembre et en janvier, les artistes qui te suivent portent un bonnet de Noël (sauf Légendaires et Mythiques), de la neige tombe (l'option « Neige » la coupe) et un sapin lumineux se dresse à droite du spawn.
- [ ] 🎉 Le samedi et le dimanche, un bandeau rose « Week-end : revenus x2 » s'affiche et les revenus sont doublés.
- [ ] 🎆 Un jour de fête, le bandeau devient « 🎆 Nouvel An : revenus x3 ! » et des feux d'artifice éclatent dans le ciel (pour tester : bouton gris « 🧪 Fête oui/non (test) » en bas à droite ; un 2e clic l'arrête).
- [ ] 🌗 Le jour et la nuit alternent (une journée dure 15 minutes) ; la nuit, enseignes, vitrines et lampadaires s'allument.

## 7. Téléphone et multijoueur
- [ ] **Téléphone** : onglet **Test > Device**, choisis un téléphone. Le menu devient 2 colonnes d'emojis
      en haut à gauche et ne gêne pas le joystick.
- [ ] Le grand panneau du classement est en face des terrains, de l'autre côté de la route
      (dans Studio, il affiche « disponible une fois le jeu publié »).
- [ ] Test à plusieurs : onglet **Test**, choisis 2 joueurs puis **Start** : chacun a son terrain
      et voit les artistes de l'autre. Un artiste Légendaire ou Mythique est annoncé à l'autre joueur.

## 8. Après publication
- [ ] Quitter puis revenir : l'argent, les bâtiments et les artistes sont toujours là, et les options mises sur NON (⚙️ Options) le restent.
- [ ] Revenir après une absence : message « Pendant ton absence, ton label a gagné … ».
- [ ] Revenir le lendemain : un grand « 🎁 JOUR 2 ! » apparaît et la récompense quotidienne est donnée.
- [ ] Rester connecté à minuit UTC (1 h du matin à Paris en hiver) : « 🌅 Nouveau jour », le nouvel artiste du jour et la récompense quotidienne arrivent sans se reconnecter.
- [ ] Avec un ami Roblox sur le même serveur : chacun reçoit « 👥 Ton ami … est là : +10 % de revenus ! »,
      et les statistiques (⚙️ Options) montrent « Amis x1.1 ». (Pas testable dans Studio : les faux joueurs ne sont pas amis.)
- [ ] ⚙️ Options > **📨 Inviter des amis** ouvre la fenêtre d'invitation de Roblox (dans Studio : « pas disponibles ici »). Seul sur le serveur, un rappel « 📨 Invite tes amis » apparaît une fois après 10 minutes.
- [ ] (Si tu as créé les badges) Ta première audition donne le badge « Premier contrat » : une petite fenêtre Roblox l'annonce.
- [ ] (Si tu as réglé `ID_GROUPE`) Membre du groupe : les statistiques montrent « Groupe x1.1 ». Sinon, un rappel « 🏠 Rejoins notre groupe » apparaît une fois après 7 minutes.
- [ ] 💎 La boutique se termine par la ligne « 💎 Roblox Premium ». Avec un compte abonné (Premium, ou « Roblox Plus » s'il a été renommé), elle affiche « ✅ Actif » et les statistiques montrent « 💎 Premium x1.1 ». Si un abonné ne voit pas le bonus, mets `BONUS_PREMIUM = 0` dans `Config` en attendant.
- [ ] (Si tu as créé le Game Pass 🤖 Manager) Après l'achat, ton argent monte plus vite sans cliquer : 3 clics « Promouvoir » par seconde sont ajoutés à tes revenus.
