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
	volumeMusique: number,
	sprintAuto: boolean,
	balancement: boolean,
	secousses: boolean,
}

local Reglages = {}

Reglages.valeurs = {
	sensibilite = R.SENSIBILITE,
	fov = R.FOV,
	volumeEffets = R.VOLUME_EFFETS,
	volumeMusique = R.VOLUME_MUSIQUE,
	sprintAuto = R.SPRINT_AUTO,
	balancement = R.BALANCEMENT,
	secousses = R.SECOUSSES,
} :: Valeurs

local ecouteurs: { () -> () } = {}

local function appliquer()
	local v = Reglages.valeurs
	Sons.volumeGroupe("Effets", v.volumeEffets)
	Sons.volumeGroupe("Interface", v.volumeEffets)
	Sons.volumeGroupe("Musique", v.volumeMusique)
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
