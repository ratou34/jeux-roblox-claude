-- 🐾 LES ARTISTES QUI TE SUIVENT (comme des pets)
-- Le serveur indique quels artistes chaque joueur a équipés (attribut « Suiveurs »).
-- Ce script dessine les figurines sur ton écran et les fait suivre leur joueur.
-- C'est fait ici, côté joueur, pour que le mouvement soit bien fluide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Artistes = require(Shared:WaitForChild("Artistes"))
local Raretes = require(Shared:WaitForChild("Raretes"))

local DISTANCE = 6 -- Distance entre le joueur et ses artistes.
local OUVERTURE = math.rad(130) -- Les artistes se placent en arc de cercle derrière toi.
local VITESSE_DE_SUIVI = 8
local ECHELLE_SCENE = 1.5 -- Les artistes en concert sont un peu plus grands.
local LARGEUR_SCENE = 20
local HAUTEUR_SCENE = 3 -- Hauteur de l'estrade de la scène (voir Modeles.luau).
local LOIN = CFrame.new(0, -1000, 0)

local dossier = Instance.new("Folder")
dossier.Name = "SuiveursLocaux"
dossier.Parent = workspace

type Figurine = { modele: Model, position: CFrame? }
type Groupe = { liste: string, figurines: { Figurine }, surScene: { Model } }

local groupes: { [Player]: Groupe } = {}

