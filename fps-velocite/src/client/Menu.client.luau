--!strict
-- 📺 LE MENU : la barre du haut, les pages (accueil, arsenal, boutique, coffres, profil, réglages)
-- et les messages. En jeu : M = menu, K = arsenal, B = boutique, P = réglages.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local PassSaison = require(ReplicatedStorage.Shared.PassSaison)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Client = script.Parent
local DuelLocal = require(Client.DuelLocal)
local Etat = require(Client.Etat)
local Manette = require(Client.Manette)
local ProfilLocal = require(Client.ProfilLocal)
local UI = require(Client.UI)
local Vitrine = require(Client.Vitrine)
local Accueil = require(Client.Pages.Accueil)
local Arsenal = require(Client.Pages.Arsenal)
local Boutique = require(Client.Pages.Boutique)
local Coffres = require(Client.Pages.Coffres)
local EntrainementPage = require(Client.Pages.EntrainementPage)
local PagePass = require(Client.Pages.Pass)
local PageProfil = require(Client.Pages.Profil)
local ReglagesPage = require(Client.Pages.ReglagesPage)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui, racine = UI.ecran("MenuHookshot", 10)
-- un bouton « modal » visible libère la souris, bloquée au centre par la vue à la première personne
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racine)

type Page = { cadre: Frame, vitrine: boolean, ouvrir: (any) -> (), fermer: () -> (), maj: () -> () }

local enPartie = false -- a déjà cliqué sur JOUER
local ouverte: string? = nil
local pages: { [string]: Page } = {}

--------------------------------------------------------------------------------
-- Messages en bas de l'écran
--------------------------------------------------------------------------------

