--!strict
-- 🏙️ ARÈNE NÉON : la première carte, dessinée dans Blender (voir blender/generer_modeles.py).
-- Ici on pose sa disposition, puis on ajoute la vie autour : circulation, hologrammes, pluie fine.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local CYAN = S(0, 225, 255, M.Neon)
local MAGENTA = S(255, 50, 190, M.Neon)
local JAUNE = S(255, 205, 60, M.Neon)
local SOMBRE = S(26, 29, 42, M.Metal, 0, 0.1)
local BITUME = S(27, 30, 42, M.Asphalt)
local TROTTOIR = S(52, 57, 74, M.Concrete)
local BETON = S(66, 72, 92, M.Concrete)
local FACADE = S(22, 25, 38, M.SmoothPlastic, 0, 0.12)
local FENETRE = S(186, 156, 112, M.Neon)
local VIOLET = S(150, 80, 255, M.Neon)
local VERRE = S(70, 130, 190, M.Glass, 0.3, 0.2)

local Neon = {
	id = "Neon",
	nom = "Arène Néon",
	description = "L'arène au centre, et tout un quartier autour : rues, toits et autoroute suspendue.",
	accent = Color3.fromRGB(0, 225, 255),
	vide = -60,
	gravite = 196.2,
	lumiere = {
		ClockTime = 0,
		Brightness = 1.6,
		ExposureCompensation = 0.3,
		Ambient = Color3.fromRGB(54, 58, 84),
		OutdoorAmbient = Color3.fromRGB(92, 100, 140),
		ColorShift_Top = Color3.fromRGB(120, 140, 200),
		ColorShift_Bottom = Color3.fromRGB(40, 20, 60),
		etoiles = 4500,
		brume = { Density = 0.24, Offset = 0.15, Color = Color3.fromRGB(58, 66, 118), Decay = Color3.fromRGB(34, 22, 66), Glare = 0.35, Haze = 1.6 },
		teinte = Color3.fromRGB(235, 240, 255),
	},
}

type K = Kit.Kit

-- Un immeuble du quartier ; on peut jouer sur son toit (à la hauteur h).
local function immeuble(k: K, x: number, z: number, large: number, long: number, h: number, neon: Kit.Style, bas: number?)
	local b = bas or 0
	k:dans(CFrame.new(x, b, z), function()
		k:bloc(V(large, h, long), CFrame.new(0, h / 2, 0), FACADE)
		k:bloc(V(large + 1.6, 1.2, long + 1.6), CFrame.new(0, h - 0.6, 0), TROTTOIR)
		k:decor(function()
			for _, s in { -1, 1 } do
				k:bloc(V(large + 2, 0.4, 0.4), CFrame.new(0, h - 0.2, s * (long / 2 + 0.9)), neon)
				k:bloc(V(0.4, 0.4, long + 2), CFrame.new(s * (large / 2 + 0.9), h - 0.2, 0), neon)
				for etage = 1, math.floor((h - 3) / 6) do
					k:bloc(V(large * 0.84, 1.9, 0.2), CFrame.new(0, etage * 6 - 1, s * (long / 2 + 0.05)), if (etage + x) % 2 < 1 then FENETRE else VERRE)
					k:bloc(V(0.2, 1.9, long * 0.84), CFrame.new(s * (large / 2 + 0.05), etage * 6 - 1, 0), if (etage + z) % 2 < 1 then VERRE else FENETRE)
				end
			end
		end)
	end)
end

-- Écran géant posé au sol : un mur pour courir
local function ecran(k: K, cf: CFrame, long: number, neon: Kit.Style, neon2: Kit.Style)
	k:dans(cf, function()
		k:bloc(V(long, 16, 2), CFrame.new(0, 9, 0), FACADE)
		k:bloc(V(long + 1, 1.4, 3.4), CFrame.new(0, 0.7, 0), BETON)
		k:decor(function()
			for _, s in { -1.1, 1.1 } do
				k:bloc(V(long, 0.4, 0.3), CFrame.new(0, 16.6, s), neon)
				k:bloc(V(long, 0.4, 0.3), CFrame.new(0, 2, s), neon)
				for i = -3, 3 do
					k:bloc(V(long / 12, 3 + (i * i * 7 % 8), 0.2), CFrame.new(i * long / 8, 9, s), if i % 2 == 0 then neon2 else neon)
				end
			end
		end)
	end)
