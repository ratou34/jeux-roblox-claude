--!strict
-- 🎁 LES COFFRES EN 3D, fabriqués pièce par pièce
--   Arene  : acier, néon cyan et verrou électronique
--   Forge  : bois brûlé, bandes de cuivre rivetées et lave qui passe par les fentes
--   Rituel : pierre noire, griffes, crâne cornu aux yeux rouges et runes
--   Prisme : coffre-fort d'ivoire et d'or, cristaux taillés qui percent le couvercle
--   Astral : obsidienne, anneaux d'astrolabe et une étoile prisonnière dans la serrure
--
-- Repère : le coffre est posé à y = 0, centré, et regarde vers +Z. La charnière est derrière.

local Coffres3D = {}

export type Coffre3D = {
	modele: Model,
	-- cadre du coffre et ouverture du couvercle (0 = fermé, 1 = ouvert)
	poser: (self: Coffre3D, cf: CFrame, ouverture: number) -> (),
	-- couleur des lumières du coffre, et leur force (0 à 1)
	allumer: (self: Coffre3D, couleur: Color3, force: number) -> (),
}

local rgb = Color3.fromRGB
local M = Enum.Material
local rad = math.rad

local L, H, P = 3.4, 1.35, 2.1 -- largeur, hauteur de la cuve, profondeur
Coffres3D.HAUTEUR = H

type Bout = { part: BasePart, cf: CFrame, couvercle: boolean, lumiere: boolean, base: Color3 }
type Chantier = { modele: Model, bouts: { Bout } }

local function bloc(c: Chantier, couvercle: boolean, forme: string, taille: Vector3, cf: CFrame, couleur: Color3, materiau: Enum.Material, transparence: number?): BasePart
	local p: BasePart
	if forme == "Coin" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		q.Shape = if forme == "Boule" then Enum.PartType.Ball elseif forme == "Rond" then Enum.PartType.Cylinder else Enum.PartType.Block
		p = q
	end
	p.Name = if couvercle then "Couvercle" else "Cuve"
	p.Size = taille
	p.Color = couleur
	p.Material = materiau
	p.Transparency = transparence or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = cf
	p.Parent = c.modele
	table.insert(c.bouts, { part = p, cf = cf, couvercle = couvercle, lumiere = materiau == M.Neon, base = couleur })
	return p
end

