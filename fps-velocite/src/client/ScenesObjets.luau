--!strict
-- 🎬 LES IMAGES DES COSMÉTIQUES : une petite scène 3D pour chaque élimination, traînée et corde.
-- Le personnage subit l'effet, court devant sa traînée, ou la corde se tend vers son crochet.
-- Seulement des blocs, boules et cylindres (une vignette Roblox ne montre ni particules ni faisceaux).

local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)
local Papillon = require(script.Parent.Papillon)

local ScenesObjets = {}

local rgb = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local BLOC, BOULE, TUBE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local LISSE, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local BLANC = Color3.new(1, 1, 1)
local METAL = rgb(62, 68, 80)

local modele: Model -- la scène en cours de fabrication
local alea = Random.new(1)
local versCamera = 1 -- de quel côté est la caméra (Z)

local function P(forme: Enum.PartType, taille: Vector3, cf: CFrame, couleur: Color3, neon: boolean?, voile: number?): Part
	local p = Instance.new("Part")
	p.Shape = forme
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = if neon then NEON else LISSE
	p.Transparency = voile or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = modele
	return p
end

local function hasard(a: number, b: number): number
	return alea:NextNumber(a, b)
end

-- une barre d'un point à un autre
local function barre(a: Vector3, b: Vector3, e: number, couleur: Color3, neon: boolean?, voile: number?, largeur: number?)
	local d = b - a
	if d.Magnitude < 0.01 then
		return
	end
	local haut = if math.abs(d.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	P(BLOC, V(largeur or e, e, d.Magnitude), CFrame.lookAt((a + b) / 2, b, haut), couleur, neon, voile)
end

-- une ligne qui passe par tous les points
local function ligne(points: { Vector3 }, e: number, couleur: Color3, neon: boolean?, voile: number?)
	for i = 2, #points do
		barre(points[i - 1], points[i], e, couleur, neon, voile)
	end
end

-- un anneau couché dans le plan XZ du repère
local function anneau(cf: CFrame, rayon: number, e: number, couleur: Color3, n: number, neon: boolean?, voile: number?)
	local cote = 2 * (rayon + e / 2) * math.tan(math.pi / n)
	for k = 1, n do
		P(BLOC, V(cote, e, e), cf * A(0, k / n * 2 * math.pi, 0) * CF(0, 0, rayon), couleur, neon, voile)
	end
end

-- une flamme : des boules de plus en plus petites, qui penchent, avec un cœur clair devant
local function flamme(cf: CFrame, h: number, c: Color3, c2: Color3)
	for k = 0, 4 do
		local q = k / 4
		local s = h * (0.46 - q * 0.36)
		P(BOULE, V(s, s, s), cf * CF(math.sin(q * 2.6) * h * 0.07, h * (0.18 + q * 0.62), 0), c, true)
	end
	for k = 0, 2 do
		local s = h * (0.27 - k * 0.08)
		P(BOULE, V(s, s, s), cf * CF(math.sin(k * 0.7) * h * 0.04, h * (0.14 + k * 0.15), 0) * CF((cf:VectorToObjectSpace(V(0, 0, 1)) * h * 0.13 * versCamera)), c2, true)
	end
end

-- une étoile à quatre branches, dans le plan XY
local function etoile(cf: CFrame, r: number, couleur: Color3)
	for k = 0, 1 do
		local tour = A(0, 0, k * math.pi / 2)
		P(BLOC, V(r * 0.16, r * 2, r * 0.16), cf * tour, couleur, true)
		P(BLOC, V(r * 0.36, r * 1.1, r * 0.2), cf * tour, couleur, true)
	end
	P(BLOC, V(r * 0.55, r * 0.55, r * 0.24), cf * A(0, 0, math.pi / 4), couleur, true)
end

local function flocon(cf: CFrame, r: number, couleur: Color3)
	for k = 0, 2 do
		P(BLOC, V(r * 0.2, r * 2, r * 0.2), cf * A(0, 0, k * math.pi / 3), couleur, true)
	end
end

--------------------------------------------------------------------------------
-- Le personnage : pieds à y = -3, tête à y = 2,2 ; il regarde vers -Z
--------------------------------------------------------------------------------

type Tenue = { peau: Color3?, armure: Color3?, visiere: Color3?, voile: number?, neon: boolean?, garder: ((Vector3) -> boolean)? }

local function personnage(cf: CFrame, course: number?, tenue: Tenue?): { Part }
	local t: Tenue = tenue or {}
	local peau, armure = t.peau or rgb(206, 211, 222), t.armure or t.peau or rgb(48, 55, 74)
	local faits: { Part } = {}
	local balance = course or 0
	local function bloc(taille: Vector3, base: CFrame, couleur: Color3, neon: boolean?)
		if t.garder and not t.garder(base.Position) then
			return
		end
		table.insert(faits, P(BLOC, taille, cf * base, couleur, neon or t.neon, t.voile))
	end
	bloc(V(1.1, 1.15, 1.1), CF(0, 1.62, 0), peau)
	bloc(V(0.94, 0.32, 0.2), CF(0, 1.7, -0.5), t.visiere or rgb(70, 160, 255), true)
	bloc(V(1.8, 1.35, 0.95), CF(0, 0.38, 0), peau)
	bloc(V(1.5, 0.8, 1.12), CF(0, 0.55, 0), armure)
	bloc(V(1.62, 0.6, 0.92), CF(0, -0.56, 0), armure)
	for _, c in { -1, 1 } do
		local epaule, hanche = CF(c * 1.3, 0.9, 0), CF(c * 0.46, -0.85, 0)
		local bras = epaule * A(-c * balance, 0, c * 0.06)
		bloc(V(0.68, 1.1, 0.74), bras * CF(0, -0.4, 0), peau)
		bloc(V(0.84, 0.5, 0.94), bras * CF(0, -0.05, 0), armure)
		local coude = bras * CF(0, -0.95, 0) * A(math.abs(balance) * 1.1, 0, 0)
		bloc(V(0.62, 0.95, 0.68), coude * CF(0, -0.42, 0), armure)
		local jambe = hanche * A(c * balance, 0, 0)
		bloc(V(0.78, 1.15, 0.84), jambe * CF(0, -0.55, 0), peau)
		local genou = jambe * CF(0, -1.1, 0) * A(-math.abs(balance) * (if c > 0 then 0.5 else 1.15), 0, 0)
		bloc(V(0.76, 1.05, 0.86), genou * CF(0, -0.5, 0), armure)
	end
	return faits
end

--------------------------------------------------------------------------------
-- Les éliminations : la caméra est devant, un peu au-dessus
--------------------------------------------------------------------------------

type Fabrique = (c: Color3, c2: Color3) -> ()
local elim: { [string]: Fabrique } = {}
local SOL = -3

function elim.Confettis()
	personnage(A(0.12, 0.3, 0.1), 0.35)
	local C = { rgb(255, 80, 110), rgb(255, 205, 60), rgb(80, 220, 120), rgb(70, 170, 255), rgb(200, 90, 255), BLANC }
	for i = 1, 58 do
		local ang, r = i * 2.4, 1.9 + (i % 7) * 0.6
		local p = V(math.cos(ang) * r * 1.25, math.sin(ang) * r * 0.56, hasard(-1.6, 1.6))
		P(BLOC, V(0.44, 0.06, 0.26), CF(p) * A(hasard(0.6, 2.4), hasard(0, 3), hasard(0, 3)), C[i % #C + 1], true)
	end
end

function elim.Bulle(c, c2)
	personnage(A(0.25, 0.35, 0.3) * CF(0, 0.2, 0), 0.25)
	P(BOULE, V(6.5, 6.5, 6.5), CF(0, 0, 0), c, false, 0.72)
	for k = 0, 6 do -- le reflet, en haut à gauche
		local ang = math.rad(118 + k * 9)
		P(BOULE, V(0.36, 0.36, 0.36), CF(-math.cos(ang) * 2.65, math.sin(ang) * 2.65, -1.4), BLANC, true)
	end
	P(BOULE, V(0.5, 0.5, 0.5), CF(-1.9, -2, -1.6), c2, true)
	for _, b in { { 4.3, 1.6, 1.1 }, { 5.2, -0.4, 0.6 }, { -4.4, -1.5, 0.95 }, { -5.1, 0.9, 0.55 }, { 4, -2.2, 0.5 } } do
		P(BOULE, V(1, 1, 1) * b[3], CF(b[1], b[2], 0), c2, false, 0.35)
		P(BOULE, V(1, 1, 1) * b[3] * 0.25, CF(b[1] + b[3] * 0.18, b[2] + b[3] * 0.2, -b[3] * 0.45), BLANC, true)
	end
end

function elim.Fantome(c, c2)
	-- le corps par terre, l'esprit au-dessus
	personnage(CF(-0.3, SOL + 0.4, 0.4) * A(0, 0.2, 0) * A(0, 0, math.pi / 2) * A(0, math.pi / 2, 0), 0.1, { peau = rgb(92, 98, 112), armure = rgb(40, 44, 56), visiere = rgb(52, 58, 72) })
	personnage(CF(0, 1.1, 0) * A(-0.12, 0.3, 0.05) * CF(0, -0.3, 0), 0.12, { peau = c2, armure = c, visiere = BLANC, voile = 0.38, garder = function(p: Vector3)
		return p.Y > -1.6
	end })
	for k = 0, 5 do -- il s'effile vers le bas
		local s = 1.25 - k * 0.2
		P(BOULE, V(s, s, s), CF(math.sin(k * 1.1) * 0.3, -0.9 - k * 0.34, 0), c, false, 0.4 + k * 0.08)
	end
	anneau(CF(0, 3.25, 0) * A(0.3, 0, 0.1), 0.72, 0.14, rgb(255, 236, 170), 14, true)
end

function elim.Pixels(c, c2)
	personnage(A(0, 0.35, 0), 0.1, { garder = function(p: Vector3)
		return p.Y < 0.1
	end })
	local C = { c, c2, BLANC, rgb(130, 60, 255), rgb(206, 211, 222) }
	for i = 1, 62 do
		local h = hasard(0, 1) ^ 0.8
		local large = 1.1 + h * 2.6
		local s = 0.52 - h * 0.3 + hasard(-0.05, 0.08)
		P(BLOC, V(s, s, s), CF(hasard(-1, 1) * large + h * 0.6, -0.1 + h * 3.4, hasard(-0.6, 0.6)), C[i % #C + 1], i % 5 ~= 0)
	end
end

function elim.Fusee(c, c2)
	local pose = CF(1.5, 1.05, 0) * A(0, 0, 0.8)
	personnage(pose * A(0, 0.4, 0), 0.05)
	for _, x in { -0.46, 0.46 } do
		flamme(pose * CF(x, -2.6, 0) * A(0, 0, math.pi), 2.4, c, rgb(255, 226, 130))
	end
	for i = 1, 13 do
		local q = i / 13
		local s = 0.5 + q * 0.75
		P(BOULE, V(s, s, s), pose * CF(math.sin(i * 2.1) * 0.55 * q, -4.7 - q * 2.9, math.cos(i * 1.7) * 0.4), rgb(214, 220, 232):Lerp(rgb(140, 148, 166), q), false, q * 0.45)
	end
	etoile(CF(-4.1, 2, 0), 0.75, c2)
	etoile(CF(4.6, -1.4, 0), 0.55, c)
	etoile(CF(-2.3, -0.4, 1) * A(0, 0, 0.3), 0.4, rgb(255, 226, 130))
end

function elim.Foudre(c, c2)
	personnage(A(0.1, 0.3, -0.12), 0.4, { peau = rgb(34, 36, 46), armure = rgb(20, 21, 28), visiere = c })
	local eclair = { V(1.6, 5, 0.2), V(-0.5, 3.6, 0.2), V(0.9, 3.1, 0.1), V(-0.1, 2.1, 0) }
	ligne(eclair, 0.55, c, true)
	for i, p in eclair do
		eclair[i] = p + V(0, 0, -0.32)
	end
	ligne(eclair, 0.26, c2, true)
	for _, b in { { V(-1.4, 0.8, -0.4), V(-2.6, 1.5, 0), V(-2.7, 0.5, 0), V(-4.3, 1.3, 0) }, { V(1.4, 0.4, -0.4), V(2.5, 0.9, 0), V(3, -0.2, 0), V(4.5, 0.4, 0) }, { V(-0.8, -1.6, -0.5), V(-2, -1.4, 0), V(-2.4, -2.3, 0), V(-3.7, -2, 0) }, { V(0.8, -1.8, -0.5), V(2, -1.7, 0), V(2.3, -2.5, 0), V(3.6, -2.2, 0) } } do
		ligne(b, 0.15, c, true)
	end
	anneau(CF(0, SOL, 0), 2.9, 0.16, c, 24, true)
end

function elim.Glace(c, c2)
	personnage(A(0, 0.3, 0), 0.3, { peau = c, armure = rgb(98, 176, 226), visiere = c2 })
	P(BLOC, V(3.6, 5.6, 2.3), CF(0, -0.2, 0) * A(0, 0.3, 0.03), c2, false, 0.7)
	for k = 1, 9 do
		local x = -3.6 + k * 0.72
		local h = 1.3 + (k * 7 % 5) * 0.42
		P(BLOC, V(0.5, h, 0.5), CF(x, SOL + h * 0.36, -1.5 - (k % 2) * 0.35) * A(0, 0.6, -x * 0.12), if k % 2 == 0 then c2 else c, false, 0.08)
	end
	flocon(CF(-4.1, 1.5, 0), 0.65, c2)
	flocon(CF(4.2, 0.6, 0) * A(0, 0, 0.3), 0.5, c)
	flocon(CF(3.2, 2.5, 0.5), 0.34, c2)
end

function elim.Tornade(c, c2)
	personnage(CF(0.2, 0.7, 0) * A(0.3, 0.6, 0.75), 0.6)
	for k = 0, 8 do
		local q = k / 8
		anneau(CF(math.sin(k * 1.2) * 0.35, SOL + 0.1 + q * 5.6, 0) * A(0.12, k, 0.1 * math.sin(k * 2)), 0.5 + q * 2.7, 0.2 + q * 0.08, if k % 3 == 1 then c2 else c, 20, true, 0.35)
	end
	for i = 1, 14 do
		local ang, q = i * 2.2, i / 14
		P(BLOC, V(0.3, 0.3, 0.3), CF(math.cos(ang) * (1.4 + q * 2.9), SOL + 0.4 + q * 5, math.sin(ang) * 1.4) * A(i, i * 2, 0), rgb(120, 132, 150))
	end
end

function elim.Brasier(c, c2)
	personnage(A(-0.1, 0.3, 0.05), 0.3, { peau = rgb(58, 30, 22), armure = rgb(30, 16, 14), visiere = c2 })
	for k = 1, 9 do
		local x = -3.5 + k * 0.7
		flamme(CF(x, SOL - 0.2, if k % 2 == 0 then 1.3 else -1.3), (if k % 2 == 0 then 5.4 else 2.3) - math.abs(x) * (if k % 2 == 0 then 0.8 else 0.15), c, c2)
	end
	for i = 1, 16 do
		P(BLOC, V(0.16, 0.16, 0.16), CF(hasard(-3.6, 3.6), hasard(-0.5, 3), hasard(-1, 1)) * A(1, 1, 0), if i % 2 == 0 then c2 else c, true)
	end
end

function elim.StatueOr(c, c2)
	personnage(CF(0, 0.35, 0) * A(0, 0.3, 0), 0.32, { peau = c, armure = rgb(206, 138, 24), visiere = c2 })
	P(TUBE, V(0.7, 3.6, 3.6), CF(0, SOL + 0.05, 0) * A(0, 0, math.pi / 2), rgb(74, 62, 46))
	P(TUBE, V(0.16, 3.8, 3.8), CF(0, SOL + 0.35, 0) * A(0, 0, math.pi / 2), c)
	for i = 1, 22 do
		local cote = if i % 2 == 0 then 1 else -1
		local q = (i // 2) / 11
		P(TUBE, V(0.18, 0.8, 0.8), CF(cote * (2.2 + (i * 5 % 9) * 0.28), SOL + 0.05 + (1 - (i * 5 % 9) / 9) * 1.1 * q, -0.6 + (i % 3) * 0.55) * A(0, 0, math.pi / 2) * A(0, hasard(-0.4, 0.4), hasard(-0.4, 0.4)), if i % 3 == 0 then c2 else c)
	end
	etoile(CF(-2.1, 2, -1), 0.7, c2)
	etoile(CF(2, 0.8, -1), 0.5, c2)
end

-- une couronne de laurier dans le plan XY : deux branches ouvertes en haut, une feuille dehors et une dedans
local function lauriers(cf: CFrame, r: number, l: number, noeuds: number, c: Color3, c2: Color3)
	for _, cote in { -1, 1 } do
		for k = 0, noeuds * 2 - 1 do
			local noeud, dehors = k // 2, if k % 2 == 0 then 1 else -1
			local ang = math.rad(-90 + cote * (10 + noeud * 150 / noeuds))
			local f = cf * CF(math.cos(ang) * r, math.sin(ang) * r, 0) * A(0, 0, ang + (if cote > 0 then 0 else math.pi)) * A(0, 0, -cote * dehors * 0.6) * CF(0, l * 0.42, dehors * 0.05)
			P(BLOC, V(l * 0.3, l * 0.7, 0.14), f, if dehors > 0 then c else c2, true)
			P(BLOC, V(l * 0.21, l * 0.21, 0.13), f * CF(0, l * 0.35, 0) * A(0, 0, math.pi / 4), if dehors > 0 then c else c2, true)
		end
	end
end

local function couronne(cf: CFrame, r: number, c: Color3, c2: Color3)
	anneau(cf, r, 0.34, c, 14)
	for k = 1, 7 do
		local f = cf * A(0, k / 7 * 2 * math.pi, 0) * CF(0, 0.42, r)
		P(BLOC, V(0.36, 0.6, 0.2), f, c)
		P(BOULE, V(0.24, 0.24, 0.24), f * CF(0, 0.4, 0), c2, true)
	end
end

function elim.Sacre(c, c2)
	lauriers(CF(0, -0.1, 0.6), 3.15, 1.35, 9, c, rgb(255, 236, 170))
	personnage(CF(0, -0.25, 0) * A(0, 0.3, 0), 0.25, { peau = c2, armure = rgb(208, 205, 196), visiere = c })
	P(TUBE, V(0.5, 3.4, 3.4), CF(0, SOL - 0.2, 0) * A(0, 0, math.pi / 2), rgb(150, 148, 142))
	couronne(CF(0, 2.15, 0) * A(-0.12, 0.3, 0), 0.62, c, rgb(255, 244, 200))
	for i, e in { { 0.75, 0.9 }, { -0.6, 0.2 }, { 0.3, -0.7 } } do -- les fissures
		barre(V(e[1], e[2], -0.75), V(e[1] - 0.45, e[2] - 0.55, -0.78), 0.09, rgb(120, 116, 108))
		barre(V(e[1] - 0.45, e[2] - 0.55, -0.78), V(e[1] - 0.2 * i, e[2] - 1, -0.76), 0.07, rgb(120, 116, 108))
	end
end

-- un soleil noir : le disque, son cercle de feu et des rayons inégaux (`cf` : face à la caméra)
local function eclipse(cf: CFrame, r: number, c: Color3, c2: Color3)
	P(TUBE, V(0.2, r * 2.24, r * 2.24), cf * CF(0, 0, 0.2) * A(0, math.pi / 2, 0), c2, true)
	P(TUBE, V(0.3, r * 2, r * 2), cf * A(0, math.pi / 2, 0), rgb(8, 8, 18))
	for k = 1, 30 do
		local l = r * (if k % 5 == 0 then 0.85 elseif k % 2 == 0 then 0.5 else 0.3)
		P(BLOC, V(r * 0.085, l, 0.1), cf * A(0, 0, k / 30 * 2 * math.pi) * CF(0, r * 1.15 + l / 2, 0.2), if k % 2 == 0 then c2 else c, true)
	end
end

function elim.Eclipse(c, c2)
	eclipse(CF(0, 0.1, 1.6), 2.15, c, c2)
	personnage(CF(0, -0.2, 0) * A(0.1, 0.35, -0.08), 0.35, { peau = rgb(44, 42, 66), armure = rgb(26, 24, 44), visiere = c2 })
	P(TUBE, V(0.12, 4.4, 4.4), CF(0, SOL - 0.1, 0) * A(0, 0, math.pi / 2), rgb(20, 18, 34))
	anneau(CF(0, SOL, 0), 2.3, 0.14, c, 26, true)
end

-- quatre ailes en éventail (`cf` : le milieu du dos, face à la caméra)
local function ailesPapillon(cf: CFrame, r: number, c: Color3, c2: Color3, ferme: number?)
	for _, k in { -1, 1 } do
		for i, x in Papillon.LAMES do
			local l = x.long * r
			local lame = cf * A(0, -k * (ferme or 0), 0) * A(0, 0, k * math.rad(x.angle)) * CF(0, 0, i * 0.012)
			P(BLOC, V(l * 0.84, l * Papillon.LARGE, 0.08), lame * CF(k * l * 0.42, 0, 0), c:Lerp(c2, x.teinte), true)
			P(BLOC, V(l * 0.16, l * Papillon.LARGE, 0.09), lame * CF(k * l * 0.92, 0, 0), rgb(84, 40, 140))
			P(BLOC, V(l * 0.6, 0.06, 0.06), lame * CF(k * l * 0.38, 0, 0.05), c:Lerp(BLANC, 0.55), true)
			P(BOULE, V(0.17, 0.17, 0.17) * r, lame * CF(k * l * 0.92, 0, 0.04), BLANC, true)
		end
	end
end

-- un petit papillon vu de trois quarts
local function petitPapillon(cf: CFrame, s: number, c: Color3, c2: Color3)
	for _, k in { -1, 1 } do
		local aile = cf * A(0, k * 0.5, 0)
		P(BLOC, V(s, s * 0.8, 0.06), aile * CF(k * s * 0.55, s * 0.3, 0) * A(0, 0, k * 0.6), c, true)
		P(BLOC, V(s * 0.66, s * 0.56, 0.06), aile * CF(k * s * 0.42, -s * 0.4, 0) * A(0, 0, -k * 0.6), c2, true)
	end
	P(BLOC, V(s * 0.16, s * 1.1, 0.12), cf, rgb(34, 14, 60))
end

function elim.Envol(c, c2)
	ailesPapillon(CF(0, 0.1, 1), 1.38, c, c2)
	personnage(CF(0, -0.2, 0) * A(0.1, 0.3, 0), 0.35, { peau = rgb(92, 48, 150), armure = rgb(60, 28, 104), visiere = c2 })
	for i, e in { { -2.9, -2.5, 0.62 }, { 3, -2.3, 0.55 }, { 0.1, 3, 0.45 }, { -1.7, -3, 0.36 }, { -4, -0.9, 0.42 }, { 4.1, -0.8, 0.42 } } do
		petitPapillon(CF(e[1], e[2], -1) * A(0, 0, i * 1.3), e[3], if i % 2 == 0 then c else c2, if i % 2 == 0 then c2 else c)
	end
end

function elim.Portail(c, c2)
	local function portail(cf: CFrame, k: Color3)
		P(TUBE, V(0.1, 5.2, 5.2), cf * A(0, 0, math.pi / 2), rgb(14, 16, 26))
		anneau(cf, 2.65, 0.3, k, 28, true)
		anneau(cf * CF(0, 0.06, 0), 2.15, 0.12, k:Lerp(BLANC, 0.5), 24, true)
	end
	portail(CF(0, SOL + 0.05, 0), c)
	portail(CF(0, 3.35, 0) * A(0.12, 0, 0), c2)
	personnage(CF(0.1, -0.7, 0) * A(0.1, 0.4, 0.16), 0.5, { garder = function(p: Vector3)
		return p.Y > -2.3
	end })
	for i = 1, 9 do
		barre(V(-2.1 + (i * 4 % 9) * 0.5, 2.7 - (i % 3) * 0.5, 0.9), V(-2.1 + (i * 4 % 9) * 0.5, 1.6 - (i % 3) * 0.8, 0.9), 0.09, if i % 2 == 0 then c2 else BLANC, true, 0.25)
	end
end

function elim.TrouNoir(c)
	local plan = A(0.42, 0, 0.3)
	P(BOULE, V(3.3, 3.3, 3.3), CF(0, 0.1, 0), rgb(5, 3, 12))
	local I = { BLANC, rgb(255, 170, 240), c, c, rgb(84, 44, 190) }
	for k, couleur in I do
		anneau(CF(0, 0.1, 0) * plan, 1.75 + k * 0.42, 0.2, couleur, 32, true, (k - 1) * 0.12)
	end
	for i = 1, 22 do
		local ang = i * 0.9
		local r = 3.9 + (i % 5) * 0.42
		P(BLOC, V(0.24, 0.24, 0.24), CF(0, 0.1, 0) * plan * CF(math.cos(ang) * r, 0, math.sin(ang) * r) * A(i, i, 0), if i % 4 == 0 then BLANC else c, true)
	end
	-- ce qu'il reste du personnage, happé en spirale
	for i, m in personnage(CF(-3.5, 1.5, -1.1) * A(0.6, 0.4, 1.1) * CF(0, 0, 0), 0.7) do
		local q = i / 18
		m.Size *= 0.62
		m.CFrame = CF(CF(-3.4, 1.4, -1.2).Position + (m.Position - V(-3.5, 1.5, -1.1)) * 0.62) * m.CFrame.Rotation * A(0, 0, q * 0.2)
	end
end

function elim.Serpent(c, c2)
	personnage(A(0, 0.3, 0), 0.2)
	local n, tours, depart = 46, 4.6 * math.pi, 0.9 * math.pi + 0.55
	for i = 0, n do
		local q = i / n
		local ang = q * tours + depart
		local r = 2.8 - q * 0.6
		local s = 0.42 + math.sin(math.min(1, q * 1.25) * math.pi * 0.5) * 0.36
		P(BOULE, V(s, s, s), CF(math.cos(ang) * r, SOL + 0.3 + q * 4.6, math.sin(ang) * r), if i % 5 == 0 then c2 else c, true)
	end
	-- la tête se dresse devant, gueule ouverte
	local tete = CF(math.cos(tours + depart) * 2.2 + 0.5, 1.85, math.sin(tours + depart) * 2.2 - 0.35) * A(-0.1, 0.5, 0)
	P(BLOC, V(1.35, 0.62, 1.5), tete * CF(0, 0.22, 0), c:Lerp(rgb(0, 90, 80), 0.3))
	P(BLOC, V(0.95, 0.34, 0.9), tete * CF(0, 0.16, -1.05), c:Lerp(rgb(0, 90, 80), 0.3))
	P(BLOC, V(0.9, 0.2, 1.3), tete * CF(0, -0.38, -0.55) * A(-0.35, 0, 0), c2)
	for _, k in { -1, 1 } do
		P(BOULE, V(0.34, 0.34, 0.34), tete * CF(k * 0.5, 0.45, -0.72), rgb(255, 240, 120), true)
		P(BLOC, V(0.12, 0.36, 0.12), tete * CF(k * 0.32, -0.12, -1.3), BLANC, true)
		P(BLOC, V(0.18, 0.18, 1), tete * CF(k * 0.5, 0.72, 0.6) * A(0.5, k * 0.2, 0), c2, true)
	end
end

function elim.Rituel(c, c2)
	personnage(CF(0, 0.7, 0) * A(-0.18, 0.3, 0), 0.25, { peau = rgb(64, 30, 32), armure = rgb(26, 14, 18), visiere = c })
	local sol = CF(0, SOL, 0) * A(0.1, 0, 0)
	anneau(sol, 4.6, 0.2, c, 36, true)
	anneau(sol, 3.9, 0.11, c2, 32, true)
	local pointes: { Vector3 } = {}
	for k = 0, 4 do
		local ang = math.rad(90 + 144 * k)
		pointes[k + 1] = (sol * CF(math.cos(ang) * 3.85, 0, math.sin(ang) * 3.85)).Position
	end
	for k = 1, 5 do
		barre(pointes[k], pointes[k % 5 + 1], 0.17, c, true)
		-- une chaîne de braise part de chaque pointe
		if pointes[k].Z < 2.5 then
			for m = 1, 6 do
				local but = V(0, 0.4, 0)
				P(BLOC, V(0.3, 0.12, 0.62), CFrame.lookAt(pointes[k]:Lerp(but, (m - 0.4) / 7), but) * A(0, 0, (m % 2) * math.pi / 2), if m % 2 == 0 then c else c2, true)
			end
		end
	end
end

function elim.Horloge(c, c2)
	local cadran = CF(0, 0.2, 1.6) * A(math.pi / 2, 0, 0)
	P(TUBE, V(0.12, 6.4, 6.4), cadran * CF(0, 0.2, 0) * A(0, 0, math.pi / 2), rgb(26, 28, 40))
	anneau(cadran, 3.2, 0.26, c, 36, true)
	anneau(cadran, 2.75, 0.09, c2, 32, true)
	for k = 0, 11 do
		local long = if k % 3 == 0 then 0.75 else 0.4
		P(BLOC, V(if k % 3 == 0 then 0.24 else 0.13, 0.16, long), cadran * A(0, k * math.pi / 6, 0) * CF(0, -0.05, 2.6 - long / 2), c, true)
	end
	personnage(CF(0, -0.1, -0.2) * A(0, 0.3, 0), 0.3, { peau = rgb(150, 186, 204), armure = rgb(70, 92, 116), visiere = c2 })
	barre(V(0, 0.2, 1.2), V(-2.1, 1.9, 1.2), 0.24, c, true)
	barre(V(0, 0.2, 1.1), V(2.75, 0.9, 1.1), 0.15, c2, true)
	for i = 1, 12 do -- le sable suspendu
		local ang = i * 2.4
		P(BLOC, V(0.17, 0.17, 0.17), CF(math.cos(ang) * (3.9 + (i % 3) * 0.5), math.sin(ang) * 2.4, 0) * A(i, i, 0), if i % 2 == 0 then c else c2, true)
	end
end

--------------------------------------------------------------------------------
-- Les traînées : le personnage court vers la droite, la traînée part vers la gauche
--------------------------------------------------------------------------------

local trainee: { [string]: Fabrique } = {}
local COUREUR = CF(2.9, 0.15, 0) * A(0, -math.pi / 2 + 0.35, 0) * A(-0.28, 0, 0)
local FOND = -7

local function coureur(tenue: Tenue?)
	personnage(COUREUR, 0.85, tenue)
end

-- un ruban ondulé qui part du dos et s'efface vers la gauche
local function ruban(y: number, z: number, onde: number, phase: number, e: number, c: Color3, c2: Color3, plat: number?, debut: number?)
	local n = 14
	local avant: Vector3? = nil
	for i = 0, n do
		local q = i / n
		local depart = debut or 2
		local p = V(depart + (FOND - depart) * q, y + math.sin(phase + q * 5.5) * onde * q, z)
		if avant then
			local d = p - avant
			P(BLOC, V(d.Magnitude + e * 0.25, e * (1 - q * 0.6), plat or e), CF((p + avant) / 2) * A(0, 0, math.atan2(d.Y, d.X)), c:Lerp(c2, q), true, q ^ 2 * 0.85)
		end
		avant = p
	end
end

function trainee.Vapeur(c, c2)
	coureur()
	ruban(0.9, 0.9, 0.25, 0, 0.42, c, c2)
	ruban(-0.5, -0.9, 0.25, 1.5, 0.42, c, c2)
	for i = 1, 9 do
		local s = 0.35 + (i % 3) * 0.2
		P(BOULE, V(s, s, s), CF(1 - i * 0.8, (if i % 2 == 0 then 0.9 else -0.5) + math.sin(i) * 0.4, 0.2), c, false, 0.3 + i * 0.06)
	end
end

function trainee.Neon(c, c2)
	coureur()
	ruban(0.7, 0.3, 0.35, 0, 0.95, c, c)
	ruban(-0.4, 0.2, 0.35, 0, 0.95, c2, c2)
	ruban(0.15, -0.2, 0.35, 0, 0.16, BLANC, BLANC)
end

function trainee.Etincelles(c, c2)
	coureur()
	for i = 1, 46 do
		local q = hasard(0, 1) ^ 0.7
		local p = V(1.4 - q * 7.6, -2.6 + math.sin(q * 2.6) * hasard(0.2, 3.2), hasard(-0.7, 0.7))
		P(BLOC, V(0.62 - q * 0.35, 0.13, 0.13), CF(p) * A(0, 0, hasard(-0.7, 0.15)), if i % 3 == 0 then BLANC:Lerp(c, 0.4) elseif i % 3 == 1 then c else c2, true)
	end
	etoile(CF(1.3, -2.5, 0.8), 0.7, BLANC:Lerp(c, 0.3))
end

function trainee.Givre(c, c2)
	coureur()
	ruban(0.2, 0, 0.45, 0.4, 0.85, c, c2)
	ruban(0.2, 0.3, 0.45, 0.4, 0.2, BLANC, c2)
	for i, f in { { -0.4, 1.9, 0.5 }, { -2.3, -1.3, 0.62 }, { -3.5, 1.9, 0.42 }, { -5.2, -1.5, 0.4 }, { 0.4, -1.8, 0.36 }, { -5.4, 1.3, 0.3 } } do
		flocon(CF(f[1], f[2], 0.5) * A(0, 0, i * 0.35), f[3], if i % 2 == 0 then c2 else c)
	end
end

function trainee.ArcEnCiel()
	coureur()
	for k, couleur in { rgb(255, 72, 80), rgb(255, 150, 50), rgb(255, 222, 70), rgb(80, 220, 120), rgb(70, 160, 255), rgb(160, 95, 255) } do
		ruban(1.55 - k * 0.42, 0, 0.4, 0, 0.42, couleur, couleur, 0.5)
	end
end

function trainee.Petales(c, c2)
	coureur()
	ruban(0.3, -0.2, 0.5, 0.8, 0.12, c2, c)
	for i = 1, 26 do
		local q = i / 26
		local p = V(1.2 - q * 7.2, math.sin(i * 2.3) * (0.7 + q * 1.5) + 0.1, hasard(-0.6, 0.6))
		local cf = CF(p) * A(hasard(-0.6, 0.6), hasard(-0.6, 0.6), hasard(0, 6))
		P(BLOC, V(0.46, 0.46, 0.1), cf, if i % 2 == 0 then c else c2)
		P(BLOC, V(0.36, 0.36, 0.09), cf * CF(0.2, 0.2, 0) * A(0, 0, math.pi / 4), if i % 2 == 0 then c else c2)
	end
end

function trainee.Helice(c, c2)
	coureur()
	for i = 0, 34 do
		local q = i / 34
		local ang = q * 4.4 * math.pi
		local r, s = 1.35 - q * 0.45, 0.52 - q * 0.24
		local x = 1.6 - q * 8.2
		P(BOULE, V(s, s, s), CF(x, 0.1 + math.sin(ang) * r, math.cos(ang) * r), c, true, q * 0.4)
		P(BOULE, V(s, s, s), CF(x, 0.1 - math.sin(ang) * r, -math.cos(ang) * r), c2, true, q * 0.4)
	end
end

function trainee.Flammes(c, c2)
	coureur()
	for i = 0, 8 do
		local q = i / 8
		flamme(CF(1.5 - q * 7.4, -3 + (i % 2) * 0.15, (i % 2) * 0.8 - 0.4) * A(0, 0, 0.45), 3.3 - q * 2, c, c2)
	end
	for i = 1, 12 do
		P(BLOC, V(0.17, 0.17, 0.17), CF(0.6 - i * 0.55, hasard(-0.6, 1.9), 0.6) * A(1, 1, 0), if i % 2 == 0 then c2 else c, true)
	end
end

function trainee.Etoiles(c, c2)
	coureur()
	ruban(0.2, -0.3, 0.2, 0, 1.5, c, rgb(80, 60, 200))
	ruban(0.2, 0, 0.2, 0, 0.5, c2, c)
	for i, e in { { 0.2, 1.7, 0.6 }, { -1.6, -1.4, 0.72 }, { -3, 1.6, 0.5 }, { -4.6, -1.1, 0.45 }, { -5.8, 1, 0.36 }, { 0.3, -2, 0.36 }, { -3.2, 0.2, 0.42 } } do
		etoile(CF(e[1], e[2], 0.7) * A(0, 0, i * 0.2), e[3], if i % 2 == 0 then c2 else rgb(255, 226, 150))
	end
end

function trainee.Ailes(c, c2)
	local cf = CF(0, -0.35, 0) * A(-0.15, math.pi + 0.35, 0)
	personnage(cf, 0.5)
	for _, k in { -1, 1 } do
		for i = 0, 6 do -- les plumes, de la plus haute à la plus basse
			local q = i / 6
			local plume = cf * CF(k * 0.45, 1, 0.75) * A(0, k * 0.25, k * (0.42 - q * 1.15))
			local long = 4.9 - q * 2.4
			P(BLOC, V(long, 0.44 - q * 0.08, 0.14), plume * CF(k * (long / 2 + 0.2), 0, i * 0.03), c:Lerp(c2, q), true, 0.05)
			P(BLOC, V(long * 0.8, 0.12, 0.06), plume * CF(k * (long / 2), 0.02, 0.12 + i * 0.03), BLANC, true)
		end
	end
end

function trainee.Lauriers(c, c2)
	local cf = CF(0, -0.35, 0) * A(-0.15, math.pi + 0.35, 0)
	personnage(cf, 0.5)
	lauriers(cf * CF(0, 0.55, 1.1) * A(0, math.pi, 0), 2.6, 1.35, 9, c, c2)
end

function trainee.Couronne(c, c2)
	local cf = CF(0, -0.35, 0) * A(-0.15, math.pi + 0.35, 0)
	personnage(cf, 0.5)
	eclipse(cf * CF(0, 0.75, 1.1), 1.75, c, c2)
end

function trainee.Papillon(c, c2)
	local cf = CF(0, -0.35, 0) * A(-0.15, math.pi + 0.35, 0)
	personnage(cf, 0.5)
	ailesPapillon(cf * CF(0, 0.35, 0.95), 1.4, c, c2)
end

function trainee.Ombres(c, c2)
	coureur({ peau = rgb(196, 200, 212), visiere = rgb(255, 40, 40) })
	for i = 1, 3 do
		personnage(CF(-i * 2.35, math.sin(i) * 0.12, -0.3 - i * 0.2) * COUREUR, 0.85 - i * 0.12, { peau = c2:Lerp(c, 0.12 * i), armure = c2, visiere = rgb(255, 50, 40), voile = (i - 1) * 0.22 })
	end
	for k = 0, 3 do
		ruban(1.5 - k * 1.2, 0.9, 0.5, k * 1.7, 0.24, c, c2)
	end
end

function trainee.Echos(c, c2)
	coureur()
	for i = 1, 4 do
		local couleur = c:Lerp(c2, (i - 1) / 3)
		personnage(CF(-i * 1.95, 0, -0.25 * i) * COUREUR, 0.85 - i * 0.3, { peau = couleur, armure = couleur:Lerp(BLANC, 0.25), visiere = BLANC, neon = true, voile = 0.3 + i * 0.13 })
	end
end

--------------------------------------------------------------------------------
-- Les cordes : tendues d'en bas à gauche vers le crochet, en haut à droite
--------------------------------------------------------------------------------

local corde: { [string]: Fabrique } = {}
local BOUT_A, BOUT_B = V(-6.6, -2.7, 0), V(3.5, 1.35, 0)

-- le point de la corde à q (0 = la main, 1 = le crochet) et sa direction
local function sur(q: number, creux: number?): CFrame
	local k = creux or 0
	local function point(x: number): Vector3
		return BOUT_A:Lerp(BOUT_B, x) - V(0, math.sin(x * math.pi) * k, 0)
	end
	local p, d = point(q), point(q + 0.01) - point(q - 0.01)
	return CF(p) * A(0, 0, math.atan2(d.Y, d.X))
end

-- une corde pleine, en morceaux (X = le long)
local function fil(e: number, c: Color3, neon: boolean?, creux: number?, voile: number?, decale: CFrame?)
	local n = if creux and creux > 0 then 14 else 1
	local long = (BOUT_B - BOUT_A).Magnitude / n
	for i = 1, n do
		P(TUBE, V(long * 1.04, e, e), sur((i - 0.5) / n, creux) * (decale or CFrame.identity), c, neon, voile)
	end
end

-- le crochet : un corps, une bague et trois griffes
local function crochet(c: Color3, c2: Color3, corps: Color3?, neon: boolean?)
	local cf = CF(BOUT_B) * A(0, 0, math.atan2(BOUT_B.Y - BOUT_A.Y, BOUT_B.X - BOUT_A.X))
	local metal = corps or METAL
	P(TUBE, V(1.3, 0.8, 0.8), cf * CF(0.5, 0, 0), metal, neon)
	P(TUBE, V(0.3, 1.08, 1.08), cf * CF(0.2, 0, 0), c, true)
	P(TUBE, V(0.7, 0.42, 0.42), cf * CF(1.4, 0, 0), c2, true)
	for k = 0, 2 do
		local g = cf * CF(0.95, 0, 0) * A(k * 2 * math.pi / 3 + 0.5, 0, 0)
		P(BLOC, V(1.15, 0.3, 0.34), g * CF(0.35, 0.75, 0) * A(0, 0, 0.75), metal, neon)
		P(BLOC, V(1.15, 0.26, 0.3), g * CF(1.2, 1.08, 0) * A(0, 0, -0.18), metal, neon)
		P(BLOC, V(0.62, 0.2, 0.24), g * CF(1.88, 0.82, 0) * A(0, 0, -0.8), c, true)
	end
end

-- des maillons, un sur deux tourné
local function chaine(n: number, l: number, e: number, c: Color3, c2: Color3, neon: boolean?, creux: number)
	for i = 0, n - 1 do
		local m = sur((i + 0.5) / n, creux) * A((i % 2) * math.pi / 2 + 0.35, 0, 0)
		local couleur = if i % 2 == 0 then c else c2
		for _, k in { -1, 1 } do
			P(BLOC, V(l, e, e), m * CF(0, k * l * 0.32, 0), couleur, neon)
			P(BLOC, V(e, l * 0.64, e), m * CF(k * (l / 2 - e / 2), 0, 0), couleur, neon)
		end
	end
end

function corde.Liane(c, c2)
	fil(0.42, c2, false, 0.9)
	for i = 0, 26 do -- une tige plus claire s'enroule autour
		local ang = i * 0.95
		P(BOULE, V(0.3, 0.3, 0.3), sur(i / 26, 0.9) * CF(0, math.sin(ang) * 0.26, math.cos(ang) * 0.26), c)
	end
	for i = 1, 9 do
		local cote = if i % 2 == 0 then 1 else -1
		local f = sur(i / 10, 0.9) * CF(0, cote * 0.55, 0.15) * A(0.3 * cote, 0.3, cote * 0.7)
		P(BLOC, V(0.62, 0.62, 0.1), f * A(0, 0, math.pi / 4), c)
		P(BLOC, V(0.8, 0.09, 0.14), f, c2)
	end
	crochet(c, c, rgb(104, 72, 44))
end

function corde.Ruban(c, c2)
	for i = 0, 26 do
		local q = i / 26
		P(BLOC, V(0.5, 0.95 * math.abs(math.cos(i * 0.52)) + 0.16, 0.12), sur(q, 0.7) * A(0, 0, 0), if i % 4 < 2 then c else c2)
	end
	local noeud = CF(2.7, 1.15, 0.6)
	for _, k in { -1, 1 } do
		P(BLOC, V(1.05, 1.05, 0.3), noeud * CF(k * 0.72, 0.2, 0) * A(0, 0, math.pi / 4), c)
		P(BLOC, V(0.5, 0.5, 0.34), noeud * CF(k * 0.76, 0.2, 0) * A(0, 0, math.pi / 4), c2)
		P(BLOC, V(0.34, 1.3, 0.2), noeud * CF(k * 0.5, -0.9, 0) * A(0, 0, k * 0.4), c)
	end
	P(BOULE, V(0.62, 0.62, 0.62), noeud * CF(0, 0.15, 0.2), c2)
	crochet(c, c2)
end

function corde.Laser(c, c2)
	fil(0.62, c, true, 0, 0.55)
	fil(0.24, c2, true, 0, nil, CF(0, 0, 0.32))
	for i = 1, 5 do
		anneau(sur(i / 6) * A(0, 0, math.pi / 2), 0.55, 0.1, c, 14, true, 0.1)
	end
	crochet(c, c2, rgb(34, 36, 44))
end

function corde.Toile(c, c2)
	fil(0.13, c, true)
	for i = 1, 3 do -- la toile tendue autour du crochet
		local cf = CF(3.6, 1.4, -0.5)
		local avant: Vector3? = nil
		for k = 0, 8 do
			local ang = k / 8 * 2 * math.pi
			local p = (cf * CF(math.cos(ang) * i * 0.95, math.sin(ang) * i * 0.9, 0)).Position
			if avant then
				barre(avant, p, 0.07, c2, true)
			end
			if i == 3 and k < 8 then
				barre(cf.Position, p, 0.07, c, true)
			end
			avant = p
		end
	end
	for i = 1, 8 do
		P(BOULE, V(0.24, 0.24, 0.24), sur(i / 9.5), BLANC, true)
	end
	crochet(c, c2)
end

function corde.Bulles(c, c2)
	fil(0.1, BLANC, true, 0.8)
	for i = 0, 13 do
		local s = if i % 3 == 0 then 0.98 else 0.7
		local couleur = if i % 3 == 0 then c elseif i % 3 == 1 then c2 else rgb(255, 224, 120)
		local cf = sur((i + 0.3) / 14, 0.8)
		P(BOULE, V(s, s, s), cf, couleur, false, 0.12)
		P(BOULE, V(s, s, s) * 0.24, CF(cf.Position + V(-s * 0.16, s * 0.24, s * 0.36)), BLANC, true)
	end
	crochet(c, c2)
end

function corde.Glace(c, c2)
	fil(0.34, c, true)
	for i = 0, 17 do
		local h = 0.75 + (i * 5 % 4) * 0.26
		local ang = i * 2.1
		P(BLOC, V(0.3, h, 0.3), sur((i + 0.5) / 18) * A(ang, 0, 0) * CF(0, h * 0.38, 0) * A(0, math.pi / 4, 0.35), if i % 2 == 0 then c else c2, false, 0.05)
	end
	flocon(CF(-1.2, 1.8, 0), 0.55, c2)
	flocon(CF(1, -1.9, 0) * A(0, 0, 0.3), 0.42, c)
	crochet(c, c2, c)
end

function corde.Adn(c, c2)
	local n = 34
	for i = 0, n do
		local cf, ang = sur(i / n), i / n * 5 * math.pi
		local a, b = cf * CF(0, math.sin(ang) * 0.78, math.cos(ang) * 0.78), cf * CF(0, -math.sin(ang) * 0.78, -math.cos(ang) * 0.78)
		P(BOULE, V(0.42, 0.42, 0.42), a, c, true)
		P(BOULE, V(0.42, 0.42, 0.42), b, c2, true)
		if i % 3 == 1 then
			barre(a.Position, b.Position, 0.13, BLANC, true, 0.15)
		end
	end
	crochet(c, c2)
end

function corde.ChaineOr(c, c2)
	chaine(11, 1.42, 0.3, c, c:Lerp(rgb(0, 0, 0), 0.18), false, 0.7)
	etoile(CF(-2, 0.35, 1.2), 0.55, c2)
	etoile(CF(1.6, 1.5, 1.2), 0.4, c2)
	crochet(c2, c2, c)
end

function corde.Vertebres(c, c2)
	fil(0.24, c2, true, 0.6)
	for i = 0, 11 do
		local v = sur((i + 0.5) / 12, 0.6)
		P(TUBE, V(0.46, 0.74, 0.74), v, c)
		P(BLOC, V(0.3, 0.95, 0.26), v * CF(-0.14, 0.62, 0) * A(0, 0, 0.45), c)
		for _, k in { -1, 1 } do
			P(BLOC, V(0.26, 0.24, 0.8), v * CF(-0.08, 0, k * 0.55) * A(0, k * 0.4, 0), c:Lerp(rgb(150, 130, 100), 0.35))
		end
		P(BLOC, V(0.22, 0.6, 0.22), v * CF(-0.1, -0.52, 0) * A(0, 0, -0.4), c:Lerp(rgb(150, 130, 100), 0.25))
	end
	crochet(c2, c2, c)
end

function corde.Eclair(c, c2)
	local points: { Vector3 }, coeur: { Vector3 } = {}, {}
	for i = 0, 12 do
		local e = if i == 0 or i == 12 then 0 elseif i % 2 == 0 then 0.75 else -0.75
		points[i + 1] = (sur(i / 12) * CF(0, e * (0.7 + (i % 3) * 0.25), 0)).Position
		coeur[i + 1] = points[i + 1] + V(0, 0, 0.3)
	end
	ligne(points, 0.42, c, true)
	ligne(coeur, 0.18, c2, true)
	for _, i in { 3, 6, 9 } do
		local s = if i % 2 == 0 then -1 else 1
		ligne({ points[i], points[i] + V(0.5, s * 0.8, 0), points[i] + V(0.2, s * 1.3, 0), points[i] + V(0.9, s * 1.9, 0) }, 0.13, c, true)
	end
	crochet(c, c2)
end

function corde.Comete(c, c2)
	fil(0.3, c2, true, 0, 0.2)
	fil(0.1, BLANC, true, 0, nil, CF(0, 0, 0.18))
	for i = 1, 5 do
		local cf = sur(i / 5.6)
		etoile(CF(cf.Position + V(0, 0, 0.5)) * A(0, 0, i * 0.3), 0.42 + i * 0.07, if i % 2 == 0 then BLANC else c)
		for k = 1, 4 do -- sa queue
			local s = 0.34 - k * 0.06
			P(BOULE, V(s, s, s), cf * CF(-k * 0.32, (if i % 2 == 0 then 0.18 else -0.18) * k * 0.6, 0.3), c, true, k * 0.18)
		end
	end
	crochet(c, c2)
end

function corde.Branche(c, c2)
	fil(0.2, rgb(214, 150, 40), false, 0.6)
	for i = 0, 25 do
		local cote = if i % 2 == 0 then 1 else -1
		local f = sur((i // 2 + 0.6) / 13.4, 0.6) * A(0, 0, cote * 0.72) * CF(0.6, 0, cote * 0.06)
		local couleur = if i % 4 < 2 then c else c2
		P(BLOC, V(0.95, 0.4, 0.14), f, couleur, true)
		P(BLOC, V(0.29, 0.29, 0.13), f * CF(0.47, 0, 0) * A(0, 0, math.pi / 4), couleur, true)
	end
	crochet(c, c2, c)
end

function corde.Constellation(c, c2)
	local points: { Vector3 } = {}
	for i = 0, 8 do
		local cf = sur(i / 8.4)
		local e = if i == 0 then 0 else 1
		table.insert(points, (cf * CF(0, math.cos(i * 1.7) * 0.75 * e, 0)).Position)
	end
	ligne(points, 0.1, c, true)
	for i, p in points do
		if i > 1 then
			etoile(CF(p + V(0, 0, 0.3)) * A(0, 0, i * 0.35), if i % 3 == 0 then 0.75 elseif i % 2 == 0 then 0.52 else 0.36, if i % 3 == 0 then c2 else BLANC)
		end
	end
	for i = 1, 9 do -- le ciel autour
		P(BOULE, V(0.13, 0.13, 0.13), CF(-6 + i * 1.05, (if i % 2 == 0 then 2.1 else -2.4) + (i * 5 % 3) * 0.3, -0.5), if i % 3 == 0 then c2 else c, true)
	end
	crochet(c, c2)
end

function corde.Nuee(c, c2)
	fil(0.2, c:Lerp(BLANC, 0.4), true, 0.5)
	for i = 0, 7 do
		local cote = if i % 2 == 0 then 1 else -1
		petitPapillon(sur((i + 0.4) / 8, 0.5) * CF(0, cote * 0.55, 0.5) * A(0, 0, -math.pi / 2 + cote * 0.3), 0.62 + (i % 3) * 0.14, if i % 2 == 0 then c else c2, if i % 2 == 0 then c2 else c)
	end
	crochet(c, c2)
end

function corde.Infernal(c, c2)
	chaine(9, 1.72, 0.36, rgb(44, 24, 26), rgb(66, 30, 28), false, 0.5)
	fil(0.3, c, true, 0.5)
	for i = 0, 6 do
		flamme(CF(sur((i + 0.5) / 7.4, 0.5).Position + V(0, 0.15, -0.4)) * A(0, 0, 0.25), 1.5 - (i % 2) * 0.4, c, c2)
	end
	crochet(c, c2, rgb(40, 22, 24))
end

--------------------------------------------------------------------------------

local SORTES: { [string]: { [string]: Fabrique } } = { elim = elim, trainee = trainee, corde = corde }

-- Certains cosmétiques sont le même modèle, avec d'autres couleurs
local function modeleDe(sorte: string, cle: string): string
	local def = Economie.cosmetique(sorte, cle)
	return if def and def.modele then def.modele else cle
end

function ScenesObjets.existe(sorte: string, cle: string): boolean
	cle = modeleDe(sorte, cle)
	return SORTES[sorte] ~= nil and SORTES[sorte][cle] ~= nil
end

-- Fabrique la scène et dit où mettre la caméra (champ de vision : 28°)
function ScenesObjets.creer(sorte: string, cle: string, c: Color3, c2: Color3): (Model, CFrame)
	local m = Instance.new("Model")
	m.Name = "Icone"
	m:SetAttribute("Skin", `{sorte}_{cle}`)
	cle = modeleDe(sorte, cle)
	modele = m
	versCamera = if sorte == "elim" then -1 else 1
	alea = Random.new(#cle * 31 + (string.byte(cle) or 0)) -- la même image à chaque fois
	local fabrique = SORTES[sorte] and SORTES[sorte][cle]
	if fabrique then
		fabrique(c, c2)
	elseif sorte == "corde" then
		fil(0.4, c, true)
		crochet(c, c2)
	elseif sorte == "trainee" then
		coureur()
	else
		personnage(A(0, 0.3, 0), 0.3)
	end
	local cam: CFrame
	if sorte == "elim" then
		local recul = if cle == "Foudre" then 17.4 elseif cle == "Fusee" or cle == "Portail" then 16.8 else 15.6
		cam = CFrame.lookAt(V(-1.6, 3.2, -recul), V(0, if cle == "Foudre" then 0.7 else 0, 0))
	elseif sorte == "trainee" and (cle == "Ailes" or cle == "Lauriers" or cle == "Couronne" or cle == "Papillon") then
		cam = CFrame.lookAt(V(0, 1.6, 15), V(0, 0.15, 0))
	elseif sorte == "trainee" then
		cam = CFrame.lookAt(V(-0.6, 1.6, 15), V(-1.1, -0.2, 0))
	else
		cam = CFrame.lookAt(V(-0.6, 0.6, 14.6), V(-0.2, 0, 0))
	end
	return m, cam
end

return ScenesObjets
