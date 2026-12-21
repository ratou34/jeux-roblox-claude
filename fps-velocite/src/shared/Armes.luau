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
	recul: number,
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
		degats = 15,
		multTete = 1.5,
		cadence = 10,
		auto = true,
		chargeur = 30,
		rechargement = 1.6,
		plombs = 1,
		dispersion = 0.8,
		portee = 700,
		chuteDebut = 90,
		chuteFin = 220,
		chuteMin = 0.6,
		recul = 0.9,
		zoomFov = 58,
		couleur = Color3.fromRGB(0, 225, 255),
	},
	Eventail = {
		nom = "Eventail",
		affichage = "ÉVENTAIL",
		type = "Balle",
		degats = 9,
		multTete = 1.25,
		cadence = 1.3,
		auto = false,
		chargeur = 6,
		rechargement = 2.0,
		plombs = 9,
		dispersion = 5.5,
		portee = 220,
		chuteDebut = 22,
		chuteFin = 70,
		chuteMin = 0.35,
		recul = 6,
		zoomFov = 70,
		couleur = Color3.fromRGB(255, 150, 20),
	},
	Comete = {
		nom = "Comete",
		affichage = "COMÈTE",
		type = "Roquette",
		degats = 90,
		multTete = 1,
		cadence = 1.1,
		auto = false,
		chargeur = 4,
		rechargement = 2.2,
		plombs = 1,
		dispersion = 0,
		portee = 900,
		chuteDebut = 0,
		chuteFin = 0,
		chuteMin = 1,
		recul = 5,
		zoomFov = 70,
		couleur = Color3.fromRGB(255, 40, 170),
		vitesseRoquette = 150,
		rayonExplosion = 14,
		souffle = 100,
		degatsSoi = 0.2,
	},
	Aiguille = {
		nom = "Aiguille",
		affichage = "AIGUILLE",
		type = "Balle",
		degats = 80,
		multTete = 1.75,
		cadence = 0.8,
		auto = false,
		chargeur = 5,
		rechargement = 2.4,
		plombs = 1,
		dispersion = 0.1,
		portee = 1500,
		chuteDebut = 0,
		chuteFin = 0,
		chuteMin = 1,
		recul = 7,
		zoomFov = 28,
		couleur = Color3.fromRGB(70, 255, 130),
	},
}

local Armes = {
	liste = liste,
	-- ordre des touches 1, 2, 3, 4
	ORDRE = { "Pulsar", "Eventail", "Comete", "Aiguille" },
	PAR_DEFAUT = "Pulsar",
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
