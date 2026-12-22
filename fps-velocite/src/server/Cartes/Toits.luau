--!strict
-- 🌃 LES TOITS DE NÉO-CITÉ
-- Vingt-cinq toits au-dessus d'une ville où l'on peut aussi se battre : en bas, les rues ;
-- en haut, les panneaux publicitaires et les passerelles. On tombe ? Un trampoline et on remonte.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BETON = S(158, 148, 142, M.Concrete)
local BETON_CLAIR = S(206, 190, 168, M.Concrete)
local TOIT = S(150, 136, 128, M.Slate)
local METAL = S(150, 118, 88, M.DiamondPlate)
local ACIER = S(92, 88, 98, M.Metal)
local FACADE = S(178, 106, 80, M.Brick)
local VERRE = S(60, 120, 170, M.Glass, 0.35, 0.2)
local ROUILLE = S(120, 72, 48, M.CorrodedMetal)
local CYAN = S(36, 214, 196, M.Neon)
local ROSE = S(255, 104, 72, M.Neon)
local JAUNE = S(255, 190, 84, M.Neon)
local VIOLET = S(255, 140, 60, M.Neon)
local VERT = S(90, 220, 160, M.Neon)
local ORANGE = S(255, 120, 30, M.Neon)
local BLANC = S(255, 236, 206, M.Neon)
local NEONS = { CYAN, ROSE, JAUNE, VIOLET, VERT, ORANGE }

type K = Kit.Kit

-- Couverts : bac à fleurs en briques et armoire technique (cf : centre du bloc)
local function muret(k: K, taille: Vector3, cf: CFrame)
	k:habiller("ToitsMuret", cf * CFrame.new(0, -taille.Y / 2, 0), { ech = V(taille.X / 10.2, taille.Y / 3, taille.Z / 3.1) }, function()
		k:bloc(taille, cf, BETON)
	end)
end
local function armoire(k: K, taille: Vector3, cf: CFrame)
	k:habiller("ToitsBloc", cf * CFrame.new(0, -taille.Y / 2, 0), { ech = V(taille.X / 4.2, taille.Y / 5.15, taille.Z / 4.2) }, function()
		k:bloc(taille, cf, BETON_CLAIR)
	end)
end
local FENETRE = Color3.fromRGB(255, 196, 122) -- lumière chaude derrière les vitres
local RUE = -34 -- hauteur des rues

-- Un immeuble dont le toit est à la hauteur y ; le dessus est le sol de jeu.
local function immeuble(k: K, x: number, z: number, large: number, long: number, y: number, neon: Kit.Style)
	k:dans(CFrame.new(x, y, z), function()
		local h = y - 1 - RUE
		k:bloc(V(large, h, long), CFrame.new(0, -h / 2 - 1, 0), FACADE)
		k:bloc(V(large + 2, 2, long + 2), CFrame.new(0, -1, 0), TOIT)
		local teintes: Kit.Options = { A = neon.couleur, B = CYAN.couleur, C = FENETRE }
		local habille = k:murer({ "ToitsFacadeC" }, CFrame.new(0, -h - 1, 0), large, 10, long, Vector2.new(20, 10), teintes)
		if habille then
			if h > 25 then
				k:murer({ "ToitsFacadeD" }, CFrame.new(0, -h + 9, 0), large, h - 20, long, Vector2.new(20, 20), teintes)
			end
			k:murer({ "ToitsFacadeA", "ToitsFacadeB" }, CFrame.new(0, -11, 0), large, 9.6, long, Vector2.new(20, 10), teintes)
			k:carreler("ToitsSol", CFrame.identity, large + 2, long + 2)
		end
		k:decor(function()
			-- dalles du toit, corniche et bandes lumineuses de la façade
			for gx = -1, if habille then -2 else 1 do
				k:bloc(V(0.3, 0.06, long), CFrame.new(gx * large / 4, 0.02, 0), ACIER)
				k:bloc(V(large, 0.06, 0.3), CFrame.new(0, 0.02, gx * long / 4), ACIER)
			end
			for _, c in { { large + 2.4, 0.5, 0.5, 0, long / 2 + 1 }, { large + 2.4, 0.5, 0.5, 0, -long / 2 - 1 } } do
				k:bloc(V(c[1], c[2], c[3]), CFrame.new(c[4], 0.05, c[5]), neon)
			end
			for _, sx in { -1, 1 } do
				k:bloc(V(0.5, 0.5, long + 2.4), CFrame.new(sx * (large / 2 + 1), 0.05, 0), neon)
			end
			for i = 1, if habille then 0 else math.floor((h - 6) / 8) do
				local yy = 3 - i * 8
				local fenetre = if (i * 7 + x) % 3 < 1 then S(198, 164, 114, M.Neon) else S(46, 62, 92, M.Neon)
				for _, sx in { -1, 1 } do
					k:bloc(V(0.2, 2.6, long * 0.86), CFrame.new(sx * (large / 2 + 0.05), yy, 0), fenetre)
					k:bloc(V(large * 0.86, 2.6, 0.2), CFrame.new(0, yy, sx * (long / 2 + 0.05)), fenetre)
				end
			end
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					k:bloc(V(1.2, h, 1.2), CFrame.new(sx * large / 2, -h / 2 - 1, sz * long / 2), ACIER)
				end
			end
		end)
	end)
