--!strict
-- 🌋 LA FORGE INFERNALE
-- Une forge géante dans un volcan. La lave tue. Au centre, l'enclume et son cercle rituel ;
-- autour, un anneau de basalte, des dalles d'obsidienne pour courir et une galerie en hauteur.

local Kit = require(script.Parent.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BASALTE = S(46, 40, 42, M.Basalt)
local BASALTE_2 = S(34, 30, 33, M.Basalt)
local ROCHE = S(58, 44, 42, M.Rock)
local OBSIDIENNE = S(20, 16, 24, M.Glass, 0, 0.18)
local PIERRE = S(78, 66, 62, M.Slate)
local FER = S(52, 48, 50, M.CorrodedMetal)
local FER_SOMBRE = S(32, 30, 34, M.Metal)
local BRONZE = S(136, 88, 48, M.Metal)
local LAVE = S(255, 92, 10, M.Neon)
local LAVE_CLAIRE = S(255, 176, 50, M.Neon)
local ROUGE = S(255, 30, 16, M.Neon)
local FISSURE = S(255, 88, 12, M.CrackedLava)

type K = Kit.Kit

local function torche(k: K, p: Vector3)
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
end

-- Chaîne : maillons croisés entre deux points
local function chaine(k: K, a: Vector3, b: Vector3, taille: number)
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
			k:bloc(V(1.6, 40, 1.6), CFrame.new(long * 0.36, -haut / 2 - 20, 0), BASALTE_2)
			k:bloc(V(1.6, 40, 1.6), CFrame.new(-long * 0.36, -haut / 2 - 20, 0), BASALTE_2)
		end)
	end)
end

local function coulee(k: K, cf: CFrame, large: number, haut: number)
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

local Forge = {
	id = "Forge",
	nom = "Forge infernale",
	description = "Un volcan, des chaînes, une enclume géante. La lave tue.",
	accent = Color3.fromRGB(255, 110, 20),
	vide = -8.5,
	gravite = 196.2,
	lumiere = {
		ClockTime = 0,
		Brightness = 1.2,
		ExposureCompensation = 0.4,
		Ambient = Color3.fromRGB(92, 42, 28),
		OutdoorAmbient = Color3.fromRGB(110, 54, 36),
		ColorShift_Top = Color3.fromRGB(255, 120, 60),
		ColorShift_Bottom = Color3.fromRGB(255, 80, 20),
		etoiles = 0,
		brume = { Density = 0.36, Offset = 0, Color = Color3.fromRGB(120, 48, 24), Decay = Color3.fromRGB(80, 18, 8), Glare = 0.3, Haze = 2.4 },
		teinte = Color3.fromRGB(255, 238, 226),
	},
}

