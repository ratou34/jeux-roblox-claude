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
local SOMBRE = S(62, 60, 88, M.Metal, 0, 0.1)
local BITUME = S(66, 63, 92, M.Asphalt)
local TROTTOIR = S(104, 100, 134, M.Concrete)
local BETON = S(116, 112, 146, M.Concrete)
local FACADE = S(78, 73, 110, M.SmoothPlastic, 0, 0.12)
local FENETRE = S(214, 150, 190, M.Neon)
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
		ClockTime = 20.6, -- une grosse lune, assez basse pour qu'on la voie en jouant
		Brightness = 2.2,
		ExposureCompensation = 0.12, -- (la plus sombre des cartes : les adversaires se détachaient mal des murs)
		Ambient = Color3.fromRGB(166, 156, 204),
		OutdoorAmbient = Color3.fromRGB(184, 172, 226),
		ColorShift_Top = Color3.fromRGB(150, 120, 200),
		ColorShift_Bottom = Color3.fromRGB(90, 40, 110),
		etoiles = 4500,
		brume = { Density = 0.2, Offset = 0.15, Color = Color3.fromRGB(126, 84, 178), Decay = Color3.fromRGB(86, 40, 128), Glare = 0, Haze = 1.4 },
		teinte = Color3.fromRGB(244, 238, 255),
		lune = 34,
		nuages = { Cover = 0.55, Density = 0.4, Color = Color3.fromRGB(150, 104, 190) },
	},
}

type K = Kit.Kit

local ROSE_PIECE = Color3.fromRGB(226, 128, 190) -- lumière dans les appartements
local BLEU_PIECE = Color3.fromRGB(112, 176, 214)
local ROUGE = Color3.fromRGB(255, 60, 90)

-- Les modules de l'arène, habillés par les modèles 3D
local HABITS: { [string]: Kit.Habit } = {
	Dalle = { modele = "NeonSol", cf = CFrame.new(0, 1.08, 0), garder = true },
	Mur = { modele = "NeonMur" },
	Pilier = { modele = "NeonPilier" },
	Bloc = { modele = "NeonBloc", C = Color3.fromRGB(200, 200, 235) },
	Rampe = { modele = "NeonRampe", C = Color3.fromRGB(90, 190, 220) },
	Plateforme = { modele = "NeonPlateforme" },
	Caisse = { modele = "NeonCaisse" },
	Barriere = { modele = "NeonBarriere" },
}

-- Un dessin en tubes de néon, posé sur un mur (cf : centre du dessin, tourné vers +Z)
local function dessin(k: K, nom: string, cf: CFrame, ech: number, a: Kit.Style, b: Kit.Style)
	k:modele(nom, cf, { ech = V(ech, ech, 1), A = a.couleur, B = b.couleur })
end

-- Un immeuble du quartier ; on peut jouer sur son toit (à la hauteur h).
local function immeuble(k: K, x: number, z: number, large: number, long: number, h: number, neon: Kit.Style, bas: number?)
	local b = bas or 0
	k:dans(CFrame.new(x, b, z), function()
		k:bloc(V(large, h, long), CFrame.new(0, h / 2, 0), FACADE)
		k:bloc(V(large + 1.6, 1.2, long + 1.6), CFrame.new(0, h - 0.6, 0), TROTTOIR)
		local autre = if neon == CYAN then MAGENTA else CYAN
		local teintes: Kit.Options = { A = neon.couleur, B = autre.couleur, C = if (x + z) % 4 < 2 then ROSE_PIECE else BLEU_PIECE }
		local bas3D = if bas then { "NeonFacadeB" } else { "NeonFacadeC" }
		local rdc = math.min(h, 10)
		local habille = k:murer(bas3D, CFrame.identity, large, rdc, long, Vector2.new(20, 10), teintes)
		if habille and h - rdc > 2 then
			k:murer({ "NeonFacadeA", "NeonFacadeB" }, CFrame.new(0, rdc, 0), large, h - rdc, long, Vector2.new(20, 10), teintes)
		end
		if habille then
			k:carreler("NeonSol", CFrame.new(0, h + 0.03, 0), large + 1, long + 1)
		end
		k:decor(function()
			for _, s in { -1, 1 } do
				k:bloc(V(large + 2, 0.4, 0.4), CFrame.new(0, h - 0.2, s * (long / 2 + 0.9)), neon)
				k:bloc(V(0.4, 0.4, long + 2), CFrame.new(s * (large / 2 + 0.9), h - 0.2, 0), neon)
				for etage = 1, if habille then 0 else math.floor((h - 3) / 6) do
					k:bloc(V(large * 0.84, 1.9, 0.2), CFrame.new(0, etage * 6 - 1, s * (long / 2 + 0.05)), if (etage + x) % 2 < 1 then FENETRE else VERRE)
					k:bloc(V(0.2, 1.9, long * 0.84), CFrame.new(s * (large / 2 + 0.05), etage * 6 - 1, 0), if (etage + z) % 2 < 1 then VERRE else FENETRE)
				end
			end
		end)
	end)
