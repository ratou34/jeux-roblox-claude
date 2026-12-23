--!strict
-- 🔥 LES AURAS AUTOUR DES ARMES
-- Chaque skin a la sienne : braises et lueur rouge (Infernal Wrath), serpent de feu (Dragon),
-- ailes et halo (Céleste), planètes (Cosmos), tentacules (Abysses), neige (Frostbite)… Plus le skin est rare,
-- plus l'aura est forte. En visant, elle s'efface pour laisser voir la cible.
--
--   local aura = Auras.creer("Infernal", boite, { vue = true })
--   aura:maj(cadreDeLArme, force)     à chaque image (force : 0 = cachée, 1 = pleine)
--   aura:tir()                        bouffée au moment du tir
--   aura:detruire()
--
-- Tout est dans le repère de l'arme : -Z vers l'avant, +Y vers le haut.

local Auras = {}

export type Boite = { centre: Vector3, taille: Vector3 }
-- vue : première personne (plus discrète) ; pieces : meshes de l'arme à entourer d'une coque lumineuse
export type Options = { vue: boolean?, reduit: boolean?, pieces: { BasePart }?, racine: CFrame? }
export type Aura = {
	maj: (self: Aura, cf: CFrame, force: number) -> (),
	tir: (self: Aura) -> (),
	detruire: (self: Aura) -> (),
}

type OptionsPiece = { materiau: Enum.Material?, transparence: number?, opacite: ((number) -> number)? }
type Element = { part: Part, pose: (t: number) -> CFrame, opacite: ((t: number) -> number)?, base: number, dernier: number }
type Emission = { emetteur: ParticleEmitter, debit: number }

local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local PI2 = 2 * math.pi
local NEON, LISSE, VERRE, METAL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Metal
local FEU, FUMEE, ETINCELLE, HALO =
	"rbxasset://textures/particles/fire_main.dds",
	"rbxasset://textures/particles/smoke_main.dds",
	"rbxasset://textures/particles/sparkles_main.dds",
	"rbxasset://textures/particles/forcefield_glow_main.dds"

-- Mesure la place prise par une arme (dans le repère de sa racine).
function Auras.mesurer(modele: Instance, racine: CFrame): Boite
	local mini, maxi = Vector3.one * math.huge, Vector3.one * -math.huge
	local inverse = racine:Inverse()
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and p.Name ~= "Racine" then
			local cf = inverse * p.CFrame
			local d = p.Size / 2
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local c = cf * Vector3.new(d.X * x, d.Y * y, d.Z * z)
						mini = mini:Min(c)
						maxi = maxi:Max(c)
					end
				end
			end
		end
	end
	if mini.X > maxi.X then
		return { centre = Vector3.new(0, 0.2, -0.8), taille = Vector3.new(0.4, 0.9, 2.8) }
	end
	-- on suit le canon et le corps de l'arme, pas le chargeur qui pend dessous
	local taille = maxi - mini
	local hauteur = math.min(taille.Y, 1.1)
	return { centre = Vector3.new((mini.X + maxi.X) / 2, maxi.Y - hauteur / 2, (mini.Z + maxi.Z) / 2), taille = Vector3.new(taille.X, hauteur, taille.Z) }
end

--------------------------------------------------------------------------------
-- L'atelier : de quoi fabriquer une aura
--------------------------------------------------------------------------------

type Atelier = {
	dossier: Folder,
	porteur: Part, -- pièce invisible de la taille de l'arme, d'où sortent les particules
	elements: { Element },
	emissions: { Emission },
	c: Vector3, -- centre de l'arme
	l: number, -- longueur (Z)
	h: number, -- hauteur
	e: number, -- échelle des décorations (plus petite à la première personne)
	r: number, -- rayon de base des orbites
	vue: boolean,
	quantite: number, -- multiplie le nombre de décorations
}

local function piece(a: Atelier, forme: string, taille: Vector3, couleur: Color3, pose: (number) -> CFrame, options: OptionsPiece?)
	local o: OptionsPiece = options or {}
	local p = Instance.new("Part")
	p.Name = "Aura"
	p.Shape = if forme == "Boule" then Enum.PartType.Ball elseif forme == "Disque" then Enum.PartType.Cylinder else Enum.PartType.Block
	p.Size = Vector3.new(math.max(taille.X, 0.011), math.max(taille.Y, 0.011), math.max(taille.Z, 0.011))
	p.Color = couleur
	p.Material = o.materiau or NEON
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = a.dossier
	table.insert(a.elements, { part = p, pose = pose, opacite = o.opacite, base = 1 - (o.transparence or 0), dernier = -1 })
end

type Souffle = {
	texture: string,
	couleurs: { Color3 },
	debit: number,
	taille: { number },
	vie: { number },
	vitesse: { number },
	montee: number?,
	transparence: { number }?,
	emission: number?,
	angle: number?,
	rotation: number?,
}

local function particules(a: Atelier, s: Souffle)
	local e = Instance.new("ParticleEmitter")
	e.Texture = s.texture
	local c = {}
	for i, couleur in s.couleurs do
		table.insert(c, ColorSequenceKeypoint.new((i - 1) / math.max(1, #s.couleurs - 1), couleur))
	end
	e.Color = if #c > 1 then ColorSequence.new(c) else ColorSequence.new(s.couleurs[1])
	local function suite(v: { number }, f: number): NumberSequence
		local k = {}
		for i, x in v do
			table.insert(k, NumberSequenceKeypoint.new((i - 1) / (#v - 1), x * f))
		end
		return NumberSequence.new(k)
	end
	e.Size = suite(s.taille, a.e)
	e.Transparency = suite(s.transparence or { 1, 0.25, 0.45, 1 }, 1)
	e.Lifetime = NumberRange.new(s.vie[1], s.vie[2])
	e.Speed = NumberRange.new(s.vitesse[1] * a.e, s.vitesse[2] * a.e)
	e.Acceleration = Vector3.new(0, (s.montee or 0) * a.e, 0)
	e.SpreadAngle = Vector2.new(s.angle or 25, s.angle or 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.LightEmission = s.emission or 1
	e.LightInfluence = 0
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-(s.rotation or 90), s.rotation or 90)
	-- à la première personne, les particules suivent l'arme (sinon elles restent loin derrière quand on court)
	e.LockedToPart = a.vue
	e.Rate = 0
	e.Parent = a.porteur
	table.insert(a.emissions, { emetteur = e, debit = s.debit * a.quantite * (if a.vue then 0.7 else 1) })
end

-- Position sur une spirale qui tourne autour du canon et avance le long de l'arme
local function orbite(a: Atelier, k: number, n: number, rayon: number, vitesse: number, glisse: number): (number) -> CFrame
	local phase = k * PI2 / n
	return function(t: number): CFrame
		local ang = phase + t * vitesse
		local z = math.sin(phase * 1.7 + t * glisse) * a.l * 0.42
		return CFrame.new(a.c.X + math.cos(ang) * rayon, a.c.Y + math.sin(ang) * rayon * 1.15, a.c.Z + z)
	end
end

local function nombre(a: Atelier, n: number): number
	return math.max(2, math.floor(n * a.quantite + 0.5))
end

-- Anneau de segments autour d'un repère qui bouge
local function cercle(a: Atelier, repere: (number) -> CFrame, rayon: number, epaisseur: number, couleur: Color3, segments: number, tour: number, transparence: number?)
	local longueur = 2 * rayon * math.tan(math.pi / segments) * 1.05
	for k = 1, segments do
		local ang = k * PI2 / segments
		piece(a, "Bloc", Vector3.new(epaisseur, longueur, epaisseur), couleur, function(t: number): CFrame
			return repere(t) * CFrame.Angles(0, 0, ang + tour * t) * CFrame.new(rayon, 0, 0)
		end, { transparence = transparence or 0 })
	end
end

local function fixe(cf: CFrame): (number) -> CFrame
	return function()
		return cf
	end
end

-- Éclair qui saute d'un point à l'autre de l'arme, redessiné plusieurs fois par seconde
local function arcs(a: Atelier, couleur: Color3, n: number, morceaux: number, epaisseur: number, frequence: number)
	for arc = 1, n do
		local points: { Vector3 } = {}
		local dernier = -1
		local function calculer(t: number)
			local pas = math.floor(t * frequence + arc * 0.37)
			if pas == dernier then
				return
			end
			dernier = pas
			local z0, z1 = (math.random() - 0.5) * a.l * 0.85, (math.random() - 0.5) * a.l * 0.85
			local a0, a1 = math.random() * PI2, math.random() * PI2
			for k = 0, morceaux do
				local q = k / morceaux
				local ang = a0 + (a1 - a0) * q
				local ray = a.r * (0.75 + 0.35 * math.sin(q * math.pi)) + (math.random() - 0.5) * 0.12 * a.e
				points[k + 1] = a.c + Vector3.new(math.cos(ang) * ray, math.sin(ang) * ray, z0 + (z1 - z0) * q)
			end
		end
		for k = 1, morceaux do
			piece(a, "Bloc", Vector3.new(epaisseur, epaisseur, math.max(a.l * 0.13, 0.16)), couleur, function(t: number): CFrame
				calculer(t)
				local p, q = points[k], points[k + 1]
				local milieu = (p + q) / 2
				return if (q - p).Magnitude > 1e-3 then CFrame.lookAt(milieu, q) else CFrame.new(milieu)
			end, {
				opacite = function(t: number): number
					-- chaque arc n'apparaît qu'une partie du temps
					return if math.noise(math.floor(t * frequence) * 0.61, arc * 3.3) > -0.12 then 1 else 0
				end,
			})
		end
	end
end

--------------------------------------------------------------------------------
-- L'aura de chaque skin
--------------------------------------------------------------------------------

type Recette = { lumiere: Color3, eclat: number, contour: Color3?, creer: (a: Atelier) -> () }
local RECETTES: { [string]: Recette } = {}

RECETTES.Carbone = {
	lumiere = rgb(255, 130, 40),
	eclat = 0.5,
	creer = function(a: Atelier)
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 230, 170), rgb(255, 130, 30), rgb(200, 30, 0) }, debit = 24, taille = { 0.05, 0.1, 0 }, vie = { 0.5, 1.1 }, vitesse = { 0.3, 1.1 }, montee = 1.6, angle = 40 })
		particules(a, { texture = FUMEE, couleurs = { rgb(120, 110, 105), rgb(50, 48, 50) }, debit = 5, taille = { 0.12, 0.35, 0.5 }, vie = { 0.6, 1.1 }, vitesse = { 0.4, 0.9 }, montee = 1, transparence = { 1, 0.86, 0.93, 1 }, emission = 0 })
	end,
}

RECETTES.Desert = {
	lumiere = rgb(255, 200, 110),
	eclat = 0.5,
	creer = function(a: Atelier)
		particules(a, { texture = FUMEE, couleurs = { rgb(245, 215, 160), rgb(200, 155, 95) }, debit = 10, taille = { 0.1, 0.32, 0.4 }, vie = { 0.5, 1 }, vitesse = { 0.5, 1.3 }, transparence = { 1, 0.8, 0.9, 1 }, emission = 0.1, angle = 70 })
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 235, 190), rgb(255, 180, 80) }, debit = 9, taille = { 0.04, 0.08, 0 }, vie = { 0.5, 1 }, vitesse = { 0.4, 1.2 }, angle = 80 })
		for k = 1, nombre(a, 6) do -- cailloux qui lévitent
			local pose = orbite(a, k, 6, a.r * 1.05, 1.1, 0.5)
			local s = (0.05 + 0.025 * (k % 3)) * a.e
			piece(a, "Bloc", Vector3.new(s, s * 0.8, s * 1.3), if k % 2 == 0 then rgb(190, 145, 90) else rgb(140, 100, 60), function(t: number): CFrame
				return pose(t) * CFrame.Angles(t * 1.3 + k, t * 0.9, k)
			end, { materiau = Enum.Material.Slate })
		end
	end,
}