local zoneMessages = UI.boite({ Size = UDim2.fromOffset(900, 44), Position = UDim2.new(0.5, 0, 0, 80), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 50 }, racine)
local jetonMessage = 0
local function message(t: string, couleur: Color3?)
	jetonMessage += 1
	local jeton = jetonMessage
	UI.vider(zoneMessages)
	local large = math.clamp((utf8.len(t) or #t) * 9 + 60, 220, 900)
	local b = UI.cadre({ Size = UDim2.new(0, large, 1, 0), BackgroundColor3 = UI.BLANC, ZIndex = 50 }, zoneMessages)
	UI.arrondi(b)
	UI.texte({ Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Text = t, TextSize = 19, TextColor3 = if couleur == UI.ROUGE then Color3.fromRGB(176, 34, 26) else UI.FOND, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 51 }, b)
	b.Position = UDim2.fromOffset((900 - large) / 2, -14)
	UI.anim(b, 0.18, { Position = UDim2.fromOffset((900 - large) / 2, 0) })
	task.delay(3.2, function()
		if jeton == jetonMessage then
			UI.vider(zoneMessages)
		end
	end)
end

--------------------------------------------------------------------------------
-- La barre du haut
--------------------------------------------------------------------------------

local contenu = UI.boite({ Name = "Pages", Size = UDim2.fromScale(1, 1) }, racine)
local barre = UI.cadre({ Name = "Barre", Size = UDim2.new(1, 0, 0, 64), ZIndex = 5 }, racine)

local ONGLETS = {
	{ id = "Accueil", nom = "JOUER", icone = "jouer", largeur = 118 },
	{ id = "Pass", nom = "PASS", icone = "medaille", largeur = 110 },
	{ id = "Arsenal", nom = "ARSENAL", icone = "arsenal", largeur = 140 },
	{ id = "Boutique", nom = "BOUTIQUE", icone = "boutique", largeur = 146 },
	{ id = "Coffres", nom = "COFFRES", icone = "coffres", largeur = 140 },
	{ id = "Profil", nom = "PROFIL", icone = "profil", largeur = 124 },
	{ id = "Reglages", nom = "", icone = "reglages", largeur = 64 }, -- (juste l'icône : tout le monde la connaît)
}
local LARGEUR = 0
for _, d in ONGLETS do
	LARGEUR += d.largeur
end
type Onglet = { texte: UI.Riche, fond: Frame, badge: TextLabel }
local onglets: { [string]: Onglet } = {}
local aller: (string, any?) -> ()

-- les onglets commencent après les boutons de Roblox
local zoneOnglets = UI.boite({ Size = UDim2.fromOffset(LARGEUR, 64), ZIndex = 6 }, barre)
local echelleOnglets = UI.creer("UIScale", {}, zoneOnglets) :: UIScale
local blocNiveau: Frame? = nil
local function placerOnglets()
	local gauche = math.max(64, (UI.boutonsRoblox()) + 14)
	zoneOnglets.Position = UDim2.fromOffset(gauche, 0)
	-- sur un petit écran, le niveau laisse sa place aux onglets (il est dans le profil), et sur un tout petit
	-- écran les onglets se serrent
	local reste = camera.ViewportSize.X / UI.facteur() - gauche
	echelleOnglets.Scale = math.clamp((reste - (if enPartie then 430 else 230)) / LARGEUR, 0.6, 1)
	if blocNiveau then
		blocNiveau.Visible = reste - LARGEUR > (if enPartie then 572 else 374)
	end
end
placerOnglets()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerOnglets)
pcall(function()
	(GuiService :: any):GetPropertyChangedSignal("TopbarInset"):Connect(placerOnglets)
end)

local x = 0
for _, d in ONGLETS do
	local b = UI.cadre({ Name = "Onglet" .. d.id, Size = UDim2.fromOffset(d.largeur, 64), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = UI.ACCENT, BackgroundTransparency = 1, ZIndex = 6 }, zoneOnglets)
	x += d.largeur
	local t = UI.riche({ Size = UDim2.fromScale(1, 1), Text = d.nom, Icone = d.icone, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, b)
	local badge = UI.texte({ Size = UDim2.fromOffset(24, 20), Position = UDim2.new(1, -20, 0, 8), TextSize = 15, BackgroundColor3 = UI.ROUGE, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 7 }, b)
	UI.arrondi(badge)
	onglets[d.id] = { texte = t, fond = b, badge = badge }
	UI.zone(b, function()
		aller(d.id)
	end, function(oui)
		if ouverte ~= d.id then
			t:couleur(if oui then UI.BLANC else UI.GRIS)
		end
	end)
end

-- à droite : fermer, Éclats, niveau
local boutonFermer = UI.bouton("RETOUR AU JEU", UDim2.fromOffset(172, 40), UDim2.new(1, -64, 0, 12), barre, { couleur = UI.BLANC, plein = true, taille = 19, icone = "jouer", clic = function()
	aller("")
end })
boutonFermer.objet.AnchorPoint = Vector2.new(1, 0)
boutonFermer.objet.ZIndex = 6
local bourse = UI.boite({ Size = UDim2.fromOffset(150, 64), AnchorPoint = Vector2.new(1, 0), ZIndex = 6 }, barre)
local eclats = UI.riche({ Size = UDim2.fromScale(1, 1), TextSize = 24, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, bourse)
local cadreNiveau = UI.boite({ Size = UDim2.fromOffset(130, 64), AnchorPoint = Vector2.new(1, 0), ZIndex = 6 }, barre)
blocNiveau = cadreNiveau
placerOnglets()
local niveau = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 16), TextSize = 18, ZIndex = 6 }, cadreNiveau)
local jaugeXp = UI.jauge(UDim2.new(1, 0, 0, 4), UDim2.fromOffset(0, 42), cadreNiveau, UI.BLANC)
jaugeXp.fond.ZIndex = 6

local montres = -1 -- Éclats affichés (le compteur défile vers la vraie valeur)

--------------------------------------------------------------------------------
-- Ouvrir une page, revenir au jeu
--------------------------------------------------------------------------------

local rideau = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 100 }, racine)

local function jouer()
	if not enPartie then
		enPartie = true
		Remotes.Rejoindre:FireServer()
	end
	aller("")
end

