-- 🖥️ L'INTERFACE DU JOUEUR
-- Tout ce qui s'affiche à l'écran : argent, bouton « Promouvoir »,
-- inventaire d'artistes, boutique, résultat des auditions, notifications.
-- Elle est entièrement créée en code : pas besoin de la dessiner dans Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Artistes = require(Shared:WaitForChild("Artistes"))
local Raretes = require(Shared:WaitForChild("Raretes"))
local Format = require(Shared:WaitForChild("Format"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local remoteNotification = Remotes:WaitForChild("Notification") :: RemoteEvent
local remoteResultatAudition = Remotes:WaitForChild("ResultatAudition") :: RemoteEvent
local remoteInventaire = Remotes:WaitForChild("Inventaire") :: RemoteEvent
local remoteDemanderInventaire = Remotes:WaitForChild("DemanderInventaire") :: RemoteEvent
local remotePromouvoir = Remotes:WaitForChild("Promouvoir") :: RemoteEvent
local remoteEquiper = Remotes:WaitForChild("Equiper") :: RemoteEvent
local remoteEquiperMeilleurs = Remotes:WaitForChild("EquiperMeilleurs") :: RemoteEvent
local remoteRelacher = Remotes:WaitForChild("Relacher") :: RemoteEvent

local joueur = Players.LocalPlayer

local THEME = {
	fond = Color3.fromRGB(28, 18, 48),
	fondClair = Color3.fromRGB(48, 32, 80),
	accent = Color3.fromRGB(150, 70, 230),
	argent = Color3.fromRGB(120, 255, 140),
	jaune = Color3.fromRGB(255, 220, 90),
	rouge = Color3.fromRGB(230, 60, 70),
	texte = Color3.new(1, 1, 1),
	police = Enum.Font.FredokaOne,
}

----------------------------------------------------------------------
-- Petits outils pour créer l'interface plus vite
----------------------------------------------------------------------

-- Crée une instance avec ses propriétés et ses enfants en une seule fois.
local function creer(classe: string, proprietes: { [string]: any }, enfants: { Instance }?): any
	local instance = Instance.new(classe) :: any
	local parent = proprietes.Parent
	for cle, valeur in proprietes do
		if cle ~= "Parent" then
			instance[cle] = valeur
		end
	end
	for _, enfant in enfants or {} do
		enfant.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function arrondi(rayon: number): UICorner
	return creer("UICorner", { CornerRadius = UDim.new(0, rayon) })
end

local function bordure(couleur: Color3, epaisseur: number): UIStroke
	return creer("UIStroke", { Color = couleur, Thickness = epaisseur, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function texte(proprietes: { [string]: any }): TextLabel
	proprietes.BackgroundTransparency = proprietes.BackgroundTransparency or 1
	proprietes.Font = proprietes.Font or THEME.police
	proprietes.TextColor3 = proprietes.TextColor3 or THEME.texte
	proprietes.TextScaled = if proprietes.TextScaled == nil then true else proprietes.TextScaled
	return creer("TextLabel", proprietes)
end

local function bouton(proprietes: { [string]: any }): TextButton
	proprietes.Font = proprietes.Font or THEME.police
	proprietes.TextColor3 = proprietes.TextColor3 or THEME.texte
	proprietes.TextScaled = true
	proprietes.AutoButtonColor = true
	local b = creer("TextButton", proprietes, { arrondi(12) })
	creer("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = b,
	})
	return b
end

-- Petit effet « ressort » quand on clique sur un bouton.
local function rebond(objet: GuiObject)
	local echelle = objet:FindFirstChildOfClass("UIScale") or creer("UIScale", { Parent = objet })
	echelle.Scale = 0.9
	TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local ecran = creer("ScreenGui", {
	Name = "InterfaceLabel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})

----------------------------------------------------------------------
-- Notifications (petits messages en haut de l'écran)
----------------------------------------------------------------------

local zoneNotifications = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 120),
	Size = UDim2.new(0.9, 0, 0, 200),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}),
	creer("UISizeConstraint", { MaxSize = Vector2.new(480, 200) }),
})

local compteurNotifications = 0

local function afficherNotification(message: string)
	compteurNotifications += 1
	-- On garde au maximum 4 messages à l'écran.
	local existants = {}
	for _, enfant in zoneNotifications:GetChildren() do
		if enfant:IsA("TextLabel") then
			table.insert(existants, enfant)
		end
	end
	if #existants >= 4 then
		table.sort(existants, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		existants[1]:Destroy()
	end

	local etiquette = texte({
		Text = message,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = THEME.fond,
		LayoutOrder = compteurNotifications,
		Parent = zoneNotifications,
	})
	arrondi(10).Parent = etiquette
	creer("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = etiquette })
	task.delay(3, function()
		if etiquette.Parent then
			local fondu = TweenService:Create(etiquette, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
			fondu.Completed:Once(function()
				etiquette:Destroy()
			end)
			fondu:Play()
		end
	end)
end

remoteNotification.OnClientEvent:Connect(afficherNotification)

----------------------------------------------------------------------
-- Argent et revenu (en haut au centre)
----------------------------------------------------------------------

local panneauArgent = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(300, 72),
	BackgroundColor3 = THEME.fond,
	BackgroundTransparency = 0.15,
	Parent = ecran,
}, { arrondi(16), bordure(THEME.accent, 2) })

local texteArgent = texte({
	Text = "💵 0 $",
	TextColor3 = THEME.argent,
	Position = UDim2.fromScale(0.05, 0.05),
	Size = UDim2.fromScale(0.9, 0.58),
	Parent = panneauArgent,
})

local texteRevenu = texte({
	Text = "+0 $/s",
	TextColor3 = THEME.jaune,
	Position = UDim2.fromScale(0.05, 0.62),
	Size = UDim2.fromScale(0.9, 0.33),
	Parent = panneauArgent,
})

local texteBoost = texte({
	Text = "",
	Visible = false,
	TextColor3 = THEME.jaune,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 84),
	Size = UDim2.fromOffset(240, 26),
	BackgroundTransparency = 0.2,
	BackgroundColor3 = THEME.fond,
	Parent = ecran,
})
arrondi(8).Parent = texteBoost

local function majArgent()
	local argent = joueur:GetAttribute("Argent")
	local revenu = joueur:GetAttribute("Revenu")
	texteArgent.Text = "💵 " .. Format.argent(if type(argent) == "number" then argent else 0)
	texteRevenu.Text = "+" .. Format.argent(if type(revenu) == "number" then revenu else 0) .. "/s"
end
joueur:GetAttributeChangedSignal("Argent"):Connect(majArgent)
joueur:GetAttributeChangedSignal("Revenu"):Connect(majArgent)
majArgent()

-- Le compte à rebours du boost x2.
task.spawn(function()
	while true do
		local fin = joueur:GetAttribute("FinBoost")
		local reste = if type(fin) == "number" then fin - workspace:GetServerTimeNow() else 0
		texteBoost.Visible = reste > 0
		if reste > 0 then
			texteBoost.Text = "⚡ Boost x2 : " .. Format.duree(reste)
		end
		task.wait(0.5)
	end
end)

----------------------------------------------------------------------
-- Bouton « Promouvoir » (en bas au centre)
----------------------------------------------------------------------

local boutonPromouvoir = bouton({
	Text = "🎤 PROMOUVOIR",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(240, 72),
	BackgroundColor3 = THEME.accent,
	Parent = ecran,
})
bordure(Color3.new(1, 1, 1), 2).Parent = boutonPromouvoir

-- Fait monter un petit « +X $ » au-dessus du bouton.
local function afficherGain(montant: number)
	local gain = texte({
		Text = "+" .. Format.argent(montant),
		TextColor3 = THEME.argent,
		TextStrokeTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, math.random(-90, 90), 1, -100),
		Size = UDim2.fromOffset(120, 30),
		Parent = ecran,
	})
	local monter = TweenService:Create(gain, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = gain.Position - UDim2.fromOffset(0, 70),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	monter.Completed:Once(function()
		gain:Destroy()
	end)
	monter:Play()
end

boutonPromouvoir.Activated:Connect(function()
	rebond(boutonPromouvoir)
	remotePromouvoir:FireServer()
	local valeur = joueur:GetAttribute("ValeurClic")
	afficherGain(if type(valeur) == "number" then valeur else Config.CLIC_MINIMUM)
end)

----------------------------------------------------------------------
-- Fenêtres (inventaire et boutique)
----------------------------------------------------------------------

local fenetres: { Frame } = {}

local function creerFenetre(titre: string): (Frame, Frame)
	local fenetre = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.7, 0.68),
		BackgroundColor3 = THEME.fond,
		Visible = false,
		Parent = ecran,
	}, {
		arrondi(18),
		bordure(THEME.accent, 3),
		creer("UISizeConstraint", { MaxSize = Vector2.new(760, 540), MinSize = Vector2.new(320, 300) }),
	})
	texte({
		Text = titre,
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -80, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = fenetre,
	})
	local fermer = bouton({
		Text = "✕",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = THEME.rouge,
		Parent = fenetre,
	})
	fermer.Activated:Connect(function()
		fenetre.Visible = false
	end)
	local contenu = creer("Frame", {
		Position = UDim2.fromOffset(12, 58),
		Size = UDim2.new(1, -24, 1, -70),
		BackgroundTransparency = 1,
		Parent = fenetre,
	})
	table.insert(fenetres, fenetre)
	return fenetre, contenu