RECETTES.Foret = {
	lumiere = rgb(140, 255, 90),
	eclat = 0.6,
	creer = function(a: Atelier)
		-- lucioles
		particules(a, { texture = HALO, couleurs = { rgb(240, 255, 170), rgb(150, 255, 80), rgb(60, 180, 40) }, debit = 16, taille = { 0, 0.12, 0.06, 0 }, vie = { 0.9, 1.8 }, vitesse = { 0.1, 0.5 }, angle = 180 })
		for k = 1, nombre(a, 9) do -- feuilles dans le vent
			local pose = orbite(a, k, 9, a.r * (1 + 0.12 * (k % 3)), 1.5, 0.7)
			piece(a, "Bloc", Vector3.new(0.13, 0.012, 0.075) * a.e, ({ rgb(120, 200, 60), rgb(70, 150, 45), rgb(180, 220, 80) })[k % 3 + 1], function(t: number): CFrame
				return pose(t) * CFrame.Angles(t * 2.3 + k, k * 2, t * 1.7)
			end, { materiau = LISSE })
		end
		local n = 14 -- liane qui s'enroule autour du canon et respire
		for k = 1, n do
			piece(a, "Bloc", Vector3.new(0.035, 0.035, a.l / n * 1.35) * Vector3.new(a.e, a.e, 1), if k % 3 == 0 then rgb(150, 235, 90) else rgb(70, 150, 45), function(t: number): CFrame
				local function point(i: number): Vector3
					local q = i / n
					local ang = q * PI2 * 2 + t * 0.5
					local ray = a.r * (0.68 + 0.05 * math.sin(t * 2 + q * 8))
					return a.c + Vector3.new(math.cos(ang) * ray, math.sin(ang) * ray, (0.5 - q) * a.l * 0.8)
				end
				return CFrame.lookAt((point(k - 1) + point(k)) / 2, point(k))
			end, { materiau = if k % 3 == 0 then NEON else LISSE })
		end
	end,
}

RECETTES.Toxique = {
	lumiere = rgb(160, 255, 40),
	eclat = 0.9,
	creer = function(a: Atelier)
		particules(a, { texture = FUMEE, couleurs = { rgb(190, 255, 70), rgb(80, 170, 10), rgb(25, 60, 0) }, debit = 13, taille = { 0.12, 0.42, 0.6 }, vie = { 0.6, 1.2 }, vitesse = { 0.3, 0.9 }, montee = 0.8, transparence = { 1, 0.72, 0.85, 1 }, emission = 0.4 })
		particules(a, { texture = HALO, couleurs = { rgb(235, 255, 160), rgb(150, 255, 20) }, debit = 20, taille = { 0.03, 0.08, 0.1, 0 }, vie = { 0.5, 1.1 }, vitesse = { 0.4, 1.1 }, montee = 1.2 })
		for k = 1, nombre(a, 7) do -- bulles qui montent puis éclatent
			local phase = k / 7
			local x, z = math.cos(k * 2.4) * a.r * 0.6, (phase - 0.5) * a.l * 0.8
			local s = (0.06 + 0.03 * (k % 3)) * a.e
			piece(a, "Boule", Vector3.one * s, rgb(190, 255, 80), function(t: number): CFrame
				local q = (t * 0.55 + phase * 3) % 1
				return CFrame.new(a.c.X + x + math.sin(t * 4 + k) * 0.03, a.c.Y - a.r * 0.4 + q * a.r * 1.9, a.c.Z + z)
			end, { materiau = VERRE, transparence = 0.25, opacite = function(t: number): number
				local q = (t * 0.55 + phase * 3) % 1
				return math.clamp(math.min(q * 6, (1 - q) * 8), 0, 1)
			end })
		end
		for k = 1, nombre(a, 5) do -- acide qui goutte sous l'arme
			local phase = k * 0.37
			local z = math.sin(k * 5.1) * a.l * 0.35
			piece(a, "Bloc", Vector3.new(0.03, 0.09, 0.03) * a.e, rgb(170, 255, 30), function(t: number): CFrame
				local q = (t * 0.8 + phase) % 1
				return CFrame.new(a.c.X, a.c.Y - a.h * 0.3 - q * q * 0.8, a.c.Z + z)
			end, { opacite = function(t: number): number
				return 1 - ((t * 0.8 + phase) % 1) ^ 2
			end })
		end
	end,
}

