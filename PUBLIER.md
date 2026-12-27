# 🚀 Publier Label Tycoon et gagner des Robux

Ce guide explique, étape par étape, comment mettre le jeu en ligne sur Roblox
et activer la boutique. Prends ton temps : fais une étape, vérifie, puis passe à la suivante.

> ⚠️ Avant de publier, fais le tour de [GUIDE_DE_TEST.md](GUIDE_DE_TEST.md) dans Studio.
> Un jeu qui plante au premier essai perd ses joueurs tout de suite.

---

## Étape 1 : publier le jeu (en privé d'abord)

1. Ouvre `LabelTycoon.rbxlx` dans Roblox Studio.
2. **File > Publish to Roblox** (ou **Publish to Roblox As…**) → **Create new experience**.
3. Donne un nom (par exemple « 🎵 Label Tycoon ») et choisis le genre **Simulation** ou **Tycoon**.
4. Le jeu est publié en **privé** : toi seul peux y jouer. C'est parfait pour tester.

## Étape 2 : régler le jeu

Dans Studio, **Home > Game Settings** :

- **Security** : active **Enable Studio Access to API Services**
  (la sauvegarde et le classement marcheront aussi quand tu testes dans Studio).
- **Places** (ou sur le Creator Hub, dans les réglages de la place) : mets le
  **nombre maximum de joueurs à 6**. Il y a 6 terrains par serveur : un 7e joueur n'aurait pas de terrain.

## Étape 3 : tester le jeu publié

1. Sur la page du jeu, clique sur **Jouer**.
2. Gagne un peu d'argent, construis 2 bâtiments, passe 2 auditions.
3. Quitte, attends 1 minute, puis reviens : tout doit être sauvegardé, avec le message
   « Pendant ton absence, ton label a gagné… ».

Si quelque chose ne marche pas, note le message d'erreur (dans le jeu : touche **F9** pour voir la console).

## Étape 4 : créer les Game Pass et les produits

