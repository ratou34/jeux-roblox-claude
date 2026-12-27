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
local Calculs = require(Shared:WaitForChild("Calculs"))
local Config = require(Shared:WaitForChild("Config"))

-- 🎅 En hiver (mêmes mois que la neige), les artistes portent un bonnet de Noël.
local EN_HIVER = table.find(Config.MOIS_DE_NEIGE, (os.date("!*t") :: any).month) ~= nil

local DISTANCE = 6 -- Distance entre le joueur et ses artistes.
local OUVERTURE = math.rad(130) -- Les artistes se placent en arc de cercle derrière toi.
local VITESSE_DE_SUIVI = 8
local ECHELLE_SCENE = 1.5 -- Les artistes en concert sont un peu plus grands.
local LARGEUR_SCENE = 20
local HAUTEUR_SCENE = 3 -- Hauteur de l'estrade de la scène (voir Modeles.luau).
local LOIN = CFrame.new(0, -1000, 0)
local DISTANCE_CONCERT_VISIBLE = 220 -- Au-delà, on n'anime pas le concert.

local dossier = Instance.new("Folder")
dossier.Name = "SuiveursLocaux"
dossier.Parent = workspace

type Figurine = { modele: Model, position: CFrame?, cachee: boolean? }
type Groupe = { liste: string, figurines: { Figurine }, surScene: { Model }, public: { Model }?, concertVisible: boolean? }

local groupes: { [Player]: Groupe } = {}
local moi = Players.LocalPlayer

-- Options choisies dans la fenêtre ⚙️ (fausses seulement si le joueur les a désactivées).
local function option(nom: string): boolean
	return moi:GetAttribute(nom) ~= false
end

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

local OR = Color3.fromRGB(255, 205, 50)
local NOIR = Color3.fromRGB(25, 25, 25)
local BOIS = Color3.fromRGB(150, 90, 45)
local BLANC = Color3.fromRGB(240, 240, 240)

-- 🎸 L'instrument que tient chaque artiste (voir le champ `instrument` dans Artistes).
local instruments: { [string]: (modele: Model) -> () } = {
	guitare = function(modele)
		local tenue = CFrame.new(0.7, -0.1, -1.05) * CFrame.Angles(0, 0, math.rad(-35))
		piece(modele, Enum.PartType.Block, Vector3.new(1, 1.2, 0.3), BOIS, tenue)
		piece(modele, Enum.PartType.Block, Vector3.new(0.22, 1.6, 0.18), NOIR, tenue * CFrame.new(0, 1.3, 0))
	end,
	micro = function(modele)
		piece(modele, Enum.PartType.Block, Vector3.new(0.22, 0.9, 0.22), NOIR, CFrame.new(0.85, 0.7, -0.95))
		piece(modele, Enum.PartType.Ball, Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(160, 160, 170), CFrame.new(0.85, 1.25, -0.95), Enum.Material.Metal)
	end,
	platines = function(modele)
		piece(modele, Enum.PartType.Block, Vector3.new(1.8, 0.3, 1), NOIR, CFrame.new(0, 0.2, -1.5))
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.05, 0.75, 0.75), Color3.fromRGB(60, 60, 60), CFrame.new(-0.4, 0.38, -1.5) * CFrame.Angles(0, 0, math.rad(90)))
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.05, 0.75, 0.75), Color3.fromRGB(60, 60, 60), CFrame.new(0.45, 0.38, -1.5) * CFrame.Angles(0, 0, math.rad(90)))
	end,
	accordeon = function(modele)
		piece(modele, Enum.PartType.Block, Vector3.new(1.5, 1, 0.6), Color3.fromRGB(200, 40, 40), CFrame.new(0, 0, -1.2))
		piece(modele, Enum.PartType.Block, Vector3.new(0.3, 0.9, 0.62), BLANC, CFrame.new(-0.55, 0, -1.2))
	end,
	clavier = function(modele)
		piece(modele, Enum.PartType.Block, Vector3.new(2.2, 0.2, 0.7), BLANC, CFrame.new(0, 0.3, -1.45))
		piece(modele, Enum.PartType.Block, Vector3.new(2.2, 0.22, 0.25), NOIR, CFrame.new(0, 0.32, -1.7))
	end,
	violon = function(modele)
		local tenue = CFrame.new(-0.6, 0.6, -0.9) * CFrame.Angles(0, 0, math.rad(40))
		piece(modele, Enum.PartType.Block, Vector3.new(0.6, 0.9, 0.25), BOIS, tenue)
		piece(modele, Enum.PartType.Block, Vector3.new(0.12, 0.8, 0.12), NOIR, tenue * CFrame.new(0, 0.8, 0))
		piece(modele, Enum.PartType.Block, Vector3.new(1.6, 0.06, 0.06), BLANC, CFrame.new(0.2, 0.4, -1.1) * CFrame.Angles(0, 0, math.rad(-20)))
	end,
}

