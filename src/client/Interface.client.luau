-- 🖥️ L'INTERFACE DU JOUEUR
-- Tout ce qui s'affiche à l'écran : argent, bouton « Promouvoir »,
-- inventaire d'artistes, boutique, résultat des auditions, notifications.
-- Elle est entièrement créée en code : pas besoin de la dessiner dans Studio.
--
-- 📑 SOMMAIRE (dans Studio, Ctrl+F puis tape le titre pour y aller) :
--   Petits outils pour créer l'interface plus vite
--   Notifications
--   Argent et revenu (avec les bandeaux et la barre du prochain bâtiment)
--   Bouton « Promouvoir »
--   Fenêtres
--   Inventaire des artistes
--   Boutique Robux
--   Index
--   Rebirth
--   Codes promo
--   Objectifs
--   Options
--   Écran de bienvenue
--   Sons et effets
--   Boutons du menu
--   Résultat d'une audition

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

-- 🎒 Le jeu n'utilise pas d'outils : on cache l'inventaire de Roblox. Ainsi les touches 1 à 7
-- (menu) et R1 à la manette (Promouvoir) ne servent qu'au jeu.
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Artistes = require(Shared:WaitForChild("Artistes"))
local Raretes = require(Shared:WaitForChild("Raretes"))
local Format = require(Shared:WaitForChild("Format"))
local Calculs = require(Shared:WaitForChild("Calculs"))
local Castings = require(Shared:WaitForChild("Castings"))
local Batiments = require(Shared:WaitForChild("Batiments"))
local Objectifs = require(Shared:WaitForChild("Objectifs"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local remoteNotification = Remotes:WaitForChild("Notification") :: RemoteEvent
local remoteResultatAudition = Remotes:WaitForChild("ResultatAudition") :: RemoteEvent
local remoteInventaire = Remotes:WaitForChild("Inventaire") :: RemoteEvent
local remoteDemanderInventaire = Remotes:WaitForChild("DemanderInventaire") :: RemoteEvent
local remotePromouvoir = Remotes:WaitForChild("Promouvoir") :: RemoteEvent
local remoteEquiper = Remotes:WaitForChild("Equiper") :: RemoteEvent
local remoteEquiperMeilleurs = Remotes:WaitForChild("EquiperMeilleurs") :: RemoteEvent
local remoteVendreDoublons = Remotes:WaitForChild("VendreDoublons") :: RemoteEvent
local remoteRelacher = Remotes:WaitForChild("Relacher") :: RemoteEvent
local remoteFusionner = Remotes:WaitForChild("Fusionner") :: RemoteEvent
local remoteRebirth = Remotes:WaitForChild("Rebirth") :: RemoteEvent
local remoteArgentTest = Remotes:WaitForChild("ArgentTest") :: RemoteEvent
local remoteEffet = Remotes:WaitForChild("Effet") :: RemoteEvent
local remoteUtiliserCode = Remotes:WaitForChild("UtiliserCode") :: RemoteFunction
local remoteObtenirObjectifs = Remotes:WaitForChild("ObtenirObjectifs") :: RemoteFunction
local remoteReclamerObjectif = Remotes:WaitForChild("ReclamerObjectif") :: RemoteFunction

local joueur = Players.LocalPlayer
local OR = Color3.fromRGB(255, 205, 50)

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

local function texte(proprietes: { [string]: any }, enfants: { Instance }?): TextLabel
	proprietes.BackgroundTransparency = proprietes.BackgroundTransparency or 1
	proprietes.Font = proprietes.Font or THEME.police
	proprietes.TextColor3 = proprietes.TextColor3 or THEME.texte
	proprietes.TextScaled = if proprietes.TextScaled == nil then true else proprietes.TextScaled
	return creer("TextLabel", proprietes, enfants)
end

-- Avec une souris, un bouton grossit un peu quand on passe dessus.
-- (Pas sur écran tactile : le doigt n'y « quitte » jamais vraiment le bouton.)
local INFO_SURVOL = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function effetSurvol(b: GuiButton)
	if not UserInputService.MouseEnabled or UserInputService.TouchEnabled then
		return
	end
	local echelle = b:FindFirstChildOfClass("UIScale") or creer("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		b:SetAttribute("Survol", true)
		TweenService:Create(echelle, INFO_SURVOL, { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		b:SetAttribute("Survol", false)
		TweenService:Create(echelle, INFO_SURVOL, { Scale = 1 }):Play()
	end)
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
	effetSurvol(b)
	return b
end

-- Petit effet « ressort » quand on clique sur un bouton.
local function rebond(objet: GuiObject)
	local echelle = objet:FindFirstChildOfClass("UIScale") or creer("UIScale", { Parent = objet })
	echelle.Scale = 0.9
	-- Après le rebond, un bouton encore survolé garde sa taille « survol ».
	local fin = if objet:GetAttribute("Survol") then 1.05 else 1
	TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fin }):Play()
end

-- ✨ Contour animé des cartes rares : doré pour les Légendaires, arc-en-ciel pour les Mythiques.
-- Une seule boucle fait tourner tous les dégradés (c'est plus léger qu'une boucle par carte).
local degradesAnimes: { [UIGradient]: GuiObject } = {}

-- Vrai si l'objet est vraiment affiché (lui et toutes ses fenêtres parentes visibles).
local function estAffiche(objet: Instance): boolean
	local actuel: Instance? = objet
	while actuel and actuel:IsA("GuiObject") do
		if not actuel.Visible then
			return false
		end
		actuel = actuel.Parent
	end
	return actuel ~= nil
end

RunService.RenderStepped:Connect(function()
	-- L'angle dépend du temps, pas du nombre d'images : même vitesse à 30 ou à 240 images/s.
	local angle = (os.clock() * 240) % 360
	for degrade, carte in degradesAnimes do
		if not degrade.Parent then
			degradesAnimes[degrade] = nil
		elseif estAffiche(carte) then -- Inutile d'animer les cartes d'une fenêtre fermée.
			degrade.Rotation = angle
		end
	end
end)
local ARC_EN_CIEL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 40)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(80, 230, 90)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 180, 255)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(190, 80, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 60, 60)),
})
local SCINTILLEMENT_DORE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 210)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 40)),
})
local function contourAnime(carte: GuiObject, ordreRarete: number, epaisseur: number?)
	local contour = carte:FindFirstChildOfClass("UIStroke")
	if ordreRarete < 5 or not contour then
		return
	end
	contour.Color = Color3.new(1, 1, 1) -- Le dégradé donne la couleur.
	if epaisseur then
		contour.Thickness = epaisseur
	end
	local degrade = creer("UIGradient", {
		Color = if ordreRarete >= 6 then ARC_EN_CIEL else SCINTILLEMENT_DORE,
		Parent = contour,
	})
	degradesAnimes[degrade] = carte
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
	Size = UDim2.new(0.9, 0, 0, 250),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}),
	creer("UISizeConstraint", { MaxSize = Vector2.new(480, 250) }),
})

local compteurNotifications = 0

