--!strict
-- 🌟 EFFETS DES AUTRES JOUEURS ET DE L'ARÈNE
-- Tirs et grappins des autres, explosions, soins qui tournent sur eux-mêmes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Effets = require(script.Parent.EffetsVisuels)
local Animations = require(script.Parent.AnimationsArmes)
local EffetsSkins = require(script.Parent.EffetsSkins)
local Etat = require(script.Parent.Etat)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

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
	local skin = Assembleur.skinValide(tireur:GetAttribute("Skin_" .. nomArme))
	-- de loin, version simple : on ne verrait pas les détails et le jeu reste fluide
	local loin = (camera.CFrame.Position - depart).Magnitude > 140
	if not loin then
		EffetsSkins.tir(skin, nomArme, function(): CFrame?
			if poignee and poignee.Parent and bouche then
				return poignee.CFrame * CFrame.new(bouche)
			end
			return if fins[1] then CFrame.lookAt(depart, fins[1]) else CFrame.new(depart)
		end, tireur)
	end
	Sons.jouer(string.lower(nomArme) .. "_tir", { position = depart, vitesse = EffetsSkins.hauteurSon(skin), variation = 0.06, portee = 500 })
	local mecanique = Animations.SONS_TIR[nomArme]
	if mecanique and not loin then
		task.delay(mecanique.retard, function()
			Sons.jouer(mecanique.son, { position = depart, volume = 0.6, portee = 90 })
		end)
	end
	local premier = fins[1]
	if typeof(premier) == "Vector3" then
		Sons.jouer("impact", { position = premier, variation = 0.15, volume = 0.6, portee = 120 })
	end
	for _, fin in fins do
		if typeof(fin) == "Vector3" then
			EffetsSkins.balle(skin, nomArme, depart, fin, loin or #fins > 1)
			if (fin - depart).Magnitude < arme.portee * 0.95 and (fin - depart).Magnitude > 1 then
				EffetsSkins.impact(skin, nomArme, fin, depart - fin, loin or #fins > 1)
			end
		end
	end
end)

Remotes.Explosion.OnClientEvent:Connect(function(centre: Vector3, rayon: number, skin: string?)
	EffetsSkins.explosion(skin, centre, rayon)
	Sons.jouer("explosion", { position = centre, variation = 0.06, portee = 700 })
	local distance = (camera.CFrame.Position - centre).Magnitude
	if distance < rayon * 5 then
		local force = (1 - distance / (rayon * 5)) * 6
		Etat.secousse += Vector2.new(-force, (math.random() - 0.5) * force)
	end
end)

-- Le sifflement des roquettes en vol
local function surEffetAjoute(e: Instance)
	if e.Name == "Roquette" and e:IsA("Model") then
		local corps = e.PrimaryPart or e:FindFirstChildWhichIsA("BasePart")
		if corps then
			local b = Sons.boucle("roquette_vol", corps, { portee = 300 })
			b:volume(1)
			local skin = e:GetAttribute("Skin")
			EffetsSkins.roquette(if typeof(skin) == "string" then skin else nil, corps)
		end
	end
end
task.spawn(function()
	local dossierEffets = workspace:WaitForChild("Effets", 30)
	if dossierEffets then
		dossierEffets.ChildAdded:Connect(surEffetAjoute)
	end
end)

-- Les sauts, dashs, glissades… des autres joueurs
local SONS_MOUVEMENT: { [string]: string } = {
	double_saut = "double_saut",
	saut_mural = "saut_mural",
	dash = "dash",
	glisse = "glissade",
	mur = "course_murale",
	frappe = "frappe_sol",
	trampoline = "trampoline",
	escalade = "escalade",
}
Remotes.MouvementAutre.OnClientEvent:Connect(function(autre: Player, nom: string)
	local son = SONS_MOUVEMENT[nom]
	local perso = autre.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if son and racine then
		Sons.jouer(son, { parent = racine, variation = 0.06, portee = 220 })
	end
end)

-- Les pas des autres joueurs (on entend arriver les ennemis), à la place des pas par défaut
local distancesPas: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.Heartbeat:Connect(function(dt)
	if Sons.etat() ~= "ok" then
		return
	end
	for _, autre in Players:GetPlayers() do
		local perso = autre.Character
		if autre == joueur or not perso then
			continue
		end
		local h = perso:FindFirstChildOfClass("Humanoid")
		local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not h or not racine or h.Health <= 0 then
			continue
		end
		local course = racine:FindFirstChild("Running")
		if course and course:IsA("Sound") and course.Volume > 0 then
			course.Volume = 0
		end
		local v = racine.AssemblyLinearVelocity
		local vitesse = Vector3.new(v.X, 0, v.Z).Magnitude
		if h.FloorMaterial ~= Enum.Material.Air and vitesse > 6 and vitesse < 45 then
			local d = (distancesPas[perso] or 0) + vitesse * dt
			if d >= 8 then
				d = 0
				Sons.jouer("pas", { parent = racine :: Instance, variation = 0.08, volume = math.clamp(vitesse / 31, 0.5, 1.1), portee = 110 })
			end
			distancesPas[perso] = d
		end
	end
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
		Sons.jouer("grappin_tir", { parent = racine, variation = 0.05, portee = 200 })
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
		local modele = instance
		table.insert(soins, { modele = modele, base = modele:GetPivot() })
		modele:GetAttributeChangedSignal("Disponible"):Connect(function()
			local dispo = modele:GetAttribute("Disponible") ~= false
			Sons.jouer(if dispo then "apparition" else "soin", { position = modele:GetPivot().Position, portee = 150 })
			for _, l in modele:GetDescendants() do
				if l:IsA("Light") then
					l.Enabled = dispo
				end
			end
		end)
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
