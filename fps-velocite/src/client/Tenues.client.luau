--!strict
-- 🪖 Tous les combattants qu'on voit tiennent leur arme à deux mains (le calcul est dans Tenue.luau).
-- Le nôtre aussi : on ne le voit pas en jouant, mais son ombre, l'action finale et l'écran de victoire le montrent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Tenue = require(script.Parent.Tenue)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local PORTEE = 170 -- plus loin, on ne verrait pas la différence

type Suivi = { outil: Instance, carrure: Vector3, tenue: Tenue.Tenue?, hum: Humanoid, buste: BasePart }
local suivis: { [Model]: Suivi } = {}

local function recenser()
	local oeil = camera.CFrame.Position
	local vus: { [Model]: boolean } = {}
	for _, c in Combattants.dans(Combattants.vu(joueur)) do
		local perso = Combattants.personnage(c)
		local buste = perso and perso:FindFirstChild("UpperTorso") -- (absent : un corps R6, on n'y touche pas)
		local main = perso and perso:FindFirstChild("RightHand")
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		local outil = perso and perso:FindFirstChild("ArmeVisible")
		if not perso or not buste or not buste:IsA("BasePart") or not main or not hum or not outil or not outil:IsA("Tool") or hum.Health <= 0 then
			continue
		end
		if (buste.Position - oeil).Magnitude > PORTEE then
			continue
		end
		vus[perso] = true
		local connu = suivis[perso]
		if connu and connu.outil == outil and connu.carrure == buste.Size and connu.tenue then
			continue
		end
		-- une nouvelle arme (ou un corps qui vient de changer de taille)
		if connu and connu.tenue then
			Tenue.lacher(connu.tenue) -- (sinon le buste tournerait une deuxième fois)
		end
		local attache = main:FindFirstChild("RightGripAttachment")
		local nom = tostring(outil:GetAttribute("Arme") or "")
		local gauche = Assembleur.point(nom, "MainGauche")
		local tenue = if attache and attache:IsA("Attachment") and gauche then Tenue.creer(perso, nom, attache.CFrame * outil.Grip:Inverse(), gauche) else nil
		suivis[perso] = { outil = outil, carrure = buste.Size, tenue = tenue, hum = hum, buste = buste }
	end
	for perso, s in suivis do
		if not vus[perso] then
			if s.tenue and perso.Parent and s.hum.Health > 0 then
				Tenue.lacher(s.tenue)
			end
			suivis[perso] = nil
		end
	end
end

local prochain = 0
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	if t >= prochain then
		prochain = t + 0.25
		recenser()
	end
	for _, s in suivis do
		if s.tenue and s.hum.Health > 0 and s.outil.Parent then
			Tenue.appliquer(s.tenue)
		end
	end
end)