-- 👑 Les accessoires des artistes très rares.
local function accessoireDeRarete(modele: Model, rarete: string)
	if rarete == "Epique" then
		-- Des lunettes de soleil.
		piece(modele, Enum.PartType.Block, Vector3.new(1.3, 0.32, 0.12), NOIR, CFrame.new(0, 1.85, -0.86))
	elseif rarete == "Legendaire" then
		-- Une couronne.
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.45, 1.2, 1.2), OR, CFrame.new(0, 2.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Foil)
		for i = 0, 3 do
			local angle = i * math.pi / 2
			piece(modele, Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(255, 60, 90), CFrame.new(math.cos(angle) * 0.55, 3.25, math.sin(angle) * 0.55), Enum.Material.Neon)
		end
	elseif rarete == "Mythique" then
		-- Une auréole lumineuse.
		local aureole = piece(modele, Enum.PartType.Cylinder, Vector3.new(0.1, 1.8, 1.8), BLANC, CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon)
		local lumiere = Instance.new("PointLight")
		lumiere.Range = 10
		lumiere.Color = Color3.fromRGB(255, 200, 255)
		lumiere.Parent = aureole
	end
end

-- Une petite figurine : un corps, une tête, des yeux, un casque audio,
-- son instrument, et un anneau de la couleur de sa rareté.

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

	local instrument = instruments[artiste.instrument]
	if instrument then
		instrument(modele)
	end
	accessoireDeRarete(modele, artiste.rarete)
	-- (Pas pour les Légendaires et Mythiques : ils ont déjà leur couronne ou leur auréole.)
	if EN_HIVER and artiste.rarete ~= "Legendaire" and artiste.rarete ~= "Mythique" then
		local ROUGE = Color3.fromRGB(210, 30, 40)
		local tourner = CFrame.Angles(0, 0, math.rad(90))
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.35, 1.95, 1.95), BLANC, CFrame.new(0, 2.75, 0) * tourner)
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.6, 1.6, 1.6), ROUGE, CFrame.new(0, 3.2, 0) * tourner)
		piece(modele, Enum.PartType.Cylinder, Vector3.new(0.5, 1, 1), ROUGE, CFrame.new(0.15, 3.65, 0) * tourner)
		piece(modele, Enum.PartType.Ball, Vector3.new(0.45, 0.45, 0.45), BLANC, CFrame.new(0.4, 3.95, 0))
	end

	modele.PrimaryPart = corps

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, if EN_HIVER then 4.5 else 3.6, 0) -- Plus haut, au-dessus du bonnet.
	gui.MaxDistance = 40
	gui.LightInfluence = 0
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 1)
	nom.BackgroundTransparency = 1
	nom.Text = (if idArtiste == Calculs.artisteDuJour() then "⭐ " else "") .. (if dore then "✨ " .. artiste.nom else artiste.nom)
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
		for _, fan in groupe.public or {} do
			fan:Destroy()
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

-- ⭐ À minuit, l'artiste du jour change : on redessine les figurines (pour l'étoile sur leur nom).
workspace:GetAttributeChangedSignal("ArtisteDuJour"):Connect(function()
	-- On copie d'abord la liste : la reconstruction modifie `groupes` pendant qu'on le parcourt.
	local aRefaire = {}
	for player, groupe in groupes do
		groupe.liste = "" -- Force la reconstruction.
		table.insert(aRefaire, player)
	end
	for _, player in aRefaire do
		mettreAJourJoueur(player)
	end
end)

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

-- 🙌 Un fan du public : un corps, une tête et un bâton lumineux.
local COULEURS_FANS = {
	Color3.fromRGB(230, 70, 70),
	Color3.fromRGB(70, 130, 230),
	Color3.fromRGB(250, 200, 60),
	Color3.fromRGB(90, 200, 110),
	Color3.fromRGB(180, 90, 220),
	Color3.fromRGB(240, 140, 60),
}
local POSITIONS_PUBLIC = {
	Vector2.new(-9, 7), Vector2.new(-4.5, 6.5), Vector2.new(0, 7.2), Vector2.new(4.5, 6.6), Vector2.new(9, 7),
	Vector2.new(-6.8, 10), Vector2.new(-2.2, 10.4), Vector2.new(2.3, 10), Vector2.new(6.8, 10.3),
}