end

-- Climatiseur avec ses ventilateurs qui tournent
local function clim(k: K, cf: CFrame)
	k:habiller("ToitsClim", cf, nil, function()
		k:dans(cf, function()
			k:bloc(V(7, 4, 4.5), CFrame.new(0, 2.3, 0), BETON_CLAIR)
			k:decor(function()
				k:bloc(V(7.4, 0.4, 4.9), CFrame.new(0, 0.2, 0), ACIER)
				for _, sx in { -1.7, 1.7 } do
					k:cylindre(1.5, 0.3, CFrame.new(sx, 4.4, 0), ACIER)
					local g = k:groupe("Ventilo", CFrame.new(sx, 4.6, 0), function()
						k:bloc(V(2.6, 0.1, 0.5), CFrame.new(sx, 4.6, 0), METAL)
						k:bloc(V(0.5, 0.1, 2.6), CFrame.new(sx, 4.6, 0), METAL)
					end)
					k:animer(g, "Tourne", { Vitesse = 9 })
				end
				for i = 0, 4 do
					k:bloc(V(6, 0.2, 0.15), CFrame.new(0, 1 + i * 0.65, 2.3), ACIER)
				end
			end)
		end)
	end)
end

local function citerne(k: K, cf: CFrame)
	k:habiller("ToitsCiterne", cf, nil, function()
		k:dans(cf, function()
			k:cylindre(4, 7, CFrame.new(0, 8.5, 0), ROUILLE)
			k:decor(function()
				k:cylindre(4.3, 0.5, CFrame.new(0, 6, 0), ACIER)
				k:cylindre(4.3, 0.5, CFrame.new(0, 11, 0), ACIER)
				k:cylindre(3, 1, CFrame.new(0, 12.4, 0), ROUILLE)
				for _, sx in { -2.6, 2.6 } do
					k:barre(V(sx, 0, 2.6), V(-sx, 5, 2.6), 0.25, ACIER)
				end
			end)
			for _, sx in { -2.6, 2.6 } do
				for _, sz in { -2.6, 2.6 } do
					k:bloc(V(0.6, 5.2, 0.6), CFrame.new(sx, 2.6, sz), ACIER)
				end
			end
		end)
	end)
end

local function antenne(k: K, cf: CFrame, h: number)
	k:habiller("ToitsAntenne", cf, { ech = V(1, h / 26, 1), A = Color3.fromRGB(255, 70, 50) }, function()
		k:dans(cf, function()
			k:bloc(V(2.4, 1, 2.4), CFrame.new(0, 0.5, 0), BETON)
			k:decor(function()
				k:bloc(V(0.6, h, 0.6), CFrame.new(0, h / 2, 0), ACIER)
				for i = 1, 4 do
					local y = h * i / 5
					k:bloc(V(4.5 - i * 0.7, 0.25, 0.25), CFrame.new(0, y, 0), ACIER)
					k:bloc(V(0.25, 0.25, 4.5 - i * 0.7), CFrame.new(0, y, 0), ACIER)
				end
				local feu = k:boule(0.6, CFrame.new(0, h + 0.4, 0), S(255, 40, 40, M.Neon))
				k:animer(feu, "Clignote", { Periode = 1.6 })
			end)
		end)
	end)
