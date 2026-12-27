-- 🧱 MODÈLES 3D DES BÂTIMENTS
-- Chaque bâtiment est construit en code avec des formes simples.
-- Plus tard, tu pourras les remplacer par de vrais modèles faits dans Studio
-- ou trouvés dans la Toolbox (voir le README).
--
-- Repère : l'origine est au sol, au centre du bâtiment.
-- L'avant du bâtiment regarde vers +Z (vers l'entrée du terrain).

local Modeles = {}

local COULEURS = {
	beton = Color3.fromRGB(170, 170, 175),
	sombre = Color3.fromRGB(35, 35, 40),
	noir = Color3.fromRGB(20, 20, 20),
	blanc = Color3.fromRGB(240, 240, 240),
	bois = Color3.fromRGB(140, 95, 60),
	brique = Color3.fromRGB(165, 75, 55),
	or_ = Color3.fromRGB(255, 200, 40),
	vitre = Color3.fromRGB(120, 190, 255),
	rouge = Color3.fromRGB(230, 40, 50),
	violet = Color3.fromRGB(150, 70, 230),
	cyan = Color3.fromRGB(0, 220, 255),
	rose = Color3.fromRGB(255, 70, 200),
	vert = Color3.fromRGB(60, 170, 70),
	jaune = Color3.fromRGB(255, 220, 0),
}
Modeles.COULEURS = COULEURS

export type Constructeur = {
	modele: Model,
	boite: (taille: Vector3, pied: Vector3, couleur: Color3, matiere: Enum.Material?) -> Part,
	cylindre: (diametre: number, hauteur: number, pied: Vector3, couleur: Color3, matiere: Enum.Material?) -> Part,
	boule: (diametre: number, centre: Vector3, couleur: Color3, matiere: Enum.Material?) -> Part,
	coin: (taille: Vector3, pied: Vector3, rotationY: number, couleur: Color3, matiere: Enum.Material?) -> WedgePart,
	enseigne: (taille: Vector3, pied: Vector3, texte: string, couleurFond: Color3, couleurTexte: Color3) -> Part,
}