end

local function basculerFenetre(fenetre: Frame)
	local ouvrir = not fenetre.Visible
	for _, autre in fenetres do
		autre.Visible = false
	end
	fenetre.Visible = ouvrir
	if ouvrir then
		rebond(fenetre)
	end
end

----------------------------------------------------------------------
-- Inventaire des artistes
----------------------------------------------------------------------

type Inventaire = {
	artistes: { { uid: string, id: string } },
	equipes: { string },
	emplacements: number,
	max: number,
}

local inventaire: Inventaire = { artistes = {}, equipes = {}, emplacements = Config.EMPLACEMENTS_DE_BASE, max = Config.INVENTAIRE_MAX }

local fenetreInventaire, contenuInventaire = creerFenetre("🎵 Mes artistes")

local texteCompteur = texte({
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(0.55, 0, 0, 30),
	TextColor3 = THEME.jaune,
	Parent = contenuInventaire,
})

local boutonMeilleurs = bouton({
	Text = "⭐ Équiper les meilleurs",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0.42, 0, 0, 34),
	BackgroundColor3 = Color3.fromRGB(60, 160, 80),
	Parent = contenuInventaire,
})
boutonMeilleurs.Activated:Connect(function()
	rebond(boutonMeilleurs)
	remoteEquiperMeilleurs:FireServer()
end)

