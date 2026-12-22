--!strict
-- 🌋 LA FORGE INFERNALE
-- Une forge géante dans un volcan. La lave a durci : on marche dessus, et des souffles brûlants
-- renvoient vers le haut. Au centre, l'enclume et son cercle rituel ; autour, un anneau de basalte,
-- une galerie en hauteur, puis les anciennes mines et leurs hauts fourneaux.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BASALTE = S(112, 98, 96, M.Basalt)
local BASALTE_2 = S(92, 80, 82, M.Basalt)
local ROCHE = S(122, 98, 90, M.Rock)
local OBSIDIENNE = S(40, 34, 46, M.Glass, 0, 0.18)
local PIERRE = S(142, 122, 112, M.Slate)
local FER = S(88, 82, 84, M.CorrodedMetal)
local FER_SOMBRE = S(58, 56, 62, M.Metal)
local BRONZE = S(136, 88, 48, M.Metal)
local LAVE = S(255, 92, 10, M.Neon)
local LAVE_CLAIRE = S(255, 176, 50, M.Neon)
local ROUGE = S(255, 30, 16, M.Neon)
local FISSURE = S(255, 88, 12, M.CrackedLava)

type K = Kit.Kit
local SOL = -8 -- hauteur de la lave durcie

local function torche(k: K, p: Vector3)
	k:habiller("ForgeBrasero", CFrame.new(p), { C = LAVE_CLAIRE.couleur }, function()
		k:dans(CFrame.new(p), function()
			k:bloc(V(1.4, 5, 1.4), CFrame.new(0, 2.5, 0), FER_SOMBRE)
			k:cylindre(1.5, 0.8, CFrame.new(0, 5.3, 0), BRONZE)
			k:decor(function()
				k:boule(0.9, CFrame.new(0, 6.2, 0), LAVE_CLAIRE)
			end)
			k:particules(V(1.4, 0.4, 1.4), CFrame.new(0, 6, 0), {
				Texture = "rbxasset://textures/particles/fire_main.dds",
				Rate = 16,
				Lifetime = NumberRange.new(0.5, 0.9),
				Speed = NumberRange.new(4, 7),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.3) }),
				Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(220, 40, 0)),
				LightEmission = 0.9,
				Transparency = NumberSequence.new(0.2, 1),
			})
			k:lumiere(V(0, 7, 0), Color3.fromRGB(255, 130, 50), 30, 2)
		end)
	end)
end

-- Chaîne : maillons croisés entre deux points
local function chaine(k: K, a: Vector3, b: Vector3, taille: number)
	local t = taille / 1.1
	if k:repeter("ForgeChaine", CFrame.lookAt((a + b) / 2, b + V(0.001, 0, 0.001)), (b - a).Magnitude, 10 * t, 10, { ech = V(t, t, 1) }) then
		return
	end
	k:decor(function()
		local l = (b - a).Magnitude
		local n = math.floor(l / (taille * 1.5))
		for i = 0, n do
			local cf = CFrame.lookAt(a:Lerp(b, i / n), b + V(0.001, 0, 0.001)) * CFrame.Angles(0, 0, if i % 2 == 0 then 0 else math.pi / 2)
			for _, sx in { -1, 1 } do
				k:bloc(V(taille * 0.24, taille * 0.24, taille * 1.9), cf * CFrame.new(sx * taille * 0.42, 0, 0), FER_SOMBRE)
			end
		end
	end)
end