end

local function lampadaire(k: K, p: Vector3, couleur: Kit.Style)
	k:bloc(V(0.8, 13, 0.8), CFrame.new(p + V(0, 6.5, 0)), SOMBRE)
	k:decor(function()
		k:bloc(V(5, 0.5, 1), CFrame.new(p + V(0, 13, 0)), SOMBRE)
		k:bloc(V(4.4, 0.25, 0.7), CFrame.new(p + V(0, 12.7, 0)), couleur)
	end)
	k:lumiere(p + V(0, 11.5, 0), couleur.couleur, 44, 1.7)
end

local function voitureGaree(k: K, cf: CFrame, neon: Kit.Style)
	k:dans(cf, function()
		k:bloc(V(5.4, 2.4, 12), CFrame.new(0, 1.4, 0), SOMBRE)
		k:bloc(V(4.6, 1.8, 6), CFrame.new(0, 3.5, 0.6), VERRE)
		k:decor(function()
			k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, -6.05), S(235, 240, 255, M.Neon))
			k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, 6.05), S(255, 40, 40, M.Neon))
			k:bloc(V(5.6, 0.2, 9), CFrame.new(0, 0.6, 0), neon)
		end)
	end)
end

-- Le quartier autour de l'arène : quatre côtés identiques, aux couleurs différentes
local function quartier(k: K, i: number)
	local n1 = ({ CYAN, MAGENTA, JAUNE, VIOLET })[i + 1]
	local n2 = ({ MAGENTA, JAUNE, VIOLET, CYAN })[i + 1]
	k:bloc(V(378, 3, 122), CFrame.new(61, -1.5, 189), BITUME)
	k:decor(function()
		for q = 0, 14 do -- marquage au sol
			k:bloc(V(10, 0.08, 0.7), CFrame.new(-112 + q * 24, 0.04, 142), n1)
		end
		k:bloc(V(330, 0.08, 0.5), CFrame.new(60, 0.04, 150), TROTTOIR)
		k:bloc(V(330, 0.08, 0.5), CFrame.new(60, 0.04, 134), TROTTOIR)
	end)
	-- place devant l'entrée de l'arène
	k:cylindre(17, 1, CFrame.new(0, 0.5, 184), TROTTOIR)
	k:cylindre(7, 3, CFrame.new(0, 2.5, 184), BETON)
	k:decor(function()
		k:anneau(16.4, 0.5, 0.15, CFrame.new(0, 1.05, 184), n1, 28)
		k:anneau(7, 0.4, 0.3, CFrame.new(0, 4, 184), n2, 20)
		local holo = k:groupe("Hologramme", CFrame.new(0, 17, 184), function()
			k:bloc(V(5, 5, 5), CFrame.new(0, 17, 184) * CFrame.Angles(0.8, 0, 0.6), S(90, 200, 255, M.ForceField))
			k:anneau(6, 0.35, 0.35, CFrame.new(0, 17, 184) * CFrame.Angles(0.4, 0, 0), n1, 20)
		end)
		k:animer(holo, "Tourne", { Vitesse = 0.6 })
	end)
	k:lumiere(V(0, 15, 184), n1.couleur, 48, 1.8)
	k:grappin(V(0, 44, 184))
	k:soin(V(0, 4, 184))
	-- les immeubles
	immeuble(k, 92, 186, 40, 46, 20, n1)
	immeuble(k, 92, 194, 26, 26, 12, n2, 20)
	immeuble(k, -92, 194, 46, 34, 13, n2)
	immeuble(k, 196, 192, 50, 50, 16, n2)
	immeuble(k, 200, 200, 32, 32, 20, n1, 16)
	k:coin(V(12, 13, 26), CFrame.new(-92, 6.5, 164), BETON) -- rampe vers le toit
	k:remonter(V(92, 0, 152), V(0, 0, 1), 20)
	k:remonter(V(196, 0, 156), V(0, 0, 1), 16)
	k:remonter(V(180, 16, 178), V(1, 0, 1), 20, 8)
	k:remonter(V(38, 0, 214), V(0, 0, 1), 22, 14)
	k:trampoline(V(-28, 0, 160), 118, V(0, 0, -1), 60)
	-- l'autoroute suspendue fait tout le tour de la carte
	k:bloc(V(458, 2, 14), CFrame.new(7, 21, 236), TROTTOIR)
	k:decor(function()
		k:bloc(V(458, 0.5, 0.5), CFrame.new(7, 22.1, 229.2), n1)
		k:bloc(V(458, 0.5, 0.5), CFrame.new(7, 22.1, 242.8), n2)
		for q = 0, 17 do
			k:bloc(V(9, 0.08, 0.5), CFrame.new(-206 + q * 25, 22.04, 236), S(230, 235, 250, M.SmoothPlastic))
		end
	end)
	for q = 0, 6 do
		k:bloc(V(5, 20, 5), CFrame.new(-190 + q * 66, 10, 236), BETON)
	end
	k:coin(V(12, 22, 46), CFrame.new(-50, 11, 206), BETON)
	k:coin(V(12, 22, 46), CFrame.new(150, 11, 206), BETON)
	for _, x in { -150, -10, 70, 200 } do -- des abris sur l'autoroute
		k:bloc(V(7, 3.4, 3), CFrame.new(x, 23.7, 236 + (x % 3 - 1) * 3), BETON)
	end
	-- murs pour courir, voitures, caisses
	ecran(k, CFrame.new(48, 0, 178) * CFrame.Angles(0, math.pi / 2, 0), 40, n1, n2)
	ecran(k, CFrame.new(-40, 0, 208), 36, n2, n1)
	ecran(k, CFrame.new(146, 0, 168) * CFrame.Angles(0, math.pi / 2, 0), 34, n2, n1)
	voitureGaree(k, CFrame.new(22, 0, 147) * CFrame.Angles(0, 1.5, 0), n1)
	voitureGaree(k, CFrame.new(-66, 0, 140) * CFrame.Angles(0, 1.7, 0), n2)
	voitureGaree(k, CFrame.new(120, 0, 146) * CFrame.Angles(0, 1.6, 0), n2)
	voitureGaree(k, CFrame.new(-20, 0, 214) * CFrame.Angles(0, 0.4, 0), n1)
	for _, c in { { 24, 0, 204 }, { 30, 0, 200 }, { 128, 0, 200 }, { -126, 0, 214 }, { -126, 6, 214 }, { 104, 20, 170 }, { 176, 16, 204 }, { -106, 13, 200 } } do
		k:module("Caisse", CFrame.new(c[1], c[2] + 3, c[3]))
	end
	lampadaire(k, V(66, 0, 152), n1)
	lampadaire(k, V(-60, 0, 156), n2)
	lampadaire(k, V(168, 0, 150), n2)
	lampadaire(k, V(-116, 0, 172), n1)
	lampadaire(k, V(20, 0, 224), n2)
	k:grappin(V(120, 46, 190))
	k:grappin(V(-66, 40, 180))
	k:grappin(V(150, 60, 150))
	k:apparition(V(-92, 13, 196))
	k:apparition(V(140, 0, 214))
	-- le muret du bord
	k:bloc(V(503, 14, 3), CFrame.new(1.5, 7, 251.5), FACADE)
	k:decor(function()
		k:bloc(V(500, 0.5, 0.3), CFrame.new(0, 13, 249.9), n1)
		k:bloc(V(500, 0.3, 0.3), CFrame.new(0, 3, 249.9), n2)
	end)