end

-- Écran géant posé au sol : un mur pour courir
local function ecran(k: K, cf: CFrame, long: number, neon: Kit.Style, neon2: Kit.Style, motif: string)
	k:dans(cf, function()
		for _, s in { 1, -1 } do
			dessin(k, motif, CFrame.Angles(0, if s > 0 then 0 else math.pi, 0) * CFrame.new(0, 9.2, 0.95), math.min(1, long / 36) * 0.92, neon, neon2)
		end
		k:lumiere(V(0, 9, 7), neon.couleur, 34, 1.3)
		k:lumiere(V(0, 9, -7), neon.couleur, 34, 1.3)
		k:habiller("NeonCadre", CFrame.identity, { ech = V(long / 40, 1, 1), A = neon.couleur, B = neon2.couleur }, function()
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
	end)
end

local function lampadaire(k: K, p: Vector3, couleur: Kit.Style)
	k:habiller("NeonLampadaire", CFrame.new(p), { A = couleur.couleur, B = couleur.couleur }, function()
		k:bloc(V(0.8, 13, 0.8), CFrame.new(p + V(0, 6.5, 0)), SOMBRE)
		k:decor(function()
			k:bloc(V(5, 0.5, 1), CFrame.new(p + V(0, 13, 0)), SOMBRE)
			k:bloc(V(4.4, 0.25, 0.7), CFrame.new(p + V(0, 12.7, 0)), couleur)
		end)
	end)
	k:lumiere(p + V(0, 11.5, 0), couleur.couleur, 52, 2.2)
end

local function voitureGaree(k: K, cf: CFrame, neon: Kit.Style)
	k:dans(cf, function()
		k:habiller("NeonVoiture", CFrame.identity, { A = ROUGE, B = neon.couleur, C = Color3.fromRGB(225, 235, 255) }, function()
		k:bloc(V(5.4, 2.4, 12), CFrame.new(0, 1.4, 0), SOMBRE)
		k:bloc(V(4.6, 1.8, 6), CFrame.new(0, 3.5, 0.6), VERRE)
		k:decor(function()
			k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, -6.05), S(235, 240, 255, M.Neon))
			k:bloc(V(5, 0.3, 0.2), CFrame.new(0, 1.8, 6.05), S(255, 40, 40, M.Neon))
			k:bloc(V(5.6, 0.2, 9), CFrame.new(0, 0.6, 0), neon)
		end)
		end)
	end)
end

