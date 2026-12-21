--!strict
-- ⚙️ RÉGLAGES DU JEU
-- Toutes les valeurs sont en studs (1 stud ≈ 28 cm) et en secondes.

local Config = {}

Config.MOUVEMENT = {
	-- Au sol
	VITESSE_MARCHE = 20,
	VITESSE_SPRINT = 30,
	VITESSE_ACCROUPI = 11,
	VITESSE_MAX = 120, -- l'élan ne dépasse jamais cette vitesse
	HAUTEUR_SAUT = 8,
	PERTE_ELAN_SOL = 45, -- vitesse perdue par seconde quand on court plus vite que la normale
	DELAI_BHOP = 0.2, -- après l'atterrissage, on garde tout son élan pendant ce temps (bunny hop)

	-- En l'air
	ACCEL_AIR = 10,
	VITESSE_AIR_CIBLE = 26,
	CONTROLE_AIR = 2.6, -- radians par seconde : à quelle vitesse on peut tourner en l'air
	FROTTEMENT_AIR = 0.12,
	DOUBLE_SAUT_VITESSE = 58,
	TEMPS_COYOTE = 0.12, -- on peut encore faire un saut normal juste après avoir quitté le sol

	-- Glissade (C ou Ctrl en courant)
	GLISSADE_VITESSE_MIN = 18,
	GLISSADE_BONUS = 14,
	GLISSADE_RECHARGE_BONUS = 1.2,
	GLISSADE_FROTTEMENT = 15,
	GLISSADE_PENTE = 0.8, -- accélération dans les descentes
	GLISSADE_FIN = 11,
	GLISSADE_PILOTAGE = 0.9,

	-- Course sur les murs
	MUR_DISTANCE = 3.2,
	MUR_VITESSE_MIN = 28,
	MUR_DUREE_MAX = 1.8,
	MUR_GRAVITE = 0.2,
	MUR_SAUT_ECART = 34,
	MUR_SAUT_HAUT = 50,
	MUR_DELAI_MEME_MUR = 0.7,

	-- Dash (Q)
	DASH_VITESSE = 95,
	DASH_DUREE = 0.14,
	DASH_SORTIE = 44,
	DASH_CHARGES = 2,
	DASH_RECHARGE = 2.2,

	-- Grappin (E)
	GRAPPIN_PORTEE = 170,
	GRAPPIN_ACCEL = 140,
	GRAPPIN_VITESSE_MAX = 105,
	GRAPPIN_DUREE_MAX = 2.4,
	GRAPPIN_RECHARGE = 3.5,
	GRAPPIN_BONUS_SAUT = 36,

	-- Caméra
	FOV_BASE = 80,
	FOV_BONUS_MAX = 22,
	INCLINAISON_MUR = 11,
	BAISSE_CAMERA_GLISSADE = 1.9,
}

Config.PARTIE = {
	DUREE = 8 * 60,
	SCORE_VICTOIRE = 25,
	ENTRACTE = 14,
	DELAI_REAPPARITION = 3,
	PROTECTION = 2,
	VIE_MAX = 100,
	REGEN_DELAI = 5,
	REGEN_PAR_SECONDE = 12,
	SOIN_MONTANT = 50,
	SOIN_RECHARGE = 20,
	HAUTEUR_VIDE = -60, -- tomber sous cette hauteur = éliminé
	DELAI_CREDIT = 8, -- un joueur qui tombe dans le vide est compté pour son dernier agresseur
}

return Config