RECETTES.Graffiti = {
	lumiere = rgb(255, 90, 160),
	eclat = 0.8,
	creer = function(a: Atelier)
		local P = { rgb(242, 13, 71), rgb(5, 140, 242), rgb(255, 158, 5), rgb(26, 217, 77), rgb(140, 20, 242), rgb(255, 245, 60) }
		particules(a, { texture = HALO, couleurs = { rgb(255, 60, 120), rgb(255, 200, 40), rgb(40, 200, 255) }, debit = 22, taille = { 0, 0.13, 0.08, 0 }, vie = { 0.5, 1.1 }, vitesse = { 0.4, 1.2 }, angle = 180 })
		for k = 1, nombre(a, 12) do -- gouttes de peinture en double ruban
			local brin = k % 2
			local pose = orbite(a, k, 12, a.r * (1.02 + 0.12 * brin), if brin == 0 then 2 else -1.6, 0.9)
			local s = (0.05 + 0.03 * (k % 3)) * a.e
			piece(a, "Boule", Vector3.one * s, P[k % #P + 1], pose, { materiau = if k % 3 == 0 then NEON else LISSE })
		end
		for k = 1, 12 do -- anneau arc-en-ciel qui parcourt l'arme
			local ang = k * PI2 / 12
			local ray = a.r * 0.95
			piece(a, "Bloc", Vector3.new(0.03 * a.e, ray * 0.4, 0.05 * a.e), P[k % #P + 1], function(t: number): CFrame
				return CFrame.new(a.c + Vector3.new(0, 0, math.sin(t * 0.9) * a.l * 0.38)) * CFrame.Angles(0, 0, ang + t * 1.4) * CFrame.new(ray, 0, 0)
			end, { transparence = 0.15 })
		end
	end,
}

RECETTES.Neon = {
	lumiere = rgb(255, 60, 200),
	eclat = 0.9,
	creer = function(a: Atelier)
		local M, C = rgb(255, 30, 190), rgb(0, 240, 255)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, C, M }, debit = 10, taille = { 0.05, 0.1, 0 }, vie = { 0.3, 0.7 }, vitesse = { 0.5, 1.6 }, angle = 180, rotation = 0 })
		for k = 1, nombre(a, 14) do -- pixels qui sautent d'une case à l'autre
			local s = (0.035 + 0.02 * (k % 3)) * a.e
			local cote = if k % 2 == 0 then 1 else -1
			piece(a, "Bloc", Vector3.one * s, if k % 3 == 0 then BLANC elseif k % 3 == 1 then M else C, function(t: number): CFrame
				local pas = math.floor(t * 7 + k * 0.6)
				local function n(i: number): number
					return math.noise(pas * 0.73 + k * 9.1, i * 5.7)
				end
				local case = 0.06 * a.e
				local x = a.c.X + cote * (a.r * 0.65 + math.abs(n(1)) * a.r * 0.7)
				local y, z = a.c.Y + n(2) * a.r * 2, a.c.Z + n(3) * a.l * 1.1
				return CFrame.new(math.round(x / case) * case, math.round(y / case) * case, math.round(z / case) * case)
			end, { opacite = function(t: number): number
				return if math.noise(math.floor(t * 9) * 0.9, k * 2.7) > 0 then 1 else 0.15
			end })
		end
		for brin = 0, 1 do -- deux cadres qui scannent l'arme
			for k = 1, 4 do
				local ray = a.r * (0.9 + 0.12 * brin)
				piece(a, "Bloc", Vector3.new(0.022 * a.e, ray * 2, 0.022 * a.e), if brin == 0 then M else C, function(t: number): CFrame
					local z = math.sin(t * 1.3 + brin * math.pi) * a.l * 0.45
					return CFrame.new(a.c + Vector3.new(0, 0, z)) * CFrame.Angles(0, 0, k * math.pi / 2) * CFrame.new(ray, 0, 0)
				end, { transparence = 0.1 })
			end
		end
	end,
}

RECETTES.Givre = {
	lumiere = rgb(150, 230, 255),
	eclat = 0.8,
	contour = rgb(170, 235, 255),
	creer = function(a: Atelier)
		particules(a, { texture = FUMEE, couleurs = { rgb(235, 250, 255), rgb(150, 220, 255) }, debit = 20, taille = { 0.15, 0.42, 0.55 }, vie = { 0.7, 1.3 }, vitesse = { 0.1, 0.4 }, montee = -0.9, transparence = { 1, 0.8, 0.9, 1 }, emission = 0.5, angle = 90 })
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(180, 235, 255) }, debit = 34, taille = { 0, 0.09, 0.07, 0 }, vie = { 0.7, 1.4 }, vitesse = { 0.1, 0.5 }, montee = -0.4, angle = 180 })
		for k = 1, nombre(a, 10) do -- éclats de glace qui tournent, pointe vers l'avant
			local pose = orbite(a, k, 10, a.r * (1.05 + 0.1 * (k % 2)), 0.9, 0.35)
			local l = (0.16 + 0.08 * (k % 3)) * a.e
			piece(a, "Bloc", Vector3.new(0.045 * a.e, 0.045 * a.e, l), if k % 2 == 0 then rgb(200, 242, 255) else rgb(120, 210, 255), function(t: number): CFrame
				return pose(t) * CFrame.Angles(0.35 * math.sin(k + t), 0.3 * math.cos(k * 2 + t), math.pi / 4 + t * 0.6)
			end, { materiau = if k % 3 == 0 then NEON else VERRE, transparence = 0.12 })
		end
		for f = 1, 2 do -- deux gros flocons
			local pose = orbite(a, f, 2, a.r * 1.15, 0.6, 0.5)
			for k = 1, 3 do
				piece(a, "Bloc", Vector3.new(0.22, 0.018, 0.018) * a.e, BLANC, function(t: number): CFrame
					return pose(t) * CFrame.Angles(0, 0.4, t * 0.8 + k * math.pi / 3)
				end)
			end
		end
	end,
}

RECETTES.Circuit = {
	lumiere = rgb(60, 255, 180),
	eclat = 1,
	contour = rgb(60, 255, 180),
	creer = function(a: Atelier)
		local C, CC = rgb(40, 255, 170), rgb(200, 255, 235)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, C, rgb(0, 120, 90) }, debit = 20, taille = { 0.12, 0.05, 0 }, vie = { 0.12, 0.35 }, vitesse = { 1, 3 }, angle = 180 })
		arcs(a, CC, if a.quantite < 1 then 1 else 2, 6, 0.018 * a.e, 14)
		arcs(a, C, 1, 6, 0.03 * a.e, 10)
		for k = 1, nombre(a, 8) do -- paquets de données qui filent le long de rails
			local ang = math.floor(k) * math.pi / 4
			local ray = a.r * 0.95
			piece(a, "Bloc", Vector3.new(0.03, 0.03, 0.16) * a.e, if k % 3 == 0 then BLANC else C, function(t: number): CFrame
				local q = (t * (0.7 + 0.12 * (k % 3)) + k * 0.31) % 1
				return CFrame.new(a.c.X + math.cos(ang) * ray, a.c.Y + math.sin(ang) * ray, a.c.Z + (0.5 - q) * a.l)
			end, { opacite = function(t: number): number
				local q = (t * (0.7 + 0.12 * (k % 3)) + k * 0.31) % 1
				return math.sin(q * math.pi)
			end })
		end
		cercle(a, function(t: number): CFrame
			return CFrame.new(a.c + Vector3.new(0, 0, (0.5 - (t * 0.45) % 1) * a.l))
		end, a.r, 0.02 * a.e, C, 8, 0, 0.1)
	end,
}

RECETTES.Or = {
	lumiere = rgb(255, 215, 110),
	eclat = 1.1,
	contour = rgb(255, 210, 90),
	creer = function(a: Atelier)
		local O, OC = rgb(255, 190, 50), rgb(255, 240, 170)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, OC, O }, debit = 46, taille = { 0, 0.14, 0.07, 0 }, vie = { 0.5, 1.2 }, vitesse = { 0.2, 0.9 }, montee = 0.4, angle = 180, rotation = 200 })
		particules(a, { texture = HALO, couleurs = { OC, O }, debit = 6, taille = { 0.1, 0.5, 0.2 }, vie = { 0.5, 0.9 }, vitesse = { 0, 0.2 }, transparence = { 1, 0.8, 1 } })
		for k = 1, nombre(a, 7) do -- pièces d'or
			local pose = orbite(a, k, 7, a.r * 1.12, 1.3, 0.6)
			piece(a, "Disque", Vector3.new(0.022, 0.12, 0.12) * a.e, O, function(t: number): CFrame
				return pose(t) * CFrame.Angles(0, t * 3 + k, 0)
			end, { materiau = METAL })
		end
		-- deux anneaux royaux croisés autour du canon
		for s = -1, 1, 2 do
			cercle(a, function(t: number): CFrame
				return CFrame.new(a.c + Vector3.new(0, 0, -a.l * 0.22)) * CFrame.Angles(0.5 * s, 0.35 * math.sin(t * 0.8), 0)
			end, a.r * 1.08, 0.02 * a.e, if s == 1 then O else OC, 16, 0.8 * s)
		end
	end,
}