local function a(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- Un couvercle bombé : des planches posées en arc, de l'arrière vers l'avant
local function voute(c: Chantier, n: number, hauteur: number, epaisseur: number, couleur: (number) -> Color3, materiau: Enum.Material, largeur: number)
	local avant: Vector3? = nil
	for i = 0, n do
		local angle = math.pi * (1 - i / n)
		local point = Vector3.new(0, H + math.sin(angle) * hauteur, math.cos(angle) * P / 2)
		if avant then
			local milieu = (avant + point) / 2
			local vers = point - avant
			bloc(c, true, "Bloc", Vector3.new(largeur, epaisseur, vers.Magnitude + 0.06), CFrame.lookAt(milieu, milieu + vers), couleur(i), materiau)
		end
		avant = point
	end
end

-- Une griffe courbée faite de tronçons de plus en plus fins
local function griffe(c: Chantier, couvercle: boolean, depart: CFrame, longueur: number, grosseur: number, courbe: number, couleur: Color3, materiau: Enum.Material)
	local cf = depart
	local n = 5
	for i = 1, n do
		local f = 1 - (i - 1) / n
		local l = longueur / n
		bloc(c, couvercle, "Bloc", Vector3.new(grosseur * f, l * 1.25, grosseur * f), cf * a(0, l / 2, 0) * CFrame.Angles(0, rad(45), 0), couleur, materiau)
		cf = cf * a(0, l, 0) * CFrame.Angles(courbe / n, 0, 0)
	end
end

local CONSTRUCTIONS: { [string]: (Chantier) -> () } = {}

function CONSTRUCTIONS.Arene(c)
	local acier, sombre, cyan, clair = rgb(58, 68, 88), rgb(24, 28, 38), rgb(0, 215, 255), rgb(150, 165, 190)
	bloc(c, false, "Bloc", Vector3.new(L, H - 0.15, P), a(0, H / 2 + 0.05, 0), acier, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L + 0.18, 0.2, P + 0.18), a(0, 0.1, 0), sombre, M.DiamondPlate)
	bloc(c, false, "Bloc", Vector3.new(L + 0.14, 0.16, P + 0.14), a(0, H - 0.1, 0), sombre, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L - 0.3, 0.05, P + 0.17), a(0, H - 0.22, 0), cyan, M.Neon)
	-- couvercle : plaque biseautée
	bloc(c, true, "Bloc", Vector3.new(L + 0.1, 0.34, P + 0.1), a(0, H + 0.17, 0), acier, M.Metal)
	bloc(c, true, "Bloc", Vector3.new(L - 0.5, 0.24, P - 0.6), a(0, H + 0.45, 0), sombre, M.Metal)
	for _, cote in { -1, 1 } do
		bloc(c, true, "Coin", Vector3.new(L - 0.5, 0.24, 0.3), a(0, H + 0.45, cote * (P / 2 - 0.16)) * CFrame.Angles(0, if cote > 0 then math.pi else 0, 0), acier, M.Metal)
		bloc(c, true, "Bloc", Vector3.new(0.07, 0.05, P - 0.7), a(cote * 1.05, H + 0.585, 0), cyan, M.Neon)
		-- panneaux des côtés avec poignées
		bloc(c, false, "Bloc", Vector3.new(0.1, 0.7, P - 0.7), a(cote * (L / 2 + 0.04), H / 2, 0), sombre, M.DiamondPlate)
		bloc(c, false, "Bloc", Vector3.new(0.12, 0.1, 0.8), a(cote * (L / 2 + 0.22), H / 2 + 0.2, 0), clair, M.Metal)
		for _, z in { -0.36, 0.36 } do
			bloc(c, false, "Bloc", Vector3.new(0.2, 0.1, 0.1), a(cote * (L / 2 + 0.12), H / 2 + 0.2, z), clair, M.Metal)
		end
		-- arêtes renforcées
		for _, z in { -1, 1 } do
			bloc(c, false, "Bloc", Vector3.new(0.3, H - 0.1, 0.3), a(cote * (L / 2 - 0.1), H / 2 + 0.02, z * (P / 2 - 0.1)), sombre, M.Metal)
			bloc(c, false, "Bloc", Vector3.new(0.06, H - 0.6, 0.06), a(cote * (L / 2 + 0.05), H / 2, z * (P / 2 + 0.05)), cyan, M.Neon)
			bloc(c, true, "Bloc", Vector3.new(0.36, 0.42, 0.36), a(cote * (L / 2 - 0.1), H + 0.2, z * (P / 2 - 0.1)), sombre, M.Metal)
			for _, y in { 0.35, H - 0.35 } do
				bloc(c, false, "Rond", Vector3.new(0.06, 0.12, 0.12), a(cote * (L / 2 + 0.07), y, z * 0.85), clair, M.Metal)
			end
		end
		-- grilles d'aération sur la façade
		for k = 0, 3 do
			bloc(c, false, "Bloc", Vector3.new(0.55, 0.05, 0.05), a(cote * 1.02, 0.4 + k * 0.14, P / 2 + 0.02) * CFrame.Angles(rad(-25), 0, 0), clair, M.Metal)
		end
	end
	-- verrou électronique : écran, éclair et deux loquets
	bloc(c, false, "Bloc", Vector3.new(0.95, 0.82, 0.14), a(0, H - 0.5, P / 2 + 0.08), sombre, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(0.7, 0.4, 0.05), a(0, H - 0.58, P / 2 + 0.16), rgb(6, 22, 34), M.Glass)
	for _, e in { { -0.06, 0.09, 38 }, { 0.06, -0.09, 38 }, { 0, 0, -28 } } do
		bloc(c, false, "Bloc", Vector3.new(0.05, 0.22, 0.03), a(e[1], H - 0.58 + e[2], P / 2 + 0.2) * CFrame.Angles(0, 0, rad(-e[3])), cyan, M.Neon)
	end
	for _, x in { -0.7, 0.7 } do
		bloc(c, true, "Bloc", Vector3.new(0.2, 0.5, 0.12), a(x, H + 0.02, P / 2 + 0.12), clair, M.Metal)
	end
	bloc(c, true, "Bloc", Vector3.new(0.6, 0.06, 0.9), a(0, H + 0.6, 0), cyan, M.Neon)
	bloc(c, true, "Bloc", Vector3.new(0.4, 0.07, 0.7), a(0, H + 0.61, 0), sombre, M.Metal)
end