end

-- Abri d'escalier : une petite maison sur le toit, on peut grimper dessus
local function abri(k: K, cf: CFrame, neon: Kit.Style)
	k:habiller("ToitsAbri", cf, { A = neon.couleur, C = FENETRE }, function()
		k:dans(cf, function()
			k:bloc(V(9, 8, 7), CFrame.new(0, 4, 0), BETON)
			k:bloc(V(10, 0.6, 8), CFrame.new(0, 8.3, 0), ACIER)
			k:decor(function()
				k:bloc(V(3.4, 5.8, 0.3), CFrame.new(-1.5, 2.9, 3.55), ACIER)
				k:bloc(V(0.3, 0.3, 0.4), CFrame.new(-0.4, 2.8, 3.8), JAUNE)
				k:bloc(V(3.8, 0.25, 0.4), CFrame.new(-1.5, 6.1, 3.6), neon)
				k:bloc(V(2.2, 2.2, 0.3), CFrame.new(2.4, 4.4, 3.55), VERRE)
			end)
			k:lumiere(V(-1.5, 6, 5), neon.couleur, 16, 1.6)
		end)
	end)
end

-- Panneau publicitaire géant : un mur pour courir, avec une affiche animée de néons
local function panneau(k: K, cf: CFrame, neon: Kit.Style, neon2: Kit.Style, motif: number)
	local affiche = ({ "ToitsArtSaut", "ToitsArtChat", "ToitsArtSoleil" })[motif]
	for _, s in { 0, math.pi } do
		k:modele(affiche, cf * CFrame.Angles(0, s, 0) * CFrame.new(0, 0, 0.9), { ech = V(1.08, 1.08, 1), A = neon2.couleur, B = neon.couleur })
	end
	k:habiller("ToitsPanneau", cf, { B = neon.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(40, 20, 2), CFrame.new(0, 0, 0), S(20, 22, 34, M.SmoothPlastic, 0, 0.1))
			k:decor(function()
				for _, sz in { -1.15, 1.15 } do
					k:bloc(V(40.6, 0.5, 0.4), CFrame.new(0, 10, sz), neon)
					k:bloc(V(40.6, 0.5, 0.4), CFrame.new(0, -10, sz), neon)
					k:bloc(V(0.5, 20.5, 0.4), CFrame.new(20.1, 0, sz), neon)
					k:bloc(V(0.5, 20.5, 0.4), CFrame.new(-20.1, 0, sz), neon)
					if motif == 1 then -- chevrons qui montrent le sens
						for i = -2, 2 do
							k:bloc(V(0.7, 7, 0.2), CFrame.new(i * 6.5, 2.2, sz) * CFrame.Angles(0, 0, 0.7), neon2)
							k:bloc(V(0.7, 7, 0.2), CFrame.new(i * 6.5, -2.2, sz) * CFrame.Angles(0, 0, -0.7), neon2)
						end
					elseif motif == 2 then -- grand œil
						for a = 0, 11 do
							local t = a / 12 * 2 * math.pi
							k:bloc(V(3.4, 0.6, 0.2), CFrame.new(math.cos(t) * 9, math.sin(t) * 5, sz) * CFrame.Angles(0, 0, math.atan2(math.cos(t) * 5, -math.sin(t) * 9)), neon2)
						end
						k:cylindre(2.6, 0.2, CFrame.new(0, 0, sz) * CFrame.Angles(math.pi / 2, 0, 0), neon2)
					else -- barres d'égaliseur
						for i = -8, 8 do
							local h = 3 + math.abs(math.sin(i * 1.7)) * 11
							local b = k:bloc(V(1.3, h, 0.2), CFrame.new(i * 2.1, -8.5 + h / 2, sz), if i % 2 == 0 then neon2 else neon)
							k:animer(b, "Clignote", { Periode = 1.5 + math.abs(i) * 0.17 })
						end
					end
				end
			end)
			k:lumiere(V(0, 0, 6), neon.couleur, 34, 1.5)
			k:lumiere(V(0, 0, -6), neon.couleur, 34, 1.5)
		end)
	end)
end