RECETTES.Sakura = {
	lumiere = rgb(255, 160, 195),
	eclat = 0.9,
	contour = rgb(255, 170, 200),
	creer = function(a: Atelier)
		local P = { rgb(255, 175, 200), rgb(255, 130, 170), rgb(255, 228, 238) }
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(255, 180, 205), rgb(255, 110, 160) }, debit = 28, taille = { 0, 0.11, 0.07, 0 }, vie = { 0.6, 1.3 }, vitesse = { 0.2, 0.8 }, angle = 180 })
		particules(a, { texture = HALO, couleurs = { rgb(255, 215, 228), rgb(255, 140, 180) }, debit = 5, taille = { 0.1, 0.45, 0.2 }, vie = { 0.6, 1 }, vitesse = { 0, 0.3 }, transparence = { 1, 0.82, 1 } })
		for k = 1, nombre(a, 18) do -- tourbillon de pétales
			local pose = orbite(a, k, 18, a.r * (0.95 + 0.13 * (k % 4)), 1.4 + 0.25 * (k % 3), 0.6)
			piece(a, "Bloc", Vector3.new(0.11, 0.012, 0.075) * a.e * (0.8 + 0.2 * (k % 3)), P[k % 3 + 1], function(t: number): CFrame
				return pose(t) * CFrame.Angles(t * 1.9 + k, k * 1.3, t * 2.4 + k)
			end, { materiau = if k % 3 == 0 then NEON else LISSE })
		end
		for f = 0, 1 do -- deux fleurs ouvertes
			local pose = orbite(a, f, 2, a.r * 1.18, 0.5, 0.4)
			for k = 1, 5 do
				piece(a, "Bloc", Vector3.new(0.09, 0.065, 0.014) * a.e, P[f + 1], function(t: number): CFrame
					return pose(t) * CFrame.Angles(0.3, 0.3, t * 0.7 + k * PI2 / 5) * CFrame.new(0.06 * a.e, 0, 0)
				end)
			end
			piece(a, "Boule", Vector3.one * 0.05 * a.e, rgb(255, 225, 120), pose)
		end
	end,
}

-- Une roue dentée autour du canon
local function engrenage(a: Atelier, z: number, rayon: number, dents: number, couleur: Color3, tour: number)
	local repere = fixe(CFrame.new(a.c.X, a.c.Y, a.c.Z + z))
	cercle(a, repere, rayon, 0.045 * a.e, couleur, 12, tour)
	for k = 1, dents do
		local ang = k * PI2 / dents
		piece(a, "Bloc", Vector3.new(0.08, 0.075, 0.05) * a.e, couleur, function(t: number): CFrame
			return repere(t) * CFrame.Angles(0, 0, ang + tour * t) * CFrame.new(rayon + 0.045 * a.e, 0, 0)
		end, { materiau = METAL })
	end
end

RECETTES.Vapeur = {
	lumiere = rgb(255, 170, 70),
	eclat = 0.9,
	contour = rgb(255, 180, 80),
	creer = function(a: Atelier)
		particules(a, { texture = FUMEE, couleurs = { BLANC, rgb(205, 205, 210) }, debit = 24, taille = { 0.1, 0.36, 0.65 }, vie = { 0.5, 1.1 }, vitesse = { 0.8, 2 }, montee = 1.5, transparence = { 1, 0.72, 0.86, 1 }, emission = 0.2, angle = 30 })
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 240, 190), rgb(255, 150, 40), rgb(190, 50, 0) }, debit = 12, taille = { 0.05, 0.1, 0 }, vie = { 0.4, 0.9 }, vitesse = { 0.5, 1.6 }, montee = -1, angle = 90 })
		engrenage(a, -a.l * 0.3, a.r * 0.98, 9, rgb(240, 190, 95), 1.1)
		engrenage(a, -a.l * 0.12, a.r * 0.78, 7, rgb(205, 115, 60), -1.45)
	end,
}

RECETTES.Dragon = {
	lumiere = rgb(255, 120, 30),
	eclat = 1.5,
	contour = rgb(255, 90, 10),
	creer = function(a: Atelier)
		particules(a, { texture = FEU, couleurs = { rgb(255, 240, 160), rgb(255, 120, 20), rgb(150, 10, 0) }, debit = 85, taille = { 0.13, 0.37, 0.08 }, vie = { 0.3, 0.7 }, vitesse = { 0.6, 1.7 }, montee = 2.6, transparence = { 0.7, 0.35, 0.6, 1 }, emission = 0.9, angle = 18, rotation = 160 })
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 235, 170), rgb(255, 110, 10) }, debit = 36, taille = { 0.04, 0.09, 0 }, vie = { 0.5, 1.2 }, vitesse = { 0.8, 2 }, montee = 1.8, angle = 45 })
		-- un serpent de feu s'enroule autour de l'arme
		local n = 16
		local function corps(t: number, i: number): Vector3
			local s = t * 0.9 - i * 0.085
			local ang = s * 3.4
			local z = math.sin(s * 0.9) * a.l * 0.46
			local ray = a.r * (1.02 + 0.08 * math.sin(s * 5))
			return a.c + Vector3.new(math.cos(ang) * ray, math.sin(ang) * ray * 1.1, z)
		end
		for k = 1, n do
			local s = (0.115 - 0.0055 * k) * a.e
			piece(a, "Bloc", Vector3.new(s, s, s * 1.9), if k == 1 then rgb(255, 235, 150) elseif k % 3 == 0 then rgb(255, 60, 5) else rgb(255, 130, 20), function(t: number): CFrame
				local p, q = corps(t, k), corps(t, k - 1)
				return CFrame.lookAt(p, q) * CFrame.Angles(0, 0, math.pi / 4)
			end, { transparence = 0.02 * k })
		end
		for cote = -1, 1, 2 do -- cornes et moustaches de la tête
			piece(a, "Bloc", Vector3.new(0.025, 0.025, 0.17) * a.e, rgb(255, 220, 120), function(t: number): CFrame
				return CFrame.lookAt(corps(t, 1), corps(t, 0)) * CFrame.new(0.05 * cote * a.e, 0.07 * a.e, 0.09 * a.e) * CFrame.Angles(0.5, 0.35 * cote, 0)
			end)
			piece(a, "Bloc", Vector3.new(0.012, 0.012, 0.26) * a.e, rgb(255, 180, 60), function(t: number): CFrame
				return CFrame.lookAt(corps(t, 1), corps(t, 0)) * CFrame.new(0.09 * cote * a.e, -0.02 * a.e, 0.1 * a.e) * CFrame.Angles(0.15 * math.sin(t * 6), 0.45 * cote, 0)
			end)
		end
	end,
}

RECETTES.Cosmos = {
	lumiere = rgb(180, 130, 255),
	eclat = 1.2,
	contour = rgb(170, 110, 255),
	creer = function(a: Atelier)
		local V = rgb(170, 110, 255)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(200, 160, 255), rgb(90, 90, 255) }, debit = 60, taille = { 0, 0.13, 0.05, 0.1, 0 }, vie = { 0.6, 1.6 }, vitesse = { 0, 0.4 }, angle = 180 })
		particules(a, { texture = FUMEE, couleurs = { rgb(150, 70, 255), rgb(40, 50, 190), rgb(200, 50, 160) }, debit = 18, taille = { 0.2, 0.5, 0.6 }, vie = { 0.8, 1.5 }, vitesse = { 0, 0.3 }, transparence = { 1, 0.78, 0.88, 1 }, emission = 0.8, angle = 180 })
		local PLANETES = { rgb(255, 150, 90), rgb(90, 170, 255), rgb(255, 110, 200), rgb(150, 255, 210) }
		for k, couleur in PLANETES do -- un petit système solaire
			local s = (0.14 - 0.022 * k) * a.e
			local ray = a.r * (0.95 + 0.14 * k)
			local vitesse = 1.7 - 0.28 * k
			local function pose(t: number): CFrame
				local ang = t * vitesse + k * 1.9
				return CFrame.new(a.c + Vector3.new(0, 0, -a.l * (0.3 - 0.16 * k))) * CFrame.Angles(0.35, 0.25 * k, 0) * CFrame.new(math.cos(ang) * ray, math.sin(ang) * ray, 0)
			end
			piece(a, "Boule", Vector3.one * s, couleur, pose, { materiau = if k % 2 == 0 then NEON else LISSE })
			if k == 1 then -- la grande a son anneau
				piece(a, "Disque", Vector3.new(0.01, s * 2.1, s * 2.1), rgb(255, 215, 170), function(t: number): CFrame
					return pose(t) * CFrame.Angles(0.3, 0, 1.2)
				end, { transparence = 0.45 })
			end
		end
		for s = 1, 2 do -- disque d'accrétion
			cercle(a, function(t: number): CFrame
				return CFrame.new(a.c + Vector3.new(0, 0, -a.l * 0.3)) * CFrame.Angles(0.45, 0.2 * math.sin(t * 0.6), 0)
			end, a.r * (0.98 + 0.12 * s), 0.018 * a.e, if s == 1 then V else rgb(255, 150, 230), 16, 1.6 / s, 0.1)
		end
	end,
}

