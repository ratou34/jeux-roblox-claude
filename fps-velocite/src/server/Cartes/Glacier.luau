--!strict
-- 🧊 BASE BORÉALE
-- En plein jour, sur la banquise : un canyon de glace où un brise-glace est resté coincé, et une base
-- de recherche sur les plateaux. On glisse dans les descentes, on court sur les falaises de glace,
-- on dévale les pistes de luge et on saute par-dessus le canyon.
-- La carte est symétrique par demi-tour ; seul le navire, au milieu, a un avant et un arrière.

local Decors = require(script.Parent.Parent.Decors)
local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local NEIGE = S(222, 231, 242, M.Snow)
local NEIGE_2 = S(196, 210, 228, M.Snow)
local BANQUISE = S(164, 194, 218, M.Glacier)
local GLACE = S(122, 182, 222, M.Ice, 0, 0.12)
local GLACE_2 = S(92, 150, 200, M.Ice, 0, 0.15)
local GLACE_VERRE = S(150, 214, 245, M.Glass, 0.35, 0.15)
local FALAISE = S(140, 180, 212, M.Glacier)
local ROCHE = S(116, 132, 160, M.Slate)
local MARINE = S(30, 44, 72, M.Metal)
local MARINE_2 = S(44, 62, 96, M.Metal)
local COQUE = S(196, 62, 34, M.Metal)
local ANTIGIVRE = S(108, 30, 26, M.CorrodedMetal)
local ORANGE = S(244, 116, 32, M.SmoothPlastic)
local BLANC = S(226, 232, 240, M.SmoothPlastic)
local ACIER = S(128, 138, 154, M.Metal)
local SOMBRE = S(38, 44, 56, M.Metal)
local PONT = S(92, 104, 122, M.DiamondPlate)
local BOIS = S(140, 100, 66, M.WoodPlanks)
local VITRE = S(52, 92, 128, M.Glass, 0.1, 0.35)
local N_ORANGE = S(255, 132, 36, M.Neon)
local N_CYAN = S(90, 220, 255, M.Neon)
local N_BLANC = S(240, 248, 255, M.Neon)
local N_ROUGE = S(255, 54, 48, M.Neon)

type K = Kit.Kit
local HAUT = 22 -- hauteur des plateaux
local BORD = 60 -- demi-largeur du canyon
local DEMI = 235 -- demi-côté de la carte

--------------------------------------------------------------------------------
-- Petites pièces
--------------------------------------------------------------------------------

-- Un cube posé sur la pointe : trois faces en biais, comme un pic
local POINTE = CFrame.Angles(0, 0, math.atan(math.sqrt(2))) * CFrame.Angles(0, math.pi / 4, 0)

local function pic(k: K, sommet: Vector3, haut: number, tour: number, penche: number, roche: Kit.Style, bonnet: Kit.Style?)
	-- le sommet du cube est à √3/2 de son côté au-dessus du centre
	local cote = haut * 1.15
	local cf = CFrame.new(sommet) * CFrame.Angles(penche, tour, penche * 0.6)
	k:bloc(Vector3.one * cote, cf * CFrame.new(0, -cote * 0.866, 0) * CFrame.Angles(0, 0, 0) * POINTE, roche).CastShadow = false
	if bonnet then
		local c = cote * 0.42
		k:bloc(Vector3.one * c, cf * CFrame.new(0, -c * 0.866 + haut * 0.012, 0) * POINTE, bonnet).CastShadow = false
	end
end

-- Bloc de glace dressé : un mur pour courir, au sommet cassé en biais
local function serac(k: K, x: number, z: number, y: number, large: number, haut: number, tour: number)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, tour, 0)
	local nom = if haut % 2 < 1 then "GlacierSeracA" else "GlacierSeracB"
	k:habiller(nom, cf, { ech = V(large / 10.6, haut / 19.2, large / 10.6) }, function()
	k:dans(cf, function()
		local p = large * 0.75
		k:bloc(V(large, haut - 2, p), CFrame.new(0, haut / 2 - 2, 0), GLACE)
		k:coin(V(large, 4, p), CFrame.new(0, haut - 1, 0), GLACE)
		k:decor(function()
			k:bloc(V(large * 0.96, 0.5, math.sqrt(16 + p * p)), CFrame.new(0, haut - 0.85, 0) * CFrame.Angles(-math.atan(4 / p), 0, 0), NEIGE)
			for i, e in { { 0.5, 0.75, 0.5, 0.24, -0.1 }, { -0.52, 0.5, 0.36, 0.9, 0.13 }, { 0.1, 0.34, 0.6, -0.4, 0.03 } } do
				local h = haut * e[2]
				k:dans(CFrame.new(large * e[1], 0, p * (if i == 3 then -0.55 else 0.15)) * CFrame.Angles(0.04, e[4], e[5]), function()
					local c = large * e[3]
					k:bloc(V(c, h, c), CFrame.new(0, h / 2 - 1.5, 0), if i == 2 then GLACE_VERRE else GLACE_2)
					k:coin(V(c, c * 0.8, c), CFrame.new(0, h - 1.5 + c * 0.4, 0) * CFrame.Angles(0, i * 1.57, 0), if i == 2 then GLACE_VERRE else NEIGE)
				end)
			end
			for q = 0, 4 do
				local a = q * 1.26
				k:bloc(V(large * 0.6, 1.8, large * 0.45), CFrame.new(math.cos(a) * large * 0.55, 0.1, math.sin(a) * p * 0.6) * CFrame.Angles(0.2, a, 0.25), NEIGE)
			end
		end)
	end)
	end)
end

-- Bouquet de cristaux de glace (décor lumineux)
local function cristaux(k: K, cf: CFrame, taille: number)
	if k:modele("GlacierCristaux", cf, { ech = Vector3.one * taille * 0.24 }) then
		return
	end
	k:decor(function()
		k:dans(cf, function()
			for i = 1, 6 do
				local h = taille * (1.7 - (i % 3) * 0.45)
				local ang = i * 2.1
				k:bloc(V(taille * 0.3, h, taille * 0.3), CFrame.Angles(0, ang, 0) * CFrame.new(taille * 0.3 * (i % 3), h * 0.36, 0) * CFrame.Angles(0, 0.7, -0.22 * (i % 3)), if i % 3 == 0 then N_CYAN else GLACE_VERRE)
			end
		end)
	end)
end

local function caisse(k: K, cf: CFrame, couleur: Kit.Style)
	k:habiller("OrbiteCaisse", cf, { A = N_ORANGE.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(4.6, 4.4, 4.4), CFrame.new(0, 2.2, 0), couleur)
			k:decor(function()
				for _, y in { 0.35, 4.05 } do
					k:bloc(V(4.9, 0.5, 4.7), CFrame.new(0, y, 0), SOMBRE)
				end
				k:bloc(V(4.7, 0.3, 4.5), CFrame.new(0, 2.6, 0), BLANC)
			end)
		end)
	end)
end

local function conteneur(k: K, cf: CFrame, couleur: Kit.Style, autre: boolean?)
	k:habiller(if autre then "OrbiteConteneurB" else "OrbiteConteneurA", cf, { A = N_ORANGE.couleur, B = N_CYAN.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(8, 8, 18), CFrame.new(0, 4, 0), couleur)
			k:decor(function()
				for i = -4, 4 do
					k:bloc(V(8.3, 6.6, 0.5), CFrame.new(0, 4, i * 2), couleur)
				end
				for _, y in { 0.3, 7.8 } do
					k:bloc(V(8.5, 0.6, 18.4), CFrame.new(0, y, 0), SOMBRE)
				end
				k:bloc(V(0.2, 7, 0.4), CFrame.new(0, 4, 9.2), ACIER)
			end)
		end)
	end)