local function passerelle(k: K, a: Vector3, b: Vector3)
	local cf = CFrame.lookAt((a + b) / 2, b)
	local l = (b - a).Magnitude
	k:cacher(k:repeter("ToitsPasserelle", cf, l, 8, 8), function()
	k:dans(cf, function()
		k:bloc(V(7, 0.8, l), CFrame.new(0, -0.4, 0), METAL)
		k:decor(function()
			for _, sx in { -3.4, 3.4 } do
				k:bloc(V(0.25, 0.25, l), CFrame.new(sx, 3, 0), ACIER)
				k:bloc(V(0.2, 0.2, l), CFrame.new(sx, 0.1, 0), CYAN)
				for i = 0, math.floor(l / 6) do
					k:bloc(V(0.25, 3, 0.25), CFrame.new(sx, 1.5, -l / 2 + i * 6 + 0.5), ACIER)
				end
			end
			for i = 0, math.floor(l / 8) do
				k:bloc(V(6.4, 0.6, 0.6), CFrame.new(0, -1.1, -l / 2 + i * 8 + 1), ACIER)
			end
		end)
	end)
	end)
end

local function voitureGaree(k: K, cf: CFrame, couleur: Kit.Style)
	k:habiller("ToitsVoiture", cf, { A = Color3.fromRGB(255, 70, 50), C = Color3.fromRGB(255, 240, 210) }, function()
		k:dans(cf, function()
			k:bloc(V(5.4, 2.4, 12), CFrame.new(0, 1.4, 0), couleur)
			k:bloc(V(4.6, 1.8, 6), CFrame.new(0, 3.5, 0.6), VERRE)
			k:decor(function()
				k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, -6.05), BLANC)
				k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, 6.05), S(255, 40, 40, M.Neon))
			end)
		end)
	end)
end

-- Ce qu'il y a sur les toits du deuxième cercle : quatre ambiances différentes
local function decorToit(k: K, genre: number, neon: Kit.Style)
	if genre == 0 then -- jardin suspendu
		for _, sx in { -1, 1 } do
			k:habiller("ToitsJardin", CFrame.new(sx * 9, 0, 0), nil, function()
			k:bloc(V(4, 2, 18), CFrame.new(sx * 9, 1, 0), BETON)
			k:decor(function()
				for q = -2, 2 do
					k:boule(1.9, CFrame.new(sx * 9, 3, q * 3.6), S(46, 128 + q * 12, 74, M.LeafyGrass))
				end
				k:bloc(V(4.2, 0.2, 18.2), CFrame.new(sx * 9, 1.8, 0), VERT)
			end)
			end)
		end
	elseif genre == 1 then -- panneaux solaires
		for q = -1, 1 do
			k:habiller("ToitsSolaire", CFrame.new(2, 2, q * 9), nil, function()
				k:coin(V(16, 4, 6), CFrame.new(2, 2, q * 9), S(20, 40, 96, M.Glass, 0, 0.3))
				k:decor(function()
					k:bloc(V(16.2, 0.3, 0.3), CFrame.new(2, 4, q * 9 + 3), CYAN)
				end)
			end)
		end
	elseif genre == 2 then
		clim(k, CFrame.new(-8, 0, 6))
		clim(k, CFrame.new(-8, 0, -4))
		abri(k, CFrame.new(9, 0, 8) * CFrame.Angles(0, math.pi, 0), neon)
	else
		citerne(k, CFrame.new(9, 0, 9))
		muret(k, V(10, 3, 3), CFrame.new(-6, 1.5, 2) * CFrame.Angles(0, 0.7, 0))
		armoire(k, V(4, 5, 4), CFrame.new(8, 2.5, -8))
	end
end