RECETTES.Abysses = {
	lumiere = rgb(50, 255, 220),
	eclat = 1.1,
	contour = rgb(40, 235, 210),
	creer = function(a: Atelier)
		local E, EC = rgb(30, 255, 215), rgb(190, 255, 245)
		particules(a, { texture = HALO, couleurs = { EC, E, rgb(10, 110, 150) }, debit = 38, taille = { 0.03, 0.09, 0.11, 0 }, vie = { 0.7, 1.5 }, vitesse = { 0.2, 0.7 }, montee = 0.9, angle = 60 })
		particules(a, { texture = FUMEE, couleurs = { rgb(20, 150, 170), rgb(5, 40, 70) }, debit = 18, taille = { 0.2, 0.5, 0.65 }, vie = { 0.8, 1.5 }, vitesse = { 0, 0.3 }, transparence = { 1, 0.78, 0.88, 1 }, emission = 0.3, angle = 180 })
		local bras = nombre(a, 5)
		for b = 1, bras do -- tentacules qui partent de l'arrière et ondulent vers l'avant
			local ang0 = b * PI2 / bras
			for m = 1, 8 do
				local function point(t: number, i: number): Vector3
					local q = i / 8
					local ang = ang0 + math.sin(t * 1.5 + q * 4 + b) * 0.55 * q + t * 0.25
					local ray = a.r * (0.62 + 0.5 * q + 0.1 * math.sin(t * 2.2 + q * 6 + b))
					return a.c + Vector3.new(math.cos(ang) * ray, math.sin(ang) * ray, a.l * (0.3 - 0.62 * q))
				end
				local s = (0.085 - 0.008 * m) * a.e
				piece(a, "Bloc", Vector3.new(s, s, a.l * 0.62 / 8 * 1.35), if m > 6 then E elseif m % 2 == 0 then rgb(14, 105, 125) else rgb(10, 75, 100), function(t: number): CFrame
					return CFrame.lookAt((point(t, m - 1) + point(t, m)) / 2, point(t, m))
				end, { materiau = if m > 6 then NEON else LISSE })
			end
		end
		for k = 0, 1 do -- ondes de sonar
			cercle(a, function(t: number): CFrame
				return CFrame.new(a.c + Vector3.new(0, 0, (0.45 - (t * 0.4 + k * 0.5) % 1) * a.l))
			end, a.r * 1.05, 0.016 * a.e, if k == 0 then E else EC, 12, 0.3, 0.25)
		end
	end,
}

-- Infernal Wrath : quelques braises et une légère lueur rouge, pour laisser voir le crâne et les plaques
RECETTES.Infernal = {
	lumiere = rgb(255, 50, 22),
	eclat = 1.2,
	contour = rgb(255, 30, 10),
	creer = function(a: Atelier)
		local S, B = rgb(255, 30, 8), rgb(255, 150, 60)
		-- les braises montent en tournoyant et s'éteignent
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 215, 140), B, S }, debit = 26, taille = { 0.02, 0.075, 0.05, 0 }, vie = { 0.8, 1.7 }, vitesse = { 0.3, 1.1 }, montee = 1.5, angle = 40, rotation = 120 })
		-- le voile rouge, très doux
		particules(a, { texture = HALO, couleurs = { S, rgb(120, 0, 6) }, debit = 7, taille = { 0.25, 0.6, 0.4 }, vie = { 0.7, 1.3 }, vitesse = { 0, 0.15 }, transparence = { 1, 0.86, 1 } })
		-- un peu de fumée noire
		particules(a, { texture = FUMEE, couleurs = { rgb(60, 6, 8), rgb(12, 5, 7) }, debit = 6, taille = { 0.12, 0.35, 0.5 }, vie = { 0.7, 1.3 }, vitesse = { 0.2, 0.6 }, montee = 1.1, transparence = { 1, 0.8, 0.9, 1 }, emission = 0 })
	end,
}

--------------------------------------------------------------------------------
-- La collection : des auras légères, pour laisser voir les sculptures
--------------------------------------------------------------------------------

-- Un voile de lumière très doux autour de l'arme
local function voile(a: Atelier, claire: Color3, sombre: Color3)
	particules(a, { texture = HALO, couleurs = { claire, sombre }, debit = 6, taille = { 0.25, 0.6, 0.4 }, vie = { 0.7, 1.3 }, vitesse = { 0, 0.15 }, transparence = { 1, 0.87, 1 } })
end

RECETTES.Frostbite = {
	lumiere = rgb(80, 195, 255),
	eclat = 1.2,
	contour = rgb(110, 205, 255),
	creer = function(a: Atelier)
		-- la neige tombe, l'air gelé coule sous l'arme
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(190, 235, 255), rgb(90, 190, 255) }, debit = 24, taille = { 0, 0.06, 0.045, 0 }, vie = { 0.9, 1.8 }, vitesse = { 0.05, 0.35 }, montee = -0.6, angle = 180, rotation = 120 })
		particules(a, { texture = FUMEE, couleurs = { rgb(225, 245, 255), rgb(150, 210, 255) }, debit = 5, taille = { 0.15, 0.45, 0.6 }, vie = { 0.8, 1.4 }, vitesse = { 0.05, 0.3 }, montee = -1, transparence = { 1, 0.87, 0.93, 1 }, emission = 0.4 })
		voile(a, rgb(120, 210, 255), rgb(20, 80, 220))
	end,
}

RECETTES.CyberCore = {
	lumiere = rgb(0, 225, 255),
	eclat = 1.2,
	contour = rgb(0, 220, 255),
	creer = function(a: Atelier)
		-- des données carrées remontent le long du canon, deux anneaux holographiques le parcourent
		for k = 1, nombre(a, 7) do
			local phase, cote = k * 0.37, if k % 2 == 0 then 1 else -1
			piece(a, "Bloc", Vector3.new(0.012, 0.022, 0.05) * a.e, if k % 3 == 0 then BLANC else rgb(0, 225, 255), function(t: number): CFrame
				local q = (phase + t * 0.45) % 1
				return CFrame.new(a.c.X + cote * a.r * 0.95, a.c.Y + (math.floor(phase * 9) % 5 - 2) * 0.09 * a.e, a.c.Z + a.l * (0.45 - 0.9 * q))
			end, { opacite = function(t: number): number
				return math.sin(((phase + t * 0.45) % 1) * math.pi)
			end })
		end
		for k = 0, 1 do
			cercle(a, function(t: number): CFrame
				return CFrame.new(a.c.X, a.c.Y, a.c.Z - a.l * (0.3 + 0.1 * math.sin(t * 1.3 + k * math.pi)))
			end, a.r * (1 + 0.14 * k), 0.012 * a.e, rgb(120, 240, 255), 6, if k == 0 then 0.8 else -0.8, 0.35)
		end
		voile(a, rgb(60, 230, 255), rgb(0, 70, 160))
	end,
}

RECETTES.AbyssGalaxy = {
	lumiere = rgb(165, 85, 255),
	eclat = 1.4,
	contour = rgb(180, 110, 255),
	creer = function(a: Atelier)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(220, 180, 255), rgb(100, 120, 255) }, debit = 22, taille = { 0, 0.09, 0.03, 0 }, vie = { 0.7, 1.6 }, vitesse = { 0, 0.25 }, angle = 180, rotation = 30 })
		-- deux anneaux d'astéroïdes, inclinés comme ceux de la planète
		for k = 1, nombre(a, 12) do
			local ang0, large = k * PI2 / 12, k % 2 == 0
			piece(a, "Bloc", Vector3.one * (if large then 0.035 else 0.022) * a.e, if k % 3 == 0 then rgb(225, 200, 255) else rgb(120, 70, 220), function(t: number): CFrame
				local ang = ang0 + t * (if large then 0.7 else 0.5)
				return CFrame.new(a.c) * CFrame.Angles(0.35, 0, 0.3) * CFrame.new(math.cos(ang) * a.r * (if large then 1.5 else 1.25), 0, math.sin(ang) * a.l * 0.42) * CFrame.Angles(ang * 2, ang, 0)
			end, { materiau = LISSE })
		end
		voile(a, rgb(190, 90, 255), rgb(50, 20, 160))
	end,
}

RECETTES.GoldenSun = {
	lumiere = rgb(255, 225, 150),
	eclat = 1.5,
	contour = rgb(255, 215, 120),
	creer = function(a: Atelier)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(255, 225, 140), rgb(255, 170, 40) }, debit = 24, taille = { 0, 0.08, 0.04, 0 }, vie = { 0.7, 1.5 }, vitesse = { 0.1, 0.6 }, montee = 0.7, angle = 60, rotation = 40 })
		-- une couronne de rayons tourne autour du canon
		for k = 1, 10 do
			local long = k % 2 == 0
			local l = (if long then 0.13 else 0.07) * a.e
			piece(a, "Bloc", Vector3.new(l, 0.014 * a.e, 0.014 * a.e), if long then rgb(255, 200, 80) else rgb(255, 250, 225), function(t: number): CFrame
				return CFrame.new(a.c.X, a.c.Y, a.c.Z - a.l * 0.36) * CFrame.Angles(0, 0, k * PI2 / 10 + t * 0.5) * CFrame.new(a.r * 1.05 + l / 2, 0, 0)
			end, { transparence = 0.15 })
		end
		voile(a, rgb(255, 240, 190), rgb(255, 160, 40))
	end,
}

