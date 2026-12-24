--!strict
-- 🔫 LES ARMES
-- « nom » doit correspondre au nom du modèle fabriqué par Blender (voir Modeles3D.luau).

export type Arme = {
	nom: string,
	affichage: string,
	type: "Balle" | "Roquette",
	degats: number,
	multTete: number,
	cadence: number, -- tirs par seconde
	auto: boolean,
	chargeur: number,
	rechargement: number,
	plombs: number,
	dispersion: number, -- en degrés
	portee: number,
	chuteDebut: number,
	chuteFin: number,
	chuteMin: number, -- dégâts restants (en fraction) au-delà de chuteFin
	-- Le recul : la caméra monte un peu à chaque tir, puis revient toute seule où tu visais.
	recul: number, -- degrés vers le haut, par tir
	reculCote: number, -- degrés sur le côté (toujours le même dessin : ça s'apprend)
	reculMax: number, -- le viseur ne monte jamais plus que ça
	reculRetour: number, -- vitesse du retour (plus grand = plus vite)
	-- La précision : la première balle part toujours pile au centre
	gonflement: number, -- degrés ajoutés par tir quand on arrose sans viser
	dispersionMax: number,
	dispersionVisee: number, -- part de la dispersion qui reste en visant (0 = parfait)
	-- Aide : une balle qui passe tout près d'un ennemi le touche quand même
	aide: number, -- studs autour du corps
	aideAngle: number, -- degrés en plus, pour les cibles lointaines
	tempsVisee: number, -- secondes pour épauler
	zoomFov: number,
	couleur: Color3,
	-- roquettes
	vitesseRoquette: number?,
	rayonExplosion: number?,
	souffle: number?,
	degatsSoi: number?,
}

local liste: { [string]: Arme } = {
	Pulsar = {
		nom = "Pulsar",
		affichage = "PULSAR",
		type = "Balle",
		degats = 17,
		multTete = 1.5,
		cadence = 10.5,
		auto = true,
		chargeur = 30,
		rechargement = 1.6,
		plombs = 1,
		dispersion = 0.25,
		portee = 700,
		chuteDebut = 120,
		chuteFin = 300,
		chuteMin = 0.7,
		recul = 0.34,
		reculCote = 0.09,
		reculMax = 1.5,
		reculRetour = 9,
		gonflement = 0.09,
		dispersionMax = 0.95,
		dispersionVisee = 0,
		aide = 0.9,
		aideAngle = 0.3,
		tempsVisee = 0.14,
		zoomFov = 56,
		couleur = Color3.fromRGB(0, 225, 255),
	},
	Eventail = {
		nom = "Eventail",
		affichage = "ÉVENTAIL",
		type = "Balle",
		-- Les 9 plombs au contact (moins de 8 studs) éliminent d'un coup ; plus loin, il en faut deux.
		degats = 11.5,
		multTete = 1.25,
		cadence = 1.5,
		auto = false,
		chargeur = 6,
		rechargement = 1.8,
		plombs = 9,
		dispersion = 4.2,
		portee = 220,
		chuteDebut = 4,
		chuteFin = 85,
		chuteMin = 0.35,
		recul = 1.5,
		reculCote = 0.2,
		reculMax = 1.5,
		reculRetour = 8,
		gonflement = 0,
		dispersionMax = 4.2,
		dispersionVisee = 0.75,
		aide = 0.55,
		aideAngle = 0,
		tempsVisee = 0.14,
		zoomFov = 68,
		couleur = Color3.fromRGB(255, 150, 20),
	},
	Comete = {
		nom = "Comete",
		affichage = "COMÈTE",
		type = "Roquette",
		degats = 95,
		multTete = 1,
		cadence = 1.2,
		auto = false,
		chargeur = 4,
		rechargement = 2.2,
		plombs = 1,
		dispersion = 0,
		portee = 900,
		chuteDebut = 0,
		chuteFin = 0,
		chuteMin = 1,
		recul = 1.2,
		reculCote = 0.2,
		reculMax = 1.2,
		reculRetour = 7,
		gonflement = 0,
		dispersionMax = 0,
		dispersionVisee = 0,
		aide = 0,
		aideAngle = 0,
		tempsVisee = 0.16,
		zoomFov = 66,
		couleur = Color3.fromRGB(255, 40, 170),
		vitesseRoquette = 190,
		rayonExplosion = 14,
		souffle = 100,
		degatsSoi = 0.2,
	},
	Aiguille = {
		nom = "Aiguille",
		affichage = "AIGUILLE",
		type = "Balle",
		degats = 95,
		multTete = 2,
		cadence = 1.15,
		auto = false,
		chargeur = 5,
		rechargement = 2.1,
		plombs = 1,
		dispersion = 1.4,
		portee = 1500,
		chuteDebut = 0,
		chuteFin = 0,
		chuteMin = 1,
		recul = 1.5,
		reculCote = 0.15,
		reculMax = 1.5,
		reculRetour = 7.5,
		gonflement = 0,
		dispersionMax = 1.4,
		dispersionVisee = 0,
		aide = 0.7,
		aideAngle = 0.12,
		tempsVisee = 0.16,
		zoomFov = 30,
		couleur = Color3.fromRGB(70, 255, 130),
	},
}

local Armes = {
	liste = liste,
	-- ordre des touches 1, 2, 3, 4
	ORDRE = { "Pulsar", "Eventail", "Comete", "Aiguille" },
	PAR_DEFAUT = "Pulsar",
	SORTIE = 0.3, -- secondes pour sortir une arme, avant de pouvoir tirer
}

-- Multiplicateur de dégâts selon la distance.
function Armes.chute(arme: Arme, distance: number): number
	if arme.chuteFin <= arme.chuteDebut or distance <= arme.chuteDebut then
		return 1
	elseif distance >= arme.chuteFin then
		return arme.chuteMin
	end
	local t = (distance - arme.chuteDebut) / (arme.chuteFin - arme.chuteDebut)
	return 1 + (arme.chuteMin - 1) * t
end

return Armes