local function afficherNotification(message: string)
	compteurNotifications += 1
	-- On garde au maximum 4 messages à l'écran, et jamais deux fois le même :
	-- un message répété (ex. « Il te manque… ») remplace l'ancien au lieu de s'empiler.
	local existants = {}
	for _, enfant in zoneNotifications:GetChildren() do
		if enfant:IsA("TextLabel") then
			if enfant.Text == message then
				enfant:Destroy()
			else
				table.insert(existants, enfant)
			end
		end
	end
	if #existants >= 4 then
		table.sort(existants, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		existants[1]:Destroy()
	end

	-- Un message long passe sur deux lignes (sinon le texte deviendrait minuscule)
	-- et reste un peu plus longtemps à l'écran, le temps de le lire.
	local long = (utf8.len(message) or #message) > 45
	local etiquette = texte({
		Text = message,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, if long then 56 else 38),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = THEME.fond,
		LayoutOrder = compteurNotifications,
		Parent = zoneNotifications,
	})
	arrondi(10).Parent = etiquette
	creer("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = etiquette })
	creer("UITextSizeConstraint", { MaxTextSize = 24, Parent = etiquette })
	-- Petite apparition en fondu.
	etiquette.TextTransparency = 1
	etiquette.BackgroundTransparency = 1
	TweenService:Create(etiquette, TweenInfo.new(0.2), { TextTransparency = 0, BackgroundTransparency = 0.15 }):Play()
	task.delay(if long then 4.5 else 3, function()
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

-- Les bandeaux sous l'argent (boost, heure de chance), empilés.
local bandeaux = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 84),
	Size = UDim2.fromOffset(260, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		Padding = UDim.new(0, 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function bandeau(couleur: Color3): TextLabel
	local etiquette = texte({
		Text = "",
		Visible = false,
		TextColor3 = couleur,
		Size = UDim2.fromOffset(260, 26),
		BackgroundTransparency = 0.2,
		BackgroundColor3 = THEME.fond,
		Parent = bandeaux,
	})
	arrondi(8).Parent = etiquette
	return etiquette
end

local texteBoost = bandeau(THEME.jaune)
local texteChance = bandeau(Color3.fromRGB(110, 255, 130))
local texteWeekEnd = bandeau(Color3.fromRGB(255, 130, 220))
texteWeekEnd.Text = "🎉 Week-end : revenus x" .. Config.WEEKEND_MULTIPLICATEUR .. " !"
local function majWeekEnd()
	-- Un jour de fête prend la place du bandeau du week-end.
	local fete = workspace:GetAttribute("Fete")
	if type(fete) == "string" and fete ~= "" then
		texteWeekEnd.Text = fete .. " : revenus x" .. Config.FETE_MULTIPLICATEUR .. " !"
		texteWeekEnd.Visible = true
		return
	end
	texteWeekEnd.Text = "🎉 Week-end : revenus x" .. Config.WEEKEND_MULTIPLICATEUR .. " !"
	texteWeekEnd.Visible = workspace:GetAttribute("WeekEnd") == true
end
workspace:GetAttributeChangedSignal("WeekEnd"):Connect(majWeekEnd)
workspace:GetAttributeChangedSignal("Fete"):Connect(majWeekEnd)
majWeekEnd()

local function majArgent()
	local argent = joueur:GetAttribute("Argent")
	local revenu = joueur:GetAttribute("Revenu")
	texteArgent.Text = "💵 " .. Format.argent(if type(argent) == "number" then argent else 0)
	local parSeconde = if type(revenu) == "number" then revenu else 0
	-- 🤖 Avec le Manager, les clics automatiques comptent dans le revenu affiché.
	local valeurClic = joueur:GetAttribute("ValeurClic")
	if joueur:GetAttribute("Manager") == true and type(valeurClic) == "number" then
		parSeconde += valeurClic * Config.AUTO_PROMO_CLICS_PAR_SECONDE
	end
	texteRevenu.Text = "+" .. Format.argent(parSeconde) .. "/s"
	-- Le multiplicateur total (rebirths, index, Game Pass, boost, week-end…), s'il compte vraiment.
	local multi = joueur:GetAttribute("Multiplicateur")
	if type(multi) == "number" and multi >= 1.05 then
		texteRevenu.Text ..= "   •   x" .. string.format("%.1f", multi)
	end
end
joueur:GetAttributeChangedSignal("Argent"):Connect(majArgent)
joueur:GetAttributeChangedSignal("Revenu"):Connect(majArgent)
joueur:GetAttributeChangedSignal("Multiplicateur"):Connect(majArgent)
joueur:GetAttributeChangedSignal("Manager"):Connect(majArgent)
majArgent()

-- 🏗️ La barre de progression vers le prochain bâtiment (juste sous l'argent).
local barreProchain = creer("Frame", {
	Size = UDim2.fromOffset(260, 22),
	BackgroundColor3 = THEME.fond,
	BackgroundTransparency = 0.2,
	LayoutOrder = -1,
	Visible = false,
	Parent = bandeaux,
}, { arrondi(8) })
local remplissage = creer("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = THEME.argent,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Parent = barreProchain,
}, { arrondi(8) })
local texteProchain = texte({
	Text = "",
	Position = UDim2.fromOffset(6, 2),
	Size = UDim2.new(1, -12, 1, -4),
	ZIndex = 2,
	Parent = barreProchain,
})

local batimentParId = {}
for _, batiment in Batiments do
	batimentParId[batiment.id] = batiment
end

-- Le prochain bâtiment est celui dont le bouton est posé sur notre terrain.
local function prochainBatiment()
	local index = joueur:GetAttribute("Terrain")
	local terrain = type(index) == "number" and workspace:FindFirstChild("Terrain" .. index)
	local boutons = terrain and terrain:FindFirstChild("Boutons")
	if not boutons then
		return nil
	end
	for _, enfant in boutons:GetChildren() do
		if string.sub(enfant.Name, 1, 7) == "Bouton_" then
			return batimentParId[string.sub(enfant.Name, 8)]
		end
	end
	return nil
end

local etaitAbordable = false
local function majProchain()
	local batiment = prochainBatiment()
	local argent = joueur:GetAttribute("Argent")
	if not batiment or batiment.prix <= 0 or type(argent) ~= "number" then
		barreProchain.Visible = false
		return
	end
	local part = math.clamp(argent / batiment.prix, 0, 1)
	-- Petit rebond de la barre au moment où le bâtiment devient abordable.
	local abordable = part >= 1
	if abordable and not etaitAbordable then
		rebond(barreProchain)
	end
	etaitAbordable = abordable
	remplissage.BackgroundColor3 = if abordable then THEME.jaune else THEME.argent
	barreProchain.Visible = true
	remplissage.Size = UDim2.fromScale(part, 1)
	texteProchain.Text = if part >= 1
		then "🏗️ " .. batiment.nom .. " : prêt ! ✅" -- Court, pour rester lisible dans la petite barre.
		else "🏗️ " .. batiment.nom .. " : " .. math.floor(part * 100) .. " %"
end
joueur:GetAttributeChangedSignal("Argent"):Connect(majProchain)
task.spawn(function()
	while true do
		majProchain() -- Aussi quand un bâtiment vient d'être construit.
		task.wait(1)
	end
end)

-- Le compte à rebours du boost x2.
task.spawn(function()
	while true do
		local fin = joueur:GetAttribute("FinBoost")
		local reste = if type(fin) == "number" then fin - workspace:GetServerTimeNow() else 0
		texteBoost.Visible = reste > 0
		if reste > 0 then
			texteBoost.Text = "⚡ Boost x2 : " .. Format.duree(reste)
		end
		local finChance = workspace:GetAttribute("FinChance")
		local resteChance = if type(finChance) == "number" then finChance - workspace:GetServerTimeNow() else 0
		texteChance.Visible = resteChance > 0
		if resteChance > 0 then
			texteChance.Text = "🍀 Heure de chance : " .. Format.duree(resteChance)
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

-- 🔥 Pendant une frénésie, le bouton Promouvoir change de texte et de couleur.
task.spawn(function()
	while true do
		local finFrenesie = workspace:GetAttribute("FinFrenesie")
		local resteFrenesie = if type(finFrenesie) == "number" then finFrenesie - workspace:GetServerTimeNow() else 0
		if resteFrenesie > 0 then
			boutonPromouvoir.Text = string.format("🔥 x%d  •  %d s", Config.FRENESIE_MULTIPLICATEUR, math.ceil(resteFrenesie))
			boutonPromouvoir.BackgroundColor3 = THEME.rouge
		else
			local texteNormal = if UserInputService.KeyboardEnabled
				then "🎤 PROMOUVOIR (P)"
				elseif UserInputService.GamepadEnabled then "🎤 PROMOUVOIR (R1)"
				else "🎤 PROMOUVOIR"
			if boutonPromouvoir.Text ~= texteNormal then
				boutonPromouvoir.Text = texteNormal
				boutonPromouvoir.BackgroundColor3 = THEME.accent
			end
		end
		task.wait(0.5)
	end
end)

do
	-- 🎤 La barre du concert du serveur, juste au-dessus du bouton Promouvoir.
	local barreConcert = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -102),
		Size = UDim2.fromOffset(240, 20),
		BackgroundColor3 = THEME.fond,
		BackgroundTransparency = 0.2,
		Visible = Config.CONCERT_CLICS_PAR_JOUEUR > 0,
		Parent = ecran,
	}, { arrondi(10) })
	local remplissageConcert = creer("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 120, 200),
		Parent = barreConcert,
	}, { arrondi(10) })
	local texteConcert = texte({
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		TextStrokeTransparency = 0.4,
		Parent = barreConcert,
	}, { creer("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }) })
	local clicsConcertAvant = 0
	local feteConcertJusqua = 0
	local function majConcert()
		local clics = tonumber(workspace:GetAttribute("ConcertClics")) or 0
		local objectif = math.max(1, tonumber(workspace:GetAttribute("ConcertObjectif")) or 1)
		-- La barre vient de repartir à zéro alors qu'elle était bien remplie : le concert est réussi !
		if clics < clicsConcertAvant and clicsConcertAvant >= objectif * 0.5 then
			feteConcertJusqua = os.clock() + 3
			remplissageConcert.Size = UDim2.fromScale(1, 1)
			texteConcert.Text = "🎉 Concert réussi ! 🎉"
			rebond(barreConcert)
			task.delay(3, function()
				if os.clock() >= feteConcertJusqua then
					majConcert()
				end
			end)
		end
		clicsConcertAvant = clics
		if os.clock() < feteConcertJusqua then
			return
		end
		TweenService:Create(remplissageConcert, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(clics / objectif, 0, 1), 1) }):Play()
		texteConcert.Text = string.format("🎤 Concert du serveur : %d/%d", clics, objectif)
	end
	workspace:GetAttributeChangedSignal("ConcertClics"):Connect(majConcert)
	workspace:GetAttributeChangedSignal("ConcertObjectif"):Connect(majConcert)
	majConcert()
end

-- Fait monter un petit « +X $ » au-dessus du bouton.
local function afficherGain(montant: number)
	local gain = texte({
		Text = "+" .. Format.argent(montant),
		TextColor3 = THEME.argent,
		TextStrokeTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 1),
		-- Part juste au-dessus de la barre du concert (pour ne pas la cacher).
		Position = UDim2.new(0.5, math.random(-90, 90), 1, -126),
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

-- 🎶 Une note de musique s'envole du bouton en tournant.
local NOTES = { "🎵", "🎶", "♪", "♫" }
local COULEURS_NOTES = { THEME.jaune, Color3.fromRGB(255, 120, 220), Color3.fromRGB(120, 220, 255), Color3.new(1, 1, 1) }
local function envolerNote()
	local note = texte({
		Text = NOTES[math.random(1, #NOTES)],
		TextColor3 = COULEURS_NOTES[math.random(1, #COULEURS_NOTES)],
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, math.random(-60, 60), 1, -60),
		Size = UDim2.fromOffset(28, 28),
		Rotation = math.random(-20, 20),
		Parent = ecran,
	})
	local vol = TweenService:Create(note, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = note.Position + UDim2.fromOffset(math.random(-50, 50), -math.random(90, 140)),
		Rotation = math.random(-45, 45),
		TextTransparency = 1,
	})
	vol.Completed:Once(function()
		note:Destroy()
	end)
	vol:Play()
end

-- Le serveur accepte au plus CLICS_MAX_PAR_SECONDE clics : au-delà (auto-clicker, touche P
-- maintenue…), on n'affiche pas de faux gains et on n'envoie rien.
local dernierClic = 0
local clicsSession = 0
local function promouvoir()
	local maintenant = os.clock()
	if maintenant - dernierClic < 1 / Config.CLICS_MAX_PAR_SECONDE then
		return
	end
	dernierClic = maintenant
	-- 🤖 Après beaucoup de clics, on parle une fois du Game Pass Manager (s'il existe et qu'on ne l'a pas).
	clicsSession += 1
	if clicsSession == 300 and Config.GAME_PASS.MANAGER ~= 0 and joueur:GetAttribute("Manager") ~= true then
		afficherNotification("🤖 Fatigué de cliquer ? Le Manager clique pour toi (🛒 Boutique) !")
	end
	rebond(boutonPromouvoir)
	remotePromouvoir:FireServer()
	local valeur = joueur:GetAttribute("ValeurClic")
	afficherGain(if type(valeur) == "number" then valeur else Config.CLIC_MINIMUM)
	envolerNote()
	-- Le son du clic respecte l'option « Sons et musique ».
	if Config.SONS.CLIC ~= "" and joueur:GetAttribute("OptionSons") ~= false then
		local son = Instance.new("Sound")
		son.SoundId = Config.SONS.CLIC
		son.Volume = 0.4
		son.PlayOnRemove = true
		son.Parent = SoundService
		son:Destroy()
	end
end
boutonPromouvoir.Activated:Connect(promouvoir)

do
	-- 🤖 Game Pass Manager : une petite étiquette sous le bouton, et une note qui s'envole chaque seconde.
	local texteManager = texte({
		Text = "🤖 Manager : " .. Config.AUTO_PROMO_CLICS_PAR_SECONDE .. " clics/s automatiques",
		TextColor3 = THEME.argent,
		TextStrokeTransparency = 0.4,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.fromOffset(240, 18),
		Visible = false,
		Parent = ecran,
	})
	local function majManager()
		texteManager.Visible = joueur:GetAttribute("Manager") == true
	end
	joueur:GetAttributeChangedSignal("Manager"):Connect(majManager)
	majManager()
	task.spawn(function()
		while true do
			task.wait(1)
			if texteManager.Visible then
				envolerNote()
			end
		end
	end)
end

-- ⌨️🎮 Sur ordinateur, la touche P fait aussi « Promouvoir » ; à la manette, c'est R1.
-- (Pas le bouton X : c'est celui des auditions, près des machines de casting.)
UserInputService.InputBegan:Connect(function(entree, dejaUtilisee)
	local touche = entree.KeyCode == Enum.KeyCode.P or entree.KeyCode == Enum.KeyCode.ButtonR1
	if not dejaUtilisee and touche and not UserInputService:GetFocusedTextBox() then
		promouvoir()
	end
end)
if UserInputService.KeyboardEnabled then
	boutonPromouvoir.Text = "🎤 PROMOUVOIR (P)"
elseif UserInputService.GamepadEnabled then
	boutonPromouvoir.Text = "🎤 PROMOUVOIR (R1)"
end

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
	artistes: { { uid: string, id: string, dore: boolean? } },
	decouverts: { [string]: boolean }?,
	equipes: { string },
	emplacements: number,
	max: number,
}

local inventaire: Inventaire = { artistes = {}, equipes = {}, emplacements = Config.EMPLACEMENTS_DE_BASE, max = Config.INVENTAIRE_MAX }

local fenetreInventaire, contenuInventaire = creerFenetre("🎵 Mes artistes")

local texteCompteur = texte({
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(0.27, 0, 0, 36),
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

-- 🧹 Vendre les doublons (Communs et Peu communs) : il faut cliquer deux fois pour confirmer.
local TEXTE_DOUBLONS = "🧹 Vendre doublons"
local boutonDoublons = bouton({
	Text = TEXTE_DOUBLONS,
	Position = UDim2.fromScale(0.28, 0),
	Size = UDim2.new(0.28, 0, 0, 34),
	BackgroundColor3 = Color3.fromRGB(200, 120, 40),
	Parent = contenuInventaire,
})
local confirmationDoublons = 0
boutonDoublons.Activated:Connect(function()
	rebond(boutonDoublons)
	if os.clock() > confirmationDoublons then
		-- On compte à l'avance, comme le serveur : un exemplaire gardé par artiste,
		-- jamais les équipés ni les dorés.
		local gardes: { [string]: boolean } = {}
		for _, possede in inventaire.artistes do
			if possede.dore or table.find(inventaire.equipes, possede.uid) then
				gardes[possede.id] = true
			end
		end
		local nombre, total = 0, 0
		local multi = tonumber(joueur:GetAttribute("Multiplicateur")) or 1
		for _, possede in inventaire.artistes do
			local artiste = Artistes[possede.id]
			local protege = possede.dore or table.find(inventaire.equipes, possede.uid) ~= nil
			if artiste and not protege and Raretes[artiste.rarete].ordre <= 2 and gardes[possede.id] then
				nombre += 1
				total += Calculs.primeVente(possede.id, false, multi)
			else
				gardes[possede.id] = true
			end
		end
		if nombre == 0 then
			afficherNotification("🧹 Aucun doublon Commun ou Peu commun à vendre.")
			return
		end
		confirmationDoublons = os.clock() + 3
		boutonDoublons.Text = "+" .. Format.argent(total) .. " ?"
		afficherNotification(string.format("🧹 Vendre %d doublon%s Commun ou Peu commun pour +%s ? (1 exemplaire gardé, ni équipés ni dorés) Re-clique pour confirmer.", nombre, if nombre > 1 then "s" else "", Format.argent(total)))
		task.delay(3, function()
			if os.clock() >= confirmationDoublons then
				boutonDoublons.Text = TEXTE_DOUBLONS
			end
		end)
		return
	end
	confirmationDoublons = 0
	boutonDoublons.Text = TEXTE_DOUBLONS
	remoteVendreDoublons:FireServer()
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

-- Défini plus bas, dans la partie « Index ».
local afficherIndex: () -> () = function() end

-- uid → moment où la confirmation « Vendre ? » expire.
local ventesEnAttente: { [string]: number } = {}

local function carteArtiste(possede: { uid: string, id: string, dore: boolean? }, equipe: boolean, ordre: number, peutFusionner: boolean)
	local artiste = Artistes[possede.id]
	if not artiste then
		return
	end
	local rarete = Raretes[artiste.rarete]
	local couleurBordure = if possede.dore then OR else rarete.couleur

	local carte = creer("TextButton", {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = if equipe then Color3.fromRGB(40, 90, 60) else THEME.fondClair,
		LayoutOrder = ordre,
		Parent = grille,
	}, { arrondi(12), bordure(couleurBordure, if equipe then 4 else 2) })
	if not possede.dore then
		contourAnime(carte, rarete.ordre)
	end
	effetSurvol(carte)

	-- Le « portrait » de l'artiste : un rond de sa couleur (en or s'il est doré).
	creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(46, 46),
		BackgroundColor3 = if possede.dore then OR else artiste.couleur,
		Parent = carte,
	}, { arrondi(23), bordure(rarete.couleur, 3) })

	-- Le nom peut passer sur deux lignes : les noms longs restent lisibles.
	texte({
		Text = Calculs.nomArtiste(possede.id, possede.dore),
		TextColor3 = if possede.dore then OR else THEME.texte,
		TextWrapped = true,
		Position = UDim2.fromOffset(6, 56),
		Size = UDim2.new(1, -12, 0, 34),
		Parent = carte,
	}, { creer("UITextSizeConstraint", { MaxTextSize = 18 }) })
	texte({ Text = rarete.nom, TextColor3 = rarete.couleur, Position = UDim2.fromOffset(6, 90), Size = UDim2.new(1, -12, 0, 18), Parent = carte })
	texte({
		Text = (if possede.id == Calculs.artisteDuJour() then "⭐ " else "") .. "+" .. Format.argent(Calculs.revenuArtiste(possede.id, possede.dore)) .. "/s",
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

	-- Bouton de fusion : visible quand on a assez d'exemplaires normaux de cet artiste.
	if peutFusionner and not possede.dore then
		local fusion = creer("TextButton", {
			Text = "✨" .. Config.FUSION_NOMBRE .. "→1",
			TextScaled = true,
			Font = THEME.police,
			TextColor3 = Color3.new(0, 0, 0),
			BackgroundColor3 = OR,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(52, 28),
			Parent = carte,
		}, { arrondi(8) })
		fusion.Activated:Connect(function()
			remoteFusionner:FireServer(possede.id)
		end)
	end

	-- Bouton pour vendre l'artiste : il faut cliquer deux fois pour confirmer.
	local poubelle = creer("TextButton", {
		Text = "💰",
		TextScaled = true,
		Font = THEME.police,
		TextColor3 = THEME.texte,
		BackgroundColor3 = Color3.fromRGB(70, 50, 90),
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 2,
		Parent = carte,
	}, { arrondi(8) })
	-- La confirmation est gardée même si l'inventaire est redessiné entre les deux clics
	-- (ça arrive souvent pendant l'auto-audition).
	local function afficherConfirmation()
		local reste = (ventesEnAttente[possede.uid] or 0) - os.clock()
		if reste <= 0 then
			return
		end
		local multi = tonumber(joueur:GetAttribute("Multiplicateur")) or 1
		poubelle.Text = "+" .. Format.argent(Calculs.primeVente(possede.id, possede.dore == true, multi)) .. " ?"
		poubelle.Size = UDim2.fromOffset(92, 28)
		poubelle.BackgroundColor3 = THEME.rouge
		task.delay(reste, function()
			if poubelle.Parent and (ventesEnAttente[possede.uid] or 0) <= os.clock() then
				poubelle.Text = "💰"
				poubelle.Size = UDim2.fromOffset(28, 28)
				poubelle.BackgroundColor3 = Color3.fromRGB(70, 50, 90)
			end
		end)
	end
	afficherConfirmation()
	poubelle.Activated:Connect(function()
		if (ventesEnAttente[possede.uid] or 0) > os.clock() then
			ventesEnAttente[possede.uid] = nil
			remoteRelacher:FireServer(possede.uid)
			return
		end
		ventesEnAttente[possede.uid] = os.clock() + 3
		afficherConfirmation()
	end)
end

local function afficherInventaire()
	for _, enfant in grille:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	texteCompteur.Text = string.format(
		-- Sur deux lignes courtes : la place est petite à côté des deux boutons (surtout sur téléphone).
		"🎵 Équipés %d/%d\n🎒 Label %d/%d",
		#inventaire.equipes,
		inventaire.emplacements,
		#inventaire.artistes,
		inventaire.max
	)

	-- Combien d'exemplaires normaux de chaque artiste (pour la fusion).
	local exemplaires: { [string]: number } = {}
	for _, possede in inventaire.artistes do
		if not possede.dore then
			exemplaires[possede.id] = (exemplaires[possede.id] or 0) + 1
		end
	end

	-- Les artistes équipés d'abord, puis du plus rentable au moins rentable.
	local tries = table.clone(inventaire.artistes)
	table.sort(tries, function(a, b)
		local equipeA = table.find(inventaire.equipes, a.uid) ~= nil
		local equipeB = table.find(inventaire.equipes, b.uid) ~= nil
		if equipeA ~= equipeB then
			return equipeA
		end
		local revenuA = Calculs.revenuArtiste(a.id, a.dore)
		local revenuB = Calculs.revenuArtiste(b.id, b.dore)
		if revenuA ~= revenuB then
			return revenuA > revenuB
		end
		return a.uid < b.uid
	end)
	for ordre, possede in tries do
		local equipe = table.find(inventaire.equipes, possede.uid) ~= nil
		carteArtiste(possede, equipe, ordre, (exemplaires[possede.id] or 0) >= Config.FUSION_NOMBRE)
	end

	texteVide.Visible = #tries == 0
	afficherIndex()
end

-- On ne redessine l'inventaire que s'il est ouvert (sinon, à sa prochaine ouverture).
local inventaireAJour = false
local fenetreIndexRef: Frame? = nil -- Remplie plus bas, dans la partie « Index ».

local function inventaireVisible(): boolean
	return fenetreInventaire.Visible or (fenetreIndexRef ~= nil and fenetreIndexRef.Visible)
end

remoteInventaire.OnClientEvent:Connect(function(donnees)
	if type(donnees) == "table" then
		inventaire = donnees
		inventaireAJour = false
		if inventaireVisible() then
			afficherInventaire()
			inventaireAJour = true
		end
	end
end)

local function surOuverture()
	if not inventaireAJour and inventaireVisible() then
		afficherInventaire()
		inventaireAJour = true
	end
end
fenetreInventaire:GetPropertyChangedSignal("Visible"):Connect(surOuverture)
-- ⭐ À minuit (UTC), l'artiste du jour change : les cartes et l'index se redessinent.
workspace:GetAttributeChangedSignal("ArtisteDuJour"):Connect(function()
	inventaireAJour = false
	surOuverture()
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
	{ titre = "🎤 Triple audition", description = "3 auditions d'un coup au casting (bouton x3, ou touche R).", id = Config.GAME_PASS.TRIPLE_AUDITION, estUnPass = true },
	{ titre = "🤖 Manager", description = "Promouvoir se fait tout seul : " .. Config.AUTO_PROMO_CLICS_PAR_SECONDE .. " clics par seconde, même sans toucher l'écran.", id = Config.GAME_PASS.MANAGER, estUnPass = true },
	{ titre = "⚡ Boost x2", description = "Revenus x2 pendant " .. (Config.DUREE_BOOST_SECONDES // 60) .. " minutes.", id = Config.PRODUITS.BOOST_X2, estUnPass = false },
	{ titre = "💰 Sac d'argent", description = "Reçois " .. Config.SAC_D_ARGENT_MINUTES .. " minutes de revenus d'un coup.", id = Config.PRODUITS.SAC_D_ARGENT, estUnPass = false },
	{ titre = "🎡 Tour de roue", description = "Un tour de roue de la chance en plus, à utiliser quand tu veux.", id = Config.PRODUITS.TOUR_DE_ROUE, estUnPass = false },
}

for ordre, objet in objetsBoutique do
	local ligne = creer("Frame", {
		Size = UDim2.new(1, -12, 0, 76),
		BackgroundColor3 = THEME.fondClair,
		LayoutOrder = ordre,
		Parent = listeBoutique,
	}, { arrondi(12) })
	texte({ Text = objet.titre, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.65, -12, 0, 32), Parent = ligne })
	local description = texte({
		Text = objet.description,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 200, 220),
		TextWrapped = true,
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(0.65, -12, 0, 28),
		Parent = ligne,
	})
	-- ⚡ Le Boost x2 affiche son temps restant quand il est actif (un nouvel achat s'y ajoute).
	-- (`id ~= 0` : tant que les ID valent 0, le Sac d'argent aurait le même ID que le Boost.)
	if objet.id ~= 0 and objet.id == Config.PRODUITS.BOOST_X2 and not objet.estUnPass then
		task.spawn(function()
			while description.Parent do
				if fenetreBoutique.Visible then
					local fin = joueur:GetAttribute("FinBoost")
					local reste = if type(fin) == "number" then fin - workspace:GetServerTimeNow() else 0
					if reste > 0 then
						description.Text = "⚡ Actif encore " .. Format.duree(reste) .. " : un achat ajoute " .. (Config.DUREE_BOOST_SECONDES // 60) .. " min."
						description.TextColor3 = THEME.jaune
					else
						description.Text = objet.description
						description.TextColor3 = Color3.fromRGB(200, 200, 220)
					end
				end
				task.wait(1)
			end
		end)
	end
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

	if objet.estUnPass and objet.id ~= 0 then
		-- Dès que le pass est acheté, le bouton l'indique.
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(qui, idPass, achete)
			if qui == joueur and idPass == objet.id and achete then
				acheter.Text = "✅ Acheté"
				acheter.Active = false
				acheter.AutoButtonColor = false
			end
		end)
	end

	acheter.Activated:Connect(function()
		rebond(acheter)
		if objet.id == 0 then
			-- Le conseil technique n'apparaît que dans Studio ; les joueurs voient juste « bientôt ».
			afficherNotification(
				if RunService:IsStudio()
					then "⚙️ Pas encore disponible : ajoute l'ID dans Config pour l'activer."
					else "🛒 Bientôt disponible !"
			)
		elseif acheter.Active then
			if objet.estUnPass then
				MarketplaceService:PromptGamePassPurchase(joueur, objet.id)
			else
				MarketplaceService:PromptProductPurchase(joueur, objet.id)
			end
		end
	end)
end

-- 💎 Dernière ligne de la boutique : le bonus des membres Roblox Premium.
if Config.BONUS_PREMIUM > 0 then
	do
		local pourcentage = math.floor(Config.BONUS_PREMIUM * 100 + 0.5)
		local ligne = creer("Frame", {
			Size = UDim2.new(1, -12, 0, 76),
			BackgroundColor3 = THEME.fondClair,
			LayoutOrder = #objetsBoutique + 1,
			Parent = listeBoutique,
		}, { arrondi(12) })
		texte({ Text = "💎 Roblox Premium", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.65, -12, 0, 32), Parent = ligne })
		texte({
			Text = "Les membres Premium gagnent +" .. pourcentage .. " % de revenus.",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(200, 200, 220),
			TextWrapped = true,
			Position = UDim2.fromOffset(12, 40),
			Size = UDim2.new(0.65, -12, 0, 28),
			Parent = ligne,
		})
		-- Une simple étiquette (pas d'achat ici : l'abonnement se prend sur le site de Roblox).
		local etatPremium = texte({
			Text = "",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(0.3, 0, 0, 40),
			Parent = ligne,
		})
		local function majPremium()
			local estPremium = joueur.MembershipType == Enum.MembershipType.Premium
			etatPremium.Text = if estPremium then "✅ Actif" else "💎"
			etatPremium.TextColor3 = if estPremium then Color3.fromRGB(110, 255, 130) else Color3.fromRGB(120, 180, 255)
		end
		majPremium()
		Players.PlayerMembershipChanged:Connect(function(qui)
			if qui == joueur then
				majPremium()
			end
		end)
	end
end

----------------------------------------------------------------------
-- Index : tous les artistes du jeu, découverts ou non
----------------------------------------------------------------------

local fenetreIndex, contenuIndex = creerFenetre("📖 Index des artistes")
fenetreIndexRef = fenetreIndex
fenetreIndex:GetPropertyChangedSignal("Visible"):Connect(surOuverture)

local texteIndex = texte({
	Text = "",
	TextColor3 = THEME.jaune,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(1, 0, 0, 30),
	Parent = contenuIndex,
})

local grilleIndex = creer("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 40),
	Size = UDim2.new(1, 0, 1, -40),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuIndex,
}, {
	-- Une section par casting : un titre (avec la progression), puis la grille de ses artistes.
	creer("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	creer("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
})

afficherIndex = function()
	for _, enfant in grilleIndex:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	local decouverts = inventaire.decouverts or {}
	local total, trouves = 0, 0
	local ordre = 0
	for numeroCasting, casting in Castings do
		local titreSection = texte({
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -12, 0, 24),
			LayoutOrder = numeroCasting * 2 - 1,
			Parent = grilleIndex,
		}, { creer("UITextSizeConstraint", { MaxTextSize = 20 }) })
		local section = creer("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = numeroCasting * 2,
			Parent = grilleIndex,
		}, {
			creer("UIGridLayout", {
				CellSize = UDim2.fromOffset(112, 120),
				CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local trouvesIci = 0
		for _, chance in casting.chances do
			local artiste = Artistes[chance.artiste]
			local rarete = Raretes[artiste.rarete]
			local connu = decouverts[artiste.id] == true
			total += 1
			ordre += 1
			if connu then
				trouves += 1
				trouvesIci += 1
			end
			local carte = creer("Frame", {
				BackgroundColor3 = if connu then THEME.fondClair else Color3.fromRGB(20, 14, 34),
				LayoutOrder = ordre,
				Parent = section,
			}, { arrondi(10), bordure(if connu then rarete.couleur else Color3.fromRGB(60, 60, 70), 2) })
			if connu then
				contourAnime(carte, rarete.ordre)
			end
			creer("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = if connu then artiste.couleur else Color3.fromRGB(40, 40, 50),
				Parent = carte,
			}, { arrondi(17) })
			texte({
				Text = (if artiste.id == Calculs.artisteDuJour() then "⭐ " else "") .. (if connu then artiste.nom else "???"),
				TextWrapped = true,
				Position = UDim2.fromOffset(4, 42),
				Size = UDim2.new(1, -8, 0, 32),
				Parent = carte,
			}, { creer("UITextSizeConstraint", { MaxTextSize = 16 }) })
			texte({
				-- La rareté et la chance de tomber sur cet artiste dans son casting.
				Text = rarete.nom .. " • " .. (string.gsub(tostring(chance.chance), "%.", ",")) .. " %",
				TextColor3 = rarete.couleur,
				Position = UDim2.fromOffset(4, 74),
				Size = UDim2.new(1, -8, 0, 16),
				Parent = carte,
			})
			texte({
				Text = if connu then "+" .. Format.argent(Calculs.revenuArtiste(artiste.id)) .. "/s" else "À découvrir",
				TextColor3 = if connu then THEME.argent else Color3.fromRGB(150, 150, 170),
				Position = UDim2.fromOffset(4, 92),
				Size = UDim2.new(1, -8, 0, 18),
				Parent = carte,
			})
		end
		local complet = trouvesIci == #casting.chances
		-- 🔒 Casting réservé aux joueurs qui ont fait assez de rebirths : on le précise.
		local rebirthsFaits = tonumber(joueur:GetAttribute("Rebirths")) or 0
		local requis = casting.rebirthsRequis or 0
		local verrou = if rebirthsFaits < requis
			then string.format("  🔒 après %d rebirth%s", requis, if requis > 1 then "s" else "")
			else ""
		titreSection.Text = string.format("🎤 %s : %d/%d%s%s", casting.nom, trouvesIci, #casting.chances, if complet then "  ✅" else "", verrou)
		titreSection.TextColor3 = if complet then THEME.argent else THEME.texte
	end
	texteIndex.Text = string.format(
		"Découverts : %d/%d   •   Bonus de collection : +%d %%",
		trouves,
		total,
		math.round(trouves * Config.BONUS_PAR_DECOUVERTE * 100)
	)
end

----------------------------------------------------------------------
-- Rebirth
----------------------------------------------------------------------

local fenetreRebirth, contenuRebirth = creerFenetre("🔁 Rebirth")

local texteRebirth = texte({
	Text = "",
	TextWrapped = true,
	-- Le texte rétrécit sur les petits écrans, sans dépasser la taille 20.
	TextYAlignment = Enum.TextYAlignment.Top,
	Size = UDim2.new(1, 0, 1, -80),
	Parent = contenuRebirth,
})
creer("UITextSizeConstraint", { MaxTextSize = 20, Parent = texteRebirth })

local boutonRebirth = bouton({
	Text = "🔁 FAIRE UN REBIRTH",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.new(0.7, 0, 0, 60),
	BackgroundColor3 = Color3.fromRGB(230, 60, 140),
	Parent = contenuRebirth,
})

local nomBatimentRebirth = Config.REBIRTH_BATIMENT_REQUIS
for _, batiment in Batiments do
	if batiment.id == Config.REBIRTH_BATIMENT_REQUIS then
		nomBatimentRebirth = batiment.nom
	end
end

local confirmationRebirth = false

-- « ≈ 12 min » : le temps pour avoir l'argent du rebirth, au rythme actuel des revenus.
local function tempsRestantRebirth(argent: number, prix: number): string
	local revenu = joueur:GetAttribute("Revenu")
	if argent >= prix or type(revenu) ~= "number" or revenu <= 0 then
		return ""
	end
	local secondes = (prix - argent) / revenu
	if secondes < 60 then
		return "  •  ≈ moins d'1 min"
	elseif secondes < 3600 then
		return string.format("  •  ≈ %d min", math.ceil(secondes / 60))
	elseif secondes < 48 * 3600 then
		return string.format("  •  ≈ %d h %02d", secondes // 3600, math.floor(secondes % 3600 / 60))
	end
	return "  •  ≈ plus de 2 jours"
end

local function majRebirth()
	local rebirths = joueur:GetAttribute("Rebirths")
	local nombre = if type(rebirths) == "number" then rebirths else 0
	local peut = joueur:GetAttribute("PeutRebirth") == true
	local multi = joueur:GetAttribute("Multiplicateur")
	local emplacementsEnPlus = Calculs.emplacementsRebirth(nombre + 1) - Calculs.emplacementsRebirth(nombre)
	local bonusEnPlus = if emplacementsEnPlus > 0 then "\n🎵 +1 emplacement d'artiste" else ""
	for _, casting in Castings do
		if casting.rebirthsRequis == nombre + 1 then
			bonusEnPlus ..= "\n🔓 le " .. casting.nom .. " se débloque"
		end
	end
	local argentBrut = joueur:GetAttribute("Argent")
	local argentActuel = if type(argentBrut) == "number" then argentBrut else 0
	texteRebirth.Text = string.format(
		"Rebirths faits : %d\nBonus de rebirth actuel : x%s\nTous tes bonus réunis : x%s\n\n"
			.. "En faisant un rebirth :\n"
			.. "❌ tu perds ton argent et tes bâtiments\n"
			.. "✅ tu GARDES tous tes artistes et ton index\n"
			.. "⭐ tes revenus passent à x%s pour toujours%s\n\n"
			.. "Conditions : posséder « %s » et avoir %s.\n💰 Ton argent : %s (%d %%)%s",
		nombre,
		tostring(Calculs.bonusRebirth(nombre)),
		Format.nombre(if type(multi) == "number" then multi else 1),
		tostring(Calculs.bonusRebirth(nombre + 1)),
		bonusEnPlus,
		nomBatimentRebirth,
		Format.argent(Calculs.prixRebirth(nombre)),
		Format.argent(argentActuel),
		math.clamp(math.floor(argentActuel / math.max(Calculs.prixRebirth(nombre), 1) * 100), 0, 100),
		tempsRestantRebirth(argentActuel, Calculs.prixRebirth(nombre))
	)
	boutonRebirth.BackgroundColor3 = if peut then Color3.fromRGB(230, 60, 140) else Color3.fromRGB(90, 90, 100)
	if not confirmationRebirth then
		boutonRebirth.Text = if peut then "🔁 FAIRE UN REBIRTH" else "🔒 " .. Format.argent(Calculs.prixRebirth(nombre)) .. " requis"
	end
end
joueur:GetAttributeChangedSignal("Rebirths"):Connect(majRebirth)
joueur:GetAttributeChangedSignal("PeutRebirth"):Connect(majRebirth)
joueur:GetAttributeChangedSignal("Multiplicateur"):Connect(majRebirth)
-- L'argent change sans arrêt : on ne met la fenêtre à jour que quand elle est ouverte.
joueur:GetAttributeChangedSignal("Argent"):Connect(function()
	if fenetreRebirth.Visible then
		majRebirth()
	end
end)
fenetreRebirth:GetPropertyChangedSignal("Visible"):Connect(majRebirth)
majRebirth()

boutonRebirth.Activated:Connect(function()
	rebond(boutonRebirth)
	if joueur:GetAttribute("PeutRebirth") ~= true then
		local rebirths = joueur:GetAttribute("Rebirths")
		local prix = Calculs.prixRebirth(if type(rebirths) == "number" then rebirths else 0)
		afficherNotification("🔒 Il faut « " .. nomBatimentRebirth .. " » et " .. Format.argent(prix) .. ".")
		return
	end
	if not confirmationRebirth then
		-- Il faut cliquer une 2e fois pour confirmer.
		confirmationRebirth = true
		boutonRebirth.Text = "Clique encore pour confirmer !"
		task.delay(4, function()
			confirmationRebirth = false
			majRebirth()
		end)
		return
	end
	confirmationRebirth = false
	remoteRebirth:FireServer()
	fenetreRebirth.Visible = false
end)

----------------------------------------------------------------------
-- Codes promo
----------------------------------------------------------------------

local fenetreCodes, contenuCodes = creerFenetre("🎟️ Codes")

texte({
	Text = "Entre un code pour recevoir une récompense !",
	TextColor3 = Color3.fromRGB(200, 200, 220),
	Size = UDim2.new(1, 0, 0, 30),
	Parent = contenuCodes,
})

local champCode = creer("TextBox", {
	PlaceholderText = "Écris ton code ici",
	Text = "",
	ClearTextOnFocus = false,
	Font = THEME.police,
	TextScaled = true,
	TextColor3 = Color3.new(0, 0, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 50),
	Size = UDim2.new(0.8, 0, 0, 50),
	Parent = contenuCodes,
}, { arrondi(10) })

local boutonCode = bouton({
	Text = "Valider",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 115),
	Size = UDim2.new(0.5, 0, 0, 50),
	BackgroundColor3 = Color3.fromRGB(60, 160, 80),
	Parent = contenuCodes,
})

local resultatCode = texte({
	Text = "",
	TextWrapped = true,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 178),
	Size = UDim2.new(0.9, 0, 0, 50),
	Parent = contenuCodes,
}, { creer("UITextSizeConstraint", { MaxTextSize = 24 }) })

local codeEnCours = false
local function validerCode()
	if codeEnCours or champCode.Text == "" then
		return
	end
	rebond(boutonCode)
	codeEnCours = true
	local ok, message = pcall(function()
		return remoteUtiliserCode:InvokeServer(champCode.Text)
	end)
	resultatCode.Text = if ok and type(message) == "string" then message else "Erreur, réessaie."
	codeEnCours = false
end
boutonCode.Activated:Connect(validerCode)
-- Appuyer sur Entrée dans la case valide aussi le code.
champCode.FocusLost:Connect(function(entreeAppuyee)
	if entreeAppuyee then
		validerCode()
	end
end)

----------------------------------------------------------------------
-- Objectifs
----------------------------------------------------------------------

local fenetreObjectifs, contenuObjectifs = creerFenetre("🎯 Objectifs")

local listeObjectifs = creer("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuObjectifs,
}, {
	creer("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local texteObjectif: { [string]: string } = {}
for _, objectif in Objectifs do
	texteObjectif[objectif.id] = objectif.texte
end

local function afficherObjectifs()
	local ok, liste = pcall(function()
		return remoteObtenirObjectifs:InvokeServer()
	end)
	if not ok or type(liste) ~= "table" then
		return
	end
	for _, enfant in listeObjectifs:GetChildren() do
		if enfant:IsA("GuiObject") then
			enfant:Destroy()
		end
	end
	-- 📅 En haut : quand arrivent les prochaines quêtes du jour (elles changent à minuit UTC, comme sur le serveur).
	local resteJour = 86400 - math.floor(workspace:GetServerTimeNow()) % 86400
	texte({
		Text = string.format("📅 Nouvelles quêtes du jour dans %d h %02d min", resteJour // 3600, (resteJour % 3600) // 60),
		TextColor3 = Color3.fromRGB(170, 200, 255),
		Size = UDim2.new(1, -12, 0, 22),
		LayoutOrder = -10000,
		Parent = listeObjectifs,
	}, { creer("UITextSizeConstraint", { MaxTextSize = 18 }) })
	for ordre, infos in liste do
		local termine = infos.progres >= infos.cible
		-- Les objectifs à réclamer en premier, ceux déjà réclamés à la fin.
		-- Les quêtes du jour passent avant les objectifs normaux.
		local rang = if infos.reclame then 1000 + ordre elseif termine then ordre - 1000 else ordre
		if infos.quotidien and not infos.reclame then
			rang -= 2000
		end
		local ligne = creer("Frame", {
			Size = UDim2.new(1, -12, 0, 60),
			BackgroundColor3 = if infos.reclame
				then Color3.fromRGB(35, 50, 40)
				elseif infos.quotidien then Color3.fromRGB(45, 60, 95)
				else THEME.fondClair,
			LayoutOrder = rang,
			Parent = listeObjectifs,
		}, { arrondi(10) })
		texte({
			Text = if infos.quotidien then "📅 " .. tostring(infos.texte) else (texteObjectif[infos.id] or infos.id),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true, -- Sur petit écran, le texte passe sur deux lignes au lieu de rétrécir.
			Position = UDim2.fromOffset(12, 4),
			Size = UDim2.new(0.68, -12, 0, 32),
			Parent = ligne,
		}, { creer("UITextSizeConstraint", { MaxTextSize = 22 }) })
		texte({
			Text = string.format("%s / %s   •   🎁 %s", Format.nombre(infos.progres), Format.nombre(infos.cible), Format.argent(infos.recompense)),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = THEME.jaune,
			Position = UDim2.fromOffset(12, 37),
			Size = UDim2.new(0.68, -12, 0, 19),
			Parent = ligne,
		})
		local action = bouton({
			Text = if infos.reclame then "✅" elseif termine then "Réclamer" else "En cours",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.28, 0, 0, 42),
			BackgroundColor3 = if termine and not infos.reclame then Color3.fromRGB(60, 160, 80) else Color3.fromRGB(80, 80, 95),
			Parent = ligne,
		})
		if termine and not infos.reclame then
			action.Activated:Connect(function()
				rebond(action)
				local okReclame, message = pcall(function()
					return remoteReclamerObjectif:InvokeServer(infos.id)
				end)
				if okReclame and type(message) == "string" then
					afficherNotification(message)
				end
				afficherObjectifs()
			end)
		end
	end
end

-- Tant que la fenêtre est ouverte, on rafraîchit l'avancement toutes les 2 secondes.
fenetreObjectifs:GetPropertyChangedSignal("Visible"):Connect(function()
	if not fenetreObjectifs.Visible then
		return
	end
	afficherObjectifs()
	task.spawn(function()
		while fenetreObjectifs.Visible do
			task.wait(2)
			if fenetreObjectifs.Visible then
				afficherObjectifs()
			end
		end
	end)
end)

----------------------------------------------------------------------
-- Options
----------------------------------------------------------------------

local fenetreOptions, contenuOptionsCadre = creerFenetre("⚙️ Options")
-- La fenêtre défile, car les statistiques sont sous les options.
local contenuOptions = creer("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuOptionsCadre,
}, {
	creer("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- 📨 Inviter des amis (en haut des options) : chaque ami présent donne un bonus de revenus.
local boutonInviter = bouton({
	Text = "📨 Inviter des amis (+" .. math.round(Config.BONUS_PAR_AMI * 100) .. " % chacun)",
	Size = UDim2.new(1, -12, 0, 46),
	BackgroundColor3 = Color3.fromRGB(60, 130, 230),
	LayoutOrder = -1,
	Parent = contenuOptions,
})
boutonInviter.Activated:Connect(function()
	rebond(boutonInviter)
	-- Roblox peut refuser (compte limité, Studio…) : on vérifie, et tout est protégé par pcall.
	local okVerif, peut = pcall(function()
		return SocialService:CanSendGameInviteAsync(joueur)
	end)
	if okVerif and peut then
		pcall(function()
			SocialService:PromptGameInvite(joueur)
		end)
	else
		afficherNotification("📨 Les invitations ne sont pas disponibles ici.")
	end
end)

-- Les autres scripts du joueur (Suiveurs, Guide) lisent ces attributs.
-- Ils ne changent que ton écran (rien pour les autres), et le serveur les garde dans ta sauvegarde.
local remoteReglerOption = Remotes:WaitForChild("ReglerOption") :: RemoteEvent
local OPTIONS = {
	{ attribut = "OptionSons", texte = "🔊 Sons et musique" },
	{ attribut = "OptionGuide", texte = "👉 Flèche guide" },
	{ attribut = "OptionAutresArtistes", texte = "👥 Artistes des autres joueurs" },
	{ attribut = "OptionConcerts", texte = "🎤 Concerts sur la scène" },
	{ attribut = "OptionNeige", texte = "❄️ Neige (en hiver)" },
	{ attribut = "OptionFeux", texte = "🎆 Feux d'artifice (jours de fête)" },
}

local function optionActive(attribut: string): boolean
	return joueur:GetAttribute(attribut) ~= false
end

for ordre, option in OPTIONS do
	local ligne = creer("Frame", {
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = THEME.fondClair,
		LayoutOrder = ordre,
		Parent = contenuOptions,
	}, { arrondi(10) })
	texte({
		Text = option.texte,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -120, 1, -12),
		Parent = ligne,
	})
	local interrupteur = bouton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(90, 34),
		Parent = ligne,
	})
	local function maj()
		local active = optionActive(option.attribut)
		interrupteur.Text = if active then "OUI" else "NON"
		interrupteur.BackgroundColor3 = if active then Color3.fromRGB(60, 160, 80) else Color3.fromRGB(170, 60, 60)
	end
	interrupteur.Activated:Connect(function()
		rebond(interrupteur)
		local active = not optionActive(option.attribut)
		joueur:SetAttribute(option.attribut, active)
		remoteReglerOption:FireServer(option.attribut, active)
	end)
	joueur:GetAttributeChangedSignal(option.attribut):Connect(maj)
	maj()
end

-- 🤖 La vente automatique (réglée sur le serveur, car elle change les auditions).
local remoteReglerVenteAuto = Remotes:WaitForChild("ReglerVenteAuto") :: RemoteEvent
local NIVEAUX_VENTE_AUTO = { [0] = "NON", [1] = "Communs", [2] = "+ Peu communs" }
do
	local ligne = creer("Frame", {
		Size = UDim2.new(1, -12, 0, 46),
		BackgroundColor3 = THEME.fondClair,
		LayoutOrder = 50,
		Parent = contenuOptions,
	}, { arrondi(10) })
	texte({
		Text = "🤖 Vente auto des doublons",
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -170, 1, -12),
		Parent = ligne,
	})
	local choix = bouton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(150, 34),
		Parent = ligne,
	})
	local function niveauActuel(): number
		local niveau = joueur:GetAttribute("VenteAuto")
		return if type(niveau) == "number" then niveau else 0
	end
	local function maj()
		local niveau = niveauActuel()
		choix.Text = NIVEAUX_VENTE_AUTO[niveau] or "NON"
		choix.BackgroundColor3 = if niveau > 0 then Color3.fromRGB(60, 160, 80) else Color3.fromRGB(170, 60, 60)
	end
	choix.Activated:Connect(function()
		rebond(choix)
		remoteReglerVenteAuto:FireServer((niveauActuel() + 1) % 3)
	end)
	joueur:GetAttributeChangedSignal("VenteAuto"):Connect(maj)
	maj()
end

-- ❓ Un petit guide, tout en bas de la fenêtre Options.
do
	texte({
		Text = "❓ Comment jouer",
		TextColor3 = THEME.jaune,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = 200,
		Parent = contenuOptions,
	})
	local lignes = {
		"🏗️ Marche sur les boutons verts pour construire ton label : chaque bâtiment rapporte de l'argent pour toujours.",
		"🎤 Approche une machine de casting pour faire une audition : tu signes un artiste au hasard.",
		"🎵 Équipe tes meilleurs artistes (🎵 Artistes) : seuls les artistes équipés rapportent.",
		"✨ " .. Config.FUSION_NOMBRE .. " exemplaires du même artiste = 1 artiste doré, bien plus fort.",
		"📣 Clique sur Promouvoir pour gagner de l'argent tout de suite, surtout pendant les frénésies 🔥.",
		"🔁 Quand ton label est grand, fais un Rebirth : tu recommences, mais tes revenus sont plus forts pour toujours.",
		"🎯 N'oublie pas les objectifs, les quêtes du jour, le cadeau 🎁 et la roue 🎡 : ils sont gratuits !",
	}
	if UserInputService.KeyboardEnabled then
		table.insert(lignes, "⌨️ Touches : E = audition, R = triple audition, F = audition auto, P = Promouvoir, 1 à 7 = menus, H = cacher l'interface (photo).")
	elseif UserInputService.GamepadEnabled then
		table.insert(lignes, "🎮 Manette : X = audition, Y = triple audition, B = audition auto, R1 = Promouvoir.")
	end
	texte({
		Text = table.concat(lignes, "\n\n"),
		TextScaled = false,
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(210, 210, 230),
		Size = UDim2.new(1, -12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 201,
		Parent = contenuOptions,
	})
end

-- 📊 Les statistiques du joueur, sous les options.
texte({
	Text = "📊 Tes statistiques",
	TextColor3 = THEME.jaune,
	Size = UDim2.new(1, 0, 0, 34),
	LayoutOrder = 100,
	Parent = contenuOptions,
})
local texteStats = texte({
	Text = "",
	TextScaled = false,
	TextSize = 18,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	-- La hauteur s'adapte au texte (le détail du multiplicateur peut prendre plusieurs lignes).
	Size = UDim2.new(1, -12, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 101,
	Parent = contenuOptions,
})
local function stat(nom: string): number
	local valeur = joueur:GetAttribute(nom)
	return if type(valeur) == "number" then valeur else 0
end
local NOMBRE_TOTAL_ARTISTES = 0
for _ in Artistes do
	NOMBRE_TOTAL_ARTISTES += 1
end

local function majStats()
	local minutes = stat("StatTemps")
	local detail = joueur:GetAttribute("DetailMultiplicateur")
	local distinction = joueur:GetAttribute("Distinction")
	-- 🏆 Castings dont tous les artistes sont découverts.
	local decouverts = inventaire.decouverts or {}
	local collectionsCompletes = 0
	for _, casting in Castings do
		local complet = true
		for _, chance in casting.chances do
			if not decouverts[chance.artiste] then
				complet = false
				break
			end
		end
		if complet then
			collectionsCompletes += 1
		end
	end
	-- ⭐ L'artiste qui rapporte le plus (doré compris).
	local meilleurArtiste = "aucun pour l'instant"
	local meilleurRevenu = -1
	for _, possede in inventaire.artistes do
		local revenu = Calculs.revenuArtiste(possede.id, possede.dore == true)
		if revenu > meilleurRevenu then
			meilleurRevenu = revenu
			meilleurArtiste = Calculs.nomArtiste(possede.id, possede.dore == true) .. " (+" .. Format.argent(revenu) .. "/s)"
		end
	end
	texteStats.Text = string.format(
		"✖️ Multiplicateur x%s : %s\n💵 Argent gagné au total : %s%s\n📖 Artistes découverts : %d/%d\n🏆 Collections complètes : %d/%d\n⭐ Meilleur artiste : %s\n📅 Jours de suite : %d\n🎤 Auditions : %s\n✨ Fusions dorées : %s\n📣 Clics sur Promouvoir : %s\n🎤 Concerts réussis : %s\n🔥 Record de frénésie : %s clics\n💰 Artistes vendus : %s\n⏱️ Temps de jeu : %d h %02d min",
		string.format("%.1f", math.max(stat("Multiplicateur"), 1)),
		if type(detail) == "string" then detail else "",
		Format.argent(stat("StatTotalGagne")),
		if type(distinction) == "string" and distinction ~= "" then " (" .. distinction .. ")" else "",
		stat("StatDecouverts"),
		NOMBRE_TOTAL_ARTISTES,
		collectionsCompletes,
		#Castings,
		meilleurArtiste,
		stat("StatSerie"),
		Format.nombre(stat("StatAuditions")),
		Format.nombre(stat("StatFusions")),
		Format.nombre(stat("StatClics")),
		Format.nombre(stat("StatConcerts")),
		Format.nombre(stat("StatRecordFrenesie")),
		Format.nombre(stat("StatVentes")),
		minutes // 60,
		minutes % 60
	)
end
for _, nom in { "StatTotalGagne", "Distinction", "StatAuditions", "StatFusions", "StatClics", "StatConcerts", "StatRecordFrenesie", "StatVentes", "StatTemps", "StatSerie", "StatDecouverts", "DetailMultiplicateur" } do
	joueur:GetAttributeChangedSignal(nom):Connect(majStats)
end
majStats()
-- Quand l'inventaire arrive (nouvelles découvertes), les collections complètes changent aussi.
do
	local afficherIndexSeul = afficherIndex
	afficherIndex = function()
		afficherIndexSeul()
		majStats()
	end
end

----------------------------------------------------------------------
-- Écran de bienvenue (seulement pour les nouveaux joueurs)
----------------------------------------------------------------------

local function afficherBienvenue()
	local fond = creer("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		ZIndex = 30,
		Parent = ecran,
	})
	local panneau = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.7),
		BackgroundColor3 = THEME.fond,
		ZIndex = 31,
		Parent = fond,
	}, {
		arrondi(20),
		bordure(THEME.accent, 3),
		creer("UISizeConstraint", { MaxSize = Vector2.new(620, 480), MinSize = Vector2.new(300, 320) }),
	})
	texte({
		Text = "🎵 Bienvenue dans ton label !",
		TextColor3 = THEME.jaune,
		ZIndex = 32,
		Position = UDim2.new(0.05, 0, 0, 14),
		Size = UDim2.new(0.9, 0, 0, 44),
		Parent = panneau,
	})
	-- Sur téléphone, il n'y a pas de clavier : on parle du bouton à toucher.
	local clavier = UserInputService.KeyboardEnabled
	local manette = UserInputService.GamepadEnabled
	local etapes = {
		"🏗️ Marche sur les boutons verts pour construire ton empire, du garage jusqu'au stade.",
		"🎤 Passe des auditions aux castings ("
			.. (if clavier then "touche E" elseif manette then "bouton X" else "touche le bouton qui apparaît")
			.. ") pour signer des artistes au hasard.",
		"⭐ Tes artistes te suivent et rapportent de l'argent. Clique sur 🎤 PROMOUVOIR"
			.. (if clavier then " (ou touche P)" elseif manette then " (ou R1)" else "")
			.. " pour en gagner encore plus !",
		"🔁 Avec le stade, fais un rebirth : tu recommences, mais tu gagnes beaucoup plus !",
	}
	for numero, etape in etapes do
		texte({
			Text = etape,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 32,
			Position = UDim2.new(0.06, 0, 0.17 + (numero - 1) * 0.16, 0),
			Size = UDim2.new(0.88, 0, 0.14, 0),
			Parent = panneau,
		})
	end
	local partir = bouton({
		Text = "C'est parti ! 🚀",
		ZIndex = 32,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(0.55, 0, 0, 56),
		BackgroundColor3 = Color3.fromRGB(60, 160, 80),
		Parent = panneau,
	})
	rebond(panneau)
	partir.Activated:Connect(function()
		fond:Destroy()
	end)
end

-- 📰 La fenêtre « Quoi de neuf ? » pour les anciens joueurs après une mise à jour.
local function afficherNouveautes()
	local fond = creer("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		ZIndex = 30,
		Parent = ecran,
	})
	local panneau = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.7),
		BackgroundColor3 = THEME.fond,
		ZIndex = 31,
		Parent = fond,
	}, {
		arrondi(20),
		bordure(THEME.jaune, 3),
		creer("UISizeConstraint", { MaxSize = Vector2.new(620, 480), MinSize = Vector2.new(300, 320) }),
	})
	texte({
		Text = "📰 Quoi de neuf ? (version " .. Config.VERSION .. ")",
		TextColor3 = THEME.jaune,
		ZIndex = 32,
		Position = UDim2.new(0.05, 0, 0, 14),
		Size = UDim2.new(0.9, 0, 0, 40),
		Parent = panneau,
	})
	local nombre = math.max(#Config.NOUVEAUTES, 1)
	for numero, ligne in Config.NOUVEAUTES do
		texte({
			Text = ligne,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 32,
			Position = UDim2.new(0.06, 0, 0.16 + (numero - 1) * 0.64 / nombre, 0),
			Size = UDim2.new(0.88, 0, 0.6 / nombre, 0),
			Parent = panneau,
		})
	end
	local fermer = bouton({
		Text = "Super ! 🎵",
		ZIndex = 32,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(0.5, 0, 0, 52),
		BackgroundColor3 = Color3.fromRGB(60, 160, 80),
		Parent = panneau,
	})
	rebond(panneau)
	fermer.Activated:Connect(function()
		fond:Destroy()
	end)
end

task.spawn(function()
	-- Le serveur indique si on est nouveau juste après le chargement de la sauvegarde.
	local debut = os.clock()
	while joueur:GetAttribute("NouveauJoueur") == nil and os.clock() - debut < 20 do
		task.wait(0.5)
	end
	if joueur:GetAttribute("NouveauJoueur") == true then
		afficherBienvenue()
	elseif joueur:GetAttribute("AfficherNouveautes") == true and #Config.NOUVEAUTES > 0 then
		afficherNouveautes()
	end
end)

----------------------------------------------------------------------
-- Sons et effets
----------------------------------------------------------------------

local function jouerSon(id: string, volume: number?)
	if id == "" or not optionActive("OptionSons") then
		return
	end
	local son = Instance.new("Sound")
	son.SoundId = id
	son.Volume = volume or 0.6
	son.Parent = SoundService
	son.Ended:Once(function()
		son:Destroy()
	end)
	son:Play()
	task.delay(15, function()
		if son.Parent then
			son:Destroy()
		end
	end)
end

do
	-- 🔊 Un petit son quand une frénésie commence et quand le concert du serveur est réussi.
	workspace:GetAttributeChangedSignal("FinFrenesie"):Connect(function()
		local fin = workspace:GetAttribute("FinFrenesie")
		if type(fin) == "number" and fin > workspace:GetServerTimeNow() then
			jouerSon(Config.SONS.FRENESIE)
		end
	end)

	local clicsAvant = tonumber(workspace:GetAttribute("ConcertClics")) or 0
	workspace:GetAttributeChangedSignal("ConcertClics"):Connect(function()
		local clics = tonumber(workspace:GetAttribute("ConcertClics")) or 0
		local objectif = math.max(1, tonumber(workspace:GetAttribute("ConcertObjectif")) or 1)
		-- Même règle que la barre du concert : elle repart à zéro alors qu'elle était bien remplie.
		if clics < clicsAvant and clicsAvant >= objectif * 0.5 then
			jouerSon(Config.SONS.CONCERT)
		end
		clicsAvant = clics
	end)
end

if Config.SONS.MUSIQUE_DE_FOND ~= "" then
	local musique = Instance.new("Sound")
	musique.Name = "MusiqueDeFond"
	musique.SoundId = Config.SONS.MUSIQUE_DE_FOND
	musique.Looped = true
	musique.Volume = 0.3
	musique.Parent = SoundService
	musique:Play()
	joueur:GetAttributeChangedSignal("OptionSons"):Connect(function()
		musique.Volume = if optionActive("OptionSons") then 0.3 else 0
	end)
end

-- Un grand texte qui apparaît au milieu de l'écran (pour les grands moments).
local function grandTexte(message: string, couleur: Color3)
	local etiquette = texte({
		Text = message,
		TextColor3 = couleur,
		TextStrokeTransparency = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromScale(0.8, 0.15),
		ZIndex = 20,
		Parent = ecran,
	})
	local echelle = creer("UIScale", { Scale = 0, Parent = etiquette })
	TweenService:Create(echelle, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.2, function()
		local fondu = TweenService:Create(etiquette, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
		fondu.Completed:Once(function()
			etiquette:Destroy()
		end)
		fondu:Play()
	end)
end

-- 💸 Une petite pluie de billets jaillit du panneau d'argent (récompenses).
local BILLETS = { "💵", "💰", "💸", "🪙" }
local function pluieDeBillets()
	for _ = 1, 8 do
		local billet = texte({
			Text = BILLETS[math.random(#BILLETS)],
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.random(-40, 40), 0, 44),
			Size = UDim2.fromOffset(32, 32),
			Rotation = math.random(-30, 30),
			ZIndex = 5,
			Parent = ecran,
		})
		local cible = UDim2.new(0.5, math.random(-180, 180), 0, math.random(110, 200))
		local vol = TweenService:Create(billet, TweenInfo.new(0.9 + math.random() * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = cible,
			Rotation = math.random(-180, 180),
			TextTransparency = 1,
		})
		vol.Completed:Once(function()
			billet:Destroy()
		end)
		vol:Play()
	end
	rebond(panneauArgent)
end

remoteEffet.OnClientEvent:Connect(function(nom, details)
	if nom == "achat" then
		jouerSon(Config.SONS.ACHAT)
	elseif nom == "recompense" then
		jouerSon(Config.SONS.ACHAT)
		pluieDeBillets()
	elseif nom == "rebirth" then
		jouerSon(Config.SONS.REBIRTH)
		grandTexte("🔁 REBIRTH " .. tostring(details) .. " !", Color3.fromRGB(255, 90, 180))
	elseif nom == "fusion" then
		jouerSon(Config.SONS.AUDITION_RARE)
		grandTexte("✨ FUSION DORÉE !", OR)
	elseif nom == "distinction" then
		jouerSon(Config.SONS.REBIRTH)
		grandTexte(tostring(details) .. " !", OR)
	elseif nom == "journalier" then
		jouerSon(Config.SONS.ACHAT)
		grandTexte("🎁 JOUR " .. tostring(details) .. " !", Color3.fromRGB(110, 255, 130))
	end
end)

----------------------------------------------------------------------
-- Boutons du menu (à gauche)
----------------------------------------------------------------------

-- Sur un écran tactile sans clavier (téléphone, tablette), le menu est compact :
-- des boutons carrés avec juste l'emoji, sur 2 colonnes, en haut à gauche
-- (pour ne pas gêner le joystick en bas à gauche).
local modeTactile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local menu = creer("Frame", {
	AnchorPoint = if modeTactile then Vector2.new(0, 0) else Vector2.new(0, 0.5),
	Position = if modeTactile then UDim2.fromOffset(12, 50) else UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(if modeTactile then 112 else 150, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	if modeTactile
		then creer("UIGridLayout", {
			CellSize = UDim2.fromOffset(52, 52),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		else creer("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local BOUTONS_MENU = {
	{ texte = "🎵 Artistes", couleur = THEME.accent, fenetre = fenetreInventaire },
	{ texte = "🎯 Objectifs", couleur = Color3.fromRGB(40, 170, 170), fenetre = fenetreObjectifs },
	{ texte = "📖 Index", couleur = Color3.fromRGB(60, 130, 230), fenetre = fenetreIndex },
	{ texte = "🔁 Rebirth", couleur = Color3.fromRGB(230, 60, 140), fenetre = fenetreRebirth },
	{ texte = "🛒 Boutique", couleur = Color3.fromRGB(230, 150, 30), fenetre = fenetreBoutique },
	{ texte = "🎟️ Codes", couleur = Color3.fromRGB(60, 160, 80), fenetre = fenetreCodes },
	{ texte = "⚙️ Options", couleur = Color3.fromRGB(110, 110, 130), fenetre = fenetreOptions },
}

local boutonsMenu: { TextButton } = {}
for ordre, infos in BOUTONS_MENU do
	local b = bouton({
		-- En mode compact, on ne garde que l'emoji (le premier mot).
		Text = if modeTactile then (string.match(infos.texte, "^(%S+)") or infos.texte) else infos.texte,
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = infos.couleur,
		LayoutOrder = ordre,
		Parent = menu,
	})
	b.Activated:Connect(function()
		rebond(b)
		basculerFenetre(infos.fenetre)
	end)
	boutonsMenu[ordre] = b
	-- Sur ordinateur, un petit chiffre rappelle le raccourci clavier.
	if not modeTactile then
		texte({
			Text = tostring(ordre),
			TextColor3 = Color3.new(1, 1, 1),
			TextTransparency = 0.35,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 4, 0.5, 0),
			Size = UDim2.fromOffset(14, 16),
			Parent = b,
		})
	end
end

-- ⌨️ Raccourcis clavier : les touches 1 à 7 ouvrent les fenêtres du menu, dans l'ordre.
local TOUCHES_CHIFFRES = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
}
UserInputService.InputBegan:Connect(function(entree, dejaUtilisee)
	-- `dejaUtilisee` est vrai quand on écrit dans le chat ou dans la case des codes promo
	-- (on vérifie aussi la case de texte active, par sécurité).
	if dejaUtilisee or UserInputService:GetFocusedTextBox() then
		return
	end
	local numero = table.find(TOUCHES_CHIFFRES, entree.KeyCode)
	local infos = numero and BOUTONS_MENU[numero]
	if infos then
		basculerFenetre(infos.fenetre)
		local b = boutonsMenu[numero]
		if b then
			rebond(b)
		end
	end
end)

-- Si l'écran est petit, on rétrécit le menu pour qu'il tienne.
local echelleMenu = creer("UIScale", { Parent = menu })
local function adapterMenu()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local hauteurNaturelle = math.max(menu.AbsoluteSize.Y / echelleMenu.Scale, 1)
	-- En mode tactile, le menu doit s'arrêter avant le bas de l'écran (le joystick).
	local hauteurDisponible = if modeTactile then camera.ViewportSize.Y * 0.62 - 50 else camera.ViewportSize.Y - 140
	echelleMenu.Scale = math.clamp(hauteurDisponible / hauteurNaturelle, if modeTactile then 0.7 else 0.55, 1)
end
task.defer(adapterMenu)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(adapterMenu)
end

-- Des petits points rouges sur les boutons du menu quand il y a quelque chose à faire.
local function pastille(rangDansLeMenu: number, estVisible: () -> boolean, attributs: { string })
	local point = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = THEME.rouge,
		Visible = false,
		ZIndex = 3,
		Parent = boutonsMenu[rangDansLeMenu],
	}, { arrondi(8), bordure(Color3.new(1, 1, 1), 2) })
	local function maj()
		point.Visible = estVisible()
	end
	for _, attribut in attributs do
		joueur:GetAttributeChangedSignal(attribut):Connect(maj)
	end
	maj()
end

pastille(2, function()
	local n = joueur:GetAttribute("ObjectifsAReclamer")
	return type(n) == "number" and n > 0
end, { "ObjectifsAReclamer" })

pastille(4, function()
	return joueur:GetAttribute("PeutRebirth") == true
end, { "PeutRebirth" })

-- Quand un nouvel objectif devient réclamable : un message et le bouton 🎯 rebondit.
do
	local precedent = joueur:GetAttribute("ObjectifsAReclamer")
	joueur:GetAttributeChangedSignal("ObjectifsAReclamer"):Connect(function()
		local nombre = joueur:GetAttribute("ObjectifsAReclamer")
		if type(nombre) == "number" and type(precedent) == "number" and nombre > precedent then
			afficherNotification("🎯 Objectif terminé ! Ouvre 🎯 Objectifs pour réclamer ta récompense.")
			jouerSon(Config.SONS.ACHAT, 0.4)
			rebond(boutonsMenu[2])
		end
		precedent = nombre
	end)
end

-- Quand le rebirth devient possible : un message et le bouton 🔁 rebondit
-- (au plus une fois toutes les 2 minutes, si l'argent passe juste au-dessus et en dessous du prix).
do
	local precedent = joueur:GetAttribute("PeutRebirth") == true
	local dernierMessage = -math.huge
	joueur:GetAttributeChangedSignal("PeutRebirth"):Connect(function()
		local peut = joueur:GetAttribute("PeutRebirth") == true
		if peut and not precedent and os.clock() - dernierMessage > 120 then
			dernierMessage = os.clock()
			local raccourci = if modeTactile then "" else " (touche 4)"
			afficherNotification("🔁 Rebirth disponible ! Ouvre 🔁 Rebirth" .. raccourci .. " pour tes revenus x" .. tostring(Calculs.bonusRebirth((tonumber(joueur:GetAttribute("Rebirths")) or 0) + 1)) .. ".")
			jouerSon(Config.SONS.ACHAT, 0.5)
			rebond(boutonsMenu[4])
		end
		precedent = peut
	end)
end

-- 🎁 Le bouton des cadeaux de temps de jeu (à droite de l'écran).
local remoteReclamerCadeau = Remotes:WaitForChild("ReclamerCadeau") :: RemoteEvent
local boutonCadeau = bouton({
	Text = "🎁",
	Visible = false,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.fromOffset(130, 64),
	BackgroundColor3 = Color3.fromRGB(90, 90, 110),
	Parent = ecran,
})
bordure(Color3.new(1, 1, 1), 2).Parent = boutonCadeau
boutonCadeau.Activated:Connect(function()
	rebond(boutonCadeau)
	remoteReclamerCadeau:FireServer()
end)
task.spawn(function()
	while true do
		task.wait(0.1)
		local debut = joueur:GetAttribute("DebutSession")
		local ouverts = joueur:GetAttribute("CadeauxOuverts")
		local palier = if type(ouverts) == "number" then Config.CADEAUX_MINUTES[ouverts + 1] else nil
		if type(debut) ~= "number" or not palier then
			boutonCadeau.Visible = false
			continue
		end
		boutonCadeau.Visible = true
		local reste = debut + palier * 60 - workspace:GetServerTimeNow()
		if reste > 0 then
			boutonCadeau.Text = "🎁 " .. Format.duree(reste)
			boutonCadeau.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
		else
			boutonCadeau.Text = "🎁 Ouvrir !"
			boutonCadeau.BackgroundColor3 = Color3.fromRGB(60, 160, 80)
			-- Le bouton « respire » pour attirer l'œil.
			local echelle = boutonCadeau:FindFirstChildOfClass("UIScale") or creer("UIScale", { Parent = boutonCadeau })
			echelle.Scale = 1 + math.abs(math.sin(os.clock() * 3)) * 0.08
		end
	end
end)

do
	-- 🎡 ROUE DE LA CHANCE : un tour gratuit toutes les quelques heures (bouton sous le cadeau).
	local remoteTournerRoue = Remotes:WaitForChild("TournerRoue") :: RemoteFunction
	local boutonRoue = bouton({
		Text = "🎡",
		Visible = Config.ROUE_HEURES > 0 and #Config.ROUE_LOTS > 0,
		AnchorPoint = Vector2.new(1, 0.5),
		-- Sur téléphone, au-dessus du cadeau : en dessous, il gênerait le bouton de saut (en bas à droite).
		Position = UDim2.new(1, -12, 0.5, if modeTactile then -74 else 74),
		Size = UDim2.fromOffset(130, 64),
		BackgroundColor3 = Color3.fromRGB(90, 90, 110),
		Parent = ecran,
	})
	bordure(Color3.new(1, 1, 1), 2).Parent = boutonRoue

	local panneauRoue = creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(380, 150),
		BackgroundColor3 = THEME.fond,
		Visible = false,
		ZIndex = 20,
		Parent = ecran,
	}, { arrondi(18), bordure(OR, 3) })
	texte({
		Text = "🎡 Roue de la chance",
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(1, -24, 0, 34),
		ZIndex = 21,
		Parent = panneauRoue,
	})
	local texteLot = texte({
		Text = "",
		TextColor3 = OR,
		Position = UDim2.new(0, 12, 0, 56),
		Size = UDim2.new(1, -24, 0, 70),
		ZIndex = 21,
		Parent = panneauRoue,
	})

	local function resteRoue(): number
		local prochaine = joueur:GetAttribute("ProchaineRoue")
		return if type(prochaine) == "number" then prochaine - workspace:GetServerTimeNow() else 0
	end

	local function dureeLongue(secondes: number): string
		if secondes >= 3600 then
			return string.format("%d h %02d", secondes // 3600, math.floor(secondes % 3600 / 60))
		end
		return Format.duree(secondes)
	end

	local function toursAchetes(): number
		local tours = joueur:GetAttribute("ToursRoue")
		return if type(tours) == "number" then tours else 0
	end

	local roueEnCours = false
	boutonRoue.Activated:Connect(function()
		rebond(boutonRoue)
		if roueEnCours then
			return
		end
		local reste = resteRoue()
		if reste > 0 and toursAchetes() <= 0 then
			afficherNotification("🎡 Prochain tour gratuit dans " .. dureeLongue(reste) .. ".")
			-- Si le produit existe, on propose d'acheter un tour tout de suite.
			if Config.PRODUITS.TOUR_DE_ROUE ~= 0 then
				MarketplaceService:PromptProductPurchase(joueur, Config.PRODUITS.TOUR_DE_ROUE)
			end
			return
		end
		roueEnCours = true
		local ok, numero = pcall(function()
			return remoteTournerRoue:InvokeServer()
		end)
		if not ok or type(numero) ~= "number" or not Config.ROUE_LOTS[numero] then
			roueEnCours = false
			afficherNotification("🎡 La roue n'est pas disponible pour l'instant.")
			return
		end
		-- La roue défile de plus en plus lentement, puis s'arrête sur le lot gagné.
		local lots = Config.ROUE_LOTS
		local etapes = 24
		panneauRoue.Visible = true
		rebond(panneauRoue)
		for etape = 0, etapes do
			local index = ((numero - 1 - (etapes - etape)) % #lots) + 1
			texteLot.Text = lots[index].texte
			texteLot.TextColor3 = if etape == etapes then Color3.fromRGB(110, 255, 130) else OR
			jouerSon(Config.SONS.CLIC, 0.25)
			task.wait(0.03 + 0.008 * etape)
		end
		jouerSon(Config.SONS.ACHAT)
		rebond(panneauRoue)
		task.wait(2)
		panneauRoue.Visible = false
		roueEnCours = false
	end)

	local rouePreteAvant: boolean? = nil
	task.spawn(function()
		while true do
			task.wait(0.1)
			if not boutonRoue.Visible then
				continue
			end
			local reste = resteRoue()
			-- Le tour gratuit vient de redevenir disponible pendant la partie : on prévient (une fois).
			local prete = reste <= 0 and joueur:GetAttribute("ProchaineRoue") ~= nil
			if prete and rouePreteAvant == false then
				afficherNotification("🎡 Ton tour de roue gratuit est prêt (à droite) !")
				rebond(boutonRoue)
			end
			if joueur:GetAttribute("ProchaineRoue") ~= nil then
				rouePreteAvant = prete
			end
			local echelle = boutonRoue:FindFirstChildOfClass("UIScale") or creer("UIScale", { Parent = boutonRoue })
			if reste > 0 and toursAchetes() <= 0 then
				boutonRoue.Text = "🎡 " .. dureeLongue(reste)
				boutonRoue.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
				echelle.Scale = 1
			else
				local tours = toursAchetes() + (if reste <= 0 then 1 else 0)
				boutonRoue.Text = if tours > 1 then "🎡 Tourner ! (x" .. tours .. ")" else "🎡 Tourner !"
				boutonRoue.BackgroundColor3 = Color3.fromRGB(200, 120, 30)
				echelle.Scale = 1 + math.abs(math.sin(os.clock() * 3)) * 0.06
			end
		end
	end)
end

-- 🧪 Bouton d'argent de test : seulement dans Roblox Studio.
if RunService:IsStudio() and Config.BOUTON_TEST_STUDIO then
	local test = bouton({
		Text = "🧪 Argent x10 (test Studio)",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -24),
		Size = UDim2.fromOffset(190, 34),
		BackgroundColor3 = Color3.fromRGB(90, 90, 100),
		Parent = ecran,
	})
	test.Activated:Connect(function()
		rebond(test)
		remoteArgentTest:FireServer()
	end)
	local testFrenesie = bouton({
		Text = "🧪 Frénésie (test Studio)",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -64),
		Size = UDim2.fromOffset(190, 34),
		BackgroundColor3 = Color3.fromRGB(90, 90, 100),
		Parent = ecran,
	})
	testFrenesie.Activated:Connect(function()
		rebond(testFrenesie)
		remoteArgentTest:FireServer("frenesie")
	end)
	-- Deux autres boutons de test, sur le même modèle.
	for numero, infos in { { "🧪 Concert (test Studio)", "concert" }, { "🧪 Fête oui/non (test)", "fete" } } do
		local b = bouton({
			Text = infos[1],
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -12, 1, -64 - numero * 40),
			Size = UDim2.fromOffset(190, 34),
			BackgroundColor3 = Color3.fromRGB(90, 90, 100),
			Parent = ecran,
		})
		b.Activated:Connect(function()
			rebond(b)
			remoteArgentTest:FireServer(infos[2])
		end)
	end
end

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

-- Le cadre qui contient les cartes (1 carte, ou 3 avec la triple audition).
local zoneAudition = creer("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(940, 320),
	BackgroundTransparency = 1,
	ZIndex = 10,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 16),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
-- Sur les petits écrans, on réduit les cartes pour qu'elles tiennent.
local echelleZoneAudition = creer("UIScale", { Parent = zoneAudition })
local function adapterZoneAudition()
	local camera = workspace.CurrentCamera
	if camera then
		echelleZoneAudition.Scale = math.clamp(math.min(camera.ViewportSize.X / 980, camera.ViewportSize.Y / 520), 0.4, 1)
	end
end
adapterZoneAudition()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(adapterZoneAudition)
end

local function carteAudition(idArtiste: string, nouveau: boolean, ordre: number, vendu: number?): (Frame?, number)
	local artiste = Artistes[idArtiste]
	if not artiste then
		return nil, 0
	end
	local rarete = Raretes[artiste.rarete]
	local carte = creer("Frame", {
		Size = UDim2.fromOffset(300, 320),
		BackgroundColor3 = THEME.fond,
		LayoutOrder = ordre,
		ZIndex = 10,
		Parent = zoneAudition,
	}, { arrondi(20), bordure(rarete.couleur, 4) })
	texte({
		Text = TITRES_PAR_RARETE[artiste.rarete] or "Nouvel artiste !",
		TextColor3 = rarete.couleur,
		ZIndex = 11,
		Position = UDim2.fromOffset(10, 14),
		Size = UDim2.new(1, -20, 0, 44),
		Parent = carte,
	})
	creer("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(110, 110),
		BackgroundColor3 = artiste.couleur,
		ZIndex = 11,
		Parent = carte,
	}, { arrondi(55) })
	texte({ Text = artiste.nom, ZIndex = 11, Position = UDim2.fromOffset(10, 190), Size = UDim2.new(1, -20, 0, 40), Parent = carte })
	texte({
		Text = rarete.nom .. " • " .. artiste.style,
		TextColor3 = rarete.couleur,
		ZIndex = 11,
		Position = UDim2.fromOffset(10, 232),
		Size = UDim2.new(1, -20, 0, 26),
		Parent = carte,
	})
	texte({
		-- Un doublon vendu automatiquement affiche sa prime au lieu de son revenu.
		Text = if vendu
			then "🤖 Vendu : +" .. Format.argent(vendu)
			else (if idArtiste == Calculs.artisteDuJour() then "⭐ " else "") .. "+" .. Format.argent(Calculs.revenuArtiste(idArtiste)) .. "/s",
		TextColor3 = if vendu then THEME.jaune else THEME.argent,
		ZIndex = 11,
		Position = UDim2.fromOffset(10, 266),
		Size = UDim2.new(1, -20, 0, 28),
		Parent = carte,
	})
	if nouveau then
		-- Petit badge « NOUVEAU » quand l'artiste n'était pas encore dans l'index.
		local badge = texte({
			Text = "NOUVEAU !",
			TextColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = OR,
			Rotation = 12,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 10, 0, 60),
			Size = UDim2.fromOffset(110, 30),
			ZIndex = 12,
			Parent = carte,
		})
		arrondi(8).Parent = badge
	end
	-- Le cache « ? » qui tremble avant de révéler l'artiste (comme un œuf qui éclot).
	local cache = creer("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = THEME.fondClair,
		ZIndex = 20,
		Parent = carte,
	}, { arrondi(20) })
	local pointInterrogation = texte({
		Text = "🎤\n?",
		ZIndex = 21,
		Size = UDim2.fromScale(1, 1),
		TextColor3 = THEME.texte,
		Parent = cache,
	})
	-- ✨ Légendaire et Mythique : un contour qui tourne (doré, ou arc-en-ciel pour les Mythiques).
	contourAnime(carte, rarete.ordre, 6)
	local echelle = creer("UIScale", { Scale = 0, Parent = carte })
	task.spawn(function()
		task.wait((ordre - 1) * 0.15)
		TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(0.35)
		-- La carte tremble de plus en plus fort.
		for i = 1, 6 do
			if not carte.Parent then
				return
			end
			local angle = (if i % 2 == 0 then 1 else -1) * (3 + i * 1.5)
			TweenService:Create(carte, TweenInfo.new(0.09), { Rotation = angle }):Play()
			task.wait(0.1)
		end
		carte.Rotation = 0
		-- Révélation ! Le cache disparaît et la carte rebondit.
		TweenService:Create(cache, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(pointInterrogation, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		echelle.Scale = 1.15
		TweenService:Create(echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(0.2)
		cache:Destroy()
	end)
	return carte, rarete.ordre
end

local compteurAuditions = 0
-- Une carte Légendaire ou Mythique reste affichée au moins quelques secondes :
-- avec l'auto-audition (une toutes les 2,5 s), elle serait sinon vite remplacée.
local protegeJusqua = 0
local rareteProtegee = 0

local function meilleureRareteDe(resultats: { any }): number
	local meilleure = 0
	for _, resultat in resultats do
		local artiste = type(resultat) == "table" and Artistes[resultat.id]
		if artiste then
			meilleure = math.max(meilleure, Raretes[artiste.rarete].ordre)
		end
	end
	return meilleure
end

-- `resultats` : une liste de { id = idArtiste, nouveau = true/false }.
remoteResultatAudition.OnClientEvent:Connect(function(resultats)
	if type(resultats) ~= "table" then
		return
	end
	-- Résultat moins rare pendant qu'une grosse carte est affichée : on ne la remplace pas
	-- (l'artiste est bien ajouté à l'inventaire, seule l'animation est sautée).
	local rarete = meilleureRareteDe(resultats)
	if os.clock() < protegeJusqua and rarete < rareteProtegee then
		return
	end
	if rarete >= 5 then
		protegeJusqua = os.clock() + 4
		rareteProtegee = rarete
	end
	compteurAuditions += 1
	local numero = compteurAuditions
	for _, enfant in zoneAudition:GetChildren() do
		if enfant:IsA("Frame") then
			enfant:Destroy()
		end
	end

	local meilleureRarete = 0
	for ordre, resultat in resultats do
		local vendu = if type(resultat.vendu) == "number" then resultat.vendu else nil
		local _, ordreRarete = carteAudition(resultat.id, resultat.nouveau == true, ordre, vendu)
		meilleureRarete = math.max(meilleureRarete, ordreRarete)
	end
	jouerSon(if meilleureRarete >= 4 then Config.SONS.AUDITION_RARE else Config.SONS.AUDITION)

	-- Les artistes rares restent affichés un peu plus longtemps.
	task.delay(2.8 + meilleureRarete * 0.4 + #resultats * 0.15, function()
		if numero ~= compteurAuditions then
			return
		end
		for _, enfant in zoneAudition:GetChildren() do
			local echelle = enfant:FindFirstChildOfClass("UIScale")
			if echelle then
				TweenService:Create(echelle, TweenInfo.new(0.25), { Scale = 0 }):Play()
			end
		end
		task.wait(0.3)
		if numero == compteurAuditions then
			for _, enfant in zoneAudition:GetChildren() do
				if enfant:IsA("Frame") then
					enfant:Destroy()
				end
			end
		end
	end)
end)

-- 📸 Mode photo : la touche H cache toute l'interface (pratique pour les miniatures du jeu),
-- et la réaffiche quand on appuie de nouveau.
do
	local cachees: { ScreenGui }? = nil
	UserInputService.InputBegan:Connect(function(entree, dejaUtilisee)
		if dejaUtilisee or entree.KeyCode ~= Enum.KeyCode.H or UserInputService:GetFocusedTextBox() then
			return
		end
		if cachees then
			for _, gui in cachees do
				gui.Enabled = true
			end
			cachees = nil
		else
			local liste = {}
			for _, gui in joueur:WaitForChild("PlayerGui"):GetChildren() do
				if gui:IsA("ScreenGui") and gui.Enabled then
					gui.Enabled = false
					table.insert(liste, gui)
				end
			end
			cachees = liste
		end
	end)
end

-- On demande l'inventaire au serveur, au cas où on l'aurait raté au démarrage.
afficherInventaire()
remoteDemanderInventaire:FireServer()