local accueil: Page, retourAccueil: () -> boolean = Accueil.creer(contenu, message, jouer, function()
	return enPartie
end, function(p: string)
	aller(p)
end)
pages.Accueil = accueil
pages.Entrainement = EntrainementPage.creer(contenu, function()
	enPartie = true -- le serveur le fait entrer directement au centre d'entraînement
	aller("")
end)
pages.Arsenal = Arsenal.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Boutique = Boutique.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Coffres = Coffres.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end, function(plein: boolean)
	barre.Visible = not plein
end)
pages.Pass = PagePass.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Profil = PageProfil.creer(contenu, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Reglages = ReglagesPage.creer(contenu)

local function majBarre()
	local n, dans, pour = ProfilLocal.niveau()
	niveau.Text = `Niveau {n}`
	jaugeXp:regler(dans / math.max(1, pour), 0.3)
	local coffres = ProfilLocal.totalCoffres()
	onglets.Coffres.badge.Visible = coffres > 0
	onglets.Coffres.badge.Text = tostring(math.min(coffres, 99))
	local aPrendre = PassSaison.aPrendre(ProfilLocal.donnees.pass)
	onglets.Pass.badge.Visible = aPrendre > 0
	onglets.Pass.badge.Text = tostring(aPrendre)
	onglets.Accueil.badge.Visible = ProfilLocal.donnees.cadeauDispo and (ProfilLocal.donnees.stats.duels or 0) > 0 and ouverte ~= "Accueil" -- (sur l'accueil, on le voit déjà)
	onglets.Accueil.badge.Text = "!"
	onglets.Accueil.texte:texte(if enPartie then "MENU" else "JOUER")
end

aller = function(id: string, arg: any?)
	local avant = if ouverte then pages[ouverte] else nil
	local page = pages[id]
	if not page and not enPartie and not joueur:GetAttribute("Regarde") then
		return
	end
	if avant then
		avant.fermer()
		avant.cadre.Visible = false
	end
	local vitrineAvant = Vitrine.active
	ouverte = if page then id else nil
	Etat.pageOuverte = page ~= nil
	Etat.menuOuvert = page ~= nil or Etat.bilanOuvert or Etat.resultatOuvert or joueur:GetAttribute("Regarde") ~= nil
	Etat.menuPrincipal = not enPartie
	Etat.reglagesOuverts = id == "Reglages"
	barre.Visible = true
	gui.Enabled = page ~= nil
	bourse.Position = UDim2.new(1, if enPartie then -262 else -64, 0, 0)
	placerOnglets()
	cadreNiveau.Position = UDim2.new(1, if enPartie then -430 else -232, 0, 0)
	boutonFermer.objet.Visible = enPartie
	for nom, o in onglets do
		o.texte:couleur(if nom == id then UI.BLANC else UI.GRIS)
		o.fond.BackgroundTransparency = if nom == id then 0 else 1
	end
	if page then
		-- on entre dans la vitrine ou on en sort : un court fondu au noir
		if page.vitrine ~= vitrineAvant then
			rideau.BackgroundTransparency = 0
			UI.anim(rideau, 0.4, { BackgroundTransparency = 1 })
		end
		if page.vitrine then
			Vitrine.ouvrir()
		else
			Vitrine.fermer()
		end
		if avant == nil then
			Remotes.Profil:FireServer() -- on arrive du jeu : statistiques et défis à jour
		end
		page.cadre.Visible = true
		Vitrine.hauteur, Vitrine.recul = 0, 1
		page.ouvrir(arg)
		UserInputService.MouseIconEnabled = true
	else
		Vitrine.fermer()
		camera.CameraType = Enum.CameraType.Custom
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if h then
			camera.CameraSubject = h
		end
		UserInputService.MouseIconEnabled = Etat.bilanOuvert
	end
	majBarre()
end

-- à la manette : on arrive sur le premier bouton de la page ; les onglets se changent avec LB et RB
Manette.ecran(10, function()
	return ouverte ~= nil
end, function()
	return if ouverte then pages[ouverte].cadre else nil
end)

ProfilLocal.surChangement(function()
	majBarre()
	local p = if ouverte then pages[ouverte] else nil
	if p then
		p.maj()
	end
end)

--------------------------------------------------------------------------------
-- Touches et mise à jour
--------------------------------------------------------------------------------

local TOUCHES: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.M] = "Accueil",
	[Enum.KeyCode.K] = "Arsenal",
	[Enum.KeyCode.B] = "Boutique",
	[Enum.KeyCode.P] = "Reglages",
	[Enum.KeyCode.ButtonStart] = "Accueil",
}
Etat.commandes.Menu = function()
	if enPartie and barre.Visible and not Etat.bilanOuvert then
		aller("Accueil")
	end
