--!strict
-- 🛰️ STATION ORBITALE
-- Une station spatiale au-dessus d'une planète. La gravité est faible : on saute très haut, on vole
-- d'un module à l'autre, et on court sur les panneaux solaires. Tout en bas, un pont géant
-- (hangars, conteneurs, navettes) rattrape ceux qui tombent, avec des trampolines pour remonter.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local COQUE = S(206, 212, 224, M.SmoothPlastic, 0, 0.05)
local COQUE_2 = S(150, 158, 174, M.Metal)
local SOMBRE = S(46, 50, 62, M.Metal)
local SOL = S(98, 106, 122, M.DiamondPlate)
local SOLAIRE = S(16, 34, 92, M.Glass, 0, 0.3)
local DORE = S(214, 162, 70, M.Foil, 0, 0.15)
local VERRE = S(140, 205, 255, M.Glass, 0.6, 0.15)
local ORANGE = S(255, 128, 30, M.Neon)
local BLEU = S(60, 170, 255, M.Neon)
local BLANC = S(235, 245, 255, M.Neon)
local ROUGE = S(255, 50, 50, M.Neon)
local ROCHER = S(92, 82, 78, M.Slate)
local ROCHER_2 = S(70, 62, 62, M.Basalt)

type K = Kit.Kit
local PONT = -34 -- hauteur du grand pont

-- Aile de panneaux solaires : un mur long pour courir, avec sa structure dorée
local function aile(k: K, cf: CFrame, long: number, haut: number)
	k:habiller("OrbiteAile", cf, { ech = V(long / 34, haut / 16, 1), A = ROUGE.couleur, B = BLEU.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(long, haut, 1.6), CFrame.new(0, 0, 0), SOLAIRE)
			k:decor(function()
				local n = math.floor(long / 6)
				for i = 0, n do
					local x = -long / 2 + i * long / n
					for _, sz in { -0.86, 0.86 } do
						k:bloc(V(0.3, haut, 0.12), CFrame.new(x, 0, sz), COQUE_2)
					end
				end
				for q = -2, 2 do
					for _, sz in { -0.86, 0.86 } do
						k:bloc(V(long, 0.18, 0.12), CFrame.new(0, q * haut / 5, sz), COQUE_2)
					end
				end
				for _, sy in { -1, 1 } do
					k:bloc(V(long + 1, 0.8, 2.2), CFrame.new(0, sy * haut / 2, 0), DORE)
					k:bloc(V(long, 0.2, 2.4), CFrame.new(0, sy * (haut / 2 - 0.7), 0), BLEU)
				end
				for _, sx in { -1, 1 } do
					k:bloc(V(0.8, haut + 0.8, 2.2), CFrame.new(sx * long / 2, 0, 0), DORE)
					local feu = k:boule(0.5, CFrame.new(sx * long / 2, haut / 2 + 0.9, 0), ROUGE)
					k:animer(feu, "Clignote", { Periode = 2 })
				end
			end)
		end)
	end)
end