RECETTES.ToxicMutation = {
	lumiere = rgb(140, 255, 30),
	eclat = 1.2,
	contour = rgb(150, 255, 40),
	creer = function(a: Atelier)
		-- des bulles d'acide enflent et montent, des spores s'échappent
		for k = 1, nombre(a, 7) do
			local phase, ang = k * 0.31, k * 2.4
			piece(a, "Boule", Vector3.one * (0.035 + 0.02 * (k % 3)) * a.e, if k % 2 == 0 then rgb(140, 255, 20) else rgb(215, 255, 120), function(t: number): CFrame
				local q = (phase + t * 0.4) % 1
				return CFrame.new(a.c.X + math.cos(ang) * a.r * 0.85, a.c.Y - a.h * 0.25 + q * a.h * 0.9, a.c.Z + math.sin(ang * 1.7) * a.l * 0.4) * CFrame.new(math.sin(t * 4 + phase * 9) * 0.03 * a.e, 0, 0)
			end, { materiau = VERRE, transparence = 0.25, opacite = function(t: number): number
				return math.sin(((phase + t * 0.4) % 1) * math.pi)
			end })
		end
		particules(a, { texture = HALO, couleurs = { rgb(230, 255, 140), rgb(130, 255, 20), rgb(40, 110, 0) }, debit = 16, taille = { 0, 0.05, 0.03, 0 }, vie = { 0.8, 1.6 }, vitesse = { 0.1, 0.5 }, montee = 0.5, angle = 90 })
		particules(a, { texture = FUMEE, couleurs = { rgb(120, 200, 40), rgb(30, 70, 10) }, debit = 5, taille = { 0.15, 0.4, 0.55 }, vie = { 0.7, 1.3 }, vitesse = { 0.05, 0.3 }, montee = -0.4, transparence = { 1, 0.85, 0.93, 1 }, emission = 0.2 })
	end,
}

RECETTES.Steampunk = {
	lumiere = rgb(255, 170, 80),
	eclat = 1,
	contour = rgb(255, 185, 90),
	creer = function(a: Atelier)
		-- la vapeur sort des cheminées, des étincelles de forge, deux roues tournent en l'air
		particules(a, { texture = FUMEE, couleurs = { rgb(245, 240, 232), rgb(180, 172, 165) }, debit = 9, taille = { 0.08, 0.28, 0.5 }, vie = { 0.6, 1.2 }, vitesse = { 0.3, 0.9 }, montee = 1.4, transparence = { 1, 0.78, 0.9, 1 }, emission = 0.1 })
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 235, 180), rgb(255, 160, 50) }, debit = 12, taille = { 0.02, 0.06, 0 }, vie = { 0.4, 0.9 }, vitesse = { 0.2, 0.9 }, montee = -1.2, angle = 70 })
		for cote = -1, 1, 2 do
			local rayon = (if cote == 1 then 0.13 else 0.09) * a.e
			local function centre(t: number): CFrame
				return CFrame.new(a.c.X + cote * a.r * 1.25, a.c.Y + a.r * 0.5 + 0.02 * math.sin(t * 1.5 + cote), a.c.Z + cote * a.l * 0.16) * CFrame.Angles(0, math.pi / 2, 0)
			end
			cercle(a, centre, rayon, 0.022 * a.e, if cote == 1 then rgb(225, 165, 70) else rgb(205, 105, 55), 8, cote * 1.2)
			for k = 1, 8 do
				piece(a, "Bloc", Vector3.new(0.035, 0.03, 0.022) * a.e, if cote == 1 then rgb(225, 165, 70) else rgb(205, 105, 55), function(t: number): CFrame
					return centre(t) * CFrame.Angles(0, 0, k * PI2 / 8 + cote * 1.2 * t) * CFrame.new(rayon * 1.2, 0, 0)
				end, { materiau = METAL })
			end
		end
	end,
}

RECETTES.Stormbreaker = {
	lumiere = rgb(130, 155, 255),
	eclat = 1.4,
	contour = rgb(135, 160, 255),
	creer = function(a: Atelier)
		arcs(a, rgb(225, 232, 255), 2, 5, 0.014 * a.e, 11)
		arcs(a, rgb(110, 135, 255), 1, 6, 0.018 * a.e, 8)
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(255, 215, 110), rgb(120, 140, 255) }, debit = 16, taille = { 0.02, 0.07, 0 }, vie = { 0.2, 0.6 }, vitesse = { 0.4, 1.6 }, angle = 180, rotation = 200 })
		-- le nuage d'orage
		particules(a, { texture = FUMEE, couleurs = { rgb(70, 76, 120), rgb(30, 32, 60) }, debit = 5, taille = { 0.2, 0.45, 0.6 }, vie = { 0.8, 1.4 }, vitesse = { 0.05, 0.25 }, montee = 0.3, transparence = { 1, 0.84, 0.92, 1 }, emission = 0.1 })
	end,
}

RECETTES.CandyPop = {
	lumiere = rgb(255, 150, 210),
	eclat = 1,
	contour = rgb(255, 150, 210),
	creer = function(a: Atelier)
		local BONBONS = { rgb(255, 80, 150), rgb(90, 225, 235), rgb(255, 220, 90), rgb(255, 250, 245), rgb(180, 120, 255) }
		for k = 1, nombre(a, 9) do -- des bonbons tournent autour de l'arme
			local pose = orbite(a, k, 9, a.r * 1.25, 0.7, 0.5)
			piece(a, if k % 3 == 0 then "Bloc" else "Boule", (if k % 3 == 0 then Vector3.new(0.022, 0.022, 0.075) else Vector3.one * 0.05) * a.e, BONBONS[k % 5 + 1], function(t: number): CFrame
				return pose(t) * CFrame.Angles(t * 1.5 + k, t + k, 0)
			end, { materiau = LISSE })
		end
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(255, 180, 220), rgb(120, 230, 240) }, debit = 18, taille = { 0, 0.07, 0.03, 0 }, vie = { 0.6, 1.3 }, vitesse = { 0.05, 0.4 }, montee = 0.4, angle = 180, rotation = 60 })
	end,
}

RECETTES.JadeSerpent = {
	lumiere = rgb(70, 240, 150),
	eclat = 1.2,
	contour = rgb(90, 245, 160),
	creer = function(a: Atelier)
		-- un petit serpent d'esprit ondule autour du canon
		local n = nombre(a, 13)
		for k = 1, n do
			local q = k / n
			piece(a, "Boule", Vector3.one * (if k == n then 0.075 else 0.02 + 0.035 * q) * a.e, (if k == n then rgb(255, 205, 90) elseif k % 3 == 0 then rgb(205, 255, 225) else rgb(50, 225, 130)), function(t: number): CFrame
				local s = t * 0.9 + q * 1.5
				return CFrame.new(a.c.X + math.cos(s * 2.6) * a.r * 1.15, a.c.Y + math.sin(s * 2.6) * a.r * 1.2, a.c.Z + math.sin(s * 0.6) * a.l * 0.4)
			end, { transparence = 0.2 })
		end
		particules(a, { texture = HALO, couleurs = { rgb(225, 255, 235), rgb(255, 210, 100), rgb(40, 200, 120) }, debit = 16, taille = { 0, 0.05, 0.03, 0 }, vie = { 0.8, 1.6 }, vitesse = { 0.1, 0.5 }, montee = 0.6, angle = 60 })
		voile(a, rgb(90, 245, 160), rgb(0, 110, 70))
	end,
}

RECETTES.PhantomReaper = {
	lumiere = rgb(50, 245, 200),
	eclat = 1.1,
	contour = rgb(60, 240, 200),
	creer = function(a: Atelier)
		-- la brume coule de l'arme, et des âmes tournent autour en laissant une traîne
		particules(a, { texture = FUMEE, couleurs = { rgb(60, 110, 105), rgb(12, 22, 26) }, debit = 11, taille = { 0.15, 0.45, 0.65 }, vie = { 0.8, 1.6 }, vitesse = { 0.05, 0.3 }, montee = -0.7, transparence = { 1, 0.78, 0.9, 1 }, emission = 0.1 })
		particules(a, { texture = HALO, couleurs = { rgb(215, 255, 245), rgb(40, 245, 195) }, debit = 10, taille = { 0, 0.06, 0.03, 0 }, vie = { 0.8, 1.6 }, vitesse = { 0.05, 0.4 }, montee = 0.8, angle = 60 })
		for spectre = 1, 2 do
			local pose = orbite(a, spectre, 2, a.r * 1.3, if spectre == 1 then 1.1 else -0.8, 0.7)
			for k = 0, 3 do
				piece(a, "Boule", Vector3.one * 0.075 * (1 - 0.2 * k) * a.e, if k == 0 then rgb(225, 255, 248) else rgb(40, 245, 195), function(t: number): CFrame
					return pose(t - k * 0.07)
				end, { transparence = 0.2 + 0.2 * k })
			end
		end
	end,
}