local function creerFan(numero: number): Model
	local modele = Instance.new("Model")
	modele.Name = "Fan"
	local couleur = COULEURS_FANS[(numero - 1) % #COULEURS_FANS + 1]
	local corps = piece(modele, Enum.PartType.Block, Vector3.new(1.6, 2.2, 1), couleur, CFrame.new(0, 1.1, 0))
	piece(modele, Enum.PartType.Ball, Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(255, 215, 175), CFrame.new(0, 2.85, 0))
	local baton = piece(modele, Enum.PartType.Block, Vector3.new(0.25, 1.4, 0.25), COULEURS_FANS[numero % #COULEURS_FANS + 1], CFrame.new(0.95, 3.2, 0) * CFrame.Angles(0, 0, math.rad(-15)), Enum.Material.Neon)
	baton.Name = "Baton"
	-- Le point de repère du fan est à ses pieds, pas au milieu du corps.
	corps.PivotOffset = CFrame.new(0, -1.1, 0)
	modele.PrimaryPart = corps
	modele.Parent = dossier
	return modele
end

-- Le public saute et agite ses bâtons lumineux devant la scène.
local function animerPublic(groupe: Groupe, scene: Model, temps: number)
	local public = groupe.public
	if not public then
		public = {}
		for numero = 1, #POSITIONS_PUBLIC do
			table.insert(public, creerFan(numero))
		end
		groupe.public = public
	end
	for numero, fan in public do
		local place = POSITIONS_PUBLIC[numero]
		local saut = math.max(0, math.sin(temps * 6 + numero * 2.1)) * 1.3
		local balance = math.sin(temps * 3 + numero) * 0.25
		-- Les fans regardent la scène (vers -Z, comme les figurines par défaut).
		fan:PivotTo(scene.WorldPivot * CFrame.new(place.X, saut, place.Y) * CFrame.Angles(0, 0, balance))
	end
end

-- Fait danser les artistes équipés sur la scène, face au public.
local function animerConcert(player: Player, groupe: Groupe, temps: number)
	local scene = if option("OptionConcerts") then sceneDuJoueur(player) else nil
	-- Un concert trop loin de la caméra ne se voit pas : on ne l'anime pas (moins de calculs).
	local camera = workspace.CurrentCamera
	if scene and camera and (camera.CFrame.Position - scene.WorldPivot.Position).Magnitude > DISTANCE_CONCERT_VISIBLE then
		scene = nil
	end
	if not scene then
		-- On range le concert une seule fois, au lieu de le déplacer à chaque image.
		if groupe.concertVisible ~= false then
			groupe.concertVisible = false
			for _, chanteur in groupe.surScene do
				chanteur:PivotTo(LOIN)
			end
			for _, fan in groupe.public or {} do
				fan:PivotTo(LOIN)
			end
		end
		return
	end
	groupe.concertVisible = true
	animerPublic(groupe, scene, temps)
	local nombre = #groupe.surScene
	for index, chanteur in groupe.surScene do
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

-- Au-delà de cette distance (en studs), on n'anime plus les artistes des autres joueurs :
-- on ne les verrait pas, et ça économise des calculs quand le serveur est plein.
local DISTANCE_SUIVEURS_VISIBLES = 250

RunService.RenderStepped:Connect(function(dt)
	local temps = os.clock()
	local lissage = 1 - math.exp(-dt * VITESSE_DE_SUIVI)
	local camera = workspace.CurrentCamera
	local positionCamera = if camera then camera.CFrame.Position else Vector3.zero
	local autresVisibles = option("OptionAutresArtistes")
	for player, groupe in groupes do
		animerConcert(player, groupe, temps)
		local personnage = player.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		local nombre = #groupe.figurines
		local tropLoin = player ~= moi
			and racine ~= nil
			and racine:IsA("BasePart")
			and (racine.Position - positionCamera).Magnitude > DISTANCE_SUIVEURS_VISIBLES
		for index, figurine in groupe.figurines do
			if not racine or not racine:IsA("BasePart") or (player ~= moi and not autresVisibles) or tropLoin then
				-- On ne la déplace au loin qu'une fois (inutile de recommencer à chaque image).
				if not figurine.cachee then
					figurine.modele:PivotTo(LOIN)
					figurine.cachee = true
				end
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
			figurine.cachee = false
			figurine.modele:PivotTo(nouvelle)
		end
	end
end)

-- ⚡ Une aura dorée autour des joueurs qui ont un Boost x2 actif (tout le monde la voit).
local function majAura(player: Player)
	local personnage = player.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	if not racine then
		return
	end
	local fin = player:GetAttribute("FinBoost")
	local actif = type(fin) == "number" and fin > workspace:GetServerTimeNow()
	local aura = racine:FindFirstChild("AuraBoost")
	if actif and not aura then
		local emetteur = Instance.new("ParticleEmitter")
		emetteur.Name = "AuraBoost"
		emetteur.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emetteur.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 150, 40))
		emetteur.Size = NumberSequence.new(0.6, 0)
		emetteur.Lifetime = NumberRange.new(0.8, 1.4)
		emetteur.Rate = 18
		emetteur.Speed = NumberRange.new(1, 3)
		emetteur.SpreadAngle = Vector2.new(180, 180)
		emetteur.LightEmission = 1
		emetteur.Parent = racine
	elseif not actif and aura then
		aura:Destroy()
	end
end

task.spawn(function()
	while true do
		for _, player in Players:GetPlayers() do
			majAura(player)
		end
		task.wait(1)
	end
end)
