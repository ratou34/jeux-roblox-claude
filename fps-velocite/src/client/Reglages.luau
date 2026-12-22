--!strict
-- ⚙️ RÉGLAGES DU JOUEUR (menu RÉGLAGES)
-- Gardés pendant la session (attributs du joueur), appliqués par chaque script qui les lit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Sons = require(ReplicatedStorage.Shared.Sons)

local R = Config.REGLAGES

export type Valeurs = {
	sensibilite: number,
	fov: number,
	volumeEffets: number,
	sprintAuto: boolean,
	balancement: boolean,
	secousses: boolean,
	sensibiliteVisee: number, -- multiplie la sensibilité quand on vise
	viseur: string, -- forme du viseur : Croix, Point, Cercle, CroixPoint
	couleurViseur: string, -- Blanc, Cyan, Vert, Jaune, Rouge, Rose
	auras: boolean, -- auras autour des armes
	luminosite: number, -- de -1 (plus sombre) à 1 (plus clair)
	halo: number, -- halo autour des lumières (0 = aucun)
	contours: boolean, -- contour lumineux autour des adversaires
	couleurContour: string, -- Auto (selon la carte), Rouge, Cyan, Vert, Jaune, Rose
	tailleViseur: number, -- 1 = taille normale
	aideAir: boolean, -- aide à la visée en l'air
	effetsReduits: boolean, -- moins de particules, pour les petits ordinateurs
}

local Reglages = {}

Reglages.valeurs = {
	sensibilite = R.SENSIBILITE,
	fov = R.FOV,
	volumeEffets = R.VOLUME_EFFETS,
	sprintAuto = R.SPRINT_AUTO,
	balancement = R.BALANCEMENT,
	secousses = R.SECOUSSES,
	sensibiliteVisee = 1,
	viseur = "CroixPoint",
	couleurViseur = "Blanc",
	auras = true,
	luminosite = 0,
	halo = 1,
	contours = true,
	couleurContour = "Auto",
	tailleViseur = 1,
	aideAir = true,
	effetsReduits = false,
} :: Valeurs

local ecouteurs: { () -> () } = {}

local function appliquer()
	local v = Reglages.valeurs
	Sons.volumeGroupe("Effets", v.volumeEffets)
	Sons.volumeGroupe("Interface", v.volumeEffets)
	for _, f in ecouteurs do
		task.spawn(f)
	end
end

-- Restaure les réglages gardés sur le joueur (ils survivent à la mort du personnage).
local joueur = Players.LocalPlayer
for cle, defaut in Reglages.valeurs :: any do
	local garde = joueur:GetAttribute("Reglage_" .. cle)
	if garde ~= nil and typeof(garde) == typeof(defaut) then
		(Reglages.valeurs :: any)[cle] = garde
	end
end

function Reglages.changer(cle: string, valeur: any)
	(Reglages.valeurs :: any)[cle] = valeur
	joueur:SetAttribute("Reglage_" .. cle, valeur)
	appliquer()
end

function Reglages.surChangement(f: () -> ())
	table.insert(ecouteurs, f)
end

task.defer(appliquer)

return Reglages
