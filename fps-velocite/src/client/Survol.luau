--!strict
-- 🚁 LE SURVOL : pendant la présentation d'un duel, on voit l'arène de haut, puis la caméra plonge dans les
-- yeux du joueur juste avant le compte à rebours.
-- La vraie visée n'est jamais touchée : on change seulement ce qui s'affiche, après tout le reste.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lieux = require(game:GetService("ReplicatedStorage").Shared.Lieux)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local Survol = {}

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local HAUTEUR = 34 -- studs au-dessus du joueur, s'il y a la place
local MINIMUM = 7 -- sous un plafond trop bas, pas de survol
local PLONGEON = 1.1 -- secondes

type Vol = { debut: number, centre: Vector3, haut: number, plonge: number? }
local vol: Vol? = nil

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

-- La hauteur libre au-dessus d'un point
local function libre(p: Vector3): number
	local plafond = workspace:Raycast(p, Vector3.new(0, HAUTEUR + 3, 0), params)
	return if plafond then math.min(HAUTEUR, plafond.Distance - 3) else HAUTEUR
end

function Survol.arreter()
	vol = nil
	Etat.survol, Etat.hudCache = false, false
end

-- `centre` : le milieu de l'arène, que la caméra regarde
function Survol.commencer(centre: Vector3)
	local perso = joueur.Character
	local tete = perso and perso:FindFirstChild("Head") :: BasePart?
	if not tete or Reglages.confort() then
		return
	end
	params.FilterDescendantsInstances = Lieux.solides()
	local haut = libre(tete.Position)
	if haut >= MINIMUM then
		vol = { debut = os.clock(), centre = centre, haut = haut }
		Etat.survol, Etat.hudCache = true, true
	end
end

function Survol.plonger()
	local v = vol
	if v and not v.plonge then
		v.plonge = os.clock()
		Etat.hudCache = false
	end
end

RunService:BindToRenderStep("HookshotSurvol", Enum.RenderPriority.Last.Value, function()
	local v = vol
	if not v then
		return
	end
	local perso = joueur.Character
	if Etat.menuOuvert or not perso or not perso:FindFirstChild("Head") then
		Survol.arreter()
		return
	end
	local t = os.clock()
	local q = if v.plonge then math.clamp((t - v.plonge) / PLONGEON, 0, 1) else 0
	if q >= 1 then
		Survol.arreter()
		return
	end
	local vraie = camera.CFrame
	v.haut = math.min(v.haut, libre(vraie.Position)) -- (le personnage peut être posé à sa place juste après)
	if v.haut < MINIMUM then
		Survol.arreter()
		return
	end
	-- doucement au début et à la fin ; la hauteur part un peu après le regard
	local regard = q * q * (3 - 2 * q)
	local hauteur = v.haut * (1 - q * q * (3 - 2 * q)) * (1 - q * 0.3)
	local tourne = math.rad(16 - 8 * (t - v.debut)) -- un lent glissement de côté
	local oeil = vraie.Position + Vector3.new(0, hauteur, 0)
	local vers = v.centre - oeil
	if vers.Magnitude < 1 then
		return
	end
	local deHaut = CFrame.lookAt(oeil, oeil + CFrame.Angles(0, tourne, 0):VectorToWorldSpace(vers))
	camera.CFrame = CFrame.new(oeil) * deHaut.Rotation:Lerp(vraie.Rotation, regard)
	camera.FieldOfView += 6 * (1 - q)
end)

return Survol