local grille = creer("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 44),
	Size = UDim2.new(1, 0, 1, -44),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuInventaire,
}, {
	creer("UIGridLayout", {
		CellSize = UDim2.fromOffset(132, 160),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	creer("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
})

local texteVide = texte({
	Text = "Aucun artiste pour l'instant. Achète le Garage, puis passe une audition au Casting de quartier !",
	TextWrapped = true,
	TextColor3 = Color3.fromRGB(200, 200, 220),
	Position = UDim2.new(0.1, 0, 0, 80),
	Size = UDim2.new(0.8, 0, 0, 70),
	Visible = false,
	Parent = contenuInventaire,
})

local function carteArtiste(possede: { uid: string, id: string }, equipe: boolean, ordre: number)
	local artiste = Artistes[possede.id]
	if not artiste then
		return
	end
	local rarete = Raretes[artiste.rarete]

	local carte = creer("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = if equipe then Color3.fromRGB(40, 90, 60) else THEME.fondClair,
		LayoutOrder = ordre,
		Parent = grille,
	}, { arrondi(12), bordure(rarete.couleur, if equipe then 4 else 2) })

	-- Le « portrait » de l'artiste : un rond de sa couleur.
	creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = artiste.couleur,
		Parent = carte,
	}, { arrondi(26), bordure(rarete.couleur, 3) })

	texte({ Text = artiste.nom, Position = UDim2.fromOffset(6, 66), Size = UDim2.new(1, -12, 0, 24), Parent = carte })
	texte({ Text = rarete.nom, TextColor3 = rarete.couleur, Position = UDim2.fromOffset(6, 90), Size = UDim2.new(1, -12, 0, 18), Parent = carte })
	texte({
		Text = "+" .. Format.argent(artiste.revenu) .. "/s",
		TextColor3 = THEME.argent,
		Position = UDim2.fromOffset(6, 110),
		Size = UDim2.new(1, -12, 0, 20),
		Parent = carte,
	})
	texte({
		Text = if equipe then "✅ Équipé" else "Cliquer pour équiper",
		TextColor3 = if equipe then THEME.argent else Color3.fromRGB(190, 190, 210),
		Position = UDim2.fromOffset(6, 134),
		Size = UDim2.new(1, -12, 0, 18),
		Parent = carte,
	})

	carte.Activated:Connect(function()
		remoteEquiper:FireServer(possede.uid, not equipe)
	end)

	-- Bouton pour relâcher l'artiste : il faut cliquer deux fois pour confirmer.
	local poubelle = creer("TextButton", {
		Text = "🗑",
		TextScaled = true,
		Font = THEME.police,
		TextColor3 = THEME.texte,
		BackgroundColor3 = Color3.fromRGB(70, 50, 90),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(28, 28),
		Parent = carte,
	}, { arrondi(8) })
	local confirmation = false
	poubelle.Activated:Connect(function()
		if confirmation then
			remoteRelacher:FireServer(possede.uid)
			return
		end
		confirmation = true
		poubelle.Text = "Sûr ?"
		poubelle.Size = UDim2.fromOffset(56, 28)
		poubelle.BackgroundColor3 = THEME.rouge
		task.delay(3, function()
			if poubelle.Parent then
				confirmation = false
				poubelle.Text = "🗑"
				poubelle.Size = UDim2.fromOffset(28, 28)
				poubelle.BackgroundColor3 = Color3.fromRGB(70, 50, 90)
			end
		end)
	end)