-- Module habitable : une plateforme avec coque arrondie, hublots et sas
local function module(k: K, cf: CFrame, accent: Kit.Style, avecToit: boolean)
	k:carreler("OrbiteSol", cf, 36, 30)
	k:habiller("OrbiteModule", cf, { A = accent.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(36, 2, 30), CFrame.new(0, -1, 0), SOL)
			k:bloc(V(37, 5, 31), CFrame.new(0, -4.5, 0), COQUE_2)
			k:decor(function()
				k:bloc(V(37.4, 0.4, 31.4), CFrame.new(0, -1.4, 0), accent)
				k:bloc(V(24, 5, 20), CFrame.new(0, -9, 0), SOMBRE)
				for i = -1, 1 do
					k:cylindre(2, 5, CFrame.new(i * 8, -13, 0), DORE)
					k:cylindre(1.5, 0.4, CFrame.new(i * 8, -15.6, 0), BLEU)
				end
				for i = -2, 2 do
					k:bloc(V(0.25, 0.06, 30), CFrame.new(i * 7, 0.02, 0), SOMBRE)
					k:bloc(V(36, 0.06, 0.25), CFrame.new(0, 0.02, i * 6), SOMBRE)
				end
				for _, sx in { -1, 1 } do -- bandes de danger
					for q = -4, 4 do
						k:bloc(V(0.9, 0.08, 1.4), CFrame.new(sx * 17, 0.03, q * 3) * CFrame.Angles(0, 0.7, 0), S(255, 196, 40, M.SmoothPlastic))
					end
				end
			end)
			if avecToit then
			k:modele("OrbiteToit", CFrame.identity, { A = accent.couleur, V = Color3.fromRGB(150, 210, 255) })
				for _, sx in { -1, 1 } do
					for _, sz in { -1, 1 } do
						k:bloc(V(2, 14, 2), CFrame.new(sx * 16, 7, sz * 13), COQUE)
						k:decor(function()
							k:bloc(V(2.2, 0.4, 2.2), CFrame.new(sx * 16, 10, sz * 13), accent)
						end)
					end
				end
				k:bloc(V(36, 1.6, 21), CFrame.new(0, 14.8, 4.5), COQUE)
				k:decor(function()
					k:bloc(V(24, 0.3, 1), CFrame.new(0, 13.9, 6), BLANC)
					k:bloc(V(24, 0.3, 1), CFrame.new(0, 13.9, -2), BLANC)
					k:bloc(V(36.6, 0.5, 21.6), CFrame.new(0, 14.8, 4.5), accent)
				end)
				k:bloc(V(26, 8, 0.8), CFrame.new(0, 4.5, 14), VERRE)
				k:lumiere(V(0, 11, 0), Color3.fromRGB(210, 230, 255), 36, 1.6)
			end
		end)
	end)
end

local function caisse(k: K, cf: CFrame, accent: Kit.Style)
	k:habiller("OrbiteCaisse", cf, { A = accent.couleur }, function()
		k:dans(cf, function()
			k:bloc(V(5, 4, 4), CFrame.new(0, 2, 0), COQUE_2)
			k:decor(function()
				for _, sx in { -2.3, 2.3 } do
					k:bloc(V(0.5, 4.2, 4.2), CFrame.new(sx, 2, 0), SOMBRE)
				end
				k:bloc(V(3, 0.3, 4.15), CFrame.new(0, 3, 0), accent)
			end)
		end)
	end)
end

-- Astéroïde : un rocher fait de plusieurs blocs, sur lequel on peut se poser
local function asteroide(k: K, p: Vector3, r: number, graine: number, solide: boolean)
	local alea = Random.new(graine)
	local function poser()
		k:dans(CFrame.new(p) * CFrame.Angles(alea:NextNumber(-0.2, 0.2), alea:NextNumber(0, 6), alea:NextNumber(-0.2, 0.2)), function()
			k:bloc(V(r * 1.7, r * 0.9, r * 1.5), CFrame.new(0, 0, 0), ROCHER)
			for _ = 1, 5 do
				local t = r * alea:NextNumber(0.6, 1.05)
				k:bloc(
					V(t, t * 0.8, t),
					CFrame.new(alea:NextNumber(-0.7, 0.7) * r, alea:NextNumber(-0.7, 0) * r, alea:NextNumber(-0.7, 0.7) * r)
						* CFrame.Angles(alea:NextNumber(0, 3), alea:NextNumber(0, 3), alea:NextNumber(0, 3)),
					if alea:NextNumber() < 0.5 then ROCHER else ROCHER_2
				)
			end
		end)
	end
	local cf = CFrame.new(p) * CFrame.Angles(0, graine * 1.7, 0)
	k:habiller("OrbiteAsteroide", cf, { ech = Vector3.one * r / 10, ombre = solide }, function()
		if solide then
			poser()
		else
			k:decor(poser)
		end
	end)
end