local function piece(modele: Model, forme: Enum.PartType, taille: Vector3, couleur: Color3, decalage: CFrame, matiere: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = forme
	part.Size = taille
	part.Color = couleur
	part.Material = matiere or Enum.Material.SmoothPlastic
	part.CFrame = decalage
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = modele
	return part
end

-- Une petite figurine : un corps, une tête, des yeux, un casque audio
-- et un anneau de la couleur de sa rareté.
local OR = Color3.fromRGB(255, 205, 50)

local function creerFigurine(idArtiste: string, dore: boolean): Model?
	local artiste = Artistes[idArtiste]
	if not artiste then
		return nil
	end
	local rarete = Raretes[artiste.rarete]
	local modele = Instance.new("Model")
	modele.Name = artiste.nom

	local corps = piece(modele, Enum.PartType.Ball, Vector3.new(2.2, 2.2, 2.2), artiste.couleur, CFrame.new())
	if dore then
		-- Les artistes dorés ont un corps en or et des étincelles.
		corps.Color = OR
		corps.Material = Enum.Material.Foil
		local etincelles = Instance.new("Sparkles")
		etincelles.SparkleColor = OR
		etincelles.Parent = corps
	end
	piece(modele, Enum.PartType.Ball, Vector3.new(1.8, 1.8, 1.8), Color3.fromRGB(255, 220, 180), CFrame.new(0, 1.7, 0))
	piece(modele, Enum.PartType.Ball, Vector3.new(0.35, 0.35, 0.35), Color3.new(0, 0, 0), CFrame.new(-0.35, 1.85, -0.8))
	piece(modele, Enum.PartType.Ball, Vector3.new(0.35, 0.35, 0.35), Color3.new(0, 0, 0), CFrame.new(0.35, 1.85, -0.8))
	piece(modele, Enum.PartType.Block, Vector3.new(2.1, 0.25, 0.4), Color3.fromRGB(30, 30, 30), CFrame.new(0, 2.65, 0))
	piece(modele, Enum.PartType.Block, Vector3.new(0.4, 0.8, 0.8), rarete.couleur, CFrame.new(-1, 1.8, 0), Enum.Material.Neon)
	piece(modele, Enum.PartType.Block, Vector3.new(0.4, 0.8, 0.8), rarete.couleur, CFrame.new(1, 1.8, 0), Enum.Material.Neon)
	local anneau = piece(modele, Enum.PartType.Cylinder, Vector3.new(0.15, 3, 3), rarete.couleur, CFrame.new(0, -1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon)
	anneau.Transparency = 0.3

	modele.PrimaryPart = corps

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = 40
	gui.LightInfluence = 0
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 1)
	nom.BackgroundTransparency = 1
	nom.Text = if dore then "✨ " .. artiste.nom else artiste.nom
	nom.TextColor3 = if dore then OR else rarete.couleur
	nom.TextStrokeTransparency = 0
	nom.TextScaled = true
	nom.Font = Enum.Font.FredokaOne
	nom.Parent = gui
	gui.Parent = corps

	modele.Parent = dossier
	return modele
end

local function viderGroupe(player: Player)
	local groupe = groupes[player]
	if groupe then
		for _, figurine in groupe.figurines do
			figurine.modele:Destroy()
		end
		for _, modele in groupe.surScene do
			modele:Destroy()
		end
		groupes[player] = nil
	end
end

local function mettreAJourJoueur(player: Player)
	local liste = player:GetAttribute("Suiveurs")
	if type(liste) ~= "string" then
		liste = ""
	end
	local groupe = groupes[player]
	if groupe and groupe.liste == liste then
		return
	end
	viderGroupe(player)
	local figurines = {}
	local surScene = {}
	for entree in string.gmatch(liste, "[^,]+") do
		-- Un artiste doré est noté « id:or ».
		local idArtiste, suffixe = string.match(entree, "^([^:]+):?(.*)$")
		local modele = idArtiste and creerFigurine(idArtiste, suffixe == "or")
		if modele then
			table.insert(figurines, { modele = modele, position = nil })
		end
		-- Une 2e copie, plus grande, pour le concert sur la scène.
		local chanteur = idArtiste and creerFigurine(idArtiste, suffixe == "or")
		if chanteur then
			chanteur:ScaleTo(ECHELLE_SCENE)
			chanteur:PivotTo(CFrame.new(0, -1000, 0))
			table.insert(surScene, chanteur)
		end
	end
	groupes[player] = { liste = liste, figurines = figurines, surScene = surScene }
end

local function surJoueur(player: Player)
	mettreAJourJoueur(player)
	player:GetAttributeChangedSignal("Suiveurs"):Connect(function()
		mettreAJourJoueur(player)
	end)
end

Players.PlayerAdded:Connect(surJoueur)
for _, player in Players:GetPlayers() do
	surJoueur(player)
end
Players.PlayerRemoving:Connect(viderGroupe)

-- 🎤 La scène de concert du joueur, s'il l'a construite.
local function sceneDuJoueur(player: Player): Model?
	local index = player:GetAttribute("Terrain")
	if type(index) ~= "number" then
		return nil
	end
	local terrain = workspace:FindFirstChild("Terrain" .. index)
	local batiments = terrain and terrain:FindFirstChild("Batiments")
	local scene = batiments and batiments:FindFirstChild("scene")
	return if scene and scene:IsA("Model") then scene else nil
end

-- Fait danser les artistes équipés sur la scène, face au public.
local function animerConcert(player: Player, groupe: Groupe, temps: number)
	local scene = sceneDuJoueur(player)
	local nombre = #groupe.surScene
	for index, chanteur in groupe.surScene do
		if not scene then
			chanteur:PivotTo(LOIN)
			continue
		end
		local x = -LARGEUR_SCENE / 2 + LARGEUR_SCENE * (index - 0.5) / nombre
		local saut = math.abs(math.sin(temps * 5 + index * 1.3)) * 1.2
		local balance = math.sin(temps * 2.5 + index) * 0.35
		chanteur:PivotTo(
			scene.WorldPivot
				* CFrame.new(x, HAUTEUR_SCENE + 1.2 * ECHELLE_SCENE + 0.3 + saut, -4)
				-- Les figurines regardent vers -Z : on les tourne vers le public (+Z).
				* CFrame.Angles(0, math.pi + balance, 0)
		)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local temps = os.clock()
	local lissage = 1 - math.exp(-dt * VITESSE_DE_SUIVI)
	for player, groupe in groupes do
		animerConcert(player, groupe, temps)
		local personnage = player.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		local nombre = #groupe.figurines
		for index, figurine in groupe.figurines do
			if not racine or not racine:IsA("BasePart") then
				figurine.modele:PivotTo(LOIN)
				figurine.position = nil
				continue
			end
			-- Place de l'artiste dans l'arc de cercle derrière le joueur.
			local angle = if nombre == 1 then 0 else -OUVERTURE / 2 + OUVERTURE * (index - 1) / (nombre - 1)
			local sautille = math.sin(temps * 4 + index) * 0.35
			local decalage = Vector3.new(math.sin(angle) * DISTANCE, -1.6 + sautille, math.cos(angle) * DISTANCE)
			local orientation = racine.CFrame.Rotation
			local cible = CFrame.new(racine.Position + orientation:VectorToWorldSpace(decalage)) * orientation
			local actuelle = figurine.position or cible
			local nouvelle = actuelle:Lerp(cible, lissage)
			figurine.position = nouvelle
			figurine.modele:PivotTo(nouvelle)
		end
	end
end)