end

local function afficherInventaire()
	for _, enfant in grille:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	texteCompteur.Text = string.format(
		"Équipés : %d/%d   •   Label : %d/%d",
		#inventaire.equipes,
		inventaire.emplacements,
		#inventaire.artistes,
		inventaire.max
	)

	-- Les artistes équipés d'abord, puis du plus rentable au moins rentable.
	local tries = table.clone(inventaire.artistes)
	table.sort(tries, function(a, b)
		local equipeA = table.find(inventaire.equipes, a.uid) ~= nil
		local equipeB = table.find(inventaire.equipes, b.uid) ~= nil
		if equipeA ~= equipeB then
			return equipeA
		end
		local artisteA, artisteB = Artistes[a.id], Artistes[b.id]
		local revenuA = if artisteA then artisteA.revenu else 0
		local revenuB = if artisteB then artisteB.revenu else 0
		if revenuA ~= revenuB then
			return revenuA > revenuB
		end
		return a.uid < b.uid
	end)
	for ordre, possede in tries do
		carteArtiste(possede, table.find(inventaire.equipes, possede.uid) ~= nil, ordre)
	end

	texteVide.Visible = #tries == 0
end

remoteInventaire.OnClientEvent:Connect(function(donnees)
	if type(donnees) == "table" then
		inventaire = donnees
		afficherInventaire()
	end
end)

----------------------------------------------------------------------
-- Boutique Robux
----------------------------------------------------------------------