function CONSTRUCTIONS.Forge(c)
	local bois, bois2, cuivre, fer, lave = rgb(74, 46, 30), rgb(56, 34, 24), rgb(190, 110, 60), rgb(46, 42, 44), rgb(255, 125, 25)
	-- la cuve en planches, avec la lave visible entre elles
	bloc(c, false, "Bloc", Vector3.new(L - 0.12, H - 0.2, P - 0.12), a(0, H / 2, 0), lave, M.Neon)
	for k = 0, 3 do
		local y = 0.2 + k * 0.33
		for _, z in { -1, 1 } do
			bloc(c, false, "Bloc", Vector3.new(L, 0.29, 0.12), a(0, y, z * (P / 2 - 0.03)) * CFrame.Angles(0, 0, rad((k % 2) * 0.8 - 0.4)), if k % 2 == 0 then bois else bois2, M.Wood)
		end
		for _, x in { -1, 1 } do
			bloc(c, false, "Bloc", Vector3.new(0.12, 0.29, P), a(x * (L / 2 - 0.03), y, 0), if k % 2 == 0 then bois2 else bois, M.Wood)
		end
	end
	voute(c, 9, 0.75, 0.14, function(i)
		return if i % 2 == 0 then bois else bois2
	end, M.Wood, L)
	bloc(c, true, "Bloc", Vector3.new(L - 0.2, 0.05, P - 0.2), a(0, H + 0.04, 0), lave, M.Neon)
	-- joues du couvercle
	for _, x in { -1, 1 } do
		for k = 0, 4 do
			local h = 0.68 * math.sin(math.pi * (k + 0.5) / 5)
			bloc(c, true, "Bloc", Vector3.new(0.12, h, P / 5 + 0.01), a(x * (L / 2 - 0.06), H + h / 2, -P / 2 + P * (k + 0.5) / 5), bois2, M.Wood)
		end
	end
	-- bandes de cuivre rivetées
	for _, x in { -1.25, 0, 1.25 } do
		bloc(c, false, "Bloc", Vector3.new(0.34, H + 0.02, P + 0.14), a(x, H / 2, 0), cuivre, M.CorrodedMetal)
		local avant: Vector3? = nil
		for i = 0, 9 do
			local angle = math.pi * (1 - i / 9)
			local point = Vector3.new(x, H + math.sin(angle) * 0.82, math.cos(angle) * (P / 2 + 0.07))
			if avant then
				local milieu = (avant + point) / 2
				bloc(c, true, "Bloc", Vector3.new(0.34, 0.14, (point - avant).Magnitude + 0.06), CFrame.lookAt(milieu, point), cuivre, M.CorrodedMetal)
				if i % 2 == 0 then
					bloc(c, true, "Boule", Vector3.one * 0.13, CFrame.new(milieu) + Vector3.new(0, math.sin(angle) * 0.09, math.cos(angle) * 0.09), rgb(235, 180, 110), M.Metal)
				end
			end
			avant = point
		end
		for _, y in { 0.25, 0.65, 1.05 } do
			bloc(c, false, "Boule", Vector3.one * 0.13, a(x, y, P / 2 + 0.08), rgb(235, 180, 110), M.Metal)
		end
	end
	-- cornières et pieds en fer
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			bloc(c, false, "Bloc", Vector3.new(0.42, 0.42, 0.42), a(x * (L / 2 - 0.12), 0.2, z * (P / 2 - 0.12)), fer, M.CorrodedMetal)
			bloc(c, false, "Boule", Vector3.one * 0.36, a(x * (L / 2 - 0.12), 0.02, z * (P / 2 - 0.12)), cuivre, M.Metal)
		end
		-- anneaux sur les côtés
		for k = 0, 9 do
			local ang = k / 10 * 2 * math.pi
			bloc(c, false, "Bloc", Vector3.new(0.09, 0.09, 0.2), a(x * (L / 2 + 0.12), 0.62 + math.sin(ang) * 0.27, math.cos(ang) * 0.27) * CFrame.Angles(ang + math.pi / 2, 0, 0), cuivre, M.Metal)
		end
		-- petites cheminées qui fument à l'arrière
		bloc(c, false, "Rond", Vector3.new(1.0, 0.3, 0.3), a(x * 1.35, H + 0.25, -P / 2 - 0.18) * CFrame.Angles(0, 0, rad(90)), cuivre, M.CorrodedMetal)
		bloc(c, false, "Rond", Vector3.new(0.12, 0.42, 0.42), a(x * 1.35, H + 0.74, -P / 2 - 0.18) * CFrame.Angles(0, 0, rad(90)), fer, M.CorrodedMetal)
		bloc(c, false, "Rond", Vector3.new(0.14, 0.24, 0.24), a(x * 1.35, H + 0.76, -P / 2 - 0.18) * CFrame.Angles(0, 0, rad(90)), lave, M.Neon)
	end
	-- la serrure : une plaque, une enclume et un trou de serrure brûlant
	bloc(c, false, "Bloc", Vector3.new(0.9, 0.86, 0.12), a(0, H - 0.5, P / 2 + 0.12), fer, M.CorrodedMetal)
	bloc(c, false, "Bloc", Vector3.new(0.72, 0.14, 0.12), a(0, H - 0.3, P / 2 + 0.2), rgb(235, 180, 110), M.Metal)
	bloc(c, false, "Bloc", Vector3.new(0.3, 0.3, 0.1), a(0, H - 0.5, P / 2 + 0.19), rgb(235, 180, 110), M.Metal)
	bloc(c, false, "Bloc", Vector3.new(0.56, 0.12, 0.12), a(0, H - 0.7, P / 2 + 0.2), rgb(235, 180, 110), M.Metal)
	bloc(c, false, "Rond", Vector3.new(0.05, 0.13, 0.13), a(0, H - 0.47, P / 2 + 0.25) * CFrame.Angles(0, rad(90), 0), lave, M.Neon)
	bloc(c, false, "Bloc", Vector3.new(0.05, 0.14, 0.05), a(0, H - 0.56, P / 2 + 0.25), lave, M.Neon)
	bloc(c, true, "Bloc", Vector3.new(0.34, 0.34, 0.14), a(0, H + 0.05, P / 2 + 0.14), cuivre, M.CorrodedMetal)
