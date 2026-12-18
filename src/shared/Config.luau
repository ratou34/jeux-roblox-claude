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
	CLIC_POURCENTAGE_DU_REVENU = 0.15,
	-- Nombre maximum de clics comptés par seconde (anti-triche).
	CLICS_MAX_PAR_SECONDE = 12,

	-- 💰 ROBUX : remplace les 0 par les ID créés sur le Creator Hub.
	-- Tant qu'un ID vaut 0, l'objet est simplement désactivé dans la boutique.
	GAME_PASS = {
		ARGENT_X2 = 0, -- Tous les revenus x2, pour toujours.
		VIP = 0, -- +2 emplacements d'artistes.
		OREILLE_D_OR = 0, -- Artistes rares, épiques, légendaires… 2 fois plus fréquents.
	},
	PRODUITS = {
		BOOST_X2 = 0, -- Revenus x2 pendant 15 minutes.
		SAC_D_ARGENT = 0, -- Donne 10 minutes de revenus d'un coup.
	},

	EMPLACEMENTS_BONUS_VIP = 2,
	DUREE_BOOST_SECONDES = 15 * 60,
	SAC_D_ARGENT_MINUTES = 10,
	SAC_D_ARGENT_MINIMUM = 1000,
}

return Config