Sur le [Creator Hub](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Monetization**.

### Les Game Pass (achetés une seule fois, pour toujours)

| Nom à donner | Ce qu'il fait | Prix conseillé | Ligne dans `Config.luau` |
| --- | --- | --- | --- |
| 💵 Argent x2 | Tous les revenus doublés | 199 à 399 R$ | `ARGENT_X2` |
| 👑 VIP | +2 artistes équipés | 149 à 299 R$ | `VIP` |
| 👂 Oreille d'or | Artistes rares x2 | 249 à 499 R$ | `OREILLE_D_OR` |
| 🎤 Triple audition | 3 auditions d'un coup (touche R) | 99 à 199 R$ | `TRIPLE_AUDITION` |
| 🤖 Manager | Promouvoir se fait tout seul (3 clics/s) | 149 à 299 R$ | `MANAGER` |

### Les produits (achetables plusieurs fois)

| Nom à donner | Ce qu'il fait | Prix conseillé | Ligne dans `Config.luau` |
| --- | --- | --- | --- |
| ⚡ Boost x2 | Revenus x2 pendant 15 minutes | 29 à 49 R$ | `BOOST_X2` |
| 💰 Sac d'argent | 10 minutes de revenus d'un coup | 19 à 39 R$ | `SAC_D_ARGENT` |
| 🎡 Tour de roue | Un tour de roue de la chance en plus | 15 à 29 R$ | `TOUR_DE_ROUE` |

Pour chacun : crée-le, mets une image (même simple), un prix, puis **copie son ID**
(le grand nombre dans l'adresse de la page, ou dans le menu « … » > Copy Asset ID).

## Étape 5 : mettre les ID dans le jeu

1. Dans Studio, ouvre **ReplicatedStorage > Shared > Config**.
2. Remplace les `0` par tes ID, par exemple :
   ```lua
   GAME_PASS = {
       ARGENT_X2 = 123456789,
       VIP = 234567890,
       OREILLE_D_OR = 345678901,
       TRIPLE_AUDITION = 456789012,
       MANAGER = 789012345,
   },
   PRODUITS = {
       BOOST_X2 = 567890123,
       SAC_D_ARGENT = 678901234,
       TOUR_DE_ROUE = 890123456,
   },
   ```
3. **File > Publish to Roblox** pour mettre à jour le jeu.
4. Dans le jeu, ouvre **🛒 Boutique** : les boutons affichent maintenant le prix en Robux.

> 💡 Les achats faits dans Studio sont des faux achats de test : tu ne paies rien.

**Pour vérifier que les achats marchent** (dans Studio, avec l'accès aux API activé à l'étape 2) :
- [ ] Achète le **Boost x2** : le message « ⚡ Boost x2 activé ! » apparaît, l'aura dorée aussi, et tes revenus doublent.
- [ ] Achète le **Sac d'argent** : ton argent augmente d'un coup.
- [ ] Achète un **Game Pass** (par exemple VIP) : « 🙏 Merci pour ton achat ! » et le badge 👑 VIP au-dessus de ta tête.
- [ ] Quitte puis relance : le Game Pass est toujours actif, et l'argent du sac est toujours là.

> 🛡️ Le jeu suit la méthode conseillée par Roblox : une récompense est sauvegardée **avant**
> que l'achat soit confirmé, et n'est jamais donnée deux fois. Si la sauvegarde est en panne,
> Roblox redonne l'achat plus tard : le joueur ne perd jamais ses Robux.

### Bonus : des badges (facultatif, mais conseillé)

Les badges s'affichent sur le profil des joueurs : leurs amis les voient et découvrent ton jeu.
1. Sur **create.roblox.com**, ouvre ton jeu > **Engagement > Badges > Create a Badge**
   (une image carrée, un nom et une description).
2. Crée ces 5 badges et copie leur ID dans **Config > `BADGES`** :
   - `PREMIERE_AUDITION` : « Premier contrat » (signer son premier artiste)
   - `LEGENDAIRE` : « Star en vue » (signer un artiste Légendaire)
   - `MYTHIQUE` : « Légende vivante » (signer un artiste Mythique)
   - `PREMIER_REBIRTH` : « Nouveau départ » (faire son premier rebirth)
   - `INDEX_COMPLET` : « Collectionneur » (découvrir tous les artistes)
   - Facultatifs : `DISQUE_D_OR` : « Disque d'or » (1M $ gagnés au total) et
     `LEGENDE` : « Légende de la musique » (1T $ gagnés au total).
     Roblox offre quelques créations de badges gratuites par jour, ensuite elles coûtent des Robux :
     si besoin, crée ces deux-là un autre jour.
3. **File > Publish to Roblox** pour mettre à jour le jeu.

### Bonus : un groupe Roblox (facultatif, mais conseillé)

Un groupe permet aux joueurs de suivre ton jeu (annonces, mises à jour).
1. Sur roblox.com, **Communautés > Créer** (cela coûte quelques Robux).
2. Copie l'ID du groupe : c'est le nombre dans l'adresse de sa page.
3. Mets-le dans **Config > `ID_GROUPE`** : les membres gagnent alors **+10 % de revenus**,
   et les autres joueurs voient une fois « 🏠 Rejoins notre groupe Roblox ».
4. **File > Publish to Roblox** pour mettre à jour le jeu.

## Étape 6 : rendre le jeu public

1. Remplis le **questionnaire de maturité** (Creator Hub > ton jeu > **Questionnaire** / Maturity).
   Roblox l'exige avant qu'un jeu soit public. Ce jeu n'a ni violence ni contenu choquant.
2. Ajoute une **icône** (512×512) et 2 ou 3 **miniatures** (1920×1080). Astuce : en jeu, la touche **H** cache toute l'interface (mode photo). Prends des captures d'écran
   de ton label la nuit, d'un concert, d'une carte d'audition Mythique…
3. Écris une **description**. Exemple :

   > 🎵 Crée ton label de musique et deviens une légende !
   > 🏗️ Construis ton empire, du garage jusqu'au stade géant.
   > 🎤 Passe des auditions et signe des artistes, du Commun au MYTHIQUE.
   > ✨ Fusionne tes artistes en version dorée, fais des rebirths et grimpe au classement !
   > 👥 Joue avec tes amis : +10 % de revenus par ami !
   > 🎟️ Code : LANCEMENT

4. Dans les réglages d'accès (**Access** / Permissions), passe le jeu en **Public**.

## Étape 7 : faire venir des joueurs

- Donne des **codes promo** (dans `Config.luau`, partie `CODES`) sur TikTok, YouTube ou Discord.
  Codes déjà prêts : `LANCEMENT`, `MUSIQUE`, `CONCERT` et `BONNEANNEE` (15 minutes de revenus, pour le Nouvel An : il expire le 16 janvier 2027 grâce à `finLe`, que tu peux ajouter à n'importe quel code).
- Les premiers jours, invite tes amis : plus il y a de joueurs, plus Roblox montre le jeu.
  Le jeu aide : chaque ami présent donne **+10 % de revenus**, et le bouton **📨 Inviter des amis**
  (dans ⚙️ Options) ouvre directement la fenêtre d'invitation de Roblox.
- **Profite des fêtes** : le jeu donne déjà **revenus x3** à Noël, au Réveillon (31/12) et au Nouvel An (1/1),
  et **x2** chaque week-end. Publier juste avant le 31 décembre est un bon moment : annonce-le dans tes vidéos
  (« revenus x3 pour le Nouvel An ! »). Tu peux ajouter tes propres dates dans `JOURS_DE_FETE` (Config).
- **Joueurs du monde entier** : le jeu est en français, mais la plupart des joueurs Roblox parlent
  d'autres langues. Dans le Creator Hub (ton jeu > **Localization**), indique le **français** comme
  langue source et active la **traduction automatique** (anglais, espagnol, portugais…).
  Roblox traduit alors une bonne partie des textes. Traduis aussi toi-même le **nom** et la
  **description** du jeu en anglais (au même endroit) : c'est ce que les joueurs voient en premier.
- Le jeu donne aussi **+10 % de revenus aux membres Roblox Premium** (`BONUS_PREMIUM`) : Roblox te reverse
  des Robux selon le temps qu'ils passent dans ton jeu (« Engagement-Based Payouts »), même sans achat.
- Plus tard, tu pourras faire de la **publicité** (Ads Manager du Creator Hub) avec quelques Robux.
- Mets à jour souvent (nouveaux artistes, événements) : les joueurs reviennent pour les nouveautés.
  À chaque mise à jour, change `VERSION` et la liste `NOUVEAUTES` dans `Config.luau` :
  les anciens joueurs verront une fenêtre « 📰 Quoi de neuf ? » à leur retour.

## 💸 Et l'argent ?

- Quand un joueur achète un Game Pass ou un produit, tu reçois des Robux (Roblox garde une partie).
- Les Robux gagnés arrivent sur ton compte après un délai de quelques jours (« en attente »).
- Pour échanger des Robux contre de vrais euros, Roblox a un programme appelé **DevEx**.
  Il a des conditions (âge minimum, montant minimum de Robux gagnés, compte vérifié…) :
  lis la page officielle **Developer Exchange** de Roblox, et si tu es mineur, fais-le avec un parent.

## ✅ Récapitulatif

- [ ] Jeu testé dans Studio avec le guide de test
- [ ] Publié en privé et testé en ligne (sauvegarde OK)
- [ ] 6 joueurs maximum par serveur
- [ ] Game Pass et produits créés, ID mis dans `Config`, jeu republié
- [ ] (Facultatif) Badges créés et ID mis dans `Config > BADGES`
- [ ] (Facultatif) Groupe Roblox créé et `ID_GROUPE` réglé dans `Config`
- [ ] (Facultatif) Vrais sons et musique choisis (voir « Ajouter des sons et de la musique » dans le README)
- [ ] Bonus 💎 Premium vérifié (Roblox renomme l'abonnement « Roblox Plus » : le bonus doit toujours marcher)
- [ ] Codes promo choisis (et `finLe` réglé pour les codes d'événement)
- [ ] Traduction automatique activée (Creator Hub > Localization)
- [ ] Questionnaire de maturité rempli
- [ ] Icône, miniatures et description
- [ ] Jeu passé en public
