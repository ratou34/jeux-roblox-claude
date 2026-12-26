--!strict
-- 🌌 LE CIEL DES ARÈNES DE DUEL (qualité Haute seulement ; appelé par Ambiance.client.luau)
--   * des nuages de la couleur du thème ;
--   * ce qui bouge là-haut : aurores dans l'espace, projecteurs et étoiles filantes sur la ville, lueur de lave, rayons de soleil.
--   * ce qui passe : voitures volantes, cargos, dirigeable, oiseaux (Passants.luau).
-- Tout est loin derrière les murs ou presque transparent : jamais rien devant un adversaire.

local Eclairage = require(script.Parent.Eclairage)
local Passants = require(script.Parent.Passants)

local V = Vector3.new
local rgb = Color3.fromRGB

local Ciel = {}

type Nuages = { Cover: number, Density: number, Color: Color3 }
-- un rideau de rayons verticaux, côte à côte : `tour` = la part du cercle qu'il couvre, `vague` = de combien il ondule (studs)
type Rideau = { rayon: number, bas: number, haut: number, depart: number, tour: number, nombre: number, vague: number, couleurs: { Color3 }, force: number, vitesse: number }
type Theme = { nuages: Nuages?, rideaux: { Rideau }?, projecteurs: { Color3 }?, soleil: Color3?, filantes: Color3? }

local THEMES: { [string]: Theme } = {
	Neon = {
		nuages = { Cover = 0.5, Density = 0.35, Color = rgb(158, 112, 200) },
		projecteurs = { rgb(120, 225, 255), rgb(255, 130, 220), rgb(170, 160, 255), rgb(120, 225, 255) },
		filantes = rgb(230, 220, 255),
	},
	Toits = { nuages = { Cover = 0.55, Density = 0.35, Color = rgb(255, 190, 156) }, soleil = rgb(255, 190, 120) },
	Forge = {
		nuages = { Cover = 0.72, Density = 0.55, Color = rgb(150, 74, 52) },
		rideaux = { { rayon = 150, bas = 0, haut = 120, depart = 0, tour = 1, nombre = 36, vague = 6, couleurs = { rgb(255, 120, 30), rgb(200, 40, 10) }, force = 0.6, vitesse = 1.4 } },
	},
	Glacier = { nuages = { Cover = 0.5, Density = 0.25, Color = rgb(246, 250, 255) } },
	Orbite = {
		rideaux = {
			{ rayon = 250, bas = 70, haut = 215, depart = 0.02, tour = 0.34, nombre = 26, vague = 26, couleurs = { rgb(70, 255, 190), rgb(80, 160, 255), rgb(170, 80, 255) }, force = 0.95, vitesse = 0.5 },
			{ rayon = 290, bas = 90, haut = 250, depart = 0.5, tour = 0.38, nombre = 28, vague = 30, couleurs = { rgb(90, 200, 255), rgb(130, 100, 255), rgb(255, 90, 200) }, force = 0.85, vitesse = 0.4 },
		},
		filantes = rgb(210, 235, 255),
	},
	Temple = { nuages = { Cover = 0.42, Density = 0.25, Color = rgb(255, 250, 236) }, soleil = rgb(255, 236, 176) },
}

type Rayon = { faisceau: Beam, force: number, phase: number, vitesse: number }
type Projecteur = { bout: Attachment, pied: Vector3, phase: number }

local dossier: Folder? = nil
local centre = Vector3.zero
local rayons: { Rayon } = {}
local projecteurs: { Projecteur } = {}
local filante: Beam? = nil
local filanteA, filanteB = nil :: Attachment?, nil :: Attachment?
local prochaineFilante, debutFilante = 0, 0
local filanteDe, filanteVers = Vector3.zero, Vector3.zero
local prochaine = 0
local nuages: Nuages? = nil
local DUREE_FILANTE = 0.9
local COUCHES = 4
local DOUX = { 1, 0.68, 0.36 } -- un rayon seul : trois l'un dans l'autre, du large au fin, pour un bord doux

local function transparence(force: number): NumberSequence
	-- il naît, brille vers le bas, et se perd dans le ciel
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 1 - force), NumberSequenceKeypoint.new(0.5, 1 - force * 0.55), NumberSequenceKeypoint.new(1, 1),
	})