-- Crée un « constructeur » : des petites fonctions pour poser des formes
-- dans un modèle, en donnant les positions par rapport à `origine`.
-- `pied` = le point au centre du DESSOUS de la forme.
function Modeles.constructeur(nom: string, origine: CFrame, parent: Instance): Constructeur
	local modele = Instance.new("Model")
	modele.Name = nom
	modele.WorldPivot = origine
	modele.Parent = parent

	local function preparer(part: BasePart, couleur: Color3, matiere: Enum.Material?)
		part.Anchored = true
		part.Color = couleur
		part.Material = matiere or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = modele
	end

	local c = {} :: Constructeur
	c.modele = modele

	function c.boite(taille, pied, couleur, matiere)
		local part = Instance.new("Part")
		part.Size = taille
		part.CFrame = origine * CFrame.new(pied + Vector3.new(0, taille.Y / 2, 0))
		preparer(part, couleur, matiere)
		return part
	end

	function c.cylindre(diametre, hauteur, pied, couleur, matiere)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		-- Un cylindre Roblox est couché sur l'axe X : on le redresse.
		part.Size = Vector3.new(hauteur, diametre, diametre)
		part.CFrame = origine * CFrame.new(pied + Vector3.new(0, hauteur / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		preparer(part, couleur, matiere)
		return part
	end

	function c.boule(diametre, centre, couleur, matiere)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(diametre, diametre, diametre)
		part.CFrame = origine * CFrame.new(centre)
		preparer(part, couleur, matiere)
		return part
	end

	function c.coin(taille, pied, rotationY, couleur, matiere)
		local part = Instance.new("WedgePart")
		part.Size = taille
		part.CFrame = origine * CFrame.new(pied + Vector3.new(0, taille.Y / 2, 0)) * CFrame.Angles(0, math.rad(rotationY), 0)
		preparer(part, couleur, matiere)
		return part
	end

	function c.enseigne(taille, pied, texte, couleurFond, couleurTexte)
		local part = c.boite(taille, pied, couleurFond, Enum.Material.Neon)
		-- Le texte est affiché sur la face arrière de la pièce, qui regarde vers +Z.
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Back
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 40
		surface.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = texte
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = couleurTexte
		label.Parent = surface
		surface.Parent = part
		-- L'enseigne éclaire autour d'elle la nuit.
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 14
		lumiere.Brightness = 1.2
		lumiere.Color = couleurFond
		lumiere:AddTag("LumiereNuit")
		lumiere.Parent = part
		return part
	end

	return c
end

-- Un bâtiment de base : sol, 3 murs, une façade vitrée et un toit.
local function batimentSimple(c: Constructeur, largeur: number, profondeur: number, hauteur: number, couleurMur: Color3, matiere: Enum.Material)
	c.boite(Vector3.new(largeur, 0.6, profondeur), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	c.boite(Vector3.new(largeur, hauteur, 1), Vector3.new(0, 0.6, -profondeur / 2 + 0.5), couleurMur, matiere)
	c.boite(Vector3.new(1, hauteur, profondeur), Vector3.new(-largeur / 2 + 0.5, 0.6, 0), couleurMur, matiere)
	c.boite(Vector3.new(1, hauteur, profondeur), Vector3.new(largeur / 2 - 0.5, 0.6, 0), couleurMur, matiere)
	local vitre = c.boite(Vector3.new(largeur - 2, hauteur - 2, 0.4), Vector3.new(0, 0.6, profondeur / 2 - 0.3), COULEURS.vitre, Enum.Material.Glass)
	vitre.Transparency = 0.6
	-- La nuit, de la lumière sort de la façade vitrée.
	local lumiere = Instance.new("SurfaceLight")
	lumiere.Face = Enum.NormalId.Back
	lumiere.Range = 12
	lumiere.Brightness = 1
	lumiere.Angle = 120
	lumiere.Color = Color3.fromRGB(255, 225, 170)
	lumiere:AddTag("LumiereNuit")
	lumiere.Parent = vitre
	c.boite(Vector3.new(largeur + 1, 1, profondeur + 1), Vector3.new(0, hauteur + 0.6, 0), COULEURS.sombre)
end

local function enceinte(c: Constructeur, pied: Vector3, hauteur: number)
	c.boite(Vector3.new(2.5, hauteur, 2.5), pied, COULEURS.noir)
	c.boite(Vector3.new(1.8, 1.8, 0.3), pied + Vector3.new(0, hauteur * 0.6, 1.3), COULEURS.sombre, Enum.Material.Metal)
end

local function piedDeMicro(c: Constructeur, pied: Vector3)
	c.cylindre(0.3, 5, pied, COULEURS.noir, Enum.Material.Metal)
	c.boule(0.9, pied + Vector3.new(0, 5.3, 0), COULEURS.sombre, Enum.Material.Metal)
end

-- Une guitare posée debout (le dos contre un mur, côté -Z).
local function guitare(c: Constructeur, pied: Vector3, couleur: Color3)
	c.boite(Vector3.new(1.8, 2.2, 0.5), pied, couleur)
	c.boite(Vector3.new(0.35, 2.6, 0.3), pied + Vector3.new(0, 2.2, 0), COULEURS.bois, Enum.Material.Wood)
	c.boite(Vector3.new(0.6, 0.5, 0.3), pied + Vector3.new(0, 4.8, 0), COULEURS.noir)
end

-- Une ampoule qui pend du plafond (allumée la nuit).
local function ampoule(c: Constructeur, plafond: Vector3)
	c.cylindre(0.1, 1.6, plafond - Vector3.new(0, 1.6, 0), COULEURS.noir)
	local bulbe = c.boule(0.8, plafond - Vector3.new(0, 1.9, 0), Color3.fromRGB(255, 230, 150), Enum.Material.Neon)
	local lumiere = Instance.new("PointLight")
	lumiere.Range = 14
	lumiere.Brightness = 1.2
	lumiere.Color = Color3.fromRGB(255, 220, 150)
	lumiere:AddTag("LumiereNuit")
	lumiere.Parent = bulbe
end

local constructions: { [string]: (c: Constructeur, nomLabel: string) -> () } = {}

constructions.garage = function(c, nomLabel)
	c.boite(Vector3.new(22, 0.6, 20), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	c.boite(Vector3.new(22, 10, 1), Vector3.new(0, 0.6, -9.5), COULEURS.blanc, Enum.Material.Brick)
	c.boite(Vector3.new(1, 10, 20), Vector3.new(-10.5, 0.6, 0), COULEURS.blanc, Enum.Material.Brick)
	c.boite(Vector3.new(1, 10, 20), Vector3.new(10.5, 0.6, 0), COULEURS.blanc, Enum.Material.Brick)
	c.boite(Vector3.new(23, 1, 21), Vector3.new(0, 10.6, 0), COULEURS.sombre)
	-- Porte de garage à moitié ouverte.
	c.boite(Vector3.new(20, 4, 0.5), Vector3.new(0, 6.6, 9.7), COULEURS.beton, Enum.Material.DiamondPlate)
	-- Un vieux canapé, un ampli et une batterie.
	c.boite(Vector3.new(7, 2, 3), Vector3.new(-5, 0.6, -7), COULEURS.rouge, Enum.Material.Fabric)
	enceinte(c, Vector3.new(6, 0.6, -6), 3.5)
	c.cylindre(3, 1.5, Vector3.new(2, 0.6, -5), COULEURS.blanc)
	c.enseigne(Vector3.new(14, 2.2, 0.4), Vector3.new(0, 11.6, 9.5), nomLabel, COULEURS.violet, COULEURS.blanc)
	-- Des posters au mur du fond, une guitare, un établi et une ampoule.
	c.boite(Vector3.new(3, 4, 0.1), Vector3.new(-6, 4.5, -8.95), COULEURS.rose)
	c.boite(Vector3.new(3, 4, 0.1), Vector3.new(-1.5, 5, -8.95), COULEURS.cyan)
	c.boite(Vector3.new(2.4, 3, 0.1), Vector3.new(7.5, 5.5, -8.95), COULEURS.jaune)
	guitare(c, Vector3.new(9, 0.6, -8.4), COULEURS.rouge)
	c.boite(Vector3.new(1, 3, 6), Vector3.new(-9.4, 0.6, 3), COULEURS.bois, Enum.Material.WoodPlanks)
	c.boite(Vector3.new(0.6, 1, 1.4), Vector3.new(-9.4, 3.6, 2), COULEURS.vert)
	ampoule(c, Vector3.new(0, 10.6, -1))
end

constructions.micro = function(c)
	c.boite(Vector3.new(14, 1.5, 10), Vector3.zero, COULEURS.bois, Enum.Material.WoodPlanks)
	piedDeMicro(c, Vector3.new(0, 1.5, 1))
	enceinte(c, Vector3.new(-5.5, 1.5, -3), 5)
	enceinte(c, Vector3.new(5.5, 1.5, -3), 5)
	c.cylindre(0.5, 9, Vector3.new(-6.5, 0, -4.5), COULEURS.noir, Enum.Material.Metal)
	c.boule(1.5, Vector3.new(-6.5, 9.5, -4.5), COULEURS.jaune, Enum.Material.Neon)
	c.enseigne(Vector3.new(8, 2, 0.4), Vector3.new(0, 7, -4.5), "OPEN MIC", COULEURS.rose, COULEURS.blanc)
	-- Une guirlande d'ampoules colorées entre le lampadaire et un 2e poteau.
	c.cylindre(0.5, 9, Vector3.new(6.5, 0, -4.5), COULEURS.noir, Enum.Material.Metal)
	local couleursAmpoules = { COULEURS.rouge, COULEURS.jaune, COULEURS.cyan, COULEURS.rose, COULEURS.vert }
	for i = 0, 8 do
		local x = -5 + i * 1.25
		local creux = math.sin(i / 8 * math.pi) * 1.2 -- La guirlande pend un peu au milieu.
		c.boule(0.6, Vector3.new(x, 8.8 - creux, -5.3), couleursAmpoules[i % #couleursAmpoules + 1], Enum.Material.Neon)
	end
end

constructions.studio = function(c)
	batimentSimple(c, 26, 20, 12, COULEURS.sombre, Enum.Material.SmoothPlastic)
	c.boite(Vector3.new(10, 3, 3), Vector3.new(0, 0.6, -2), COULEURS.noir)
	c.boite(Vector3.new(10, 0.3, 0.4), Vector3.new(0, 3.6, -0.6), COULEURS.cyan, Enum.Material.Neon)
	c.boite(Vector3.new(3, 4, 0.4), Vector3.new(0, 4, -9), COULEURS.vitre, Enum.Material.Neon)
	piedDeMicro(c, Vector3.new(-7, 0.6, -6))
	c.enseigne(Vector3.new(9, 2.5, 0.4), Vector3.new(0, 13.6, 9.5), "ON AIR", COULEURS.rouge, COULEURS.blanc)
	-- Sur le toit : climatiseurs et parabole.
	c.boite(Vector3.new(4, 2, 3), Vector3.new(-8, 12.6, -5), COULEURS.beton, Enum.Material.Metal)
	c.boite(Vector3.new(4, 2, 3), Vector3.new(-3, 12.6, -5), COULEURS.beton, Enum.Material.Metal)
	c.cylindre(0.4, 2.5, Vector3.new(8, 12.6, -4), COULEURS.sombre, Enum.Material.Metal)
	c.cylindre(4, 0.4, Vector3.new(8, 15.1, -4), COULEURS.blanc, Enum.Material.Metal)
end

constructions.repetition = function(c)
	batimentSimple(c, 26, 20, 12, COULEURS.brique, Enum.Material.Brick)
	-- Une batterie : grosse caisse, toms et cymbales.
	c.cylindre(3, 2.5, Vector3.new(0, 0.6, -5), COULEURS.rouge)
	c.cylindre(1.6, 1, Vector3.new(-2, 3.1, -4.5), COULEURS.rouge)
	c.cylindre(1.6, 1, Vector3.new(2, 3.1, -4.5), COULEURS.rouge)
	c.cylindre(2.5, 0.15, Vector3.new(-3.5, 5, -6), COULEURS.or_, Enum.Material.Metal)
	c.cylindre(2.5, 0.15, Vector3.new(3.5, 5, -6), COULEURS.or_, Enum.Material.Metal)
	enceinte(c, Vector3.new(-9, 0.6, -6), 5)
	enceinte(c, Vector3.new(9, 0.6, -6), 5)
	c.enseigne(Vector3.new(12, 2.5, 0.4), Vector3.new(0, 13.6, 9.5), "RÉPÈTE", COULEURS.jaune, COULEURS.noir)
	-- Des panneaux de mousse anti-bruit sur le mur du fond.
	for colonne = 0, 4 do
		for ligne = 0, 1 do
			if (colonne + ligne) % 2 == 0 then
				c.boite(Vector3.new(2.6, 2.6, 0.3), Vector3.new(-6 + colonne * 3, 6.2 + ligne * 3, -8.85), COULEURS.sombre, Enum.Material.Fabric)
			end
		end
	end
	-- Un clavier sur son support, un micro et une guitare.
	c.boite(Vector3.new(0.3, 2.6, 0.3), Vector3.new(-7.5, 0.6, -1), COULEURS.noir, Enum.Material.Metal)
	c.boite(Vector3.new(0.3, 2.6, 0.3), Vector3.new(-4.5, 0.6, -1), COULEURS.noir, Enum.Material.Metal)
	c.boite(Vector3.new(4.5, 0.5, 1.5), Vector3.new(-6, 3.2, -1), COULEURS.noir)
	c.boite(Vector3.new(4.1, 0.1, 0.8), Vector3.new(-6, 3.7, -0.8), COULEURS.blanc)
	piedDeMicro(c, Vector3.new(0, 0.6, -1))
	guitare(c, Vector3.new(6, 0.6, -8.4), COULEURS.cyan)
	ampoule(c, Vector3.new(0, 12.6, 2))
end

constructions.bureaux = function(c, nomLabel)
	c.boite(Vector3.new(24, 0.6, 22), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	for etage = 0, 3 do
		local y = 0.6 + etage * 8
		c.boite(Vector3.new(22, 1, 20), Vector3.new(0, y, 0), COULEURS.blanc, Enum.Material.Concrete)
		local vitre = c.boite(Vector3.new(21, 7, 19), Vector3.new(0, y + 1, 0), COULEURS.vitre, Enum.Material.Glass)
		vitre.Transparency = 0.35
	end
	c.boite(Vector3.new(22, 1, 20), Vector3.new(0, 32.6, 0), COULEURS.blanc, Enum.Material.Concrete)
	c.enseigne(Vector3.new(18, 3, 0.4), Vector3.new(0, 33.6, 9.6), nomLabel, COULEURS.violet, COULEURS.blanc)
	-- L'entrée : une porte, un auvent et deux plantes.
	c.boite(Vector3.new(5, 6, 0.4), Vector3.new(0, 0.6, 10.1), COULEURS.sombre, Enum.Material.Glass)
	c.boite(Vector3.new(9, 0.5, 2.5), Vector3.new(0, 7, 10.4), COULEURS.violet, Enum.Material.Neon)
	for _, x in { -8, 8 } do
		c.cylindre(1.6, 1.4, Vector3.new(x, 0.6, 10.2), COULEURS.brique, Enum.Material.Concrete)
		c.boule(2.4, Vector3.new(x, 3, 10.2), COULEURS.vert, Enum.Material.Grass)
	end
	-- Une antenne sur le toit.
	c.cylindre(0.5, 6, Vector3.new(7, 33.6, -6), COULEURS.beton, Enum.Material.Metal)
	c.boule(0.8, Vector3.new(7, 39.8, -6), COULEURS.rouge, Enum.Material.Neon)
end

constructions.scene = function(c)
	c.boite(Vector3.new(28, 3, 14), Vector3.new(0, 0, -3), COULEURS.noir)
	c.boite(Vector3.new(24, 12, 1), Vector3.new(0, 3, -9.5), COULEURS.cyan, Enum.Material.Neon)
	for _, x in { -13.5, 13.5 } do
		for _, z in { -9.5, 3.5 } do
			c.cylindre(1, 17, Vector3.new(x, 0, z), COULEURS.beton, Enum.Material.Metal)
		end
		c.boite(Vector3.new(1, 1, 14), Vector3.new(x, 17, -3), COULEURS.beton, Enum.Material.Metal)
	end
	c.boite(Vector3.new(28, 1, 1), Vector3.new(0, 17, 3.5), COULEURS.beton, Enum.Material.Metal)
	c.boite(Vector3.new(28, 1, 1), Vector3.new(0, 17, -9.5), COULEURS.beton, Enum.Material.Metal)
	for i, x in { -9, -3, 3, 9 } do
		local couleur = if i % 2 == 0 then COULEURS.rose else COULEURS.jaune
		c.boule(1.6, Vector3.new(x, 16.2, 3.5), couleur, Enum.Material.Neon)
	end
	enceinte(c, Vector3.new(-12, 3, 1), 7)
	enceinte(c, Vector3.new(12, 3, 1), 7)
	piedDeMicro(c, Vector3.new(0, 3, 0))
	c.enseigne(Vector3.new(12, 2.5, 0.4), Vector3.new(0, 18, 3.5), "LIVE", COULEURS.noir, COULEURS.rose)
end

constructions.usine = function(c)
	c.boite(Vector3.new(30, 0.6, 26), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	c.boite(Vector3.new(28, 14, 22), Vector3.new(0, 0.6, -1), COULEURS.beton, Enum.Material.CorrodedMetal)
	-- Toit en dents de scie.
	for i = 0, 3 do
		c.coin(Vector3.new(28, 4, 5.5), Vector3.new(0, 14.6, -9.25 + i * 5.5), 0, COULEURS.sombre, Enum.Material.Metal)
	end
	c.cylindre(3, 26, Vector3.new(11, 0.6, -8), COULEURS.brique, Enum.Material.Brick)
	-- Un disque vinyle géant sur la façade.
	local disque = c.cylindre(11, 0.6, Vector3.new(0, 0, 0), COULEURS.noir)
	disque.CFrame = c.modele.WorldPivot * CFrame.new(0, 7.5, 10.3) * CFrame.Angles(0, math.rad(90), 0)
	local centre = c.cylindre(3.5, 0.7, Vector3.zero, COULEURS.rouge, Enum.Material.Neon)
	centre.CFrame = c.modele.WorldPivot * CFrame.new(0, 7.5, 10.4) * CFrame.Angles(0, math.rad(90), 0)
	-- De la fumée sort de la cheminée.
	local sommet = c.boite(Vector3.new(2, 0.2, 2), Vector3.new(11, 26.6, -8), COULEURS.brique)
	sommet.Transparency = 1
	local fumee = Instance.new("Smoke")
	fumee.Color = Color3.fromRGB(200, 200, 200)
	fumee.Opacity = 0.15
	fumee.RiseVelocity = 4
	fumee.Size = 3
	fumee.Parent = sommet
	-- Une porte de chargement et des caisses de vinyles devant l'usine.
	c.boite(Vector3.new(8, 8, 0.4), Vector3.new(-9, 0.6, 10.1), COULEURS.sombre, Enum.Material.DiamondPlate)
	for _, position in { Vector3.new(9, 0.6, 11.5), Vector3.new(11.6, 0.6, 11.5), Vector3.new(10.3, 2.8, 11.5) } do
		c.boite(Vector3.new(2.4, 2.2, 2.2), position, COULEURS.bois, Enum.Material.WoodPlanks)
	end
	c.enseigne(Vector3.new(16, 2.5, 0.4), Vector3.new(0, 14.6, 10.3), "VINYLES", COULEURS.noir, COULEURS.rouge)
end

constructions.radio = function(c)
	batimentSimple(c, 18, 18, 10, COULEURS.blanc, Enum.Material.Concrete)
	c.cylindre(1, 40, Vector3.new(4, 10.6, -4), COULEURS.beton, Enum.Material.Metal)
	for hauteur = 20, 50, 10 do
		c.boule(1.5, Vector3.new(4, hauteur + 0.6, -4), COULEURS.rouge, Enum.Material.Neon)
	end
	c.enseigne(Vector3.new(12, 2.5, 0.4), Vector3.new(0, 11.6, 8.6), "RADIO FM", COULEURS.rouge, COULEURS.blanc)
	-- Des « ondes » lumineuses autour du haut de l'antenne.
	for numero, diametre in { 5, 8, 11 } do
		local onde = c.cylindre(diametre, 0.25, Vector3.new(4, 44 + numero * 2.5, -4), COULEURS.cyan, Enum.Material.Neon)
		onde.Transparency = 0.3 + numero * 0.15
		onde.CanCollide = false
	end
	-- Une parabole et un voyant « ON AIR » au-dessus de la porte.
	c.cylindre(0.4, 2, Vector3.new(-5, 10.6, -4), COULEURS.sombre, Enum.Material.Metal)
	c.cylindre(5, 0.4, Vector3.new(-5, 12.6, -4), COULEURS.blanc, Enum.Material.Metal)
	c.boite(Vector3.new(4, 4.5, 0.4), Vector3.new(0, 0.6, 9.1), COULEURS.sombre, Enum.Material.Glass)
	c.boite(Vector3.new(3, 0.8, 0.4), Vector3.new(0, 5.4, 9.2), COULEURS.rouge, Enum.Material.Neon)
end

constructions.tour = function(c, nomLabel)
	c.boite(Vector3.new(22, 0.6, 22), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	local verre = c.boite(Vector3.new(18, 72, 18), Vector3.new(0, 0.6, 0), Color3.fromRGB(60, 90, 160), Enum.Material.Glass)
	verre.Transparency = 0.15
	for y = 10, 70, 10 do
		c.boite(Vector3.new(18.6, 0.6, 18.6), Vector3.new(0, y, 0), COULEURS.blanc, Enum.Material.Metal)
	end
	c.boite(Vector3.new(14, 4, 14), Vector3.new(0, 72.6, 0), COULEURS.violet, Enum.Material.Neon)
	c.cylindre(0.8, 16, Vector3.new(0, 76.6, 0), COULEURS.beton, Enum.Material.Metal)
	c.enseigne(Vector3.new(17, 4, 0.4), Vector3.new(0, 64, 9.3), nomLabel, COULEURS.noir, COULEURS.or_)
	-- Le hall d'entrée avec un grand auvent doré.
	c.boite(Vector3.new(7, 8, 0.4), Vector3.new(0, 0.6, 9.2), COULEURS.sombre, Enum.Material.Glass)
	c.boite(Vector3.new(12, 0.6, 3), Vector3.new(0, 9, 10), COULEURS.or_, Enum.Material.Metal)
	for _, x in { -5.5, 5.5 } do
		c.cylindre(0.6, 8.4, Vector3.new(x, 0.6, 10.8), COULEURS.or_, Enum.Material.Metal)
	end
	-- Des feux rouges aux 4 coins du toit (pour les avions !).
	for _, x in { -6.5, 6.5 } do
		for _, z in { -6.5, 6.5 } do
			c.boule(1, Vector3.new(x, 77.1, z), COULEURS.rouge, Enum.Material.Neon)
		end
	end
end

constructions.stade = function(c)
	c.boite(Vector3.new(70, 0.6, 46), Vector3.zero, COULEURS.beton, Enum.Material.Concrete)
	c.boite(Vector3.new(50, 0.3, 26), Vector3.new(0, 0.6, 0), COULEURS.vert, Enum.Material.Grass)
	-- Les gradins tout autour (en pente vers le terrain).
	c.coin(Vector3.new(56, 10, 8), Vector3.new(0, 0.6, 18), 0, COULEURS.beton, Enum.Material.Concrete)
	c.coin(Vector3.new(56, 10, 8), Vector3.new(0, 0.6, -18), 180, COULEURS.beton, Enum.Material.Concrete)
	c.coin(Vector3.new(30, 10, 8), Vector3.new(30, 0.6, 0), 90, COULEURS.beton, Enum.Material.Concrete)
	c.coin(Vector3.new(30, 10, 8), Vector3.new(-30, 0.6, 0), -90, COULEURS.beton, Enum.Material.Concrete)
	-- La grande scène et son écran géant.
	c.boite(Vector3.new(20, 3, 8), Vector3.new(0, 0.6, -9), COULEURS.noir)
	c.boite(Vector3.new(24, 12, 1), Vector3.new(0, 10.6, -21), COULEURS.rose, Enum.Material.Neon)
	c.enseigne(Vector3.new(20, 3, 0.4), Vector3.new(0, 22.6, -20.4), "STADE", COULEURS.noir, COULEURS.or_)
	-- Les projecteurs aux quatre coins.
	for _, x in { -33, 33 } do
		for _, z in { -21, 21 } do
			c.cylindre(1.2, 28, Vector3.new(x, 0.6, z), COULEURS.beton, Enum.Material.Metal)
			local projecteur = c.boite(Vector3.new(5, 3, 1.5), Vector3.new(x, 28.6, z), COULEURS.blanc, Enum.Material.Neon)
			-- La nuit, les projecteurs éclairent la pelouse.
			local lumiere = Instance.new("PointLight")
			lumiere.Range = 45
			lumiere.Brightness = 1.5
			lumiere:AddTag("LumiereNuit")
			lumiere.Parent = projecteur
		end
	end
	-- Les lignes blanches du terrain : ligne du milieu et rond central.
	c.boite(Vector3.new(0.4, 0.05, 17), Vector3.new(0, 0.9, 3.5), COULEURS.blanc)
	c.cylindre(8, 0.05, Vector3.new(0, 0.9, 4), COULEURS.blanc)
	c.cylindre(7.2, 0.06, Vector3.new(0, 0.9, 4), COULEURS.vert, Enum.Material.Grass)
	-- Des drapeaux colorés en haut des gradins.
	local couleursDrapeaux = { COULEURS.rose, COULEURS.cyan, COULEURS.jaune, COULEURS.violet }
	for numero, x in { -24, -8, 8, 24 } do
		-- Le mât s'enfonce un peu dans le haut des gradins (qui sont en pente).
		c.cylindre(0.3, 7, Vector3.new(x, 9.6, 21.6), COULEURS.beton, Enum.Material.Metal)
		c.boite(Vector3.new(3, 2, 0.2), Vector3.new(x + 1.6, 14.4, 21.6), couleursDrapeaux[numero], Enum.Material.Fabric)
	end
end

constructions.jet = function(c)
	c.boite(Vector3.new(30, 0.6, 30), Vector3.zero, COULEURS.sombre, Enum.Material.Asphalt)
	c.boite(Vector3.new(26, 0.1, 1), Vector3.new(0, 0.6, 0), COULEURS.jaune, Enum.Material.Neon)
	local origine = c.modele.WorldPivot
	local fuselage = c.cylindre(4, 22, Vector3.zero, COULEURS.blanc, Enum.Material.Metal)
	fuselage.CFrame = origine * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, math.rad(90), 0)
	c.boule(4, Vector3.new(0, 4.5, 11), COULEURS.blanc, Enum.Material.Metal)
	c.boite(Vector3.new(22, 0.5, 5), Vector3.new(0, 3.5, 1), COULEURS.blanc, Enum.Material.Metal)
	c.boite(Vector3.new(0.5, 5, 4), Vector3.new(0, 6, -9), COULEURS.violet)
	c.boite(Vector3.new(8, 0.4, 3), Vector3.new(0, 6, -9.5), COULEURS.blanc, Enum.Material.Metal)
	-- Le cockpit (il dépasse un peu du dessus de l'avion).
	c.boule(2.6, Vector3.new(0, 6, 9.2), COULEURS.sombre, Enum.Material.Glass)
	-- Les hublots des deux côtés.
	for _, x in { -1.95, 1.95 } do
		for z = -6, 6, 2 do
			c.boule(0.7, Vector3.new(x, 5, z), COULEURS.vitre, Enum.Material.Neon)
		end
	end
	-- Deux réacteurs sous les ailes, avec une lueur à l'arrière.
	for _, x in { -4.5, 4.5 } do
		local reacteur = c.cylindre(1.6, 4, Vector3.zero, COULEURS.beton, Enum.Material.Metal)
		reacteur.CFrame = origine * CFrame.new(x, 2.6, -2.6) * CFrame.Angles(0, math.rad(90), 0)
		c.boule(1.2, Vector3.new(x, 2.6, -4.6), COULEURS.cyan, Enum.Material.Neon)
	end
	-- Les feux au bout des ailes : rouge à gauche, vert à droite.
	c.boule(0.8, Vector3.new(-11, 3.75, 1), COULEURS.rouge, Enum.Material.Neon)
	c.boule(0.8, Vector3.new(11, 3.75, 1), COULEURS.vert, Enum.Material.Neon)
	-- La porte et l'escalier pour monter à bord.
	c.boite(Vector3.new(0.3, 2.4, 1.4), Vector3.new(-1.95, 3.6, 6), COULEURS.sombre)
	c.coin(Vector3.new(1.6, 3.4, 4), Vector3.new(-4, 0.6, 6), 90, COULEURS.blanc, Enum.Material.DiamondPlate)
	-- Un tapis rouge au pied de l'escalier.
	c.boite(Vector3.new(6, 0.1, 1.6), Vector3.new(-9, 0.6, 6), COULEURS.rouge, Enum.Material.Fabric)
	for _, x in { -4, 4 } do
		c.cylindre(0.4, 2.5, Vector3.new(x, 0.6, 0), COULEURS.noir)
	end
	c.cylindre(0.4, 2.5, Vector3.new(0, 0.6, 8), COULEURS.noir)
end

constructions.statue = function(c, nomLabel)
	c.boite(Vector3.new(22, 0.6, 22), Vector3.zero, COULEURS.blanc, Enum.Material.Marble)
	c.boite(Vector3.new(12, 6, 12), Vector3.new(0, 0.6, 0), COULEURS.blanc, Enum.Material.Marble)
	-- Un micro doré géant.
	c.cylindre(2, 14, Vector3.new(0, 6.6, 0), COULEURS.or_, Enum.Material.Foil)
	c.cylindre(5, 1, Vector3.new(0, 6.6, 0), COULEURS.or_, Enum.Material.Foil)
	c.boule(6, Vector3.new(0, 23, 0), COULEURS.or_, Enum.Material.Foil)
	c.cylindre(6.4, 1, Vector3.new(0, 20, 0), COULEURS.sombre, Enum.Material.Metal)
	c.enseigne(Vector3.new(10, 2, 0.4), Vector3.new(0, 2.5, 6.2), "GLOIRE", COULEURS.or_, COULEURS.noir)
	-- Le nom du label gravé au-dessus, en lettres d'or.
	c.enseigne(Vector3.new(11, 1.4, 0.4), Vector3.new(0, 4.8, 6.2), nomLabel, COULEURS.noir, COULEURS.or_)
	-- Quatre colonnes de marbre surmontées d'une flamme, aux coins.
	for _, x in { -9, 9 } do
		for _, z in { -9, 9 } do
			c.cylindre(1.6, 9, Vector3.new(x, 0.6, z), COULEURS.blanc, Enum.Material.Marble)
			c.cylindre(2.4, 0.8, Vector3.new(x, 9.6, z), COULEURS.or_, Enum.Material.Foil)
			local flamme = c.boule(1.6, Vector3.new(x, 11.2, z), Color3.fromRGB(255, 140, 30), Enum.Material.Neon)
			local feu = Instance.new("Fire")
			feu.Size = 3
			feu.Heat = 6
			feu.Parent = flamme
		end
	end
	-- Une marche dorée devant le socle.
	c.boite(Vector3.new(8, 0.6, 2), Vector3.new(0, 0.6, 7), COULEURS.or_, Enum.Material.Foil)
end

-- Construit le bâtiment `id` à l'endroit `origine` et renvoie le modèle.
function Modeles.batiment(id: string, origine: CFrame, parent: Instance, nomLabel: string): Model
	local c = Modeles.constructeur(id, origine, parent)
	local construction = constructions[id]
	if construction then
		construction(c, nomLabel)
	else
		warn("[Modeles] Pas de modèle pour le bâtiment « " .. id .. " » : un cube le remplace.")
		c.boite(Vector3.new(10, 10, 10), Vector3.zero, COULEURS.beton)
	end
	return c.modele
end

-- La machine de casting : une cabine avec un rideau, un micro et une enseigne.
-- Renvoie le modèle et la pièce où placer le ProximityPrompt.
function Modeles.casting(nom: string, couleur: Color3, origine: CFrame, parent: Instance, decor: string?): (Model, BasePart)
	local c = Modeles.constructeur("Casting", origine, parent)
	c.boite(Vector3.new(14, 1, 10), Vector3.zero, COULEURS.sombre)
	c.boite(Vector3.new(14, 12, 1), Vector3.new(0, 1, -4.5), couleur, Enum.Material.Neon)
	c.boite(Vector3.new(12, 10, 0.5), Vector3.new(0, 1, -3.8), COULEURS.rouge, Enum.Material.Fabric)
	c.boite(Vector3.new(1, 12, 1), Vector3.new(-6.5, 1, -4), COULEURS.sombre)
	c.boite(Vector3.new(1, 12, 1), Vector3.new(6.5, 1, -4), COULEURS.sombre)
	local rond = c.cylindre(5, 0.3, Vector3.new(0, 1, 0), COULEURS.or_, Enum.Material.Neon)
	piedDeMicro(c, Vector3.new(0, 1.3, 0))
	-- Deux projecteurs au sol, tournés vers le micro, et une lumière la nuit.
	for _, x in { -5, 5 } do
		local projecteur = c.boite(Vector3.new(1.2, 1, 1.2), Vector3.new(x, 1, 3.6), COULEURS.noir, Enum.Material.Metal)
		projecteur.CFrame *= CFrame.Angles(math.rad(25), math.rad(if x < 0 then -35 else 35), 0)
		c.boule(0.8, Vector3.new(x, 1.6, 3.1), couleur, Enum.Material.Neon)
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Range = 14
	lumiere.Color = couleur
	lumiere.Brightness = 1.5
	lumiere:AddTag("LumiereNuit")
	lumiere.Parent = rond
	local socle = c.boite(Vector3.new(4, 1, 4), Vector3.new(0, 1, 3), COULEURS.sombre)
	socle.Transparency = 1
	socle.CanCollide = false
	c.enseigne(Vector3.new(14, 2.5, 0.4), Vector3.new(0, 13, -4), nom, COULEURS.noir, couleur)
	if decor == "colonnes" then
		-- 🏛️ Deux colonnes de marbre avec un chapiteau doré, de chaque côté.
		local marbre = Color3.fromRGB(235, 232, 225)
		for _, x in { -8.5, 8.5 } do
			c.boite(Vector3.new(2.6, 0.8, 2.6), Vector3.new(x, 0, -3.5), marbre, Enum.Material.Marble)
			c.cylindre(1.8, 12, Vector3.new(x, 0.8, -3.5), marbre, Enum.Material.Marble)
			c.boite(Vector3.new(2.8, 0.8, 2.8), Vector3.new(x, 12.8, -3.5), COULEURS.or_, Enum.Material.Neon)
		end
	elseif decor == "etoiles" then
		-- 🌌 Des étoiles qui brillent autour de l'enseigne.
		for i, position in { Vector3.new(-8, 14, -4), Vector3.new(8, 15, -4), Vector3.new(-7, 9, -4), Vector3.new(7.5, 8, -4) } do
			c.boule(if i <= 2 then 1.4 else 1, position, Color3.fromRGB(255, 250, 200), Enum.Material.Neon)
		end
	end
	return c.modele, socle
end

return Modeles