-- Conteneur : couvert solide, on peut les empiler
local function conteneur(k: K, cf: CFrame, s: Kit.Style)
	k:habiller(if s.couleur.R > s.couleur.B then "OrbiteConteneurA" else "OrbiteConteneurB", cf, nil, function()
		k:dans(cf, function()
			k:bloc(V(8, 8, 18), CFrame.new(0, 4, 0), s)
			k:decor(function()
				for _, sz in { -8.8, 0, 8.8 } do
					k:bloc(V(8.4, 8.3, 0.7), CFrame.new(0, 4.05, sz), SOMBRE)
				end
				k:bloc(V(8.2, 0.4, 17), CFrame.new(0, 6.6, 0), BLANC)
			end)
		end)
	end)
end

-- Hangar ouvert des deux côtés : on le traverse, ou on court sur son toit
local function hangar(k: K, cf: CFrame, accent: Kit.Style)
	k:habiller("OrbiteHangar", cf, { A = accent.couleur }, function()
		k:dans(cf, function()
			for _, sx in { -1, 1 } do
				k:bloc(V(2, 18, 46), CFrame.new(sx * 21, 9, 0), COQUE)
				k:decor(function()
					k:bloc(V(2.3, 0.5, 46), CFrame.new(sx * 21, 3, 0), accent)
					k:bloc(V(2.3, 0.5, 46), CFrame.new(sx * 21, 15, 0), accent)
					for q = -2, 2 do
						k:bloc(V(3, 18, 1.4), CFrame.new(sx * 21, 9, q * 11), COQUE_2)
					end
				end)
			end
			k:bloc(V(44, 2, 46), CFrame.new(0, 19, 0), COQUE_2)
			k:decor(function()
				for q = -1, 1 do
					k:bloc(V(30, 0.3, 1.2), CFrame.new(0, 17.9, q * 14), BLANC)
					k:bloc(V(44, 0.08, 0.4), CFrame.new(0, 20.04, q * 14), SOMBRE)
				end
				for _, sz in { -23.2, 23.2 } do
					k:bloc(V(44.6, 1, 0.5), CFrame.new(0, 19, sz), accent)
				end
			end)
			k:lumiere(V(0, 14, 0), Color3.fromRGB(215, 230, 255), 52, 1.8)
			conteneur(k, CFrame.new(-12, 0, 8), S(198, 98, 44, M.Metal))
			caisse(k, CFrame.new(10, 0, -10) * CFrame.Angles(0, 0.4, 0), accent)
			caisse(k, CFrame.new(12, 0, 6), accent)
		end)
	end)
end

