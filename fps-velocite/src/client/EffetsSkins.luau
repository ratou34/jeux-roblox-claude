--!strict
-- 🎇 LES EFFETS DE TIR DE CHAQUE SKIN
-- Chaque skin a son style complet : éclair au canon, trajet de la balle, impact, explosion,
-- mouvement de l'arme et pulsation de ses lumières.
--
--   Usine       plasma cyan net : étoile et onde de choc
--   Carbone     balles brûlantes : jets de gaz, étincelles, douilles rougies
--   Neon        bug informatique : pixels, rayons décalés cyan / magenta
--   Or          éclats d'or, étoile à 8 branches, pluie de paillettes
--   Dragon      souffle de feu, balle entourée de flammes, griffures à l'impact
--   Infernal    cercle rituel qui tourne devant le canon, éclair rouge, sceau brûlant à l'impact
--
-- Les 11 autres styles (Désert, Forêt, Toxique, Graffiti, Givre, Circuit, Sakura, Vapeur, Cosmos,
-- Abysses, Céleste) sont dans StylesPlus.luau, et les 10 de la collection (Frostbite, Cyber Core…) dans
-- StylesCollection.luau. Les auras autour des armes sont dans Auras.luau.
--
-- Tout est local (sur l'écran du joueur) : rien ne gêne les tirs ni la physique.
-- Un « repère » est une position + une direction : -Z = là où va le tir (ou la normale du mur).

local RunService = game:GetService("RunService")

local Reglages = require(script.Parent.Reglages)
local Traces = require(script.Parent.Traces)
local StylesCollection = require(script.Parent.StylesCollection)
local StylesPlus = require(script.Parent.StylesPlus)

local EffetsSkins = {}

export type Repere = () -> CFrame?
type Dessin = (t: number, p: number) -> (CFrame, Vector3, number) -- temps, avancement 0→1 → position, taille, transparence
type Anim = { part: Part, debut: number, fin: number, repere: Repere, dessin: Dessin, forme: string }

local BLANC = Color3.new(1, 1, 1)
local NOIR = Color3.fromRGB(12, 6, 8)
local LOIN = CFrame.new(0, 9000, 0)
local MAX_ANIMS = { [0] = 600, 260, 120 } -- selon la qualité : au-delà, on ne crée plus de décorations (pour rester fluide)
local PART_PARTICULES = { [0] = 1, 0.6, 0.35 }
local LOIN_EFFETS = { [0] = 100000, 220, 130 } -- les tirs des autres, plus loin que ça : seulement leur trajet, en simple
local niveau = 0
local function majNiveau()
	niveau = Reglages.niveau()
end
Reglages.surChangement(majNiveau)
majNiveau()
local function tropLoin(p: Vector3): boolean
	return niveau > 0 and (p - workspace.CurrentCamera.CFrame.Position).Magnitude > LOIN_EFFETS[niveau]
end

--------------------------------------------------------------------------------
-- Le moteur : des parts recyclées, animées à chaque image
--------------------------------------------------------------------------------

local anims: { Anim } = {}
local reserve: { [string]: { Part } } = { Bloc = {}, Boule = {}, Cylindre = {} }
local FORMES: { [string]: Enum.PartType } = {
	Bloc = Enum.PartType.Block,
	Boule = Enum.PartType.Ball,
	Cylindre = Enum.PartType.Cylinder,
}

local function dossier(): Instance
	local d = workspace:FindFirstChild("EffetsLocaux")
	if not d then
		local n = Instance.new("Folder")
		n.Name = "EffetsLocaux"
		n.Parent = workspace
		return n
	end
	return d
end

local function prendre(forme: string): Part
	local p = table.remove(reserve[forme])
	if p then
		return p
	end
	local n = Instance.new("Part")
	n.Name = "Effet"
	n.Shape = FORMES[forme]
	n.Anchored = true
	n.CanCollide = false
	n.CanQuery = false
	n.CanTouch = false
	n.CastShadow = false
	n.Parent = dossier()
	return n
end

local function ajouter(forme: string, couleur: Color3, duree: number, repere: Repere, dessin: Dessin, materiau: Enum.Material?): Anim?
	if #anims >= MAX_ANIMS[niveau] then
		return nil
	end
	local part = prendre(forme)
	part.Color = couleur
	part.Material = materiau or Enum.Material.Neon
	local t = os.clock()
	local a: Anim = { part = part, debut = t, fin = t + duree, repere = repere, dessin = dessin, forme = forme }
	table.insert(anims, a)
	return a
end

function EffetsSkins.majAnims()
	local maintenant = os.clock()
	for i = #anims, 1, -1 do
		local a = anims[i]
		local base = if maintenant < a.fin then a.repere() else nil
		if base then
			local t = math.max(0, maintenant - a.debut)
			local cf, taille, transparence = a.dessin(t, math.clamp(t / math.max(a.fin - a.debut, 1e-3), 0, 1))
			a.part.Size = Vector3.new(math.max(taille.X, 0.02), math.max(taille.Y, 0.02), math.max(taille.Z, 0.02))
			a.part.CFrame = base * cf
			a.part.Transparency = math.clamp(transparence, 0, 1)
		else
			a.part.CFrame = LOIN
			a.part.Transparency = 1
			table.insert(reserve[a.forme], a.part)
			anims[i] = anims[#anims]
			anims[#anims] = nil
		end
	end
end
RunService:BindToRenderStep("HookshotEffetsSkins", Enum.RenderPriority.Last.Value, EffetsSkins.majAnims)

local function fixe(cf: CFrame): Repere
	return function()
		return cf
	end
end

local function sortie(p: number): number -- rapide puis doux
	return 1 - (1 - p) ^ 3
end

local function hasard(a: number, b: number): number
	return a + math.random() * (b - a)
end

--------------------------------------------------------------------------------
-- Particules (textures fournies avec Roblox) : feu, fumée, étincelles
--------------------------------------------------------------------------------

type Reglage = {
	texture: string,
	couleur: ColorSequence,
	taille: NumberSequence,
	transparence: NumberSequence,
	vie: NumberRange,
	vitesse: NumberRange,
	angle: number,
	acceleration: Vector3,
	frein: number,
	emission: number,
	rotation: number,
}

local function seq(...: number): NumberSequence
	local v = { ... }
	local points = {}
	for i, x in v do
		table.insert(points, NumberSequenceKeypoint.new((i - 1) / (#v - 1), x))
	end
	return NumberSequence.new(points)
end

local function couleurs(a: Color3, b: Color3, c: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(0.4, b),
		ColorSequenceKeypoint.new(1, c),
	})
end

-- Particules simples : une couleur de départ, une du milieu, une de fin
local function reglage(texture: string, c: ColorSequence, taille: NumberSequence, vie: { number }, vitesse: { number }, angle: number, montee: number, emission: number): Reglage
	return {
		texture = texture,
		couleur = c,
		taille = taille,
		transparence = seq(0.05, 0.2, 1),
		vie = NumberRange.new(vie[1], vie[2]),
		vitesse = NumberRange.new(vitesse[1], vitesse[2]),
		angle = angle,
		acceleration = Vector3.new(0, montee, 0),
		frein = 3,
		emission = emission,
		rotation = 120,
	}
end

local FEU, FUMEE, ETINCELLE =
	"rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"

local PARTICULES: { [string]: Reglage } = {
	etincelles = {
		texture = ETINCELLE,
		couleur = couleurs(BLANC, Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 70, 10)),
		taille = seq(0.28, 0.16, 0),
		transparence = seq(0, 0, 1),
		vie = NumberRange.new(0.15, 0.4),
		vitesse = NumberRange.new(14, 34),
		angle = 38,
		acceleration = Vector3.new(0, -50, 0),
		frein = 2,
		emission = 1,
		rotation = 180,
	},
	paillettes = {
		texture = ETINCELLE,
		couleur = couleurs(BLANC, Color3.fromRGB(255, 225, 120), Color3.fromRGB(255, 170, 30)),
		taille = seq(0.1, 0.36, 0),
		transparence = seq(0, 0.1, 1),
		vie = NumberRange.new(0.4, 0.95),
		vitesse = NumberRange.new(3, 13),
		angle = 60,
		acceleration = Vector3.new(0, -9, 0),
		frein = 3,
		emission = 1,
		rotation = 260,
	},
	plasma = {
		texture = ETINCELLE,
		couleur = couleurs(BLANC, Color3.fromRGB(90, 235, 255), Color3.fromRGB(0, 110, 255)),
		taille = seq(0.24, 0.14, 0),
		transparence = seq(0, 0.2, 1),
		vie = NumberRange.new(0.12, 0.3),
		vitesse = NumberRange.new(10, 24),
		angle = 30,
		acceleration = Vector3.zero,
		frein = 4,
		emission = 1,
		rotation = 90,
	},
	feu = {
		texture = FEU,
		couleur = couleurs(Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 120, 20), Color3.fromRGB(150, 15, 0)),
		taille = seq(0.35, 1.2, 0.3),
		transparence = seq(0.1, 0.35, 1),
		vie = NumberRange.new(0.18, 0.42),
		vitesse = NumberRange.new(9, 24),
		angle = 15,
		acceleration = Vector3.new(0, 9, 0),
		frein = 3,
		emission = 0.9,
		rotation = 160,
	},
	feu_infernal = {
		texture = FEU,
		couleur = couleurs(Color3.fromRGB(255, 130, 60), Color3.fromRGB(225, 10, 15), Color3.fromRGB(40, 0, 10)),
		taille = seq(0.3, 0.95, 0.15),
		transparence = seq(0.1, 0.35, 1),
		vie = NumberRange.new(0.2, 0.5),
		vitesse = NumberRange.new(3, 12),
		angle = 35,
		acceleration = Vector3.new(0, 14, 0),
		frein = 3,
		emission = 0.8,
		rotation = 200,
	},
	fumee_noire = {
		texture = FUMEE,
		couleur = couleurs(Color3.fromRGB(70, 10, 12), Color3.fromRGB(20, 8, 12), Color3.fromRGB(6, 4, 6)),
		taille = seq(0.4, 1.5, 2.2),
		transparence = seq(0.55, 0.75, 1),
		vie = NumberRange.new(0.4, 0.9),
		vitesse = NumberRange.new(2, 7),
		angle = 30,
		acceleration = Vector3.new(0, 5, 0),
		frein = 2,
		emission = 0,
		rotation = 60,
	},
	gaz = {
		texture = FUMEE,
		couleur = couleurs(Color3.fromRGB(255, 200, 150), Color3.fromRGB(150, 150, 155), Color3.fromRGB(90, 90, 95)),
		taille = seq(0.2, 0.9, 1.4),
		transparence = seq(0.6, 0.8, 1),
		vie = NumberRange.new(0.2, 0.5),
		vitesse = NumberRange.new(6, 14),
		angle = 22,
		acceleration = Vector3.new(0, 4, 0),
		frein = 4,
		emission = 0.1,
		rotation = 60,
	},
}

local HALO = "rbxasset://textures/particles/forcefield_glow_main.dds"
do
	local c = Color3.fromRGB
	PARTICULES.sable = reglage(FUMEE, couleurs(c(245, 215, 160), c(214, 170, 105), c(150, 115, 70)), seq(0.25, 0.9, 1.3), { 0.25, 0.6 }, { 5, 15 }, 30, -6, 0)
	PARTICULES.sable.transparence = seq(0.45, 0.65, 1)
	PARTICULES.spores = reglage(ETINCELLE, couleurs(c(225, 255, 150), c(130, 230, 70), c(40, 140, 40)), seq(0.1, 0.22, 0), { 0.4, 1 }, { 2, 9 }, 60, 4, 1)
	PARTICULES.acide = reglage(HALO, couleurs(c(230, 255, 140), c(150, 255, 20), c(50, 120, 0)), seq(0.25, 0.5, 0.1), { 0.2, 0.55 }, { 4, 13 }, 40, -16, 0.7)
	PARTICULES.neige = reglage(ETINCELLE, couleurs(BLANC, c(190, 238, 255), c(120, 200, 255)), seq(0.12, 0.24, 0), { 0.35, 0.9 }, { 3, 11 }, 55, -5, 0.8)
	PARTICULES.electrique = reglage(ETINCELLE, couleurs(BLANC, c(90, 255, 190), c(0, 170, 120)), seq(0.26, 0.1, 0), { 0.08, 0.25 }, { 12, 30 }, 60, 0, 1)
	PARTICULES.petales = reglage(ETINCELLE, couleurs(c(255, 240, 245), c(255, 165, 195), c(255, 110, 160)), seq(0.12, 0.26, 0), { 0.4, 1 }, { 3, 10 }, 55, -4, 0.7)
	PARTICULES.vapeur = reglage(FUMEE, couleurs(BLANC, c(225, 225, 225), c(170, 170, 175)), seq(0.2, 0.9, 1.6), { 0.3, 0.7 }, { 6, 14 }, 14, 6, 0.2)
	PARTICULES.vapeur.transparence = seq(0.4, 0.65, 1)
	PARTICULES.etoiles = reglage(ETINCELLE, couleurs(BLANC, c(190, 140, 255), c(70, 60, 220)), seq(0.05, 0.3, 0), { 0.4, 1.1 }, { 2, 10 }, 70, 0, 1)
	PARTICULES.bulles = reglage(HALO, couleurs(c(220, 255, 250), c(60, 255, 225), c(10, 110, 140)), seq(0.1, 0.26, 0.3), { 0.4, 1 }, { 1, 6 }, 50, 7, 0.6)
	PARTICULES.lumiere = reglage(HALO, couleurs(BLANC, c(255, 228, 150), c(255, 180, 60)), seq(0.1, 0.4, 0), { 0.4, 1 }, { 2, 8 }, 60, 5, 1)
end

local function creerEmetteur(nom: string, echelle: number): ParticleEmitter
	local r = PARTICULES[nom]
	local e = Instance.new("ParticleEmitter")
	e.Name = nom
	e.Enabled = false
	e.Texture = r.texture
	e.Color = r.couleur
	local points = {}
	for _, k in r.taille.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(k.Time, k.Value * echelle))
	end
	e.Size = NumberSequence.new(points)
	e.Transparency = r.transparence
	e.Lifetime = r.vie
	e.Speed = r.vitesse
	e.SpreadAngle = Vector2.new(r.angle, r.angle)
	e.Acceleration = r.acceleration
	e.Drag = r.frein
	e.LightEmission = r.emission
	e.LightInfluence = 0
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-r.rotation, r.rotation)
	e.EmissionDirection = Enum.NormalId.Front
	return e
end

-- Une douzaine de points d'émission par sorte de particules, utilisés à tour de rôle.
local NB_POINTS = 12
local points: { [string]: { ParticleEmitter } } = {}
local suivant: { [string]: number } = {}

local function emettre(nom: string, cf: CFrame, nombre: number, grand: boolean?)
	local cle = if grand then nom .. "_grand" else nom
	local liste = points[cle]
	if not liste then
		liste = {}
		points[cle] = liste
	end
	local i = (suivant[cle] or 0) % NB_POINTS + 1
	suivant[cle] = i
	local e: ParticleEmitter? = liste[i]
	local emetteur = e or creerEmetteur(nom, if grand then 3.6 else 1)
	if not e then
		local attache = Instance.new("Attachment")
		attache.Name = "PointEffet"
		attache.Parent = workspace.Terrain
		emetteur.Parent = attache
		liste[i] = emetteur
	end
	local attache = emetteur.Parent :: Attachment
	attache.WorldCFrame = cf
	emetteur:Emit(math.max(1, math.floor(nombre * PART_PARTICULES[niveau] + 0.5)))
end

--------------------------------------------------------------------------------
-- Les figures de base
--------------------------------------------------------------------------------

-- Boule de lumière qui gonfle et s'éteint
local function coeur(r: Repere, couleur: Color3, taille: number, duree: number, voile: number?)
	local t0 = voile or 0.1
	ajouter("Boule", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
		return CFrame.identity, Vector3.one * taille * (0.6 + 0.6 * sortie(p)), t0 + (1 - t0) * p * (2 - p)
	end)
end

-- Étoile de lumière perpendiculaire au tir
local function etoile(r: Repere, couleur: Color3, taille: number, branches: number, duree: number, tour: number?, epaisseur: number?)
	local depart = hasard(0, math.pi)
	for k = 1, branches do
		local angle = depart + k * 2 * math.pi / branches
		local longueur = taille * (if k % 2 == 0 then 1 else 0.6)
		ajouter("Bloc", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
			local l = longueur * sortie(math.min(1, p * 1.8))
			local e = (epaisseur or 0.07) * (1 - p)
			return CFrame.Angles(0, 0, angle + (tour or 0) * p) * CFrame.new(l / 2, 0, 0), Vector3.new(l, e, e), 0.05 + 0.95 * p ^ 2
		end)
	end
end

-- Anneau qui s'élargit ; `avance` le fait partir vers l'avant
local function anneau(r: Repere, couleur: Color3, r0: number, r1: number, epaisseur: number, duree: number, segments: number, avance: number?, tour: number?)
	for k = 1, segments do
		local angle = k * 2 * math.pi / segments
		ajouter("Bloc", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
			local s = sortie(p)
			local rayon = r0 + (r1 - r0) * s
			local e = epaisseur * (1 - p * 0.8)
			return CFrame.new(0, 0, -(avance or 0) * s) * CFrame.Angles(0, 0, angle + (tour or 0) * s) * CFrame.new(rayon, 0, 0),
				Vector3.new(e, 2 * rayon * math.tan(math.pi / segments) * 1.06, e),
				0.1 + 0.9 * p ^ 1.5
		end)
	end
end

-- Jet de lumière en pointe, vers l'avant (ou sur les côtés avec `rotation`)
local function jet(r: Repere, couleur: Color3, longueur: number, epaisseur: number, duree: number, rotation: CFrame?)
	local rot = rotation or CFrame.identity
	ajouter("Bloc", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
		local l = longueur * sortie(math.min(1, p * 2))
		local e = epaisseur * (1 - p)
		return rot * CFrame.new(0, 0, -l / 2) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(e, e, l), 0.05 + 0.95 * p ^ 2
	end)
end

type OptionsEclats = { cube: boolean?, gravite: number?, materiau: Enum.Material? }

-- Morceaux projetés qui retombent
local function eclats(cf: CFrame, liste: { Color3 }, nombre: number, taille: number, vitesse: number, duree: number, ouverture: number, options: OptionsEclats?)
	local o: OptionsEclats = options or {}
	for _ = 1, nombre do
		local direction = (cf.LookVector + Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1)) * ouverture)
		direction = if direction.Magnitude > 0.05 then direction.Unit else cf.LookVector
		local v = direction * vitesse * hasard(0.5, 1.2)
		local depart = cf.Position
		local g = Vector3.new(0, -(o.gravite or 45), 0)
		local t0 = taille * hasard(0.6, 1.3)
		local forme = if o.cube then Vector3.one * t0 else Vector3.new(t0 * 0.45, t0 * 0.2, t0 * 1.3)
		local ax, ay = hasard(-14, 14), hasard(-14, 14)
		ajouter("Bloc", liste[math.random(1, #liste)], duree * hasard(0.7, 1.2), fixe(CFrame.identity), function(t: number, p: number): (CFrame, Vector3, number)
			local position = depart + v * t + g * (t * t / 2)
			local rotation = if o.cube then CFrame.identity else CFrame.Angles(ax * t, ay * t, 0)
			return CFrame.new(position) * rotation, forme * (1 - p * 0.7), p ^ 3
		end, o.materiau)
	end
end

-- Lumière brève (une seule par tir, réutilisée)
local lampes: { PointLight } = {}
local numeroLampe = 0
local function flash(position: Vector3, couleur: Color3, portee: number, force: number)
	numeroLampe = numeroLampe % 6 + 1
	local existante: PointLight? = lampes[numeroLampe]
	local l = existante or Instance.new("PointLight")
	if not existante then
		local attache = Instance.new("Attachment")
		attache.Name = "LampeEffet"
		attache.Parent = workspace.Terrain
		l.Shadows = false
		l.Parent = attache
		lampes[numeroLampe] = l
	end
	local support = l.Parent :: Attachment
	support.WorldPosition = position
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l:SetAttribute("Fin", os.clock() + 0.09)
	l:SetAttribute("Force", force)
end
RunService.Heartbeat:Connect(function()
	for _, l in lampes do
		if l.Brightness > 0 then
			local reste = (((l:GetAttribute("Fin") :: any) or 0) - os.clock()) / 0.09
			l.Brightness = math.clamp(reste, 0, 1) * ((l:GetAttribute("Force") :: any) or 0)
		end
	end
end)

-- Le cercle rituel : deux anneaux, un pentagramme inversé, un petit cercle au centre et des runes.
-- `duree` peut être rallongée en gardant la table renvoyée (cercle qui reste pendant une rafale).
type Cercle = { anims: { Anim }, impulsion: number, fin: number, repere: Repere }

local function cercleRituel(r: Repere, rayon: number, duree: number, couleur: Color3, epaisseur: number, recul: number?): Cercle
	local cercle: Cercle = { anims = {}, impulsion = os.clock(), fin = os.clock() + duree, repere = r }
	local z = recul or 0
	local function trait(angle: number, distance: number, longueur: number, tour: number, epais: number, incline: number?, teinte: Color3?)
		local a = ajouter("Bloc", teinte or couleur, duree, r, function(t: number, _: number): (CFrame, Vector3, number)
			local maintenant = os.clock()
			local ouvre = sortie(math.min(1, t / 0.12))
			local reste = math.clamp((cercle.fin - maintenant) / 0.16, 0, 1)
			local bat = 1 + 0.16 * math.exp(-(maintenant - cercle.impulsion) * 16)
			local k = ouvre * bat * (0.7 + 0.3 * reste)
			return CFrame.new(0, 0, z) * CFrame.Angles(0, 0, angle + tour * t) * CFrame.new(distance * k, 0, 0) * CFrame.Angles(0, 0, incline or 0),
				Vector3.new(epais, longueur * k, epais),
				1 - 0.95 * reste * ouvre
		end)
		if a then
			table.insert(cercle.anims, a)
		end
	end
	local pi2 = 2 * math.pi
	for k = 1, 18 do -- anneau extérieur
		trait(k * pi2 / 18, rayon, 2 * rayon * math.tan(math.pi / 18) * 1.05, 2.2, epaisseur)
	end
	for k = 1, 10 do -- anneau intérieur, qui tourne à l'envers
		trait(k * pi2 / 10 + math.rad(-90 + 18), rayon * 0.78 * math.cos(math.pi / 10), 2 * rayon * 0.78 * math.sin(math.pi / 10) * 1.03, -2.6, epaisseur * 0.7)
	end
	for k = 0, 4 do -- pentagramme inversé (pointe en bas) : corde entre un sommet et le deuxième suivant
		trait(math.rad(-90 + 72 * (k + 1)), rayon * 0.78 * 0.309, rayon * 0.78 * 1.902, -2.6, epaisseur * 0.8)
	end
	for k = 1, 10 do -- runes : petits traits penchés entre les deux anneaux
		trait(k * pi2 / 10 + 0.2, rayon * 0.89, rayon * 0.13, 2.2, epaisseur * 0.8, if k % 2 == 0 then 0.8 else -0.5, Color3.fromRGB(255, 150, 60))
	end
	return cercle
end

local function prolonger(c: Cercle, duree: number)
	c.impulsion = os.clock()
	c.fin = c.impulsion + duree
	for _, a in c.anims do
		a.fin = c.fin
	end
end

-- Rayon droit entre deux points, qui s'affine en s'éteignant
local function rayonDroit(a: Vector3, b: Vector3, couleur: Color3, epaisseur: number, duree: number, transparence: number?)
	local longueur = (b - a).Magnitude
	if longueur < 0.3 then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2, b)
	local t0 = transparence or 0.05
	ajouter("Bloc", couleur, duree, fixe(cf), function(_: number, p: number): (CFrame, Vector3, number)
		local e = epaisseur * (1 - p) ^ 1.3
		return CFrame.identity, Vector3.new(e, e, longueur), t0 + (1 - t0) * p ^ 1.6
	end)
end

-- Trait lumineux qui file du canon jusqu'à l'impact
local function projectile(a: Vector3, b: Vector3, couleur: Color3, epaisseur: number, longueur: number, vitesse: number)
	local distance = (b - a).Magnitude
	if distance < 1 then
		return
	end
	local cf = CFrame.lookAt(a, b)
	ajouter("Bloc", couleur, distance / vitesse + 0.03, fixe(cf), function(t: number, _: number): (CFrame, Vector3, number)
		local tete = math.min(distance, t * vitesse)
		local queue = math.max(0, tete - longueur)
		return CFrame.new(0, 0, -(tete + queue) / 2), Vector3.new(epaisseur, epaisseur, math.max(0.05, tete - queue)), 0
	end)
end

--------------------------------------------------------------------------------
-- Les styles
--------------------------------------------------------------------------------

type Style = {
	couleurs: { Color3 },
	son: number, -- hauteur du son de tir
	tir: (r: Repere, cf: CFrame, f: number, cle: any) -> (),
	balle: (a: Vector3, b: Vector3, f: number, leger: boolean) -> (),
	impact: (cf: CFrame, f: number, leger: boolean) -> (),
	explosion: (centre: Vector3, rayon: number) -> (),
	trainee: { string },
}

local rgb = Color3.fromRGB
local OR, OR_CLAIR, OR_FONCE = rgb(255, 190, 50), rgb(255, 240, 170), rgb(255, 140, 20)
local SANG, BRAISE = rgb(255, 20, 10), rgb(255, 110, 30)
local MAGENTA, CYAN = rgb(255, 30, 190), rgb(0, 240, 255)
local PIXELS = { MAGENTA, CYAN, BLANC, rgb(130, 40, 255) }

local cerclesDeTir: { [any]: Cercle } = setmetatable({}, { __mode = "k" }) :: any

local sceaux: { { position: Vector3, cercle: Cercle } } = {}
local numeroSceau = 0

local STYLES: { [string]: Style } = {}

STYLES.Standard = {
	couleurs = { CYAN, rgb(120, 245, 255) },
	son = 1,
	tir = function(r: Repere, cf: CFrame, f: number, _: any)
		coeur(r, BLANC, 0.26 * f, 0.07)
		etoile(r, CYAN, 0.62 * f, 6, 0.09)
		anneau(r, rgb(120, 245, 255), 0.08 * f, 0.55 * f, 0.035 * f, 0.16, 12, 0.7 * f)
		jet(r, BLANC, 1.1 * f, 0.09 * f, 0.07)
		emettre("plasma", cf, 4 * f)
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		rayonDroit(a, b, CYAN, 0.06 * f, if leger then 0.1 else 0.16, 0.35)
		projectile(a, b, BLANC, 0.07 * f, 12, 1100)
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		coeur(fixe(cf), CYAN, 0.32 * f, 0.1)
		if not leger then
			anneau(fixe(cf * CFrame.new(0, 0, -0.06)), rgb(120, 245, 255), 0.1, 0.8 * f, 0.05, 0.22, 10)
		end
		emettre("plasma", cf, if leger then 2 else 6 * f)
	end,
	explosion = function(c: Vector3, rayon: number)
		local sol = fixe(CFrame.lookAt(c, c + Vector3.yAxis))
		anneau(sol, CYAN, 1, rayon * 1.1, 0.5, 0.45, 20)
		anneau(fixe(CFrame.new(c)), BLANC, 1, rayon * 0.8, 0.3, 0.35, 16)
		emettre("plasma", CFrame.lookAt(c, c + Vector3.yAxis), 26, true)
	end,
	trainee = { "plasma" },
}

STYLES.Carbone = {
	couleurs = { rgb(255, 120, 20), rgb(255, 200, 120) },
	son = 0.99,
	tir = function(r: Repere, cf: CFrame, f: number, _: any)
		coeur(r, rgb(255, 235, 200), 0.22 * f, 0.06)
		jet(r, rgb(255, 150, 40), 1.5 * f, 0.14 * f, 0.08)
		-- jets de gaz par les évents du frein de bouche
		for _, cote in { -1, 1 } do
			jet(r, rgb(255, 120, 20), 0.75 * f, 0.1 * f, 0.09, CFrame.Angles(0, cote * math.rad(105), 0))
			emettre("gaz", cf * CFrame.Angles(0, cote * math.rad(100), 0), 2)
		end
		jet(r, rgb(255, 120, 20), 0.55 * f, 0.08 * f, 0.08, CFrame.Angles(math.rad(100), 0, 0))
		emettre("etincelles", cf, 7 * f)
		-- douille brûlante éjectée à droite
		eclats(cf * CFrame.new(0.25, 0, 1.9) * CFrame.Angles(math.rad(35), math.rad(-85), 0), { rgb(255, 150, 60) }, 1, 0.16, 9, 0.6, 0.15)
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		rayonDroit(a, b, rgb(255, 90, 10), 0.12 * f, if leger then 0.1 else 0.2, 0.45)
		rayonDroit(a, b, rgb(255, 230, 190), 0.04 * f, if leger then 0.08 else 0.12)
		projectile(a, b, rgb(255, 210, 140), 0.1 * f, 9, 1300)
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		coeur(fixe(cf), rgb(255, 210, 140), 0.35 * f, 0.1)
		emettre("etincelles", cf, if leger then 4 else 14 * f)
		if not leger then
			eclats(cf, { rgb(255, 120, 20), rgb(255, 200, 120) }, 7, 0.14, 13, 0.45, 0.9)
			emettre("gaz", cf, 2)
		end
	end,
	explosion = function(c: Vector3, rayon: number)
		local haut = CFrame.lookAt(c, c + Vector3.yAxis)
		emettre("etincelles", haut, 60, true)
		emettre("feu", haut, 18, true)
		emettre("fumee_noire", haut, 10, true)
		eclats(haut, { rgb(255, 120, 20), rgb(255, 220, 160), rgb(255, 70, 10) }, 26, 0.5, rayon * 3, 0.9, 1.1)
		anneau(fixe(haut), rgb(255, 150, 60), 1, rayon * 1.15, 0.35, 0.35, 20)
	end,
	trainee = { "etincelles", "gaz" },
}

STYLES.Neon = {
	couleurs = { MAGENTA, CYAN },
	son = 1.03,
	tir = function(r: Repere, _cf: CFrame, f: number, _: any)
		-- carré qui s'ouvre + pixels qui jaillissent par à-coups
		anneau(r, MAGENTA, 0.12 * f, 0.5 * f, 0.05 * f, 0.12, 4, 0.3 * f, math.pi / 2)
		anneau(r, CYAN, 0.08 * f, 0.36 * f, 0.04 * f, 0.15, 4, 0.8 * f, -math.pi / 2)
		for _ = 1, math.floor(7 * f) do
			local taille = hasard(0.05, 0.13) * f
			local but = Vector3.new(hasard(-0.6, 0.6), hasard(-0.6, 0.6), hasard(-1.5, 0)) * f
			ajouter("Bloc", PIXELS[math.random(1, #PIXELS)], hasard(0.1, 0.22), r, function(_: number, p: number): (CFrame, Vector3, number)
				local pas = math.floor(p * 5) / 5 -- mouvement saccadé
				return CFrame.new(but * sortie(pas + 0.15)), Vector3.one * taille, if pas > 0.75 then 0.6 else 0
			end)
		end
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		local cf = CFrame.lookAt(a, b)
		local ecart = 0.09 * f
		rayonDroit(a, b, BLANC, 0.045 * f, 0.1)
		rayonDroit(a + cf.RightVector * ecart, b + cf.RightVector * ecart, MAGENTA, 0.05 * f, 0.18, 0.1)
		rayonDroit(a - cf.RightVector * ecart, b - cf.RightVector * ecart, CYAN, 0.05 * f, 0.18, 0.1)
		if leger then
			return
		end
		local distance = (b - a).Magnitude
		for k = 1, math.min(8, math.floor(distance / 7)) do
			local d = distance * (k + hasard(-0.3, 0.3)) / 9
			local cote = Vector3.new(hasard(-0.35, 0.35), hasard(-0.35, 0.35), -d)
			local taille = hasard(0.08, 0.2) * f
			ajouter("Bloc", PIXELS[math.random(1, #PIXELS)], hasard(0.15, 0.32), fixe(cf), function(_: number, p: number): (CFrame, Vector3, number)
				local pas = math.floor(p * 4) / 4
				return CFrame.new(cote * Vector3.new(1 + pas, 1 + pas, 1)), Vector3.one * taille, if pas >= 0.75 then 0.5 else 0
			end)
		end
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		anneau(fixe(cf * CFrame.new(0, 0, -0.06)), MAGENTA, 0.1, 0.65 * f, 0.07, 0.2, 4, 0, math.pi / 2)
		eclats(cf, PIXELS, if leger then 2 else math.floor(7 * f), 0.15 * f, 11, 0.38, 0.9, { cube = true, gravite = 12 })
	end,
	explosion = function(c: Vector3, rayon: number)
		-- sphère de pixels qui s'ouvre par paliers
		for _ = 1, 44 do
			local d = Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1))
			d = if d.Magnitude > 0.05 then d.Unit else Vector3.yAxis
			local taille, portee = hasard(0.3, 1.1), rayon * hasard(0.6, 1.1)
			ajouter("Bloc", PIXELS[math.random(1, #PIXELS)], hasard(0.4, 0.7), fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
				local pas = math.floor(p * 7) / 7
				local position = d * portee * sortie(pas + 0.1)
				return CFrame.new(math.round(position.X), math.round(position.Y), math.round(position.Z)), Vector3.one * taille * (1 - pas * 0.6), pas ^ 2 * 0.8
			end)
		end
		for k = 0, 2 do
			anneau(fixe(CFrame.new(c) * CFrame.Angles(0, k * math.pi / 3, 0)), if k == 1 then CYAN else MAGENTA, 1, rayon, 0.3, 0.4, 4, 0, math.pi / 2)
		end
	end,
	trainee = { "plasma" },
}

STYLES.Or = {
	couleurs = { OR, OR_CLAIR },
	son = 1.01,
	tir = function(r: Repere, cf: CFrame, f: number, _: any)
		coeur(r, OR_CLAIR, 0.28 * f, 0.09)
		etoile(r, OR, 0.95 * f, 8, 0.15, 0.7, 0.06 * f)
		etoile(r, BLANC, 0.4 * f, 4, 0.1, -0.5, 0.05 * f)
		anneau(r, OR, 0.1 * f, 0.7 * f, 0.03 * f, 0.24, 14, 0.4 * f, 1)
		emettre("paillettes", cf, 7 * f)
		eclats(cf, { OR, OR_CLAIR, OR_FONCE }, math.floor(3 * f), 0.13 * f, 7, 0.55, 0.7, { gravite = 22, materiau = Enum.Material.Foil })
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		rayonDroit(a, b, OR, 0.09 * f, if leger then 0.12 else 0.26, 0.2)
		rayonDroit(a, b, BLANC, 0.035 * f, 0.12)
		if not leger then
			-- poussière d'or qui flotte le long du trajet
			local distance = (b - a).Magnitude
			local n = math.min(5, math.floor(distance / 10))
			for k = 1, n do
				emettre("paillettes", CFrame.lookAt(a:Lerp(b, k / (n + 1)), b), 2)
			end
		end
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		etoile(fixe(cf * CFrame.new(0, 0, -0.06)), OR, 0.7 * f, if leger then 4 else 8, 0.2, 0.5)
		emettre("paillettes", cf, if leger then 2 else 9 * f)
		if not leger then
			eclats(cf, { OR, OR_CLAIR, OR_FONCE }, math.floor(5 * f), 0.17, 13, 0.6, 0.8, { materiau = Enum.Material.Foil })
		end
	end,
	explosion = function(c: Vector3, rayon: number)
		local haut = CFrame.lookAt(c, c + Vector3.yAxis)
		for k = 0, 2 do
			anneau(fixe(haut * CFrame.Angles(k * 0.6, k * 0.9, 0)), if k == 1 then OR_CLAIR else OR, 1, rayon * (1.15 - k * 0.2), 0.3, 0.55, 18, 0, 1.2)
		end
		etoile(fixe(CFrame.new(c)), OR_CLAIR, rayon * 0.9, 10, 0.4, 0.8, 0.5)
		eclats(haut, { OR, OR_CLAIR, OR_FONCE }, 32, 0.45, rayon * 2.4, 1.3, 1, { materiau = Enum.Material.Foil, gravite = 38 })
		emettre("paillettes", haut, 60, true)
	end,
	trainee = { "paillettes" },
}

STYLES.Dragon = {
	couleurs = { rgb(255, 100, 15), rgb(255, 210, 90) },
	son = 0.97,
	tir = function(r: Repere, cf: CFrame, f: number, _: any)
		coeur(r, rgb(255, 225, 130), 0.3 * f, 0.1)
		jet(r, rgb(255, 110, 15), 1.9 * f, 0.22 * f, 0.13)
		-- langues de feu qui s'écartent, comme une gueule ouverte
		for k = 1, 4 do
			local angle = k * math.pi / 2 + math.pi / 4
			jet(r, rgb(255, 60, 5), 1.05 * f, 0.13 * f, 0.15, CFrame.Angles(0, 0, angle) * CFrame.Angles(0, math.rad(28), 0))
		end
		emettre("feu", cf, 8 * f)
		emettre("etincelles", cf, 3 * f)
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		rayonDroit(a, b, rgb(255, 70, 5), 0.12 * f, if leger then 0.12 else 0.24, 0.3)
		projectile(a, b, rgb(255, 235, 150), 0.12 * f, 7, 900)
		if leger then
			return
		end
		-- deux flammes qui s'enroulent autour de la balle
		local distance = (b - a).Magnitude
		local cf = CFrame.lookAt(a, b)
		local n = math.min(9, math.floor(distance / 5))
		for brin = 0, 1 do
			for k = 1, n do
				local d = distance * k / (n + 1)
				local angle = k * 1.3 + brin * math.pi
				local retard = d / 900
				ajouter("Boule", if brin == 0 then rgb(255, 130, 20) else rgb(255, 40, 5), 0.24 + retard, fixe(cf), function(t: number, _: number): (CFrame, Vector3, number)
					if t < retard then
						return CFrame.new(0, 0, -d), Vector3.zero, 1
					end
					local q = math.clamp((t - retard) / 0.24, 0, 1)
					return CFrame.Angles(0, 0, angle + q * 2.5) * CFrame.new((0.12 + 0.3 * q) * f, 0, -d), Vector3.one * 0.24 * f * (1 - q), q ^ 2
				end)
			end
		end
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		coeur(fixe(cf), rgb(255, 170, 50), 0.32 * f, 0.09)
		emettre("feu", cf, if leger then 2 else 7 * f)
		if leger then
			return
		end
		-- trois griffures brûlantes
		local tour = CFrame.Angles(0, 0, hasard(0, math.pi))
		for k = -1, 1 do
			ajouter("Bloc", rgb(255, 80, 10), 0.75, fixe(cf * CFrame.new(0, 0, -0.04) * tour), function(t: number, p: number): (CFrame, Vector3, number)
				local l = (1.15 - math.abs(k) * 0.25) * f * math.min(1, math.max(0, t - (k + 1) * 0.03) / 0.07)
				return CFrame.new(k * 0.24 * f, 0, 0) * CFrame.Angles(0, 0, 0.14), Vector3.new(0.08 * f * (1 - p * 0.6), l, 0.03), p ^ 3
			end)
		end
	end,
	explosion = function(c: Vector3, rayon: number)
		local haut = CFrame.lookAt(c, c + Vector3.yAxis)
		emettre("feu", haut, 50, true)
		emettre("etincelles", haut, 34, true)
		emettre("fumee_noire", haut, 10, true)
		-- colonne de feu en spirale
		for k = 1, 26 do
			local angle = k * 0.75
			ajouter("Boule", if k % 3 == 0 then rgb(255, 210, 90) else rgb(255, 80, 10), 0.75, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
				local h = (k / 26) * rayon * 1.5 * sortie(p)
				local ray = rayon * 0.32 * (0.4 + k / 26) * sortie(p)
				return CFrame.Angles(0, angle + p * 5, 0) * CFrame.new(ray, h, 0), Vector3.one * (1.7 - k * 0.03) * (1 - p), p ^ 2
			end)
		end
		anneau(fixe(haut), rgb(255, 100, 15), 1, rayon * 1.2, 0.6, 0.45, 20)
	end,
	trainee = { "feu", "etincelles" },
}

STYLES.Infernal = {
	couleurs = { SANG, BRAISE },
	son = 0.94,
	tir = function(r: Repere, cf: CFrame, f: number, cle: any)
		coeur(r, rgb(255, 90, 50), 0.26 * f, 0.09)
		jet(r, SANG, 1.4 * f, 0.13 * f, 0.1)
		-- le cercle rituel reste ouvert tant qu'on tire, et bat à chaque balle
		local c = cerclesDeTir[cle]
		if c and c.fin > os.clock() and c.repere() then
			prolonger(c, 0.34)
		else
			cerclesDeTir[cle] = cercleRituel(r, 0.7 * f, 0.34, SANG, 0.022 * f, -0.25)
		end
		emettre("feu_infernal", cf, 4 * f)
		emettre("fumee_noire", cf, 1.5 * f)
	end,
	balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
		local distance = (b - a).Magnitude
		if distance < 1 then
			return
		end
		rayonDroit(a, b, NOIR, 0.1 * f, 0.2, 0.25)
		-- éclair rouge brisé qui se tord autour du trajet
		local cf = CFrame.lookAt(a, b)
		local n = if leger then 3 else math.clamp(math.floor(distance / 8), 4, 9)
		for brin = 1, if leger then 1 else 2 do
			local precedent = a
			for k = 1, n do
				local ecart = if k == n then 0 else math.min(0.9, 0.2 + distance * 0.008) * f
				local point = (cf * CFrame.new(hasard(-ecart, ecart), hasard(-ecart, ecart), -distance * k / n)).Position
				rayonDroit(precedent, point, if brin == 1 then SANG else BRAISE, (if brin == 1 then 0.08 else 0.045) * f, hasard(0.12, 0.26))
				precedent = point
			end
		end
	end,
	impact = function(cf: CFrame, f: number, leger: boolean)
		coeur(fixe(cf), BRAISE, 0.24 * f, 0.09)
		emettre("feu_infernal", cf, if leger then 2 else 6 * f)
		if not leger then
			-- le sceau brûle sur le mur ; en rafale, les balles proches ravivent le même sceau
			for _, s in sceaux do
				if s.cercle.fin > os.clock() and (s.position - cf.Position).Magnitude < 1.6 then
					prolonger(s.cercle, 0.6)
					return
				end
			end
			numeroSceau = numeroSceau % 4 + 1
			sceaux[numeroSceau] = { position = cf.Position, cercle = cercleRituel(fixe(cf * CFrame.new(0, 0, -0.05)), 0.72 * f, 0.6, SANG, 0.024 * f) }
		end
	end,
	explosion = function(c: Vector3, rayon: number)
		local haut = CFrame.lookAt(c, c + Vector3.yAxis)
		cercleRituel(fixe(haut), rayon * 0.95, 1.3, SANG, 0.26)
		emettre("feu_infernal", haut, 50, true)
		emettre("fumee_noire", haut, 22, true)
		-- cinq piliers de feu aux pointes de l'étoile
		for k = 0, 4 do
			local pied = (haut * CFrame.Angles(0, 0, math.rad(-90 + 72 * k)) * CFrame.new(rayon * 0.74, 0, 0)).Position - c
			for couche = 1, 2 do
				ajouter("Bloc", if couche == 1 then SANG else rgb(255, 170, 90), 0.85, fixe(haut), function(t: number, p: number): (CFrame, Vector3, number)
					local h = rayon * 0.95 * sortie(math.clamp((t - k * 0.04) / 0.25, 0, 1))
					local e = (if couche == 1 then 0.8 else 0.3) * (1 - p)
					-- plantés sur les pointes de l'étoile, ils tournent avec elle
					return CFrame.Angles(0, 0, math.rad(-90 + 72 * k) - 2.6 * t) * CFrame.new(rayon * 0.95 * 0.78, 0, -h / 2), Vector3.new(e, e, h), (if couche == 1 then 0.25 else 0) + p ^ 2
				end)
			end
			emettre("feu_infernal", CFrame.lookAt(c + pied, c + pied + Vector3.yAxis), 6, true)
		end
	end,
	trainee = { "feu_infernal", "fumee_noire" },
}

-- Les effets quand la nouvelle munition apparaît puis s'enclenche. Le repère regarde vers le haut (-Z = haut).
local RECHARGES: { [string]: (r: Repere, cf: CFrame, etape: string) -> () } = {
	Standard = function(r: Repere, cf: CFrame, etape: string)
		if etape == "insertion" then
			anneau(r, CYAN, 0.1, 0.42, 0.025, 0.25, 14)
			emettre("plasma", cf, 8)
		end
	end,
	Carbone = function(_r: Repere, cf: CFrame, etape: string)
		if etape == "insertion" then
			for _, cote in { -1, 1 } do
				emettre("gaz", cf * CFrame.Angles(0, cote * math.rad(80), 0), 4)
			end
			emettre("etincelles", cf, 7)
		end
	end,
	Neon = function(r: Repere, _cf: CFrame, etape: string)
		-- les pixels se rassemblent pour former la munition, puis volent en éclats
		local arrive = etape == "apparition"
		for _ = 1, 14 do
			local depart = Vector3.new(hasard(-0.6, 0.6), hasard(-0.6, 0.6), hasard(-0.5, 0.5))
			local taille = hasard(0.03, 0.08)
			ajouter("Bloc", PIXELS[math.random(1, #PIXELS)], hasard(0.18, 0.34), r, function(_: number, p: number): (CFrame, Vector3, number)
				local pas = math.floor(p * 6) / 6
				return CFrame.new(depart * (if arrive then 1 - pas else pas)), Vector3.one * taille, if arrive then 0 else pas * 0.8
			end)
		end
	end,
	Or = function(r: Repere, cf: CFrame, etape: string)
		emettre("paillettes", cf, if etape == "insertion" then 14 else 5)
		if etape == "insertion" then
			etoile(r, OR, 0.5, 8, 0.22, 0.8, 0.03)
		end
	end,
	Dragon = function(r: Repere, cf: CFrame, etape: string)
		emettre("feu", cf, if etape == "insertion" then 7 else 4)
		if etape == "insertion" then
			coeur(r, rgb(255, 170, 50), 0.3, 0.12, 0.3)
			emettre("etincelles", cf, 6)
		end
	end,
	Infernal = function(r: Repere, cf: CFrame, etape: string)
		if etape == "apparition" then
			-- la munition sort d'un cercle rituel
			cercleRituel(r, 0.42, 0.55, SANG, 0.016, 0.3)
			emettre("fumee_noire", cf, 2)
		else
			emettre("feu_infernal", cf, 8)
			anneau(r, SANG, 0.1, 0.45, 0.03, 0.25, 14)
		end
	end,
}

local outilsDessin = {
	ajouter = ajouter, fixe = fixe, sortie = sortie, hasard = hasard, emettre = emettre,
	coeur = coeur, etoile = etoile, anneau = anneau, jet = jet, eclats = eclats,
	rayonDroit = rayonDroit, projectile = projectile,
}
local PLUS = StylesPlus.creer(outilsDessin)
for id, s in StylesCollection.creer(outilsDessin) do
	PLUS[id] = s
end
for id, s in PLUS do
	STYLES[id] = s
	RECHARGES[id] = s.recharge
end

-- Les outils de dessin, pour les autres effets (éliminations, coffres…)
EffetsSkins.outils = {
	ajouter = ajouter, fixe = fixe, sortie = sortie, hasard = hasard, emettre = emettre,
	coeur = coeur, etoile = etoile, anneau = anneau, jet = jet, eclats = eclats,
	rayonDroit = rayonDroit, projectile = projectile, flash = flash,
	cercleRituel = cercleRituel, creerEmetteur = creerEmetteur,
}

local function style(skin: string?): Style
	return STYLES[skin or "Standard"] or STYLES.Standard
end

--------------------------------------------------------------------------------
-- Ce que les autres scripts utilisent
--------------------------------------------------------------------------------

-- Grosseur des effets selon l'arme
local FORCES: { [string]: number } = { Pulsar = 0.8, Eventail = 1.35, Comete = 1.7, Aiguille = 1.5 }

function EffetsSkins.force(nomArme: string): number
	return FORCES[nomArme] or 1
end

-- L'éclair au bout du canon. `repere` suit l'arme ; `cle` identifie le tireur ; `echelle` réduit l'effet (en visant).
function EffetsSkins.tir(skin: string?, nomArme: string, repere: Repere, cle: any, echelle: number?)
	local cf = repere()
	if not cf or tropLoin(cf.Position) then
		return
	end
	local s = style(skin)
	local f = EffetsSkins.force(nomArme) * (echelle or 1)
	s.tir(repere, cf, f, cle)
	if niveau < 2 or cle == "moi" then
		flash(cf.Position, s.couleurs[1], 9 + 5 * f, 3 + 2 * f)
	end
end

-- Le trajet d'une balle. `leger` : version simple (fusil à pompe, tirs lointains).
function EffetsSkins.balle(skin: string?, nomArme: string, depart: Vector3, fin: Vector3, leger: boolean?)
	style(skin).balle(depart, fin, EffetsSkins.force(nomArme), leger == true or (tropLoin(depart) and tropLoin(fin)))
end

function EffetsSkins.impact(skin: string?, nomArme: string, position: Vector3, normale: Vector3, leger: boolean?)
	if tropLoin(position) then
		return
	end
	local n = if normale.Magnitude > 0.1 then normale.Unit else Vector3.yAxis
	local haut = if math.abs(n.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	Traces.poser(position, n)
	style(skin).impact(CFrame.lookAt(position + n * 0.04, position + n, haut), EffetsSkins.force(nomArme), leger == true)
end

function EffetsSkins.explosion(skin: string?, centre: Vector3, rayon: number)
	local s = style(skin)
	-- une boule de lumière très brève, puis un voile transparent : on voit bien la figure du skin
	coeur(fixe(CFrame.new(centre)), BLANC, rayon * 0.5, 0.1)
	coeur(fixe(CFrame.new(centre)), s.couleurs[2], rayon * 1.0, 0.18, 0.35)
	coeur(fixe(CFrame.new(centre)), s.couleurs[1], rayon * 1.7, 0.3, 0.72)
	s.explosion(centre, rayon)
	Traces.bruler(centre, rayon * 0.42)
	flash(centre, s.couleurs[1], rayon * 2.6, 7)
end

-- L'élimination sans cosmétique : un grand impact aux couleurs du skin
function EffetsSkins.eliminer(skin: string?, centre: Vector3)
	local s = style(skin)
	local haut = CFrame.lookAt(centre, centre + Vector3.yAxis, Vector3.xAxis)
	coeur(fixe(CFrame.new(centre)), s.couleurs[2], 3.2, 0.16, 0.2)
	anneau(fixe(haut), s.couleurs[1], 0.8, 5, 0.16, 0.4, 20)
	s.impact(haut, 2.6, false)
	eclats(haut, s.couleurs, 14, 0.28, 17, 0.8, 1.3)
	flash(centre, s.couleurs[1], 20, 6)
end

-- Habille une roquette en vol : particules et couleurs du skin.
function EffetsSkins.roquette(skin: string?, corps: BasePart)
	local s = style(skin)
	for _, nom in s.trainee do
		local e = creerEmetteur(nom, 1.4)
		e.EmissionDirection = Enum.NormalId.Back
		e.Rate = 55
		e.Enabled = true
		e.Parent = corps
	end
	local modele = corps.Parent
	if modele then
		for _, d in modele:GetDescendants() do
			if d:IsA("Trail") then
				d.Color = ColorSequence.new(s.couleurs[2], s.couleurs[1])
			elseif d:IsA("PointLight") then
				d.Color = s.couleurs[1]
			elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
				d.Color = s.couleurs[1]
			end
		end
	end
end

function EffetsSkins.recharge(skin: string?, repere: Repere, etape: string)
	local cf = repere()
	if cf then
		(RECHARGES[skin or "Standard"] or RECHARGES.Standard)(repere, cf, etape)
	end
end

-- Les deux couleurs principales d'un skin
function EffetsSkins.couleurs(skin: string?): (Color3, Color3)
	local c = style(skin).couleurs
	return c[1], c[2]
end

function EffetsSkins.hauteurSon(skin: string?): number
	return style(skin).son
end

-- Le mouvement de l'arme après un tir (en plus du recul), propre à chaque skin.
-- t = temps depuis le tir, f = grosseur de l'arme, cote = -1 ou 1 (change à chaque tir)
function EffetsSkins.mouvement(skin: string?, t: number, f: number, cote: number): CFrame
	if t < 0 or t > 1.2 then
		return CFrame.identity
	end
	local plus = if skin then PLUS[skin] else nil
	if plus then
		return plus.mouvement(t, f, cote)
	end
	if skin == "Carbone" then
		-- piston sec : deux coups amortis
		local x = math.exp(-13 * t) * math.cos(t * 55)
		return CFrame.new(0, 0, 0.075 * f * x) * CFrame.Angles(0.02 * f * x, 0, 0.03 * cote * f * math.exp(-10 * t))
	elseif skin == "Neon" then
		-- bug d'affichage : l'arme saute de place pendant un instant
		if t < 0.1 then
			local pas = math.floor(t * 50)
			local a, b = math.sin(pas * 12.9 + cote * 3), math.sin(pas * 78.2 + cote)
			return CFrame.new(0.028 * f * a, 0.022 * f * b, 0) * CFrame.Angles(0, 0, 0.045 * f * b)
		end
		return CFrame.identity
	elseif skin == "Or" then
		-- arc ample et élégant
		local x = math.sin(math.min(1, t / 0.5) * math.pi) * math.exp(-2.2 * t)
		return CFrame.new(0, 0.02 * f * x, 0) * CFrame.Angles(0.05 * f * x, 0, 0.13 * f * cote * x)
	elseif skin == "Dragon" then
		-- la bête se cabre puis ondule en retombant
		local x = math.exp(-6 * t)
		return CFrame.new(0, 0.035 * f * x * math.sin(t * 20), 0.05 * f * x) * CFrame.Angles(0.075 * f * x * math.cos(t * 11), 0.02 * cote * f * x * math.sin(t * 16), 0)
	elseif skin == "Infernal" then
		-- l'arme tremble, comme possédée
		local x = math.exp(-7 * t)
		return CFrame.new(0.012 * f * x * math.sin(t * 95), 0.03 * f * x, 0.012 * f * x * math.sin(t * 120)) * CFrame.Angles(0, 0.012 * f * x * math.sin(t * 88), 0.075 * f * cote * x)
	end
	local x = math.exp(-15 * t)
	return CFrame.new(0, 0, 0.03 * f * x) * CFrame.Angles(0, 0, 0.018 * cote * f * x)
end

-- La couleur des lumières de l'arme : elles vivent au repos et s'embrasent au tir.
function EffetsSkins.lumieres(skin: string?, neon: Color3, maintenant: number, depuisTir: number): Color3
	local eclat = math.exp(-9 * math.max(0, depuisTir))
	local plus = if skin then PLUS[skin] else nil
	if plus then
		return plus.lumieres(neon, maintenant, eclat)
	end
	if skin == "Neon" then
		local onde = math.sin(maintenant * 2.2) * 0.5 + 0.5
		return neon:Lerp(CYAN, onde * 0.7):Lerp(BLANC, eclat * 0.85)
	elseif skin == "Infernal" then
		-- battement de cœur
		local b = maintenant % 1.3
		local coup = math.exp(-((b - 0.12) / 0.07) ^ 2) + 0.7 * math.exp(-((b - 0.38) / 0.07) ^ 2)
		return neon:Lerp(rgb(70, 0, 0), 0.5 * (1 - math.min(1, coup))):Lerp(rgb(255, 190, 120), eclat)
	elseif skin == "Dragon" then
		local souffle = math.noise(maintenant * 2.5, 3.7) * 0.5 + 0.5
		return neon:Lerp(rgb(255, 170, 40), souffle * 0.6):Lerp(rgb(255, 245, 190), eclat)
	elseif skin == "Or" then
		return neon:Lerp(OR_CLAIR, (math.sin(maintenant * 1.8) * 0.5 + 0.5) * 0.5):Lerp(BLANC, eclat)
	elseif skin == "Carbone" then
		-- le métal chauffe puis refroidit lentement
		return neon:Lerp(rgb(255, 235, 200), math.exp(-3 * math.max(0, depuisTir)) * 0.8)
	end
	return neon:Lerp(BLANC, eclat * 0.8)
end

return EffetsSkins