end

-- Balise : un poteau rayé avec un feu qui clignote
local function balise(k: K, p: Vector3)
	if k:modele("GlacierBalise", CFrame.new(p)) then
		return
	end
	k:decor(function()
		for i = 0, 3 do
			k:cylindre(0.3, 1.6, CFrame.new(p + V(0, 0.8 + i * 1.6, 0)), if i % 2 == 0 then ORANGE else BLANC)
		end
		local feu = k:boule(0.55, CFrame.new(p + V(0, 6.9, 0)), N_ORANGE)
		k:animer(feu, "Clignote", { Periode = 1.6 })
	end)
end

local function lampadaire(k: K, p: Vector3, tour: number)
	if k:modele("GlacierLampe", CFrame.new(p) * CFrame.Angles(0, tour, 0)) then
		return
	end
	k:decor(function()
		k:dans(CFrame.new(p) * CFrame.Angles(0, tour, 0), function()
			k:bloc(V(1.6, 0.8, 1.6), CFrame.new(0, 0.4, 0), SOMBRE)
			k:bloc(V(0.5, 12, 0.5), CFrame.new(0, 6, 0), ACIER)
			k:bloc(V(0.4, 0.4, 3.4), CFrame.new(0, 11.8, -1.6), ACIER)
			k:bloc(V(1.2, 0.3, 1.8), CFrame.new(0, 11.6, -2.8), N_BLANC)
		end)
	end)
end

local function drapeau(k: K, p: Vector3, tour: number)
	k:decor(function()
		k:dans(CFrame.new(p) * CFrame.Angles(0, tour, 0), function()
			k:cylindre(0.16, 7, CFrame.new(0, 3.5, 0), ACIER)
			k:bloc(V(0.1, 2.2, 1.6), CFrame.new(0, 5.8, 0.85), ORANGE)
			k:bloc(V(0.1, 2, 1.6), CFrame.new(0.15, 5.7, 2.3) * CFrame.Angles(0, 0.2, 0), ORANGE)
		end)
	end)
end

-- Un manchot curieux
local function manchot(k: K, p: Vector3, tour: number)
	if k:modele("GlacierManchot", CFrame.new(p) * CFrame.Angles(0, tour, 0), { ombre = false }) then
		return
	end
	local noir = S(36, 40, 52, M.SmoothPlastic)
	k:decor(function()
		k:dans(CFrame.new(p) * CFrame.Angles(0, tour, 0), function()
			k:bloc(V(1.3, 2, 1.1), CFrame.new(0, 1.3, 0), noir)
			k:bloc(V(1, 1.6, 0.3), CFrame.new(0, 1.2, -0.5), BLANC)
			k:bloc(V(0.95, 0.85, 0.95), CFrame.new(0, 2.65, 0), noir)
			k:bloc(V(0.3, 0.2, 0.5), CFrame.new(0, 2.6, -0.65), ORANGE)
			for _, c in { -1, 1 } do
				k:bloc(V(0.18, 0.18, 0.1), CFrame.new(c * 0.25, 2.8, -0.48), BLANC)
				k:bloc(V(0.25, 1.4, 0.7), CFrame.new(c * 0.78, 1.4, 0) * CFrame.Angles(0, 0, c * 0.2), noir)
				k:bloc(V(0.5, 0.2, 0.7), CFrame.new(c * 0.35, 0.15, -0.2), ORANGE)
			end
		end)
	end)
end

local function motoneige(k: K, cf: CFrame)
	k:habiller("GlacierMotoneige", cf, nil, function()
	k:dans(cf, function()
		k:bloc(V(2.4, 1.7, 7), CFrame.new(0, 1.5, 0), ORANGE)
		k:decor(function()
			k:coin(V(2.4, 1.2, 2.6), CFrame.new(0, 2.9, -1.6), SOMBRE)
			k:bloc(V(1.6, 0.6, 3.4), CFrame.new(0, 2.6, 1.6), SOMBRE)
			k:bloc(V(1.8, 1, 5), CFrame.new(0, 0.5, 1.2), SOMBRE)
			for _, c in { -1, 1 } do
				k:bloc(V(0.5, 0.25, 3.8), CFrame.new(c * 1.4, 0.15, -2.6), ACIER)
				k:bloc(V(0.4, 0.4, 0.2), CFrame.new(c * 0.6, 1.8, -3.55), N_BLANC)
			end
			k:bloc(V(2.2, 0.2, 0.2), CFrame.new(0, 3.6, -0.6), SOMBRE)
		end)
	end)
	end)
end