-- Dalle d'obsidienne dressée au-dessus de la lave : un mur pour courir
local function dalle(k: K, cf: CFrame, long: number, haut: number)
	k:habiller("ForgeStele", cf, { ech = V(long / 40, haut / 18, 1) }, function()
		k:dans(cf, function()
			k:bloc(V(long, haut, 3), CFrame.new(0, 0, 0), OBSIDIENNE)
			k:bloc(V(long + 1.5, 2, 4.4), CFrame.new(0, -haut / 2, 0), BASALTE)
			k:decor(function()
				for _, sz in { -1.6, 1.6 } do
					k:bloc(V(long * 0.94, 0.35, 0.25), CFrame.new(0, haut / 2 - 1.6, sz), LAVE)
					k:bloc(V(long * 0.94, 0.35, 0.25), CFrame.new(0, -haut / 2 + 2.6, sz), LAVE)
					-- runes gravées
					for i = -3, 3 do
						local x = i * long / 8
						k:bloc(V(0.35, 3.4, 0.2), CFrame.new(x, 0.4, sz), ROUGE)
						k:bloc(V(0.35, 2, 0.2), CFrame.new(x + 0.7, 1.2 - (i % 2) * 1.4, sz) * CFrame.Angles(0, 0, 0.8 - (i % 3) * 0.7), ROUGE)
					end
				end
				k:bloc(V(1.6, 16, 1.6), CFrame.new(long * 0.36, -haut / 2 - 8, 0), BASALTE_2)
				k:bloc(V(1.6, 16, 1.6), CFrame.new(-long * 0.36, -haut / 2 - 8, 0), BASALTE_2)
			end)
		end)
	end)
end

local function coulee(k: K, cf: CFrame, large: number, haut: number)
	k:modele("ForgeCrane", cf * CFrame.new(0, haut * 0.3, 4), { ech = V(3.4, 3.4, 3) }) -- la lave sort de sa gueule
	k:dans(cf, function()
		k:decor(function()
			k:bloc(V(large, haut, 1.4), CFrame.new(0, 0, 0), LAVE)
			for i = -2, 2 do
				k:bloc(V(large * 0.1, haut * 0.96, 1.7), CFrame.new(i * large * 0.19, 0, 0), LAVE_CLAIRE)
			end
		end)
		k:lumiere(V(0, -haut * 0.25, 6), Color3.fromRGB(255, 110, 30), 50, 2.4)
		k:particules(V(large, 2, 3), CFrame.new(0, -haut / 2, 1), {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Rate = 9,
			Lifetime = NumberRange.new(2, 3.5),
			Speed = NumberRange.new(4, 9),
			Size = NumberSequence.new(5, 12),
			Color = ColorSequence.new(Color3.fromRGB(120, 60, 40), Color3.fromRGB(40, 30, 30)),
			Transparency = NumberSequence.new(0.7, 1),
		})
	end)
end

-- Haut fourneau : une tour de pierre et de fer, avec sa gueule de feu
local function fourneau(k: K, cf: CFrame)
	k:habiller("ForgeFourneau", cf, nil, function()
		k:dans(cf, function()
			k:cylindre(11, 22, CFrame.new(0, 11, 0), PIERRE)
			k:cylindre(8, 14, CFrame.new(0, 29, 0), FER)
			k:decor(function()
				for _, y in { 4, 12, 20, 26, 34 } do
					k:anneau(if y < 22 then 11.1 else 8.1, 0.8, 1, CFrame.new(0, y, 0), BRONZE, 18)
				end
				k:bloc(V(7, 7, 1), CFrame.new(0, 5, 10.8), LAVE)
				k:bloc(V(8.6, 1.4, 2), CFrame.new(0, 9.4, 10.8), BRONZE)
				k:bloc(V(1.4, 9, 2), CFrame.new(-4.2, 4.5, 10.8), BRONZE)
				k:bloc(V(1.4, 9, 2), CFrame.new(4.2, 4.5, 10.8), BRONZE)
				k:cylindre(6.6, 0.6, CFrame.new(0, 36.2, 0), LAVE_CLAIRE)
			end)
			k:lumiere(V(0, 6, 16), Color3.fromRGB(255, 120, 40), 44, 2.4)
			k:particules(V(7, 1, 7), CFrame.new(0, 37, 0), {
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Rate = 7,
				Lifetime = NumberRange.new(3, 5),
				Speed = NumberRange.new(7, 12),
				Size = NumberSequence.new(6, 16),
				Color = ColorSequence.new(Color3.fromRGB(80, 44, 34), Color3.fromRGB(20, 18, 20)),
				Transparency = NumberSequence.new(0.5, 1),
			})
		end)
	end)
end

