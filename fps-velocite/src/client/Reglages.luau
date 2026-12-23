--!strict
-- ⚙️ RÉGLAGES DU JOUEUR (menu RÉGLAGES)
-- Appliqués par chaque script qui les lit ; gardés dans le profil du joueur (ProfilLocal.luau).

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
	aideManette: boolean, -- aide à la visée au sol, à la manette et au doigt
	vibrations: boolean, -- vibrations de la manette
	effetsReduits: boolean, -- moins de particules, pour les petits ordinateurs
	qualiteAuto: boolean, -- réduit les effets tout seul si le jeu rame
	inclinaison: boolean, -- la caméra penche (course murale, virages)
	fovVitesse: boolean, -- le champ de vision s'élargit avec la vitesse
	lignesVitesse: boolean, -- traits blancs au bord de l'écran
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
	aideManette = true,
	vibrations = true,
	effetsReduits = false,
	qualiteAuto = true,
	inclinaison = true,
	fovVitesse = true,
	lignesVitesse = true,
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

-- Réduits par le joueur, ou par la qualité automatique (qui ne touche pas au réglage gardé :
-- le téléphone d'un joueur ne doit pas changer l'image de son ordinateur)
Reglages.reduitsAuto = false
function Reglages.reduits(): boolean
	return Reglages.valeurs.effetsReduits or (Reglages.reduitsAuto and Reglages.valeurs.qualiteAuto)
end
function Reglages.reduireAuto()
	if not Reglages.reduitsAuto then
		Reglages.reduitsAuto = true
		appliquer()
	end
end

-- Ce qui bouge l'image sans être utile pour viser : coupé d'un coup pour ceux que ça rend malades
Reglages.CONFORT = { "balancement", "secousses", "inclinaison", "fovVitesse", "lignesVitesse" }
function Reglages.confort(): boolean
	for _, cle in Reglages.CONFORT do
		if (Reglages.valeurs :: any)[cle] then
			return false
		end
	end
	return true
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
