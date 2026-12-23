--!strict
-- 🏛️ LE TEMPLE PERDU
-- Une pyramide à degrés dans la jungle, en plein jour : cascades, ruines, arbres géants,
-- un passage secret sous la pyramide et une relique qui flotte au sommet.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local PIERRE = S(158, 148, 124, M.Cobblestone)
local PIERRE_2 = S(130, 122, 104, M.Slate)
local PIERRE_3 = S(184, 172, 142, M.Sandstone)
local MOUSSE = S(82, 118, 58, M.Grass)
local HERBE = S(88, 134, 62, M.Grass)
local TERRE = S(104, 82, 58, M.Ground)
local FALAISE = S(112, 104, 92, M.Rock)
local ECORCE = S(88, 64, 44, M.Wood)
local FEUILLE = S(58, 118, 48, M.LeafyGrass)
local FEUILLE_2 = S(84, 148, 56, M.LeafyGrass)
local EAU = S(70, 170, 190, M.Glass, 0.35, 0.2)
local ECUME = S(226, 244, 250, M.SmoothPlastic, 0.35)
local OR = S(232, 180, 64, M.Foil, 0, 0.15)
local JADE = S(40, 230, 160, M.Neon)
local JADE_MAT = S(46, 128, 98, M.Marble, 0, 0.1)
local FLEUR = S(236, 78, 132, M.SmoothPlastic)

local BOIS = S(124, 88, 56, M.WoodPlanks)
local PAILLE = S(190, 158, 88, M.Fabric)

type K = Kit.Kit

local function arbre(k: K, p: Vector3, h: number, graine: number)
	local alea = Random.new(graine)
	local pied = CFrame.new(p) * CFrame.Angles(0, alea:NextNumber(0, 6), 0)
	k:habiller("TempleArbre", pied, { ech = V(1, 1, 1) * h / 60 }, function()
	k:dans(pied, function()
		k:cylindre(h * 0.055, h, CFrame.new(0, h / 2, 0), ECORCE)
		k:decor(function()
			for i = 0, 4 do -- racines
				k:dans(CFrame.Angles(0, i * 1.26, 0), function()
					k:coin(V(h * 0.03, h * 0.16, h * 0.12), CFrame.new(0, h * 0.08, -h * 0.1), ECORCE)
				end)
			end
			for i = 0, 6 do
				local a = i * 0.9
				local r = if i == 0 then 0 else h * 0.2
				local t = h * alea:NextNumber(0.26, 0.42)
				k:bloc(
					V(t, t * 0.55, t),
					CFrame.new(math.cos(a) * r, h * alea:NextNumber(0.88, 1.08), math.sin(a) * r) * CFrame.Angles(alea:NextNumber(-0.3, 0.3), a, alea:NextNumber(-0.3, 0.3)),
					if i % 2 == 0 then FEUILLE else FEUILLE_2
				)
			end
			for _ = 1, 4 do -- lianes
				local a = alea:NextNumber(0, 6)
				local l = h * alea:NextNumber(0.2, 0.45)
				k:bloc(V(0.25, l, 0.25), CFrame.new(math.cos(a) * h * 0.25, h * 0.88 - l / 2, math.sin(a) * h * 0.25), FEUILLE)
			end
		end)
	end)
	end)
end

local function fougere(k: K, p: Vector3, t: number, graine: number)
	if k:modele("TempleFougere", CFrame.new(p) * CFrame.Angles(0, graine, 0), { ech = V(t, t, t), B = Color3.fromRGB(255, 214, 110), ombre = false }) then
		return
	end
	k:decor(function()
		for i = 0, 5 do
			local a = i * math.pi / 3 + graine
			k:bloc(V(0.5 * t, 0.12, 2.6 * t), CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.7 * t, -1.1 * t) * CFrame.Angles(0.45, 0, 0), if i % 2 == 0 then FEUILLE else FEUILLE_2)
		end
		if graine % 3 == 0 then
			k:boule(0.35 * t, CFrame.new(p + V(0, 1.5 * t, 0)), FLEUR)
		end
	end)
end