local fenetreBoutique, contenuBoutique = creerFenetre("🛒 Boutique")

local listeBoutique = creer("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuBoutique,
}, {
	creer("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

type ObjetBoutique = { titre: string, description: string, id: number, estUnPass: boolean }

local objetsBoutique: { ObjetBoutique } = {
	{ titre = "💵 Argent x2", description = "Tous tes revenus sont doublés, pour toujours.", id = Config.GAME_PASS.ARGENT_X2, estUnPass = true },
	{ titre = "👑 VIP", description = "+" .. Config.EMPLACEMENTS_BONUS_VIP .. " artistes équipés en même temps.", id = Config.GAME_PASS.VIP, estUnPass = true },
	{ titre = "👂 Oreille d'or", description = "Les artistes Rares et mieux sont 2 fois plus fréquents.", id = Config.GAME_PASS.OREILLE_D_OR, estUnPass = true },
	{ titre = "⚡ Boost x2", description = "Revenus x2 pendant " .. (Config.DUREE_BOOST_SECONDES // 60) .. " minutes.", id = Config.PRODUITS.BOOST_X2, estUnPass = false },
	{ titre = "💰 Sac d'argent", description = "Reçois " .. Config.SAC_D_ARGENT_MINUTES .. " minutes de revenus d'un coup.", id = Config.PRODUITS.SAC_D_ARGENT, estUnPass = false },
}

for ordre, objet in objetsBoutique do
	local ligne = creer("Frame", {
		Size = UDim2.new(1, -12, 0, 76),
		BackgroundColor3 = THEME.fondClair,
		LayoutOrder = ordre,
		Parent = listeBoutique,
	}, { arrondi(12) })
	texte({ Text = objet.titre, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.65, -12, 0, 32), Parent = ligne })
	texte({
		Text = objet.description,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 200, 220),
		TextWrapped = true,
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(0.65, -12, 0, 28),
		Parent = ligne,
	})
	local acheter = bouton({
		Text = if objet.id == 0 then "Bientôt" else "Acheter",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0.3, 0, 0, 48),
		BackgroundColor3 = if objet.id == 0 then Color3.fromRGB(90, 90, 100) else Color3.fromRGB(60, 160, 80),
		Parent = ligne,
	})

	if objet.id ~= 0 then
		-- On récupère le prix en Robux (et on vérifie si le pass est déjà acheté).
		task.spawn(function()
			local typeInfo = if objet.estUnPass then Enum.InfoType.GamePass else Enum.InfoType.Product
			local ok, infos = pcall(function()
				return MarketplaceService:GetProductInfoAsync(objet.id, typeInfo)
			end)
			if ok and infos and infos.PriceInRobux then
				acheter.Text = "R$ " .. tostring(infos.PriceInRobux)
			end
			if objet.estUnPass then
				local okPass, possede = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, objet.id)
				end)
				if okPass and possede then
					acheter.Text = "✅ Acheté"
					acheter.Active = false
					acheter.AutoButtonColor = false
				end
			end
		end)
	end

	acheter.Activated:Connect(function()
		rebond(acheter)
		if objet.id == 0 then
			afficherNotification("⚙️ Pas encore disponible : ajoute l'ID dans Config pour l'activer.")
		elseif acheter.Active then
			if objet.estUnPass then
				MarketplaceService:PromptGamePassPurchase(joueur, objet.id)
			else
				MarketplaceService:PromptProductPurchase(joueur, objet.id)
			end
		end
	end)

	if objet.estUnPass and objet.id ~= 0 then
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(qui, idDuPass, achete)
			if qui == joueur and idDuPass == objet.id and achete then
				acheter.Text = "✅ Acheté"
				acheter.Active = false
				acheter.AutoButtonColor = false
			end
		end)
	end
end

----------------------------------------------------------------------
-- Boutons du menu (à gauche)
----------------------------------------------------------------------