-- Le grand pont sous la station, et le deuxième cercle de modules
local function pont(k: K)
	k:cylindre(246, 4, CFrame.new(0, PONT - 2, 0), S(104, 112, 130, M.DiamondPlate))
	k:carreler("OrbiteSol", CFrame.new(0, PONT, 0), 480, 480, 32, 249)
	k:decor(function()
		k:cylindre(250, 10, CFrame.new(0, PONT - 7.1, 0), COQUE_2)
		k:anneau(243, 1.4, 0.4, CFrame.new(0, PONT + 0.1, 0), ORANGE, 48)
		k:anneau(150, 0.8, 0.1, CFrame.new(0, PONT + 0.03, 0), BLEU, 40)
		k:anneau(60, 0.8, 0.1, CFrame.new(0, PONT + 0.03, 0), ORANGE, 30)
		for q = 0, 23 do
			k:dans(CFrame.Angles(0, q / 24 * 2 * math.pi, 0), function()
				k:bloc(V(82, 0.08, 0.5), CFrame.new(108, PONT + 0.03, 0), SOMBRE)
				k:bloc(V(84, 0.08, 0.5), CFrame.new(198, PONT + 0.03, 0), SOMBRE)
				k:habiller("OrbiteBalise", CFrame.new(243, PONT, 0), { A = if q % 2 == 0 then ORANGE.couleur else BLEU.couleur }, function()
					k:bloc(V(3, 9, 3), CFrame.new(243, PONT + 4.5, 0), COQUE_2)
					k:bloc(V(3.3, 0.6, 3.3), CFrame.new(243, PONT + 8, 0), if q % 2 == 0 then ORANGE else BLEU)
				end)
			end)
		end
		k:anneau(243, 0.6, 0.6, CFrame.new(0, PONT + 5, 0), COQUE, 48)
	end)
	-- le pilier central, sous le moyeu
	k:habiller("OrbitePilier", CFrame.new(0, PONT, 0), nil, function()
	k:cylindre(9, 26, CFrame.new(0, PONT + 13, 0), COQUE)
	k:decor(function()
		for _, y in { 5, 13, 21 } do
			k:anneau(9.2, 0.7, 0.7, CFrame.new(0, PONT + y, 0), BLEU, 20)
		end
	end)
	end)
	k:lumiere(V(0, PONT + 16, 22), Color3.fromRGB(120, 200, 255), 60, 1.8)
	local hauteurs = { 4, 14, -8, 10 }
	k:autour(4, function(i)
		local accent = if i % 2 == 0 then BLEU else ORANGE
		local y = hauteurs[i + 1]
		-- un module loin derrière chaque premier module, relié par un bras
		local avant = ({ 0, 12, -4, 8 })[i + 1]
		local a, b = V(0, avant - 0.6, 86), V(0, y - 0.6, 146)
		local axe = CFrame.lookAt((a + b) / 2, b)
		k:cacher(k:repeter("OrbiteBras", axe * CFrame.new(0, 0.6, 0), (b - a).Magnitude, 10, 8, { A = accent.couleur }), function()
		k:bloc(V(9, 1.2, (b - a).Magnitude), axe, SOL)
		k:decor(function()
			for _, sx in { -4.4, 4.4 } do
				k:barre(a + V(sx, 0.7, 0), b + V(sx, 0.7, 0), 0.3, accent)
			end
		end)
		end)
		module(k, CFrame.new(0, y, 161), accent, i % 2 == 1)
		k:dans(CFrame.new(0, y, 161), function()
			caisse(k, CFrame.new(-11, 0, -4), accent)
			caisse(k, CFrame.new(10, 0, 5) * CFrame.Angles(0, 0.8, 0), accent)
			k:apparition(V(0, 0, 9))
			k:trampoline(V(13, 0, -10), 88, V(1, 0, -0.3), 46)
		end)
		aile(k, CFrame.new(42, y + 8, 158) * CFrame.Angles(0, 0.35, 0), 40, 16)
		aile(k, CFrame.new(-42, y + 6, 158) * CFrame.Angles(0, -0.35, 0), 40, 16)
		k:grappin(V(0, y + 38, 128))
		-- dans l'angle : la plateforme d'atterrissage et sa navette
		k:dans(CFrame.Angles(0, math.pi / 4, 0), function()
			local h = ({ -12, 2, -6, 8 })[i + 1]
			k:modele("OrbitePilier", CFrame.new(0, PONT, 158), { ech = V(5 / 9, (h - 2 - PONT) / 26, 5 / 9) })
			k:habiller("OrbitePlateforme", CFrame.new(0, h, 158), { A = accent.couleur }, function()
			k:cylindre(24, 2, CFrame.new(0, h - 1, 158), SOL)
			k:cylindre(5, h - 2 - PONT, CFrame.new(0, (h - 2 + PONT) / 2, 158), COQUE_2)
			k:decor(function()
				k:anneau(23.4, 0.8, 0.3, CFrame.new(0, h, 158), accent, 30)
				k:anneau(12, 0.6, 0.1, CFrame.new(0, h + 0.03, 158), S(255, 196, 40, M.SmoothPlastic), 24)
			end)
			end)
			k:dans(CFrame.new(2, h - 0.7, 158) * CFrame.Angles(0, 0.6, 0), function()
				k:habiller("OrbiteNavette", CFrame.new(0, 0.7, 0), { A = ORANGE.couleur, B = BLEU.couleur }, function()
				k:bloc(V(7, 5, 18), CFrame.new(0, 3.6, 0), COQUE)
				k:coin(V(7, 5, 6), CFrame.new(0, 3.6, -12), COQUE)
				k:bloc(V(22, 0.8, 7), CFrame.new(0, 2.6, 4), COQUE_2)
				k:bloc(V(6, 1.2, 10), CFrame.new(0, 1, 0), SOMBRE)
				k:decor(function()
					k:bloc(V(5, 2.4, 1), CFrame.new(0, 3.6, 9.4), BLEU)
					k:bloc(V(22.4, 0.3, 0.6), CFrame.new(0, 2.6, 0.4), ORANGE)
				end)
				end)
			end)
			k:soin(V(-14, h, 150))
			k:trampoline(V(0, h, 140), 92, V(0, 0, -1), 46)
			k:grappin(V(0, h + 40, 158))
			k:lumiere(V(0, h + 12, 150), accent.couleur, 46, 1.6)
			-- le pont en dessous : hangar, conteneurs
			hangar(k, CFrame.new(0, PONT, 104) * CFrame.Angles(0, math.pi / 2, 0), accent)
			conteneur(k, CFrame.new(-40, PONT, 176) * CFrame.Angles(0, 0.3, 0), S(52, 108, 160, M.Metal))
			conteneur(k, CFrame.new(-40, PONT + 8, 177) * CFrame.Angles(0, 0.5, 0), S(190, 160, 60, M.Metal))
			conteneur(k, CFrame.new(-52, PONT, 164) * CFrame.Angles(0, 1.2, 0), S(198, 98, 44, M.Metal))
			conteneur(k, CFrame.new(44, PONT, 190) * CFrame.Angles(0, 1.7, 0), S(150, 158, 174, M.Metal))
			k:apparition(V(20, PONT, 206))
			k:remonter(V(0, PONT, 194), V(0, 0, -1), h - PONT, 14)
			k:remonter(V(0, PONT, 48), V(0, 0, -1), -PONT, 24)
		end)
		-- sous les modules : murs pour courir et remontées
		local murs = false
		for _, p in { V(26, PONT, 60), V(-30, PONT, 116) } do
			murs = k:modele("OrbiteMur", CFrame.new(p) * CFrame.Angles(0, math.pi / 2, 0), { A = accent.couleur })
		end
		k:cacher(murs, function()
		k:bloc(V(3, 16, 40), CFrame.new(26, PONT + 8, 60), COQUE)
		k:bloc(V(3, 16, 40), CFrame.new(-30, PONT + 8, 116), COQUE)
		k:decor(function()
			for _, p in { V(26, 0, 60), V(-30, 0, 116) } do
				k:bloc(V(3.3, 0.5, 40), CFrame.new(p + V(0, PONT + 14, 0)), accent)
				k:bloc(V(3.3, 0.5, 40), CFrame.new(p + V(0, PONT + 3, 0)), accent)
			end
		end)
		end)
		conteneur(k, CFrame.new(-14, PONT, 70), S(150, 158, 174, M.Metal))
		conteneur(k, CFrame.new(30, PONT, 150) * CFrame.Angles(0, 1.4, 0), S(52, 108, 160, M.Metal))
		k:remonter(V(27, PONT, 74), V(-1, 0, 0), avant - PONT, 12)
		k:remonter(V(0, PONT, 188), V(0, 0, -1), y - PONT, 15)
		k:lumiere(V(0, PONT + 14, 92), Color3.fromRGB(200, 220, 255), 56, 1.4)
		k:lumiere(V(0, PONT + 14, 210), accent.couleur, 56, 1.4)
	end)
	k:limites(238, PONT - 6, 240, true)
