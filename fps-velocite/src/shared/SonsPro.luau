--!strict
-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/choisir_sons.py — ne pas modifier à la main.
-- Les sons du jeu, pris dans la bibliothèque « Pro Sound Effects » que Roblox offre à tous
-- les jeux (rien à importer). debut / duree : le morceau utile, en secondes.
-- coupe : le morceau s'arrête avant la fin du son, il faut l'éteindre en douceur.

export type Variante = { id: number, debut: number, duree: number, volume: number, coupe: boolean }

local sons: { [string]: { Variante } } = {
	pulsar_tir = {
		{ id = 9116337462, debut = 0.000, duree = 1.100, volume = 0.400, coupe = true },
		{ id = 9116337104, debut = 0.002, duree = 1.100, volume = 0.913, coupe = false },
		{ id = 9116343569, debut = 0.000, duree = 1.100, volume = 0.938, coupe = true },
		{ id = 9116343230, debut = 0.000, duree = 1.100, volume = 0.462, coupe = true },
	},
	eventail_tir = {
		{ id = 9112910543, debut = 0.000, duree = 1.200, volume = 0.853, coupe = true },
		{ id = 9112912106, debut = 0.002, duree = 1.200, volume = 0.932, coupe = false },
		{ id = 9112910526, debut = 0.000, duree = 1.200, volume = 0.870, coupe = false },
		{ id = 9112912168, debut = 0.002, duree = 1.200, volume = 0.896, coupe = false },
		{ id = 9112910429, debut = 0.002, duree = 1.197, volume = 0.912, coupe = false },
	},
	aiguille_tir = {
		{ id = 9118173988, debut = 0.000, duree = 1.576, volume = 2.069, coupe = false },
		{ id = 9118174272, debut = 0.000, duree = 1.591, volume = 2.064, coupe = false },
		{ id = 9118173739, debut = 0.000, duree = 1.576, volume = 2.057, coupe = false },
		{ id = 9118173992, debut = 0.000, duree = 1.591, volume = 2.098, coupe = false },
		{ id = 9118173999, debut = 0.000, duree = 1.576, volume = 2.105, coupe = false },
		{ id = 9118174270, debut = 0.000, duree = 1.586, volume = 2.059, coupe = false },
	},
	comete_tir = {
		{ id = 9117895522, debut = 0.107, duree = 0.968, volume = 0.215, coupe = false },
		{ id = 9117897320, debut = 0.212, duree = 0.933, volume = 0.225, coupe = false },
	},
	explosion = {
		{ id = 9114086455, debut = 0.000, duree = 2.150, volume = 0.853, coupe = false },
		{ id = 9114086583, debut = 0.002, duree = 1.796, volume = 0.864, coupe = false },
		{ id = 9114086424, debut = 0.002, duree = 2.200, volume = 1.008, coupe = true },
		{ id = 9114086405, debut = 0.002, duree = 2.200, volume = 1.169, coupe = false },
	},
	recharge_sortie = {
		{ id = 9116347793, debut = 0.346, duree = 0.282, volume = 0.193, coupe = false },
		{ id = 9116348209, debut = 1.075, duree = 0.282, volume = 0.183, coupe = false },
	},
	recharge_entree = {
		{ id = 9116347641, debut = 1.768, duree = 0.277, volume = 0.295, coupe = false },
		{ id = 9116347612, debut = 0.221, duree = 0.287, volume = 0.164, coupe = false },
	},
	recharge_culasse = {
		{ id = 9116357621, debut = 0.022, duree = 0.500, volume = 0.227, coupe = true },
		{ id = 9116357355, debut = 0.017, duree = 0.500, volume = 0.312, coupe = false },
	},
	recharge_verrou = {
		{ id = 9116357383, debut = 0.117, duree = 0.469, volume = 0.796, coupe = false },
		{ id = 9116357348, debut = 0.127, duree = 0.479, volume = 1.184, coupe = false },
	},
	recharge_pompe = {
		{ id = 9112913564, debut = 0.000, duree = 0.459, volume = 0.520, coupe = false },
		{ id = 9112913483, debut = 0.000, duree = 0.500, volume = 0.518, coupe = false },
		{ id = 9112913049, debut = 0.000, duree = 0.414, volume = 0.618, coupe = false },
		{ id = 9112913280, debut = 0.000, duree = 0.500, volume = 0.542, coupe = true },
	},
	recharge_cartouche = {
		{ id = 9117396156, debut = 0.037, duree = 0.150, volume = 0.557, coupe = false },
		{ id = 9117396464, debut = 0.581, duree = 0.160, volume = 0.619, coupe = false },
		{ id = 9112911339, debut = 0.002, duree = 0.200, volume = 0.326, coupe = false },
	},
	recharge_roquette = {
		{ id = 9116727889, debut = 0.092, duree = 0.800, volume = 0.364, coupe = true },
		{ id = 9116724437, debut = 0.017, duree = 0.778, volume = 0.405, coupe = false },
	},
	changer_arme = {
		{ id = 9114702107, debut = 0.000, duree = 0.404, volume = 0.153, coupe = false },
		{ id = 9114702116, debut = 0.057, duree = 0.450, volume = 0.256, coupe = true },
	},
	vide = {
		{ id = 9117028855, debut = 0.002, duree = 0.120, volume = 0.447, coupe = false },
		{ id = 9117029050, debut = 0.007, duree = 0.120, volume = 0.518, coupe = false },
	},
	impact = {
		{ id = 9113632382, debut = 0.032, duree = 0.364, volume = 0.178, coupe = false },
		{ id = 9120483953, debut = 0.000, duree = 0.364, volume = 0.164, coupe = false },
		{ id = 9113632067, debut = 0.172, duree = 0.400, volume = 0.256, coupe = true },
		{ id = 9113632523, debut = 0.112, duree = 0.400, volume = 0.164, coupe = true },
	},
	sifflement = {
		{ id = 9118168273, debut = 0.000, duree = 0.300, volume = 0.276, coupe = false },
		{ id = 9118168585, debut = 0.002, duree = 0.300, volume = 0.232, coupe = false },
		{ id = 9118168291, debut = 0.007, duree = 0.300, volume = 0.277, coupe = false },
		{ id = 9118168320, debut = 0.017, duree = 0.294, volume = 0.235, coupe = false },
	},
	touche = {
		{ id = 9119717971, debut = 0.002, duree = 0.080, volume = 1.452, coupe = false },
		{ id = 9119717950, debut = 0.017, duree = 0.080, volume = 1.514, coupe = true },
	},
	touche_tete = {
		{ id = 9113542208, debut = 0.077, duree = 0.200, volume = 0.548, coupe = true },
		{ id = 9113542363, debut = 0.092, duree = 0.200, volume = 0.613, coupe = true },
		{ id = 9113541546, debut = 0.147, duree = 0.200, volume = 0.728, coupe = false },
	},
	elimination = {
		{ id = 9116727645, debut = 0.092, duree = 0.900, volume = 0.734, coupe = true },
		{ id = 9116725218, debut = 0.032, duree = 0.900, volume = 0.799, coupe = false },
	},
	degats = {
		{ id = 9113490003, debut = 0.002, duree = 0.350, volume = 0.958, coupe = false },
		{ id = 9113490193, debut = 0.012, duree = 0.350, volume = 1.237, coupe = false },
		{ id = 9113490447, debut = 0.007, duree = 0.350, volume = 1.178, coupe = false },
		{ id = 9113487470, debut = 0.000, duree = 0.344, volume = 1.557, coupe = false },
	},
	pas = {
		{ id = 9114523345, debut = 0.000, duree = 0.160, volume = 0.712, coupe = false },
		{ id = 9114523358, debut = 0.000, duree = 0.160, volume = 0.831, coupe = false },
		{ id = 9114523629, debut = 0.000, duree = 0.160, volume = 0.746, coupe = false },
		{ id = 9114523161, debut = 0.000, duree = 0.160, volume = 0.520, coupe = false },
		{ id = 9113487470, debut = 0.000, duree = 0.160, volume = 0.439, coupe = true },
	},
	saut = {
		{ id = 9113823418, debut = 0.331, duree = 0.220, volume = 0.432, coupe = true },
		{ id = 9113824230, debut = 0.556, duree = 0.220, volume = 0.676, coupe = true },
	},
	double_saut = {
		{ id = 9114890978, debut = 0.127, duree = 0.400, volume = 0.383, coupe = true },
	},
	atterrissage = {
		{ id = 9113469532, debut = 0.281, duree = 0.247, volume = 0.826, coupe = true },
		{ id = 9113490078, debut = 0.000, duree = 0.319, volume = 0.597, coupe = false },
		{ id = 9113490193, debut = 0.012, duree = 0.350, volume = 0.696, coupe = false },
	},
	saut_mural = {
		{ id = 9114523161, debut = 0.000, duree = 0.180, volume = 0.823, coupe = false },
		{ id = 9113487470, debut = 0.000, duree = 0.200, volume = 0.696, coupe = true },
	},
	dash = {
		{ id = 9117896034, debut = 0.057, duree = 0.400, volume = 0.116, coupe = true },
		{ id = 9120709477, debut = 0.216, duree = 0.294, volume = 1.383, coupe = false },
	},
	grappin_tir = {
		{ id = 9117050303, debut = 0.032, duree = 0.450, volume = 0.202, coupe = false },
		{ id = 9117050183, debut = 0.047, duree = 0.450, volume = 0.183, coupe = true },
	},
	trampoline = {
		{ id = 9125577719, debut = 0.316, duree = 0.700, volume = 1.212, coupe = true },
		{ id = 9125577263, debut = 0.291, duree = 0.700, volume = 0.953, coupe = true },
	},
	escalade = {
		{ id = 9113241463, debut = 0.112, duree = 0.350, volume = 0.281, coupe = true },
		{ id = 9113242188, debut = 0.276, duree = 0.350, volume = 0.286, coupe = true },
	},
	frappe_sol = {
		{ id = 9119186435, debut = 0.182, duree = 0.848, volume = 0.542, coupe = false },
	},
	chute_rapide = {
		{ id = 9120709195, debut = 0.321, duree = 0.269, volume = 0.839, coupe = false },
	},
	soin = {
		{ id = 9114887989, debut = 0.197, duree = 0.592, volume = 0.325, coupe = true },
	},
	apparition = {
		{ id = 9116385056, debut = 0.042, duree = 0.700, volume = 0.243, coupe = true },
	},
	compte = {
		{ id = 9120101530, debut = 0.007, duree = 0.160, volume = 0.636, coupe = true },
	},
	partie_debut = {
		{ id = 9120113588, debut = 0.097, duree = 1.400, volume = 0.297, coupe = false },
	},
	partie_fin = {
		{ id = 9116384473, debut = 0.241, duree = 1.100, volume = 0.390, coupe = true },
	},
	serie = {
		{ id = 9116384799, debut = 0.042, duree = 0.700, volume = 0.474, coupe = true },
	},
	menu_clic = {
		{ id = 9119717523, debut = 0.000, duree = 0.060, volume = 0.412, coupe = true },
	},
	menu_survol = {
		{ id = 9119717971, debut = 0.002, duree = 0.050, volume = 0.236, coupe = true },
	},
	roquette_vol = {
		{ id = 9114554564, debut = 1.700, duree = 1.985, volume = 0.396, coupe = false },
	},
	glissade = {
		{ id = 9118655392, debut = 7.500, duree = 2.080, volume = 0.460, coupe = false },
	},
	course_murale = {
		{ id = 9125883879, debut = 4.700, duree = 2.076, volume = 0.714, coupe = false },
	},
	grappin_traction = {
		{ id = 9118773057, debut = 34.900, duree = 2.994, volume = 0.393, coupe = false },
	},
	vent = {
		{ id = 9119462416, debut = 6.900, duree = 3.892, volume = 0.464, coupe = false },
	},
	ambiance_ville = {
		{ id = 9112797864, debut = 1.000, duree = 31.977, volume = 0.573, coupe = false },
	},
	ambiance_toits = {
		{ id = 9112771063, debut = 11.500, duree = 22.098, volume = 0.303, coupe = false },
	},
	ambiance_jungle = {
		{ id = 9112803829, debut = 13.500, duree = 18.599, volume = 0.122, coupe = false },
	},
	ambiance_glace = {
		{ id = 9113286969, debut = 4.000, duree = 28.069, volume = 1.474, coupe = false },
	},
	ambiance_lave = {
		{ id = 9112823199, debut = 2.000, duree = 39.887, volume = 0.075, coupe = false },
	},
	ambiance_station = {
		{ id = 9112812234, debut = 2.000, duree = 28.078, volume = 0.112, coupe = false },
	},
	ambiance_eau = {
		{ id = 9120552418, debut = 2.000, duree = 21.957, volume = 0.792, coupe = false },
	},
}

return sons
