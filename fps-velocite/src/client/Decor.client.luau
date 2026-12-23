--!strict
-- 🎡 LE DÉCOR ANIMÉ DES CARTES (sur l'écran de chaque joueur, donc gratuit pour le serveur)
-- Le serveur pose des étiquettes « Decor_… » (voir server/Cartes/Kit.luau) :
--   Tourne (Vitesse)   Flotte (Hauteur, Vitesse)   Clignote (Periode, Faible)   Defile (Vers, Duree)
-- Les croix de soin tournent et flottent aussi ; elles s'effacent quand elles viennent d'être prises.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sons = require(ReplicatedStorage.Shared.Sons)
local Reglages = require(script.Parent.Reglages)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

type Mobile = { objet: PVInstance, base: CFrame, tourne: number, hauteur: number, vitesse: number, phase: number, vers: Vector3?, duree: number }
type Lampe = { part: BasePart, periode: number, faible: number, normal: number, phase: number }

local mobiles: { [Instance]: Mobile } = {}
local lampes: { [Instance]: Lampe } = {}

local function nombre(i: Instance, nom: string, defaut: number): number
	local v = i:GetAttribute(nom)
	return if typeof(v) == "number" then v else defaut
end

local function mobile(i: Instance): Mobile?
	if not i:IsA("PVInstance") then
		return nil
	end
	local deja = mobiles[i]
	if deja then
		return deja
	end
	local m: Mobile = { objet = i, base = i:GetPivot(), tourne = 0, hauteur = 0, vitesse = 1, phase = math.random() * 10, vers = nil, duree = 10 }
	mobiles[i] = m
	return m
end

local GENRES: { [string]: (Instance) -> () } = {
	Decor_Tourne = function(i: Instance)
		local m = mobile(i)
		if m then
			m.tourne = nombre(i, "Vitesse", 1)
		end
	end,
	Decor_Flotte = function(i: Instance)
		local m = mobile(i)
		if m then
			m.hauteur = nombre(i, "Hauteur", 0.5)
			m.vitesse = nombre(i, "Vitesse", 1.5)
		end
	end,
	Decor_Defile = function(i: Instance)
		local m = mobile(i)
		local vers = i:GetAttribute("Vers")
		if m and typeof(vers) == "Vector3" then
			m.vers = vers
			m.duree = math.max(1, nombre(i, "Duree", 12))
			m.phase = math.random() * m.duree
		end
	end,
	Decor_Clignote = function(i: Instance)
		if i:IsA("BasePart") then
			lampes[i] = { part = i, periode = nombre(i, "Periode", 1.5), faible = nombre(i, "Faible", 0.8), normal = i.Transparency, phase = math.random() * 5 }
		end
	end,
}
for etiquette, ajouter in GENRES do
	CollectionService:GetInstanceAddedSignal(etiquette):Connect(ajouter)
	CollectionService:GetInstanceRemovedSignal(etiquette):Connect(function(i)
		mobiles[i] = nil
		lampes[i] = nil
	end)
	for _, i in CollectionService:GetTagged(etiquette) do
		ajouter(i)
	end
end

--------------------------------------------------------------------------------
-- Les soins
--------------------------------------------------------------------------------

type Soin = { base: CFrame, parts: { BasePart }, lumieres: { Light }, dispo: boolean, phase: number }
local soins: { [Model]: Soin } = {}

local function ajouterSoin(i: Instance)
	if not i:IsA("Model") or soins[i] then
		return
	end
	local modele = i
	local s: Soin = { base = modele:GetPivot(), parts = {}, lumieres = {}, dispo = true, phase = math.random() * 6 }
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Racine" then
			table.insert(s.parts, d)
		elseif d:IsA("Light") then
			table.insert(s.lumieres, d)
		end
	end
	soins[modele] = s
	local function maj(silencieux: boolean)
		s.dispo = modele:GetAttribute("Disponible") ~= false
		for _, p in s.parts do
			p.LocalTransparencyModifier = if s.dispo then 0 else 0.85
		end
		for _, l in s.lumieres do
			l.Enabled = s.dispo
		end
		if not silencieux then
			Sons.jouer(if s.dispo then "apparition" else "soin", { position = s.base.Position, portee = 150 })
		end
	end
	maj(true)
	modele:GetAttributeChangedSignal("Disponible"):Connect(function()
		maj(false)
	end)
end
CollectionService:GetInstanceAddedSignal("Soin"):Connect(ajouterSoin)
CollectionService:GetInstanceRemovedSignal("Soin"):Connect(function(i)
	soins[i :: Model] = nil
end)
for _, i in CollectionService:GetTagged("Soin") do
	ajouterSoin(i)
end

--------------------------------------------------------------------------------

local prochainesLampes = 0

-- On éteint les lumières lointaines : une carte en a jusqu'à 280, et de loin on ne voit que les néons, pas leur lueur.
-- Réglage « effets réduits » (petits ordinateurs) : on les éteint bien plus près, et on enlève les ombres.
local LUMIERES_LOIN = 260
local LUMIERES_LOIN_REDUIT = 65
local eteintes: { [Light]: boolean } = {}
local prochainTri = 0
local reduit = false
-- toutes les lumières de la carte, relevées une fois de temps en temps (parcourir la carte est long)
local lumieresCarte: { Light } = {}
local carteRelevee: any = nil
local releverA = 0
local function trierLumieres(oeil: Vector3)
	if Reglages.reduits() ~= reduit then
		reduit = Reglages.reduits()
		Lighting.GlobalShadows = not reduit
	end
	-- (en duel, les autres arènes sont rangées par Mondes.client.luau : il n'y a que la nôtre)
	local duels = if joueur:GetAttribute("Duel") then workspace:FindFirstChild("Duels") else nil
	local arene: Instance? = if duels then duels else workspace:FindFirstChild("Arene")
	if not arene then
		return
	end
	for l in eteintes do
		if not l.Parent then
			eteintes[l] = nil
		end
	end
	local t = os.clock()
	if arene ~= carteRelevee or t >= releverA then
		carteRelevee, releverA = arene, t + 12
		table.clear(lumieresCarte)
		local desSoins: { [Instance]: boolean } = {} -- celles-là s'allument quand le soin est prêt
		for _, s in soins do
			for _, l in s.lumieres do
				desSoins[l] = true
			end
		end
		for _, d in arene:GetDescendants() do
			if d:IsA("Light") and not desSoins[d] then
				table.insert(lumieresCarte, d)
			end
		end
	end
	for _, l in lumieresCarte do
		if l.Parent then
			local porteur = l.Parent
			local limite = if reduit then LUMIERES_LOIN_REDUIT else LUMIERES_LOIN
			if eteintes[l] then
				limite -= limite * 0.08 -- (sinon une lampe juste à la limite clignoterait)
			end
			local loin = porteur:IsA("BasePart") and (porteur.Position - oeil).Magnitude > limite
			if loin and l.Enabled then
				eteintes[l] = true
				l.Enabled = false
			elseif not loin and eteintes[l] then
				eteintes[l] = nil
				l.Enabled = true
			end
		end
	end
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local oeil = camera.CFrame.Position
	for objet, m in mobiles do
		if not objet.Parent then
			mobiles[objet] = nil
			continue
		end
		local base = m.base
		local vers = m.vers
		if vers then
			local avance = ((t + m.phase) % m.duree) / m.duree
			local depart = base.Position
			m.objet:PivotTo(CFrame.new(depart:Lerp(vers, avance)) * base.Rotation)
		elseif (base.Position - oeil).Magnitude < 420 then
			m.objet:PivotTo(base * CFrame.new(0, math.sin(t * m.vitesse + m.phase) * m.hauteur, 0) * CFrame.Angles(0, t * m.tourne, 0))
		end
	end
	for modele, s in soins do
		if modele.Parent and (s.base.Position - oeil).Magnitude < 220 then
			modele:PivotTo(s.base * CFrame.new(0, math.sin(t * 2 + s.phase) * 0.4, 0) * CFrame.Angles(0, t * 1.6, 0))
		end
	end
	if t >= prochainTri then
		prochainTri = t + 1
		trierLumieres(oeil)
	end
	if t >= prochainesLampes then
		prochainesLampes = t + 0.05
		for objet, l in lampes do
			if not objet.Parent then
				lampes[objet] = nil
				continue
			end
			local q = 0.5 + 0.5 * math.sin((t + l.phase) / l.periode * 2 * math.pi)
			l.part.Transparency = l.normal + (l.faible - l.normal) * q * q
		end
	end
end)