end

function CONSTRUCTIONS.Rituel(c)
	local pierre, noir, os_, rouge, chaine = rgb(38, 32, 38), rgb(18, 14, 18), rgb(160, 146, 128), rgb(255, 25, 20), rgb(90, 84, 90)
	bloc(c, false, "Bloc", Vector3.new(L - 0.1, H - 0.1, P - 0.1), a(0, H / 2, 0), pierre, M.Slate)
	bloc(c, false, "Bloc", Vector3.new(L + 0.3, 0.26, P + 0.3), a(0, 0.13, 0), noir, M.Basalt)
	bloc(c, false, "Bloc", Vector3.new(L + 0.16, 0.18, P + 0.16), a(0, H - 0.09, 0), noir, M.Basalt)
	bloc(c, false, "Bloc", Vector3.new(L - 0.2, 0.05, P + 0.2), a(0, H - 0.01, 0), rouge, M.Neon)
	-- couvercle de sarcophage : trois étages qui rétrécissent
	bloc(c, true, "Bloc", Vector3.new(L + 0.1, 0.22, P + 0.1), a(0, H + 0.13, 0), pierre, M.Slate)
	bloc(c, true, "Bloc", Vector3.new(L - 0.4, 0.2, P - 0.4), a(0, H + 0.34, 0), noir, M.Basalt)
	bloc(c, true, "Bloc", Vector3.new(L - 0.9, 0.16, P - 0.9), a(0, H + 0.5, 0), pierre, M.Slate)
	-- pentacle lumineux sur le dessus
	local pointes: { Vector3 } = {}
	for k = 0, 4 do
		local ang = rad(-90 + 72 * k)
		table.insert(pointes, Vector3.new(math.cos(ang) * 0.5, H + 0.6, math.sin(ang) * 0.5))
	end
	for k = 1, 5 do
		local u, v = pointes[k], pointes[(k + 1) % 5 + 1]
		local milieu = (u + v) / 2
		bloc(c, true, "Bloc", Vector3.new(0.05, 0.05, (v - u).Magnitude), CFrame.lookAt(milieu, v), rouge, M.Neon)
	end
	for k = 0, 15 do
		local ang = k / 16 * 2 * math.pi
		bloc(c, true, "Bloc", Vector3.new(0.05, 0.05, 0.24), a(math.cos(ang) * 0.56, H + 0.6, math.sin(ang) * 0.56) * CFrame.Angles(0, -ang, 0), rouge, M.Neon)
	end
	-- runes gravées sur la façade
	for _, cote in { -1, 1 } do
		for r = 0, 2 do
			local x = cote * (0.82 + r * 0.33)
			for k, trait in { { 0, 0.12, 0 }, { 0.05, 0.02, 40 }, { -0.04, -0.12, -35 }, { 0.03, -0.18, 15 } } do
				if (k + r) % 4 ~= 0 then
					bloc(c, false, "Bloc", Vector3.new(0.045, 0.2, 0.05), a(x + trait[1], H / 2 + trait[2], P / 2 - 0.03) * CFrame.Angles(0, 0, rad(trait[3] * cote)), rouge, M.Neon)
				end
			end
		end
		-- grandes griffes aux quatre coins, et piquants sur le couvercle
		for _, z in { -1, 1 } do
			local coin = a(cote * (L / 2 + 0.04), 0.1, z * (P / 2 + 0.04)) * CFrame.Angles(0, math.atan2(-cote, -z), 0)
			griffe(c, false, coin * CFrame.Angles(rad(-24), 0, 0), 2.1, 0.36, rad(75), noir, M.Basalt)
			griffe(c, true, a(cote * (L / 2 - 0.2), H + 0.24, z * (P / 2 - 0.2)) * CFrame.Angles(0, math.atan2(-cote, -z), 0) * CFrame.Angles(rad(-42), 0, 0), 0.8, 0.24, rad(60), os_, M.Slate)
		end
		for k = -1, 1 do
			griffe(c, true, a(cote * (L / 2 - 0.15), H + 0.3, k * 0.45) * CFrame.Angles(0, 0, rad(-cote * 40)), 0.45, 0.17, 0, os_, M.Slate)
			griffe(c, false, a(cote * (L / 2), H / 2, k * 0.6) * CFrame.Angles(0, 0, rad(-cote * 80)), 0.5, 0.2, 0, noir, M.Basalt)
		end
		-- chaînes en travers
		for k = 0, 8 do
			bloc(c, false, "Bloc", Vector3.new(0.08, 0.2, 0.13), a(cote * (0.5 + k * 0.155), H - 0.28 - math.sin(k / 8 * math.pi) * 0.34, P / 2 + 0.06) * CFrame.Angles(0, (k % 2) * math.pi / 2, rad(cote * (90 - (k - 4) * 14))), chaine, M.Metal)
		end
	end
	-- le crâne cornu qui garde la serrure
	local s = a(0, H - 0.32, P / 2 + 0.2)
	bloc(c, false, "Boule", Vector3.one * 0.78, s * a(0, 0.08, 0), os_, M.Slate)
	bloc(c, false, "Bloc", Vector3.new(0.5, 0.36, 0.42), s * a(0, -0.26, 0.1), os_, M.Slate)
	bloc(c, false, "Bloc", Vector3.new(0.7, 0.12, 0.2), s * a(0, 0.12, 0.32) * CFrame.Angles(rad(20), 0, 0), os_, M.Slate)
	bloc(c, false, "Bloc", Vector3.new(0.1, 0.13, 0.08), s * a(0, -0.12, 0.38) * CFrame.Angles(0, 0, rad(45)), noir, M.SmoothPlastic)
	for _, cote in { -1, 1 } do
		bloc(c, false, "Boule", Vector3.one * 0.24, s * a(cote * 0.17, 0.0, 0.28), noir, M.SmoothPlastic)
		bloc(c, false, "Boule", Vector3.one * 0.13, s * a(cote * 0.17, 0.0, 0.37), rouge, M.Neon)
		griffe(c, false, s * a(cote * 0.3, 0.26, 0) * CFrame.Angles(0, rad(-cote * 90), 0) * CFrame.Angles(rad(-55), 0, 0), 1.0, 0.24, rad(95), noir, M.Basalt)
		for k = 0, 2 do
			bloc(c, false, "Bloc", Vector3.new(0.07, 0.15, 0.06), s * a(cote * (0.05 + k * 0.085), -0.46, 0.27), rgb(210, 198, 176), M.SmoothPlastic)
		end
	end