end

function Neon.construire(k: K)
	-- les quatre anciens trous sont fermés : un sol de verre lumineux
	for _, x in { -48, 48 } do
		for _, z in { -48, 48 } do
			k:bloc(V(32, 2, 32), CFrame.new(x, -1, z), S(34, 58, 88, M.Glass, 0, 0.25))
			k:decor(function()
				k:anneau(9, 0.4, 0.1, CFrame.new(x, 0.03, z), MAGENTA, 24)
				k:anneau(4, 0.3, 0.1, CFrame.new(x, 0.03, z), CYAN, 16)
			end)
		end
	end
	for _, element in Assembleur.carte() do
		local nom: string, cf: CFrame, attributs: { [string]: any } = element[1], element[2], element[3]
		-- l'enceinte s'ouvre en grand au milieu de chaque côté, vers le quartier
		local p = cf.Position
		if nom == "Mur" and math.max(math.abs(p.X), math.abs(p.Z)) > 120 and math.min(math.abs(p.X), math.abs(p.Z)) < 60 then
			continue
		end
		if nom == "Apparition" then
			k:apparition(cf.Position)
			continue
		end
		local modele = k:module(nom, cf)
		for cle, valeur in attributs do
			modele:SetAttribute(cle, valeur)
		end
		if nom == "Trampoline" or nom == "PointGrappin" or nom == "Soin" then
			k:marquer(modele, nom)
		end
	end
	k:autour(4, function(i)
		quartier(k, i)
	end)
	k:limites(250, -20, 320)

	k:decor(function()
		-- hologramme au-dessus du centre
		local holo = k:groupe("Hologramme", CFrame.new(0, 74, 0), function()
			k:boule(6, CFrame.new(0, 74, 0), S(90, 200, 255, M.ForceField))
			k:anneau(11, 0.5, 0.5, CFrame.new(0, 74, 0) * CFrame.Angles(0.4, 0, 0), CYAN, 26)
			k:anneau(14, 0.4, 0.4, CFrame.new(0, 74, 0) * CFrame.Angles(-0.3, 0, 0.4), MAGENTA, 28)
		end)
		k:animer(holo, "Tourne", { Vitesse = 0.4 })
		-- circulation autour de l'arène
		for i = 0, 9 do
			local a = i / 10 * 2 * math.pi
			local r = 215 + i % 3 * 34
			local depart = V(math.cos(a) * r, 66 + i % 4 * 18, math.sin(a) * r)
			local fin = V(math.cos(a + 1.9) * r, depart.Y, math.sin(a + 1.9) * r)
			local cf = CFrame.lookAt(depart, fin)
			local voiture = k:groupe("Voiture", cf, function()
				k:dans(cf, function()
					k:bloc(V(3.4, 1.2, 8), CFrame.new(), SOMBRE)
					k:bloc(V(2.8, 1.1, 3.6), CFrame.new(0, 1.1, 0.4), VERRE)
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, -4), S(235, 240, 255, M.Neon))
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, 4), S(255, 40, 40, M.Neon))
					k:bloc(V(2.6, 0.15, 6), CFrame.new(0, -0.7, 0), if i % 3 == 0 then JAUNE elseif i % 3 == 1 then CYAN else MAGENTA)
				end)
			end)
			k:animer(voiture, "Defile", { Vers = fin, Duree = 15 + i * 1.6 })
		end
		-- la ville autour
		for i = 1, 60 do
			local a = i / 60 * 2 * math.pi
			local h = 70 + (i * 37 % 120)
			local l = 30 + (i * 17 % 24)
			local cf = CFrame.Angles(0, a, 0) * CFrame.new(385 + (i * 53 % 110), h / 2 - 6, 0)
			k:bloc(V(l, h, l), cf, FACADE)
			k:bloc(V(0.4, h * 0.7, 1.2), cf * CFrame.new(-l / 2 - 0.3, 0, (i % 5 - 2) * 3), ({ CYAN, MAGENTA, JAUNE, VIOLET })[i % 4 + 1])
			for q = 1, 3 do
				k:bloc(V(0.4, 1.6, l * 0.8), cf * CFrame.new(-l / 2 - 0.2, h / 2 - q * 14, 0), FENETRE)
			end
		end
	end)
	k:particules(V(460, 1, 460), CFrame.new(0, 95, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 90,
		Lifetime = NumberRange.new(8, 12),
		Speed = NumberRange.new(7, 10),
		EmissionDirection = Enum.NormalId.Bottom,
		Size = NumberSequence.new(0.15),
		Transparency = NumberSequence.new(0.5),
		LightEmission = 0.8,
		Color = ColorSequence.new(Color3.fromRGB(150, 200, 255)),
	})
end

return Neon
