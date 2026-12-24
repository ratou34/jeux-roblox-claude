--!strict
-- 🪂 VISER EN L'AIR (et au sol, à la manette et au doigt)
-- Quand on vole à 60 studs par seconde, la cible glisse toute seule hors du viseur, même sans toucher la
-- souris. Ici, une partie de ce glissement est rattrapée : la visée reste posée sur l'adversaire visé.
-- Ça ne tire pas la visée vers lui : si on vise à côté, on reste à côté. Une seule exception, le tir automatique
-- au doigt (TirAuto.luau) : la vue l'accompagne doucement, tant que le joueur bouge ou tourne la vue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local TirAuto = require(script.Parent.TirAuto)

local C = Config.MOUVEMENT
local joueur: Instance = Players.LocalPlayer

local ViseeAir = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local cible: BasePart? = nil
local prochaineRecherche = 0
local directionAvant: Vector3? = nil

local function oublier()
	cible, directionAvant = nil, nil
	Etat.freinVisee = 1
end

-- L'adversaire visible le plus proche du viseur
local function chercher(oeil: Vector3, regard: Vector3, angle: number, portee: number): BasePart?
	local meilleure: BasePart?, meilleur = nil, math.cos(math.rad(angle))
	for _, c in Combattants.autour(joueur) do
		local perso = if c ~= joueur and not Combattants.allies(joueur, c) then Combattants.personnage(c) else nil
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if perso and hum and hum.Health > 0 and corps and not perso:FindFirstChildOfClass("ForceField") then
			local vers = corps.Position - oeil
			local accord = if vers.Magnitude > 1 and vers.Magnitude < portee then vers.Unit:Dot(regard) else -1
			if accord > meilleur and not workspace:Raycast(oeil, vers, params) then
				meilleure, meilleur = corps, accord
			end
		end
	end
	return meilleure
end

local function angles(d: Vector3): (number, number)
	return math.atan2(-d.X, -d.Z), math.asin(math.clamp(d.Y, -1, 1))
end

-- Rend la visée corrigée. `oeil` : la position de l'œil sur le personnage à cette image.
-- `actif` : le joueur se déplace ou tourne la vue (au sol, sans ça, on ne corrige rien)
function ViseeAir.corriger(visee: CFrame, oeil: Vector3, dt: number, actif: boolean?): CFrame
	local enLair = Etat.mode ~= "Sol" and Etat.mode ~= "Glissade"
	local permis = if enLair then Reglages.valeurs.aideAir else Reglages.valeurs.aideManette and Entrees.genre() ~= "Clavier"
	local angle = if enLair then C.VISEE_AIR_ANGLE else C.VISEE_SOL_ANGLE
	local auto = TirAuto.actif()
	if auto then
		angle = C.VISEE_AUTO_ANGLE
	end
	if not permis or dt <= 0 then
		oublier()
		return visee
	end
	local regard = visee.LookVector
	local t = os.clock()
	if t >= prochaineRecherche then
		prochaineRecherche = t + 0.08
		params.FilterDescendantsInstances = Lieux.solides()
		local nouvelle = chercher(oeil, regard, angle, if enLair then C.VISEE_AIR_PORTEE else C.VISEE_SOL_PORTEE)
		if nouvelle ~= cible then
			cible, directionAvant = nouvelle, nil
		end
	end
	local c = cible
	if not c or not c.Parent then
		oublier()
		return visee
	end
	local direction = (c.Position - oeil).Unit
	local avant = directionAvant
	directionAvant = direction
	local ecart = math.deg(math.acos(math.clamp(direction:Dot(regard), -1, 1)))
	-- plein effet près de la cible, plus rien au bord
	local proche = math.clamp((angle - ecart) / (angle * 0.5), 0, 1)
	local vise = Etat.zoomFov ~= nil
	Etat.freinVisee = 1 - math.min(0.8, (1 - (if enLair then C.VISEE_AIR_FREIN else C.VISEE_SOL_FREIN)) * (if enLair then 1 else Reglages.valeurs.forceAide)) * proche * (if vise then 1 else 0.6)
	if not avant or proche <= 0 or (not enLair and not actif) then
		return visee
	end
	local lacet0, tangage0 = angles(avant)
	local lacet1, tangage1 = angles(direction)
	-- au sol, la force se règle (Réglages)
	local dose = if enLair then 1 else Reglages.valeurs.forceAide
	local suivi = if enLair
		then (if vise then C.VISEE_AIR_SUIVI else C.VISEE_AIR_SUIVI_HANCHE)
		else (if vise then C.VISEE_SOL_SUIVI else C.VISEE_SOL_SUIVI_HANCHE)
	if auto then
		suivi = math.max(suivi, C.VISEE_AUTO_SUIVI)
	end
	local force = math.min(0.9, proche * suivi * dose)
	local maxi = math.rad(C.VISEE_AIR_VITESSE) * dt
	local dLacet = math.clamp(((lacet1 - lacet0 + math.pi) % (2 * math.pi) - math.pi) * force, -maxi, maxi)
	local dTangage = math.clamp((tangage1 - tangage0) * force, -maxi, maxi)
	local lacet, tangage = angles(regard)
	if auto and actif then
		-- la fin du geste : quelques degrés par seconde vers lui, de plus en plus doucement en arrivant
		local pas = math.rad(C.VISEE_AUTO_VITESSE) * dose * proche * math.clamp(ecart / 2, 0, 1) * dt
		local versLacet, versTangage = (lacet1 - lacet + math.pi) % (2 * math.pi) - math.pi, tangage1 - tangage
		local reste = math.max(1e-4, math.sqrt(versLacet ^ 2 + versTangage ^ 2))
		dLacet += versLacet * math.min(1, pas / reste)
		dTangage += versTangage * math.min(1, pas / reste)
	end
	return CFrame.new(visee.Position)
		* CFrame.Angles(0, lacet + dLacet, 0)
		* CFrame.Angles(math.clamp(tangage + dTangage, -1.38, 1.38), 0, 0)
end

return ViseeAir