-- Colonne sculptée, entière ou cassée
local function colonne(k: K, p: Vector3, h: number, cassee: boolean)
	k:habiller(if cassee then "TempleRuine" else "TempleColonne", CFrame.new(p), { ech = V(1, if cassee then h / 10 else h / 20, 1) }, function()
		k:dans(CFrame.new(p), function()
			k:bloc(V(6, 1.6, 6), CFrame.new(0, 0.8, 0), PIERRE_2)
			k:cylindre(2, h, CFrame.new(0, h / 2, 0), PIERRE_3)
			k:decor(function()
				for i = 1, math.floor(h / 5) do
					k:cylindre(2.2, 0.7, CFrame.new(0, i * 5, 0), PIERRE_2)
				end
				k:bloc(V(4.4, 0.4, 1), CFrame.new(0, h * 0.55, 0), JADE)
				k:bloc(V(1, 0.4, 4.4), CFrame.new(0, h * 0.55, 0), JADE)
				k:bloc(V(2.4, h * 0.4, 0.4), CFrame.new(0.6, h * 0.7, 2.05), MOUSSE)
			end)
			if cassee then
				k:coin(V(3.4, 2, 3.4), CFrame.new(0, h + 0.6, 0), PIERRE_3)
			else
				k:bloc(V(6, 1.4, 6), CFrame.new(0, h + 0.7, 0), PIERRE_2)
			end
		end)
	end)
end

-- Mur gravé : on court dessus. Des glyphes de jade et un visage de pierre au milieu.
local function mur(k: K, cf: CFrame, long: number, haut: number)
	k:habiller("TempleMur", cf, { ech = V(long / 32, haut / 19.4, 1) }, function()
		k:dans(cf, function()
			k:bloc(V(long, haut, 3), CFrame.new(0, haut / 2, 0), PIERRE)
			k:bloc(V(long + 1.4, 1.6, 4.4), CFrame.new(0, 0.8, 0), PIERRE_2)
			k:bloc(V(long + 1, 1.2, 4), CFrame.new(0, haut + 0.4, 0), PIERRE_2)
			k:decor(function()
				for _, sz in { -1.6, 1.6 } do
					for i = -3, 3 do
						if i ~= 0 then
							local x = i * long / 7.5
							k:bloc(V(3, 3, 0.25), CFrame.new(x, haut * 0.5, sz), PIERRE_3)
							k:bloc(V(1.8, 0.35, 0.3), CFrame.new(x, haut * 0.5 + (i % 2) * 0.7, sz * 1.04), JADE)
							k:bloc(V(0.35, 1.8, 0.3), CFrame.new(x + (i % 3 - 1) * 0.5, haut * 0.5, sz * 1.04), JADE)
						end
					end
					-- visage
					k:bloc(V(5, 7, 0.5), CFrame.new(0, haut * 0.5, sz), PIERRE_3)
					k:bloc(V(1.2, 0.6, 0.4), CFrame.new(-1.2, haut * 0.5 + 1.2, sz * 1.2), JADE)
					k:bloc(V(1.2, 0.6, 0.4), CFrame.new(1.2, haut * 0.5 + 1.2, sz * 1.2), JADE)
					k:bloc(V(0.9, 2.6, 0.8), CFrame.new(0, haut * 0.5 + 0.2, sz * 1.15), PIERRE_2)
					k:bloc(V(3, 0.7, 0.4), CFrame.new(0, haut * 0.5 - 2, sz * 1.2), PIERRE_2)
					k:bloc(V(6, 1.2, 0.8), CFrame.new(0, haut * 0.5 + 3.4, sz * 1.1), OR)
				end
				for i = 0, 6 do
					local l = 2 + (i * 7 % 5) * 1.4
					k:bloc(V(1.2, l, 0.25), CFrame.new(-long / 2 + 2 + i * long / 7, haut - l / 2, if i % 2 == 0 then 1.65 else -1.65), MOUSSE)
				end
			end)
		end)
	end)
end

local function cascade(k: K, cf: CFrame, large: number, haut: number)
	k:dans(cf, function()
		k:decor(function()
			k:bloc(V(large, haut, 1.2), CFrame.new(0, haut / 2, 0), EAU)
			for i = -3, 3 do
				local filet = k:bloc(V(large * 0.07, haut, 0.4), CFrame.new(i * large * 0.14, haut / 2, 0.7), ECUME)
				k:animer(filet, "Clignote", { Periode = 0.9 + math.abs(i) * 0.13, Faible = 0.72 })
			end
			k:bloc(V(large + 2, 1.4, 5), CFrame.new(0, 0.4, 2), ECUME)
		end)
		k:particules(V(large, 1, 4), CFrame.new(0, 1, 2), {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Rate = 18,
			Lifetime = NumberRange.new(1, 2),
			Speed = NumberRange.new(2, 6),
			Size = NumberSequence.new(3, 7),
			Transparency = NumberSequence.new(0.75, 1),
			Color = ColorSequence.new(Color3.fromRGB(235, 248, 255)),
		})
	end)
end