-- Les rues, seize immeubles de plus et les chemins pour remonter
local function ville(k: K)
	k:bloc(V(480, 4, 480), CFrame.new(0, RUE - 2, 0), S(96, 88, 96, M.Asphalt))
	k:carreler("ToitsRueSol", CFrame.new(0, RUE, 0), 480, 480)
	local grands = { { 12, 20, 4, 26 }, { -4, 16, 22, 8 }, { 24, 2, 12, 18 }, { 8, 28, -2, 14 } }
	k:autour(4, function(i)
		local h = grands[i + 1]
		local neon = NEONS[i + 1]
		local neon2 = NEONS[(i + 3) % 6 + 1]
		for q, b in { { 0, 168, 52, 40 }, { 88, 170, 36, 38 }, { -88, 170, 38, 36 }, { 174, 174, 46, 46 } } do
			local y = h[q]
			immeuble(k, b[1], b[2], b[3], b[4], y, if q % 2 == 0 then neon2 else neon)
			k:dans(CFrame.new(b[1], y, b[2]), function()
				decorToit(k, (q + i) % 4, if q % 2 == 0 then neon else neon2)
				k:lumiere(V(0, 9, 0), if q % 2 == 0 then neon2.couleur else neon.couleur, 40, 1.4)
				if q == 1 or q == 4 then
					k:apparition(V(0, 0, -15))
				elseif q == 2 then
					k:soin(V(0, 0, 15))
				end
				k:trampoline(V(-b[3] / 2 + 6, 0, -b[4] / 2 + 6), 122, V(-1, 0, -0.7), 42)
			end)
			-- au pied de l'immeuble, un trampoline pour remonter
			k:remonter(V(b[1] + b[3] / 2 + 11, RUE, b[2]), V(-1, 0, 0), y - RUE)
			k:grappin(V(b[1] - 20, y + 34, b[2] - 34))
		end
		-- passerelles et panneaux entre les deux cercles
		passerelle(k, V(8, ({ 9, -7, 15, 2 })[i + 1] - 0.05, 103.5), V(8, h[1] - 0.05, 147.5))
		panneau(k, CFrame.new(44, 14, 128) * CFrame.Angles(0, math.rad(90), 0), neon, neon2, i % 3 + 1)
		panneau(k, CFrame.new(-44, 10, 128) * CFrame.Angles(0, math.rad(60), 0), neon2, neon, (i + 1) % 3 + 1)
		panneau(k, CFrame.new(130, 16, 130) * CFrame.Angles(0, math.rad(45), 0), neon, neon2, (i + 2) % 3 + 1)
		k:decor(function()
			for _, p in { V(44, 0, 128), V(-44, 0, 128), V(130, 0, 130) } do
				k:bloc(V(1.2, 40, 1.2), CFrame.new(p.X, RUE + 20, p.Z), ACIER)
			end
		end)
		-- au pied des immeubles du centre
		k:remonter(V(34, RUE, 84), V(-1, 0, 0), ({ 9, -7, 15, 2 })[i + 1] - RUE)
		k:remonter(V(106, RUE, 78), V(-1, 0, 0), ({ 22, 6, 30, 13 })[i + 1] - RUE)
		k:remonter(V(16, RUE, 40), V(0, 0, -1), -RUE)
		-- la rue : marquages, lampadaires, voitures, abris de bus
		k:decor(function()
			for q = -9, 9 do
				k:bloc(V(8, 0.08, 0.6), CFrame.new(q * 22, RUE + 0.05, 126), JAUNE)
				if math.abs(q) < 6 then
					k:bloc(V(8, 0.08, 0.6), CFrame.new(q * 22, RUE + 0.05, 46), S(210, 214, 226, M.SmoothPlastic))
				end
			end
		end)
		for q, p in { V(24, 0, 112), V(-60, 0, 140), V(60, 0, 46), V(140, 0, 112), V(-30, 0, 200) } do
			k:habiller("ToitsLampadaire", CFrame.new(p + V(0, RUE, 0)) * CFrame.Angles(0, q, 0), { C = Color3.fromRGB(255, 214, 150) }, function()
			k:bloc(V(0.8, 14, 0.8), CFrame.new(p + V(0, RUE + 7, 0)), ACIER)
			k:decor(function()
				k:bloc(V(5, 0.5, 1), CFrame.new(p + V(0, RUE + 14, 0)), ACIER)
				k:bloc(V(4.4, 0.25, 0.7), CFrame.new(p + V(0, RUE + 13.7, 0)), if q % 2 == 0 then neon else neon2)
			end)
			end)
			k:lumiere(p + V(0, RUE + 12, 0), Color3.fromRGB(255, 190, 120), 50, 1.9)
		end
		voitureGaree(k, CFrame.new(12, RUE, 118) * CFrame.Angles(0, 1.5, 0), S(150, 44, 60, M.Metal))
		voitureGaree(k, CFrame.new(-62, RUE, 122) * CFrame.Angles(0, 1.7, 0), S(40, 88, 140, M.Metal))
		voitureGaree(k, CFrame.new(112, RUE, 122) * CFrame.Angles(0, 0.4, 0), S(190, 150, 50, M.Metal))
		voitureGaree(k, CFrame.new(38, RUE, 52) * CFrame.Angles(0, 0.9, 0), S(66, 70, 84, M.Metal))
		for _, p in { V(-20, 0, 134), V(64, 0, 112), V(120, 0, 200) } do
			k:dans(CFrame.new(p + V(0, RUE, 0)), function()
				k:habiller("ToitsBus", CFrame.identity, { A = neon.couleur, V = Color3.fromRGB(150, 200, 196) }, function()
				k:bloc(V(12, 0.8, 5), CFrame.new(0, 9, 0), ACIER)
				k:bloc(V(12, 9, 0.6), CFrame.new(0, 4.5, 2.2), VERRE)
				k:bloc(V(9, 1.6, 2), CFrame.new(0, 0.8, 0.6), BETON)
				k:decor(function()
					k:bloc(V(12.2, 0.3, 0.3), CFrame.new(0, 9.2, -2.5), neon)
				end)
				end)
			end)
		end
		k:apparition(V(-30, RUE, 122))
		k:soin(V(48, RUE, 100))
		-- le bord : une ligne d'immeubles fermés
		k:decor(function()
			for q = -4, 4 do
				local haut = 70 + (q * 29 + i * 17) % 50
				k:bloc(V(50, haut, 30), CFrame.new(q * 54, RUE + haut / 2, 256), FACADE)
				local face = CFrame.new(q * 54, RUE, 241) * CFrame.Angles(0, math.pi, 0)
				local habille = k:tapisser({ "ToitsFacadeD" }, face, 50, haut, Vector2.new(25, 25), { B = CYAN.couleur, C = FENETRE })
				for e = 1, if habille then 0 else 5 do
					k:bloc(V(40, 2.4, 0.3), CFrame.new(q * 54, RUE + e * 10, 240.8), if (e + q) % 3 == 0 then S(198, 164, 114, M.Neon) else S(46, 62, 92, M.Neon))
				end
				k:bloc(V(0.6, haut, 0.4), CFrame.new(q * 54 + 24, RUE + haut / 2, 240.8), if q % 2 == 0 then neon else neon2)
			end
		end)
	end)
	k:limites(236, RUE - 6, 320)
