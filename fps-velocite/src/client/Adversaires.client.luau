--!strict
-- 🔴 VOIR SES ADVERSAIRES : un contour lumineux autour d'eux et notre propre barre de vie,
-- à la place du nom et de la barre de Roblox. Rien de tout ça ne se voit à travers les murs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)

local joueur: Instance = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ROUGE = Color3.fromRGB(255, 56, 44)
-- sur la carte de lave tout est déjà rouge et orange : le contour y est bleu clair
local CONTOURS: { [string]: Color3 } = { Forge = Color3.fromRGB(90, 220, 255) }
local PORTEE_BARRE = 260
local PORTEE_NOM = 110

type Marque = {
	perso: Model,
	hum: Humanoid,
	contour: Highlight,
	panneau: BillboardGui,
	nom: TextLabel,
	fond: Frame,
	perte: Frame,
	pleine: Frame,
	fantome: number, -- la partie blanche, qui descend doucement après un coup
}
local marques: { [Instance]: Marque } = {}

local function enlever(c: Instance)
	local m = marques[c]
	if m then
		m.contour:Destroy()
		m.panneau:Destroy()
		marques[c] = nil
	end
end

local function creer(c: Instance, perso: Model, hum: Humanoid, tete: BasePart): Marque
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local contour = Instance.new("Highlight")
	contour.Name = "ContourAdversaire"
	contour.FillTransparency = 0.72
	contour.OutlineTransparency = 0
	contour.DepthMode = Enum.HighlightDepthMode.Occluded
	contour.Adornee = perso
	contour.Parent = perso

	local panneau = Instance.new("BillboardGui")
	panneau.Name = "BarreAdversaire"
	panneau.Adornee = tete
	panneau.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	panneau.LightInfluence = 0
	panneau.MaxDistance = PORTEE_BARRE
	panneau.ClipsDescendants = false
	panneau.Parent = perso
	local nom = UI.ombre(UI.texte({ Size = UDim2.new(1, 60, 0, 20), Position = UDim2.new(0, -30, 1, -30), Text = Combattants.nom(c), TextXAlignment = Enum.TextXAlignment.Center }, panneau))
	local fond = UI.cadre({ Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25 }, panneau)
	local interieur = UI.boite({ Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1) }, fond)
	local perte = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.BLANC }, interieur)
	local pleine = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = ROUGE }, interieur)
	return { perso = perso, hum = hum, contour = contour, panneau = panneau, nom = nom, fond = fond, perte = perte, pleine = pleine, fantome = hum.Health }
end

local function recenser()
	local presents: { [Instance]: boolean } = {}
	local couleur = CONTOURS[tostring(ReplicatedStorage:GetAttribute("Carte") or "")] or ROUGE
	for _, c in Combattants.tous() do
		local perso = if c ~= joueur then Combattants.personnage(c) else nil
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		local tete = perso and perso:FindFirstChild("Head") :: BasePart?
		if perso and hum and tete and hum.Health > 0 then
			presents[c] = true
			local connue = marques[c]
			if connue and connue.perso ~= perso then
				enlever(c)
			end
			local m = marques[c] or creer(c, perso, hum, tete)
			marques[c] = m
			m.contour.OutlineColor = couleur
			m.contour.FillColor = couleur
			m.contour.Enabled = Reglages.valeurs.contours
		end
	end
	for c in marques do
		if not presents[c] then
			enlever(c)
		end
	end
end

local prochain = 0
RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	if t >= prochain then
		prochain = t + 0.25
		recenser()
	end
	local oeil = camera.CFrame.Position
	local s = UI.facteur()
	for c, m in marques do
		local racine = m.perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		local vie = m.hum.Health
		if vie <= 0 or not racine then
			enlever(c)
			continue
		end
		local d = (racine.CFrame.Position - oeil).Magnitude
		m.panneau.Enabled = d < PORTEE_BARRE
		if d < PORTEE_BARRE then
			-- la barre rétrécit avec la distance, sans jamais devenir illisible
			local e = s * math.clamp(1.25 - d / 200, 0.5, 1.15)
			m.panneau.Size = UDim2.fromOffset(104 * e, 34)
			m.fond.Size = UDim2.new(1, 0, 0, math.max(5, 9 * e))
			m.nom.Visible = d < PORTEE_NOM
			m.nom.TextSize = math.max(12, 18 * e)
			local max = math.max(1, m.hum.MaxHealth)
			m.fantome = if vie >= m.fantome then vie else math.max(vie, m.fantome - dt * 90)
			m.pleine.Size = UDim2.fromScale(math.clamp(vie / max, 0, 1), 1)
			m.perte.Size = UDim2.fromScale(math.clamp(m.fantome / max, 0, 1), 1)
		end
	end
end)