--------------------------------------------------------------------------------
-- Le brise-glace (repère : l'avant vers -Z, le pont à y = 16)
--------------------------------------------------------------------------------

local function navire(k: K)
	local P = 16
	k:habiller("NavireCoque", CFrame.identity, nil, function()
	-- la coque : deux moitiés, avec un tunnel percé au milieu par la glace
	k:bloc(V(26, 18, 32), CFrame.new(0, 7, -23), COQUE)
	k:bloc(V(26, 18, 38), CFrame.new(0, 7, 28), COQUE)
	k:bloc(V(26, 5, 16), CFrame.new(0, 13.5, 1), COQUE)
	k:coin(V(18, 13, 22), CFrame.new(-6.5, 7, -50) * CFrame.Angles(0, 0, math.pi / 2), COQUE)
	k:coin(V(18, 13, 22), CFrame.new(6.5, 7, -50) * CFrame.Angles(0, 0, -math.pi / 2), COQUE)
	-- le pont
	k:bloc(V(26, 0.6, 86), CFrame.new(0, P + 0.3, 4), PONT)
	k:decor(function()
		P += 0.6
		for _, c in { -1, 1 } do
			-- ligne de flottaison, bande blanche, hublots
			for _, seg in { { -23, 32 }, { 28, 38 } } do
				k:bloc(V(0.5, 4.5, seg[2]), CFrame.new(c * 13, 1.4, seg[1]), ANTIGIVRE)
				k:bloc(V(0.4, 1.2, seg[2]), CFrame.new(c * 13, 12.6, seg[1]), BLANC)
			end
			k:bloc(V(0.4, 1.2, 16), CFrame.new(c * 13, 12.6, 1), BLANC)
			for i = 0, 9 do
				local z = -36 + i * 9
				if math.abs(z - 1) > 9 then
					k:cylindre(0.95, 0.5, CFrame.new(c * 13.05, 9, z) * CFrame.Angles(0, 0, math.pi / 2), ACIER)
					k:cylindre(0.65, 0.6, CFrame.new(c * 13.1, 9, z) * CFrame.Angles(0, 0, math.pi / 2), if i % 3 == 0 then S(255, 214, 140, M.Neon) else VITRE)
				end
			end
			-- rambardes (ouvertes au droit des passerelles)
			for i = 0, 17 do
				local z = -37 + i * 5
				if math.abs(z + 20) > 7 and math.abs(z - 30) > 7 then
					k:bloc(V(0.25, 2.6, 0.25), CFrame.new(c * 12.7, P + 1.3, z), BLANC)
					k:bloc(V(0.2, 0.25, 5), CFrame.new(c * 12.7, P + 2.6, z), BLANC)
					k:bloc(V(0.12, 0.15, 5), CFrame.new(c * 12.7, P + 1.4, z), ACIER)
				end
			end
		end
		-- le tunnel : parois de glace et lumière
		for _, z in { -7.2, 9.2 } do
			k:bloc(V(26.6, 11, 0.6), CFrame.new(0, 5.5, z), GLACE_2)
		end
		k:bloc(V(20, 0.3, 0.6), CFrame.new(0, 10.8, 1), N_CYAN)
		k:bloc(V(24, 0.3, 14), CFrame.new(0, 11, 1), SOMBRE)
	end)
	end)
	P = 16.6
	k:lumiere(V(0, 7, 1), Color3.fromRGB(110, 220, 255), 26, 2)

	-- la glace qui serre la coque
	k:decor(function()
		for i = 0, 15 do
			local c = if i % 2 == 0 then 1 else -1
			local z = -40 + i * 5.6
			if math.abs(z - 1) > 10 and math.abs(z + 20) > 7 then
				if k:modele(if i % 4 < 2 then "GlacierBlocA" else "GlacierBlocB", CFrame.new(c * (15 + i % 3), 0.3, z) * CFrame.Angles(0, i * 1.3, 0), { ech = Vector3.one * (0.9 + i % 3 * 0.2) }) then
					continue
				end
				k:bloc(V(7, 1.6 + i % 3, 6), CFrame.new(c * (15 + i % 3), 0.2, z) * CFrame.Angles(0.16 * (i % 3 - 1), i, c * 0.3), if i % 3 == 0 then GLACE else BANQUISE)
			end
		end
		for i = 0, 5 do
			if k:modele(if i % 2 == 0 then "GlacierBlocB" else "GlacierBlocA", CFrame.new((i - 2.5) * 4.6, 0.6, -57 + math.abs(i - 2.5) * 5) * CFrame.Angles(0, i, 0), { ech = V(1.1, 1.5, 1.1) }) then
				continue
			end
			k:bloc(V(6, 2.4, 7), CFrame.new((i - 2.5) * 4.6, 0.4, -56 + math.abs(i - 2.5) * 5) * CFrame.Angles(0.4, i, 0.2), if i % 2 == 0 then GLACE else BANQUISE)
		end
	end)

	-- le château : deux étages, la passerelle, son toit et la cheminée
	k:habiller("NavireChateau", CFrame.new(0, P, 28), { A = N_ORANGE.couleur, B = N_BLANC.couleur, C = Color3.fromRGB(255, 220, 160) }, function()
	k:bloc(V(18, 11, 24), CFrame.new(0, P + 5.5, 28), BLANC)
	k:bloc(V(24, 1, 26), CFrame.new(0, P + 11.5, 28), PONT)
	k:bloc(V(14, 8, 14), CFrame.new(0, P + 16, 28), BLANC)
	k:bloc(V(17, 1, 17), CFrame.new(0, P + 20.5, 28), MARINE_2)
	k:decor(function()
		k:bloc(V(18.3, 1.2, 24.3), CFrame.new(0, P + 1, 28), MARINE)
		k:bloc(V(14.4, 3, 14.4), CFrame.new(0, P + 17, 28), VITRE)
		for i = -3, 3 do
			k:bloc(V(0.4, 3, 14.7), CFrame.new(i * 2.2, P + 17, 28), BLANC)
			k:bloc(V(14.7, 3, 0.4), CFrame.new(0, P + 17, 28 + i * 2.2), BLANC)
		end
		for _, c in { -1, 1 } do
			for i = -2, 2 do
				k:bloc(V(0.3, 2.2, 2.6), CFrame.new(c * 9.1, P + 7, 28 + i * 4.4), VITRE)
				k:bloc(V(0.2, 0.3, 3), CFrame.new(c * 9.15, P + 8.4, 28 + i * 4.4), ACIER)
			end
			-- canots de sauvetage
			k:bloc(V(2.6, 2, 8), CFrame.new(c * 11, P + 8, 34), ORANGE)
			k:bloc(V(2.2, 1, 6.6), CFrame.new(c * 11, P + 9.4, 34), BLANC)
			for _, z in { 31, 37 } do
				k:barre(V(c * 9, P + 6, z), V(c * 11.6, P + 10.6, z), 0.35, ACIER)
			end
		end
		k:bloc(V(18, 0.35, 0.5), CFrame.new(0, P + 20.4, 19.4), N_ORANGE)
		k:bloc(V(12, 0.35, 0.5), CFrame.new(0, P + 10.6, 15.7), N_BLANC)
	end)
	-- la cheminée
	k:cylindre(3.4, 14, CFrame.new(0, P + 7, 44), ORANGE)
	k:decor(function()
		k:cylindre(3.5, 2, CFrame.new(0, P + 11, 44), BLANC)
		k:cylindre(3.6, 1.2, CFrame.new(0, P + 14, 44), SOMBRE)
	end)
	end)
	k:lumiere(V(0, P + 9, 12), Color3.fromRGB(255, 226, 180), 24, 1.4)
	k:particules(V(3, 1, 3), CFrame.new(0, P + 15, 44), {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(4, 6),
		Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new(0.6, 1), Color = ColorSequence.new(Color3.fromRGB(226, 232, 240)),
		Acceleration = V(1.5, 0, 0), RotSpeed = NumberRange.new(-20, 20),
	})
	-- le mât et ses antennes
	k:habiller("NavireMat", CFrame.new(0, P + 21, 28), { A = N_ROUGE.couleur }, function()
		k:bloc(V(1.6, 20, 1.6), CFrame.new(0, P + 31, 28), ACIER)
		k:decor(function()
			k:bloc(V(12, 0.6, 0.6), CFrame.new(0, P + 34, 28), ACIER)
			k:bloc(V(7, 0.5, 0.5), CFrame.new(0, P + 38, 28), ACIER)
		end)
	end)
	k:decor(function()
		local radar = k:groupe("Radar", CFrame.new(0, P + 30, 28), function()
			k:bloc(V(8, 1.4, 1.2), CFrame.new(0, P + 28, 28), BLANC)
			k:bloc(V(8.2, 0.3, 1.3), CFrame.new(0, P + 28, 28), ORANGE)
		end)
		k:animer(radar, "Tourne", { Vitesse = 1.2 })
		local feu = k:boule(0.7, CFrame.new(0, P + 41.6, 28), N_ROUGE)
		k:animer(feu, "Clignote", { Periode = 2 })
	end)
	k:cable(V(0, P + 40, 28), V(0, P + 24, -20), 2, 0.2, SOMBRE)
	k:cable(V(0, P + 40, 28), V(0, P + 14, 44), 1, 0.2, SOMBRE)
	k:grappin(V(0, P + 46, 28))
	-- la grue du pont avant
	k:habiller("NavireGrue", CFrame.new(0, P, -20), nil, function()
	k:cylindre(1.6, 24, CFrame.new(0, P + 12, -20), ORANGE)
	k:barre(V(0, P + 23, -20), V(-17, P + 27, -34), 1.6, ORANGE)
	k:decor(function()
		k:cylindre(2.4, 2, CFrame.new(0, P + 1, -20), SOMBRE)
		k:bloc(V(3.4, 3, 3.4), CFrame.new(0, P + 21, -18), BLANC)
		k:bloc(V(2.8, 1.6, 0.4), CFrame.new(0, P + 21.2, -19.8), VITRE)
		k:barre(V(-17, P + 27, -34), V(-17, P + 14, -34), 0.25, SOMBRE)
	end)
	end)
	k:grappin(V(-17, P + 30, -34))

	-- passerelles d'embarquement : des rampes de chaque bord, à l'avant et à l'arrière
	for _, r in { { 1, -20 }, { -1, 30 } } do
		local c, z = r[1], r[2]
		k:dans(CFrame.new(c * 28.5, P / 2, z) * CFrame.Angles(0, -c * math.pi / 2, 0), function()
			k:habiller("NavirePasserelle", CFrame.identity, { ech = V(1, P / 16, 1) }, function()
				k:coin(V(11, P, 31), CFrame.new(), PONT)
				k:decor(function()
					for _, b in { -1, 1 } do
						k:barre(V(b * 5.6, -P / 2 + 1, -15.5), V(b * 5.6, P / 2 + 1, 15.5), 0.5, N_ORANGE)
					end
				end)
			end)
		end)
		-- de l'autre bord, un tremplin pour monter
		k:remonter(V(-c * 25, 0, z), V(c, 0, 0), P)
	end

	-- de quoi se couvrir sur le pont
	conteneur(k, CFrame.new(-7, P, -5) * CFrame.Angles(0, 0.05, 0), MARINE_2)
	conteneur(k, CFrame.new(8, P, 4), ORANGE, true)
	caisse(k, CFrame.new(-9, P, -31), ORANGE)
	caisse(k, CFrame.new(7, P, -33) * CFrame.Angles(0, 0.5, 0), MARINE_2)
	k:soin(V(0, P + 12, 18.5))
	k:trampoline(V(0, P, 13), 112, V(0, 0, 1), 6)
	k:trampoline(V(0, P, -38), 122, V(0, 0, -1), 60)
end

--------------------------------------------------------------------------------
-- Une moitié de la carte (le plateau du côté +Z)
--------------------------------------------------------------------------------

-- Descente du plateau vers le canyon : on y glisse très vite
local function descente(k: K, x: number, large: number)
	k:coin(V(large, HAUT, 40), CFrame.new(x, HAUT / 2, BORD - 20), NEIGE)
	k:decor(function()
		for _, c in { -1, 1 } do
			k:barre(V(x + c * (large / 2 - 1), 0.4, BORD - 40), V(x + c * (large / 2 - 1), HAUT + 0.4, BORD), 1.2, GLACE)
			drapeau(k, V(x + c * (large / 2 + 1), HAUT, BORD + 3), math.pi / 2)
		end
		-- des chevrons sur la pente
		for i = 0, 3 do
			local q = 0.2 + i * 0.2
			k:dans(CFrame.new(x, q * HAUT + 0.15, BORD - 40 + q * 40) * CFrame.Angles(-math.atan(HAUT / 40), 0, 0), function()
				for _, c in { -1, 1 } do
					k:bloc(V(5, 0.12, 1), CFrame.new(c * 1.9, 0, 0) * CFrame.Angles(0, c * 0.6, 0), N_ORANGE)
				end
			end)
		end
	end)
end

-- Bâtiment sur pilotis de la base : on entre, on monte sur le toit
local function labo(k: K, cf: CFrame, long: number, couleur: Kit.Style)
	k:habiller(if couleur == ORANGE then "GlacierLaboB" else "GlacierLaboA", cf, { ech = V(long / 46, 1, 1), C = Color3.fromRGB(255, 224, 170) }, function()
	k:dans(cf, function()
		local l, h, p = long, 11, 22
		k:bloc(V(l, 1.4, p), CFrame.new(0, 0.7, 0), SOMBRE)
		k:bloc(V(l + 2, 1.2, p + 2), CFrame.new(0, h + 2, 0), BLANC)
		-- les murs, avec une grande porte de chaque côté
		for _, c in { -1, 1 } do
			k:bloc(V(1.2, h, p), CFrame.new(c * (l / 2 - 0.6), 1.4 + h / 2, 0), couleur)
			local bout = (l - 12) / 2
			for _, b in { -1, 1 } do
				k:bloc(V(bout, h, 1.2), CFrame.new(b * (6 + bout / 2), 1.4 + h / 2, c * (p / 2 - 0.6)), couleur)
			end
			k:bloc(V(12, 2.4, 1.2), CFrame.new(0, h + 0.2, c * (p / 2 - 0.6)), MARINE)
			-- la marche devant la porte
			k:coin(V(12, 1.4, 5), CFrame.new(0, 0.7, c * (p / 2 + 2.5)) * CFrame.Angles(0, if c > 0 then math.pi else 0, 0), PONT)
		end
		k:decor(function()
			for _, c in { -1, 1 } do
				k:bloc(V(12, 0.35, 0.4), CFrame.new(0, h - 1.1, c * (p / 2 + 0.1)), N_ORANGE)
				for _, b in { -1, 1 } do
					for i = 0, math.floor((l / 2 - 10) / 6) do
						k:bloc(V(3.6, 2.8, 0.3), CFrame.new(b * (10.5 + i * 6), 7.6, c * (p / 2 + 0.05)), VITRE)
						k:bloc(V(4.2, 0.4, 0.5), CFrame.new(b * (10.5 + i * 6), 5.9, c * (p / 2 + 0.1)), NEIGE)
					end
				end
				k:bloc(V(l + 0.2, 1, 0.3), CFrame.new(0, 3, c * (p / 2 + 0.05)), MARINE)
			end
			-- toit enneigé, tuyaux, machines
			k:bloc(V(l * 0.42, 0.7, p * 0.7), CFrame.new(-l * 0.25, h + 2.8, 1), NEIGE)
			for i = -1, 1 do
				k:bloc(V(l + 1, 0.5, 0.5), CFrame.new(0, h + 1.8, i * 7), N_BLANC)
				k:bloc(V(0.3, h - 1, 0.4), CFrame.new(-l / 2 + 1.5, 6.6, i * 5), N_CYAN)
			end
			-- écrans et paillasse au fond
			k:bloc(V(1.8, 3, p - 9), CFrame.new(l / 2 - 2.4, 2.9, 0), ACIER)
			for i = -1, 1 do
				k:bloc(V(0.3, 2.4, 3.4), CFrame.new(l / 2 - 1.6, 6.6, i * 4), if i == 0 then N_CYAN else VITRE)
			end
		end)
		k:bloc(V(5, 3.4, 4), CFrame.new(l * 0.3, h + 4.3, -4), ACIER)
		k:lumiere(V(0, 10, 0), Color3.fromRGB(220, 240, 255), 34, 1.6)
	end)
	end)
end

-- Piste de luge : une longue descente en virage entre deux talus, qui finit en saut au-dessus du canyon
local function luge(k: K)
	local x = 196
	local points = { V(x - 6, 60, 214), V(x, 47, 176), V(x, 34, 136), V(x - 3, 25, 100), V(x - 3, 25.5, 72) }
	k:decor(function()
		for i, p in points do
			if p.Y > HAUT + 4 then
				for _, c in { -1, 1 } do
					k:bloc(V(1.4, p.Y - HAUT, 1.4), CFrame.new(p.X + c * 7, (p.Y + HAUT) / 2 - 1, p.Z), BOIS)
				end
				k:barre(V(p.X - 7, HAUT + 1, p.Z), V(p.X + 7, p.Y - 2, p.Z), 0.8, BOIS)
			end
			if i > 1 then
				drapeau(k, p + V(10.5, 1, 0), math.pi)
			end
		end
	end)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local cf = CFrame.lookAt((a + b) / 2, b)
		local l = (b - a).Magnitude + 1.2
		k:cacher(k:repeter("GlacierLuge", cf, l, 10, 10), function()
			k:bloc(V(18, 2, l), cf * CFrame.new(0, -1, 0), NEIGE)
			for _, c in { -1, 1 } do
				k:bloc(V(2.4, 4.4, l), cf * CFrame.new(c * 9.6, 0.4, 0), GLACE)
			end
			k:decor(function()
				k:bloc(V(3, 0.12, l * 0.7), cf * CFrame.new(0, 0.05, 0), N_ORANGE)
			end)
		end)
	end
	-- la cabane du départ, en haut
	k:habiller("GlacierDepart", CFrame.new(x - 7, 60, 224), nil, function()
	k:bloc(V(26, 2, 20), CFrame.new(x - 7, 59, 224), BOIS)
	k:decor(function()
		for _, c in { -1, 1 } do
			for _, z in { 216, 232 } do
				k:bloc(V(1.6, 60 - HAUT, 1.6), CFrame.new(x - 7 + c * 11, (60 + HAUT) / 2 - 1, z), BOIS)
			end
			k:bloc(V(0.8, 9, 0.8), CFrame.new(x - 7 + c * 11, 64.5, 217), BOIS)
		end
		k:bloc(V(24, 1.6, 1), CFrame.new(x - 7, 69, 217), ORANGE)
		k:bloc(V(18, 0.3, 1.2), CFrame.new(x - 7, 67.9, 217), N_ORANGE)
	end)
	end)
	k:remonter(V(x - 30, HAUT, 224), V(1, 0, 0), 60 - HAUT, 11)
	k:soin(V(x - 14, 60, 228))
end

local function moitie(k: K, i: number)
	-- le plateau : des blocs pleins autour de la grotte
	k:bloc(V(DEMI - 34 + 8, HAUT, DEMI - BORD + 8), CFrame.new((DEMI + 34 + 8) / 2, HAUT / 2, (DEMI + BORD + 8) / 2), FALAISE)
	k:bloc(V(DEMI - 34 + 8, HAUT, DEMI - BORD + 8), CFrame.new(-(DEMI + 34 + 8) / 2, HAUT / 2, (DEMI + BORD + 8) / 2), FALAISE)
	k:bloc(V(68, HAUT, DEMI - 130 + 8), CFrame.new(0, HAUT / 2, (DEMI + 130 + 8) / 2), FALAISE)
	k:bloc(V(68, 6, 72), CFrame.new(0, -3, 95), BANQUISE) -- le sol de la grotte
	-- le toit de la grotte, percé d'un puits de lumière
	k:bloc(V(68, 4, 38), CFrame.new(0, HAUT - 2, 79), FALAISE)
	k:bloc(V(68, 4, 8), CFrame.new(0, HAUT - 2, 126), FALAISE)
	for _, c in { -1, 1 } do
		k:bloc(V(22, 4, 24), CFrame.new(c * 23, HAUT - 2, 110), FALAISE)
		-- l'entrée de la grotte est plus étroite que la salle
		k:bloc(V(18, HAUT - 4, 8), CFrame.new(c * 25, (HAUT - 4) / 2, 64), FALAISE)
	end
	-- les falaises du canyon (là où aucune descente ne les cache)
	local falaises = false
	for _, x in { { 34, 47 }, { 85, 134 }, { 186, 235 }, { -235, -151 }, { -113, -34 }, { 16, 34 }, { -34, -16 } } do
		falaises = k:tapisser({ "GlacierFalaiseA", "GlacierFalaiseB" }, CFrame.new((x[1] + x[2]) / 2, 0, BORD) * CFrame.Angles(0, math.pi, 0), x[2] - x[1], HAUT, Vector2.new(30, HAUT))
	end
	-- la neige du dessus (une fine couche : c'est elle qu'on voit de loin)
	k:decor(function()
		for _, c in { -1, 1 } do
			k:bloc(V(DEMI - 34, 0.5, DEMI - BORD), CFrame.new(c * (DEMI + 34) / 2, HAUT, (DEMI + BORD) / 2), NEIGE)
			k:bloc(V(22, 0.5, 24), CFrame.new(c * 23, HAUT, 110), NEIGE)
		end
		k:bloc(V(68, 0.5, DEMI - 122), CFrame.new(0, HAUT, (DEMI + 122) / 2), NEIGE)
		k:bloc(V(68, 0.5, 38), CFrame.new(0, HAUT, 79), NEIGE)
		if falaises then
			k:bloc(V(32, 1.8, 3.4), CFrame.new(0, HAUT - 0.4, BORD + 0.4) * CFrame.Angles(0.12, 0, 0), NEIGE)
			return
		end
		-- corniche de neige et stalactites au bord du canyon
		local alea = Random.new(40 + i)
		for q = 0, 45 do
			local x = -DEMI + 6 + q * 10.2
			local l = alea:NextNumber(8, 13)
			k:bloc(V(l, 1.6, 3.4), CFrame.new(x, HAUT - 0.3, BORD + 0.6) * CFrame.Angles(0.12, 0, 0), NEIGE)
			local h = alea:NextNumber(2, 7)
			k:bloc(V(0.9, h, 0.9), CFrame.new(x + alea:NextNumber(-3, 3), HAUT - 1 - h / 2, BORD - 0.5) * CFrame.Angles(0, 0.7, 0), GLACE_VERRE)
		end
		-- facettes et strates de la falaise
		for q = 0, 38 do
			local x = -DEMI + 8 + q * 12.1
			if math.abs(x) > 40 then
				local h = alea:NextNumber(12, 20)
				k:bloc(V(alea:NextNumber(5, 10), h, 1.6), CFrame.new(x, h / 2 - 0.5, BORD + 0.1) * CFrame.Angles(0, alea:NextNumber(-0.12, 0.12), alea:NextNumber(-0.1, 0.1)), if q % 3 == 0 then GLACE_2 else GLACE)
			end
		end
		for _, y in { 4, 9.5, 15 } do
			for _, c in { -1, 1 } do
				k:bloc(V(DEMI - 34, 0.9, 0.5), CFrame.new(c * (DEMI + 34) / 2, y, BORD - 0.1), if y == 9.5 then GLACE_2 else GLACE)
			end
		end
	end)

	-- la grotte de cristal
	k:dans(CFrame.new(0, 0, 95), function()
		-- parois de glace, au fond et sur les côtés
		local h = HAUT - 4
		k:tapisser({ "GlacierFalaiseA", "GlacierFalaiseB" }, CFrame.new(0, 0, 35) * CFrame.Angles(0, math.pi, 0), 68, h, Vector2.new(34, h), { ombre = false })
		for _, c in { -1, 1 } do
			k:tapisser({ "GlacierFalaiseB", "GlacierFalaiseA" }, CFrame.new(c * 34, 0, 4) * CFrame.Angles(0, -c * math.pi / 2, 0), 62, h, Vector2.new(31, h), { ombre = false })
		end
		for q = 0, 6 do
			local ang = q / 7 * 2 * math.pi + 0.4
			local x, z = math.cos(ang) * 27, math.sin(ang) * 26
			if z > -22 then
				cristaux(k, CFrame.new(x, 0, z) * CFrame.Angles(0, -ang, 0), 4.2 + q % 3 * 1.4)
			end
		end
		for _, c in { -1, 1 } do
			k:habiller("GlacierSeracB", CFrame.new(c * 15, 0, -4) * CFrame.Angles(0, c, 0), { ech = V(0.6, 1, 0.6) }, function()
				k:cylindre(3, HAUT - 4, CFrame.new(c * 15, (HAUT - 4) / 2, -4), GLACE)
			end)
			k:lumiere(V(c * 22, 7, 8), Color3.fromRGB(90, 210, 255), 34, 2.4)
		end
		k:decor(function()
			k:cylindre(9, 0.1, CFrame.new(0, 0.05, 17), GLACE_VERRE)
			k:anneau(9.4, 0.5, 0.12, CFrame.new(0, 0.07, 17), N_CYAN, 26)
		end)
		k:trampoline(V(0, 0, 17), 118, V(0, 0, 1), 16)
		k:soin(V(-24, 0, -14))
		k:apparition(V(22, 0, -16))
	end)

	descente(k, 66, 38)
	descente(k, -132, 38)

	-- cascade gelée en marches, à l'est
	for q = 0, 2 do
		local h = HAUT * (q + 1) / 4
		k:bloc(V(52 - q * 6, h, 11), CFrame.new(160, h / 2, BORD - 27.5 + q * 11), GLACE)
		k:decor(function()
			k:bloc(V(52 - q * 6, 0.5, 11), CFrame.new(160, h, BORD - 27.5 + q * 11), NEIGE)
			if k:modele("GlacierCascade", CFrame.new(160, h - 5.5, BORD - 33 + q * 11), { ech = V((52 - q * 6) / 40, 1, 1) }) then
				return
			end
			for j = -3, 3 do
				k:bloc(V(3.4, h * 0.9, 0.8), CFrame.new(160 + j * 6.4, h * 0.46, BORD - 33.2 + q * 11), GLACE_VERRE)
			end
		end)
	end

	-- lames de glace en quinconce dans le canyon : des murs pour courir d'un bout à l'autre
	for q, d in { { -78, 34, 0.06, 40 }, { 118, 26, -0.1, 34 }, { -196, 28, 0.12, 36 } } do
		local cf = CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, d[3], 0)
		k:habiller("GlacierLame", cf, { ech = V(d[4] / 38, 1, 1) }, function()
		k:dans(cf, function()
			k:bloc(V(d[4], 21, 3.4), CFrame.new(0, 9.5, 0), GLACE)
			k:decor(function()
				k:bloc(V(d[4] + 0.8, 1, 4.2), CFrame.new(0, 20.2, 0), NEIGE)
				for _, c in { -1, 1 } do
					k:bloc(V(d[4] * 0.96, 0.4, 0.3), CFrame.new(0, 14, c * 1.75), N_CYAN)
					k:coin(V(d[4] + 2, 2, 3), CFrame.new(0, 1, c * 3) * CFrame.Angles(0, if c > 0 then math.pi else 0, 0), NEIGE_2)
				end
			end)
		end)
		end)
		if q ~= 3 then
			k:grappin(V(d[1], 40, d[2] - 12))
		end
	end

	-- remontées
	k:remonter(V(-44, 0, BORD - 11), V(0, 0, 1), HAUT)
	k:remonter(V(100, 0, BORD - 11), V(0, 0, 1), HAUT)
	k:remonter(V(-218, 0, BORD - 11), V(0, 0, 1), HAUT)
	k:trampoline(V(28, HAUT, BORD + 8), 118, V(0, 0, -1), 58) -- du bord du plateau vers le navire

	-- la base : deux labos, un dôme, une tour radar
	labo(k, CFrame.new(-74, HAUT, 148), 46, MARINE_2)
	labo(k, CFrame.new(-60, HAUT, 200) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0, 0, 0), 34, ORANGE)
	k:remonter(V(-40, HAUT, 148), V(-1, 0, 0), 13)
	k:grappin(V(-74, HAUT + 40, 130))
	k:dans(CFrame.new(98, HAUT, 152), function()
		k:habiller("GlacierDome", CFrame.identity, nil, function()
		k:cylindre(25, 3, CFrame.new(0, 1, 0), SOMBRE)
		k:boule(22, CFrame.new(0, 0, 0), S(210, 222, 236, M.SmoothPlastic, 0, 0.08))
		for q = 0, 3 do -- les quatre sas
			k:bloc(V(7, 6.4, 6), CFrame.Angles(0, (q + 0.5) * math.pi / 2, 0) * CFrame.new(0, 3.6, 22), if q % 2 == 0 then MARINE else ORANGE)
		end
		k:decor(function()
			k:anneau(22.6, 1, 1.4, CFrame.new(0, 2.6, 0), ORANGE, 30)
			for q = 0, 5 do -- les arceaux du dôme
				k:dans(CFrame.Angles(0, q * math.pi / 6, 0), function()
					for w = 0, 11 do
						local ang = (w + 0.5) / 12 * math.pi
						k:bloc(V(0.7, 0.6, 5.9), CFrame.Angles(-ang, 0, 0) * CFrame.new(0, 0, -22.1) * CFrame.Angles(math.pi / 2, 0, 0), ACIER)
					end
				end)
			end
			k:cylindre(3, 1.2, CFrame.new(0, 22.2, 0), SOMBRE)
		end)
		end)
		k:decor(function()
			local feu = k:boule(0.8, CFrame.new(0, 25.6, 0), N_ROUGE)
			k:animer(feu, "Clignote", { Periode = 2.4 })
		end)
		k:remonter(V(-30, 0, 0), V(1, 0, 0), 24, 18)
		k:grappin(V(0, 44, 0))
	end)
	k:dans(CFrame.new(20, HAUT, 192), function()
		-- la tour radar : un pylône et trois paliers
		k:habiller("GlacierTour", CFrame.identity, nil, function()
		k:bloc(V(12, 40, 12), CFrame.new(0, 20, 0), MARINE)
		k:decor(function()
			for _, y in { 6, 14, 22, 30 } do
				k:bloc(V(12.4, 0.5, 12.4), CFrame.new(0, y, 0), N_ORANGE)
				for q = 0, 3 do
					k:dans(CFrame.Angles(0, q * math.pi / 2, 0), function()
						k:bloc(V(5, 3, 0.3), CFrame.new(0, y + 3.4, 6.05), VITRE)
					end)
				end
			end
		end)
		k:bloc(V(24, 1.2, 24), CFrame.new(0, 40.6, 0), PONT)
		k:bloc(V(18, 1, 7), CFrame.new(-15, 20, 0), PONT)
		k:decor(function()
			for q = 0, 3 do
				k:dans(CFrame.Angles(0, q * math.pi / 2, 0), function()
					k:bloc(V(24, 0.3, 0.3), CFrame.new(0, 43.4, 11.8), ORANGE)
					for w = -2, 2 do
						k:bloc(V(0.3, 2.4, 0.3), CFrame.new(w * 5.8, 42.3, 11.8), BLANC)
					end
				end)
			end
		end)
		end)
		k:bloc(V(2, 7, 2), CFrame.new(0, 44, 0), ACIER)
		k:decor(function()
			local parabole = k:groupe("Parabole", CFrame.new(0, 50, 0), function()
				if k:modele("GlacierParabole", CFrame.new(0, 50, 0)) then
					return
				end
				k:dans(CFrame.new(0, 50, 0) * CFrame.Angles(0.6, 0, 0), function()
					for r = 1, 4 do
						k:anneau(r * 2.2, 2.4, 0.5, CFrame.new(0, r * r * 0.28, 0), if r == 4 then ORANGE else BLANC, 18)
					end
					k:bloc(V(0.4, 7, 0.4), CFrame.new(0, 3.5, 0), ACIER)
					k:boule(0.8, CFrame.new(0, 7, 0), N_CYAN)
				end)
			end)
			k:animer(parabole, "Tourne", { Vitesse = 0.3 })
		end)
		k:remonter(V(-30, 0, 0), V(1, 0, 0), 20.5, 9)
		k:remonter(V(-21, 20.5, 0), V(1, 0, 0), 20.7, 12)
		k:soin(V(7, 41.2, 7))
		k:grappin(V(0, 66, 0))
		k:apparition(V(-6, 41.2, -7))
	end)

	luge(k)

	-- la forêt de séracs, à l'ouest
	local alea = Random.new(12 + i)
	for q = 0, 11 do
		local x = -200 + (q % 4) * 22 + alea:NextNumber(-3, 3)
		local z = 92 + (q // 4) * 42 + alea:NextNumber(-6, 6) + (q % 2) * 14
		serac(k, x, z, HAUT, alea:NextNumber(7, 11), 13 + (q * 7 % 5) * 4.5, alea:NextNumber(0, 3))
	end
	k:grappin(V(-168, HAUT + 46, 120))
	k:remonter(V(-122, HAUT, 176), V(-1, 0, 0), 24)
	k:soin(V(-166, HAUT, 214))

	-- cuves, conteneurs, véhicules
	for q, c in { { 140, 104 }, { 153, 116 } } do
		k:habiller("GlacierCuve", CFrame.new(c[1], HAUT, c[2]) * CFrame.Angles(0, q * 2, 0), nil, function()
		k:cylindre(6, 13, CFrame.new(c[1], HAUT + 6.5, c[2]), if q == 1 then BLANC else ORANGE)
		k:decor(function()
			k:cylindre(6.2, 0.8, CFrame.new(c[1], HAUT + 12.6, c[2]), SOMBRE)
			k:cylindre(6.15, 1.6, CFrame.new(c[1], HAUT + 7, c[2]), MARINE)
			k:cylindre(5.6, 0.6, CFrame.new(c[1], HAUT + 13.2, c[2]), NEIGE)
		end)
		end)
	end
	conteneur(k, CFrame.new(-20, HAUT, 146) * CFrame.Angles(0, 0.3, 0), MARINE_2)
	conteneur(k, CFrame.new(46, HAUT, 124) * CFrame.Angles(0, 1.4, 0), ORANGE, true)
	conteneur(k, CFrame.new(60, HAUT, 196) * CFrame.Angles(0, 0.8, 0), MARINE_2)
	conteneur(k, CFrame.new(62, HAUT + 8.2, 196) * CFrame.Angles(0, 0.7, 0), ORANGE, true)
	conteneur(k, CFrame.new(-104, HAUT, 98) * CFrame.Angles(0, 1.2, 0), ORANGE, true)
	conteneur(k, CFrame.new(32, 0, 28) * CFrame.Angles(0, 1.3, 0), MARINE_2)
	for q, c in { { -34, 90 }, { -30, 95 }, { 118, 86 }, { -96, 176 }, { 142, 190 }, { 12, 160 } } do
		caisse(k, CFrame.new(c[1], HAUT, c[2]) * CFrame.Angles(0, q * 0.7, 0), if q % 2 == 0 then ORANGE else MARINE_2)
	end
	for q, c in { { -100, 6 }, { 86, 12 }, { -168, 10 }, { 206, 22 } } do
		caisse(k, CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, q, 0), if q % 2 == 0 then ORANGE else MARINE_2)
	end
	motoneige(k, CFrame.new(-30, HAUT, 120) * CFrame.Angles(0, 0.8, 0))
	motoneige(k, CFrame.new(124, HAUT, 132) * CFrame.Angles(0, -1.9, 0))
	motoneige(k, CFrame.new(150, 0, 8) * CFrame.Angles(0, 1.4, 0))

	-- petits détails
	for q, c in { { -20, 72 }, { 90, 72 }, { -160, 72 }, { 150, 74 }, { 0, 134 } } do
		balise(k, V(c[1], HAUT, c[2]))
		if q <= 3 then
			manchot(k, V(c[1] + 5, HAUT, c[2] + 4), q * 1.3)
			manchot(k, V(c[1] + 7.6, HAUT, c[2] + 5.4), q * 1.3 + 0.7)
		end
	end
	for q = 0, 4 do
		manchot(k, V(178 + q * 2.6, 0, 14 + (q % 2) * 3), -1 + q * 0.4)
	end
	for _, c in { { -48, 128, 0 }, { -100, 128, 0 }, { -20, 178, 2 }, { 62, 150, -1.5 }, { 130, 160, 1.5 } } do
		lampadaire(k, V(c[1], HAUT, c[2]), c[3])
	end
	k:lumiere(V(-74, HAUT + 9, 132), Color3.fromRGB(255, 190, 120), 26, 1.2)

	-- apparitions
	for _, c in { { -74, 122 }, { 60, 98 }, { 160, 150 }, { -128, 92 }, { -26, 212 } } do
		k:apparition(V(c[1], HAUT, c[2]))
	end
	k:apparition(V(-164, 0, 44))