end

-- Un cristal taillé : un fût carré tourné de 45°, qui finit en pointe
local function cristal(c: Chantier, couvercle: boolean, depart: CFrame, longueur: number, grosseur: number, couleur: Color3, clair: Color3)
	local fut = longueur * 0.62
	for k = 0, 1 do -- deux carrés croisés : huit facettes
		bloc(c, couvercle, "Bloc", Vector3.new(grosseur, fut, grosseur), depart * a(0, fut / 2, 0) * CFrame.Angles(0, rad(45 * k), 0), if k == 0 then couleur else clair, M.Glass, 0.15)
	end
	for k = 0, 7 do
		local f = 1 - (k + 0.3) / 8
		local l = (longueur - fut) / 8
		bloc(c, couvercle, "Bloc", Vector3.new(grosseur * f, l + 0.01, grosseur * f), depart * a(0, fut + l * (k + 0.5), 0) * CFrame.Angles(0, rad(k % 2 * 45), 0), clair, M.Glass, 0.1)
	end
	bloc(c, couvercle, "Bloc", Vector3.new(grosseur * 0.28, longueur * 0.8, grosseur * 0.28), depart * a(0, longueur * 0.42, 0), clair, M.Neon)
end

-- Un cercle de petits segments, dans le plan XY de `centre`
local function anneau(c: Chantier, couvercle: boolean, centre: CFrame, rayon: number, epaisseur: number, n: number, couleur: Color3, materiau: Enum.Material)
	local long = 2 * rayon * math.tan(math.pi / n) + epaisseur * 0.6
	for k = 0, n - 1 do
		bloc(c, couvercle, "Bloc", Vector3.new(long, epaisseur, epaisseur), centre * CFrame.Angles(0, 0, k / n * 2 * math.pi) * a(0, rayon, 0), couleur, materiau)
	end
end

