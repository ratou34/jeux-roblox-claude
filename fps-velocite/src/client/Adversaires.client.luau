--!strict
-- 🔴 VOIR SES ADVERSAIRES : un contour lumineux autour d'eux et notre propre barre de vie,
-- à la place du nom et de la barre de Roblox. Rien de tout ça ne se voit à travers les murs…
-- sauf un coéquipier en 2V2 : en bleu, toujours visible, pour savoir où il est.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)

local joueur: Instance = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ALLIE = Color3.fromRGB(80, 150, 255)
local ROUGE = Color3.fromRGB(255, 56, 44)
-- Le contour prend une couleur qui n'existe pas dans le décor : jamais rouge sur la lave ou les briques.
local CONTOURS: { [string]: Color3 } = {
	Forge = Color3.fromRGB(40, 235, 255), -- lave rouge et orange
	Toits = Color3.fromRGB(120, 255, 40), -- briques et coucher de soleil
	Neon = Color3.fromRGB(255, 236, 40), -- violet, rose et bleu
	Orbite = Color3.fromRGB(255, 48, 60), -- blanc, bleu et noir
	Temple = Color3.fromRGB(255, 40, 90), -- pierre et feuilles vertes
	Glacier = Color3.fromRGB(255, 34, 60), -- neige et glace bleue
}
local CHOIX: { [string]: Color3 } = {
	Rouge = Color3.fromRGB(255, 48, 60), Cyan = Color3.fromRGB(40, 235, 255), Vert = Color3.fromRGB(120, 255, 40), Jaune = Color3.fromRGB(255, 236, 40), Rose = Color3.fromRGB(255, 70, 220),
}
local PORTEE_BARRE = 260
local PORTEE_NOM = 110
local ECLAIR = 0.12 -- secondes

type Marque = {
	perso: Model,
	hum: Humanoid,
	contour: Highlight,
	panneau: BillboardGui,
	nom: TextLabel,
	fond: Frame,
	perte: Frame,
	pleine: Frame,
	couleur: Color3,
	vie: number,
	eclair: number, -- touché : son contour est blanc jusqu'à ce moment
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
	contour.FillTransparency = 1 -- le contour seulement : le corps garde ses vraies couleurs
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
	local nom = UI.ombre(UI.texte({ Size = UDim2.new(1, 60, 0, 20), Position = UDim2.new(0, -30, 1, -30), Text = Combattants.nom(c), TextColor3 = if c:GetAttribute("VIP") then UI.JAUNE else UI.BLANC, TextXAlignment = Enum.TextXAlignment.Center }, panneau))
	local fond = UI.cadre({ Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25 }, panneau)
	local interieur = UI.boite({ Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1) }, fond)
	local perte = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.BLANC }, interieur)
	local pleine = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = ROUGE }, interieur)
	return { perso = perso, hum = hum, contour = contour, panneau = panneau, nom = nom, fond = fond, perte = perte, pleine = pleine, couleur = ROUGE, vie = hum.Health, eclair = 0, fantome = hum.Health }
end

local function recenser()
	local presents: { [Instance]: boolean } = {}
	local duel = Etat.duel
	local arene = if duel then ArenesDuel.liste[tostring(duel:GetAttribute("Carte"))] else nil
	local couleur = CHOIX[Reglages.valeurs.couleurContour] or (if arene then arene.contour else CONTOURS[tostring(ReplicatedStorage:GetAttribute("Carte") or "")]) or ROUGE
	Etat.couleurEnnemis = couleur
	for _, c in Combattants.dans(Combattants.vu(joueur)) do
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
			local allie = Combattants.allies(joueur, c)
			m.couleur = if allie then ALLIE else couleur
			if m.eclair == 0 then
				m.contour.OutlineColor = m.couleur
			end
			m.contour.DepthMode = if allie then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
			m.pleine.BackgroundColor3 = if allie then ALLIE else couleur
			m.panneau.AlwaysOnTop = allie
			m.contour.Enabled = allie or Reglages.valeurs.contours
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
		if Etat.ralenti then -- les vrais corps sont cachés (recenser() rallume les contours ensuite)
			m.panneau.Enabled, m.contour.Enabled = false, false
			continue
		end
		-- il prend un coup : son contour flashe en blanc
		if vie < m.vie - 0.5 then
			m.eclair = t + ECLAIR
			m.contour.OutlineColor = UI.BLANC
		elseif m.eclair > 0 and t >= m.eclair then
			m.eclair = 0
			m.contour.OutlineColor = m.couleur
		end
		m.vie = vie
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
