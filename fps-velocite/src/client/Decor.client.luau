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
local EffetsSkins = require(script.Parent.EffetsSkins)
local Reglages = require(script.Parent.Reglages)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

type Mobile = { objet: PVInstance, base: CFrame, tourne: number, hauteur: number, vitesse: number, phase: number, vers: Vector3?, duree: number }
type Lampe = { part: BasePart, periode: number, faible: number, normal: number, phase: number, repos: boolean }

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
			lampes[i] = { part = i, periode = nombre(i, "Periode", 1.5), faible = nombre(i, "Faible", 0.8), normal = i.Transparency, phase = math.random() * 5, repos = false }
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
			if (s.base.Position - camera.CFrame.Position).Magnitude < 120 then -- prise : un cercle vert s'ouvre ; de retour : il se referme
				local place = CFrame.lookAt(s.base.Position, s.base.Position + Vector3.yAxis, Vector3.xAxis)
				local leger = Reglages.niveau() >= 2 or Reglages.telephone()
				EffetsSkins.outils.anneau(function(): CFrame?
					return place
				end, Color3.fromRGB(96, 255, 168), if s.dispo then 3 else 0.6, if s.dispo then 0.6 else 3.4, 0.14, 0.4, if leger then 10 else 18, if s.dispo then 0 else 2)
				if not leger then
					EffetsSkins.outils.emettre("spores", place, if s.dispo then 5 else 14)
				end
			end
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
local LAMPES_LOIN = 140

-- CE QUI EST LOIN S'ÉTEINT, selon la qualité (Reglages.niveau : 0 = haute, 1 = moyenne, 2 = basse)
-- * les lumières : une carte en a jusqu'à 280, et de loin on ne voit que les néons, pas leur lueur ;
-- * les petits objets de décor (sans collision) : à cette distance, ils ne font plus que quelques pixels ;
-- * les particules du décor (fumée, braises).
-- Rien de solide ne disparaît jamais : une cachette reste une cachette sur tous les appareils.
local LUMIERES_LOIN = { [0] = 420, 90, 45 }
local LUMIERES_MAX = { [0] = 1000, 24, 10 } -- allumées en même temps
local PARTICULES_LOIN = { [0] = 400, 110, 0 }
local PARTICULES_TELEPHONE = 45 -- fumée et vapeur coûtent cher à un téléphone : seulement celles juste à côté
-- un objet est caché quand il est plus loin que sa taille × ce nombre
local DECOR_LOIN = { [0] = 190, 75, 45 }
local MOBILES_LOIN = { [0] = 420, 200, 110 } -- le décor qui bouge
local DECOR_GRAND = 14 -- studs : les plus grands objets restent toujours visibles

type Lumiere = { l: Light, porteur: Instance }
type Petit = { part: BasePart, taille: number, cache: boolean }
local eteintes: { [Instance]: boolean } = {}
local prochainTri = 0
local niveau = -1
-- ce qu'il y a dans la carte, relevé une fois de temps en temps (parcourir la carte est long)
local lumieresCarte: { Lumiere } = {}
local particulesCarte: { ParticleEmitter } = {}
local petits: { Petit } = {}
-- en qualité haute et en duel, les lampes les plus fortes font de vraies ombres (les joueurs, les caisses, les piliers)
local OMBRES_LAMPES = 5
local lampesOmbres: { Light } = {}
local prochainPetit = 1
local carteRelevee: any = nil
local releverA = 0
local carteChangee = false -- un objet est arrivé ou parti depuis le dernier relevé
local ecoutes: { RBXScriptConnection } = {}