-- Cabane sur pilotis : on joue dessus, dessous et sur son toit
local function cabane(k: K, cf: CFrame, h: number)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:modele("TemplePilotis", cf * CFrame.new(sx * 10, 0, sz * 8), { ech = V(1, h / 24, 1) })
		end
	end
	k:habiller("TempleCabane", cf * CFrame.new(0, h, 0), { B = Color3.fromRGB(255, 196, 90) }, function()
		k:dans(cf, function()
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					k:bloc(V(1.8, h + 11, 1.8), CFrame.new(sx * 10, (h + 11) / 2, sz * 8), ECORCE)
				end
			end
			k:bloc(V(26, 1.4, 21), CFrame.new(0, h - 0.7, 0), BOIS)
			k:bloc(V(20, 6, 0.8), CFrame.new(0, h + 3, 8.6), BOIS)
			k:bloc(V(0.8, 3, 15), CFrame.new(10.6, h + 1.5, 0), BOIS)
			k:bloc(V(28, 1, 23), CFrame.new(0, h + 11.5, 0), PAILLE)
			k:decor(function()
				k:coin(V(28, 6, 11.5), CFrame.new(0, h + 15, 5.75) * CFrame.Angles(0, math.pi, 0), PAILLE)
				k:coin(V(28, 6, 11.5), CFrame.new(0, h + 15, -5.75), PAILLE)
				for q = -4, 4 do
					k:bloc(V(0.2, 0.1, 21), CFrame.new(q * 2.9, h + 0.03, 0), ECORCE)
				end
				for _, sx in { -10, 10 } do
					k:boule(0.8, CFrame.new(sx, h + 8.4, -9), S(255, 196, 90, M.Neon))
				end
			end)
			k:lumiere(V(0, h + 8, 0), Color3.fromRGB(255, 190, 100), 30, 1.4)
		end)
	end)
end

local function pontCorde(k: K, a: Vector3, b: Vector3)
	local cf = CFrame.lookAt((a + b) / 2, b)
	local l = (b - a).Magnitude
	k:cacher(k:repeter("TemplePont", cf, l, 7.2, 7.2), function()
	k:dans(cf, function()
		k:bloc(V(6, 0.7, l), CFrame.new(0, -0.35, 0), BOIS)
		k:decor(function()
			for q = 0, math.floor(l / 2.4) do
				k:bloc(V(6.4, 0.2, 1.4), CFrame.new(0, 0.05, -l / 2 + 1 + q * 2.4), ECORCE)
			end
			for _, sx in { -3.1, 3.1 } do
				k:bloc(V(0.3, 0.3, l), CFrame.new(sx, 3, 0), PAILLE)
			end
		end)
	end)
	end)
end

-- Rampe : un escalier de pierre posé sur une pente (cf : centre)
local function rampe(k: K, taille: Vector3, cf: CFrame, s: Kit.Style)
	k:habiller("TempleRampe", cf, { ech = V(taille.X / 16, taille.Y / 8, taille.Z / 32) }, function()
		k:coin(taille, cf, s)
	end)
end

-- Un degré de pyramide : murs sculptés tout autour, dallage dessus (y : son pied)
local function degre(k: K, x: number, y: number, z: number, large: number, haut: number, long: number): boolean
	k:carreler("TempleSol", CFrame.new(x, y + haut, z), large, long)
	return k:murer({ "TempleFacade" }, CFrame.new(x, y, z), large, haut, long, Vector2.new(16, 10))
end

-- Bloc tombé d'un mur (cf : son centre)
local function gravat(k: K, taille: Vector3, cf: CFrame, s: Kit.Style)
	k:habiller("TempleBloc", cf * CFrame.new(0, -taille.Y / 2, 0), { ech = V(taille.X / 6.8, taille.Y / 4.7, taille.Z / 4.8) }, function()
		k:bloc(taille, cf, s)
	end)
end