local menu = creer("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(160, 120),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local boutonArtistes = bouton({
	Text = "🎵 Artistes",
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = THEME.accent,
	LayoutOrder = 1,
	Parent = menu,
})
local boutonBoutique = bouton({
	Text = "🛒 Boutique",
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = Color3.fromRGB(230, 150, 30),
	LayoutOrder = 2,
	Parent = menu,
})

boutonArtistes.Activated:Connect(function()
	rebond(boutonArtistes)
	basculerFenetre(fenetreInventaire)
end)
boutonBoutique.Activated:Connect(function()
	rebond(boutonBoutique)
	basculerFenetre(fenetreBoutique)
end)

----------------------------------------------------------------------
-- Résultat d'une audition (la carte qui apparaît au centre)
----------------------------------------------------------------------

local TITRES_PAR_RARETE = {
	Commun = "Nouvel artiste !",
	PeuCommun = "Pas mal du tout !",
	Rare = "Belle trouvaille !",
	Epique = "ÉPIQUE !!",
	Legendaire = "LÉGENDAIRE !!!",
	Mythique = "MYTHIQUE ?!",
}

local carteAudition = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(300, 320),
	BackgroundColor3 = THEME.fond,
	Visible = false,
	ZIndex = 10,
	Parent = ecran,
}, { arrondi(20) })
local bordureAudition = bordure(THEME.accent, 4)
bordureAudition.Parent = carteAudition
local echelleAudition = creer("UIScale", { Scale = 0, Parent = carteAudition })

local titreAudition = texte({ Text = "", ZIndex = 11, Position = UDim2.fromOffset(10, 14), Size = UDim2.new(1, -20, 0, 44), Parent = carteAudition })
local portraitAudition = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(110, 110),
	ZIndex = 11,
	Parent = carteAudition,
}, { arrondi(55) })
local nomAudition = texte({ Text = "", ZIndex = 11, Position = UDim2.fromOffset(10, 190), Size = UDim2.new(1, -20, 0, 40), Parent = carteAudition })
local rareteAudition = texte({ Text = "", ZIndex = 11, Position = UDim2.fromOffset(10, 232), Size = UDim2.new(1, -20, 0, 26), Parent = carteAudition })
local revenuAudition = texte({ Text = "", ZIndex = 11, TextColor3 = THEME.argent, Position = UDim2.fromOffset(10, 266), Size = UDim2.new(1, -20, 0, 28), Parent = carteAudition })

local compteurAuditions = 0

remoteResultatAudition.OnClientEvent:Connect(function(idArtiste)
	local artiste = Artistes[idArtiste]
	if not artiste then
		return
	end
	local rarete = Raretes[artiste.rarete]
	compteurAuditions += 1
	local numero = compteurAuditions

	titreAudition.Text = TITRES_PAR_RARETE[artiste.rarete] or "Nouvel artiste !"
	titreAudition.TextColor3 = rarete.couleur
	portraitAudition.BackgroundColor3 = artiste.couleur
	nomAudition.Text = artiste.nom
	rareteAudition.Text = rarete.nom .. " • " .. artiste.style
	rareteAudition.TextColor3 = rarete.couleur
	revenuAudition.Text = "+" .. Format.argent(artiste.revenu) .. "/s"
	bordureAudition.Color = rarete.couleur

	carteAudition.Visible = true
	echelleAudition.Scale = 0
	TweenService:Create(echelleAudition, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- Les artistes rares restent affichés un peu plus longtemps.
	local duree = 1.8 + rarete.ordre * 0.4
	task.delay(duree, function()
		if numero ~= compteurAuditions then
			return
		end
		local fermer = TweenService:Create(echelleAudition, TweenInfo.new(0.25), { Scale = 0 })
		fermer.Completed:Once(function()
			if numero == compteurAuditions then
				carteAudition.Visible = false
			end
		end)
		fermer:Play()
	end)
end)

-- On demande l'inventaire au serveur, au cas où on l'aurait raté au démarrage.
afficherInventaire()
remoteDemanderInventaire:FireServer()