local function wagonnet(k: K, cf: CFrame)
	k:habiller("ForgeWagonnet", cf, nil, function()
		k:dans(cf, function()
			k:bloc(V(5, 3.4, 8), CFrame.new(0, 2.1, 0), FER)
			k:decor(function()
				k:bloc(V(4.2, 0.6, 7.2), CFrame.new(0, 4.2, 0), LAVE)
				k:bloc(V(5.4, 0.5, 8.4), CFrame.new(0, 4, 0), FER_SOMBRE)
				for _, sx in { -2, 2 } do
					for _, sz in { -2.6, 2.6 } do
						k:cylindre(0.9, 0.5, CFrame.new(sx * 1.2, 0.9, sz) * CFrame.Angles(0, 0, math.pi / 2), FER_SOMBRE)
					end
				end
			end)
		end)
	end)
end

-- Une colonne de basalte de 7 × h × 7 (cf : son pied)
local function orgue(k: K, cf: CFrame, h: number, s: Kit.Style)
	k:habiller("ForgeOrgue", cf, { ech = V(1.08, h / 20, 1.08) }, function()
		k:bloc(V(7, h, 7), cf * CFrame.new(0, h / 2, 0), s)
	end)
end

-- Muret de pierre (cf : centre du bloc)
local function muret(k: K, taille: Vector3, cf: CFrame, s: Kit.Style)
	k:habiller("ForgeMuret", cf * CFrame.new(0, -taille.Y / 2, 0), { ech = V(taille.X / 10.2, taille.Y / 3.4, taille.Z / 3.1) }, function()
		k:bloc(taille, cf, s)
	end)
end

-- Rampe : un escalier de pierre posé sur une pente (cf : centre)
local function rampe(k: K, taille: Vector3, cf: CFrame)
	k:habiller("ForgeRampe", cf, { ech = V(taille.X / 16, taille.Y / 8, taille.Z / 32) }, function()
		k:coin(taille, cf, PIERRE)
	end)
end

-- Colonnes de basalte de tailles différentes : de quoi se cacher et grimper
local function orgues(k: K, x: number, z: number, graine: number)
	local alea = Random.new(graine)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local h = alea:NextNumber(5, 19)
		orgue(k, CFrame.new(x + math.cos(a) * 6.4, SOL, z + math.sin(a) * 6.4) * CFrame.Angles(0, a, 0), h, if i % 2 == 0 then BASALTE_2 else BASALTE)
	end
	local h = alea:NextNumber(16, 24)
	orgue(k, CFrame.new(x, SOL, z), h, ROCHE)
end