end

local function degrade(couleurs: { Color3 }): ColorSequence
	if #couleurs == 1 then
		return ColorSequence.new(couleurs[1])
	end
	local cles = {}
	for i, c in couleurs do
		cles[i] = ColorSequenceKeypoint.new((i - 1) / (#couleurs - 1), c)
	end
	return ColorSequence.new(cles)
end

local function faisceau(support: Part, bas: Vector3, haut: Vector3, large0: number, large1: number, couleurs: { Color3 }): (Beam, Attachment, Attachment)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = bas, haut -- (le support est au centre de l'arène, sans rotation)
	a.Parent, b.Parent = support, support
	local f = Instance.new("Beam")
	f.Attachment0, f.Attachment1 = a, b
	f.Width0, f.Width1 = large0, large1
	f.Segments = 8
	f.FaceCamera = true
	f.LightEmission = 1
	f.LightInfluence = 0
	f.Color = degrade(couleurs)
	f.Parent = a
	return f, a, b
end

--------------------------------------------------------------------------------
-- Les nuages : Roblox n'en veut qu'un objet à la fois. Celui de la grande carte est prêté à l'arène, puis rendu.
--------------------------------------------------------------------------------

local pretes: Clouds? = nil
local origine: Nuages? = nil

local function majNuages()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		return
	end
	local n = nuages
	local mien = terrain:FindFirstChild("NuagesDuel")
	local c: Clouds? = nil
	for _, x in terrain:GetChildren() do
		if x:IsA("Clouds") and x ~= mien then
			c = x
		end
	end
	if mien and (c or not n) then
		mien:Destroy()
		mien = nil
	end
	if not n then
		if pretes and origine and pretes.Parent then
			pretes.Cover, pretes.Density, pretes.Color = origine.Cover, origine.Density, origine.Color
			pretes:SetAttribute("Duel", nil)
			Eclairage.rafraichir() -- (allumés ou non : c'est lui qui sait)
		end
		pretes, origine = nil, nil
		return
	end
	if c then
		if c == pretes then
			return
		end
		pretes, origine = c, { Cover = c.Cover, Density = c.Density, Color = c.Color }
	elseif mien then
		return
	else
		local neuf = Instance.new("Clouds")
		neuf.Name = "NuagesDuel"
		c = neuf
	end
	local x = c :: Clouds
	x.Cover, x.Density, x.Color = n.Cover, n.Density, n.Color
	x:SetAttribute("Duel", true) -- (Eclairage.luau éteint les autres pendant un duel)
	x.Enabled = true
	x.Parent = terrain
end

--------------------------------------------------------------------------------

-- `theme` : celui de l'arène (nil : on range tout)
function Ciel.changer(theme: string?, milieu: Vector3?)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	table.clear(rayons)
	table.clear(projecteurs)
	filante, filanteA, filanteB = nil, nil, nil
	local t = if theme then THEMES[theme] else nil
	nuages = if t then t.nuages else nil
	majNuages()
	Passants.changer(nil)
	if not t or not milieu then
		return
	end
	centre = milieu
	local d = Instance.new("Folder")
	d.Name = "Ciel"
	local support = Instance.new("Part")
	support.Name = "Support"
	support.Size = Vector3.one
	support.Transparency = 1
	support.Anchored = true
	support.CanCollide, support.CanQuery, support.CanTouch, support.CastShadow = false, false, false, false
	support.CFrame = CFrame.new(centre)
	support.Parent = d
	d.Parent = workspace
	dossier = d
	Passants.changer(theme, d, centre)

	for r, rideau in t.rideaux or {} :: { Rideau } do
		local arc = rideau.tour * 2 * math.pi
		-- chaque point du rideau est couvert par quatre rayons, chacun quatre fois plus faible : on ne voit plus leurs bords
		local large = arc * rideau.rayon / rideau.nombre * COUCHES
		for i = 0, rideau.nombre - 1 do
			local p = (i + 0.5) / rideau.nombre
			local angle = rideau.depart * 2 * math.pi + p * arc
			local loin = rideau.rayon + math.sin(p * 9 + r) * rideau.vague
			local pied = V(math.cos(angle) * loin, rideau.bas + math.sin(p * 7 + r * 2) * rideau.vague * 0.5, math.sin(angle) * loin)
			local haut = rideau.haut - rideau.bas + math.sin(p * 23) * 14
			local f = faisceau(support, pied, pied + V(0, haut, 0), large, large * 1.1, rideau.couleurs)
			-- (un rideau ouvert s'efface vers ses deux bouts)
			local bord = if rideau.tour >= 1 then 1 else math.min(1, math.min(p, 1 - p) * 4)
			local force = rideau.force * bord / COUCHES
			f.Transparency = transparence(force * 0.6)
			table.insert(rayons, { faisceau = f, force = force, phase = i * 0.45 + r * 2, vitesse = rideau.vitesse })
		end
	end

	local couleurs: { Color3 } = t.projecteurs or {}
	for i, couleur in couleurs do
		local angle = (i - 0.5) / #couleurs * 2 * math.pi
		local pied = V(math.cos(angle) * 120, 6, math.sin(angle) * 120)
		for _, part in DOUX do
			local f, _, bout = faisceau(support, pied, pied + V(0, 260, 0), 3 * part, 36 * part, { couleur })
			f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.84), NumberSequenceKeypoint.new(0.4, 0.92), NumberSequenceKeypoint.new(1, 1) })
			table.insert(projecteurs, { bout = bout, pied = pied, phase = i * 1.7 })
		end
	end

	if t.soleil then
		-- des rais de lumière qui tombent de biais, sur les bords de l'arène
		for i = 1, 8 do
			local cote = if i % 2 == 0 then 1 else -1
			local bas = V(cote * (16 + i * 3 % 14), 4, (i - 4.5) * 14)
			for _, part in DOUX do
				local f = faisceau(support, bas, bas + V(26, 74, 14), (11 + i % 3 * 3) * part, 6 * part, { t.soleil })
				f.Transparency = transparence(0.025)
				table.insert(rayons, { faisceau = f, force = 0.035, phase = i * 1.3, vitesse = 0.35 })
			end
		end
	end

	if t.filantes then
		local f, a, b = faisceau(support, V(0, 200, 0), V(0, 200, 1), 0.2, 1.6, { t.filantes })
		f.Transparency = NumberSequence.new(1, 0.1)
		f.Enabled = false
		filante, filanteA, filanteB = f, a, b
		prochaineFilante = os.clock() + 4
	end
end

-- À chaque image : dix fois par seconde pour les rideaux (ils bougent doucement), tout le temps pour le reste
function Ciel.avancer(t: number)
	if not dossier then
		return
	end
	Passants.avancer(t)
	for _, p in projecteurs do
		p.bout.Position = p.pied + V(math.sin(t * 0.23 + p.phase) * 110, 250, math.cos(t * 0.17 + p.phase * 1.4) * 110)
	end
	local f = filante
	if f and filanteA and filanteB then
		if not f.Enabled and t >= prochaineFilante then
			f.Enabled = true
			debutFilante = t
			local angle = math.random() * 2 * math.pi
			filanteDe = V(math.cos(angle) * 260, 190 + math.random() * 50, math.sin(angle) * 260)
			filanteVers = filanteDe + V(-math.sin(angle) * 150, -60, math.cos(angle) * 150)
		elseif f.Enabled then
			local p = (t - debutFilante) / DUREE_FILANTE
			if p >= 1.3 then
				f.Enabled = false
				prochaineFilante = t + 7 + math.random() * 9
			else
				filanteB.Position = filanteDe:Lerp(filanteVers, math.min(p, 1))
				filanteA.Position = filanteDe:Lerp(filanteVers, math.clamp(p - 0.3, 0, 0.999))
			end
		end
	end
	if t >= prochaine then
		prochaine = t + 0.1
		for _, r in rayons do
			local souffle = 0.6 + 0.25 * math.sin(t * r.vitesse + r.phase) + 0.15 * math.sin(t * r.vitesse * 2.3 - r.phase * 1.7)
			r.faisceau.Transparency = transparence(r.force * souffle)
		end
		majNuages() -- (la grande carte a pu changer pendant le duel)
	end
end

return Ciel