end
-- (l'écran de fin d'un duel : « OUVRIR MON COFFRE »)
Etat.commandes.Coffres = function()
	aller("Coffres")
end
Etat.commandes.Pass = function()
	aller("Pass")
end
-- sur un clavier français, la touche marquée M est ailleurs : elle ouvre aussi le menu
pcall(function()
	if string.upper(UserInputService:GetStringForKeyCode(Enum.KeyCode.Semicolon)) == "M" then
		TOUCHES[Enum.KeyCode.Semicolon] = "Accueil"
		TOUCHES[Enum.KeyCode.M] = nil
	end
end)
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	local id = TOUCHES[e.KeyCode]
	if e.KeyCode == Enum.KeyCode.ButtonB and ouverte and barre.Visible and not Etat.resultatOuvert then
		if not (ouverte == "Accueil" and retourAccueil()) and enPartie then -- manette : B revient en arrière, puis ferme le menu
			aller("")
		end
		return
	end
	-- manette : les gâchettes hautes passent d'une page à l'autre
	if ouverte and barre.Visible and not Etat.resultatOuvert and (e.KeyCode == Enum.KeyCode.ButtonL1 or e.KeyCode == Enum.KeyCode.ButtonR1) then
		for i, d in ONGLETS do
			if d.id == ouverte then
				Sons.jouer("menu_clic", { groupe = "Interface" })
				aller(ONGLETS[(i - 1 + (if e.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1)) % #ONGLETS + 1].id)
				return
			end
		end
	end
	if pris or not id or not enPartie or not barre.Visible then
		return
	end
	Sons.jouer("menu_clic", { groupe = "Interface" })
	aller(if ouverte == id then "" else id)
end)

-- Un duel commence : on ferme le menu. Il finit : retour à l'accueil (l'écran de fin est par-dessus).
local function surDuel()
	if DuelLocal.enDuel() then
		enPartie = true
		aller("")
	elseif enPartie and not Etat.entrainement then
		enPartie = false
		aller("Accueil")
	end
end
joueur:GetAttributeChangedSignal("Duel"):Connect(surDuel)
-- Il regarde le duel d'un autre : le menu s'efface, puis revient
joueur:GetAttributeChangedSignal("Regarde"):Connect(function()
	if joueur:GetAttribute("Regarde") then
		aller("")
	elseif not DuelLocal.enDuel() and not enPartie then
		aller("Accueil")
	end
end)

local angle = 0
RunService.RenderStepped:Connect(function(dt: number)
	if not ouverte then
		return
	end
	-- le compteur d'Éclats défile
	local vrai = ProfilLocal.eclats()
	if montres ~= vrai then
		montres = if montres < 0 or math.abs(vrai - montres) < 2 then vrai else montres + (vrai - montres) * math.min(1, dt * 9)
		eclats:texte(`{UI.nombre(montres)} {Economie.SYMBOLE}`)
	end
	-- avant la partie : la caméra tourne autour de la carte, où les bots s'affrontent déjà
	if not enPartie and not Vitrine.active then
		angle += dt * 0.06
		camera.CameraType = Enum.CameraType.Scriptable
		local pos = Vector3.new(math.cos(angle) * 175, 82, math.sin(angle) * 175)
		camera.CFrame = CFrame.lookAt(pos, Vector3.new(0, 14, 0))
		camera.FieldOfView = 62
	end
	UserInputService.MouseIconEnabled = true
end)

Sons.precharger()
aller("Accueil")
joueur:SetAttribute("InterfacePrete", true) -- (l'écran de chargement peut s'effacer : premier/Chargement.client.luau)
