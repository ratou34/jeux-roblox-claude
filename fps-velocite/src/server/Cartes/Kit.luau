--!strict
-- 🧱 BOÎTE À OUTILS POUR CONSTRUIRE UNE CARTE
-- Chaque carte (Toits, Forge, Orbite, Temple…) est un script qui pose des formes avec ces outils.
--   K:bloc / coin / cylindre / boule   formes solides (on marche dessus, on court sur les murs)
--   K:decor(...)                        les mêmes, mais sans collision (détails, enseignes, lointain)
--   K:trampoline / grappin / soin / apparition   les éléments de jeu
--   K:autour(n, f)                      répète une construction n fois autour du centre

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Decors = require(script.Parent.Parent.Decors)

local Kit = {}
Kit.__index = Kit

export type Style = { couleur: Color3, materiau: Enum.Material, transparence: number?, reflet: number? }
-- Un module de l'arène (Mur, Caisse…) habillé par un modèle 3D ; garder = on voit aussi la forme simple
export type Habit = { modele: string, cf: CFrame?, ech: Vector3?, garder: boolean?, A: Color3?, B: Color3?, C: Color3? }
export type Options = Decors.Options
export type Infos = { apparitions: { CFrame }, soins: { Model } }
export type Kit = typeof(setmetatable(
	{} :: {
		dossier: Instance,
		infos: Infos,
		accent: Color3,
		solide: boolean,
		repere: CFrame,
		nbParts: number,
		fantome: boolean, -- les formes simples deviennent invisibles (un modèle 3D est posé dessus)
		gravite: number, -- pour régler les trampolines
		couleurs: Decors.Options, -- couleurs par défaut des néons des modèles 3D
		habits: { [string]: Habit },
	},
	Kit
))

function Kit.nouveau(dossier: Instance, accent: Color3): Kit
	return setmetatable({
		dossier = dossier,
		infos = { apparitions = {}, soins = {} } :: Infos,
		accent = accent,
		solide = true,
		repere = CFrame.identity,
		nbParts = 0,
		fantome = false,
		gravite = workspace.Gravity,
		couleurs = { A = accent, B = accent } :: Decors.Options,
		habits = {
			Trampoline = { modele = "Trampoline" },
			PointGrappin = { modele = "PointGrappin" },
			Soin = { modele = "Soin" },
			SoinSocle = { modele = "SoinSocle" },
			Apparition = { modele = "Apparition" },
		} :: { [string]: Habit },
	}, Kit)
end

function Kit.style(r: number, v: number, b: number, materiau: Enum.Material, transparence: number?, reflet: number?): Style
	return { couleur = Color3.fromRGB(r, v, b), materiau = materiau, transparence = transparence, reflet = reflet }
end

local function finir(self: Kit, p: BasePart, taille: Vector3, cf: CFrame, s: Style): BasePart
	p.Size = taille
	p.CFrame = self.repere * cf
	p.Color = s.couleur
	p.Material = s.materiau
	p.Transparency = s.transparence or 0
	p.Reflectance = s.reflet or 0
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.CanCollide = self.solide
	p.CanQuery = self.solide
	-- les petites choses et les néons ne font pas d'ombre (c'est cher et ça ne se voit pas)
	p.CastShadow = s.materiau ~= Enum.Material.Neon and (s.transparence or 0) < 0.5 and taille.Magnitude > 5
	if self.fantome then
		if not self.solide then
			return p -- simple détail : le modèle 3D le remplace
		end
		p.Transparency = 1
		p.CastShadow = false
	end
	p.Parent = self.dossier
	self.nbParts += 1
	return p
end

--------------------------------------------------------------------------------
-- Les modèles 3D (blender/generer_decors.py)
--------------------------------------------------------------------------------

-- Pose un modèle 3D, sans collision. Renvoie false s'il n'a pas été importé.
function Kit.modele(self: Kit, nom: string, cf: CFrame, options: Decors.Options?): boolean
	if not Decors.disponible(nom) then
		return false
	end
	local o: Decors.Options = options or {}
	local d = self.couleurs
	Decors.poser(nom, self.repere * cf, {
		ech = o.ech,
		ombre = o.ombre,
		A = o.A or d.A,
		B = o.B or d.B,
		C = o.C or d.C,
		V = o.V or d.V,
	}, self.dossier)
	return true
end

-- Habille ce que f() construit : si le modèle 3D est là, les formes simples ne servent plus qu'aux
-- collisions (invisibles) ; sinon ce sont elles qu'on voit.
function Kit.habiller(self: Kit, nom: string, cf: CFrame, options: Decors.Options?, f: () -> ()): boolean
	local ok = self:modele(nom, cf, options)
	self:cacher(ok, f)
	return ok
end

