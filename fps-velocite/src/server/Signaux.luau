--!strict
-- 📍 SIGNALER, EN 2V2 : on montre un ennemi ou un endroit à son coéquipier.
-- Le repère reste là où l'ennemi a été vu : il ne le suit pas à travers les murs.
-- Un coéquipier bot écoute aussi : il va s'en prendre à l'ennemi signalé.

local Combattants = require(game:GetService("ReplicatedStorage").Shared.Combattants)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Reseau)
local Bots = require(script.Parent.Bots)
local Combat = require(script.Parent.Combat)

local Signaux = {}

local ATTENTE = 0.6 -- secondes entre deux signaux d'un même joueur
local PORTEE = 500

local dernier: { [Player]: number } = {}

local function racineDe(c: Instance): BasePart?
	local perso = Combattants.personnage(c)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return if perso and hum and hum.Health > 0 then perso:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function signaler(joueur: Player, quoi: any)
	local t = os.clock()
	local moi = racineDe(joueur)
	if not joueur:GetAttribute("Duel") or not Combat.enCours(joueur) or not moi or t - (dernier[joueur] or 0) < ATTENTE then
		return
	end
	local cible: Instance? = nil
	local ou: Vector3
	if typeof(quoi) == "Instance" then
		local c = quoi :: Instance
		local racine = if c ~= joueur and Combattants.monde(c) == Combattants.monde(joueur) and not Combattants.allies(c, joueur) then racineDe(c) else nil
		if not racine then
			return
		end
		cible, ou = c, racine.Position
	elseif typeof(quoi) == "Vector3" and (quoi :: Vector3).Magnitude < 1e5 then -- (faux aussi pour NaN)
		ou = quoi
	else
		return
	end
	if (ou - moi.Position).Magnitude > PORTEE then
		return
	end
	dernier[joueur] = t
	for _, c in Combattants.autour(joueur) do
		if c == joueur or Combattants.allies(c, joueur) then
			if c:IsA("Player") then
				Remotes.Signal:FireClient(c, joueur, ou, cible ~= nil)
			elseif cible then
				Bots.signaler(c, cible)
			end
		end
	end
end

function Signaux.demarrer()
	Remotes.Signal.OnServerEvent:Connect(signaler)
	game:GetService("Players").PlayerRemoving:Connect(function(joueur)
		dernier[joueur] = nil
	end)
end

return Signaux