local function relever(arene: Instance)
	table.clear(lumieresCarte)
	table.clear(particulesCarte)
	local avant: { [BasePart]: Petit } = {}
	for _, p in petits do
		avant[p.part] = p
	end
	table.clear(petits)
	prochainPetit = 1
	for _, d in arene:GetDescendants() do
		if d:IsA("Light") then
			local porteur: any = d.Parent
			if porteur and (porteur:IsA("BasePart") or porteur:IsA("Attachment")) then
				table.insert(lumieresCarte, { l = d, porteur = porteur })
			end
		elseif d:IsA("ParticleEmitter") then
			table.insert(particulesCarte, d)
		elseif d:IsA("BasePart") and not d.CanCollide and d.Transparency < 1 then
			local t = d.Size
			local taille = math.max(t.X, t.Y, t.Z)
			if taille < DECOR_GRAND then
				table.insert(petits, avant[d] or { part = d, taille = taille, cache = false })
			end
		end
	end
	-- les soins et les points de grappin servent à jouer : on les voit toujours (leur lueur, elle, s'éteint de loin comme les autres)
	local utiles: { [Instance]: boolean } = {}
	for _, etiquette in { "Soin", "PointGrappin", "Trampoline" } do
		for _, m in CollectionService:GetTagged(etiquette) do
			utiles[m] = true
			for _, d in m:GetDescendants() do
				utiles[d] = true
			end
		end
	end
	for i = #petits, 1, -1 do
		if utiles[petits[i].part] then
			table.remove(petits, i)
		end
	end
end

local function ombresDesLampes(oui: boolean)
	for _, l in lampesOmbres do
		l.Shadows = false
	end
	table.clear(lampesOmbres)
	if not oui then
		return
	end
	local fortes: { Light } = {}
	for _, x in lumieresCarte do
		if not x.l.Shadows and (x.l:IsA("PointLight") or x.l:IsA("SpotLight")) and (x.l :: any).Range >= 30 then
			table.insert(fortes, x.l)
		end
	end
	table.sort(fortes, function(a: Light, b: Light): boolean
		return (a :: any).Range * a.Brightness > (b :: any).Range * b.Brightness
	end)
	for i = 1, math.min(OMBRES_LAMPES, #fortes) do
		fortes[i].Shadows = true
		table.insert(lampesOmbres, fortes[i])
	end
end

local function regler(objet: Light | ParticleEmitter, allumer: boolean)
	if not allumer and (objet :: any).Enabled then
		eteintes[objet] = true;
		(objet :: any).Enabled = false
	elseif allumer and eteintes[objet] then
		eteintes[objet] = nil;
		(objet :: any).Enabled = true
	end
end

local function position(i: Instance, defaut: Vector3): Vector3
	return if i:IsA("BasePart") then i.Position elseif i:IsA("Attachment") then i.WorldPosition else defaut
end

local function trierLumieres(oeil: Vector3)
	if Reglages.niveau() ~= niveau then
		niveau = Reglages.niveau()
		Lighting.GlobalShadows = niveau == 0
		releverA = 0
	end
	-- (en duel, les autres arènes sont rangées par Mondes.client.luau : il n'y a que la nôtre)
	local duels = if joueur:GetAttribute("Duel") or joueur:GetAttribute("Regarde") then workspace:FindFirstChild("Duels") else nil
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
	if arene ~= carteRelevee then
		for _, e in ecoutes do
			e:Disconnect()
		end
		local function change()
			carteChangee = true
		end
		ecoutes = { arene.DescendantAdded:Connect(change), arene.DescendantRemoving:Connect(change) }
		carteChangee, releverA = true, 0
	end
	-- (relire toute la carte ferait un à-coup : seulement si elle a changé, et pas trop souvent)
	if releverA == 0 or (carteChangee and t >= releverA) then
		carteRelevee, carteChangee, releverA = arene, false, t + (if duels then 3 else 12)
		relever(arene)
		ombresDesLampes(niveau == 0 and duels ~= nil)
	end
	-- les plus proches d'abord : on n'en garde qu'un certain nombre
	local proches: { { l: Light, d: number } } = {}
	for _, x in lumieresCarte do
		if x.l.Parent then
			local limite = LUMIERES_LOIN[niveau]
			if eteintes[x.l] then
				limite -= limite * 0.08 -- (sinon une lampe juste à la limite clignoterait)
			end
			local d = (position(x.porteur, oeil) - oeil).Magnitude
			if d > limite then
				regler(x.l, false)
			else
				table.insert(proches, { l = x.l, d = if eteintes[x.l] then d * 1.1 else d })
			end
		end
	end
	local maximum = LUMIERES_MAX[niveau]
	if #proches > maximum then
		table.sort(proches, function(a: { l: Light, d: number }, b: { l: Light, d: number }): boolean
			return a.d < b.d
		end)
	end
	for i, p in proches do
		regler(p.l, i <= maximum)
	end
	local loinParticules = if Reglages.telephone() then math.min(PARTICULES_LOIN[niveau], PARTICULES_TELEPHONE) else PARTICULES_LOIN[niveau]
	for _, e in particulesCarte do
		local porteur = e.Parent
		if porteur then
			regler(e, (position(porteur, oeil) - oeil).Magnitude < loinParticules)
		end
	end
end

-- Un morceau de la liste à chaque image : jamais d'à-coup, même sur un téléphone
local function trierPetits(oeil: Vector3)
	local n = #petits
	if n == 0 then
		return
	end
	local loin = DECOR_LOIN[math.max(0, niveau)]
	for _ = 1, math.min(n, 60) do
		local p = petits[prochainPetit]
		prochainPetit = prochainPetit % n + 1
		local limite = math.max(40, p.taille * loin) * (if p.cache then 0.94 else 1)
		local cache = (p.part.Position - oeil).Magnitude > limite
		if cache ~= p.cache then
			p.cache = cache
			p.part.LocalTransparencyModifier = if cache then 1 else 0
		end
	end
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local oeil = camera.CFrame.Position
	local portee = MOBILES_LOIN[if Reglages.telephone() then 2 else math.max(0, niveau)]
	for objet, m in mobiles do
		if not objet.Parent then
			mobiles[objet] = nil
			continue
		end
		local base = m.base
		local vers = m.vers
		if vers then
			-- (les arènes des autres duels ont aussi leur décor : trop loin pour le voir, on ne le bouge pas)
			local depart = base.Position
			if (depart:Lerp(vers, 0.5) - oeil).Magnitude < (vers - depart).Magnitude / 2 + portee then
				m.objet:PivotTo(CFrame.new(depart:Lerp(vers, ((t + m.phase) % m.duree) / m.duree)) * base.Rotation)
			end
		elseif (base.Position - oeil).Magnitude < portee then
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
	trierPetits(oeil)
	if t >= prochainesLampes then
		-- seulement celles qu'on a sous les yeux : les autres arènes de duel ont aussi les leurs. Aucune en qualité Basse ni sur téléphone.
		prochainesLampes = t + (if niveau <= 0 then 0.05 else 0.1)
		local bougent = niveau <= 1 and not Reglages.telephone()
		for objet, l in lampes do
			if not objet.Parent then
				lampes[objet] = nil
				continue
			end
			if not bougent or (l.part.Position - oeil).Magnitude > LAMPES_LOIN then
				if not l.repos then
					l.repos = true
					l.part.Transparency = l.normal
				end
				continue
			end
			l.repos = false
			local q = 0.5 + 0.5 * math.sin((t + l.phase) / l.periode * 2 * math.pi)
			l.part.Transparency = l.normal + (l.faible - l.normal) * q * q
		end
	end
end)