end

local Orbite = {
	id = "Orbite",
	nom = "Station orbitale",
	description = "Gravité faible : on vole de module en module, avec un pont géant en dessous.",
	accent = Color3.fromRGB(90, 190, 255),
	vide = -70,
	gravite = 118,
	lumiere = {
		ClockTime = 9.2,
		Brightness = 2,
		ExposureCompensation = -0.05,
		Ambient = Color3.fromRGB(106, 110, 130),
		OutdoorAmbient = Color3.fromRGB(120, 126, 148),
		ColorShift_Top = Color3.fromRGB(255, 240, 220),
		ColorShift_Bottom = Color3.fromRGB(40, 60, 110),
		etoiles = 5000,
		espace = true,
		brume = { Density = 0, Offset = 0, Color = Color3.fromRGB(10, 12, 24), Decay = Color3.fromRGB(6, 8, 18), Glare = 0, Haze = 0 },
		teinte = Color3.fromRGB(245, 248, 255),
	},
}

function Orbite.construire(k: K)
	k.couleurs = { A = ORANGE.couleur, B = BLEU.couleur, C = Color3.fromRGB(190, 220, 245) }
	-- L'espace : une grande coque noire tout autour (le ciel de jour de Roblox est caché derrière)
	k:decor(function()
		for _, f in { { 0, 1, 0 }, { 0, -1, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
			local d = V(f[1], f[2], f[3])
			local p = k:bloc(V(2040, 2040, 1), CFrame.lookAt(d * 1010, V(0, 0, 0), if math.abs(d.Y) > 0.5 then V(1, 0, 0) else V(0, 1, 0)), S(4, 5, 12, M.SmoothPlastic))
			p.CastShadow = false
			p.Name = "Espace"
		end
		-- étoiles
		local alea = Random.new(7)
		for _ = 1, 260 do
			local d = alea:NextUnitVector()
			local t = alea:NextNumber(1.2, 4)
			local c = alea:NextNumber()
			k:bloc(Vector3.one * t, CFrame.new(d * alea:NextNumber(850, 960)) * CFrame.Angles(c * 6, c * 9, 0), if c < 0.2 then S(150, 190, 255, M.Neon) elseif c < 0.35 then S(255, 210, 160, M.Neon) else S(245, 245, 255, M.Neon))
		end
		-- la planète, son atmosphère, ses continents de nuages et sa lune
		local centre = CFrame.new(-360, -190, -680)
		k:boule(330, centre, S(30, 88, 150, M.SmoothPlastic, 0, 0.08))
		k:boule(337, centre, S(120, 190, 255, M.ForceField, 0.2))
		for i = 1, 26 do
			local d = alea:NextUnitVector()
			if d.Y < -0.2 then
				d = V(d.X, -d.Y, d.Z)
			end
			local cf = centre * CFrame.lookAt(d * 327, d * 400)
			local t = alea:NextNumber(60, 170)
			k:cylindre(t / 2, 9, cf * CFrame.Angles(math.pi / 2, 0, 0), if i % 3 == 0 then S(228, 236, 244, M.SmoothPlastic, 0.25) else S(66, 128, 84, M.Grass))
		end
		k:boule(46, CFrame.new(560, 230, -480), S(170, 166, 160, M.Slate))
	end)

	pont(k)
	-- Le moyeu central : deux étages et un réacteur
	k:habiller("OrbiteMoyeu", CFrame.identity, nil, function()
	k:cylindre(24, 2, CFrame.new(0, -1, 0), SOL)
	k:cylindre(25, 8, CFrame.new(0, -6, 0), COQUE_2)
	k:decor(function()
		k:anneau(24.6, 0.9, 0.5, CFrame.new(0, -0.6, 0), ORANGE, 30)
		k:cylindre(16, 10, CFrame.new(0, -15, 0), SOMBRE)
		k:cylindre(9, 8, CFrame.new(0, -24, 0), DORE)
		k:cylindre(6, 0.6, CFrame.new(0, -28.4, 0), BLEU)
		k:anneau(18, 0.3, 0.08, CFrame.new(0, 0.05, 0), SOMBRE, 30)
	end)
	end)
	k:habiller("OrbiteColonne", CFrame.identity, nil, function()
	k:cylindre(5, 26, CFrame.new(0, 13, 0), COQUE)
	k:decor(function()
		for i = 0, 5 do
			k:dans(CFrame.Angles(0, i * math.pi / 3, 0), function()
				k:bloc(V(0.5, 24, 0.8), CFrame.new(5, 13, 0), BLEU)
			end)
		end
		for _, y in { 3, 12, 22 } do
			k:anneau(5.4, 0.7, 0.9, CFrame.new(0, y, 0), COQUE_2, 16)
		end
	end)
	end)
	k:habiller("OrbitePlateforme", CFrame.new(0, 25.8, 0), { ech = V(0.625, 0.625, 0.625), A = ORANGE.couleur }, function()
		k:cylindre(15, 1.6, CFrame.new(0, 25, 0), COQUE)
		k:decor(function()
			k:anneau(14.6, 0.7, 0.4, CFrame.new(0, 25, 0), ORANGE, 24)
		end)
	end)
	k:decor(function()
		-- antenne parabolique et anneaux qui tournent
		local anneaux = k:groupe("Anneaux", CFrame.new(0, 44, 0), function()
			if k:modele("OrbiteAnneaux", CFrame.new(0, 44, 0), { A = ORANGE.couleur, C = Color3.fromRGB(150, 215, 255) }) then
				return
			end
			k:anneau(20, 1.2, 1.2, CFrame.new(0, 44, 0) * CFrame.Angles(0.35, 0, 0), COQUE_2, 30)
			k:anneau(20.8, 0.4, 0.4, CFrame.new(0, 44, 0) * CFrame.Angles(0.35, 0, 0), BLEU, 30)
			k:anneau(15, 0.8, 0.8, CFrame.new(0, 44, 0) * CFrame.Angles(-0.5, 0, 0.4), DORE, 26)
		end)
		k:animer(anneaux, "Tourne", { Vitesse = 0.35 })
		k:boule(3.6, CFrame.new(0, 44, 0), S(130, 210, 255, M.Neon))
	end)
	k:lumiere(V(0, 40, 0), Color3.fromRGB(120, 200, 255), 60, 3)
	k:soin(V(0, 25.8, 0))
	k:grappin(V(0, 60, 0))
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0), function()
			k:trampoline(V(14, 0, 0), 92, V(-1, 0, 0), 8)
			k:lumiere(V(20, 5, 0), Color3.fromRGB(255, 160, 80), 26, 1.2)
			caisse(k, CFrame.new(19, 0, 7) * CFrame.Angles(0, 0.6, 0), ORANGE)
		end)
	end

	-- Quatre modules et leurs bras
	local hauteurs = { 0, 12, -4, 8 }
	for i = 0, 3 do
		local y = hauteurs[i + 1]
		local accent = if i % 2 == 0 then ORANGE else BLEU
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			local a, b = V(0, -0.6, 23.5), V(0, y - 0.6, 56)
			local bras = CFrame.lookAt((a + b) / 2, b)
			local l = (b - a).Magnitude
			k:cacher(k:repeter("OrbiteBras", bras * CFrame.new(0, 0.6, 0), l, 8, 8, { A = accent.couleur }), function()
			k:bloc(V(9, 1.2, l), bras, SOL)
			k:decor(function()
				for q = 0, 4 do
					k:dans(bras * CFrame.new(0, 0, -l / 2 + (q + 0.5) * l / 5), function()
						k:bloc(V(0.8, 9, 0.8), CFrame.new(5, 4, 0), COQUE_2)
						k:bloc(V(0.8, 9, 0.8), CFrame.new(-5, 4, 0), COQUE_2)
						k:bloc(V(10.8, 0.8, 0.8), CFrame.new(0, 8.6, 0), COQUE_2)
						k:bloc(V(8, 0.2, 0.4), CFrame.new(0, 8.1, 0), accent)
					end)
				end
			end)
			end)
			module(k, CFrame.new(0, y, 71), accent, i % 2 == 0)
			k:dans(CFrame.new(0, y, 71), function()
				caisse(k, CFrame.new(-10, 0, 4), accent)
				caisse(k, CFrame.new(-10, 0, 8.4) * CFrame.Angles(0, 0.1, 0), accent)
				caisse(k, CFrame.new(11, 0, -6) * CFrame.Angles(0, 1.2, 0), accent)
				k:apparition(V(0, 0, 8))
				k:trampoline(if i % 2 == 0 then V(0, 0, -11) else V(14, 0, 0), 84, if i % 2 == 0 then V(0, 0, -1) else V(1, 0, -0.4), 44)
				if i % 2 == 1 then
					k:soin(V(-13, 0, -10))
				end
			end)
			-- panneaux solaires au bout de chaque module, et le long des bras
			aile(k, CFrame.new(-36, y + 6, 71), 34, 16)
			aile(k, CFrame.new(36, y + 9, 71), 34, 16)
			aile(k, CFrame.new(15, y * 0.5 + 10, 42) * CFrame.Angles(0, math.pi / 2, 0), 28, 13)
			k:grappin(V(0, y + 36, 50))
		end)
	end

	-- Astéroïdes entre les modules : on s'y pose, on s'y accroche
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0), function()
			local y = ({ 6, 16, -2, 10 })[i + 1]
			asteroide(k, V(0, y - 5, 72), 13, 20 + i, true)
			k:bloc(V(15, 1, 13), CFrame.new(0, y, 72), ROCHER_2)
			k:apparition(V(0, y + 0.5, 73.5))
			k:trampoline(V(0, y + 0.5, 67.6), 88, V(0, 0, -1), 40)
			asteroide(k, V(8, y + 26, 52), 6, 40 + i, true)
			k:grappin(V(-10, y + 34, 74))
			k:decor(function()
				local cristaux = k:modele("OrbiteCristaux", CFrame.new(0, y + 0.5, 78))
				for q = 0, if cristaux then -1 else 5 do
					k:bloc(V(1, 2.4, 1), CFrame.new(-6 + q * 2.2, y + 0.6, 78) * CFrame.Angles(0.3 * (q % 3 - 1), q, 0.4), BLEU)
				end
			end)
			k:lumiere(V(0, y + 5, 77), Color3.fromRGB(90, 180, 255), 22, 1.8)
		end)
	end
	local alea = Random.new(3)
	for i = 1, 34 do
		local a = i / 34 * 2 * math.pi
		asteroide(k, V(math.cos(a) * alea:NextNumber(300, 430), alea:NextNumber(-90, 150), math.sin(a) * alea:NextNumber(300, 430)), alea:NextNumber(5, 22), 100 + i, false)
	end
	-- Navettes de passage
	k:decor(function()
		for i = 0, 2 do
			local a = i * 2.1
			local depart = V(math.cos(a) * 330, 74 + i * 25, math.sin(a) * 330)
			local fin = V(-depart.X, depart.Y + 20, -depart.Z * 0.4 + 170)
			local cf = CFrame.lookAt(depart, fin)
			local nav = k:groupe("Navette", cf, function()
				if k:modele("OrbiteNavette", cf * CFrame.new(0, -3.6, 0), { ech = V(1.1, 1.1, 1.1), A = ORANGE.couleur, B = BLEU.couleur, ombre = false }) then
					return
				end
				k:dans(cf, function()
					k:bloc(V(7, 5, 20), CFrame.new(0, 0, 0), COQUE)
					k:coin(V(7, 5, 7), CFrame.new(0, 0, -13.5), COQUE)
					k:bloc(V(24, 0.8, 8), CFrame.new(0, -1, 5), COQUE_2)
					k:bloc(V(5, 2.4, 1), CFrame.new(0, 0, 10.4), BLEU)
					k:bloc(V(24.4, 0.3, 0.6), CFrame.new(0, -1, 1), ORANGE)
				end)
			end)
			k:animer(nav, "Defile", { Vers = fin, Duree = 26 + i * 6 })
		end
	end)
end

return Orbite
