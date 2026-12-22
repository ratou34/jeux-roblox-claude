--!strict
-- 📺 LE MENU : la barre du haut, les pages (accueil, arsenal, boutique, coffres, profil, réglages)
-- et les messages. En jeu : M = menu, K = arsenal, B = boutique, P = réglages.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Client = script.Parent
local Etat = require(Client.Etat)
local ProfilLocal = require(Client.ProfilLocal)
local UI = require(Client.UI)
local Vitrine = require(Client.Vitrine)
local Accueil = require(Client.Pages.Accueil)
local Arsenal = require(Client.Pages.Arsenal)
local Boutique = require(Client.Pages.Boutique)
local Coffres = require(Client.Pages.Coffres)
local PageProfil = require(Client.Pages.Profil)
local ReglagesPage = require(Client.Pages.ReglagesPage)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui, racine = UI.ecran("MenuVelocite", 10)
-- un bouton « modal » visible libère la souris, bloquée au centre par la vue à la première personne
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racine)

type Page = { cadre: Frame, vitrine: boolean, ouvrir: (any) -> (), fermer: () -> (), maj: () -> () }

local enPartie = false -- a déjà cliqué sur JOUER
local ouverte: string? = nil
local pages: { [string]: Page } = {}

--------------------------------------------------------------------------------
-- Messages en bas de l'écran
--------------------------------------------------------------------------------