function Forge.construire(k: K)
	-- Le lac de lave
	k:decor(function()
		k:bloc(V(420, 2, 420), CFrame.new(0, -9.5, 0), FISSURE)
		k:bloc(V(420, 0.4, 420), CFrame.new(0, -8.4, 0), S(255, 90, 10, M.Neon, 0.55))
	end)

	-- Autel central : trois marches, le cercle rituel, l'enclume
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
	k:dans(CFrame.new(0, 4.8, 0), function() -- l'enclume
		k:bloc(V(9, 2, 6), CFrame.new(0, 1, 0), FER_SOMBRE)
		k:bloc(V(5, 3, 3.6), CFrame.new(0, 3.5, 0), FER)
		k:bloc(V(14, 3, 6), CFrame.new(-0.5, 6.5, 0), FER_SOMBRE)
		k:coin(V(6, 3, 6), CFrame.new(9.5, 6.5, 0) * CFrame.Angles(0, math.pi / 2, math.pi), FER_SOMBRE)
		k:decor(function()
			k:bloc(V(10, 0.15, 1.2), CFrame.new(-1, 8.05, 0), LAVE_CLAIRE) -- la lame qu'on forge
			k:coin(V(1.2, 0.15, 3), CFrame.new(5.5, 8.05, 0) * CFrame.Angles(0, -math.pi / 2, 0), LAVE_CLAIRE)
		end)
	end)
	k:lumiere(V(0, 16, 0), Color3.fromRGB(255, 90, 40), 56, 2.6, true)
	-- le marteau géant suspendu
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
	k:grappin(V(0, 37, 0))
	k:soin(V(0, 12.8, 0))

	-- Anneau de basalte, coupé en huit morceaux
	for i = 0, 7 do
		local hauteur = if i % 2 == 0 then 0 else 3
		k:dans(CFrame.Angles(0, i * math.pi / 4, 0), function()
			for q = -1, 1 do
				k:bloc(V(20, 12, 17.2), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(66, hauteur - 6, 0), BASALTE)
				k:decor(function()
					k:bloc(V(0.4, 0.3, 17), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(56.1, hauteur + 0.05, 0), LAVE)
					k:bloc(V(0.4, 0.3, 17), CFrame.Angles(0, q * 0.215, 0) * CFrame.new(75.9, hauteur + 0.05, 0), LAVE)
					k:bloc(V(18, 0.06, 0.3), CFrame.Angles(0, q * 0.215 + 0.1, 0) * CFrame.new(66, hauteur + 0.03, 0), FISSURE)
				end)
			end
			if i % 2 == 0 then
				-- pont vers le centre, avec ses chaînes
				k:bloc(V(28, 1.6, 9), CFrame.new(43, -0.8, 0), PIERRE)
				k:decor(function()
					for q = 0, 6 do
						k:bloc(V(0.35, 0.08, 9), CFrame.new(31 + q * 4, 0.04, 0), BASALTE_2)
					end
				end)
				for _, sz in { -1, 1 } do
					chaine(k, V(31, 11, sz * 5.4), V(56, 4, sz * 5.4), 1.1)
					k:bloc(V(1.8, 12, 1.8), CFrame.new(30.5, 6, sz * 5.6), FER_SOMBRE)
				end
				torche(k, V(58.5, 0, 7.5))
				torche(k, V(58.5, 0, -7.5))
				k:apparition(V(68, 0, 0))
			else
				-- foyer : four en pierre avec sa cheminée
				k:bloc(V(10, 9, 12), CFrame.new(70, 3 + 4.5, 0), PIERRE)
				k:bloc(V(6, 16, 6), CFrame.new(72, 3 + 17, 0), BASALTE_2)
				k:decor(function()
					k:bloc(V(0.6, 5, 6), CFrame.new(64.8, 3 + 3, 0), LAVE)
					k:bloc(V(1, 1, 8), CFrame.new(64.8, 3 + 6.2, 0), BRONZE)
					k:bloc(V(1, 6, 1), CFrame.new(64.8, 3 + 3, 3.6), BRONZE)
					k:bloc(V(1, 6, 1), CFrame.new(64.8, 3 + 3, -3.6), BRONZE)
					k:cylindre(3.6, 0.8, CFrame.new(72, 3 + 25.2, 0), LAVE_CLAIRE)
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
				k:bloc(V(6, 3.6, 3), CFrame.new(60, 4.8, -9), BASALTE_2)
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
					k:bloc(V(22, 3, 28), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(112, 16.5, 0), PIERRE)
					k:decor(function()
						k:bloc(V(0.8, 1.2, 28), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(101, 17.4, 0), BRONZE)
						k:bloc(V(3, 24, 3), CFrame.Angles(0, q * 0.24, 0) * CFrame.new(104, 4, 10), BASALTE_2)
					end)
				end
				k:apparition(V(114, 18, 0))
				k:bloc(V(4, 5, 10), CFrame.new(107, 20.5, 14), PIERRE)
				k:trampoline(V(105, 18, -16), 112, V(-1, 0, 0), 50)
				torche(k, V(118, 18, 18))
				if i % 4 == 0 then
					k:soin(V(114, 18, -8))
				end
			end)
		end
	end

	-- Falaise de colonnes de basalte, avec des coulées de lave
	for i = 0, 71 do
		local a = i / 72 * 2 * math.pi
		local h = 62 + (i * 29 % 34)
		k:bloc(V(12, h, 12.5), CFrame.Angles(0, a, 0) * CFrame.new(131 + (i % 3) * 2, h / 2 - 12, 0) * CFrame.Angles(0, (i % 4) * 0.2, 0), if i % 3 == 0 then ROCHE else BASALTE_2)
	end
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			coulee(k, CFrame.new(123.5, 22, 0) * CFrame.Angles(0, -math.pi / 2, 0), 16, 64)
		end)
	end
	-- Stalactites et chaînes au plafond
	k:decor(function()
		for i = 0, 25 do
			local a = i * 2.4
			local r = 30 + (i * 31 % 85)
			local h = 14 + (i * 13 % 22)
			local p = V(math.cos(a) * r, 92 - h / 2, math.sin(a) * r)
			k:bloc(V(7, h, 7), CFrame.new(p), ROCHE)
			k:bloc(V(4, h * 0.6, 4), CFrame.new(p - V(0, h * 0.75, 0)), BASALTE_2)
			k:bloc(V(2, h * 0.4, 2), CFrame.new(p - V(0, h * 1.2, 0)), BASALTE_2)
		end
		k:cylindre(150, 4, CFrame.new(0, 94, 0), BASALTE_2)
	end)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		chaine(k, V(math.cos(a) * 24, 90, math.sin(a) * 24), V(math.cos(a) * 9, 52, math.sin(a) * 5), 2.2)
	end
	k:particules(V(230, 1, 230), CFrame.new(0, -6, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 70,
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
