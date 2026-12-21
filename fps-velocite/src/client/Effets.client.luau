--!strict
-- 🌟 EFFETS DES AUTRES JOUEURS ET DE L'ARÈNE
-- Tirs et grappins des autres, explosions, soins qui tournent sur eux-mêmes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Effets = require(script.Parent.EffetsVisuels)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer

-- Tirs des autres joueurs : traînées depuis le canon de leur arme.
Remotes.EffetTir.OnClientEvent:Connect(function(tireur: Player, nomArme: string, origine: Vector3, fins: { Vector3 })
	if tireur == joueur or typeof(fins) ~= "table" then
		return
	end
	local arme = Armes.liste[nomArme]
	if not arme then
		return
	end
	local depart = origine
	local perso = tireur.Character
	local outil = perso and perso:FindFirstChild("ArmeVisible")
	local poignee = outil and outil:FindFirstChild("Handle") :: BasePart?
	local bouche = Assembleur.point(nomArme, "Bouche")
	if poignee and bouche then
		depart = (poignee.CFrame * CFrame.new(bouche)).Position
	end
	Effets.eclair(depart, arme.couleur)
	for _, fin in fins do
		if typeof(fin) == "Vector3" then
			Effets.traceur(depart, fin, arme.couleur, if nomArme == "Aiguille" then 0.18 else 0.07)
		end
	end
end)

Remotes.Explosion.OnClientEvent:Connect(function(centre: Vector3, rayon: number, couleur: Color3)
	Effets.explosion(centre, rayon, couleur)
end)

-- Grappins des autres joueurs
local cordes: { [Player]: Instance } = {}
Remotes.GrappinAutre.OnClientEvent:Connect(function(autre: Player, point: Vector3?)
	if cordes[autre] then
		cordes[autre]:Destroy()
		cordes[autre] = nil
	end
	local perso = autre.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if point and racine then
		local depart = racine:FindFirstChild("AttacheCordeAutre") :: Attachment?
		if not depart then
			local a = Instance.new("Attachment")
			a.Name = "AttacheCordeAutre"
			a.Position = Vector3.new(-0.8, 0.6, -0.6)
			a.Parent = racine
			depart = a
		end
		cordes[autre] = Effets.corde(depart :: Attachment, point)
	end
end)
Players.PlayerRemoving:Connect(function(autre)
	if cordes[autre] then
		cordes[autre]:Destroy()
		cordes[autre] = nil
	end
end)

-- Les croix de soin tournent et flottent ; elles disparaissent quand elles ont été ramassées.
type Soin = { modele: Model, base: CFrame }
local soins: { Soin } = {}

local function ajouterSoin(instance: Instance)
	if instance:IsA("Model") then
		table.insert(soins, { modele = instance, base = instance:GetPivot() })
	end
end
CollectionService:GetInstanceAddedSignal("Soin"):Connect(ajouterSoin)
for _, instance in CollectionService:GetTagged("Soin") do
	ajouterSoin(instance)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, soin in soins do
		local m = soin.modele
		if m.Parent then
			local dispo = m:GetAttribute("Disponible") ~= false
			m:PivotTo(soin.base * CFrame.new(0, math.sin(t * 2) * 0.4, 0) * CFrame.Angles(0, t * 1.6, 0))
			for _, part in m:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "Racine" then
					part.LocalTransparencyModifier = if dispo then 0 else 0.85
				end
			end
		end
	end
end)