-- Le deuxième cercle de la carte : petites pyramides, village, aqueduc, statue, grands arbres
local function jungle(k: K, i: number)
	-- petite pyramide dans l'angle, avec son obélisque
	k:dans(CFrame.new(188, 0, 188), function()
		k:bloc(V(58, 10, 58), CFrame.new(0, 5, 0), PIERRE)
		k:bloc(V(40, 9, 40), CFrame.new(0, 14.5, 0), PIERRE_3)
		k:bloc(V(24, 8, 24), CFrame.new(0, 23, 0), PIERRE)
		local sculptee = degre(k, 0, 0, 0, 58, 10.05, 58)
		degre(k, 0, 10, 0, 40, 9.05, 40)
		degre(k, 0, 19, 0, 24, 8.05, 24)
		rampe(k, V(12, 27, 34), CFrame.new(0, 13.5, -29), PIERRE_2)
		rampe(k, V(12, 10, 20), CFrame.new(-39, 5, 14) * CFrame.Angles(0, math.pi / 2, 0), PIERRE_2)
		k:habiller("TempleObelisque", CFrame.new(0, 27, 5), { B = OR.couleur }, function()
			k:bloc(V(4, 15, 4), CFrame.new(0, 34.5, 5), JADE_MAT)
		end)
		k:decor(function()
			if sculptee then
				return
			end
			k:bloc(V(59, 1, 59), CFrame.new(0, 9.55, 0), PIERRE_2)
			k:bloc(V(41, 1, 41), CFrame.new(0, 18.55, 0), PIERRE_2)
			k:bloc(V(25, 1, 25), CFrame.new(0, 26.55, 0), PIERRE_2)
			k:bloc(V(4.3, 0.6, 4.3), CFrame.new(0, 38, 5), OR)
			k:bloc(V(4.3, 0.6, 4.3), CFrame.new(0, 33, 5), JADE)
			for q = -2, 2 do
				k:bloc(V(4, 4, 0.4), CFrame.new(q * 10, 5, -29.1), PIERRE_3)
				k:bloc(V(2, 0.5, 0.5), CFrame.new(q * 10, 5.6, -29.2), JADE)
				k:bloc(V(0.4, 4, 4), CFrame.new(-29.1, 5, q * 10), PIERRE_3)
				k:bloc(V(0.5, 0.5, 2), CFrame.new(-29.2, 5.6, q * 10), OR)
			end
			k:bloc(V(0.5, 8, 12), CFrame.new(-29, 6, -20), MOUSSE)
		end)
		k:apparition(V(-24, 10, 24))
		k:soin(V(0, 27, -6))
		k:trampoline(V(-24, 10, -14), 124, V(-1, 0, -1), 46)
		k:remonter(V(-38, 0, -20), V(1, 0, 0), 10, 9)
		k:grappin(V(0, 62, 0))
		k:lumiere(V(0, 34, 0), Color3.fromRGB(80, 255, 180), 40, 1.8)
	end)
	-- le village perché : trois cabanes et des ponts de corde
	cabane(k, CFrame.new(108, 0, 206), 13)
	cabane(k, CFrame.new(60, 0, 190) * CFrame.Angles(0, 0.4, 0), 17)
	cabane(k, CFrame.new(62, 0, 146) * CFrame.Angles(0, -0.3, 0), 11)
	pontCorde(k, V(95, 13, 203), V(72.6, 17, 192))
	pontCorde(k, V(61, 17, 180), V(62, 11, 156))
	rampe(k, V(8, 11, 22), CFrame.new(84, 5.5, 146) * CFrame.Angles(0, -math.pi / 2, 0), BOIS)
	k:remonter(V(108, 0, 184), V(0, 0, 1), 13, 11)
	k:remonter(V(40, 0, 192), V(1, 0, 0), 17, 9)
	k:apparition(V(120, 0, 160))
	-- l'arche au-dessus du chemin, et l'aqueduc : de longs murs pour courir
	k:habiller("TempleArche", CFrame.new(0, 0, 158), nil, function()
	for _, sx in { -1, 1 } do
		k:bloc(V(7, 27.6, 8), CFrame.new(sx * 14.5, 11, 158), PIERRE)
		k:decor(function()
			k:bloc(V(7.6, 1, 8.6), CFrame.new(sx * 14.5, 14, 158), OR)
			k:bloc(V(3, 5, 0.4), CFrame.new(sx * 14.5, 8, 153.9), JADE)
		end)
	end
	k:bloc(V(40, 6, 9), CFrame.new(0, 27.8, 158), PIERRE_3)
	k:decor(function()
		k:bloc(V(8, 6.4, 1), CFrame.new(0, 28, 153.4), PIERRE_2)
		k:bloc(V(1.6, 0.8, 0.5), CFrame.new(-1.8, 28.8, 152.8), JADE)
		k:bloc(V(1.6, 0.8, 0.5), CFrame.new(1.8, 28.8, 152.8), JADE)
	end)
	end)
	k:grappin(V(0, 50, 158))
	mur(k, CFrame.new(150, 0, 96) * CFrame.Angles(0, math.pi / 2, 0), 48, 20)
	mur(k, CFrame.new(206, 0, 126), 44, 22)
	mur(k, CFrame.new(150, 0, 128) * CFrame.Angles(0, 0.5, 0), 30, 16)
	mur(k, CFrame.new(41, 0, 220) * CFrame.Angles(0, math.pi / 2, 0), 30, 18)
	-- la tête de pierre géante, à moitié enterrée
	k:dans(CFrame.new(214, 0, 66) * CFrame.Angles(0, -math.pi / 2 + 0.3, 0), function()
		k:habiller("TempleTete", CFrame.identity, nil, function()
		k:bloc(V(22, 24, 20), CFrame.new(0, 11, 0), PIERRE_2)
		k:bloc(V(26, 5, 23), CFrame.new(0, 25, 0), PIERRE_3)
		k:decor(function()
			for _, sx in { -5, 5 } do
				k:bloc(V(5, 2.6, 0.8), CFrame.new(sx, 16, -10.2), S(40, 36, 32, M.Slate))
				k:bloc(V(2, 1.4, 0.6), CFrame.new(sx, 16, -10.6), JADE)
				k:bloc(V(3, 12, 6), CFrame.new(sx * 2.4, 13, 0), PIERRE)
			end
			k:bloc(V(4, 8, 2.6), CFrame.new(0, 13, -10.6), PIERRE_3)
			k:bloc(V(12, 2.4, 1), CFrame.new(0, 6.4, -10.2), S(40, 36, 32, M.Slate))
			k:bloc(V(27, 1, 24), CFrame.new(0, 27.6, 0), MOUSSE)
		end)
		end)
	end)
	k:remonter(V(200, 0, 78), V(1, 0, -0.8), 28, 11)
	k:grappin(V(190, 56, 90))
	k:trampoline(V(140, 0, 60), 122, V(-1, 0, 0), 54)
	-- colonnes, blocs tombés, arbres et plantes
	colonne(k, V(128, 0, 132), 18, false)
	colonne(k, V(176, 0, 112), 12, true)
	colonne(k, V(132, 0, 230), 20, false)
	colonne(k, V(230, 0, 128), 9, true)
	for q, c in { { 170, 76 }, { 134, 184 }, { 226, 152 }, { 92, 232 }, { 158, 44 }, { 62, 238 } } do
		gravat(k, V(7, 4 + q % 3, 5), CFrame.new(c[1], (4 + q % 3) / 2, c[2]) * CFrame.Angles(0, q * 0.7, 0), if q % 2 == 0 then PIERRE else PIERRE_2)
	end
	for q, c in { { 236, 236 }, { 150, 232 }, { 236, 178 }, { 180, 40 }, { 236, 96 }, { 86, 170 }, { 38, 243 } } do
		arbre(k, V(c[1], 0, c[2]), 56 + q * 13 % 24, 60 + i * 10 + q)
	end
	for q = 0, 12 do
		local a = q * 2.4
		fougere(k, V(170 + math.cos(a) * (20 + q * 2.6), 0, 130 + math.sin(a) * (18 + q * 2.6)), 1.1 + q % 3 * 0.4, q + i)
	end
	k:cable(V(150, 20, 96), V(108, 24, 200), 5, 0.4, FEUILLE)