end

--------------------------------------------------------------------------------

-- Pont suspendu au-dessus du canyon
local function pont(k: K, x: number)
	k:dans(CFrame.new(x, HAUT, 0), function()
		local n = 15
		for q = 0, n - 1 do -- le tablier s'affaisse un peu au milieu
			local t = (q + 0.5) / n
			local y = -2.4 * 4 * t * (1 - t)
			local pente = -2.4 * 4 * (1 - 2 * t) / (2 * BORD)
			local cf = CFrame.new(0, y - 0.35, -BORD + 2 * BORD * t) * CFrame.Angles(-math.atan(pente), 0, 0)
			k:habiller("GlacierPont", cf * CFrame.new(0, 0.45, 0), nil, function()
				k:bloc(V(11, 0.9, 2 * BORD / n + 0.4), cf, BOIS)
			end)
		end
		for _, c in { -1, 1 } do
			for _, z in { -1, 1 } do
				local pylone = if c < 0 then k:modele("GlacierPylone", CFrame.new(0, 0, z * (BORD + 1))) else Decors.disponible("GlacierPylone")
				k:cacher(pylone, function()
					k:bloc(V(1.6, 15, 1.6), CFrame.new(c * 6.4, 6, z * (BORD + 1)), MARINE)
					k:decor(function()
						k:bloc(V(2, 0.5, 2), CFrame.new(c * 6.4, 12, z * (BORD + 1)), N_ORANGE)
					end)
				end)
			end
			k:cable(V(c * 6.4, 13, -BORD - 1), V(c * 6.4, 13, BORD + 1), 11, 0.45, SOMBRE)
			k:decor(function()
				for q = 1, 11 do
					local t = q / 12
					local z = -BORD + 2 * BORD * t
					k:bloc(V(0.2, 13 - 44 * t * (1 - t) + 9.6 * t * (1 - t), 0.2), CFrame.new(c * 6.2, (13 - 44 * t * (1 - t) - 9.6 * t * (1 - t)) / 2, z), ACIER)
				end
			end)
		end
		k:grappin(V(0, 34, 0))
	end)
