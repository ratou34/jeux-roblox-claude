--!strict
-- 🚁 CE QUI PASSE DANS LE CIEL DES ARÈNES DE DUEL (qualité Haute seulement ; appelé par Ambiance.client.luau)
-- Voitures volantes sur la ville néon, cargos dans l'espace, dirigeable sur les toits, oiseaux au temple et au glacier.
-- Les engins sont les modèles 3D des grandes cartes ; s'ils ne sont pas chargés, rien ne passe.
-- Tout vole bien plus haut que les murs : jamais rien devant un adversaire. Aucune collision, aucune ombre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Decors3D = require(ReplicatedStorage.Shared.Decors3D)

local V = Vector3.new
local rgb = Color3.fromRGB

local Passants = {}

-- Un morceau : sa taille, sa place dans l'engin (l'avant est vers -Z), sa couleur ; aile : -1 ou 1 (elle bat)
type Morceau = { taille: Vector3, place: CFrame, couleur: Color3, neon: boolean?, forme: Enum.PartType?, aile: number?, mesh: MeshPart? }
type Passant = { parts: { BasePart }, plan: { Morceau }, chemin: (t: number) -> CFrame, battement: number, phase: number }

local passants: { Passant } = {}
-- (tous les morceaux de tous les engins, déplacés d'un seul coup)
local toutes: { BasePart } = {}
local places: { CFrame } = {}

local function p(taille: Vector3, position: Vector3, couleur: Color3, neon: boolean?, forme: Enum.PartType?, tour: CFrame?): Morceau
	return { taille = taille, place = CFrame.new(position) * (tour or CFrame.identity), couleur = couleur, neon = neon, forme = forme }
end

local LONG = CFrame.Angles(0, math.pi / 2, 0) -- un cylindre couché dans le sens de la marche

-- Un modèle 3D des grandes cartes (nil : pas chargé)
local function modele(nom: string, ech: number, couleurs: { [string]: Color3 }): { Morceau }?
	local def = Decors3D[nom]
	local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
	if not def or not reserve then
		return nil
	end
	local retourne = if reserve:GetAttribute("Inverse_" .. def.carte) then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local l: { Morceau } = {}
	for zone, piece in def.pieces do
		local m = reserve:FindFirstChild(`D_{nom}_{zone}`)
		if not m or not m:IsA("MeshPart") then
			return nil
		end
		table.insert(l, {
			mesh = m, taille = piece.taille * ech, place = CFrame.new((piece.centre - def.centre) * ech) * retourne,
			couleur = couleurs[zone] or Color3.new(1, 1, 1), neon = string.sub(zone, 1, 4) == "Neon",
		})
	end
	return l
end

local function cargo(teinte: Color3): { Morceau }
	local coque, sombre = rgb(120, 128, 144), rgb(52, 58, 74)
	local l = {
		p(V(9, 7, 46), V(0, 0, 0), sombre),
		p(V(12, 3, 14), V(0, 1, 18), coque),
		p(V(6, 5, 8), V(0, 5, 14), coque),
		p(V(5, 1, 0.4), V(0, 6, 9.9), rgb(255, 236, 190), true),
		p(V(9, 7, 8), V(0, 0, -27), coque, nil, Enum.PartType.Wedge),
	}
	for i = -2, 1 do -- les conteneurs
		table.insert(l, p(V(10.5, 8, 8.6), V(0, 0.4, i * 9.4 - 1), if i % 2 == 0 then rgb(196, 98, 44) else coque))
		table.insert(l, p(V(10.7, 0.5, 8.7), V(0, 2.2, i * 9.4 - 1), teinte, true))
	end
	for _, x in { -3.4, 3.4 } do
		table.insert(l, p(V(3, 4.6, 4.6), V(x, 0, 25.5), sombre, nil, Enum.PartType.Cylinder, LONG))
		table.insert(l, p(V(0.6, 3.6, 3.6), V(x, 0, 27.2), teinte, true, Enum.PartType.Cylinder, LONG))
	end
	return l
end

local function oiseau(couleur: Color3): { Morceau }
	return {
		p(V(0.9, 0.7, 3.6), V(0, 0, 0), couleur),
		{ taille = V(3.9, 0.16, 1.4), place = CFrame.new(2.1, 0, 0), couleur = couleur, aile = 1 },
		{ taille = V(3.9, 0.16, 1.4), place = CFrame.new(-2.1, 0, 0), couleur = couleur, aile = -1 },
	}
end

-- Un grand tour autour de l'arène. `sens` : 1 ou -1 ; `penche` : l'inclinaison dans le virage
local function tour(centre: Vector3, rayon: number, haut: number, vitesse: number, sens: number, depart: number, penche: number, houle: number): (t: number) -> CFrame
	return function(t: number): CFrame
		local a = depart + sens * t * vitesse / rayon
		local position = centre + V(math.cos(a) * rayon, haut + math.sin(t * 0.7 + depart * 3) * houle, math.sin(a) * rayon)
		-- la tangente du cercle : là où il va
		local cap = math.atan2(sens * math.sin(a), -sens * math.cos(a))
		return CFrame.new(position) * CFrame.Angles(0, cap, 0) * CFrame.Angles(0, 0, -penche * sens)
	end
end

local function ajouter(dossier: Instance, plan: { Morceau }?, chemin: (t: number) -> CFrame, battement: number, phase: number)
	if not plan then
		return
	end
	local passant: Passant = { parts = {}, plan = plan, chemin = chemin, battement = battement, phase = phase }
	for _, m in plan do
		local x: BasePart
		if m.mesh then
			local copie = m.mesh:Clone()
			if m.neon then -- (sans la peinture du modèle)
				copie:ClearAllChildren()
				pcall(function()
					copie.TextureID = ""
				end)
			end
			x = copie
		else
			local simple = Instance.new("Part")
			simple.Shape = m.forme or Enum.PartType.Block
			x = simple
		end
		x.Name = "Passant"
		x.Transparency = 0
		x.Size = m.taille
		x.Color = m.couleur
		if m.neon then
			x.Material = Enum.Material.Neon
		elseif not m.mesh then
			x.Material = Enum.Material.SmoothPlastic
		end
		x.Anchored = true
		x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = false, false, false, false
		x.Parent = dossier
		table.insert(passant.parts, x)
		table.insert(toutes, x)
	end
	table.insert(passants, passant)
end

local function vol(dossier: Instance, centre: Vector3, couleur: Color3, nombre: number, rayon: number, haut: number, vitesse: number, depart: number)
	local plan = oiseau(couleur)
	for i = 0, nombre - 1 do -- en V, chacun un peu derrière
		local rang = math.ceil(i / 2)
		local cote = if i % 2 == 0 then 1 else -1
		ajouter(dossier, plan, tour(centre, rayon + cote * rang * 5.5, haut + rang * 0.8, vitesse, 1, depart - rang * 5 / rayon, 0.12, 2), 7, i * 0.8)
	end
end

-- Les tours sont décalés : l'arène est sous leur trajet, on les voit en levant la tête entre deux murs.
local THEMES: { [string]: (Instance, Vector3) -> () } = {
	Neon = function(d: Instance, c: Vector3)
		-- deux avenues qui se croisent au-dessus des immeubles
		local teintes = { rgb(0, 225, 255), rgb(255, 90, 200), rgb(170, 110, 255) }
		for i = 0, 11 do
			local haute = i % 2 == 0
			local rayon = if haute then 210 else 180
			local milieu = c + (if haute then V(rayon - 12, 0, 0) else V(0, 0, rayon - 16))
			local teinte = teintes[i % 3 + 1]
			local plan = modele("NeonVolante", 1.25, { NeonA = rgb(255, 48, 60), NeonB = teinte, NeonC = rgb(230, 238, 255) })
			ajouter(d, plan, tour(milieu, rayon, if haute then 124 else 102, 38, if haute then 1 else -1, i / 12 * 2 * math.pi, 0.16, 1.5), 0, i)
		end
	end,
	Orbite = function(d: Instance, c: Vector3)
		local navette = modele("OrbiteNavette", 1.5, { NeonA = rgb(255, 150, 60), NeonB = rgb(90, 190, 255) })
		for i = 0, 2 do
			ajouter(d, navette, tour(c + V(70, 0, 40), 130, 158 + i * 14, 24, -1, i * 2.1, 0.2, 2), 0, i)
		end
		ajouter(d, cargo(rgb(90, 190, 255)), tour(c + V(50, 0, 0), 105, 172, 12, 1, 0.4, 0.04, 1), 0, 0)
		ajouter(d, cargo(rgb(176, 120, 255)), tour(c - V(60, 0, 20), 150, 206, 9, -1, 3.2, 0.04, 1), 0, 1)
	end,
	Toits = function(d: Instance, c: Vector3)
		ajouter(d, modele("ToitsDirigeable", 3.6, { NeonC = rgb(255, 214, 140), NeonA = rgb(255, 150, 70), NeonB = rgb(255, 150, 70) }), tour(c + V(20, 0, 35), 75, 116, 7, 1, 0.9, 0, 2.5), 0, 0)
		vol(d, c, rgb(70, 52, 60), 5, 48, 88, 15, 2.6)
	end,
	Temple = function(d: Instance, c: Vector3)
		vol(d, c + V(12, 0, 0), rgb(244, 240, 228), 7, 44, 80, 14, 0.5)
		vol(d, c - V(24, 0, 10), rgb(232, 120, 70), 5, 72, 102, 17, 3.4)
	end,
	Glacier = function(d: Instance, c: Vector3)
		vol(d, c, rgb(60, 72, 96), 7, 50, 92, 15, 1.2)
	end,
}

local dossier: Folder? = nil

-- `theme` : celui de l'arène ; nil : plus rien
function Passants.changer(theme: string?, centre: Vector3?)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	table.clear(passants)
	table.clear(toutes)
	table.clear(places)
	local poser = if theme then THEMES[theme] else nil
	if poser and centre then
		local d = Instance.new("Folder")
		d.Name = "Passants"
		poser(d, centre)
		d.Parent = workspace
		dossier = d
	end
end

function Passants.avancer(t: number)
	if #toutes == 0 then
		return
	end
	local n = 0
	for _, x in passants do
		local cf = x.chemin(t)
		-- les oiseaux battent des ailes, puis planent un moment
		local angle = 0
		if x.battement > 0 then
			local plane = math.clamp(math.sin(t * 0.55 + x.phase) * 3 + 1.4, 0, 1)
			angle = 0.12 + math.sin(t * x.battement + x.phase) * 0.6 * plane
		end
		for _, m in x.plan do
			n += 1
			local aile = m.aile
			places[n] = if aile then cf * CFrame.Angles(0, 0, aile * angle) * m.place else cf * m.place
		end
	end
	workspace:BulkMoveTo(toutes, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Passants
