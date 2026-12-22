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

type K = Kit.Kit

local function arbre(k: K, p: Vector3, h: number, graine: number)
	local alea = Random.new(graine)
	k:dans(CFrame.new(p) * CFrame.Angles(0, alea:NextNumber(0, 6), 0), function()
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
end

local function fougere(k: K, p: Vector3, t: number, graine: number)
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
end

-- Mur gravé : on court dessus. Des glyphes de jade et un visage de pierre au milieu.
local function mur(k: K, cf: CFrame, long: number, haut: number)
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

local Temple = {
	id = "Temple",
	nom = "Temple perdu",
	description = "Une pyramide dans la jungle, des cascades et un passage secret.",
	accent = Color3.fromRGB(60, 230, 160),
	vide = -40,
	gravite = 196.2,
	lumiere = {
		ClockTime = 15.2,
		Brightness = 2.7,
		ExposureCompensation = 0.05,
		Ambient = Color3.fromRGB(86, 96, 88),
		OutdoorAmbient = Color3.fromRGB(118, 128, 118),
		ColorShift_Top = Color3.fromRGB(255, 226, 170),
		ColorShift_Bottom = Color3.fromRGB(60, 110, 70),
		etoiles = 0,
		brume = { Density = 0.3, Offset = 0.2, Color = Color3.fromRGB(200, 220, 200), Decay = Color3.fromRGB(120, 150, 120), Glare = 0.4, Haze = 1.6 },
		teinte = Color3.fromRGB(255, 250, 238),
	},
}

function Temple.construire(k: K)
	-- Le sol de la clairière, les bassins et les chemins
	k:bloc(V(270, 6, 270), CFrame.new(0, -5.4, 0), TERRE)
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			k:bloc(V(94, 2.4, 94), CFrame.new(80, -1.2, 80), HERBE)
			k:bloc(V(22, 2.4, 90), CFrame.new(0, -1.2, 82), PIERRE)
			k:decor(function()
				for q = 0, 10 do
					k:bloc(V(20 - q % 3, 0.08, 0.4), CFrame.new(0, 0.03, 42 + q * 8), PIERRE_2)
				end
				for _, sx in { -1, 1 } do
					k:bloc(V(1.4, 0.8, 90), CFrame.new(sx * 11.4, 0.1, 82), PIERRE_3)
					-- rigoles d'eau de chaque côté du chemin
					k:bloc(V(21, 0.4, 90), CFrame.new(sx * 22, -0.9, 82), EAU)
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
	k:decor(function()
		for i = 0, 3 do
			k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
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
		k:decor(function()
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
			k:coin(V(13, sommet - 13.4, 23), CFrame.new(0, (bas.Y + haut.Y) / 2, 16 + 11.5) * CFrame.Angles(0, math.pi, 0), PIERRE_2)
			-- du sol au premier degré, de chaque côté de l'entrée
			for _, sx in { -1, 1 } do
				k:coin(V(12, 13.4, 24), CFrame.new(sx * 20, 6.7, 39 + 12) * CFrame.Angles(0, math.pi, 0), PIERRE_2)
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
					k:bloc(V(3.2, 3, 4.4), CFrame.new(a + V(0, 0.4, 1.4)), PIERRE_3)
					k:bloc(V(3.4, 0.7, 0.7), CFrame.new(a + V(0, 1.2, 2.6)), JADE)
				end
			end)
			local _ = long
		end)
	end
	-- Le sanctuaire au sommet et sa relique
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
		local relique = k:groupe("Relique", CFrame.new(0, sommet + 6, 0), function()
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
			k:coin(V(10, 8.9, 16), CFrame.new(84, 4.45, 73) , PIERRE)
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
			k:bloc(V(6, 3.4, 4), CFrame.new(44, 1.7, 52) * CFrame.Angles(0, 0.5, 0), PIERRE)
			k:bloc(V(5, 4, 5), CFrame.new(76, 2, 52) * CFrame.Angles(0, 1.1, 0), PIERRE_2)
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

	-- Falaises autour, avec quatre cascades
	for i = 0, 3 do
		k:dans(CFrame.Angles(0, i * math.pi / 2, 0), function()
			for q = -6, 6 do
				local h = 56 + (q * 23 + i * 11) % 34
				k:bloc(V(24, h, 26), CFrame.new(q * 21, h / 2 - 5, 146 + (q % 2) * 5) * CFrame.Angles(0, (q % 3) * 0.12, 0), FALAISE)
				k:decor(function()
					k:bloc(V(25, 3, 27), CFrame.new(q * 21, h - 4, 146 + (q % 2) * 5), MOUSSE)
					k:bloc(V(5, h * 0.4, 1), CFrame.new(q * 21 + 5, h * 0.72, 132.4), FEUILLE)
					k:bloc(V(30, 14, 22), CFrame.new(q * 21, h + 4, 160) * CFrame.Angles(0.1, q, 0.1), if q % 2 == 0 then FEUILLE else FEUILLE_2)
				end)
			end
			cascade(k, CFrame.new(-24, -1, 131.5) * CFrame.Angles(0, math.pi, 0), 13, 58)
			cascade(k, CFrame.new(24, -1, 131.5) * CFrame.Angles(0, math.pi, 0), 13, 58)
		end)
	end
	k:particules(V(230, 40, 230), CFrame.new(0, 22, 0), { -- pollen dans la lumière
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 34,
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