-- Le quartier autour de l'arène : quatre côtés identiques, aux couleurs différentes
local function quartier(k: K, i: number)
	local n1 = ({ CYAN, MAGENTA, JAUNE, VIOLET })[i + 1]
	local n2 = ({ MAGENTA, JAUNE, VIOLET, CYAN })[i + 1]
	k:bloc(V(378, 3, 122), CFrame.new(61, -1.5, 189), BITUME)
	k:carreler("NeonSol", CFrame.new(61, 0, 189), 378, 122)
	k:decor(function()
		for q = 0, 14 do -- marquage au sol
			k:bloc(V(10, 0.16, 0.7), CFrame.new(-112 + q * 24, 0.08, 142), n1)
		end
		k:bloc(V(330, 0.16, 0.5), CFrame.new(60, 0.08, 150), n2)
		k:bloc(V(330, 0.16, 0.5), CFrame.new(60, 0.08, 134), n2)
	end)
	-- place devant l'entrée de l'arène
	k:cylindre(17, 1, CFrame.new(0, 0.5, 184), TROTTOIR)
	local socle = k:habiller("NeonSocle", CFrame.new(0, 0.98, 184), { A = n1.couleur, B = n2.couleur }, function()
		k:cylindre(7, 3, CFrame.new(0, 2.5, 184), BETON)
		k:decor(function()
			k:anneau(7, 0.4, 0.3, CFrame.new(0, 4, 184), n2, 20)
		end)
	end)
	-- le portique rouge à l'entrée de l'arène
	k:modele("NeonTorii", CFrame.new(0, 0, 160) * CFrame.Angles(0, math.pi, 0), { ech = V(1.25, 1.25, 1.25), A = n1.couleur, B = n2.couleur })
	for _, x in { -10.3, 10.3 } do
		k:bloc(V(2, 22, 2), CFrame.new(x, 11, 160), S(170, 44, 62, M.SmoothPlastic))
	end
	k:decor(function()
		k:anneau(16.4, 0.5, 0.15, CFrame.new(0, 1.05, 184), n1, 28)
		local holo = k:groupe("Hologramme", CFrame.new(0, 17, 184), function()
			if not k:modele("NeonOni", CFrame.new(0, 16, 184), { A = n1.couleur, B = n2.couleur }) then
				k:bloc(V(5, 5, 5), CFrame.new(0, 17, 184) * CFrame.Angles(0.8, 0, 0.6), S(90, 200, 255, M.ForceField))
				k:anneau(6, 0.35, 0.35, CFrame.new(0, 17, 184) * CFrame.Angles(0.4, 0, 0), n1, 20)
			end
		end)
		if socle then -- le faisceau de lumière entre le socle et l'anneau
			k:cylindre(4.6, 22, CFrame.new(0, 15.2, 184), S(n1.couleur.R * 255, n1.couleur.G * 255, n1.couleur.B * 255, M.Neon, 0.9))
			k:cylindre(8.2, 22, CFrame.new(0, 15.2, 184), S(n2.couleur.R * 255, n2.couleur.G * 255, n2.couleur.B * 255, M.Neon, 0.95))
		end
		k:animer(holo, "Tourne", { Vitesse = 0.6 })
	end)
	k:lumiere(V(0, 15, 184), n1.couleur, 60, 2.6)
	k:grappin(V(0, 44, 184))
	k:soin(V(0, 4, 184))
	-- les immeubles
	immeuble(k, 92, 186, 40, 46, 20, n1)
	immeuble(k, 92, 194, 26, 26, 12, n2, 20)
	immeuble(k, -92, 194, 46, 34, 13, n2)
	immeuble(k, 196, 192, 50, 50, 16, n2)
	immeuble(k, 200, 200, 32, 32, 20, n1, 16)
	-- enseignes et dessins sur les façades
	dessin(k, ({ "NeonArtDragon", "NeonArtTitre", "NeonArtOni", "NeonArtDragon" })[i + 1], CFrame.new(92, 27, 180.6) * CFrame.Angles(0, math.pi, 0), 0.8, n1, n2)
	dessin(k, ({ "NeonArtTitre", "NeonArtOni", "NeonArtDragon", "NeonArtTitre" })[i + 1], CFrame.new(200, 28, 183.4) * CFrame.Angles(0, math.pi, 0), 0.95, n2, n1)
	k:modele("NeonEnseigne", CFrame.new(71.8, 11, 186) * CFrame.Angles(0, -math.pi / 2, 0), { A = n1.couleur, B = n2.couleur })
	k:modele("NeonEnseigne", CFrame.new(170.8, 9, 196) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.9, 0.9, 1), A = n2.couleur, B = n1.couleur })
	k:modele("NeonEnseigne", CFrame.new(-68.8, 8.5, 196) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(0.7, 0.7, 1), A = n2.couleur, B = n1.couleur })
	k:lumiere(V(92, 28, 172), n1.couleur, 46, 2)
	k:lumiere(V(200, 28, 175), n2.couleur, 46, 2)
	k:lumiere(V(-92, 20, 190), n2.couleur, 46, 1.6)
	k:lumiere(V(66, 11, 186), n2.couleur, 36, 1.6)
	k:lumiere(V(-20, 12, 208), n2.couleur, 44, 1.6)
	k:lumiere(V(140, 12, 210), n1.couleur, 46, 1.6)
	for _, t in { { 84, 32, 198 }, { 100, 32, 198 }, { 194, 36, 206 } } do
		k:habiller("NeonToiture", CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(0, math.pi, 0), { ech = V(0.9, 0.9, 0.9), B = n1.couleur }, function()
			k:bloc(V(9.9, 4.1, 6.3), CFrame.new(t[1], t[2] + 2.05, t[3]), SOMBRE)
		end)
	end
	k:habiller("NeonRampe", CFrame.new(-92, 6.5, 164), { ech = V(12 / 16, 13 / 8, 26 / 32), B = n2.couleur, C = n1.couleur }, function()
		k:coin(V(12, 13, 26), CFrame.new(-92, 6.5, 164), BETON) -- rampe vers le toit
	end)
	k:remonter(V(92, 0, 152), V(0, 0, 1), 20)
	k:remonter(V(196, 0, 156), V(0, 0, 1), 16)
	k:remonter(V(180, 16, 178), V(1, 0, 1), 20, 8)
	k:remonter(V(38, 0, 214), V(0, 0, 1), 22, 14)
	k:trampoline(V(-28, 0, 160), 118, V(0, 0, -1), 60)
	-- l'autoroute suspendue fait tout le tour de la carte
	local route = false
	for q = 0, 17 do
		route = k:modele("NeonRoute", CFrame.new(-222 + 458 / 18 * (q + 0.5), 22.06, 236), { A = n1.couleur, B = n2.couleur })
	end
	k:cacher(route, function()
	k:bloc(V(458, 2, 14), CFrame.new(7, 21, 236), TROTTOIR)
	k:decor(function()
		k:bloc(V(458, 0.5, 0.5), CFrame.new(7, 22.1, 229.2), n1)
		k:bloc(V(458, 0.5, 0.5), CFrame.new(7, 22.1, 242.8), n2)
		for q = 0, 17 do
			k:bloc(V(9, 0.08, 0.5), CFrame.new(-206 + q * 25, 22.04, 236), S(230, 235, 250, M.SmoothPlastic))
		end
	end)
	end)
	for q = 0, 6 do
		k:habiller("NeonPile", CFrame.new(-190 + q * 66, 0, 236), { A = n1.couleur, B = n2.couleur }, function()
			k:bloc(V(5, 20, 5), CFrame.new(-190 + q * 66, 10, 236), BETON)
		end)
		if q % 2 == 0 then
			k:lumiere(V(-190 + q * 66, 27, 236), n1.couleur, 40, 1.4)
		end
	end
	for _, x in { -50, 150 } do
		k:habiller("NeonRampe", CFrame.new(x, 11, 206), { ech = V(12 / 16, 22 / 8, 46 / 32), B = n1.couleur, C = n2.couleur }, function()
			k:coin(V(12, 22, 46), CFrame.new(x, 11, 206), BETON)
		end)
	end
	for _, x in { -150, -10, 70, 200 } do -- des abris sur l'autoroute
		local cf = CFrame.new(x, 23.7, 236 + (x % 3 - 1) * 3)
		k:habiller("NeonBarriere", cf, { ech = V(7 / 16.2, 3.4 / 4, 3 / 2), A = n2.couleur }, function()
			k:bloc(V(7, 3.4, 3), cf, BETON)
		end)
	end
	-- murs pour courir, voitures, caisses
	ecran(k, CFrame.new(48, 0, 178) * CFrame.Angles(0, math.pi / 2, 0), 40, n1, n2, ({ "NeonArtOni", "NeonArtDragon", "NeonArtTitre", "NeonArtFleches" })[i + 1])
	ecran(k, CFrame.new(-40, 0, 208), 36, n2, n1, ({ "NeonArtTitre", "NeonArtFleches", "NeonArtDragon", "NeonArtOni" })[i + 1])
	ecran(k, CFrame.new(146, 0, 168) * CFrame.Angles(0, math.pi / 2, 0), 34, n2, n1, ({ "NeonArtFleches", "NeonArtOni", "NeonArtFleches", "NeonArtDragon" })[i + 1])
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
	k:tapisser({ "NeonFacadeB" }, CFrame.new(1.5, 0, 250.2) * CFrame.Angles(0, math.pi, 0), 503, 14, Vector2.new(28, 14), { ech = V(1, 1, 0.6), B = n2.couleur, C = if i % 2 == 0 then ROSE_PIECE else BLEU_PIECE })
	k:decor(function()
		k:bloc(V(500, 0.5, 0.3), CFrame.new(0, 13, 249.9), n1)
		k:bloc(V(500, 0.3, 0.3), CFrame.new(0, 3, 249.9), n2)
	end)