local zoneMessages = UI.boite({ Size = UDim2.fromOffset(900, 46), Position = UDim2.new(0.5, 0, 0, 92), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 50 }, racine)
local jetonMessage = 0
local function message(t: string, couleur: Color3?)
	jetonMessage += 1
	local jeton = jetonMessage
	UI.vider(zoneMessages)
	local large = math.clamp((utf8.len(t) or #t) * 9.6 + 60, 220, 900)
	local b = UI.texte({ Size = UDim2.new(0, large, 1, 0), Text = t, TextSize = 17, BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.08, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 50 }, zoneMessages)
	UI.arrondi(b, 10)
	UI.contour(b, couleur or UI.CYAN, 0.1, 2)
	b.Position = UDim2.fromOffset((900 - large) / 2, -20)
	UI.anim(b, 0.2, { Position = UDim2.fromOffset((900 - large) / 2, 0) }, Enum.EasingStyle.Back)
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
local barre = UI.cadre({ Name = "Barre", Size = UDim2.new(1, 0, 0, 78), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.12, ZIndex = 5 }, racine)
local filet = UI.cadre({ Size = UDim2.new(1, 0, 0, 2), Position = UDim2.fromScale(0, 1), BackgroundColor3 = UI.BLANC, ZIndex = 5 }, barre)
UI.creer("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, UI.CYAN), ColorSequenceKeypoint.new(0.5, UI.MAGENTA), ColorSequenceKeypoint.new(1, UI.JAUNE) }) }, filet)

local ONGLETS = {
	{ id = "Accueil", nom = "JOUER", largeur = 130 },
	{ id = "Arsenal", nom = "ARSENAL", largeur = 150 },
	{ id = "Boutique", nom = "BOUTIQUE", largeur = 160 },
	{ id = "Coffres", nom = "COFFRES", largeur = 150 },
	{ id = "Profil", nom = "PROFIL", largeur = 130 },
	{ id = "Reglages", nom = "RÉGLAGES", largeur = 160 },
}
type Onglet = { texte: TextLabel, trait: Frame, badge: TextLabel }
local onglets: { [string]: Onglet } = {}
local aller: (string, any?) -> ()

local x = 40
for _, d in ONGLETS do
	local b = UI.boite({ Size = UDim2.fromOffset(d.largeur, 78), Position = UDim2.fromOffset(x, 0), ZIndex = 6 }, barre)
	x += d.largeur
	local t = UI.texte({ Size = UDim2.fromScale(1, 1), Text = d.nom, Font = UI.TITRE, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, b)
	local trait = UI.cadre({ Size = UDim2.new(0, 0, 0, 4), Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.CYAN, ZIndex = 6 }, b)
	local badge = UI.texte({ Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -26, 0, 12), TextSize = 13, BackgroundColor3 = UI.MAGENTA, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 7 }, b)
	UI.arrondi(badge, 11)
	onglets[d.id] = { texte = t, trait = trait, badge = badge }
	UI.zone(b, function()
		aller(d.id)
	end, function(oui)
		if ouverte ~= d.id then
			t.TextColor3 = if oui then UI.CYAN else UI.BLANC
		end
	end)
end

-- à droite : fermer, Éclats, niveau
local boutonFermer = UI.bouton("RETOUR AU JEU", UDim2.fromOffset(170, 42), UDim2.new(1, -40, 0, 18), barre, { couleur = UI.VERT, taille = 14, clic = function()
	aller("")
end })
boutonFermer.objet.AnchorPoint = Vector2.new(1, 0)
boutonFermer.objet.ZIndex = 6
local bourse = UI.cadre({ Size = UDim2.fromOffset(170, 42), Position = UDim2.new(1, -40, 0, 18), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = UI.CLAIR, ZIndex = 6 }, barre)
UI.arrondi(bourse, 21)
local eclats = UI.texte({ Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, bourse)
local blocNiveau = UI.boite({ Size = UDim2.fromOffset(150, 42), Position = UDim2.new(1, -226, 0, 18), AnchorPoint = Vector2.new(1, 0), ZIndex = 6 }, barre)
local niveau = UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 4), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, blocNiveau)
local jaugeXp = UI.jauge(UDim2.new(1, 0, 0, 6), UDim2.fromOffset(0, 30), blocNiveau, UI.CYAN)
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

pages.Accueil = Accueil.creer(contenu, message, jouer, function()
	return enPartie
end)
pages.Arsenal = Arsenal.creer(contenu, message)
pages.Boutique = Boutique.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Coffres = Coffres.creer(contenu, message, function(p: string, arg: any?)
	aller(p, arg)
end, function(plein: boolean)
	barre.Visible = not plein
end)
pages.Profil = PageProfil.creer(contenu, function(p: string, arg: any?)
	aller(p, arg)
end)
pages.Reglages = ReglagesPage.creer(contenu)

local function majBarre()
	local n, dans, pour = ProfilLocal.niveau()
	niveau.Text = `NIVEAU {n}`
	jaugeXp:regler(dans / math.max(1, pour), 0.3)
	local coffres = ProfilLocal.totalCoffres()
	onglets.Coffres.badge.Visible = coffres > 0
	onglets.Coffres.badge.Text = tostring(math.min(coffres, 99))
	onglets.Accueil.badge.Visible = ProfilLocal.donnees.cadeauDispo
	onglets.Accueil.badge.Text = "!"
	onglets.Accueil.texte.Text = if enPartie then "MENU" else "JOUER"
end

aller = function(id: string, arg: any?)
	local avant = if ouverte then pages[ouverte] else nil
	local page = pages[id]
	if not page and not enPartie then
		return
	end
	if avant then
		avant.fermer()
		avant.cadre.Visible = false
	end
	local vitrineAvant = Vitrine.active
	ouverte = if page then id else nil
	Etat.pageOuverte = page ~= nil
	Etat.menuOuvert = page ~= nil or Etat.bilanOuvert
	Etat.menuPrincipal = not enPartie
	Etat.reglagesOuverts = id == "Reglages"
	barre.Visible = true
	gui.Enabled = page ~= nil
	bourse.Position = UDim2.new(1, if enPartie then -226 else -40, 0, 18)
	blocNiveau.Position = UDim2.new(1, if enPartie then -412 else -226, 0, 18)
	boutonFermer.objet.Visible = enPartie
	for nom, o in onglets do
		o.texte.TextColor3 = if nom == id then UI.CYAN else UI.BLANC
		UI.anim(o.trait, 0.18, { Size = UDim2.new(0, if nom == id then 74 else 0, 0, 4) })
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
		page.ouvrir(arg)
		UserInputService.MouseIconEnabled = true
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = page.cadre:FindFirstChildWhichIsA("TextButton", true)
		end
	else
		Vitrine.fermer()
		camera.CameraType = Enum.CameraType.Custom
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if h then
			camera.CameraSubject = h
		end
		UserInputService.MouseIconEnabled = Etat.bilanOuvert
		GuiService.SelectedObject = nil
	end
	majBarre()
end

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
-- sur un clavier français, la touche marquée M est ailleurs : elle ouvre aussi le menu
pcall(function()
	if string.upper(UserInputService:GetStringForKeyCode(Enum.KeyCode.Semicolon)) == "M" then
		TOUCHES[Enum.KeyCode.Semicolon] = "Accueil"
		TOUCHES[Enum.KeyCode.M] = nil
	end
end)
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	local id = TOUCHES[e.KeyCode]
	if pris or not id or not enPartie or not barre.Visible then
		return
	end
	Sons.jouer("menu_clic", { groupe = "Interface" })
	aller(if ouverte == id then "" else id)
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
		eclats.Text = `{UI.nombre(montres)} {Economie.SYMBOLE}`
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