end

local Glacier = {
	id = "Glacier",
	nom = "Base boréale",
	description = "Un brise-glace coincé dans un canyon de glace, une base de recherche et des pistes de luge.",
	accent = Color3.fromRGB(206, 232, 255),
	vide = -40,
	gravite = 196.2,
	lumiere = {
		ClockTime = 9.2,
		Brightness = 2.1,
		ExposureCompensation = -0.18,
		Ambient = Color3.fromRGB(116, 132, 156),
		OutdoorAmbient = Color3.fromRGB(134, 152, 180),
		ColorShift_Top = Color3.fromRGB(255, 232, 196),
		ColorShift_Bottom = Color3.fromRGB(96, 140, 196),
		etoiles = 0,
		brume = { Density = 0.2, Offset = 0.15, Color = Color3.fromRGB(196, 218, 240), Decay = Color3.fromRGB(140, 170, 208), Glare = 0, Haze = 0.8 },
		teinte = Color3.fromRGB(246, 250, 255),
		nuages = { Cover = 0.45, Density = 0.25, Color = Color3.fromRGB(244, 248, 255) },
	},
}

function Glacier.construire(k: K)
	k.accent = N_ORANGE.couleur -- trampolines orange : on les voit de loin sur la neige
	k.couleurs = { A = N_ORANGE.couleur, B = N_CYAN.couleur, C = Color3.fromRGB(190, 230, 255) }
	-- la banquise au fond du canyon
	k:bloc(V(DEMI * 2 + 20, 6, BORD * 2), CFrame.new(0, -3, 0), BANQUISE)
	k:decor(function()
		local alea = Random.new(5)
		for q = 1, 34 do -- plaques et fissures
			local x, z = alea:NextNumber(-DEMI, DEMI), alea:NextNumber(-BORD + 6, BORD - 6)
			if q % 2 == 0 then
				k:bloc(V(alea:NextNumber(14, 34), 0.08, alea:NextNumber(10, 22)), CFrame.new(x, 0.03 + q * 0.001, z) * CFrame.Angles(0, alea:NextNumber(0, 3), 0), if q % 4 == 0 then NEIGE else GLACE)
			else
				k:bloc(V(alea:NextNumber(10, 30), 0.06, 0.5), CFrame.new(x, 0.12, z) * CFrame.Angles(0, alea:NextNumber(0, 3), 0), GLACE_2)
			end
		end
	end)

	k:dans(CFrame.Angles(0, -math.pi / 2 + 0.2, 0), function()
		navire(k)
	end)
	k:autour(2, function(i)
		moitie(k, i)
		pont(k, 101)
		-- arche de glace au bout du canyon
		k:habiller("GlacierArche", CFrame.new(DEMI - 22, 0, 0), nil, function()
		k:dans(CFrame.new(DEMI - 22, 0, 0), function()
			local avant: Vector3? = nil
			for q = 0, 8 do -- une voûte en huit blocs
				local a = math.pi * (0.02 + 0.96 * q / 8)
				local p = V(0, 31 * math.sin(a) ^ 0.62 - 1, -26.5 * math.cos(a))
				if avant then
					k:bloc(V(11, 8.5, (p - avant).Magnitude + 1.5), CFrame.lookAt((p + avant) / 2, p), GLACE)
				end
				avant = p
			end
			k:decor(function()
				k:bloc(V(11.6, 1.4, 20), CFrame.new(0, 34.4, 0), NEIGE)
				for q = -3, 3 do
					local h = 3 + (q * 5 % 4) * 1.4
					k:bloc(V(1, h, 1), CFrame.new(q % 2 * 2, 26 - h / 2, q * 2.6) * CFrame.Angles(0, 0.7, 0), GLACE_VERRE)
				end
			end)
		end)
		end)
	end)
	k:limites(DEMI, -20, 320)

	-- au loin : les montagnes, la mer gelée
	k:decor(function()
		k:bloc(V(2040, 2, 2040), CFrame.new(0, -7.2, 0), NEIGE_2).CastShadow = false
		local alea = Random.new(9)
		for q = 0, 25 do
			local a = q / 26 * 2 * math.pi
			local r, h = 660 + alea:NextNumber(0, 200), alea:NextNumber(150, 300)
			local centre = V(math.sin(a) * r, h, math.cos(a) * r)
			local nom = ({ "GlacierMontagneA", "GlacierMontagneB", "GlacierMontagneC" })[(q - q // 3) % 3 + 1]
			if q % 3 ~= 1 and k:modele(nom, CFrame.new(centre.X, -9, centre.Z) * CFrame.Angles(0, a + q * 2.4, 0), { ech = V(11, h / 20, 11) * 1.15, ombre = false }) then
				continue
			elseif Decors.disponible(nom) then
				continue -- deux tiers des montagnes suffisent : elles sont plus larges
			end
			pic(k, centre, h, alea:NextNumber(0, 6), alea:NextNumber(-0.16, 0.16), ROCHE, NEIGE)
			for w = 1, 2 do -- les épaules de la montagne
				local d = V(alea:NextNumber(-130, 130), -h * alea:NextNumber(0.3, 0.55), alea:NextNumber(-70, 70))
				pic(k, centre + d, h + d.Y, alea:NextNumber(0, 6), alea:NextNumber(-0.2, 0.2), if w == 1 then ROCHE else FALAISE, NEIGE)
			end
		end
		-- le bord de la carte : une crête de glace et de neige
		for i = 0, 3 do
			k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
				local cretes = Decors.disponible("GlacierCreteA")
				for q = 0, if cretes then 15 else -1 do
					local z = -DEMI + 15 + q * 29.4
					local canyon = i % 2 == 0 and math.abs(z) < BORD
					local e = V(1.35, if canyon then 1.9 else 0.8 + q % 3 * 0.16, 1.5)
					k:modele(if q % 2 == 0 then "GlacierCreteA" else "GlacierCreteB", CFrame.new(DEMI + 10, if canyon then -1 else HAUT - 1, z) * CFrame.Angles(0, math.pi / 2, 0), { ech = e, ombre = false })
				end
				for q = 0, if cretes then -1 else 21 do
					local z = -DEMI + 6 + q * 21.8
					local canyon = i % 2 == 0 and math.abs(z) < BORD + 6
					local sol = if canyon then 0 else HAUT
					local h = if canyon then 34 + q % 3 * 7 else 9 + (q * 5 % 4) * 4
					pic(k, V(DEMI + 12 + q % 2 * 5, sol + h, z), h + 6, q * 1.7, 0.18 * (q % 3 - 1), if q % 3 == 0 then GLACE else NEIGE)
				end
				if i % 2 == 0 then
					k:bloc(V(16, 26, BORD * 2 + 10), CFrame.new(DEMI + 12, 12, 0), GLACE_2)
					k:tapisser({ "GlacierFalaiseB", "GlacierFalaiseA" }, CFrame.new(DEMI + 4, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), BORD * 2, 27, Vector2.new(30, 27), { ombre = false })
				end
			end)
		end
	end)
	k:particules(V(460, 1, 460), CFrame.new(0, 90, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 70,
		Lifetime = NumberRange.new(9, 13),
		Speed = NumberRange.new(5, 8),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.35),
		Transparency = NumberSequence.new(0.25),
		LightEmission = 0.3,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
	})
end

return Glacier
