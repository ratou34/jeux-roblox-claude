--!strict
-- ⚙️ RÉGLAGES DU JOUEUR (menu RÉGLAGES)
-- Appliqués par chaque script qui les lit ; gardés dans le profil du joueur (ProfilLocal.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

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
	forceAide: number, -- force de l'aide à la visée au sol (manette et doigt)
	qualite: string, -- Auto, Haute, Moyenne, Basse
	qualiteTactile: string, -- la même chose, pour le téléphone et la tablette
	-- téléphone et tablette
	sensibiliteTactile: number,
	viragesVifs: boolean, -- un geste rapide du doigt tourne la vue plus loin
	tirAuto: boolean, -- l'arme tire toute seule quand un ennemi est dans le viseur
	vitesseTirAuto: string, -- Lent, Normal, Rapide
	doubleAppui: boolean, -- toucher deux fois l'écran, sans relâcher, tire
	opaciteBoutons: number,
	tailleBoutons: number,
	langue: string, -- Auto (celle du compte Roblox), Français, English, Español, Português
	placeBoutons: string, -- où sont les boutons déplacés (voir Tactile.client.luau)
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
	forceAide = 1,
	qualite = "Auto",
	qualiteTactile = "Auto",
	sensibiliteTactile = 1,
	viragesVifs = true,
	tirAuto = false,
	vitesseTirAuto = "Normal",
	doubleAppui = true,
	opaciteBoutons = 0.7,
	tailleBoutons = 1,
	placeBoutons = "",
	langue = "Auto",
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

-- LA QUALITÉ, en trois niveaux : 0 = tout, 1 = moyenne (moins d'effets, sans ombres), 2 = basse (le minimum).
-- L'ordinateur et le téléphone ont chacun leur choix : l'un ne change pas l'image de l'autre.
-- En « Auto », un téléphone commence en moyenne, et la qualité baisse toute seule si le jeu rame (Qualite.client.luau).
Reglages.mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Reglages.cleQualite = if Reglages.mobile then "qualiteTactile" else "qualite"
local NIVEAU_DEPART = if Reglages.mobile then 1 else 0
Reglages.niveauAuto = NIVEAU_DEPART
local NIVEAUX: { [string]: number } = { Haute = 0, Moyenne = 1, Basse = 2 }
function Reglages.niveau(): number
	local v = Reglages.valeurs
	local choisi = NIVEAUX[(v :: any)[Reglages.cleQualite]]
	if choisi then
		return choisi
	end
	-- (« effetsReduits » et « qualiteAuto » viennent des anciennes sauvegardes)
	return math.max(if v.qualiteAuto then Reglages.niveauAuto else 0, if v.effetsReduits then 1 else 0)
end
function Reglages.reduits(): boolean
	return Reglages.niveau() > 0
end
-- LE MODE TÉLÉPHONE : sur un écran tactile, « Auto » veut dire image simplifiée (sans ombres, sans halo, sans pluie ni brume).
-- Celui qui a un très bon téléphone peut choisir « Haute » : il a alors la même image que sur ordinateur.
function Reglages.telephone(): boolean
	return Reglages.mobile and Reglages.niveau() > 0
end
-- un cran de moins ; répond « false » si on est déjà au plus bas ou si le joueur a choisi lui-même
function Reglages.reduireAuto(): boolean
	local v = Reglages.valeurs
	if NIVEAUX[(v :: any)[Reglages.cleQualite]] or not v.qualiteAuto or Reglages.niveau() >= 2 then
		return false
	end
	Reglages.niveauAuto = Reglages.niveau() + 1
	appliquer()
	return true
end

-- un cran de plus, après une baisse automatique
function Reglages.remonterAuto(): boolean
	local v = Reglages.valeurs
	if NIVEAUX[(v :: any)[Reglages.cleQualite]] or not v.qualiteAuto or Reglages.niveauAuto <= NIVEAU_DEPART then
		return false
	end
	Reglages.niveauAuto -= 1
	appliquer()
	return true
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
