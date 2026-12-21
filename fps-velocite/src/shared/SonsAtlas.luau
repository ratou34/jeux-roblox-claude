-- ⚠️ FICHIER GÉNÉRÉ AUTOMATIQUEMENT par sons/generer_sons.py — ne pas modifier à la main.
-- Position de chaque son dans le fichier audio unique VelociteAudio.ogg (en secondes).

export type Region = { debut: number, duree: number, boucle: boolean, volume: number }

local regions: { [string]: Region } = {
	pulsar_tir = { debut = 0.2500, duree = 0.2200, boucle = false, volume = 0.55 },
	eventail_tir = { debut = 0.7200, duree = 1.3000, boucle = false, volume = 0.8 },
	comete_tir = { debut = 2.2700, duree = 0.8000, boucle = false, volume = 0.75 },
	aiguille_tir = { debut = 3.3200, duree = 1.9000, boucle = false, volume = 0.75 },
	explosion = { debut = 5.4699, duree = 3.0000, boucle = false, volume = 1.0 },
	roquette_vol = { debut = 8.7199, duree = 1.1200, boucle = true, volume = 0.45 },
	rechargement = { debut = 10.0899, duree = 0.9700, boucle = false, volume = 0.6 },
	changer_arme = { debut = 11.3099, duree = 0.1400, boucle = false, volume = 0.5 },
	vide = { debut = 11.6999, duree = 0.0400, boucle = false, volume = 0.5 },
	impact = { debut = 11.9899, duree = 0.1400, boucle = false, volume = 0.35 },
	touche = { debut = 12.3799, duree = 0.0900, boucle = false, volume = 0.5 },
	touche_tete = { debut = 12.7199, duree = 0.3500, boucle = false, volume = 0.55 },
	elimination = { debut = 13.3199, duree = 1.0900, boucle = false, volume = 0.6 },
	degats = { debut = 14.6599, duree = 0.3000, boucle = false, volume = 0.6 },
	saut = { debut = 15.2099, duree = 0.2200, boucle = false, volume = 0.35 },
	double_saut = { debut = 15.6799, duree = 0.3500, boucle = false, volume = 0.5 },
	atterrissage = { debut = 16.2798, duree = 0.2500, boucle = false, volume = 0.55 },
	glissade = { debut = 16.7798, duree = 1.3200, boucle = true, volume = 0.35 },
	course_murale = { debut = 18.3498, duree = 0.6000, boucle = true, volume = 0.4 },
	saut_mural = { debut = 19.1998, duree = 0.3500, boucle = false, volume = 0.55 },
	dash = { debut = 19.7998, duree = 0.4500, boucle = false, volume = 0.6 },
	grappin_tir = { debut = 20.4998, duree = 0.3200, boucle = false, volume = 0.55 },
	grappin_traction = { debut = 21.0698, duree = 0.7200, boucle = true, volume = 0.35 },
	trampoline = { debut = 22.0398, duree = 1.2000, boucle = false, volume = 0.6 },
	vent = { debut = 23.4898, duree = 2.9200, boucle = true, volume = 0.5 },
	escalade = { debut = 26.6598, duree = 0.3000, boucle = false, volume = 0.5 },
	frappe_sol = { debut = 27.2098, duree = 1.6000, boucle = false, volume = 0.85 },
	chute_rapide = { debut = 29.0597, duree = 0.3500, boucle = false, volume = 0.5 },
	soin = { debut = 29.6597, duree = 1.0800, boucle = false, volume = 0.55 },
	apparition = { debut = 30.9897, duree = 1.7000, boucle = false, volume = 0.5 },
	compte = { debut = 32.9396, duree = 0.1500, boucle = false, volume = 0.5 },
	partie_debut = { debut = 33.3396, duree = 3.1500, boucle = false, volume = 0.7 },
	partie_fin = { debut = 36.7396, duree = 3.5000, boucle = false, volume = 0.7 },
	serie = { debut = 40.4896, duree = 0.9000, boucle = false, volume = 0.6 },
	menu_clic = { debut = 41.6395, duree = 0.0800, boucle = false, volume = 0.4 },
	menu_survol = { debut = 41.9695, duree = 0.0500, boucle = false, volume = 0.25 },
	musique_combat = { debut = 42.2695, duree = 32.0000, boucle = true, volume = 0.45 },
	musique_calme = { debut = 74.5195, duree = 32.0000, boucle = true, volume = 0.45 },
}

-- durée totale du fichier : 106.8 s

return regions
