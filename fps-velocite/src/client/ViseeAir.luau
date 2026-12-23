--!strict
-- 🪂 VISER EN L'AIR
-- Quand on vole à 60 studs par seconde, la cible glisse toute seule hors du viseur, même sans toucher la
-- souris. Ici, une partie de ce glissement est rattrapée : la visée reste posée sur l'adversaire visé.
-- Ça ne tire JAMAIS la visée vers lui : si on vise à côté, on reste à côté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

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
local function chercher(oeil: Vector3, regard: Vector3): BasePart?
	local meilleure: BasePart?, meilleur = nil, math.cos(math.rad(C.VISEE_AIR_ANGLE))
	for _, c in Combattants.autour(joueur) do
		local perso = if c ~= joueur and not Combattants.allies(joueur, c) then Combattants.personnage(c) else nil
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hum and hum.Health > 0 and corps then
			local vers = corps.Position - oeil
			local accord = if vers.Magnitude > 1 and vers.Magnitude < C.VISEE_AIR_PORTEE then vers.Unit:Dot(regard) else -1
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
function ViseeAir.corriger(visee: CFrame, oeil: Vector3, dt: number): CFrame
	local enLair = Etat.mode ~= "Sol" and Etat.mode ~= "Glissade"
	if not enLair or not Reglages.valeurs.aideAir or dt <= 0 then
		oublier()
		return visee
	end
	local regard = visee.LookVector
	local t = os.clock()
	if t >= prochaineRecherche then
		prochaineRecherche = t + 0.08
		params.FilterDescendantsInstances = Lieux.solides()
		local nouvelle = chercher(oeil, regard)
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
	local proche = math.clamp((C.VISEE_AIR_ANGLE - ecart) / (C.VISEE_AIR_ANGLE * 0.5), 0, 1)
	local vise = Etat.zoomFov ~= nil
	Etat.freinVisee = 1 - (1 - C.VISEE_AIR_FREIN) * proche * (if vise then 1 else 0.6)
	if not avant or proche <= 0 then
		return visee
	end
	local lacet0, tangage0 = angles(avant)
	local lacet1, tangage1 = angles(direction)
	local force = proche * (if vise then C.VISEE_AIR_SUIVI else C.VISEE_AIR_SUIVI_HANCHE)
	local maxi = math.rad(C.VISEE_AIR_VITESSE) * dt
	local dLacet = math.clamp(((lacet1 - lacet0 + math.pi) % (2 * math.pi) - math.pi) * force, -maxi, maxi)
	local dTangage = math.clamp((tangage1 - tangage0) * force, -maxi, maxi)
	local lacet, tangage = angles(regard)
	return CFrame.new(visee.Position)
		* CFrame.Angles(0, lacet + dLacet, 0)
		* CFrame.Angles(math.clamp(tangage + dTangage, -1.38, 1.38), 0, 0)
end

return ViseeAir
