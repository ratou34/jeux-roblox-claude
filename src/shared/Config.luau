-- ⚙️ RÉGLAGES DU JEU
-- C'est le fichier à modifier en premier : argent, emplacements, Robux…

local Config = {
	-- Nom de la sauvegarde. Le changer remet la progression de TOUT LE MONDE à zéro.
	NOM_SAUVEGARDE = "LabelTycoon_v1",

	-- Argent au tout début de la partie.
	ARGENT_DE_DEPART = 0,

	-- Nombre d'artistes qui te suivent en même temps (comme des pets).
	EMPLACEMENTS_DE_BASE = 3,
	-- Taille maximum de l'inventaire d'artistes.
	INVENTAIRE_MAX = 60,

	-- Bouton « Promouvoir » : chaque clic rapporte au moins ce montant…
	CLIC_MINIMUM = 1,
	-- …ou ce pourcentage de ton revenu par seconde, si c'est plus.
	CLIC_POURCENTAGE_DU_REVENU = 0.05,
	-- Nombre maximum de clics comptés par seconde (anti-triche).
	CLICS_MAX_PAR_SECONDE = 12,
	-- Game Pass 🤖 Manager : nombre de clics automatiques par seconde (ils ne comptent pas pour le concert).
	AUTO_PROMO_CLICS_PAR_SECONDE = 3,

	-- 🎤 CONCERT DU SERVEUR : tous les clics sur « Promouvoir » des joueurs du serveur remplissent
	-- une barre commune. Pleine, elle donne à chaque joueur présent des minutes de revenus.
	-- L'objectif grandit avec le nombre de joueurs. 0 = désactivé.
	-- (Équilibré : seul, à 4 clics par seconde, environ +60 % de revenus tant qu'on clique.)
	CONCERT_CLICS_PAR_JOUEUR = 400,
	CONCERT_MINUTES = 1,
	CONCERT_MINIMUM = 200,

	-- 💰 ROBUX : remplace les 0 par les ID créés sur le Creator Hub.
	-- Tant qu'un ID vaut 0, l'objet est simplement désactivé dans la boutique.
	GAME_PASS = {
		ARGENT_X2 = 0, -- Tous les revenus x2, pour toujours.
		VIP = 0, -- +2 emplacements d'artistes.
		OREILLE_D_OR = 0, -- Artistes rares, épiques, légendaires… 2 fois plus fréquents.
		TRIPLE_AUDITION = 0, -- Permet de faire 3 auditions d'un coup.
		MANAGER = 0, -- 🤖 « Promouvoir » se fait tout seul (AUTO_PROMO_CLICS_PAR_SECONDE fois par seconde).
	},
	PRODUITS = {
		BOOST_X2 = 0, -- Revenus x2 pendant 15 minutes.
		SAC_D_ARGENT = 0, -- Donne 10 minutes de revenus d'un coup.
		TOUR_DE_ROUE = 0, -- 🎡 Un tour de roue de la chance en plus (utilisable tout de suite).
	},

	-- 🔁 REBIRTH : on recommence à zéro (on garde ses artistes) contre un bonus permanent.
	REBIRTH_BATIMENT_REQUIS = "stade", -- Bâtiment à posséder pour pouvoir faire un rebirth.
	REBIRTH_PRIX_DE_BASE = 100000000, -- Prix du 1er rebirth (100M).
	REBIRTH_PRIX_CROISSANCE = 4, -- Chaque rebirth coûte 4 fois plus cher que le précédent.
	REBIRTH_BONUS_REVENU = 0.5, -- +50 % de revenus par rebirth.
	REBIRTH_EMPLACEMENTS_MAX = 3, -- +1 emplacement aux rebirths 1, 3 et 5.

	-- ✨ FUSION : X artistes identiques donnent 1 version dorée plus forte.
	FUSION_NOMBRE = 5,
	MULTIPLICATEUR_DORE = 6,

	-- ⭐ Chaque jour, un artiste (tiré au hasard, jamais Mythique) rapporte plus : ses revenus sont
	-- multipliés par ce nombre jusqu'à minuit UTC. 1 = désactivé.
	MULTIPLICATEUR_ARTISTE_DU_JOUR = 2,

	-- 🎁 CADEAUX DE TEMPS DE JEU : un cadeau à ouvrir après ces minutes de jeu (dans la même session).
	-- Le cadeau numéro N vaut N/2 minutes de revenus (au moins 1), et au moins N × CADEAU_MINIMUM $.
	CADEAUX_MINUTES = { 5, 10, 15, 25, 40, 60 },
	CADEAU_MINIMUM = 200,

	-- 🎡 ROUE DE LA CHANCE : un tour gratuit toutes les ROUE_HEURES heures (0 = désactivée).
	-- Chaque lot : `minutes` = minutes de revenus offertes, ou `boostMinutes` = boost x2.
	-- `poids` = plus il est grand, plus le lot tombe souvent.
	ROUE_HEURES = 4,
	ROUE_MINIMUM = 300,
	ROUE_LOTS = {
		{ texte = "💵 5 min de revenus", minutes = 5, poids = 35 },
		{ texte = "💵 10 min de revenus", minutes = 10, poids = 25 },
		{ texte = "⚡ Boost x2 (10 min)", boostMinutes = 10, poids = 18 },
		{ texte = "💰 20 min de revenus", minutes = 20, poids = 12 },
		{ texte = "⚡ Boost x2 (30 min)", boostMinutes = 30, poids = 7 },
		{ texte = "🤑 1 HEURE de revenus !", minutes = 60, poids = 3 },
	} :: { { texte: string, minutes: number?, boostMinutes: number?, poids: number } },

	-- 🏆 Compléter la collection d'un casting (découvrir tous ses artistes) rapporte, une seule fois,
	-- ce nombre de minutes de revenus (et au moins 10 fois le prix d'une audition de ce casting).
	MINUTES_COLLECTION_COMPLETE = 5,

	-- 🔁 AUTO-AUDITION : une audition toutes les X secondes tant que tu restes près du casting.
	AUTO_AUDITION_SECONDES = 2.5,
	AUTO_AUDITION_DISTANCE = 25,

	-- 💰 Vendre un artiste rapporte ce nombre de secondes de ses revenus.
	VENTE_SECONDES_DE_REVENU = 30,
	-- … mais jamais plus que cette part du prix de son audition × sa rareté (×1 Commun, ×2 Peu commun…).
	-- Sinon, avec de gros bonus, auditionner puis revendre rapporterait de l'argent à l'infini.
	VENTE_MAX_PART_DU_PRIX = 0.15,

	-- 📰 QUOI DE NEUF : change VERSION à chaque mise à jour, et écris les nouveautés.
	-- Les anciens joueurs verront cette fenêtre une fois à leur prochaine connexion.
	VERSION = "1.1",
	NOUVEAUTES = {
		"🎤 Concert du serveur : cliquez tous sur Promouvoir pour remplir la barre !",
		"💿 Distinctions : vise le Disque d'or, de platine… jusqu'à Légende de la musique !",
		"🏛️ Nouveau : le Casting du Panthéon, après 3 rebirths (5 artistes) !",
		"🎡 Roue de la chance gratuite toutes les 4 heures (à droite) !",
		"🔁 L'auto-audition attend ton argent au lieu de s'arrêter !",
		"🔥 Frénésie : toutes les 13 min, clics x3 pendant 1 min. Bats ton record !",
		"🎆 Revenus x3 à Noël, au Réveillon et au Nouvel An !",
		"❄️ Neige et bonnets de Noël sur ton label en hiver !",
	},

	-- 🎉 WEEK-END : revenus multipliés le samedi et le dimanche (heure UTC). Mets 1 pour désactiver.
	WEEKEND_MULTIPLICATEUR = 2,

	-- 🎆 JOURS DE FÊTE (heure UTC, format "mois-jour") : revenus multipliés toute la journée.
	-- Ne s'ajoute pas au week-end : c'est le plus fort des deux qui compte. Mets {} pour désactiver.
	JOURS_DE_FETE = {
		["12-25"] = "🎄 Noël",
		["12-31"] = "🎆 Réveillon",
		["1-1"] = "🎆 Nouvel An",
		["2-14"] = "💘 Saint-Valentin",
		["10-31"] = "🎃 Halloween",
	} :: { [string]: string },
	FETE_MULTIPLICATEUR = 3,

	-- 👥 BONUS D'AMIS : chaque ami Roblox présent sur le même serveur donne ce bonus de revenus
	-- (0.1 = +10 %), jusqu'à AMIS_MAX amis. Ça donne envie d'inviter ses amis !
	BONUS_PAR_AMI = 0.1,
	AMIS_MAX = 3,

	-- 🏅 BADGES ROBLOX : ils s'affichent sur le profil des joueurs (et donnent envie à leurs amis
	-- de découvrir le jeu). Crée-les sur create.roblox.com, puis mets leurs ID ici ; 0 = désactivé.
	BADGES = {
		PREMIERE_AUDITION = 0, -- Signer son tout premier artiste.
		LEGENDAIRE = 0, -- Signer un artiste Légendaire.
		MYTHIQUE = 0, -- Signer un artiste Mythique.
		PREMIER_REBIRTH = 0, -- Faire son premier rebirth.
		INDEX_COMPLET = 0, -- Découvrir tous les artistes.
		DISQUE_D_OR = 0, -- Obtenir la distinction « Disque d'or » (facultatif).
		LEGENDE = 0, -- Obtenir la distinction « Légende de la musique » (facultatif).
	},

	-- 🏠 BONUS DE GROUPE : les membres de ton groupe Roblox gagnent ce bonus (0.1 = +10 %).
	-- Mets l'ID de ton groupe (le nombre dans l'adresse de sa page) ; 0 = désactivé.
	ID_GROUPE = 0,
	BONUS_GROUPE = 0.1,

	-- 💎 BONUS PREMIUM : les membres Roblox Premium gagnent ce bonus (0.1 = +10 %) ; 0 = désactivé.
	-- Roblox te reverse de l'argent selon le temps que les membres Premium passent dans ton jeu :
	-- leur donner un petit avantage les encourage à rester.
	BONUS_PREMIUM = 0.1,

	-- 💿 DISTINCTIONS : célébrées quand l'argent gagné au total (depuis le début) dépasse ces seuils.
	-- Juste pour la fierté : un grand texte, un message, et la distinction s'affiche dans les stats.
	-- `badge` (facultatif) : le nom d'un badge de BADGES, donné en même temps.
	DISTINCTIONS = {
		{ seuil = 10000, nom = "📀 Premier disque" },
		{ seuil = 1000000, nom = "💿 Disque d'or", badge = "DISQUE_D_OR" },
		{ seuil = 100000000, nom = "💿 Disque de platine" },
		{ seuil = 10000000000, nom = "💎 Disque de diamant" },
		{ seuil = 1000000000000, nom = "🏆 Légende de la musique", badge = "LEGENDE" },
	},

	-- ❄️ NEIGE : il neige autour du joueur pendant ces mois-là (1 = janvier, 12 = décembre).
	-- Mets {} pour ne jamais avoir de neige.
	MOIS_DE_NEIGE = { 12, 1 },

	-- 🍀 HEURE DE CHANCE : régulièrement, tout le serveur a 2 fois plus de chances
	-- d'avoir des artistes Rare ou mieux pendant quelques minutes.
	CHANCE_INTERVALLE_MINUTES = 20,
	CHANCE_DUREE_MINUTES = 3,
	CHANCE_MULTIPLICATEUR = 2,

	-- 🔥 FRÉNÉSIE : régulièrement, les clics sur « Promouvoir » rapportent plus pendant quelques secondes.
	-- Mets FRENESIE_INTERVALLE_MINUTES = 0 pour désactiver.
	FRENESIE_INTERVALLE_MINUTES = 13,
	FRENESIE_DUREE_SECONDES = 60,
	FRENESIE_MULTIPLICATEUR = 3,

	-- 📖 INDEX : chaque artiste différent découvert donne un bonus de revenus.
	BONUS_PAR_DECOUVERTE = 0.02, -- +2 % par artiste découvert.

	-- 🌙 Gains hors ligne : une partie de tes revenus continue quand tu n'es pas là.
	HORS_LIGNE_POURCENTAGE = 0.25,
	HORS_LIGNE_MAX_HEURES = 4,

	-- 🎁 Récompense quotidienne : minutes de revenus offertes, plus la série est longue plus c'est gros.
	JOURNALIER_MINUTES_PAR_JOUR = 3,
	JOURNALIER_SERIE_MAX = 7,
	JOURNALIER_MINIMUM = 250,

	-- 🎟️ CODES PROMO : donne-les sur ton serveur Discord, TikTok, etc.
	-- Écris-les en MAJUSCULES. `argent` = somme fixe, `minutesDeRevenus` = minutes de revenus offertes.
	CODES = {
		LANCEMENT = { argent = 500 },
		MUSIQUE = { minutesDeRevenus = 10 },
		CONCERT = { minutesDeRevenus = 5 },
		-- `finLe` (facultatif) : le code ne marche plus à partir de cette date (heure UTC).
		BONNEANNEE = { minutesDeRevenus = 15, finLe = os.time({ year = 2027, month = 1, day = 16, hour = 0 }) }, -- Pour le Nouvel An.
	} :: { [string]: { argent: number?, minutesDeRevenus: number?, finLe: number? } },

	-- 🧪 Bouton « Argent x10 » pour tester vite. Il n'apparaît QUE dans Roblox Studio,
	-- jamais dans le vrai jeu publié (le serveur le refuse aussi en dehors de Studio).
	BOUTON_TEST_STUDIO = true,

	-- 🔊 SONS : colle ici des ID de sons du Creator Store (ex : "rbxassetid://1234567").
	-- Laisse "" pour aucun son. Les « rbxasset://sounds/… » sont de petits sons fournis avec
	-- Roblox, en attendant mieux : remplace-les par des sons plus « musique » quand tu veux.
	SONS = {
		CLIC = "rbxasset://sounds/clickfast.wav",
		ACHAT = "rbxasset://sounds/electronicpingshort.wav",
		AUDITION = "rbxasset://sounds/clickfast.wav",
		AUDITION_RARE = "rbxasset://sounds/electronicpingshort.wav",
		REBIRTH = "rbxasset://sounds/electronicpingshort.wav",
		FRENESIE = "rbxasset://sounds/electronicpingshort.wav", -- 🔥 début d'une frénésie
		CONCERT = "rbxasset://sounds/electronicpingshort.wav", -- 🎤 concert du serveur réussi
		MUSIQUE_DE_FOND = "",
	},

	-- 🌗 Durée d'une journée complète (jour + nuit) en minutes. 0 = toujours en plein jour.
	DUREE_JOURNEE_MINUTES = 15,

	-- 🛒 Ce que donnent les achats Robux (voir GAME_PASS et PRODUITS plus haut).
	EMPLACEMENTS_BONUS_VIP = 2, -- Emplacements d'artistes en plus avec le Game Pass VIP.
	DUREE_BOOST_SECONDES = 15 * 60, -- Durée du produit « Boost x2 » (15 minutes).
	SAC_D_ARGENT_MINUTES = 10, -- Le « Sac d'argent » donne ces minutes de revenus…
	SAC_D_ARGENT_MINIMUM = 1000, -- …et au moins cette somme.
}

return Config