RECETTES.Shogun = {
	lumiere = rgb(255, 90, 110),
	eclat = 1.1,
	contour = rgb(255, 80, 110),
	creer = function(a: Atelier)
		-- des pétales de cerisier tombent, deux fils de sabre passent autour du canon
		particules(a, { texture = HALO, couleurs = { rgb(255, 225, 235), rgb(255, 150, 190) }, debit = 16, taille = { 0, 0.06, 0.05, 0 }, vie = { 1, 2 }, vitesse = { 0.1, 0.5 }, montee = -0.45, transparence = { 1, 0.1, 0.25, 1 }, emission = 0.3, angle = 120, rotation = 200 })
		for lame = 0, 1 do
			local sens = if lame == 0 then 1 else -1
			for k = 0, 5 do
				piece(a, "Bloc", Vector3.new(0.012, 0.075, 0.022 * (1 - 0.12 * k)) * a.e, if k == 0 then BLANC elseif k < 3 then rgb(255, 205, 110) else rgb(255, 60, 80), function(t: number): CFrame
					local ang = sens * ((t * 2.1 + lame * 1.6) - k * 0.09)
					return CFrame.new(a.c.X, a.c.Y, a.c.Z + a.l * 0.3 * math.sin(t * 0.5 + lame * math.pi)) * CFrame.Angles(0, 0, ang) * CFrame.new(a.r * 1.3, 0, 0)
				end, { transparence = 0.1 + 0.13 * k })
			end
		end
		voile(a, rgb(255, 80, 110), rgb(140, 10, 30))
	end,
}

RECETTES.Phoenix = {
	lumiere = rgb(255, 130, 40),
	eclat = 1.4,
	contour = rgb(255, 130, 40),
	creer = function(a: Atelier)
		-- des braises et des plumes de feu ; deux ailes battent doucement à l'arrière de l'arme
		particules(a, { texture = ETINCELLE, couleurs = { rgb(255, 240, 190), rgb(255, 170, 60), rgb(255, 60, 10) }, debit = 24, taille = { 0.02, 0.08, 0.05, 0 }, vie = { 0.8, 1.6 }, vitesse = { 0.3, 1.1 }, montee = 1.6, angle = 40, rotation = 120 })
		local plumes = nombre(a, 5)
		for cote = -1, 1, 2 do
			for k = 1, plumes do
				local q = k / plumes
				local long = (0.16 + 0.12 * math.sin(q * math.pi)) * a.e
				piece(a, "Bloc", Vector3.new(long, 0.03 * a.e, 0.012), if k % 2 == 0 then rgb(255, 214, 120) else rgb(255, 110, 30), function(t: number): CFrame
					local ang = 0.1 + 0.9 * q + 0.16 * math.sin(t * 2.4 + q)
					return CFrame.new(a.c.X + cote * a.r * 0.75, a.c.Y + a.h * 0.18, a.c.Z + a.l * (0.16 + 0.1 * q)) * CFrame.Angles(0, 0, if cote == 1 then ang else math.pi - ang) * CFrame.new(long / 2, 0, 0)
				end, { transparence = 0.25 })
			end
		end
		voile(a, rgb(255, 140, 40), rgb(170, 30, 0))
	end,
}

RECETTES.Geode = {
	lumiere = rgb(190, 100, 255),
	eclat = 1.2,
	contour = rgb(200, 120, 255),
	creer = function(a: Atelier)
		-- des éclats d'améthyste flottent autour de l'arme en tournant sur eux-mêmes
		for k = 1, nombre(a, 8) do
			local pose = orbite(a, k, 8, a.r * (1.15 + 0.2 * (k % 3)), if k % 2 == 0 then 0.35 else 0.22, 0.25)
			local t0 = 0.6 + 0.2 * (k % 3)
			piece(a, "Bloc", Vector3.new(0.028, 0.028, 0.085) * t0 * a.e, if k % 4 == 0 then rgb(255, 205, 100) elseif k % 2 == 0 then rgb(236, 205, 255) else rgb(170, 80, 255), function(t: number): CFrame
				return pose(t) * CFrame.Angles(t * 0.9 + k, t * 0.6 + k * 2, math.pi / 4)
			end, { transparence = 0.12 })
		end
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(225, 180, 255) }, debit = 14, taille = { 0, 0.08, 0.02, 0 }, vie = { 0.5, 1.2 }, vitesse = { 0, 0.2 }, angle = 180, rotation = 40 })
		voile(a, rgb(190, 90, 255), rgb(60, 20, 130))
	end,
}

RECETTES.PixelArcade = {
	lumiere = rgb(90, 255, 170),
	eclat = 1.2,
	contour = rgb(90, 255, 170),
	creer = function(a: Atelier)
		-- des cubes de couleur avancent case par case, et une pièce tourne au-dessus
		local teintes = { rgb(70, 255, 150), rgb(70, 220, 255), rgb(255, 70, 160), rgb(255, 210, 70) }
		local case = 0.05 * a.e
		for k = 1, nombre(a, 12) do
			local phase = k * 0.31
			local cote = if k % 2 == 0 then 1 else -1
			piece(a, "Bloc", Vector3.one * case * (if k % 3 == 0 then 0.9 else 0.6), teintes[k % 4 + 1], function(t: number): CFrame
				local q = (phase + math.floor(t * 7 + phase * 5) / 7 * 0.35) % 1
				local y = math.floor((math.sin(phase * 7) * a.h * 0.4 + q * 0.3 * a.e) / case + 0.5) * case
				return CFrame.new(a.c.X + cote * a.r * (0.95 + 0.25 * (k % 2)), a.c.Y + y, a.c.Z + math.floor((0.45 - 0.9 * q) * a.l / case) * case)
			end, { opacite = function(t: number): number
				return if (phase + math.floor(t * 7 + phase * 5) / 7 * 0.35) % 1 > 0.93 then 0 else 1
			end })
		end
		piece(a, "Disque", Vector3.new(0.02, 0.11, 0.11) * a.e, rgb(255, 210, 70), function(t: number): CFrame
			return CFrame.new(a.c.X, a.c.Y + a.h * 0.5 + 0.12 * a.e + math.floor(math.sin(t * 3) * 2 + 0.5) * 0.012 * a.e, a.c.Z + a.l * 0.1) * CFrame.Angles(0, math.floor(t * 8) * math.pi / 8, 0)
		end, { materiau = LISSE })
		voile(a, rgb(90, 255, 190), rgb(90, 30, 170))
	end,
}

RECETTES.Fenrir = {
	lumiere = rgb(140, 200, 255),
	eclat = 1.1,
	contour = rgb(160, 210, 255),
	creer = function(a: Atelier)
		-- le souffle froid du loup, et les maillons de la chaîne brisée qui flottent
		particules(a, { texture = FUMEE, couleurs = { rgb(220, 236, 255), rgb(110, 150, 200) }, debit = 7, taille = { 0.12, 0.4, 0.6 }, vie = { 0.8, 1.5 }, vitesse = { 0.05, 0.35 }, montee = -0.5, transparence = { 1, 0.85, 0.92, 1 }, emission = 0.3 })
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, rgb(150, 205, 255) }, debit = 16, taille = { 0, 0.055, 0.03, 0 }, vie = { 0.8, 1.6 }, vitesse = { 0.05, 0.35 }, montee = -0.4, angle = 180, rotation = 90 })
		for k = 1, nombre(a, 9) do
			local couche = k % 2 == 0
			piece(a, "Bloc", Vector3.new(if couche then 0.05 else 0.018, if couche then 0.018 else 0.05, 0.075) * a.e, rgb(150, 160, 178), function(t: number): CFrame
				local ang = k * 0.42 + t * 0.55
				local p0 = Vector3.new(a.c.X + math.cos(ang) * a.r * 1.3, a.c.Y + math.sin(ang) * a.r * 1.2, a.c.Z + a.l * (0.32 - 0.08 * k) + 0.02 * math.sin(t * 2 + k))
				return CFrame.lookAt(p0, p0 + Vector3.new(-math.sin(ang), math.cos(ang), -0.5))
			end, { materiau = METAL, transparence = 0.05 })
		end
		voile(a, rgb(150, 205, 255), rgb(30, 60, 120))
	end,
}