end

function Neon.construire(k: K)
	k.couleurs = { A = MAGENTA.couleur, B = CYAN.couleur, C = ROSE_PIECE }
	for nom, habit in HABITS do
		k.habits[nom] = habit
	end
	-- les quatre anciens trous sont fermés : un sol de verre lumineux
	for _, x in { -48, 48 } do
		for _, z in { -48, 48 } do
			k:bloc(V(32, 2, 32), CFrame.new(x, -1, z), S(70, 66, 104, M.Glass, 0, 0.2))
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
			if not k:modele("NeonOni", CFrame.new(0, 75, 0), { ech = V(1.5, 1.5, 1.5) }) then
				k:boule(6, CFrame.new(0, 74, 0), S(90, 200, 255, M.ForceField))
			end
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
				local neon = if i % 3 == 0 then JAUNE elseif i % 3 == 1 then CYAN else MAGENTA
				if k:modele("NeonVolante", cf, { A = ROUGE, B = neon.couleur, C = Color3.fromRGB(230, 238, 255), ombre = false }) then
					return
				end
				k:dans(cf, function()
					k:bloc(V(3.4, 1.2, 8), CFrame.new(), SOMBRE)
					k:bloc(V(2.8, 1.1, 3.6), CFrame.new(0, 1.1, 0.4), VERRE)
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, -4), S(235, 240, 255, M.Neon))
					k:bloc(V(3, 0.3, 0.3), CFrame.new(0, 0, 4), S(255, 40, 40, M.Neon))
					k:bloc(V(2.6, 0.15, 6), CFrame.new(0, -0.7, 0), neon)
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
			local n1, n2 = ({ CYAN, MAGENTA, JAUNE, VIOLET })[i % 4 + 1], ({ MAGENTA, CYAN, MAGENTA, CYAN })[i % 4 + 1]
			if k:modele(if i % 2 == 0 then "NeonTourA" else "NeonTourB", cf * CFrame.new(0, -h / 2, 0) * CFrame.Angles(0, -math.pi / 2, 0), {
				ech = V(l / 30, h / 105, l / 30), A = n2.couleur, B = n1.couleur, C = if i % 3 == 0 then BLEU_PIECE else ROSE_PIECE, ombre = false,
			}) then
				continue
			end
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