function CONSTRUCTIONS.Prisme(c)
	local ivoire, creme, dore, or2, lueur = rgb(226, 222, 214), rgb(190, 184, 172), rgb(222, 168, 62), rgb(150, 104, 34), rgb(120, 225, 255)
	local rose, violet = rgb(255, 130, 210), rgb(165, 130, 255)
	bloc(c, false, "Bloc", Vector3.new(L - 0.06, H - 0.1, P - 0.06), a(0, H / 2, 0), ivoire, M.SmoothPlastic)
	bloc(c, false, "Bloc", Vector3.new(L + 0.2, 0.16, P + 0.2), a(0, 0.08, 0), or2, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L + 0.1, 0.08, P + 0.1), a(0, 0.2, 0), dore, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L + 0.12, 0.12, P + 0.12), a(0, H - 0.08, 0), dore, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L - 0.2, 0.05, P + 0.1), a(0, H - 0.01, 0), lueur, M.Neon)
	-- couvercle à trois gradins, ourlé d'or
	for k = 0, 2 do
		local r = k * 0.34
		bloc(c, true, "Bloc", Vector3.new(L + 0.08 - r, 0.2, P + 0.08 - r), a(0, H + 0.12 + k * 0.2, 0), if k == 1 then creme else ivoire, M.SmoothPlastic)
		bloc(c, true, "Bloc", Vector3.new(L + 0.12 - r, 0.045, P + 0.12 - r), a(0, H + 0.2 + k * 0.2, 0), dore, M.Metal)
	end
	-- les cristaux du sommet
	local haut = H + 0.6
	local pierres: { { any } } = { { 0, 0, 0, 0, 1.15, 0.36, lueur }, { -0.42, 0.12, 20, 6, 0.8, 0.27, violet }, { 0.44, -0.1, -22, -5, 0.86, 0.28, rose }, { -0.8, -0.16, 38, -8, 0.5, 0.2, rose }, { 0.84, 0.16, -40, 10, 0.52, 0.2, violet }, { 0.12, 0.42, -4, 34, 0.5, 0.19, violet }, { -0.1, -0.42, 6, -34, 0.52, 0.19, rose } }
	for _, g in pierres do
		cristal(c, true, a(g[1], haut - 0.08, g[2]) * CFrame.Angles(rad(g[4]), 0, rad(g[3])), g[5], g[6], g[7], g[7]:Lerp(rgb(255, 255, 255), 0.45))
	end
	anneau(c, true, a(0, haut + 0.03, 0) * CFrame.Angles(rad(90), 0, 0), 0.72, 0.09, 16, dore, M.Metal)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			-- colonnes d'angle cannelées, avec un chapiteau
			local cx, cz = x * (L / 2 - 0.04), z * (P / 2 - 0.04)
			bloc(c, false, "Rond", Vector3.new(H - 0.2, 0.34, 0.34), a(cx, H / 2, cz) * CFrame.Angles(0, 0, rad(90)), dore, M.Metal)
			for k = 0, 5 do
				local ang = k / 6 * 2 * math.pi
				bloc(c, false, "Bloc", Vector3.new(0.05, H - 0.42, 0.05), a(cx + math.cos(ang) * 0.17, H / 2, cz + math.sin(ang) * 0.17), or2, M.Metal)
			end
			bloc(c, false, "Bloc", Vector3.new(0.46, 0.12, 0.46), a(cx, H - 0.12, cz), or2, M.Metal)
			bloc(c, false, "Boule", Vector3.one * 0.32, a(cx, 0.03, cz), or2, M.Metal)
			cristal(c, true, a(x * (L / 2 - 0.12), H + 0.22, z * (P / 2 - 0.12)) * CFrame.Angles(rad(z * 16), 0, rad(-x * 16)), 0.42, 0.17, lueur, rgb(225, 250, 255))
		end
		-- façade : un losange serti de chaque côté de la serrure
		local f = a(x * 0.98, H / 2 + 0.02, P / 2 - 0.02)
		bloc(c, false, "Bloc", Vector3.new(0.56, 0.56, 0.1), f * CFrame.Angles(0, 0, rad(45)), dore, M.Metal)
		bloc(c, false, "Bloc", Vector3.new(0.42, 0.42, 0.14), f * CFrame.Angles(0, 0, rad(45)), creme, M.SmoothPlastic)
		bloc(c, false, "Bloc", Vector3.new(0.27, 0.27, 0.2), f * CFrame.Angles(0, 0, rad(45)), if x < 0 then violet else rose, M.Glass, 0.1)
		bloc(c, false, "Bloc", Vector3.new(0.12, 0.12, 0.24), f * CFrame.Angles(0, 0, rad(45)), rgb(255, 235, 250), M.Neon)
		for k = -1, 1, 2 do -- filets en volute
			bloc(c, false, "Bloc", Vector3.new(0.03, 0.5, 0.05), a(x * 0.98 + k * 0.5, H / 2, P / 2), dore, M.Metal)
		end
		-- poignées en anneau
		anneau(c, false, a(x * (L / 2 + 0.1), H / 2, 0) * CFrame.Angles(0, rad(90), 0), 0.27, 0.08, 14, dore, M.Metal)
		bloc(c, false, "Boule", Vector3.one * 0.24, a(x * (L / 2 + 0.02), H / 2 + 0.28, 0), or2, M.Metal)
	end
	-- la serrure de coffre-fort : un volant à huit rayons autour d'une gemme
	local s = a(0, H - 0.52, P / 2 + 0.06)
	bloc(c, false, "Rond", Vector3.new(0.12, 0.92, 0.92), s * CFrame.Angles(0, rad(90), 0), or2, M.Metal)
	anneau(c, false, s * a(0, 0, 0.08), 0.4, 0.08, 20, dore, M.Metal)
	for k = 0, 7 do
		local ang = k / 8 * 2 * math.pi
		bloc(c, false, "Bloc", Vector3.new(0.05, 0.3, 0.06), s * CFrame.Angles(0, 0, ang) * a(0, 0.25, 0.08), dore, M.Metal)
		bloc(c, false, "Boule", Vector3.one * 0.1, s * CFrame.Angles(0, 0, ang) * a(0, 0.4, 0.13), rgb(255, 220, 130), M.Metal)
	end
	bloc(c, false, "Bloc", Vector3.new(0.26, 0.26, 0.2), s * a(0, 0, 0.12) * CFrame.Angles(0, 0, rad(45)), lueur, M.Glass, 0.1)
	bloc(c, false, "Bloc", Vector3.new(0.13, 0.13, 0.25), s * a(0, 0, 0.12) * CFrame.Angles(0, 0, rad(45)), rgb(230, 252, 255), M.Neon)
	bloc(c, true, "Bloc", Vector3.new(0.4, 0.26, 0.14), a(0, H + 0.1, P / 2 + 0.1), dore, M.Metal)