RECETTES.Celeste = {
	lumiere = rgb(255, 235, 170),
	eclat = 1.8,
	contour = rgb(255, 225, 140),
	creer = function(a: Atelier)
		local D, I = rgb(255, 215, 120), rgb(255, 250, 230)
		particules(a, { texture = HALO, couleurs = { BLANC, rgb(255, 235, 170), D }, debit = 44, taille = { 0, 0.13, 0.08, 0 }, vie = { 0.8, 1.7 }, vitesse = { 0.2, 0.8 }, montee = 0.9, angle = 60 })
		particules(a, { texture = ETINCELLE, couleurs = { BLANC, D }, debit = 34, taille = { 0, 0.14, 0.05, 0 }, vie = { 0.5, 1.1 }, vitesse = { 0, 0.5 }, angle = 180, rotation = 40 })
		particules(a, { texture = HALO, couleurs = { I, D }, debit = 5, taille = { 0.2, 0.7, 0.3 }, vie = { 0.6, 1.1 }, vitesse = { 0, 0.1 }, transparence = { 1, 0.82, 1 } })
		-- les ailes : repliées le long de l'arme, elles battent lentement
		local plumes = if a.quantite < 1 then 4 else 6
		for cote = -1, 1, 2 do
			for k = 1, plumes do
				local l = (if a.vue then 0.62 else 0.95) * (1 - 0.095 * k) * a.e
				piece(a, "Bloc", Vector3.new(l, (if a.vue then 0.075 else 0.1) * a.e, 0.014), if k % 2 == 0 then D else I, function(t: number): CFrame
					local bat = 0.5 + 0.5 * math.sin(t * 1.9)
					local ang = math.rad(6 + k * (9 + 5 * bat))
					return CFrame.new(a.c.X + cote * 0.12 * a.e, a.c.Y + a.r * 0.35, a.c.Z + a.l * 0.02)
						* CFrame.Angles(0, -cote * 0.75, 0)
						* CFrame.Angles(0, 0, if cote == 1 then ang else math.pi - ang)
						* CFrame.new(l / 2 + 0.05 * a.e, 0, 0.012 * k)
				end, { transparence = 0.08 })
			end
		end
		-- le halo, et l'anneau de lumière autour du canon
		cercle(a, function(t: number): CFrame
			return CFrame.new(a.c.X, a.c.Y + a.r * 1.25 + 0.03 * math.sin(t * 1.7), a.c.Z + a.l * 0.05) * CFrame.Angles(math.pi / 2 - 0.15, 0, 0)
		end, 0.26 * a.e, 0.03 * a.e, I, 14, 0.6)
		cercle(a, fixe(CFrame.new(a.c + Vector3.new(0, 0, -a.l * 0.34))), a.r * 1.05, 0.018 * a.e, D, 18, 0.4)
		for k = 1, 8 do -- rayons du soleil
			local ang = k * PI2 / 8
			piece(a, "Bloc", Vector3.new((if k % 2 == 0 then 0.2 else 0.12) * a.e, 0.018 * a.e, 0.018 * a.e), I, function(t: number): CFrame
				return CFrame.new(a.c + Vector3.new(0, 0, -a.l * 0.34)) * CFrame.Angles(0, 0, ang - 0.4 * t) * CFrame.new(a.r * 1.2, 0, 0)
			end)
		end
	end,
}

--------------------------------------------------------------------------------

function Auras.existe(skin: string?): boolean
	return skin ~= nil and RECETTES[skin] ~= nil
end

local function dossierGeneral(): Instance
	local d = workspace:FindFirstChild("EffetsLocaux")
	if d then
		return d
	end
	local n = Instance.new("Folder")
	n.Name = "EffetsLocaux"
	n.Parent = workspace
	return n
end

local LOIN = CFrame.new(0, 9000, 0)

-- `modele` (facultatif) reçoit un liseré lumineux si le skin est rare (jamais à la première personne).
function Auras.creer(skin: string, boite: Boite, options: Options?, modele: Instance?): Aura?
	local recette = RECETTES[skin]
	if not recette then
		return nil
	end
	local o: Options = options or {}
	local vue = o.vue == true
	local dossier = Instance.new("Folder")
	dossier.Name = "Aura_" .. skin
	local porteur = Instance.new("Part")
	porteur.Name = "Porteur"
	porteur.Anchored = true
	porteur.CanCollide = false
	porteur.CanQuery = false
	porteur.CanTouch = false
	porteur.CastShadow = false
	porteur.Transparency = 1
	-- à la première personne, on garde l'aura sur l'avant de l'arme : rien ne passe devant l'œil
	local longueur = boite.taille.Z * (if vue then 0.72 else 1)
	local centre = boite.centre - Vector3.new(0, 0, if vue then boite.taille.Z * 0.14 else 0)
	local hauteur = math.min(boite.taille.Y, 1.1)
	porteur.Size = Vector3.new(math.max(boite.taille.X * 0.8, 0.2), hauteur * 0.55, longueur * 0.92)
	porteur.Parent = dossier
	local lampe = Instance.new("PointLight")
	lampe.Color = recette.lumiere:Lerp(Color3.new(1, 1, 1), if vue then 0.45 else 0.2) -- éclaire l'arme sans la repeindre
	lampe.Range = if vue then 5 else 9
	lampe.Brightness = 0
	lampe.Shadows = false
	lampe.Parent = porteur
	local a: Atelier = {
		dossier = dossier,
		porteur = porteur,
		elements = {},
		emissions = {},
		c = centre,
		l = longueur,
		h = hauteur,
		e = if vue then 0.8 else 1.25,
		r = math.clamp(hauteur * 0.5, 0.32, 0.55) * (if vue then 0.9 else 1.1),
		vue = vue,
		quantite = if o.reduit then 0.5 else 1,
	}
	recette.creer(a)
	dossier.Parent = dossierGeneral()

	local contour: Highlight? = nil
	if modele and recette.contour and not vue and not o.reduit then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = recette.contour
		h.OutlineTransparency = 0.35
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = modele
		h.Parent = dossier
		contour = h
	end

	-- la coque : les meshes de l'arme, un peu gonflés, en matière « champ de force » (brille sur les bords)
	local coques: { { part: BasePart, pose: CFrame } } = {}
	if recette.contour and o.pieces and o.racine and not o.reduit then
		local inverse = o.racine:Inverse()
		for _, p in o.pieces do
			local copie = p:Clone()
			copie:ClearAllChildren()
			copie.Name = "Coque"
			copie.Anchored = true
			copie.CanCollide = false
			copie.CanQuery = false
			copie.CanTouch = false
			copie.CastShadow = false
			copie.Material = Enum.Material.ForceField
			copie.Color = recette.contour
			copie.Transparency = 1
			copie.Size = p.Size + Vector3.new(0.05, 0.05, 0.05)
			copie.Parent = dossier
			table.insert(coques, { part = copie, pose = inverse * p.CFrame })
		end
	end

	local parts: { BasePart }, poses: { CFrame } = { porteur }, { LOIN }
	for i, e in a.elements do
		parts[i + 1] = e.part
		poses[i + 1] = LOIN
	end
	for _, c in coques do
		table.insert(parts, c.part)
		table.insert(poses, LOIN)
	end
	local debut = os.clock() - math.random() * 20
	local bouffee = 0
	local derniereForce = -1
	local avant = os.clock()

	local aura = {}
	function aura.maj(_: Aura, cf: CFrame, force: number)
		local maintenant = os.clock()
		local t = maintenant - debut
		bouffee *= math.exp(-6 * math.clamp(maintenant - avant, 0, 0.1))
		avant = maintenant
		if force <= 0.02 then
			if derniereForce > 0.02 then
				derniereForce = 0
				for i = 1, #parts do
					poses[i] = LOIN
				end
				workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
				for _, em in a.emissions do
					em.emetteur.Rate = 0
					em.emetteur:Clear()
				end
				lampe.Brightness = 0
				if contour then
					contour.Enabled = false
				end
			end
			return
		end
		poses[1] = cf * CFrame.new(centre)
		for i, e in a.elements do
			poses[i + 1] = cf * e.pose(t)
			local opacite = e.base * force * (if e.opacite then e.opacite(t) else 1)
			if math.abs(opacite - e.dernier) > 0.03 then
				e.dernier = opacite
				e.part.Transparency = 1 - opacite
			end
		end
		local decalage = 1 + #a.elements
		for i, c in coques do
			poses[decalage + i] = cf * c.pose
			c.part.Transparency = 1 - force * math.clamp(0.42 + 0.22 * math.sin(t * 2.6) + bouffee * 0.4, 0, 1)
		end
		workspace:BulkMoveTo(parts, poses, Enum.BulkMoveMode.FireCFrameChanged)
		if math.abs(force - derniereForce) > 0.04 then
			derniereForce = force
			for _, em in a.emissions do
				em.emetteur.Rate = em.debit * force
			end
			if contour then
				contour.Enabled = true
				contour.OutlineTransparency = 1 - 0.65 * force
			end
		end
		lampe.Brightness = recette.eclat * force * (0.75 + 0.25 * math.sin(t * 2.3) + bouffee) * (if vue then 0.3 else 0.8)
	end
	function aura.tir(_: Aura)
		bouffee = 1.5
		if derniereForce > 0.3 then
			for _, em in a.emissions do
				em.emetteur:Emit(math.max(1, math.floor(em.debit * 0.08)))
			end
		end
	end
	function aura.detruire(_: Aura)
		dossier:Destroy()
	end
	return aura :: any
end

return Auras
