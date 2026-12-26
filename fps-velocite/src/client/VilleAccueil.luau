--!strict
-- 🌃 LA VILLE DERRIÈRE LE PERSONNAGE, à l'accueil (utilisée par Vitrine.luau)
-- Une avenue de nuit en miniature, faite avec les immeubles de la carte néon, floue comme sur une photo ; des voitures y volent.
-- Pas sur téléphone ni en qualité Basse : le studio reste.

local Feux = require(script.Parent.Feux)
local Modeles3D = require(script.Parent.Modeles3D)

local V = Vector3.new
local rgb = Color3.fromRGB

local VilleAccueil = {}

export type Ville = { dossier: Folder, maj: (t: number) -> () }

-- (des lumières douces : c'est un fond, les textes et le personnage passent devant)
local CYAN, MAGENTA, VIOLET, JAUNE = rgb(0, 142, 168), rgb(168, 40, 112), rgb(98, 60, 168), rgb(158, 112, 44)
local PIECES = { rgb(56, 98, 120), rgb(122, 78, 100), rgb(128, 98, 62) } -- celle des fenêtres

-- Les immeubles : côté, profondeur, largeur, hauteur
local IMMEUBLES = {
	{ -15, -24, 9, 25 }, { 15.5, -25, 9, 31 },
	{ -13.5, -34, 8, 34 }, { 14, -36, 8.5, 23 },
	{ -13, -44, 8, 22 }, { 13, -46, 8, 37 },
	{ -11.5, -54, 8, 31 }, { 11, -56, 8, 26 },
	{ -26, -40, 10, 38 }, { 26, -42, 10, 30 }, { -37, -52, 12, 30 }, { 38, -54, 12, 39 }, { -24, -56, 9, 25 }, { 24, -58, 9, 34 },
	{ -2.5, -60, 6.5, 17 }, { 4, -61, 5.5, 23 },
}

-- `centre` : le sol, sous le personnage. nil : les modèles ne sont pas chargés.
function VilleAccueil.creer(centre: Vector3): Ville?
	local d = Instance.new("Folder")
	d.Name = "Ville"
	local C = CFrame.new(centre)
	for i, im in IMMEUBLES do
		local neon1, neon2 = ({ CYAN, MAGENTA, VIOLET })[i % 3 + 1], ({ MAGENTA, CYAN, JAUNE, VIOLET })[i % 4 + 1]
		local a = i % 2 == 0
		local pose = Modeles3D.poser(if a then "NeonTourA" else "NeonTourB", C * CFrame.new(im[1], -6, im[2]) * CFrame.Angles(0, (i % 4) * math.pi / 2, 0),
			V(im[3] / 37.7, (im[4] + 6) / (if a then 150 else 142), im[3] / 37.7), { NeonA = neon1, NeonB = neon2, NeonC = PIECES[i % 3 + 1] }, d)
		if not pose then
			d:Destroy()
			return nil
		end
	end
	local function plaque(taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material): Part
		local p = Instance.new("Part")
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Parent = d
		return p
	end
	-- le ciel : violet et clair à l'horizon, bleu nuit en haut
	local ciel = plaque(V(126, 50, 0.4), C * CFrame.new(0, 21, -62.6), rgb(20, 18, 44), Enum.Material.SmoothPlastic)
	local ecran = Instance.new("SurfaceGui")
	ecran.Face = Enum.NormalId.Back -- (vers le personnage)
	ecran.LightInfluence = 0
	ecran.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	ecran.PixelsPerStud = 4
	ecran.Parent = ciel
	local fond = Instance.new("Frame")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BorderSizePixel = 0
	fond.BackgroundColor3 = Color3.new(1, 1, 1)
	fond.Parent = ecran
	local degrade = Instance.new("UIGradient")
	degrade.Rotation = 90
	degrade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(12, 14, 34)),
		ColorSequenceKeypoint.new(0.45, rgb(38, 28, 84)),
		ColorSequenceKeypoint.new(0.75, rgb(118, 52, 132)),
		ColorSequenceKeypoint.new(1, rgb(196, 84, 140)),
	})
	degrade.Parent = fond
	-- l'avenue : sombre et mouillée, deux lignes de lumière
	plaque(V(20, 0.2, 48), C * CFrame.new(0, -2.8, -40), rgb(22, 24, 38), Enum.Material.SmoothPlastic).Reflectance = 0.12
	for _, x in { -8.6, 8.6 } do
		plaque(V(0.18, 0.14, 46), C * CFrame.new(x, -2.6, -40), if x < 0 then CYAN else MAGENTA, Enum.Material.Neon)
	end

	-- les néons se voient aussi sur lui : cyan d'un côté, rose de l'autre, un peu derrière
	for x: number, teinte: Color3 in { [-6.5] = rgb(60, 210, 255), [8.5] = rgb(255, 80, 180) } :: { [number]: Color3 } do
		local lampe = plaque(Vector3.one * 0.2, C * CFrame.new(x, 6.5, -3.5), rgb(0, 0, 0), Enum.Material.SmoothPlastic)
		lampe.Transparency = 1
		local lumiere = Instance.new("PointLight")
		lumiere.Color = teinte
		lumiere.Brightness = 2.2
		lumiere.Range = 13
		lumiere.Shadows = false
		lumiere.Parent = lampe
	end

	-- les voitures : dans l'avenue, ou en travers, au loin
	type Voiture = { parts: { MeshPart }, plan: { Modeles3D.Morceau }, chemin: (t: number) -> CFrame }
	local voitures: { Voiture } = {}
	local function voiture(teinte: Color3, ech: number, chemin: (t: number) -> CFrame)
		local plan = Modeles3D.plan("NeonVolante", ech, { NeonA = rgb(255, 48, 60), NeonB = teinte, NeonC = rgb(230, 238, 255) })
		if plan then
			local parts: { MeshPart } = {}
			for _, m in plan do
				table.insert(parts, Modeles3D.part(m, d))
			end
			table.insert(voitures, { parts = parts, plan = plan, chemin = chemin })
		end
	end
	for i, v in { { -4.5, 9, 0.17 }, { -5.5, 4.5, 0.45 }, { 4.6, 7, 0.3 }, { 5.6, 12, 0.8 } } do
		local vient = v[1] > 0 -- à droite, elles viennent vers nous
		voiture(if i % 2 == 0 then CYAN else MAGENTA, 0.2, function(t: number): CFrame
			local q = (t / 13 + v[3]) % 1
			local z = if vient then -66 + 44 * q else -22 - 44 * q
			return C * CFrame.new(v[1], v[2] + math.sin(t * 0.9 + i) * 0.15, z) * CFrame.Angles(0, if vient then math.pi else 0, 0)
		end)
	end
	for i, haut in { 15.5, 19 } do
		local sens = if i == 1 then 1 else -1
		voiture(VIOLET, 0.2, function(t: number): CFrame
			local q = (t / 24 + i * 0.4) % 1
			return C * CFrame.new(sens * (q * 110 - 55), haut, -50 + i * 3) * CFrame.Angles(0, -sens * math.pi / 2, 0)
		end)
	end
	-- au Nouvel An : des feux d'artifice entre les immeubles du fond et le ciel
	local feux = if Feux.saison(os.time()) then Feux.creer(d, 3, 0.17, function(): (Vector3, Vector3)
		local x = (if math.random() < 0.5 then -1 else 1) * (4 + math.random() * 20)
		return (C * CFrame.new(x, 8, -61.4)).Position, (C * CFrame.new(x + math.random() * 2 - 1, 25 + math.random() * 10, -61.4)).Position
	end) else nil
	return {
		dossier = d,
		maj = function(t: number)
			if feux then
				feux.avancer(t)
			end
			for _, v in voitures do
				local cf = v.chemin(t)
				for k, m in v.plan do
					v.parts[k].CFrame = cf * m.place
				end
			end
		end,
	}
end

return VilleAccueil
