--!strict
-- 🌃 LES TOITS DE NÉO-CITÉ
-- Neuf toits de gratte-ciel au-dessus des nuages : on court le long des panneaux publicitaires,
-- on saute d'un immeuble à l'autre, et une chute est mortelle.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BETON = S(58, 62, 74, M.Concrete)
local BETON_CLAIR = S(92, 98, 112, M.Concrete)
local TOIT = S(38, 41, 52, M.Slate)
local METAL = S(78, 84, 98, M.DiamondPlate)
local ACIER = S(48, 52, 64, M.Metal)
local FACADE = S(24, 27, 40, M.SmoothPlastic, 0, 0.12)
local VERRE = S(60, 120, 170, M.Glass, 0.35, 0.2)
local ROUILLE = S(120, 72, 48, M.CorrodedMetal)
local CYAN = S(0, 225, 255, M.Neon)
local ROSE = S(255, 40, 160, M.Neon)
local JAUNE = S(255, 205, 60, M.Neon)
local VIOLET = S(150, 80, 255, M.Neon)
local VERT = S(60, 255, 150, M.Neon)
local ORANGE = S(255, 120, 30, M.Neon)
local BLANC = S(235, 240, 255, M.Neon)
local NEONS = { CYAN, ROSE, JAUNE, VIOLET, VERT, ORANGE }

type K = Kit.Kit