end

local Toits = {
	id = "Toits",
	nom = "Toits de Néo-Cité",
	description = "Vingt-cinq toits au coucher du soleil, des panneaux géants, et les rues en dessous.",
	accent = Color3.fromRGB(255, 132, 60),
	vide = -60,
	gravite = 196.2,
	lumiere = {
		ClockTime = 17.35, -- le soleil se couche derrière les immeubles
		Brightness = 2.4,
		ExposureCompensation = 0,
		Ambient = Color3.fromRGB(150, 124, 122),
		OutdoorAmbient = Color3.fromRGB(172, 144, 140),
		ColorShift_Top = Color3.fromRGB(255, 176, 110),
		ColorShift_Bottom = Color3.fromRGB(110, 70, 90),
		etoiles = 300,
		brume = { Density = 0.2, Offset = 0.1, Color = Color3.fromRGB(255, 184, 132), Decay = Color3.fromRGB(210, 104, 84), Glare = 0.1, Haze = 1.5 },
		teinte = Color3.fromRGB(255, 244, 234),
		lune = 24,
		nuages = { Cover = 0.55, Density = 0.35, Color = Color3.fromRGB(255, 186, 150) },
	},
}

function Toits.construire(k: K)
	k.couleurs = { A = ORANGE.couleur, B = CYAN.couleur, C = FENETRE }
	ville(k)
	-- Place centrale : la tour la plus large, avec l'héliport et l'hologramme
	immeuble(k, 0, 0, 58, 58, 0, ROSE)
	local piste = k:habiller("ToitsHeliport", CFrame.identity, nil, function()
		k:cylindre(15, 1.4, CFrame.new(0, 0.7, 0), BETON_CLAIR)
	end)
	k:decor(function()
		k:cacher(piste, function()
		k:anneau(14.4, 0.6, 0.15, CFrame.new(0, 1.45, 0), JAUNE, 28)
		k:bloc(V(2, 0.12, 11), CFrame.new(-3.6, 1.46, 0), BLANC)
		k:bloc(V(2, 0.12, 11), CFrame.new(3.6, 1.46, 0), BLANC)
		k:bloc(V(6, 0.12, 2), CFrame.new(0, 1.46, 0), BLANC)
		end)
		-- hologramme : une planète et ses anneaux au-dessus de la piste
		local holo = k:groupe("Hologramme", CFrame.new(0, 34, 0), function()
			if k:modele("ToitsArtSoleil", CFrame.new(0, 34, 0), { ech = V(0.8, 0.8, 2) }) then
				return
			end
			k:boule(5, CFrame.new(0, 34, 0), S(90, 200, 255, M.ForceField, 0))
			k:anneau(9, 0.5, 0.5, CFrame.new(0, 34, 0) * CFrame.Angles(0.45, 0, 0.2), CYAN, 24)
			k:anneau(11.5, 0.35, 0.35, CFrame.new(0, 34, 0) * CFrame.Angles(-0.3, 0, 0.35), ROSE, 24)
		end)
		k:animer(holo, "Tourne", { Vitesse = 0.5 })
	end)
	k:grappin(V(0, 46, 0))
	k:lumiere(V(0, 26, 0), Color3.fromRGB(255, 170, 110), 60, 2.2)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:trampoline(V(0, 0, 24.5), 118, V(0, 0, 1), 46)
			muret(k, V(8, 3.4, 2), CFrame.new(17, 1.7, 17) * CFrame.Angles(0, math.pi / 4, 0))
			k:decor(function()
				k:bloc(V(8.2, 0.25, 2.2), CFrame.new(17, 3.5, 17) * CFrame.Angles(0, math.pi / 4, 0), ROSE)
			end)
		end)
	end
	k:soin(V(0, 1.4, 0))

	-- Quatre immeubles autour (nord, est, sud, ouest) à des hauteurs différentes
	local hauteurs = { 9, -7, 15, 2 }
	for i = 0, 3 do
		local y = hauteurs[i + 1]
		local neon = NEONS[i + 1]
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			immeuble(k, 0, 82, 46, 42, y, neon)
			k:dans(CFrame.new(0, y, 82), function()
				clim(k, CFrame.new(-14, 0, 10))
				clim(k, CFrame.new(-14, 0, 2))
				abri(k, CFrame.new(13, 0, 11) * CFrame.Angles(0, math.pi, 0), neon)
				muret(k, V(12, 3, 3), CFrame.new(4, 1.5, -10))
				armoire(k, V(3, 6, 3), CFrame.new(-8, 3, -12))
				k:decor(function()
					-- tuyaux
					for q = 0, 2 do
						k:barre(V(-20, 0.6 + q * 0.8, 17), V(8, 0.6 + q * 0.8, 17), 0.55, if q == 1 then ROUILLE else ACIER)
					end
				end)
				k:apparition(V(0, 0, 14))
				k:trampoline(V(18, 0, -14), 125, V(0.8, 0, -1), 34)
				k:lumiere(V(0, 9, 0), neon.couleur, 42, 1.4)
			end)
			if i % 2 == 0 then
				antenne(k, CFrame.new(-19, y, 98), 26)
			end
			k:grappin(V(0, y + 36, 58))
		end)
	end

	-- Quatre petites tours dans les coins
	local coins = { 22, 6, 30, 13 }
	for i = 0, 3 do
		local y = coins[i + 1]
		local neon = NEONS[(i + 2) % #NEONS + 1]
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(78, 0, 78), function()
			immeuble(k, 0, 0, 34, 34, y, neon)
			k:dans(CFrame.new(0, y, 0), function()
				citerne(k, CFrame.new(8, 0, 8))
				muret(k, V(10, 3, 3), CFrame.new(-6, 1.5, -5) * CFrame.Angles(0, 0.7, 0))
				k:apparition(V(-7, 0, 8))
				k:trampoline(V(-11, 0, -11), 112, V(-1, 0, -1), 44)
				k:lumiere(V(0, 8, 0), neon.couleur, 34, 1.4)
				if i % 2 == 1 then
					k:soin(V(9, 0, -9))
				end
			end)
		end)
	end

	-- Panneaux entre les immeubles : on court dessus pour traverser
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			panneau(k, CFrame.new(44, 14 + hauteurs[i + 1] * 0.5, 58) * CFrame.Angles(0, math.rad(45), 0), NEONS[i + 1], NEONS[(i + 3) % 6 + 1], i % 3 + 1)
			panneau(k, CFrame.new(-26, 12 + hauteurs[i + 1] * 0.5, 44) * CFrame.Angles(0, math.rad(90), 0), NEONS[(i + 4) % 6 + 1], NEONS[i + 1], (i + 1) % 3 + 1)
			k:decor(function()
				-- mâts qui tiennent les panneaux
				k:bloc(V(1.2, 44, 1.2), CFrame.new(44, -12, 58), ACIER)
				k:bloc(V(1.2, 44, 1.2), CFrame.new(-26, -12, 44), ACIER)
			end)
		end)
	end
	-- Deux passerelles sûres
	passerelle(k, V(29.5, -0.2, 6), V(61, -7, 6))
	passerelle(k, V(-29.5, -0.2, -6), V(-61, 2, -6))

	-- Câbles et guirlandes entre les toits
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:cable(V(24, 9, 28), V(20, hauteurs[i + 1] + 9, 62), 2.5, 0.2, ACIER)
			k:cable(V(-24, 8, 28), V(-22, hauteurs[i + 1] + 8, 62), 3, 0.2, NEONS[i + 1])
		end)
	end

	-- Drones et voitures volantes
	k:decor(function()
		for i = 0, 7 do
			local a = i / 8 * 2 * math.pi
			local r = 200 + (i % 3) * 34
			local depart = V(math.cos(a) * r, 58 + (i % 4) * 15, math.sin(a) * r)
			local fin = V(math.cos(a + 2.1) * r, depart.Y, math.sin(a + 2.1) * r)
			local cf = CFrame.lookAt(depart, fin)
			local voiture = k:groupe("Voiture", cf, function()
				if k:modele("ToitsDirigeable", cf, { ech = V(1.3, 1.3, 1.3), C = FENETRE, ombre = false }) then
					return
				end
				k:dans(cf, function()
					k:bloc(V(3.4, 1.2, 8), CFrame.new(0, 0, 0), S(30 + i * 14, 34, 60, M.Metal, 0, 0.2))
					k:bloc(V(2.8, 1.1, 3.6), CFrame.new(0, 1.1, 0.4), VERRE)
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, -4), BLANC)
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, 4), S(255, 40, 40, M.Neon))
					k:bloc(V(2.6, 0.15, 6), CFrame.new(0, -0.7, 0), NEONS[i % 6 + 1])
				end)
			end)
			k:animer(voiture, "Defile", { Vers = fin, Duree = 13 + i * 1.7 })
		end
		-- La ville au loin
		for i = 1, 64 do
			local a = i / 64 * 2 * math.pi + (i % 3) * 0.05
			local r = 350 + (i * 53 % 130)
			local h = 100 + (i * 37 % 130)
			local l = 26 + (i * 17 % 26)
			local cf = CFrame.Angles(0, a, 0) * CFrame.new(r, RUE - 4 + h / 2, 0)
			local neon = NEONS[i % 6 + 1]
			if k:modele("ToitsTour", cf * CFrame.new(0, -h / 2, 0) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(l / 32, h / 130, l / 32), A = neon.couleur, C = FENETRE, ombre = false }) then
				continue
			end
			k:bloc(V(l, h, l), cf, FACADE)
			k:bloc(V(0.4, h * 0.7, 1.2), cf * CFrame.new(-l / 2 - 0.3, 0, (i % 5 - 2) * 3), neon)
			for q = 1, 3 do
				k:bloc(V(0.4, 1.6, l * 0.8), cf * CFrame.new(-l / 2 - 0.2, h / 2 - q * 14, 0), S(178, 144, 104, M.Neon))
			end
		end
	end)
	k:particules(V(420, 1, 420), CFrame.new(0, 70, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 90,
		Lifetime = NumberRange.new(7, 11),
		Speed = NumberRange.new(7, 11),
		EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.16),
		Transparency = NumberSequence.new(0.45),
		LightEmission = 0.8,
		Color = ColorSequence.new(Color3.fromRGB(255, 214, 160)),
	})
end

return Toits