-- Construit f() en invisible (seulement les collisions) si `cache` est vrai.
function Kit.cacher(self: Kit, cache: boolean, f: () -> ())
	local avant = self.fantome
	self.fantome = cache or avant
	f()
	self.fantome = avant
end

-- Répète un modèle le long de l'axe Z sur une longueur donnée (`pas` : la longueur voulue d'un morceau).
function Kit.repeter(self: Kit, nom: string, cf: CFrame, long: number, pas: number, naturel: number, options: Decors.Options?): boolean
	if not Decors.disponible(nom) then
		return false
	end
	local n = math.max(1, math.round(long / pas))
	local l = long / n
	local d: Decors.Options = options or {}
	local ech = d.ech or Vector3.one
	for i = 0, n - 1 do
		self:modele(nom, cf * CFrame.new(0, 0, (i + 0.5) * l - long / 2), { ech = Vector3.new(ech.X, ech.Y, l / naturel), A = d.A, B = d.B, C = d.C, ombre = d.ombre })
	end
	return true
end

-- Habille les quatre côtés d'un bloc (cf : centre du dessous) avec des façades.
function Kit.murer(self: Kit, noms: { string }, cf: CFrame, large: number, haut: number, long: number, cote: Vector2, options: Decors.Options?): boolean
	local ok = false
	for i = 0, 3 do
		local l, d = if i % 2 == 0 then large else long, (if i % 2 == 0 then long else large) / 2
		ok = self:tapisser(noms, cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, d), l, haut, cote, options)
	end
	return ok
end