-- Un immeuble dont le toit est à la hauteur y ; le dessus est le sol de jeu.
local function immeuble(k: K, x: number, z: number, large: number, long: number, y: number, neon: Kit.Style)
	k:dans(CFrame.new(x, y, z), function()
		local h = 150
		k:bloc(V(large, h, long), CFrame.new(0, -h / 2 - 1, 0), FACADE)
		k:bloc(V(large + 2, 2, long + 2), CFrame.new(0, -1, 0), TOIT)
		k:decor(function()
			-- dalles du toit, corniche et bandes lumineuses de la façade
			for gx = -1, 1 do
				k:bloc(V(0.3, 0.06, long), CFrame.new(gx * large / 4, 0.02, 0), ACIER)
				k:bloc(V(large, 0.06, 0.3), CFrame.new(0, 0.02, gx * long / 4), ACIER)
			end
			for _, c in { { large + 2.4, 0.5, 0.5, 0, long / 2 + 1 }, { large + 2.4, 0.5, 0.5, 0, -long / 2 - 1 } } do
				k:bloc(V(c[1], c[2], c[3]), CFrame.new(c[4], 0.05, c[5]), neon)
			end
			for _, sx in { -1, 1 } do
				k:bloc(V(0.5, 0.5, long + 2.4), CFrame.new(sx * (large / 2 + 1), 0.05, 0), neon)
			end
			for i = 1, 9 do
				local yy = -5 - i * 8
				local fenetre = if (i * 7 + x) % 3 < 1 then S(255, 210, 140, M.Neon, 0.25) else S(70, 110, 160, M.Neon, 0.55)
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
end

local function citerne(k: K, cf: CFrame)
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
end

local function antenne(k: K, cf: CFrame, h: number)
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
end

-- Abri d'escalier : une petite maison sur le toit, on peut grimper dessus
local function abri(k: K, cf: CFrame, neon: Kit.Style)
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
end

-- Panneau publicitaire géant : un mur pour courir, avec une affiche animée de néons
local function panneau(k: K, cf: CFrame, neon: Kit.Style, neon2: Kit.Style, motif: number)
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
end

local function passerelle(k: K, a: Vector3, b: Vector3)
	local cf = CFrame.lookAt((a + b) / 2, b)
	local l = (b - a).Magnitude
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
end

local Toits = {
	id = "Toits",
	nom = "Toits de Néo-Cité",
	description = "Des gratte-ciel, des panneaux géants et le vide en dessous.",
	accent = Color3.fromRGB(255, 60, 170),
	vide = -45,
	gravite = 196.2,
	lumiere = {
		ClockTime = 0,
		Brightness = 1.5,
		ExposureCompensation = 0.35,
		Ambient = Color3.fromRGB(52, 40, 78),
		OutdoorAmbient = Color3.fromRGB(78, 62, 118),
		ColorShift_Top = Color3.fromRGB(150, 90, 200),
		ColorShift_Bottom = Color3.fromRGB(20, 60, 90),
		etoiles = 1800,
		brume = { Density = 0.34, Offset = 0.1, Color = Color3.fromRGB(84, 52, 124), Decay = Color3.fromRGB(26, 20, 70), Glare = 0.2, Haze = 2.2 },
		teinte = Color3.fromRGB(245, 235, 255),
	},
}

function Toits.construire(k: K)
	-- Place centrale : la tour la plus large, avec l'héliport et l'hologramme
	immeuble(k, 0, 0, 58, 58, 0, ROSE)
	k:cylindre(15, 1.4, CFrame.new(0, 0.7, 0), BETON_CLAIR)
	k:decor(function()
		k:anneau(14.4, 0.6, 0.15, CFrame.new(0, 1.45, 0), JAUNE, 28)
		k:bloc(V(2, 0.12, 11), CFrame.new(-3.6, 1.46, 0), BLANC)
		k:bloc(V(2, 0.12, 11), CFrame.new(3.6, 1.46, 0), BLANC)
		k:bloc(V(6, 0.12, 2), CFrame.new(0, 1.46, 0), BLANC)
		-- hologramme : une planète et ses anneaux au-dessus de la piste
		local holo = k:groupe("Hologramme", CFrame.new(0, 34, 0), function()
			k:boule(5, CFrame.new(0, 34, 0), S(90, 200, 255, M.ForceField, 0))
			k:anneau(9, 0.5, 0.5, CFrame.new(0, 34, 0) * CFrame.Angles(0.45, 0, 0.2), CYAN, 24)
			k:anneau(11.5, 0.35, 0.35, CFrame.new(0, 34, 0) * CFrame.Angles(-0.3, 0, 0.35), ROSE, 24)
		end)
		k:animer(holo, "Tourne", { Vitesse = 0.5 })
	end)
	k:grappin(V(0, 46, 0))
	k:lumiere(V(0, 26, 0), Color3.fromRGB(90, 200, 255), 60, 2.2)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:trampoline(V(0, 0, 24.5), 118, V(0, 0, 1), 46)
			k:bloc(V(8, 3.4, 2), CFrame.new(17, 1.7, 17) * CFrame.Angles(0, math.pi / 4, 0), BETON)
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
				k:bloc(V(12, 3, 3), CFrame.new(4, 1.5, -10), BETON)
				k:bloc(V(3, 6, 3), CFrame.new(-8, 3, -12), BETON_CLAIR)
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
				k:bloc(V(10, 3, 3), CFrame.new(-6, 1.5, -5) * CFrame.Angles(0, 0.7, 0), BETON)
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
				k:bloc(V(1.2, 70, 1.2), CFrame.new(44, -24, 58), ACIER)
				k:bloc(V(1.2, 70, 1.2), CFrame.new(-26, -24, 44), ACIER)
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
			local r = 128 + (i % 3) * 22
			local depart = V(math.cos(a) * r, -14 + (i % 4) * 13, math.sin(a) * r)
			local fin = V(math.cos(a + 2.1) * r, depart.Y, math.sin(a + 2.1) * r)
			local cf = CFrame.lookAt(depart, fin)
			local voiture = k:groupe("Voiture", cf, function()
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
			local r = 210 + (i * 53 % 150)
			local h = 90 + (i * 37 % 130)
			local l = 26 + (i * 17 % 26)
			local cf = CFrame.Angles(0, a, 0) * CFrame.new(r, -110 + h / 2, 0)
			k:bloc(V(l, h, l), cf, FACADE)
			local neon = NEONS[i % 6 + 1]
			k:bloc(V(0.4, h * 0.7, 1.2), cf * CFrame.new(-l / 2 - 0.3, 0, (i % 5 - 2) * 3), neon)
			for q = 1, 3 do
				k:bloc(V(0.4, 1.6, l * 0.8), cf * CFrame.new(-l / 2 - 0.2, h / 2 - q * 14, 0), S(255, 205, 140, M.Neon, 0.35))
			end
		end
		-- Mer de nuages violets
		for i = 0, 5 do
			k:bloc(V(900, 1, 900), CFrame.new(0, -62 - i * 5, 0), S(96, 60, 150, M.SmoothPlastic, 0.72 - i * 0.05))
		end
	end)
	k:particules(V(220, 1, 220), CFrame.new(0, 70, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 40,
		Lifetime = NumberRange.new(7, 11),
		Speed = NumberRange.new(7, 11),
		EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.16),
		Transparency = NumberSequence.new(0.45),
		LightEmission = 0.8,
		Color = ColorSequence.new(Color3.fromRGB(170, 190, 255)),
	})
end

return Toits