-- Tout ce qui entoure la grande forge, jusqu'aux falaises
local function mines(k: K)
	k:autour(4, function(i)
		-- souffles brûlants : ils renvoient du sol vers l'anneau, le centre et la galerie
		k:remonter(V(45, SOL, 10.4), V(1, 0, 0), 8, 11)
		k:dans(CFrame.Angles(0, -math.pi / 8, 0), function()
			k:remonter(V(90, SOL, 0), V(-1, 0, 0), 11, 14)
		end)
		k:remonter(V(41, SOL, -10.4), V(-1, 0, 0), 9, 11)
		k:dans(CFrame.Angles(0, math.pi / 4, 0), function()
			k:remonter(V(136, SOL, 0), V(-1, 0, 0), 26, 13)
		end)
		-- le plateau de la mine, en face de chaque pont : un quai, un fourneau, des rails
		k:bloc(V(18, 3, 34), CFrame.new(86, SOL + 1.5, 0), PIERRE)
		k:bloc(V(56, 14, 66), CFrame.new(176, SOL + 7, 0), BASALTE)
		k:bloc(V(58, 1, 68), CFrame.new(176, SOL + 13.6, 0), PIERRE)
		rampe(k, V(18, 14.1, 34), CFrame.new(131, SOL + 7.05, 0) * CFrame.Angles(0, math.pi / 2, 0))
		rampe(k, V(16, 14.1, 34), CFrame.new(186, SOL + 7.05, 51) * CFrame.Angles(0, math.pi, 0))
		k:murer({ "ForgeMur" }, CFrame.new(176, SOL, 0), 56, 13.4, 66, Vector2.new(22, 14))
		k:carreler("ForgePaveSol", CFrame.new(176, SOL + 14.1, 0), 58, 68)
		k:carreler("ForgePaveSol", CFrame.new(86, SOL + 3, 0), 18, 34)
		k:decor(function()
			for _, sz in { -34.1, 34.1 } do
				k:bloc(V(58, 0.4, 0.3), CFrame.new(176, SOL + 13.4, sz), LAVE)
			end
			k:bloc(V(0.3, 0.4, 68), CFrame.new(146.9, SOL + 13.4, 0), LAVE)
			for _, sz in { -18, -14 } do
				k:bloc(V(56, 0.3, 0.4), CFrame.new(176, SOL + 14.25, sz), FER_SOMBRE)
			end
			for q = 0, 13 do
				k:bloc(V(1.2, 0.14, 7), CFrame.new(150 + q * 4, SOL + 14.16, -16), S(74, 52, 38, M.Wood))
			end
		end)
		fourneau(k, CFrame.new(190, SOL + 14.1, 16) * CFrame.Angles(0, -math.pi / 2, 0))
		wagonnet(k, CFrame.new(160, SOL + 14.1, -16) * CFrame.Angles(0, math.pi / 2, 0))
		wagonnet(k, CFrame.new(182, SOL + 14.1, -16) * CFrame.Angles(0, math.pi / 2, 0))
		muret(k, V(10, 3.4, 3), CFrame.new(158, SOL + 15.8, 6), FER)
		k:apparition(V(168, SOL + 14.1, -27))
		k:grappin(V(176, 42, 0))
		k:trampoline(V(152, SOL + 14.1, 26), 126, V(-1, 0, 0.3), 46)
		dalle(k, CFrame.new(140, 7, -46) * CFrame.Angles(0, 0.3, 0), 40, 18)
		dalle(k, CFrame.new(216, 9, -58) * CFrame.Angles(0, math.pi / 2 + 0.2, 0), 44, 20)
		-- dans l'angle : l'arène des lames, un disque de pierre entouré d'épées plantées
		k:dans(CFrame.Angles(0, math.pi / 4, 0) * CFrame.new(196, SOL, 0), function()
			k:habiller("ForgeDisque", CFrame.identity, nil, function()
			k:cylindre(27, 5, CFrame.new(0, 2.5, 0), PIERRE)
			k:cylindre(12, 3, CFrame.new(0, 6.5, 0), BASALTE_2)
			k:decor(function()
				k:anneau(26.2, 0.6, 0.2, CFrame.new(0, 5.05, 0), LAVE, 32)
				k:anneau(17, 0.4, 0.2, CFrame.new(0, 5.05, 0), ROUGE, 26)
				k:anneau(11.4, 0.4, 0.2, CFrame.new(0, 8.05, 0), ROUGE, 22)
			end)
			end)
			for q = 0, 5 do
				k:dans(CFrame.Angles(0, q * math.pi / 3 + 0.5, 0) * CFrame.new(22, 5, 0), function()
					k:habiller("ForgeEpee", CFrame.identity, nil, function()
					k:bloc(V(1.6, 17, 5), CFrame.new(0, 8.5, 0), OBSIDIENNE)
					k:decor(function()
						k:bloc(V(2, 1.6, 12), CFrame.new(0, 17.6, 0), BRONZE)
						k:bloc(V(1.6, 6, 1.6), CFrame.new(0, 21.2, 0), FER_SOMBRE)
						k:boule(1.4, CFrame.new(0, 24.8, 0), LAVE_CLAIRE)
						k:bloc(V(1.8, 12, 0.5), CFrame.new(0, 8, 0), LAVE)
					end)
					end)
				end)
			end
			k:soin(V(0, 8, 0))
			k:grappin(V(0, 46, 0))
			k:lumiere(V(0, 16, 0), Color3.fromRGB(255, 110, 40), 56, 2.2)
			rampe(k, V(12, 5, 16), CFrame.new(-33, 2.5, 0) * CFrame.Angles(0, math.pi / 2, 0))
			k:trampoline(V(0, 5, 17), 116, V(0, 0, -1), 20)
			k:apparition(V(8, 5, -20))
			torche(k, V(-22, 5, 12))
		end)
		orgues(k, 118, 62, 10 + i)
		orgues(k, 222, 78, 20 + i)
		orgues(k, 150, -92, 30 + i)
		orgues(k, 104, -34, 40 + i)
		orgues(k, 214, 118, 50 + i)
		torche(k, V(140, SOL, 24))
		k:grappin(V(150, 38, 70))
		k:lumiere(V(120, 4, -70), Color3.fromRGB(255, 90, 20), 56, 2.2)
		k:lumiere(V(210, 6, 92), Color3.fromRGB(255, 90, 20), 56, 2.2)
	end)
	k:limites(246, SOL - 6, 220, true)
