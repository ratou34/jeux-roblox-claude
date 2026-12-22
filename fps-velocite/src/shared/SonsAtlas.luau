--!strict
-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/generer_sons.py — ne pas modifier à la main.
-- Position de chaque son (et de chacune de ses variantes) dans le fichier unique
-- VelociteAudio.ogg, en secondes.

export type Region = { debut: number, duree: number }
export type Son = { boucle: boolean, volume: number, variantes: { Region } }
export type Atlas = { duree: number, sons: { [string]: Son } }

local atlas: Atlas = {
	duree = 71.050, -- durée totale du fichier (sert à vérifier que c'est le bon)
	sons = {
		pulsar_tir = { boucle = false, volume = 0.5, variantes = { { debut = 0.1500, duree = 0.5865 }, { debut = 0.8865, duree = 0.6030 }, { debut = 1.6395, duree = 0.5866 }, { debut = 2.3761, duree = 0.5999 } } },
		eventail_tir = { boucle = false, volume = 0.85, variantes = { { debut = 3.1260, duree = 1.9019 }, { debut = 5.1779, duree = 1.9107 }, { debut = 7.2386, duree = 1.8993 } } },
		comete_tir = { boucle = false, volume = 0.8, variantes = { { debut = 9.2879, duree = 1.6612 }, { debut = 11.0991, duree = 1.6426 } } },
		aiguille_tir = { boucle = false, volume = 0.8, variantes = { { debut = 12.8917, duree = 2.6690 }, { debut = 15.7107, duree = 2.6432 } } },
		explosion = { boucle = false, volume = 1.0, variantes = { { debut = 18.5039, duree = 3.4859 }, { debut = 22.1398, duree = 3.3797 } } },
		roquette_vol = { boucle = true, volume = 0.45, variantes = { { debut = 25.6694, duree = 1.4800 } } },
		rechargement = { boucle = false, volume = 0.6, variantes = { { debut = 27.2994, duree = 1.4998 } } },
		changer_arme = { boucle = false, volume = 0.5, variantes = { { debut = 28.9492, duree = 0.3170 } } },
		vide = { boucle = false, volume = 0.5, variantes = { { debut = 29.4162, duree = 0.1080 } } },
		impact = { boucle = false, volume = 0.4, variantes = { { debut = 29.6742, duree = 0.3933 }, { debut = 30.2175, duree = 0.3951 }, { debut = 30.7626, duree = 0.3863 }, { debut = 31.2989, duree = 0.4023 } } },
		touche = { boucle = false, volume = 0.55, variantes = { { debut = 31.8511, duree = 0.1168 }, { debut = 32.1179, duree = 0.1166 } } },
		touche_tete = { boucle = false, volume = 0.6, variantes = { { debut = 32.3846, duree = 0.5000 } } },
		elimination = { boucle = false, volume = 0.6, variantes = { { debut = 33.0346, duree = 1.1004 } } },
		degats = { boucle = false, volume = 0.6, variantes = { { debut = 34.2849, duree = 0.3974 }, { debut = 34.8323, duree = 0.3971 }, { debut = 35.3794, duree = 0.3982 } } },
		pas = { boucle = false, volume = 0.32, variantes = { { debut = 35.9277, duree = 0.1995 }, { debut = 36.2772, duree = 0.1978 }, { debut = 36.6250, duree = 0.1997 }, { debut = 36.9747, duree = 0.1977 }, { debut = 37.3224, duree = 0.1996 }, { debut = 37.6720, duree = 0.1972 } } },
		saut = { boucle = false, volume = 0.4, variantes = { { debut = 38.0192, duree = 0.2814 }, { debut = 38.4506, duree = 0.2808 }, { debut = 38.8815, duree = 0.2778 } } },
		double_saut = { boucle = false, volume = 0.55, variantes = { { debut = 39.3093, duree = 0.4440 }, { debut = 39.9033, duree = 0.4429 } } },
		atterrissage = { boucle = false, volume = 0.6, variantes = { { debut = 40.4962, duree = 0.5829 }, { debut = 41.2291, duree = 0.5905 }, { debut = 41.9696, duree = 0.5875 } } },
		glissade = { boucle = true, volume = 0.35, variantes = { { debut = 42.7071, duree = 1.6800 } } },
		course_murale = { boucle = true, volume = 0.4, variantes = { { debut = 44.5371, duree = 0.6400 } } },
		saut_mural = { boucle = false, volume = 0.6, variantes = { { debut = 45.3271, duree = 0.3931 }, { debut = 45.8701, duree = 0.3909 } } },
		dash = { boucle = false, volume = 0.65, variantes = { { debut = 46.4110, duree = 0.5448 }, { debut = 47.1058, duree = 0.5460 } } },
		grappin_tir = { boucle = false, volume = 0.55, variantes = { { debut = 47.8017, duree = 0.5334 } } },
		grappin_traction = { boucle = true, volume = 0.35, variantes = { { debut = 48.4851, duree = 1.0000 } } },
		trampoline = { boucle = false, volume = 0.65, variantes = { { debut = 49.6351, duree = 1.2527 } } },
		vent = { boucle = true, volume = 0.5, variantes = { { debut = 51.0378, duree = 2.8800 } } },
		escalade = { boucle = false, volume = 0.5, variantes = { { debut = 54.0678, duree = 0.4000 }, { debut = 54.6178, duree = 0.4000 } } },
		frappe_sol = { boucle = false, volume = 0.9, variantes = { { debut = 55.1678, duree = 2.1707 } } },
		chute_rapide = { boucle = false, volume = 0.55, variantes = { { debut = 57.4885, duree = 0.5000 } } },
		soin = { boucle = false, volume = 0.6, variantes = { { debut = 58.1385, duree = 1.5683 } } },
		apparition = { boucle = false, volume = 0.5, variantes = { { debut = 59.8569, duree = 1.7491 } } },
		compte = { boucle = false, volume = 0.55, variantes = { { debut = 61.7560, duree = 0.6566 } } },
		partie_debut = { boucle = false, volume = 0.75, variantes = { { debut = 62.5625, duree = 2.7375 } } },
		partie_fin = { boucle = false, volume = 0.75, variantes = { { debut = 65.4501, duree = 3.6025 } } },
		serie = { boucle = false, volume = 0.6, variantes = { { debut = 69.2025, duree = 1.2538 } } },
		menu_clic = { boucle = false, volume = 0.45, variantes = { { debut = 70.6063, duree = 0.0938 } } },
		menu_survol = { boucle = false, volume = 0.25, variantes = { { debut = 70.8501, duree = 0.0497 } } },
	},
}

return atlas
