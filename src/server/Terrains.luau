-- 🗺️ LES TERRAINS
-- Chaque joueur reçoit un terrain quand il arrive. On y place :
--   • les bâtiments qu'il a achetés,
--   • le bouton du prochain bâtiment à acheter,
--   • les machines de casting qu'il a débloquées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

local Batiments = require(ReplicatedStorage.Shared.Batiments)
local Castings = require(ReplicatedStorage.Shared.Castings)
local Artistes = require(ReplicatedStorage.Shared.Artistes)
local Raretes = require(ReplicatedStorage.Shared.Raretes)
local Format = require(ReplicatedStorage.Shared.Format)
local Calculs = require(ReplicatedStorage.Shared.Calculs)
local Modeles = require(script.Parent.Modeles)
local Donnees = require(script.Parent.Donnees)
local Config = require(ReplicatedStorage.Shared.Config)

local NOMBRE_DE_TERRAINS = 6
local ECART_ENTRE_TERRAINS = 200
local LARGEUR_TERRAIN = 170
local AVANT_TERRAIN = 75 -- Le terrain va de Z = -140 (fond) à Z = 75 (entrée).
local FOND_TERRAIN = -140
local POSITION_SPAWN = Vector3.new(0, 0, 62)
local Z_CASTINGS = 38
local ECART_CASTINGS = 28
-- L'écart entre castings se resserre s'il y en a beaucoup, pour rester sur le terrain.
local function ecartCastings(): number
	return math.min(ECART_CASTINGS, 150 / math.max(1, #Castings - 1))
end
local HAUTEUR_SOL = 0.2

local COULEURS_CASTINGS = {
	Color3.fromRGB(90, 220, 110),
	Color3.fromRGB(70, 160, 255),
	Color3.fromRGB(180, 90, 255),
	Color3.fromRGB(255, 120, 40),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(255, 90, 200),
	Color3.fromRGB(240, 240, 255),
}

export type Terrain = {
	index: number,
	origine: CFrame,
	proprietaire: Player?,
	nomLabel: string,
	dossier: Folder,
	batiments: Folder,
	boutons: Folder,
	castings: Folder,
	spawn: SpawnLocation,
	panneau: TextLabel,
	connexionAuto: RBXScriptConnection?,
	connexionDistinction: RBXScriptConnection?,
}

export type Actions = {
	acheterBatiment: (player: Player, id: string) -> (),
	auditionner: (player: Player, castingId: string, nombre: number?) -> number,
	basculerAutoAudition: (player: Player, castingId: string) -> (),
}

local Terrains = {}

local terrains: { Terrain } = {}
local terrainDe: { [Player]: Terrain } = {}
local actions: Actions? = nil

function Terrains.definirActions(nouvellesActions: Actions)
	actions = nouvellesActions
end

local function nouvellePart(taille: Vector3, cframe: CFrame, couleur: Color3, matiere: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = taille
	part.CFrame = cframe
	part.Color = couleur
	part.Material = matiere
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function nouveauTexte(parent: Instance, texte: string, couleur: Color3, ordre: number, hauteur: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, hauteur, 0)
	label.BackgroundTransparency = 1
	label.Text = texte
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = couleur
	label.TextStrokeTransparency = 0.2
	label.LayoutOrder = ordre
	label.Parent = parent
	return label
end

-- Un panneau qui flotte au-dessus d'une pièce et reste toujours lisible.
local function panneauFlottant(part: BasePart, tailleEnStuds: Vector2, hauteur: number, distanceMax: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(tailleEnStuds.X, tailleEnStuds.Y)
	gui.StudsOffsetWorldSpace = Vector3.new(0, hauteur, 0)
	gui.MaxDistance = distanceMax
	gui.LightInfluence = 0
	local liste = Instance.new("UIListLayout")
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.VerticalAlignment = Enum.VerticalAlignment.Bottom
	liste.Parent = gui
	gui.Parent = part
	return gui
end

-- Fait « pousser » un modèle, de tout petit à sa vraie taille.
-- 🎉 Une explosion de confettis à un endroit (quand un bâtiment apparaît).
local function confettis(position: Vector3, largeur: number)
	local support = Instance.new("Part")
	support.Name = "Confettis"
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.CanTouch = false
	support.Transparency = 1
	support.Size = Vector3.new(largeur, 1, largeur)
	support.Position = position
	local emetteur = Instance.new("ParticleEmitter")
	emetteur.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emetteur.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 160)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 220, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 255, 120)),
	})
	emetteur.Size = NumberSequence.new(1.2, 0.3)
	emetteur.Lifetime = NumberRange.new(1.5, 2.5)
	emetteur.Speed = NumberRange.new(25, 40)
	emetteur.SpreadAngle = Vector2.new(35, 35)
	emetteur.Acceleration = Vector3.new(0, -30, 0)
	emetteur.Rotation = NumberRange.new(0, 360)
	emetteur.RotSpeed = NumberRange.new(-200, 200)
	emetteur.LightEmission = 0.6
	emetteur.EmissionDirection = Enum.NormalId.Top
	emetteur.Enabled = false
	emetteur.Parent = support
	support.Parent = workspace
	emetteur:Emit(120)
	Debris:AddItem(support, 4)
