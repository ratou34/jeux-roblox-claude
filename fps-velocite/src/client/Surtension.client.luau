--!strict
-- ⚡ LE MODE SURTENSION, CÔTÉ JOUEUR : le noyau (au sol ou au-dessus de son porteur), son repère
-- visible de partout, et le bandeau qui dit quoi faire.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)

local moi: Instance = Players.LocalPlayer
local camera = workspace.CurrentCamera
local CENTRE = Enum.TextXAlignment.Center
local OR, BLEU, ROUGE = Color3.fromRGB(255, 205, 60), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 80, 60)

--------------------------------------------------------------------------------
-- Le noyau : une sphère, deux anneaux qui tournent, des éclairs
--------------------------------------------------------------------------------

local noyau = Instance.new("Model")
noyau.Name = "Noyau"
local function piece(taille: Vector3, forme: Enum.PartType, transparence: number): Part
	local p = Instance.new("Part")
	p.Shape = forme
	p.Size = taille
	p.Material = Enum.Material.Neon
	p.Transparency = transparence
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = noyau
	return p
end
local coeur = piece(Vector3.one * 1.7, Enum.PartType.Ball, 0)
local halo = piece(Vector3.one * 2.9, Enum.PartType.Ball, 0.72)
local anneaux: { { part: Part, a: number, g: number } } = {}
for g = 1, 2 do
	for i = 0, 9 do
		table.insert(anneaux, { part = piece(Vector3.new(0.18, 0.5, 1.45), Enum.PartType.Block, 0.05), a = i / 10 * 2 * math.pi, g = g })
	end
end
local lumiere = Instance.new("PointLight")
lumiere.Range = 26
lumiere.Brightness = 3
lumiere.Parent = coeur
local eclairs = Instance.new("ParticleEmitter")
eclairs.Texture = "rbxasset://textures/particles/sparkles_main.dds"
eclairs.Rate = 24
eclairs.Lifetime = NumberRange.new(0.3, 0.7)
eclairs.Speed = NumberRange.new(4, 9)
eclairs.SpreadAngle = Vector2.new(180, 180)
eclairs.LightEmission = 1
eclairs.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
eclairs.Parent = coeur

-- le repère : visible à travers les murs, avec la distance
local repere = Instance.new("BillboardGui")
repere.Name = "RepereNoyau"
repere.AlwaysOnTop = true
repere.LightInfluence = 0
repere.Size = UDim2.fromOffset(120, 56)
repere.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
repere.Adornee = coeur
repere.ResetOnSpawn = false
repere.Enabled = false
repere.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local losange = UI.cadre({ Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundColor3 = OR }, repere)
UI.contour(losange, Color3.new(0, 0, 0), 0.4, 2)
local distance = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 28), TextSize = 16, TextXAlignment = CENTRE }, repere))

--------------------------------------------------------------------------------
-- Le bandeau, sous le chrono
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("SurtensionHookshot", 2)
gui.Enabled = false
local bandeau = UI.cadre({ Size = UDim2.fromOffset(420, 38), Position = UDim2.new(0.5, 0, 0, 104), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.2 }, racine)
UI.arrondi(bandeau)
local trait = UI.cadre({ Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = OR }, bandeau)
local texte = UI.texte({ Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(12, 0), TextSize = 20, TextXAlignment = CENTRE }, bandeau)

local valeur = ReplicatedStorage:WaitForChild("NoyauPorteur") :: ObjectValue

local function teinter(c: Color3)
	for _, p in noyau:GetChildren() do
		if p:IsA("BasePart") then
			p.Color = c
		end
	end
	lumiere.Color = c
	eclairs.Color = ColorSequence.new(c)
	losange.BackgroundColor3 = c
	trait.BackgroundColor3 = c
end

local dernier: Instance? = nil
local premierNoyau = true
local function surPorteur()
	local p = valeur.Value
	local dedans = not Etat.menuPrincipal and Etat.entrainement == nil and Etat.duel == nil and Modes.actuel().id == "Surtension"
	teinter(if p == moi then BLEU elseif p then ROUGE else OR)
	if dedans and Etat.annoncer then
		if p == moi then
			Sons.jouer("serie", { groupe = "Interface" })
			Etat.annoncer("TU AS LE NOYAU", "Cours ! Plus tu vas vite, plus tu marques.", BLEU, 2.2)
		elseif dernier == moi then
			Sons.jouer("degats", { groupe = "Interface", volume = 0.6 })
		elseif p == nil and dernier == nil and premierNoyau then
			premierNoyau = false
		end
	end
	dernier = p
end
valeur:GetPropertyChangedSignal("Value"):Connect(surPorteur)
surPorteur()

local angle = 0
RunService.RenderStepped:Connect(function(dt: number)
	local enMode = Modes.actuel().id == "Surtension"
	local porteur = valeur.Value
	local pose = ReplicatedStorage:GetAttribute("NoyauPosition")
	local ou: Vector3? = nil
	if enMode then
		if porteur then
			local perso = Combattants.personnage(porteur)
			local r = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			ou = if r then r.Position + Vector3.new(0, 5.2, 0) else nil
		elseif typeof(pose) == "Vector3" then
			ou = pose
		end
	end
	local visible = ou ~= nil and Etat.entrainement == nil and Etat.duel == nil
	noyau.Parent = if visible then workspace else nil
	repere.Enabled = visible and porteur ~= moi and not Etat.menuOuvert
	gui.Enabled = enMode and not Etat.menuPrincipal and not Etat.menuOuvert and Etat.entrainement == nil and Etat.duel == nil
	if not ou or not visible then
		texte.Text = "Le noyau arrive…"
		return
	end
	angle += dt * (if porteur then 5 else 2.4)
	-- porté par nous, il flotterait devant la caméra : on ne garde que sa lumière
	local cache = porteur == moi
	local cf = CFrame.new(ou + Vector3.new(0, math.sin(angle * 0.8) * 0.3, 0))
	coeur.CFrame = cf
	halo.CFrame = cf
	coeur.LocalTransparencyModifier = if cache then 1 else 0
	halo.LocalTransparencyModifier = if cache then 1 else 0
	eclairs.Enabled = not cache and not Reglages.reduits()
	for _, a in anneaux do
		local penche = if a.g == 1 then CFrame.Angles(0.5, angle, 0) else CFrame.Angles(-0.9, -angle * 1.3, 0.6)
		a.part.CFrame = cf * penche * CFrame.Angles(0, a.a, 0) * CFrame.new(if a.g == 1 then 2.3 else 2.9, 0, 0)
		a.part.LocalTransparencyModifier = if cache then 1 else 0
	end
	local d = (ou - camera.CFrame.Position).Magnitude
	distance.Text = `{math.floor(d + 0.5)} m`
	if porteur == moi then
		local gain = Modes.gain(Etat.vitesse)
		texte.Text = if gain == 0 then "TU AS LE NOYAU : trop lent, cours !" else `TU AS LE NOYAU : +{gain} par seconde`
		texte.TextColor3 = if gain == 0 then ROUGE elseif gain >= 3 then OR else UI.BLANC
	elseif porteur then
		texte.Text = `{Combattants.nom(porteur)} a le noyau : +{Modes.POINTS_PORTEUR} pour l'éliminer`
		texte.TextColor3 = UI.BLANC
	else
		texte.Text = `Noyau libre à {math.floor(d + 0.5)} m : attrape-le !`
		texte.TextColor3 = OR
	end
end)