end

function CONSTRUCTIONS.Astral(c)
	local obsi, nuit, argent, lueur, bleu = rgb(24, 20, 38), rgb(44, 34, 76), rgb(176, 182, 204), rgb(190, 120, 255), rgb(90, 190, 255)
	-- une cuve taillée en biseau : le milieu ressort, le haut et le bas rentrent
	bloc(c, false, "Bloc", Vector3.new(L - 0.2, H - 0.06, P - 0.2), a(0, H / 2, 0), obsi, M.Glass)
	bloc(c, false, "Bloc", Vector3.new(L, 0.5, P), a(0, H / 2, 0), nuit, M.SmoothPlastic)
	bloc(c, false, "Bloc", Vector3.new(L + 0.16, 0.16, P + 0.16), a(0, 0.08, 0), obsi, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L + 0.06, 0.05, P + 0.06), a(0, 0.2, 0), argent, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L + 0.02, 0.1, P + 0.02), a(0, H - 0.06, 0), argent, M.Metal)
	bloc(c, false, "Bloc", Vector3.new(L - 0.24, 0.05, P + 0.04), a(0, H - 0.01, 0), lueur, M.Neon)
	-- la voûte du ciel, et ses arêtes d'argent
	voute(c, 8, 0.62, 0.12, function(i)
		return if i % 2 == 0 then obsi else nuit
	end, M.SmoothPlastic, L - 0.06)
	for _, x in { -1, 1 } do
		for k = 0, 5 do
			local h = 0.58 * math.sin(math.pi * (k + 0.5) / 6)
			bloc(c, true, "Bloc", Vector3.new(0.1, h, P / 6 + 0.01), a(x * (L / 2 - 0.1), H + h / 2, -P / 2 + P * (k + 0.5) / 6), obsi, M.SmoothPlastic)
		end
		for _, dx in { 0.62, 1.52 } do
			local avant: Vector3? = nil
			for i = 0, 10 do
				local ang = math.pi * (1 - i / 10)
				local p = Vector3.new(x * dx, H + math.sin(ang) * 0.69, math.cos(ang) * (P / 2 + 0.03))
				if avant then
					bloc(c, true, "Bloc", Vector3.new(0.1, 0.08, (p - avant).Magnitude + 0.05), CFrame.lookAt((avant + p) / 2, p), argent, M.Metal)
				end
				avant = p
			end
		end
		-- cornes en croissant de lune sur les côtés
		griffe(c, false, a(x * (L / 2 + 0.02), H / 2, 0.1) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, rad(-62)), 1.15, 0.24, 0, argent, M.Metal)
		griffe(c, false, a(x * (L / 2 + 0.02), H / 2, -0.1) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, rad(62)), 1.15, 0.24, 0, argent, M.Metal)
		bloc(c, false, "Boule", Vector3.one * 0.3, a(x * (L / 2 + 0.05), H / 2, 0), lueur, M.Neon)
		for _, z in { -1, 1 } do
			-- éclats d'obsidienne qui montent aux quatre coins
			local coin = a(x * (L / 2 - 0.02), 0.12, z * (P / 2 - 0.02)) * CFrame.Angles(0, math.atan2(-x, -z), 0)
			griffe(c, false, coin * CFrame.Angles(rad(-10), 0, 0), 1.75, 0.38, rad(20), obsi, M.Glass)
			bloc(c, false, "Bloc", Vector3.new(0.05, 0.7, 0.05), coin * CFrame.Angles(rad(-8), 0, 0) * a(0, 0.6, 0.27), lueur, M.Neon)
		end
	end
	-- une constellation gravée sur la façade : des étoiles et les traits qui les relient
	for _, ligne in { { -1.42, 0.42, -1.12, 0.92, -0.86, 0.62, -0.62, 1.02 }, { 0.62, 0.4, 0.9, 0.78, 1.18, 0.46, 1.44, 0.96 } } do
		for k = 1, #ligne - 1, 2 do
			local p = Vector3.new(ligne[k], ligne[k + 1], P / 2 + 0.01)
			bloc(c, false, "Boule", Vector3.one * (if k % 4 == 1 then 0.15 else 0.1), CFrame.new(p), if k % 4 == 1 then rgb(255, 255, 255) else bleu, M.Neon)
			if ligne[k + 2] then
				local q = Vector3.new(ligne[k + 2], ligne[k + 3], P / 2 + 0.01)
				bloc(c, false, "Bloc", Vector3.new(0.025, 0.025, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q), bleu, M.Neon)
			end
		end
	end
	-- l'astrolabe : trois anneaux inclinés autour d'une petite planète, au-dessus du couvercle
	local coeur = a(0, H + 1.12, 0)
	bloc(c, true, "Rond", Vector3.new(0.2, 0.7, 0.7), a(0, H + 0.64, 0) * CFrame.Angles(0, 0, rad(90)), argent, M.Metal)
	bloc(c, true, "Rond", Vector3.new(0.3, 0.14, 0.14), a(0, H + 0.8, 0) * CFrame.Angles(0, 0, rad(90)), argent, M.Metal)
	bloc(c, true, "Boule", Vector3.one * 0.42, coeur, lueur, M.Neon)
	bloc(c, true, "Boule", Vector3.one * 0.56, coeur, nuit, M.Glass, 0.45)
	anneau(c, true, coeur * CFrame.Angles(rad(72), 0, rad(18)), 0.66, 0.06, 22, argent, M.Metal)
	anneau(c, true, coeur * CFrame.Angles(rad(20), rad(35), 0), 0.52, 0.05, 20, rgb(222, 190, 120), M.Metal)
	anneau(c, true, coeur * CFrame.Angles(rad(-25), rad(-50), 0), 0.42, 0.04, 18, argent, M.Metal)
	bloc(c, true, "Boule", Vector3.one * 0.14, coeur * CFrame.Angles(rad(72), 0, rad(18)) * a(0, 0.66, 0), bleu, M.Neon)
	bloc(c, true, "Boule", Vector3.one * 0.1, coeur * CFrame.Angles(rad(20), rad(35), 0) * a(-0.52, 0, 0), rgb(255, 210, 130), M.Neon)
	-- la serrure : une étoile à huit branches prise dans un cercle
	local s = a(0, H - 0.5, P / 2 + 0.05)
	bloc(c, false, "Rond", Vector3.new(0.12, 0.84, 0.84), s * CFrame.Angles(0, rad(90), 0), obsi, M.Metal)
	anneau(c, false, s * a(0, 0, 0.07), 0.38, 0.07, 20, argent, M.Metal)
	for k = 0, 7 do
		local long = if k % 2 == 0 then 0.32 else 0.19
		for pas = 0, 2 do
			local g = 0.12 * (1 - pas / 3)
			bloc(c, false, "Bloc", Vector3.new(g, long / 3 + 0.01, 0.07), s * CFrame.Angles(0, 0, k / 8 * 2 * math.pi) * a(0, long * (pas + 0.5) / 3, 0.1), if k % 2 == 0 then rgb(255, 245, 255) else lueur, M.Neon)
		end
	end
	bloc(c, true, "Bloc", Vector3.new(0.42, 0.24, 0.13), a(0, H + 0.08, P / 2 + 0.08), argent, M.Metal)
end

function Coffres3D.creer(id: string): Coffre3D
	local modele = Instance.new("Model")
	modele.Name = "Coffre_" .. id
	local c: Chantier = { modele = modele, bouts = {} }
	local construire = CONSTRUCTIONS[id] or CONSTRUCTIONS.Arene
	construire(c)
	local charniere = CFrame.new(0, H, -P / 2)
	return {
		modele = modele,
		poser = function(_: Coffre3D, cf: CFrame, ouverture: number)
			local bouge = cf * charniere * CFrame.Angles(rad(-112) * ouverture, 0, 0) * charniere:Inverse()
			for _, b in c.bouts do
				b.part.CFrame = (if b.couvercle then bouge else cf) * b.cf
			end
		end,
		allumer = function(_: Coffre3D, couleur: Color3, force: number)
			for _, b in c.bouts do
				if b.lumiere then
					b.part.Color = b.base:Lerp(couleur, force)
				end
			end
		end,
	}
end

return Coffres3D