end

local Forge = {
	id = "Forge",
	nom = "Forge infernale",
	description = "Un volcan immense, des mines et une enclume géante. La lave a durci : on court dessus.",
	accent = Color3.fromRGB(255, 110, 20),
	vide = -40,
	gravite = 196.2,
	lumiere = {
		ClockTime = 0,
		Brightness = 2.4,
		ExposureCompensation = 0.45,
		Ambient = Color3.fromRGB(186, 162, 150),
		OutdoorAmbient = Color3.fromRGB(202, 176, 162),
		ColorShift_Top = Color3.fromRGB(255, 176, 130),
		ColorShift_Bottom = Color3.fromRGB(255, 80, 20),
		etoiles = 0,
		brume = { Density = 0.14, Offset = 0, Color = Color3.fromRGB(150, 84, 58), Decay = Color3.fromRGB(80, 18, 8), Glare = 0, Haze = 0.8 },
		teinte = Color3.fromRGB(255, 246, 240),
	},
}

function Forge.construire(k: K)
	k.couleurs = { A = LAVE.couleur, B = ROUGE.couleur, C = LAVE_CLAIRE.couleur }
	-- Le lac de lave durcie : un sol solide, avec des fissures encore rouges
	k:bloc(V(540, 6, 540), CFrame.new(0, SOL - 3, 0), S(104, 88, 84, M.Basalt))
	local sol3D = k:carreler("ForgeSol", CFrame.new(0, SOL, 0), 540, 540, 32, 285)
	k:carreler("ForgeBraises", CFrame.new(0, SOL + 0.06, 0), 540, 540, 32, 270, 2)
	k:decor(function()
		local alea = Random.new(12)
		for i = 1, if sol3D then 0 else 150 do
			local a, r = i * 2.4, 30 + math.sqrt(i / 150) * 214
			local l = alea:NextNumber(10, 30)
			local cf = CFrame.new(math.cos(a) * r, SOL + 0.03, math.sin(a) * r) * CFrame.Angles(0, alea:NextNumber(0, 6), 0)
			k:bloc(V(alea:NextNumber(0.5, 1.8), 0.1, l), cf, if i % 3 == 0 then LAVE_CLAIRE else LAVE)
			k:bloc(V(alea:NextNumber(0.4, 1), 0.1, l * 0.6), cf * CFrame.new(l * 0.2, 0.01, l * 0.4) * CFrame.Angles(0, 0.9, 0), LAVE)
		end
		for i = 1, 34 do -- mares de lave décoratives
			local a, r = i * 2.4 + 1, 40 + math.sqrt(i / 34) * 200
			local t = alea:NextNumber(4, 9)
			k:cylindre(t + 1, 0.1, CFrame.new(math.cos(a) * r, SOL + 0.05, math.sin(a) * r), FISSURE)
			k:cylindre(t, 0.14, CFrame.new(math.cos(a) * r, SOL + 0.07, math.sin(a) * r), LAVE)
		end
	end)
	mines(k)
	-- de grandes lumières claires, réparties partout : la lave seule n'éclaire pas assez pour se battre
	for i = 0, 7 do
		local a = (i + 0.5) * math.pi / 4
		k:lumiere(V(math.cos(a) * 118, 26, math.sin(a) * 118), Color3.fromRGB(255, 220, 190), 60, 1.5)
		k:lumiere(V(math.cos(a + 0.4) * 196, 20, math.sin(a + 0.4) * 196), Color3.fromRGB(255, 214, 180), 60, 1.5)
	end

	-- Autel central : trois marches, le cercle rituel, l'enclume
	k:habiller("ForgeAutel", CFrame.identity, nil, function()
	k:cylindre(30, 9, CFrame.new(0, -4.5, 0), BASALTE)
	k:cylindre(22, 2.4, CFrame.new(0, 1.2, 0), PIERRE)
	k:cylindre(15, 2.4, CFrame.new(0, 3.6, 0), BASALTE_2)
	k:decor(function()
		k:anneau(29.2, 0.7, 0.3, CFrame.new(0, 0.1, 0), LAVE, 36)
		k:anneau(21.2, 0.45, 0.2, CFrame.new(0, 2.45, 0), ROUGE, 30)
		k:anneau(17.6, 0.35, 0.2, CFrame.new(0, 2.45, 0), ROUGE, 30)
		for i = 0, 11 do -- runes entre les deux anneaux
			k:dans(CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(19.4, 2.45, 0), function()
				k:bloc(V(2.4, 0.2, 0.35), CFrame.new(0, 0, 0), LAVE_CLAIRE)
				k:bloc(V(1.5, 0.2, 0.35), CFrame.new(0.4, 0, 0.7) * CFrame.Angles(0, 0.7 + (i % 3) * 0.5, 0), LAVE_CLAIRE)
			end)
		end
		for i = 0, 4 do -- pentagramme
			local a, b = math.rad(72 * i), math.rad(72 * (i + 2))
			k:barre(V(math.cos(a) * 14.4, 4.86, math.sin(a) * 14.4), V(math.cos(b) * 14.4, 4.86, math.sin(b) * 14.4), 0.4, ROUGE)
		end
		k:anneau(14.4, 0.45, 0.2, CFrame.new(0, 4.86, 0), ROUGE, 30)
	end)
	end)
	k:dans(CFrame.new(0, 4.8, 0), function() -- l'enclume
		k:habiller("ForgeEnclume", CFrame.identity, nil, function()
		k:bloc(V(9, 2, 6), CFrame.new(0, 1, 0), FER_SOMBRE)
		k:bloc(V(5, 3, 3.6), CFrame.new(0, 3.5, 0), FER)
		k:bloc(V(14, 3, 6), CFrame.new(-0.5, 6.5, 0), FER_SOMBRE)
		k:coin(V(6, 3, 6), CFrame.new(9.5, 6.5, 0) * CFrame.Angles(0, math.pi / 2, math.pi), FER_SOMBRE)
		k:decor(function()
			k:bloc(V(10, 0.15, 1.2), CFrame.new(-1, 8.05, 0), LAVE_CLAIRE) -- la lame qu'on forge
			k:coin(V(1.2, 0.15, 3), CFrame.new(5.5, 8.05, 0) * CFrame.Angles(0, -math.pi / 2, 0), LAVE_CLAIRE)
		end)
		end)
	end)
	k:lumiere(V(0, 16, 0), Color3.fromRGB(255, 90, 40), 56, 2.6, true)
	-- le marteau géant suspendu
	k:habiller("ForgeMarteau", CFrame.new(0, 47, 0), nil, function()
	k:decor(function()
		k:bloc(V(20, 11, 11), CFrame.new(0, 47, 0), FER_SOMBRE)
		k:bloc(V(20.6, 1.2, 11.6), CFrame.new(0, 43.5, 0), BRONZE)
		k:bloc(V(20.6, 1.2, 11.6), CFrame.new(0, 50.5, 0), BRONZE)
		k:bloc(V(3.4, 34, 3.4), CFrame.new(0, 68, 0), FER)
		for i = -2, 2 do
			k:bloc(V(0.5, 4.5, 0.3), CFrame.new(i * 3.6, 47, 5.7), LAVE)
			k:bloc(V(0.5, 4.5, 0.3), CFrame.new(i * 3.6, 47, -5.7), LAVE)
		end
	end)
	end)
	k:grappin(V(0, 37, 0))
	k:soin(V(0, 12.8, 0))

	-- Anneau de basalte, coupé en huit morceaux
	for i = 0, 7 do
		local hauteur = if i % 2 == 0 then 0 else 3
		k:dans(CFrame.Angles(0, i * math.pi / 4, 0), function()
			for q = -1, 1 do
				k:habiller("ForgeAnneau", CFrame.Angles(0, q * 0.215, 0) * CFrame.new(66, hauteur - 6, 0), nil, function()
				k:bloc(V(20, 12, 17.2), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(66, hauteur - 6, 0), BASALTE)
				k:decor(function()
					k:bloc(V(0.4, 0.3, 17), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(56.1, hauteur + 0.05, 0), LAVE)
					k:bloc(V(0.4, 0.3, 17), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(75.9, hauteur + 0.05, 0), LAVE)
					k:bloc(V(18, 0.06, 0.3), CFrame.Angles(0, q * 0.215 + 0.1, 0) * CFrame.new(66, hauteur + 0.03, 0), FISSURE)
				end)
				end)
			end
			if i % 2 == 0 then
				-- pont vers le centre, avec ses chaînes
				k:habiller("ForgePont", CFrame.new(43, 0, 0), nil, function()
				k:bloc(V(28, 1.6, 9), CFrame.new(43, -0.8, 0), PIERRE)
				k:decor(function()
					for q = 0, 6 do
						k:bloc(V(0.35, 0.08, 9), CFrame.new(31 + q * 4, 0.04, 0), BASALTE_2)
					end
				end)
				end)
				for _, sz in { -1, 1 } do
					chaine(k, V(31, 11, sz * 5.4), V(56, 4, sz * 5.4), 1.1)
					k:habiller("ForgeOrgue", CFrame.new(30.5, 0, sz * 5.6), { ech = V(0.3, 0.6, 0.3) }, function()
						k:bloc(V(1.8, 12, 1.8), CFrame.new(30.5, 6, sz * 5.6), FER_SOMBRE)
					end)
				end
				torche(k, V(58.5, 0, 7.5))
				torche(k, V(58.5, 0, -7.5))
				k:apparition(V(68, 0, 0))
			else
				-- foyer : four en pierre avec sa cheminée
				k:habiller("ForgeFoyer", CFrame.new(70, 3, 0), nil, function()
				k:bloc(V(10, 9, 12), CFrame.new(70, 3 + 4.5, 0), PIERRE)
				k:bloc(V(6, 16, 6), CFrame.new(72, 3 + 17, 0), BASALTE_2)
				k:decor(function()
					k:bloc(V(0.6, 5, 6), CFrame.new(64.8, 3 + 3, 0), LAVE)
					k:bloc(V(1, 1, 8), CFrame.new(64.8, 3 + 6.2, 0), BRONZE)
					k:bloc(V(1, 6, 1), CFrame.new(64.8, 3 + 3, 3.6), BRONZE)
					k:bloc(V(1, 6, 1), CFrame.new(64.8, 3 + 3, -3.6), BRONZE)
					k:cylindre(3.6, 0.8, CFrame.new(72, 3 + 25.2, 0), LAVE_CLAIRE)
				end)
				end)
				k:lumiere(V(60, 7, 0), Color3.fromRGB(255, 120, 40), 28, 2.2)
				k:particules(V(5, 1, 5), CFrame.new(72, 3 + 26, 0), {
					Texture = "rbxasset://textures/particles/smoke_main.dds",
					Rate = 7,
					Lifetime = NumberRange.new(3, 5),
					Speed = NumberRange.new(7, 12),
					Size = NumberSequence.new(5, 14),
					Color = ColorSequence.new(Color3.fromRGB(70, 40, 34), Color3.fromRGB(20, 18, 20)),
					Transparency = NumberSequence.new(0.5, 1),
				})
				k:trampoline(V(59.5, 3, 8), 128, V(1, 0, 0.2), 34)
				muret(k, V(6, 3.6, 3), CFrame.new(60, 4.8, -9), BASALTE_2)
			end
		end)
	end

	-- Dalles d'obsidienne entre l'anneau et le centre, et entre l'anneau et la galerie
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0), function()
			dalle(k, CFrame.new(42, 9, 0) * CFrame.Angles(0, math.pi / 2, 0), 34, 17)
		end)
		k:dans(CFrame.Angles(0, i * math.pi / 2 + math.pi / 8, 0), function()
			dalle(k, CFrame.new(88, 14, 0) * CFrame.Angles(0, math.pi / 2, 0), 32, 18)
			k:grappin(V(48, 34, 0))
		end)
	end

	-- Galerie en hauteur contre la falaise
	for i = 0, 7 do
		if i % 2 == 0 then
			k:dans(CFrame.Angles(0, i * math.pi / 4 + math.pi / 4, 0), function()
				for q = -1, 1 do
					k:habiller("ForgeGalerie", CFrame.Angles(0, q * 0.24, 0) * CFrame.new(112, 18, 0), nil, function()
					k:bloc(V(22, 3, 28), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(112, 16.5, 0), PIERRE)
					k:decor(function()
						k:bloc(V(0.8, 1.2, 28), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(101, 17.4, 0), BRONZE)
						k:bloc(V(3, 24, 3), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(104, 4, 10), BASALTE_2)
					end)
					end)
				end
				k:apparition(V(114, 18, 0))
				muret(k, V(10, 5, 4), CFrame.new(107, 20.5, 14) * CFrame.Angles(0, math.pi / 2, 0), PIERRE)
				k:trampoline(V(105, 18, -16), 112, V(-1, 0, 0), 50)
				torche(k, V(118, 18, 18))
				if i % 4 == 0 then
					k:soin(V(114, 18, -8))
				end
			end)
		end
	end

	-- Falaise de colonnes de basalte, avec des coulées de lave
	for i = 0, 83 do
		local a = i / 84 * 2 * math.pi
		local h = 74 + (i * 29 % 40)
		local pied = CFrame.Angles(0, a, 0) * CFrame.new(259 + (i % 3) * 3, -12, 0)
		k:habiller("ForgeFalaise", pied * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.98, h / 80, 1), ombre = false }, function()
			k:bloc(V(20, h, 22), pied * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, (i % 4) * 0.2, 0), if i % 3 == 0 then ROCHE else BASALTE_2)
		end)
	end
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			coulee(k, CFrame.new(247, 30, 0) * CFrame.Angles(0, -math.pi / 2, 0), 26, 80)
		end)
	end
	-- Stalactites et chaînes au plafond
	k:decor(function()
		for i = 0, 43 do
			local a = i * 2.4
			local r = 30 + (i * 31 % 205)
			local h = 14 + (i * 13 % 22)
			local p = V(math.cos(a) * r, 92 - h / 2, math.sin(a) * r)
			if k:modele("ForgeStalactite", CFrame.new(p.X, 92, p.Z) * CFrame.Angles(0, i, 0), { ech = V(1, h * 1.4 / 30, 1), ombre = false }) then
				continue
			end
			k:bloc(V(7, h, 7), CFrame.new(p), ROCHE)
			k:bloc(V(4, h * 0.6, 4), CFrame.new(p - V(0, h * 0.75, 0)), BASALTE_2)
			k:bloc(V(2, h * 0.4, 2), CFrame.new(p - V(0, h * 1.2, 0)), BASALTE_2)
		end
		k:cylindre(280, 4, CFrame.new(0, 94, 0), BASALTE_2)
	end)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		chaine(k, V(math.cos(a) * 24, 90, math.sin(a) * 24), V(math.cos(a) * 9, 52, math.sin(a) * 5), 2.2)
	end
	k:particules(V(440, 1, 440), CFrame.new(0, -6, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 150,
		Lifetime = NumberRange.new(4, 8),
		Speed = NumberRange.new(5, 12),
		SpreadAngle = Vector2.new(25, 25),
		Size = NumberSequence.new(0.35, 0),
		Color = ColorSequence.new(Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 50, 0)),
		LightEmission = 1,
		Transparency = NumberSequence.new(0, 0.7),
	})
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.4
		k:lumiere(V(math.cos(a) * 88, -3, math.sin(a) * 88), Color3.fromRGB(255, 90, 20), 46, 2.4)
	end
end

return Forge