end

local function animerApparition(modele: Model)
	local _, taille = modele:GetBoundingBox()
	confettis(modele:GetPivot().Position + Vector3.new(0, 1, 0), math.max(taille.X, taille.Z) * 0.6)
	local valeur = Instance.new("NumberValue")
	valeur.Value = 0.05
	modele:ScaleTo(0.05)
	valeur.Changed:Connect(function(echelle)
		modele:ScaleTo(math.max(echelle, 0.05))
	end)
	local tween = TweenService:Create(valeur, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	tween.Completed:Once(function()
		modele:ScaleTo(1)
		valeur:Destroy()
	end)
	tween:Play()
end

local function origineDuBatiment(terrain: Terrain, position: Vector2): CFrame
	return terrain.origine * CFrame.new(position.X, HAUTEUR_SOL, position.Y)
end

-- 🌳 Un arbre tout simple : un tronc et deux boules de feuillage.
local function arbre(parent: Instance, position: Vector3, aleatoire: Random)
	local hauteur = aleatoire:NextNumber(8, 13)
	local tronc = nouvellePart(
		Vector3.new(hauteur, 1.6, 1.6),
		CFrame.new(position + Vector3.new(0, hauteur / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(110, 75, 45),
		Enum.Material.Wood,
		parent
	)
	tronc.Shape = Enum.PartType.Cylinder
	local vert = Color3.fromRGB(60 + aleatoire:NextInteger(0, 40), 140 + aleatoire:NextInteger(0, 50), 60)
	local taille = aleatoire:NextNumber(7, 10)
	local feuilles = nouvellePart(Vector3.new(taille, taille, taille), CFrame.new(position + Vector3.new(0, hauteur + 1, 0)), vert, Enum.Material.Grass, parent)
	feuilles.Shape = Enum.PartType.Ball
	local petites = nouvellePart(
		Vector3.new(taille * 0.7, taille * 0.7, taille * 0.7),
		CFrame.new(position + Vector3.new(1.5, hauteur + taille * 0.55, 1)),
		vert,
		Enum.Material.Grass,
		parent
	)
	petites.Shape = Enum.PartType.Ball
end

-- 💡 Un lampadaire avec une lumière qui éclaire la nuit.
local function lampadaire(parent: Instance, position: Vector3)
	nouvellePart(Vector3.new(0.8, 14, 0.8), CFrame.new(position + Vector3.new(0, 7, 0)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal, parent)
	local lampe = nouvellePart(Vector3.new(2.4, 1.2, 2.4), CFrame.new(position + Vector3.new(0, 14.4, 0)), Color3.fromRGB(255, 230, 160), Enum.Material.Neon, parent)
	local lumiere = Instance.new("PointLight")
	lumiere.Range = 24
	lumiere.Brightness = 1.5
	lumiere.Color = Color3.fromRGB(255, 220, 160)
	lumiere:AddTag("LumiereNuit") -- Allumée seulement la nuit (voir Main).
	lumiere.Parent = lampe
end

-- 🪑 Un banc en bois (le dossier du côté +Z, on s'assoit face à -Z).
local function banc(parent: Instance, cframe: CFrame)
	local bois = Color3.fromRGB(150, 100, 60)
	local metal = Color3.fromRGB(40, 40, 45)
	nouvellePart(Vector3.new(4.5, 0.35, 1.4), cframe * CFrame.new(0, 1.5, 0), bois, Enum.Material.WoodPlanks, parent)
	nouvellePart(Vector3.new(4.5, 1.3, 0.3), cframe * CFrame.new(0, 2.5, 0.6), bois, Enum.Material.WoodPlanks, parent)
	for _, x in { -1.9, 1.9 } do
		nouvellePart(Vector3.new(0.3, 1.4, 1.2), cframe * CFrame.new(x, 0.7, 0), metal, Enum.Material.Metal, parent)
	end
end

-- 🌷 Une jardinière avec des fleurs.
local function jardiniere(parent: Instance, cframe: CFrame, couleurFleurs: Color3)
	nouvellePart(Vector3.new(3, 1.2, 1.6), cframe * CFrame.new(0, 0.6, 0), Color3.fromRGB(165, 75, 55), Enum.Material.Brick, parent)
	nouvellePart(Vector3.new(2.6, 0.3, 1.2), cframe * CFrame.new(0, 1.3, 0), Color3.fromRGB(70, 45, 30), Enum.Material.Ground, parent)
	for numero = -1, 1 do
		local fleur = nouvellePart(Vector3.new(0.7, 0.7, 0.7), cframe * CFrame.new(numero * 0.8, 1.75, 0), couleurFleurs, Enum.Material.SmoothPlastic, parent)
		fleur.Shape = Enum.PartType.Ball
	end
end

-- ⛲ Une fontaine en pierre avec un jet d'eau.
local function fontaine(parent: Instance, cframe: CFrame)
	local pierre = Color3.fromRGB(190, 185, 175)
	local function cylindre(diametre: number, hauteur: number, bas: number, couleur: Color3, matiere: Enum.Material): Part
		local part = nouvellePart(
			Vector3.new(hauteur, diametre, diametre),
			cframe * CFrame.new(0, bas + hauteur / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			couleur,
			matiere,
			parent
		)
		part.Shape = Enum.PartType.Cylinder
		return part
	end
	cylindre(7, 1.2, 0, pierre, Enum.Material.Slate)
	local eau = cylindre(6.2, 0.1, 1.05, Color3.fromRGB(70, 160, 230), Enum.Material.Glass)
	eau.Transparency = 0.3
	eau.CanCollide = false
	cylindre(1, 3, 1.2, pierre, Enum.Material.Slate)
	local vasque = cylindre(2.6, 0.5, 4.2, pierre, Enum.Material.Slate)
	local jet = Instance.new("ParticleEmitter")
	jet.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	jet.Color = ColorSequence.new(Color3.fromRGB(170, 220, 255))
	jet.Size = NumberSequence.new(0.35, 0.1)
	jet.Transparency = NumberSequence.new(0.2, 0.8)
	jet.Lifetime = NumberRange.new(0.8, 1.1)
	jet.Rate = 40
	jet.Speed = NumberRange.new(7, 9)
	jet.SpreadAngle = Vector2.new(12, 12)
	jet.Acceleration = Vector3.new(0, -20, 0)
	-- Le cylindre est couché sur X : son axe X pointe vers le haut, le jet part donc vers « Right ».
	jet.EmissionDirection = Enum.NormalId.Right
	jet.Parent = vasque
end

-- 🎄 Un sapin de fête lumineux (seulement pendant les mois de neige, voir Config).
local function sapin(parent: Instance, cframe: CFrame)
	local modele = Instance.new("Model")
	modele.Name = "Sapin"
	modele.Parent = parent
	nouvellePart(Vector3.new(1.6, 3, 1.6), cframe * CFrame.new(0, 1.5, 0), Color3.fromRGB(100, 65, 40), Enum.Material.Wood, modele)
	-- Trois étages de feuillage, du plus large au plus petit.
	local etages = { { 9, 4.5 }, { 7, 7.5 }, { 4.6, 10.2 } }
	for _, etage in etages do
		local largeur, hauteur = etage[1], etage[2]
		local feuillage = nouvellePart(
			Vector3.new(largeur, 3.4, largeur),
			cframe * CFrame.new(0, hauteur, 0) * CFrame.Angles(0, math.rad(45 * hauteur), 0),
			Color3.fromRGB(30, 120, 60),
			Enum.Material.Grass,
			modele
		)
		feuillage.CanCollide = false
	end
	-- Des boules lumineuses de toutes les couleurs.
	local couleurs = {
		Color3.fromRGB(255, 70, 70),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(80, 160, 255),
		Color3.fromRGB(255, 120, 230),
	}
	for numero = 1, 12 do
		local etage = etages[(numero - 1) % 3 + 1]
		local angle = numero * 2.4
		local rayon = etage[1] / 2 + 0.2
		local boule = nouvellePart(
			Vector3.new(0.8, 0.8, 0.8),
			cframe * CFrame.new(math.cos(angle) * rayon, etage[2] - 1, math.sin(angle) * rayon),
			couleurs[(numero - 1) % #couleurs + 1],
			Enum.Material.Neon,
			modele
		)
		boule.Shape = Enum.PartType.Ball
		boule.CanCollide = false
	end
	-- L'étoile en haut, qui éclaire la nuit.
	local etoile = nouvellePart(Vector3.new(1.4, 1.4, 0.4), cframe * CFrame.new(0, 12.6, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(255, 220, 80), Enum.Material.Neon, modele)
	etoile.CanCollide = false
	local lumiere = Instance.new("PointLight")
	lumiere.Range = 18
	lumiere.Brightness = 2
	lumiere.Color = Color3.fromRGB(255, 210, 120)
	lumiere:AddTag("LumiereNuit")
	lumiere.Parent = etoile
end

local function construireDecor(parent: Instance)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = parent
	local aleatoire = Random.new(42)
	-- Une rangée d'arbres entre chaque terrain.
	for index = 0, NOMBRE_DE_TERRAINS do
		local x = (index + 0.5 - (NOMBRE_DE_TERRAINS + 1) / 2) * ECART_ENTRE_TERRAINS
		for z = FOND_TERRAIN + 10, AVANT_TERRAIN - 5, 28 do
			arbre(decor, Vector3.new(x + aleatoire:NextNumber(-3, 3), 0, z + aleatoire:NextNumber(-4, 4)), aleatoire)
		end
	end
	-- Des lampadaires des deux côtés de la route.
	local largeurMonde = NOMBRE_DE_TERRAINS * ECART_ENTRE_TERRAINS
	for x = -largeurMonde / 2, largeurMonde / 2, 50 do
		lampadaire(decor, Vector3.new(x, 0, 86))
		lampadaire(decor, Vector3.new(x + 25, 0, 104))
	end
end

-- Construit le sol commun, la route et les 6 terrains vides.
function Terrains.initialiser()
	local monde = Instance.new("Folder")
	monde.Name = "Monde"
	monde.Parent = workspace

	local largeurMonde = NOMBRE_DE_TERRAINS * ECART_ENTRE_TERRAINS + 100
	nouvellePart(Vector3.new(largeurMonde, 2, 300), CFrame.new(0, -1, -30), Color3.fromRGB(90, 160, 80), Enum.Material.Grass, monde)
	nouvellePart(Vector3.new(largeurMonde, 0.2, 16), CFrame.new(0, 0.1, 95), Color3.fromRGB(50, 50, 55), Enum.Material.Asphalt, monde)
	-- Les pointillés au milieu de la route.
	for x = -largeurMonde / 2 + 5, largeurMonde / 2 - 5, 12 do
		nouvellePart(Vector3.new(6, 0.05, 0.6), CFrame.new(x, 0.225, 95), Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic, monde)
	end
	construireDecor(monde)

	for index = 1, NOMBRE_DE_TERRAINS do
		local x = (index - (NOMBRE_DE_TERRAINS + 1) / 2) * ECART_ENTRE_TERRAINS
		local origine = CFrame.new(x, 0, 0)

		local dossier = Instance.new("Folder")
		dossier.Name = "Terrain" .. index
		dossier.Parent = workspace

		local profondeur = AVANT_TERRAIN - FOND_TERRAIN
		nouvellePart(
			Vector3.new(LARGEUR_TERRAIN, HAUTEUR_SOL, profondeur),
			origine * CFrame.new(0, HAUTEUR_SOL / 2, (AVANT_TERRAIN + FOND_TERRAIN) / 2),
			Color3.fromRGB(110, 185, 95),
			Enum.Material.Grass,
			dossier
		)

		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.CFrame = origine * CFrame.new(POSITION_SPAWN + Vector3.new(0, HAUTEUR_SOL, 0))
		spawn.Color = Color3.fromRGB(150, 70, 230)
		spawn.Material = Enum.Material.Neon
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Parent = dossier

		-- Une allée dallée du spawn jusqu'à la rangée des castings.
		local couleurDalles = Color3.fromRGB(185, 180, 170)
		local largeurAllee = (#Castings - 1) * ecartCastings() + 14
		local zAllee = Z_CASTINGS + 7.5
		local allee = nouvellePart(
			Vector3.new(largeurAllee, 0.06, 3),
			origine * CFrame.new(0, HAUTEUR_SOL + 0.03, zAllee),
			couleurDalles,
			Enum.Material.Slate,
			dossier
		)
		allee.CanCollide = false
		local longueur = POSITION_SPAWN.Z - 4 - (zAllee + 1.5)
		local chemin = nouvellePart(
			Vector3.new(3, 0.06, longueur),
			origine * CFrame.new(0, HAUTEUR_SOL + 0.03, zAllee + 1.5 + longueur / 2),
			couleurDalles,
			Enum.Material.Slate,
			dossier
		)
		chemin.CanCollide = false
		-- Des bancs et des jardinières le long de l'allée, côté spawn.
		local couleursFleurs = { Color3.fromRGB(255, 90, 150), Color3.fromRGB(255, 220, 70), Color3.fromRGB(150, 110, 255) }
		for numero, xBanc in { -56, -28, 28, 56 } do
			banc(dossier, origine * CFrame.new(xBanc, HAUTEUR_SOL, zAllee + 4))
			jardiniere(dossier, origine * CFrame.new(xBanc + 5, HAUTEUR_SOL, zAllee + 4), couleursFleurs[numero % #couleursFleurs + 1])
		end

		-- Une fontaine à gauche du chemin (le sapin d'hiver est à droite).
		fontaine(dossier, origine * CFrame.new(-12, HAUTEUR_SOL, POSITION_SPAWN.Z - 9))

		-- En hiver, un sapin lumineux à côté du point d'apparition.
		if table.find(Config.MOIS_DE_NEIGE, (os.date("!*t") :: any).month) then
			sapin(dossier, origine * CFrame.new(POSITION_SPAWN + Vector3.new(16, HAUTEUR_SOL, 2)))
		end

		-- Le panneau avec le nom du label, à l'entrée du terrain.
		local poteau = nouvellePart(
			Vector3.new(1, 10, 1),
			origine * CFrame.new(0, 5, AVANT_TERRAIN - 3),
			Color3.fromRGB(40, 40, 45),
			Enum.Material.Metal,
			dossier
		)
		local gui = panneauFlottant(poteau, Vector2.new(30, 5), 8, 400)
		local panneau = nouveauTexte(gui, "Terrain libre", Color3.new(1, 1, 1), 1, 1)

		local function sousDossier(nom: string): Folder
			local f = Instance.new("Folder")
			f.Name = nom
			f.Parent = dossier
			return f
		end

		table.insert(terrains, {
			index = index,
			origine = origine,
			proprietaire = nil,
			nomLabel = "",
			dossier = dossier,
			batiments = sousDossier("Batiments"),
			boutons = sousDossier("Boutons"),
			castings = sousDossier("Castings"),
			spawn = spawn,
			panneau = panneau,
		})
	end
end

-- Le prochain bâtiment à acheter (le premier de la liste qu'on n'a pas encore).
local function prochainBatiment(batimentsPossedes: { [string]: boolean })
	for _, batiment in Batiments do
		if not batimentsPossedes[batiment.id] then
			return batiment
		end
	end
	return nil
end

local function creerBouton(terrain: Terrain, batiment: Batiments.Batiment)
	local origine = origineDuBatiment(terrain, batiment.position)

	-- Le contour du futur bâtiment, pour montrer où il va apparaître.
	local contour = nouvellePart(
		Vector3.new(batiment.taille.X, 0.1, batiment.taille.Y),
		origine * CFrame.new(0, 0.05, 0),
		Color3.fromRGB(120, 255, 140),
		Enum.Material.Neon,
		terrain.boutons
	)
	contour.Transparency = 0.8
	contour.CanCollide = false
	contour.CanQuery = false

	local bouton = nouvellePart(
		Vector3.new(7, 0.6, 7),
		origine * CFrame.new(0, 0.3, 0),
		Color3.fromRGB(60, 230, 100),
		Enum.Material.Neon,
		terrain.boutons
	)
	bouton.Name = "Bouton_" .. batiment.id
	-- Lu par la flèche guide de l'interface du joueur.
	bouton:SetAttribute("Prix", batiment.prix)
	bouton.Shape = Enum.PartType.Cylinder
	bouton.Size = Vector3.new(0.6, 7, 7)
	bouton.CFrame = origine * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90))

	local gui = panneauFlottant(bouton, Vector2.new(14, 5), 4, 150)
	nouveauTexte(gui, batiment.nom, Color3.new(1, 1, 1), 1, 0.4)
	local prix = if batiment.prix == 0 then "GRATUIT" else Format.argent(batiment.prix)
	nouveauTexte(gui, prix, Color3.fromRGB(120, 255, 140), 2, 0.35)
	nouveauTexte(gui, "+" .. Format.argent(batiment.revenu) .. "/s", Color3.fromRGB(255, 220, 90), 3, 0.25)

	bouton.Touched:Connect(function(partie)
		local personnage = partie.Parent
		local player = personnage and Players:GetPlayerFromCharacter(personnage)
		if player and player == terrain.proprietaire and actions then
			actions.acheterBatiment(player, batiment.id)
		end
	end)
end

-- Le texte du bouton d'auto-audition dépend de si elle est en marche sur ce casting.
local function majTexteAuto(terrain: Terrain, invite: ProximityPrompt)
	local proprietaire = terrain.proprietaire
	local enCours = proprietaire and proprietaire:GetAttribute("AutoAudition")
	invite.ActionText = if enCours == invite:GetAttribute("CastingId") then "⏹ Arrêter l'auto" else "🔁 Lancer l'auto"
end

local function majTousLesTextesAuto(terrain: Terrain)
	for _, objet in terrain.castings:GetDescendants() do
		if objet:IsA("ProximityPrompt") and objet.Name == "PromptAuto" then
			majTexteAuto(terrain, objet)
		end
	end
end

-- 🔒 À la place d'un casting pas encore débloqué : un socle gris qui dit comment l'obtenir.
local function creerVerrou(terrain: Terrain, numero: number, casting: Castings.Casting)
	local x = (numero - (#Castings + 1) / 2) * ecartCastings()
	local socle = nouvellePart(
		Vector3.new(10, 0.6, 8),
		terrain.origine * CFrame.new(x, HAUTEUR_SOL + 0.3, Z_CASTINGS),
		Color3.fromRGB(70, 70, 80),
		Enum.Material.Concrete,
		terrain.castings
	)
	socle.Name = "Verrou_" .. casting.id
	local nomBatiment = casting.debloquePar
	for _, batiment in Batiments do
		if batiment.id == casting.debloquePar then
			nomBatiment = batiment.nom
		end
	end
	local condition = "Construis : " .. nomBatiment
	if casting.rebirthsRequis and casting.rebirthsRequis > 0 then
		condition ..= string.format(" (après %d rebirth%s)", casting.rebirthsRequis, if casting.rebirthsRequis > 1 then "s" else "")
	end
	local gui = panneauFlottant(socle, Vector2.new(11, 3), 5, 70)
	nouveauTexte(gui, "🔒 " .. casting.nom, Color3.fromRGB(200, 200, 215), 1, 0.5)
	nouveauTexte(gui, condition, Color3.fromRGB(255, 210, 90), 2, 0.4)
end

local function creerCasting(terrain: Terrain, numero: number, casting: Castings.Casting)
	local x = (numero - (#Castings + 1) / 2) * ecartCastings()
	local origine = terrain.origine * CFrame.new(x, HAUTEUR_SOL, Z_CASTINGS)
	local couleur = COULEURS_CASTINGS[numero] or Color3.new(1, 1, 1)
	local decor = if casting.id == "pantheon" then "colonnes" elseif casting.id == "cosmique" then "etoiles" else nil
	local modele, socle = Modeles.casting(casting.nom, couleur, origine, terrain.castings, decor)
	modele.Name = "Casting_" .. casting.id

	-- Les chances de chaque artiste, affichées au-dessus de la machine.
	local gui = panneauFlottant(socle, Vector2.new(12, 9), 16, 60)
	local lignePrix = nouveauTexte(gui, "Audition : " .. Format.argent(casting.prix), Color3.fromRGB(120, 255, 140), 0, 0.16)
	lignePrix.Name = "Prix"
	for ordre, chance in casting.chances do
		local artiste = Artistes[chance.artiste]
		local rarete = Raretes[artiste.rarete]
		local ligne = nouveauTexte(gui, string.format("%s — %s%%", artiste.nom, tostring(chance.chance)), rarete.couleur, ordre, 0.13)
		ligne.Name = "Chance_" .. artiste.id
	end

	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Auditionner (" .. Format.argent(casting.prix) .. ")"
	invite.ObjectText = casting.nom
	invite.HoldDuration = 0.2
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	invite.Parent = socle
	invite.Triggered:Connect(function(player)
		if actions and player == terrain.proprietaire then
			actions.auditionner(player, casting.id, 1)
		end
	end)

	-- La triple audition (Game Pass), seulement si son ID est réglé dans Config.
	if Config.GAME_PASS.TRIPLE_AUDITION ~= 0 then
		local triple = Instance.new("ProximityPrompt")
		triple.ActionText = "Auditionner x3 (" .. Format.argent(casting.prix * 3) .. ")"
		triple.ObjectText = "Triple audition"
		triple.KeyboardKeyCode = Enum.KeyCode.R
		triple.HoldDuration = 0.2
		triple.MaxActivationDistance = 12
		triple.RequiresLineOfSight = false
		triple.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		triple.UIOffset = Vector2.new(0, 90)
		triple.GamepadKeyCode = Enum.KeyCode.ButtonY
		triple.Parent = socle
		triple.Triggered:Connect(function(player)
			if actions and player == terrain.proprietaire then
				actions.auditionner(player, casting.id, 3)
			end
		end)
	end

	-- 🔁 L'auto-audition (touche F) : une audition toutes les quelques secondes.
	local auto = Instance.new("ProximityPrompt")
	auto.Name = "PromptAuto"
	auto:SetAttribute("CastingId", casting.id)
	auto.ObjectText = "Auto-audition"
	auto.KeyboardKeyCode = Enum.KeyCode.F
	auto.GamepadKeyCode = Enum.KeyCode.ButtonB
	auto.HoldDuration = 0.2
	auto.MaxActivationDistance = 12
	auto.RequiresLineOfSight = false
	auto.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	auto.UIOffset = Vector2.new(0, if Config.GAME_PASS.TRIPLE_AUDITION ~= 0 then 180 else 90)
	auto.Parent = socle
	majTexteAuto(terrain, auto)
	auto.Triggered:Connect(function(player)
		if actions and player == terrain.proprietaire then
			actions.basculerAutoAudition(player, casting.id)
		end
	end)
end

-- Met le terrain à jour selon la progression du joueur.
-- `nouveauBatiment` : l'id d'un bâtiment qu'on vient d'acheter, pour l'animer.
function Terrains.rafraichir(player: Player, nouveauBatiment: string?)
	local terrain = terrainDe[player]
	local profil = Donnees.obtenir(player)
	if not terrain or not profil then
		return
	end

	for _, batiment in Batiments do
		if profil.batiments[batiment.id] and not terrain.batiments:FindFirstChild(batiment.id) then
			local origine = origineDuBatiment(terrain, batiment.position)
			if batiment.id == nouveauBatiment then
				-- Le joueur est debout sur le bouton, au milieu du futur bâtiment :
				-- on le pose juste devant pour qu'il ne soit pas coincé dedans.
				local personnage = player.Character
				if personnage then
					local devant = origine * CFrame.new(0, 3.5, batiment.taille.Y / 2 + 4)
					personnage:PivotTo(CFrame.lookAt(devant.Position, origine.Position * Vector3.new(1, 0, 1) + Vector3.new(0, devant.Y, 0)))
				end
			end
			local modele = Modeles.batiment(batiment.id, origine, terrain.batiments, terrain.nomLabel)
			if batiment.id == nouveauBatiment then
				animerApparition(modele)
			end
		end
	end

	for numero, casting in Castings do
		local verrou = terrain.castings:FindFirstChild("Verrou_" .. casting.id)
		if Calculs.castingDebloque(casting, profil.batiments, profil.rebirths) then
			if verrou then
				verrou:Destroy()
			end
			if not terrain.castings:FindFirstChild("Casting_" .. casting.id) then
				creerCasting(terrain, numero, casting)
			end
		elseif not verrou then
			creerVerrou(terrain, numero, casting)
		end
	end
	Terrains.majDecouvertes(player)

	terrain.boutons:ClearAllChildren()
	local prochain = prochainBatiment(profil.batiments)
	if prochain then
		creerBouton(terrain, prochain)
	end
end

-- ✅ Au-dessus des castings, les artistes déjà découverts sont cochés (et les autres marqués ❓).
local chanceDe: { [string]: number } = {}
for _, casting in Castings do
	for _, c in casting.chances do
		chanceDe[c.artiste] = c.chance
	end
end

function Terrains.majDecouvertes(player: Player)
	local terrain = terrainDe[player]
	local profil = Donnees.obtenir(player)
	if not terrain or not profil then
		return
	end
	for _, objet in terrain.castings:GetDescendants() do
		if objet:IsA("TextLabel") and string.sub(objet.Name, 1, 7) == "Chance_" then
			local id = string.sub(objet.Name, 8)
			local artiste = Artistes[id]
			if artiste then
				objet.Text = string.format("%s %s — %s%%", if profil.decouverts[id] then "✅" else "❓", artiste.nom, tostring(chanceDe[id] or 0))
			end
		end
	end
	-- 🏆 Un casting dont tous les artistes sont découverts l'affiche sous son prix.
	for _, casting in Castings do
		local modele = terrain.castings:FindFirstChild("Casting_" .. casting.id)
		local lignePrix = modele and modele:FindFirstChild("Prix", true)
		if lignePrix and lignePrix:IsA("TextLabel") then
			local complet = true
			for _, c in casting.chances do
				if not profil.decouverts[c.artiste] then
					complet = false
					break
				end
			end
			lignePrix.Text = "Audition : " .. Format.argent(casting.prix) .. (if complet then "  🏆 Complet !" else "")
		end
	end
end

-- Le panneau d'entrée : nom du label, suivi de l'emoji de sa dernière distinction (💿…).
local function majPanneau(terrain: Terrain, player: Player)
	local distinction = player:GetAttribute("Distinction")
	local icone = if type(distinction) == "string" then string.match(distinction, "^(%S+)") else nil
	terrain.panneau.Text = "🎵 " .. terrain.nomLabel .. (if icone then " " .. icone else "")
end

function Terrains.attribuer(player: Player): Terrain?
	for _, terrain in terrains do
		if terrain.proprietaire == nil then
			terrain.proprietaire = player
			terrain.nomLabel = player.DisplayName .. " Records"
			majPanneau(terrain, player)
			terrain.connexionDistinction = player:GetAttributeChangedSignal("Distinction"):Connect(function()
				majPanneau(terrain, player)
			end)
			terrainDe[player] = terrain
			player:SetAttribute("Terrain", terrain.index)
			terrain.connexionAuto = player:GetAttributeChangedSignal("AutoAudition"):Connect(function()
				majTousLesTextesAuto(terrain)
			end)
			Terrains.rafraichir(player)
			return terrain
		end
	end
	return nil
end

function Terrains.liberer(player: Player)
	local terrain = terrainDe[player]
	if not terrain then
		return
	end
	terrainDe[player] = nil
	if terrain.connexionAuto then
		terrain.connexionAuto:Disconnect()
		terrain.connexionAuto = nil
	end
	if terrain.connexionDistinction then
		terrain.connexionDistinction:Disconnect()
		terrain.connexionDistinction = nil
	end
	terrain.proprietaire = nil
	terrain.nomLabel = ""
	terrain.panneau.Text = "Terrain libre"
	terrain.batiments:ClearAllChildren()
	terrain.boutons:ClearAllChildren()
	terrain.castings:ClearAllChildren()
end

-- Après un rebirth : on enlève tous les bâtiments et castings, puis on remet le premier bouton.
function Terrains.reinitialiser(player: Player)
	local terrain = terrainDe[player]
	if not terrain then
		return
	end
	terrain.batiments:ClearAllChildren()
	terrain.castings:ClearAllChildren()
	Terrains.rafraichir(player)
end

-- Position de la machine d'un casting sur le terrain du joueur (nil s'il n'existe pas).
function Terrains.positionCasting(player: Player, castingId: string): Vector3?
	local terrain = terrainDe[player]
	local modele = terrain and terrain.castings:FindFirstChild("Casting_" .. castingId)
	return if modele and modele:IsA("Model") then modele:GetPivot().Position else nil
end

function Terrains.obtenir(player: Player): Terrain?
	return terrainDe[player]
end

return Terrains
