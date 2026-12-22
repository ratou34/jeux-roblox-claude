--!strict
-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/generer_sons.py — ne pas modifier à la main.
-- Position de chaque son (et de chacune de ses variantes) dans le fichier unique
-- VelociteAudio.ogg, en secondes.

export type Region = { debut: number, duree: number }
export type Son = { boucle: boolean, volume: number, variantes: { Region } }
export type Atlas = { duree: number, sons: { [string]: Son } }

local atlas: Atlas = {
	duree = 72.596, -- durée totale du fichier (sert à vérifier que c'est le bon)
	sons = {
		pulsar_tir = { boucle = false, volume = 0.5, variantes = { { debut = 0.1500, duree = 0.6200 }, { debut = 0.9200, duree = 0.6200 }, { debut = 1.6900, duree = 0.6200 }, { debut = 2.4600, duree = 0.6200 }, { debut = 3.2300, duree = 0.6200 }, { debut = 4.0000, duree = 0.6200 } } },
		eventail_tir = { boucle = false, volume = 0.85, variantes = { { debut = 4.7700, duree = 1.2440 }, { debut = 6.1640, duree = 1.2492 }, { debut = 7.5632, duree = 1.2433 }, { debut = 8.9565, duree = 1.2481 } } },
		aiguille_tir = { boucle = false, volume = 0.9, variantes = { { debut = 10.3546, duree = 1.9907 }, { debut = 12.4953, duree = 1.9903 }, { debut = 14.6356, duree = 1.8219 } } },
		comete_tir = { boucle = false, volume = 0.85, variantes = { { debut = 16.6075, duree = 1.1337 }, { debut = 17.8912, duree = 1.1846 } } },
		explosion = { boucle = false, volume = 1.0, variantes = { { debut = 19.2258, duree = 1.8448 }, { debut = 21.2205, duree = 1.7855 }, { debut = 23.1560, duree = 1.8165 } } },
		roquette_vol = { boucle = true, volume = 0.45, variantes = { { debut = 25.1225, duree = 1.4800 } } },
		recharge_sortie = { boucle = false, volume = 0.6, variantes = { { debut = 26.7525, duree = 0.3400 }, { debut = 27.2424, duree = 0.3400 } } },
		recharge_entree = { boucle = false, volume = 0.75, variantes = { { debut = 27.7324, duree = 0.2392 }, { debut = 28.1216, duree = 0.2272 } } },
		recharge_culasse = { boucle = false, volume = 0.7, variantes = { { debut = 28.4989, duree = 0.5112 }, { debut = 29.1601, duree = 0.4815 } } },
		recharge_verrou = { boucle = false, volume = 0.7, variantes = { { debut = 29.7916, duree = 0.5374 }, { debut = 30.4790, duree = 0.5374 } } },
		recharge_pompe = { boucle = false, volume = 0.75, variantes = { { debut = 31.1664, duree = 0.4150 }, { debut = 31.7314, duree = 0.4256 } } },
		recharge_cartouche = { boucle = false, volume = 0.6, variantes = { { debut = 32.3070, duree = 0.1787 }, { debut = 32.6357, duree = 0.1717 }, { debut = 32.9573, duree = 0.1700 } } },
		recharge_roquette = { boucle = false, volume = 0.75, variantes = { { debut = 33.2773, duree = 0.7595 } } },
		changer_arme = { boucle = false, volume = 0.5, variantes = { { debut = 34.1868, duree = 0.3500 }, { debut = 34.6868, duree = 0.3487 } } },
		vide = { boucle = false, volume = 0.55, variantes = { { debut = 35.1856, duree = 0.1400 }, { debut = 35.4756, duree = 0.1400 } } },
		impact = { boucle = false, volume = 0.42, variantes = { { debut = 35.7656, duree = 0.1420 }, { debut = 36.0576, duree = 0.2335 }, { debut = 36.4411, duree = 0.2035 }, { debut = 36.7946, duree = 0.2059 }, { debut = 37.1505, duree = 0.1833 }, { debut = 37.4838, duree = 0.2135 } } },
		touche = { boucle = false, volume = 0.6, variantes = { { debut = 37.8473, duree = 0.1156 }, { debut = 38.1129, duree = 0.0857 }, { debut = 38.3485, duree = 0.1187 } } },
		touche_tete = { boucle = false, volume = 0.7, variantes = { { debut = 38.6172, duree = 0.2150 }, { debut = 38.9822, duree = 0.1394 } } },
		elimination = { boucle = false, volume = 0.75, variantes = { { debut = 39.2716, duree = 0.7000 }, { debut = 40.1216, duree = 0.6976 } } },
		degats = { boucle = false, volume = 0.65, variantes = { { debut = 40.9692, duree = 0.2881 }, { debut = 41.4073, duree = 0.2876 }, { debut = 41.8449, duree = 0.2970 } } },
		pas = { boucle = false, volume = 0.34, variantes = { { debut = 42.2919, duree = 0.1954 }, { debut = 42.6373, duree = 0.2364 }, { debut = 43.0238, duree = 0.1501 }, { debut = 43.3239, duree = 0.2335 }, { debut = 43.7073, duree = 0.2203 }, { debut = 44.0777, duree = 0.1890 }, { debut = 44.4167, duree = 0.2578 }, { debut = 44.8246, duree = 0.1391 } } },
		saut = { boucle = false, volume = 0.42, variantes = { { debut = 45.1137, duree = 0.2715 }, { debut = 45.5352, duree = 0.2379 }, { debut = 45.9231, duree = 0.2617 } } },
		double_saut = { boucle = false, volume = 0.55, variantes = { { debut = 46.3348, duree = 0.3300 }, { debut = 46.8148, duree = 0.3064 } } },
		atterrissage = { boucle = false, volume = 0.6, variantes = { { debut = 47.2712, duree = 0.3500 }, { debut = 47.7712, duree = 0.3424 }, { debut = 48.2636, duree = 0.3500 } } },
		glissade = { boucle = true, volume = 0.38, variantes = { { debut = 48.7636, duree = 1.3800 } } },
		course_murale = { boucle = true, volume = 0.42, variantes = { { debut = 50.2936, duree = 1.0000 } } },
		saut_mural = { boucle = false, volume = 0.6, variantes = { { debut = 51.4436, duree = 0.2829 }, { debut = 51.8765, duree = 0.2626 } } },
		dash = { boucle = false, volume = 0.65, variantes = { { debut = 52.2891, duree = 0.3046 }, { debut = 52.7437, duree = 0.2973 }, { debut = 53.1910, duree = 0.3070 } } },
		grappin_tir = { boucle = false, volume = 0.6, variantes = { { debut = 53.6480, duree = 0.4275 } } },
		grappin_traction = { boucle = true, volume = 0.35, variantes = { { debut = 54.2255, duree = 1.0000 } } },
		trampoline = { boucle = false, volume = 0.65, variantes = { { debut = 55.3755, duree = 0.6200 }, { debut = 56.1455, duree = 0.6200 } } },
		vent = { boucle = true, volume = 0.5, variantes = { { debut = 56.9155, duree = 2.4800 } } },
		escalade = { boucle = false, volume = 0.5, variantes = { { debut = 59.5455, duree = 0.4429 }, { debut = 60.1384, duree = 0.4510 } } },
		frappe_sol = { boucle = false, volume = 0.95, variantes = { { debut = 60.7394, duree = 1.3000 }, { debut = 62.1894, duree = 1.3000 } } },
		chute_rapide = { boucle = false, volume = 0.55, variantes = { { debut = 63.6394, duree = 0.6419 } } },
		soin = { boucle = false, volume = 0.55, variantes = { { debut = 64.4313, duree = 0.5474 } } },
		apparition = { boucle = false, volume = 0.55, variantes = { { debut = 65.1288, duree = 0.9177 } } },
		compte = { boucle = false, volume = 0.6, variantes = { { debut = 66.1964, duree = 0.3500 } } },
		partie_debut = { boucle = false, volume = 0.8, variantes = { { debut = 66.6964, duree = 1.7000 } } },
		partie_fin = { boucle = false, volume = 0.8, variantes = { { debut = 68.5464, duree = 2.3000 } } },
		serie = { boucle = false, volume = 0.65, variantes = { { debut = 70.9964, duree = 1.0000 } } },
		menu_clic = { boucle = false, volume = 0.5, variantes = { { debut = 72.1464, duree = 0.1000 } } },
		menu_survol = { boucle = false, volume = 0.22, variantes = { { debut = 72.3964, duree = 0.0500 } } },
	},
}

return atlas