-- Répète un modèle pour couvrir un rectangle (l'origine du modèle est au milieu, en bas ; il regarde +Z).
-- `cote` : la taille voulue pour chaque copie ; elles sont un peu étirées pour tomber juste.
function Kit.tapisser(self: Kit, noms: { string }, cf: CFrame, large: number, haut: number, cote: Vector2, options: Decors.Options?): boolean
	if not Decors.disponible(noms[1]) then
		return false
	end
	local nx = math.max(1, math.round(large / cote.X))
	local ny = math.max(1, math.round(haut / cote.Y))
	local lx, ly = large / nx, haut / ny
	local d: Decors.Options = options or {}
	local ech = d.ech or Vector3.one
	local o: Decors.Options = { A = d.A, B = d.B, C = d.C, V = d.V, ombre = d.ombre }
	local naturel = Decors.taille(noms[1])
	o.ech = Vector3.new(lx / naturel.X, ly / naturel.Y, ech.Z)
	for j = 0, ny - 1 do
		for i = 0, nx - 1 do
			self:modele(noms[(i * 2 + j * 3) % #noms + 1], cf * CFrame.new((i + 0.5) * lx - large / 2, j * ly, 0), o)
		end
	end
	return true
end

-- Couvre un sol de dalles 3D (cf = centre du dessus). `cote` : taille d'une dalle ; `rayon` : sol rond ;
-- `sur` : une dalle sur combien (pour des détails posés çà et là).
function Kit.carreler(self: Kit, nom: string, cf: CFrame, large: number, long: number, cote: number?, rayon: number?, sur: number?): boolean
	if not Decors.disponible(nom) then
		return false
	end
	local c = cote or 32
	local nx, nz = math.max(1, math.round(large / c)), math.max(1, math.round(long / c))
	local lx, lz = large / nx, long / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local x, z = (i + 0.5) * lx - large / 2, (j + 0.5) * lz - long / 2
			if rayon and math.sqrt((math.abs(x) + lx / 2) ^ 2 + (math.abs(z) + lz / 2) ^ 2) > rayon then
				continue
			end
			if sur and (i * 7 + j * 3) % sur ~= 0 then
				continue
			end
			-- chaque dalle est tournée d'un quart de tour différent : le motif ne se répète pas
			local quart = (i * 5 + j * 7 + i * j) % 4
			local ech = if quart % 2 == 0 then Vector3.new(lx / 32, 1, lz / 32) else Vector3.new(lz / 32, 1, lx / 32)
			self:modele(nom, cf * CFrame.new(x, 0, z) * CFrame.Angles(0, quart * math.pi / 2, 0), { ech = ech, ombre = false })
		end
	end
	return true
end

function Kit.bloc(self: Kit, taille: Vector3, cf: CFrame, s: Style): BasePart
	return finir(self, Instance.new("Part"), taille, cf, s)
end

-- La pente monte vers +Z (le dos vertical est du côté +Z).
function Kit.coin(self: Kit, taille: Vector3, cf: CFrame, s: Style): BasePart
	return finir(self, Instance.new("WedgePart"), taille, cf, s)
end

-- Cylindre debout : rayon, hauteur, position du centre
function Kit.cylindre(self: Kit, rayon: number, hauteur: number, cf: CFrame, s: Style): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	return finir(self, p, Vector3.new(hauteur, rayon * 2, rayon * 2), cf * CFrame.Angles(0, 0, math.pi / 2), s)
end

function Kit.boule(self: Kit, rayon: number, cf: CFrame, s: Style): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	return finir(self, p, Vector3.one * rayon * 2, cf, s)
end

-- Tout ce qui est posé dans f() est du décor : aucune collision, les balles passent à travers.
function Kit.decor(self: Kit, f: () -> ())
	local avant = self.solide
	self.solide = false
	f()
	self.solide = avant
end

-- Tout ce qui est posé dans f() est placé dans le repère cf.
function Kit.dans(self: Kit, cf: CFrame, f: () -> ())
	local avant = self.repere
	self.repere = avant * cf
	f()
	self.repere = avant
end

function Kit.autour(self: Kit, n: number, f: (i: number) -> (), decalage: number?)
	for i = 0, n - 1 do
		self:dans(CFrame.Angles(0, (i / n) * 2 * math.pi + (decalage or 0), 0), function()
			f(i)
		end)
	end
end

-- Barre entre deux points (câbles, tuyaux, poutres)
function Kit.barre(self: Kit, a: Vector3, b: Vector3, epaisseur: number, s: Style): BasePart
	return self:bloc(Vector3.new(epaisseur, epaisseur, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), s)
end

-- Câble qui pend entre deux points (décor)
function Kit.cable(self: Kit, a: Vector3, b: Vector3, creux: number, epaisseur: number, s: Style)
	self:decor(function()
		local n = 7
		local avant = a
		for i = 1, n do
			local t = i / n
			local p = a:Lerp(b, t) - Vector3.new(0, creux * 4 * t * (1 - t), 0)
			self:barre(avant, p, epaisseur, s)
			avant = p
		end
	end)
end

-- Anneau posé à plat, fait de segments
function Kit.anneau(self: Kit, rayon: number, epaisseur: number, hauteur: number, cf: CFrame, s: Style, segments: number?)
	local n = segments or 24
	self:dans(cf, function()
		for i = 0, n - 1 do
			local a = (i / n) * 2 * math.pi
			self:bloc(
				Vector3.new(epaisseur, hauteur, 2 * rayon * math.tan(math.pi / n) * 1.03),
				CFrame.Angles(0, a, 0) * CFrame.new(rayon, 0, 0),
				s
			)
		end
	end)
end

function Kit.lumiere(self: Kit, position: Vector3, couleur: Color3, portee: number, force: number, ombres: boolean?): PointLight
	local support = Instance.new("Part")
	support.Name = "Lumiere"
	support.Size = Vector3.one * 0.2
	support.Transparency = 1
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.CFrame = self.repere * CFrame.new(position)
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l.Shadows = ombres == true
	l.Parent = support
	support.Parent = self.dossier
	return l
end

function Kit.projecteur(self: Kit, position: Vector3, vers: Vector3, couleur: Color3, portee: number, force: number, angle: number, ombres: boolean?)
	local support = Instance.new("Part")
	support.Name = "Projecteur"
	support.Size = Vector3.one * 0.2
	support.Transparency = 1
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.CFrame = self.repere * CFrame.lookAt(position, vers)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l.Angle = angle
	l.Shadows = ombres == true
	l.Parent = support
	support.Parent = self.dossier
end

-- Particules accrochées à une zone invisible (braises, neige, vapeur…)
function Kit.particules(self: Kit, taille: Vector3, cf: CFrame, reglages: { [string]: any })
	local zone = Instance.new("Part")
	zone.Name = "Particules"
	zone.Size = taille
	zone.CFrame = self.repere * cf
	zone.Transparency = 1
	zone.Anchored = true
	zone.CanCollide = false
	zone.CanQuery = false
	zone.CanTouch = false
	local e = Instance.new("ParticleEmitter")
	for cle, valeur in reglages do
		(e :: any)[cle] = valeur
	end
	e.Parent = zone
	zone.Parent = self.dossier
end

-- Décor animé par l'écran de chaque joueur (voir client/Decor) :
--   "Tourne" (Vitesse), "Flotte" (Hauteur, Vitesse), "Clignote" (Periode), "Defile" (Vers, Duree)
function Kit.animer(_self: Kit, objet: Instance, genre: string, attributs: { [string]: any }?)
	if attributs then
		for cle, valeur in attributs do
			objet:SetAttribute(cle, valeur)
		end
	end
	CollectionService:AddTag(objet, "Decor_" .. genre)
end

-- Regroupe ce que f() construit dans un modèle (pour l'animer d'un bloc)
function Kit.groupe(self: Kit, nom: string, pivot: CFrame, f: () -> ()): Model
	local modele = Instance.new("Model")
	modele.Name = nom
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.one * 0.2
	racine.Transparency = 1
	racine.Anchored = true
	racine.CanCollide = false
	racine.CanQuery = false
	racine.CanTouch = false
	racine.CFrame = self.repere * pivot
	racine.Parent = modele
	modele.PrimaryPart = racine
	local avant = self.dossier
	modele.Parent = avant
	self.dossier = modele
	f()
	self.dossier = avant
	return modele
end

--------------------------------------------------------------------------------
-- Éléments de jeu (les modèles Blender, aux couleurs de la carte)
--------------------------------------------------------------------------------

local function teinter(modele: Model, couleur: Color3)
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			d.Color = couleur
		elseif d:IsA("Light") then
			d.Color = couleur
		end
	end
end

function Kit.module(self: Kit, nom: string, cf: CFrame, teinte: Color3?): Model
	local modele = Assembleur.construire(nom, { ancre = true })
	modele:PivotTo(self.repere * cf)
	if teinte then
		teinter(modele, teinte)
	end
	local habit = self.habits[nom]
	if habit and Decors.disponible(habit.modele) then
		local neon: Color3? = teinte
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Racine" then
				if not neon and d.Material == Enum.Material.Neon then
					neon = d.Color
				end
				if d.CanCollide or habit.garder then
					if not habit.garder then
						d.Transparency = 1
						d.CastShadow = false
					end
				else
					d:Destroy()
				end
			end
		end
		local c = self.couleurs
		Decors.poser(habit.modele, self.repere * cf * (habit.cf or CFrame.identity), {
			ech = habit.ech,
			A = habit.A or neon or c.A,
			B = habit.B or c.B,
			C = habit.C or c.C,
		}, modele)
	end
	modele.Parent = self.dossier
	return modele
end

-- `vers` : direction de la poussée (nil = tout droit vers le haut)
function Kit.trampoline(self: Kit, position: Vector3, saut: number, vers: Vector3?, poussee: number?)
	local cf = if vers then CFrame.lookAt(position, position + vers) else CFrame.new(position)
	local m = self:module("Trampoline", cf, self.accent)
	m:SetAttribute("Saut", saut)
	m:SetAttribute("Poussee", poussee or 0)
	CollectionService:AddTag(m, "Trampoline")
end

-- Donne son rôle à un module posé à la main (carte d'origine)
function Kit.marquer(self: Kit, m: Model, role: string)
	if role == "Soin" then
		m:SetAttribute("Disponible", true)
		table.insert(self.infos.soins, m)
	end
	CollectionService:AddTag(m, role)
end

function Kit.grappin(self: Kit, position: Vector3)
	local m = self:module("PointGrappin", CFrame.new(position))
	CollectionService:AddTag(m, "PointGrappin")
end

function Kit.soin(self: Kit, position: Vector3)
	self:module("SoinSocle", CFrame.new(position))
	local m = self:module("Soin", CFrame.new(position + Vector3.new(0, 2.6, 0)))
	self:marquer(m, "Soin")
end

-- Les bords de la carte : des murs invisibles, très hauts. Impossible de tomber dehors, et le grappin
-- comme les balles ne les « voient » pas. (demi = demi-largeur ; rond = carte circulaire)
function Kit.limites(self: Kit, demi: number, bas: number, haut: number, rond: boolean?)
	local n = if rond then 24 else 4
	for i = 0, n - 1 do
		local large = 2 * demi * math.tan(math.pi / n) + 12
		local mur = self:bloc(Vector3.new(8, haut - bas, large), CFrame.Angles(0, i / n * 2 * math.pi, 0) * CFrame.new(demi + 4, (haut + bas) / 2, 0), Kit.style(0, 0, 0, Enum.Material.SmoothPlastic, 1))
		mur.Name = "Limite"
		mur.CanQuery = false
		CollectionService:AddTag(mur, "Limite") -- (le grappin du téléphone n'envoie jamais derrière)
	end
end

-- Trampoline au pied d'un mur, réglé pour déposer le joueur `hauteur` studs plus haut
-- (`vers` : direction du mur, `recul` : distance entre le trampoline et le mur).
function Kit.remonter(self: Kit, position: Vector3, vers: Vector3, hauteur: number, recul: number?)
	local g = self.gravite
	local saut = math.sqrt(2 * g * (hauteur + 14))
	local montee = (saut - math.sqrt(2 * g * 14)) / g
	self:trampoline(position, saut, vers, math.clamp(((recul or 11) - 2) / montee, 8, 60))
end

function Kit.apparition(self: Kit, position: Vector3)
	self:module("Apparition", CFrame.new(position), self.accent)
	local p = (self.repere * CFrame.new(position)).Position + Vector3.new(0, 3.5, 0)
	local centre = Vector3.new(0, p.Y, 0)
	table.insert(self.infos.apparitions, if (p - centre).Magnitude > 1 then CFrame.lookAt(p, centre) else CFrame.new(p))
end

return Kit