end

local Temple = {
	id = "Temple",
	nom = "Temple perdu",
	description = "Une grande jungle : la pyramide, ses ruines, un village perché et un passage secret.",
	accent = Color3.fromRGB(60, 230, 160),
	vide = -40,
	gravite = 196.2,
	lumiere = {
		ClockTime = 15.2,
		Brightness = 2.1,
		ExposureCompensation = -0.1,
		Ambient = Color3.fromRGB(108, 116, 104),
		OutdoorAmbient = Color3.fromRGB(136, 144, 130),
		ColorShift_Top = Color3.fromRGB(255, 226, 170),
		ColorShift_Bottom = Color3.fromRGB(60, 110, 70),
		etoiles = 0,
		brume = { Density = 0.17, Offset = 0.1, Color = Color3.fromRGB(200, 220, 200), Decay = Color3.fromRGB(120, 150, 120), Glare = 0, Haze = 0.9 },
		teinte = Color3.fromRGB(255, 250, 238),
	},
}

function Temple.construire(k: K)
	k.couleurs = { A = JADE.couleur, B = Color3.fromRGB(255, 196, 80), C = Color3.fromRGB(255, 220, 150) }
	-- Le sol de la clairière, les bassins et les chemins
	k:bloc(V(540, 6, 540), CFrame.new(0, -5.4, 0), TERRE)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:bloc(V(222, 2.4, 222), CFrame.new(144, -1.2, 144), HERBE)
			k:bloc(V(22, 2.4, 218), CFrame.new(0, -1.2, 146), PIERRE)
			local dalles = k:carreler("TempleSol", CFrame.new(0, 0, 146), 22, 218, 22)
			k:decor(function()
				for q = 0, if dalles then -1 else 26 do
					k:bloc(V(20 - q % 3, 0.08, 0.4), CFrame.new(0, 0.03, 42 + q * 8), PIERRE_2)
				end
				for _, sx in { -1, 1 } do
					k:bloc(V(1.4, 0.8, 218), CFrame.new(sx * 11.4, 0.1, 146), PIERRE_3)
					-- rigoles d'eau de chaque côté du chemin
					k:bloc(V(21, 0.4, 218), CFrame.new(sx * 22, -0.9, 146), EAU)
				end
			end)
		end)
	end

	-- La pyramide : cinq degrés, un tunnel en croix au rez-de-chaussée
	local degres = { { 78, 12 }, { 62, 9 }, { 46, 9 }, { 32, 9 } }
	-- le socle : le tunnel est au même niveau que les chemins (2 centièmes plus bas, pour ne pas scintiller)
	k:bloc(V(78, 2.38, 78), CFrame.new(0, -1.21, 0), PIERRE)
	-- premier degré : quatre blocs, avec le tunnel en croix entre eux
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:bloc(V(32, 12, 32), CFrame.new(sx * 23, 6, sz * 23), PIERRE)
		end
	end
	k:bloc(V(78, 1.4, 78), CFrame.new(0, 12.7, 0), PIERRE_2)
	k:carreler("TempleSol", CFrame.new(0, 13.4, 0), 78, 78, 26)
	k:carreler("TempleSol", CFrame.new(0, -0.02, 0), 78, 78, 26)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			for _, sx in { -1, 1 } do -- les murs du premier degré, puis ceux du tunnel
				k:tapisser({ "TempleFacade" }, CFrame.new(sx * 23.5, 0, 39), 31, 13.4, Vector2.new(16, 13))
				k:tapisser({ "TempleFacade" }, CFrame.new(sx * 7, 0, 23) * CFrame.Angles(0, -sx * math.pi / 2, 0), 32, 12, Vector2.new(16, 12), { ech = V(1, 1, 0.5) })
			end
		end)
	end
	k:decor(function()
		for i = 0, 3 do
			k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
				if k:modele("TempleGueule", CFrame.new(0, 0, 39.6)) then
					return
				end
				-- entrée du tunnel : une gueule de pierre
				k:bloc(V(18, 3, 2), CFrame.new(0, 11.4, 39.6), PIERRE_3)
				k:bloc(V(3, 12, 2), CFrame.new(-8.6, 6, 39.6), PIERRE_3)
				k:bloc(V(3, 12, 2), CFrame.new(8.6, 6, 39.6), PIERRE_3)
				for q = -2, 2 do
					k:coin(V(1.8, 1, 2.4), CFrame.new(q * 2.6, 8.8, 39.8) * CFrame.Angles(math.pi / 2, 0, 0), OR)
				end
				k:bloc(V(3, 1.4, 0.6), CFrame.new(-4.4, 13.4, 40.4), JADE)
				k:bloc(V(3, 1.4, 0.6), CFrame.new(4.4, 13.4, 40.4), JADE)
				-- glyphes dans le tunnel
				for q = 0, 3 do
					k:bloc(V(0.3, 2.4, 1.6), CFrame.new(6.9, 5, 14 + q * 6), JADE)
					k:bloc(V(0.3, 2.4, 1.6), CFrame.new(-6.9, 5, 14 + q * 6), JADE)
				end
				k:bloc(V(78.6, 0.8, 0.8), CFrame.new(0, 13.6, 39), PIERRE_3)
			end)
		end
	end)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:lumiere(V(0, 8, 26), Color3.fromRGB(70, 255, 180), 24, 1.8)
		end)
	end
	-- la salle au centre du tunnel
	k:soin(V(0, 0, 0))
	k:lumiere(V(0, 9, 0), Color3.fromRGB(255, 200, 110), 22, 2)

	local y = 13.4
	for d = 2, 4 do
		local l, h = degres[d][1], degres[d][2]
		k:bloc(V(l, h, l), CFrame.new(0, y + h / 2, 0), if d % 2 == 0 then PIERRE else PIERRE_3)
		local sculpte = degre(k, 0, y, 0, l, h, l)
		k:decor(function()
			if sculpte then
				return
			end
			k:bloc(V(l + 1.2, 1, l + 1.2), CFrame.new(0, y + h - 0.45, 0), PIERRE_2)
			for i = 0, 3 do
				k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
					local n = math.floor(l / 9)
					for q = 0, n do
						local x = -l / 2 + 3 + q * (l - 6) / n
						if math.abs(x) > 8 then
							k:bloc(V(3, h * 0.5, 0.5), CFrame.new(x, y + h * 0.45, l / 2 + 0.1), PIERRE_2)
							k:bloc(V(1.4, h * 0.14, 0.6), CFrame.new(x, y + h * 0.45, l / 2 + 0.2), if q % 2 == 0 then JADE else OR)
						end
					end
					k:bloc(V(5, h * 0.7, 0.4), CFrame.new(l * 0.38, y + h * 0.6, l / 2 + 0.2), MOUSSE)
				end)
			end
		end)
		y += h
	end
	local sommet = y -- 40,4
	-- Les deux grands escaliers (des rampes, pour courir et glisser), et leurs serpents de pierre
	for i = 0, 1 do
		k:dans(CFrame.Angles(0, i * math.pi, 0), function()
			local bas, haut = V(0, 13.4, 0), V(0, sommet, 0)
			local long = 46
			-- du haut du premier degré (z = 37) jusqu'au sommet (z = 16)
			rampe(k, V(13, sommet - 13.4, 23), CFrame.new(0, (bas.Y + haut.Y) / 2, 16 + 11.5) * CFrame.Angles(0, math.pi, 0), PIERRE_2)
			-- du sol au premier degré, de chaque côté de l'entrée
			for _, sx in { -1, 1 } do
				rampe(k, V(12, 13.4, 24), CFrame.new(sx * 20, 6.7, 39 + 12) * CFrame.Angles(0, math.pi, 0), PIERRE_2)
			end
			k:decor(function()
				for q = 0, 12 do
					local t = q / 12
					k:bloc(V(12.6, 0.3, 0.5), CFrame.new(0, 13.6 + t * (sommet - 13.4), 39 - t * 23), PIERRE_3)
				end
				for _, sx in { -1, 1 } do
					local a, b = V(sx * 7.2, 14.4, 39.5), V(sx * 7.2, sommet + 1, 16)
					k:barre(a, b, 1.8, PIERRE_3)
					k:barre(a + V(0, 1, 0), b + V(0, 1, 0), 0.4, JADE)
					k:habiller("TempleSerpent", CFrame.new(a + V(sx * 0.9, -1, -0.6)), nil, function()
						k:bloc(V(3.2, 3, 4.4), CFrame.new(a + V(0, 0.4, 1.4)), PIERRE_3)
						k:bloc(V(3.4, 0.7, 0.7), CFrame.new(a + V(0, 1.2, 2.6)), JADE)
					end)
				end
			end)
			local _ = long
		end)
	end
	-- Le sanctuaire au sommet et sa relique
	k:habiller("TempleSanctuaire", CFrame.new(0, sommet, 0), nil, function()
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:bloc(V(3, 12, 3), CFrame.new(sx * 11, sommet + 6, sz * 11), PIERRE_3)
			k:decor(function()
				k:bloc(V(3.3, 0.6, 3.3), CFrame.new(sx * 11, sommet + 8, sz * 11), OR)
			end)
		end
	end
	k:bloc(V(28, 2, 28), CFrame.new(0, sommet + 13, 0), PIERRE_2)
	k:bloc(V(18, 2, 18), CFrame.new(0, sommet + 15, 0), PIERRE_3)
	k:cylindre(3, 1.6, CFrame.new(0, sommet + 0.8, 0), JADE_MAT)
	k:decor(function()
		k:anneau(9, 0.5, 0.12, CFrame.new(0, sommet + 0.08, 0), JADE, 28)
		k:anneau(7.4, 0.25, 0.12, CFrame.new(0, sommet + 0.08, 0), OR, 28)
	end)
	end)
	k:decor(function()
		local relique = k:groupe("Relique", CFrame.new(0, sommet + 6, 0), function()
			if k:modele("TempleRelique", CFrame.new(0, sommet + 6, 0)) then
				return
			end
			k:dans(CFrame.new(0, sommet + 6, 0), function()
				k:bloc(V(2.2, 2.2, 2.2), CFrame.Angles(math.rad(45), 0, math.rad(35)), JADE)
				k:anneau(2.8, 0.3, 0.3, CFrame.Angles(0.5, 0, 0), OR, 16)
				k:anneau(3.5, 0.25, 0.25, CFrame.Angles(-0.4, 0, 0.6), OR, 18)
			end)
		end)
		k:animer(relique, "Tourne", { Vitesse = 0.9 })
		k:animer(relique, "Flotte", { Hauteur = 0.8, Vitesse = 1.4 })
	end)
	k:lumiere(V(0, sommet + 6, 0), Color3.fromRGB(80, 255, 180), 34, 2.4)
	k:grappin(V(0, sommet + 28, 0))

	-- Les quatre coins : ruines, colonnes, murs gravés, trampolines
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			mur(k, CFrame.new(60, 0, 34) * CFrame.Angles(0, math.pi / 2, 0), 32, 18)
			mur(k, CFrame.new(34, 0, 72), 34, 20)
			mur(k, CFrame.new(98, 0, 62) * CFrame.Angles(0, math.rad(60), 0), 30, 22)
			-- plateforme en ruine
			k:bloc(V(26, 8, 22), CFrame.new(84, 4, 92), PIERRE_2)
			k:bloc(V(27, 1, 23), CFrame.new(84, 8.4, 92), PIERRE_3)
			degre(k, 84, 0, 92, 26.4, 8.9, 22.4)
			rampe(k, V(10, 8.9, 16), CFrame.new(84, 4.45, 73), PIERRE)
			colonne(k, V(74, 8.9, 100), 13, false)
			colonne(k, V(94, 8.9, 100), if i % 2 == 0 then 8 else 13, i % 2 == 0)
			colonne(k, V(52, 0, 98), 20, i % 2 == 1)
			colonne(k, V(104, 0, 40), 24, false)
			k:apparition(V(84, 8.9, 92))
			k:apparition(V(0, 0, 112))
			k:trampoline(V(58, 0, 58), 128, V(-1, 0, -1), 26)
			k:trampoline(V(18, 0, 104), 118, V(1, 0, -0.2), 30)
			k:trampoline(V(30, 13.4, 30), 96, V(-1, 0, -1), 14)
			k:grappin(V(72, 50, 72))
			k:grappin(V(0, 44, 78))
			if i % 2 == 0 then
				k:soin(V(110, 0, 92))
			end
			-- blocs tombés
			gravat(k, V(6, 3.4, 4), CFrame.new(44, 1.7, 52) * CFrame.Angles(0, 0.5, 0), PIERRE)
			gravat(k, V(5, 4, 5), CFrame.new(76, 2, 52) * CFrame.Angles(0, 1.1, 0), PIERRE_2)
			-- grands arbres et plantes
			arbre(k, V(112, 0, 112), 66, 10 + i)
			arbre(k, V(46, 0, 116), 54, 20 + i)
			arbre(k, V(116, 0, 66), 60, 30 + i)
			for q = 0, 11 do
				local a = q * 2.4
				fougere(k, V(76 + math.cos(a) * (12 + q * 3), 0, 66 + math.sin(a) * (10 + q * 3.4)), 1 + q % 3 * 0.35, q + i)
			end
			-- lianes tendues entre la pyramide et les arbres
			k:cable(V(38, 14, 38), V(74, 24, 100), 5, 0.4, FEUILLE)
		end)
	end

	k:autour(4, function(i)
		jungle(k, i)
	end)
	k:limites(249, -10, 320)

	-- Falaises autour, avec quatre cascades
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			for q = -11, 11 do
				local h = 60 + (q * 23 + i * 11) % 40
				local roche = if q % 2 == 0
					then k:modele("TempleFalaise", CFrame.new(q * 21, -5, 266) * CFrame.Angles(0, math.pi, 0), { ech = V(1.86, (h + 8) / 70, 1.1), ombre = false })
					else k:modele("TempleFalaise", CFrame.new(q * 21, -8, 271) * CFrame.Angles(0, math.pi, 0), { ech = V(1.1, (h + 16) / 70, 1), ombre = false })
				k:cacher(roche, function()
					k:bloc(V(if q % 2 == 0 then 42 else 24, h, 26), CFrame.new(q * 21, h / 2 - 5, if q % 2 == 0 then 271.5 else 277.5), FALAISE)
				end)
				k:decor(function()
					if roche then
						return
					end
					k:bloc(V(25, 3, 27), CFrame.new(q * 21, h - 4, 265 + (q % 2) * 5), MOUSSE)
					k:bloc(V(5, h * 0.4, 1), CFrame.new(q * 21 + 5, h * 0.72, 251.4), FEUILLE)
					k:bloc(V(30, 14, 22), CFrame.new(q * 21, h + 4, 280) * CFrame.Angles(0.1, q, 0.1), if q % 2 == 0 then FEUILLE else FEUILLE_2)
				end)
			end
			cascade(k, CFrame.new(-24, -1, 250.5) * CFrame.Angles(0, math.pi, 0), 13, 58)
			cascade(k, CFrame.new(24, -1, 250.5) * CFrame.Angles(0, math.pi, 0), 13, 58)
		end)
	end
	k:particules(V(440, 40, 440), CFrame.new(0, 22, 0), { -- pollen dans la lumière
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 90,
		Lifetime = NumberRange.new(5, 9),
		Speed = NumberRange.new(0.4, 1.6),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new(0.2),
		Color = ColorSequence.new(Color3.fromRGB(255, 246, 190)),
		LightEmission = 0.8,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	})
end

return Temple
