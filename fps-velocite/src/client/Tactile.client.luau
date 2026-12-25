--!strict
-- 📱 LES COMMANDES TACTILES (téléphone et tablette)
-- * Un bouton par action, en bas à droite. Notre bouton SAUT remplace celui de Roblox : gardé enfoncé, il enchaîne
--   les sauts, comme la barre Espace. Les armes en bas au centre, à portée des deux pouces.
-- * Tous les boutons de combat et de mouvement suivent le doigt : on tourne la vue sans le lever.
-- * AUTO : l'arme tire toute seule quand un ennemi est dans le viseur (Armes.client.luau).
-- * Toucher deux fois l'écran, sans relâcher la deuxième fois, tire aussi.
-- * Chaque joueur place et agrandit les boutons comme il veut (Réglages, PLACER LES BOUTONS).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Config = require(ReplicatedStorage.Shared.Config)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local ProfilLocal = require(script.Parent.ProfilLocal)
local Reglages = require(script.Parent.Reglages)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer
local ecranJoueur: Instance = joueur:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
-- la même vitesse qu'un doigt posé sur l'écran (Mouvement.client.luau) : 0,66 en hauteur, comme Roblox
local PAR_PIXEL = Vector2.new(1, 0.66) * math.rad(Config.MOUVEMENT.VISEE_DOIGT)

local gui = UI.creer("ScreenGui", {
	Name = "TactileHookshot", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2, Enabled = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, ecranJoueur) :: ScreenGui

-- où poser le bouton : le centre (pixels) et la taille (largeur, hauteur) ; t = la taille du bouton de saut,
-- saut = le centre du bouton de saut, ecran = la taille de l'écran
type Place = (t: number, saut: Vector2, ecran: Vector2) -> (Vector2, Vector2)
type Bouton = {
	id: string, -- le nom court, dans la place gardée
	objet: TextButton,
	contour: UIStroke,
	icone: string,
	dessin: Icones.Icone?,
	etiquette: TextLabel?,
	place: Place,
	appui: (boolean) -> (),
	viseAussi: boolean,
	seuil: number, -- (viseAussi) pixels à parcourir avant de tourner la vue : un simple appui ne la fait pas trembler
	tourne: boolean, -- ce doigt tourne la vue
	doigt: InputObject?,
	avant: Vector3,
	allume: boolean, -- un bouton qui reste enfoncé (viser, AUTO)
	pleine: boolean, -- toujours visible, même quand on n'est pas en vie
}
local boutons: { Bouton } = {}
local parId: { [string]: Bouton } = {}

local edition = false
local choisi: Bouton? = nil -- pendant l'édition : le bouton à agrandir

local function commande(nom: string, debut: boolean)
	local f = Etat.commandes[nom]
	if f then
		f(debut)
	end
end

-- La couleur d'un bouton, au repos ou enfoncé ; l'opacité se règle
local function peindre(b: Bouton)
	if b.id == "Armes" then
		return -- (rien à peindre : ses cases ont chacune leur couleur)
	end
	local o = if edition then 0.9 else Reglages.valeurs.opaciteBoutons
	local enfonce = b.doigt ~= nil and not edition
	b.objet.BackgroundColor3 = if enfonce or b.allume then UI.ACCENT else UI.FOND
	b.objet.BackgroundTransparency = 1 - (if enfonce then 0.9 elseif b.allume then 0.75 else 0.6) * o
	b.contour.Transparency = 1 - 0.6 * o
end

local function tournerVue(d: Vector3)
	local v = Reglages.valeurs
	local zoom = if Etat.zoomFov then math.tan(math.rad(camera.FieldOfView / 2)) / math.tan(math.rad(v.fov / 2)) * v.sensibiliteVisee else 1
	Etat.tourner -= Vector2.new(d.X * PAR_PIXEL.X, d.Y * PAR_PIXEL.Y) * (v.sensibiliteTactile * zoom)
end

local function relacher(b: Bouton)
	if b.doigt then
		b.doigt = nil
		peindre(b)
		b.appui(false)
	end
end

local deplacer: (Bouton, InputObject) -> () -- (l'édition, plus bas)

local function brancher(b: Bouton, objet: GuiButton)
	objet.InputBegan:Connect(function(e: InputObject)
		local doigt = e.UserInputType == Enum.UserInputType.Touch
		if edition and (doigt or e.UserInputType == Enum.UserInputType.MouseButton1) then
			deplacer(b, e)
			return
		end
		if not doigt or b.doigt or e.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		b.doigt, b.avant, b.tourne = e, e.Position, b.seuil == 0
		peindre(b)
		b.appui(true)
	end)
end

local function bouton(id: string, nom: string, icone: string, texte: string, place: Place, viseAussi: boolean, appui: (boolean) -> ()): Bouton
	local objet = UI.creer("TextButton", {
		Name = nom, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = UI.FOND,
		AutoButtonColor = false, BorderSizePixel = 0,
	}, gui) :: TextButton
	UI.arrondi(objet, 200)
	local b: Bouton = {
		id = id, icone = icone, objet = objet, contour = UI.contour(objet, UI.BLANC, 0.55, 2), place = place, appui = appui, viseAussi = viseAussi, seuil = 0, tourne = false,
		dessin = if icone ~= "" then Icones.creer(objet, icone, 20, UI.BLANC, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if texte == "" then 0.5 else 0.4) }) else nil,
		etiquette = UI.texte({ Text = texte, Size = if icone ~= "" then UDim2.fromScale(1, 0.24) else UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, if icone ~= "" then 0.64 else 0), TextXAlignment = Enum.TextXAlignment.Center }, objet),
		doigt = nil, avant = Vector3.zero, allume = false, pleine = false,
	}
	table.insert(boutons, b)
	parId[id] = b
	brancher(b, objet)
	return b
end

-- le doigt peut sortir du bouton : on suit le doigt, pas le bouton
UserInputService.InputChanged:Connect(function(e: InputObject)
	for _, b in boutons do
		if b.viseAussi and b.doigt == e then
			local d = e.Position - b.avant
			if b.tourne then
				b.avant = e.Position
				tournerVue(d)
			elseif d.Magnitude > b.seuil then
				b.tourne, b.avant = true, e.Position
			end
		end
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	for _, b in boutons do
		if b.doigt == e then
			relacher(b)
		end
	end
end)
local function toutRelacher()
	for _, b in boutons do
		relacher(b)
	end
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then
		toutRelacher()
	end
end)

--------------------------------------------------------------------------------
-- Les boutons
--------------------------------------------------------------------------------

-- autour du bouton de saut (en bas à droite), en nombre de fois sa taille
local function autour(dx: number, dy: number, taille: number): Place
	return function(t: number, saut: Vector2)
		return saut + Vector2.new(dx, dy) * t, Vector2.one * taille * t
	end
end

local function tirer(d: boolean)
	commande("HookshotTir", d)
end
bouton("Tir", "HookshotTir", "tir", "", autour(-1.35, -0.1, 1.15), true, tirer)
-- le même à gauche : on tire du pouce gauche en visant du droit
bouton("Tir2", "HookshotTirGauche", "tir", "", function(t: number, _, ecran: Vector2)
	return Vector2.new(t * 0.85, ecran.Y * 0.58), Vector2.one * t * 0.9
end, true, tirer)
local viser = bouton("Viser", "HookshotVisee", "arsenal", "", autour(-1.9, -1.2, 0.86), true, function(d)
	if d then -- un appui vise, un autre arrête
		commande("HookshotVisee", not Etat.vise)
	end
end)
local dash = bouton("Dash", "HookshotDash", "dash", "2", autour(0.05, -1.12, 0.88), true, function(d)
	commande("HookshotDash", d)
end)
local grappin = bouton("Grappin", "HookshotGrappin", "grappin", "", autour(-0.93, -1.24, 0.92), true, function(d)
	commande("HookshotGrappin", d)
end)
local glisser = bouton("Glisser", "HookshotGlisser", "glisse", "", autour(-2.5, -0.05, 0.9), true, function(d)
	commande("HookshotGlisser", d)
end)
local recharge = bouton("Recharge", "HookshotRecharge", "recharge", "", autour(0.12, -2.08, 0.78), false, function(d)
	commande("HookshotRecharge", d)
end)
-- le tir automatique : allumé ou éteint d'un appui, sans passer par les réglages
local auto = bouton("Auto", "TirAuto", "tir", "AUTO", autour(-0.8, -2.14, 0.74), false, function(d)
	if d then
		local oui = not Reglages.valeurs.tirAuto
		Reglages.changer("tirAuto", oui)
		if oui and Etat.gesteFait then
			Etat.gesteFait("auto")
		end
		if Etat.annoncer then
			Etat.annoncer("", if oui then "Tir automatique : vise un ennemi, l'arme tire toute seule" else "Tir automatique arrêté", nil, 2.5)
		end
	end
end)
-- en 2V2 seulement : montrer un ennemi à son coéquipier
local montrer = bouton("Montrer", "Signaler", "arsenal", "MONTRER", autour(-1.75, -2.24, 0.78), false, function(d)
	commande("Signaler", d)
end)
montrer.objet.Visible = false
-- en haut : scores et menu
local scores = bouton("Scores", "Scores", "scores", "", function(t: number, _, ecran: Vector2)
	return Vector2.new(ecran.X - t * 1.45, t * 0.5), Vector2.one * t * 0.72
end, false, function(d)
	commande("Scores", d)
end)
scores.pleine = true
local menu = bouton("Menu", "Menu", "menu", "", function(t: number, _, ecran: Vector2)
	return Vector2.new(ecran.X - t * 0.6, t * 0.5), Vector2.one * t * 0.72
end, false, function(d)
	if d then
		commande("Menu", true)
	end
end)
menu.pleine = true

-- LES ARMES : une case chacune, en bas au centre. Un appui la prend tout de suite, sans faire défiler.
-- (sur un écran étroit, elles se décalent pour laisser la place au bouton de glissade)
local barre = bouton("Armes", "Armes", "", "", function(t: number, saut: Vector2, ecran: Vector2)
	local h = math.min(t * 0.66, 58)
	return Vector2.new(math.min(ecran.X / 2, saut.X - t * 2.95 - 10 - h * 2.95), ecran.Y - h / 2 - 6), Vector2.new(h * 5.9, h)
end, false, function() end)
barre.objet.BackgroundTransparency = 1
barre.objet.Active = false
barre.contour.Enabled, barre.contour.Transparency = false, 1
type Case = { nom: string, objet: TextButton, contour: UIStroke, balles: TextLabel, dessin: Icones.Icone }
local cases: { Case } = {}
for i, nom in Armes.ORDRE do
	local objet = UI.creer("TextButton", {
		Name = "Arme" .. i, Text = "", BackgroundColor3 = UI.FOND, AutoButtonColor = false, BorderSizePixel = 0,
	}, barre.objet) :: TextButton
	UI.arrondi(objet, 8)
	local c: Case = {
		nom = nom, objet = objet, contour = UI.contour(objet, UI.BLANC, 0.6, 2),
		dessin = Icones.creer(objet, nom, 20, UI.BLANC, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36) }),
		balles = UI.texte({ Size = UDim2.fromScale(1, 0.36), Position = UDim2.fromScale(0, 0.62), Text = "", TextXAlignment = Enum.TextXAlignment.Center }, objet),
	}
	cases[i] = c
	objet.InputBegan:Connect(function(e: InputObject)
		if edition then
			if e.UserInputType == Enum.UserInputType.Touch or e.UserInputType == Enum.UserInputType.MouseButton1 then
				deplacer(barre, e)
			end
		elseif e.UserInputType == Enum.UserInputType.Touch and e.UserInputState == Enum.UserInputState.Begin then
			commande("Arme" .. i, true)
		end
	end)
end

-- Le nôtre prend la place de celui de Roblox, qui ne sait ni enchaîner les sauts ni tourner la vue
local sautBouton = bouton("Saut", "HookshotSaut", "air", "", function(t: number, saut: Vector2)
	return saut, Vector2.one * t
end, true, function(d)
	commande("HookshotSaut", d)
end)
for _, b in { sautBouton, dash, glisser } do
	b.seuil = 9
end
Etat.boutonSaut = true

--------------------------------------------------------------------------------
-- La place des boutons
--------------------------------------------------------------------------------

-- Ce que le joueur a changé : « Tir:812,640,120;… » (millièmes de l'écran, puis taille en %)
type Reglage = { x: number, y: number, taille: number }
local places: { [string]: Reglage } = {}

local function lire(texte: string)
	table.clear(places)
	for id, x, y, taille in string.gmatch(texte, "(%w+):(%d+),(%d+),(%d+)") do
		if parId[id] then
			places[id] = {
				x = math.clamp(tonumber(x) or 500, 0, 1000), y = math.clamp(tonumber(y) or 500, 0, 1000),
				taille = math.clamp(tonumber(taille) or 100, 50, 200),
			}
		end
	end
end

local function ecrire(): string
	local morceaux = {}
	for _, b in boutons do
		local p = places[b.id]
		if p then
			table.insert(morceaux, `{b.id}:{math.floor(p.x + 0.5)},{math.floor(p.y + 0.5)},{math.floor(p.taille + 0.5)}`)
		end
	end
	return table.concat(morceaux, ";")
end

-- Le bouton de saut de Roblox : 70 pixels sur téléphone, 120 sur tablette
local function boutonSaut(): GuiObject?
	local t = ecranJoueur:FindFirstChild("TouchGui")
	local c = t and t:FindFirstChild("TouchControlFrame")
	local s = c and c:FindFirstChild("JumpButton")
	return if s and s:IsA("GuiObject") then s else nil
end
-- (Roblox le remet en place quand l'écran change ou quand on réapparaît : on vérifie de temps en temps)
local CACHE = UDim2.new(1, 500, 1, 500)
local function cacherSautRoblox()
	local s = boutonSaut()
	if s and s.Position ~= CACHE then
		s.Position = CACHE
	end
end

local function placer()
	local ecran = camera.ViewportSize
	if ecran.X < 10 then
		return
	end
	local petit = math.min(ecran.X, ecran.Y) <= 500
	local t = if petit then 70 else 120
	local saut = ecran + (if petit then Vector2.new(-60, -55) else Vector2.new(-110, -150))
	local v = Reglages.valeurs
	for _, b in boutons do
		local centre, taille = b.place(t, saut, ecran)
		local p = places[b.id]
		taille *= v.tailleBoutons
		if p then
			centre = Vector2.new(ecran.X * p.x, ecran.Y * p.y) / 1000
			taille *= p.taille / 100
		end
		-- jamais hors de l'écran
		centre = Vector2.new(
			math.clamp(centre.X, math.min(taille.X, ecran.X) / 2, ecran.X - math.min(taille.X, ecran.X) / 2),
			math.clamp(centre.Y, taille.Y / 2, math.max(taille.Y, ecran.Y - taille.Y / 2))
		)
		b.objet.Position = UDim2.fromOffset(centre.X, centre.Y)
		b.objet.Size = UDim2.fromOffset(taille.X, taille.Y)
		local dessin, etiquette = b.dessin, b.etiquette
		if dessin then
			dessin.cadre.Size = UDim2.fromOffset(taille.X * 0.48, taille.X * 0.48)
		end
		if etiquette then
			etiquette.TextSize = math.floor(taille.X * 0.2)
		end
		if b == barre then
			-- l'interface pose la vie et les munitions juste au-dessus des armes, si elles sont en bas au centre
			local auCentre = math.abs(centre.X - ecran.X / 2) < ecran.X * 0.18 and centre.Y > ecran.Y * 0.6
			Etat.hautArmes = if auCentre then ecran.Y - centre.Y + taille.Y / 2 else 0
			Etat.milieuArmes = if auCentre then centre.X - ecran.X / 2 else 0
			local h, ecart = taille.Y, taille.Y * 0.1
			local visibles = 0
			for _, c in cases do
				visibles += if c.objet.Visible then 1 else 0
			end
			local large = h * 1.4
			local x = (taille.X - visibles * large - (visibles - 1) * ecart) / 2
			for _, c in cases do
				if c.objet.Visible then
					c.objet.Size, c.objet.Position = UDim2.fromOffset(large, h), UDim2.fromOffset(x, 0)
					c.dessin.cadre.Size = UDim2.fromOffset(h * 1.1, h * 0.5)
					c.balles.TextSize = math.floor(h * 0.3)
					x += large + ecart
				end
			end
		end
		peindre(b)
	end
	cacherSautRoblox()
	if Etat.surPlaceTactile then
		Etat.surPlaceTactile()
	end
end

local placesLues: string? = nil
local function relire()
	if not edition then
		local texte = Reglages.valeurs.placeBoutons
		if texte ~= placesLues then
			placesLues = texte
			lire(texte)
		end
	end
	placer()
end

-- duel à arme imposée : une seule case
local function majCases()
	local imposee = joueur:GetAttribute("ArmeImposee")
	for _, c in cases do
		c.objet.Visible = imposee == nil or imposee == c.nom
	end
	placer()
end
joueur:GetAttributeChangedSignal("ArmeImposee"):Connect(majCases)
majCases()
relire()
Reglages.surChangement(relire)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placer)
-- le bouton de saut arrive (ou se remet en place) après nous
task.spawn(function()
	local t = ecranJoueur:WaitForChild("TouchGui", 60)
	local c = t and t:WaitForChild("TouchControlFrame", 30)
	local s = c and c:WaitForChild("JumpButton", 30)
	if c and c:IsA("GuiObject") and s then
		placer()
		c:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(placer)
		end)
	end
end)

--------------------------------------------------------------------------------
-- Placer les boutons soi-même
--------------------------------------------------------------------------------

local ecranEdition, racineEdition = UI.ecran("PlacerBoutons", 40)
ecranEdition.Enabled = false
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.12 }, racineEdition)
local titreEdition = UI.texte({ Size = UDim2.fromOffset(560, 30), Position = UDim2.new(0.45, 0, 0.24, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center }, racineEdition)
UI.texte({ Size = UDim2.fromOffset(620, 24), Position = UDim2.new(0.45, 0, 0.24, 34), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Fais glisser un bouton pour le déplacer", TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, racineEdition)
local outils = UI.boite({ Size = UDim2.fromOffset(520, 132), Position = UDim2.new(0.45, 0, 0.24, 70), AnchorPoint = Vector2.new(0.5, 0) }, racineEdition)

local NOMS: { [string]: string } = {
	Tir = "Tirer", Tir2 = "Tirer (gauche)", Viser = "Viser", Dash = "Dash", Grappin = "Grappin", Glisser = "Glisser", Recharge = "Recharger",
	Auto = "Tir automatique", Montrer = "Montrer un ennemi", Scores = "Scores", Menu = "Menu", Armes = "Armes", Saut = "Sauter",
}
local ECHANTILLON = 1000

local function choisirBouton(b: Bouton?)
	choisi = b
	for _, x in boutons do
		x.contour.Color = if x == b then UI.JAUNE else UI.BLANC
	end
	barre.contour.Enabled, barre.contour.Transparency = b == barre, if b == barre then 0 else 1
	local p = if b then places[b.id] else nil
	titreEdition.Text = if b then `{NOMS[b.id]}  {if p then math.floor(p.taille + 0.5) else 100} %` else "Place tes boutons"
end

-- la place actuelle d'un bouton, prête à être changée
local function sienne(b: Bouton): Reglage
	local p = places[b.id]
	if not p then
		local ecran = camera.ViewportSize
		p = { x = b.objet.Position.X.Offset / ecran.X * ECHANTILLON, y = b.objet.Position.Y.Offset / ecran.Y * ECHANTILLON, taille = 100 }
		places[b.id] = p
	end
	return p
end

local glisse: { b: Bouton, e: InputObject, avant: Vector3 }? = nil
function deplacer(b: Bouton, e: InputObject)
	glisse = { b = b, e = e, avant = e.Position }
	choisirBouton(b)
end
UserInputService.InputChanged:Connect(function(e: InputObject)
	local g = glisse
	if g and edition and (e == g.e or (e.UserInputType == Enum.UserInputType.MouseMovement and g.e.UserInputType == Enum.UserInputType.MouseButton1)) then
		local d = e.Position - g.avant
		g.avant = e.Position
		local ecran = camera.ViewportSize
		local p = sienne(g.b)
		p.x = math.clamp(p.x + d.X / ecran.X * ECHANTILLON, 0, ECHANTILLON)
		p.y = math.clamp(p.y + d.Y / ecran.Y * ECHANTILLON, 0, ECHANTILLON)
		placer()
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	if glisse and (e == glisse.e or e.UserInputType == Enum.UserInputType.MouseButton1) then
		glisse = nil
	end
end)

local majVisible: () -> ()
local function editer(oui: boolean)
	toutRelacher()
	edition = oui
	glisse = nil
	ecranEdition.Enabled = oui
	gui.DisplayOrder = if oui then 41 else 2
	choisirBouton(nil)
	if not oui then
		placesLues = nil
	end
	majVisible()
	relire()
end
Etat.commandes.PlacerBoutons = function(debut: boolean)
	if debut then
		editer(true)
	end
end

local function agrandir(facteur: number)
	local b = choisi
	if b then
		local p = sienne(b)
		p.taille = math.clamp(p.taille + facteur, 50, 200)
		placer()
		choisirBouton(b)
	end
end
UI.bouton("PLUS PETIT", UDim2.fromOffset(252, 58), UDim2.fromOffset(0, 0), outils, { plein = true, couleur = UI.CLAIR, taille = 19, clic = function()
	agrandir(-10)
end })
UI.bouton("PLUS GRAND", UDim2.fromOffset(252, 58), UDim2.fromOffset(268, 0), outils, { plein = true, couleur = UI.CLAIR, taille = 19, clic = function()
	agrandir(10)
end })
UI.bouton("REMETTRE À ZÉRO", UDim2.fromOffset(252, 58), UDim2.fromOffset(0, 70), outils, { plein = true, couleur = UI.CLAIR, taille = 19, clic = function()
	table.clear(places)
	placer()
	choisirBouton(nil)
end })
UI.bouton("TERMINÉ", UDim2.fromOffset(252, 58), UDim2.fromOffset(268, 70), outils, { plein = true, couleur = UI.ACCENT, taille = 19, clic = function()
	Reglages.changer("placeBoutons", ecrire())
	editer(false)
end })

--------------------------------------------------------------------------------
-- Toucher deux fois l'écran pour tirer
--------------------------------------------------------------------------------

-- Un petit appui court, puis un autre au même endroit qu'on ne relâche pas : ça tire tant que le doigt reste.
-- (un doigt qui glisse pour tourner la vue ne compte jamais comme un appui)
local APPUI_COURT, ENTRE_DEUX, BOUGE = 0.2, 0.25, 14
local premier: { e: InputObject, debut: number, ou: Vector3 }? = nil
local appuiA, appuiOu = -10, Vector3.zero
local doigtTir: InputObject? = nil
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if pris or e.UserInputType ~= Enum.UserInputType.Touch or not gui.Enabled or edition or not Reglages.valeurs.doubleAppui then
		return
	end
	if e.Position.X < camera.ViewportSize.X * 0.4 then
		return -- à gauche, c'est le pouce qui fait courir
	end
	local t = os.clock()
	if t - appuiA < ENTRE_DEUX and (e.Position - appuiOu).Magnitude < 60 and not doigtTir then
		doigtTir, appuiA = e, -10
		tirer(true)
	else
		premier = { e = e, debut = t, ou = e.Position }
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	if e == doigtTir then
		doigtTir = nil
		tirer(false)
	elseif premier and e == premier.e then
		local t = os.clock()
		if t - premier.debut < APPUI_COURT and (e.Position - premier.ou).Magnitude < BOUGE then
			appuiA, appuiOu = t, e.Position
		end
		premier = nil
	end
end)

--------------------------------------------------------------------------------
-- À chaque image
--------------------------------------------------------------------------------

local vivantAvant: boolean? = nil
function majVisible()
	local visible = edition or (Entrees.genre() == "Tactile" and not Etat.menuOuvert and not Etat.hudCache)
	if gui.Enabled ~= visible then
		gui.Enabled = visible
		if not visible and doigtTir then
			doigtTir = nil
			tirer(false)
		end
	end
	if not visible then
		return
	end
	-- éliminé, ou le tableau des scores ouvert : seuls les boutons du haut restent
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local vivant = edition or (h ~= nil and h.Health > 0 and scores.doigt == nil)
	if vivant ~= vivantAvant then
		vivantAvant = vivant
		for _, b in boutons do
			if b ~= montrer then
				b.objet.Visible = vivant or b.pleine
				if not b.objet.Visible then
					relacher(b)
				end
			end
		end
	end
	montrer.objet.Visible = edition or (vivant and Etat.duel ~= nil and Etat.duel:GetAttribute("Mode") == "2V2")
end

local function allumer(b: Bouton, oui: boolean)
	if b.allume ~= oui then
		b.allume = oui
		peindre(b)
	end
end

-- Pendant ses premiers duels, le débutant lit le nom de chaque bouton sous son dessin
local NOMS_DUELS = 3
local ETIQUETTES: { { b: Bouton, nom: string } } = {
	{ b = parId.Tir, nom = "TIR" }, { b = parId.Tir2, nom = "TIR" }, { b = viser, nom = "VISER" }, { b = grappin, nom = "GRAPPIN" },
	{ b = glisser, nom = "GLISSE" }, { b = recharge, nom = "RECHARGE" }, { b = sautBouton, nom = "SAUT" },
}
local nomsVus = false
local function majNoms()
	local oui = ProfilLocal.recu and (ProfilLocal.donnees.stats.duels or 0) < NOMS_DUELS
	if oui == nomsVus then
		return
	end
	nomsVus = oui
	for _, n in ETIQUETTES do
		local dessin, etiquette = n.b.dessin, n.b.etiquette
		if dessin and etiquette then
			etiquette.Text = if oui then n.nom else ""
			dessin.cadre.Position = UDim2.fromScale(0.5, if oui then 0.4 else 0.5)
		end
	end
end

-- Le bouton dont parle le conseil affiché (Conseils.luau) bat doucement
local PAR_ACTION: { [string]: string } = { tirer = "Tir", saut = "Saut", dash = "Dash", grappin = "Grappin", glisser = "Glisser", auto = "Auto" }
local eclaire: Bouton? = nil
local function eclairer(t: number)
	local action = Etat.boutonConseil
	local b = if action then parId[PAR_ACTION[action] or ""] else nil
	if eclaire and eclaire ~= b then
		eclaire.contour.Color, eclaire.contour.Thickness = UI.BLANC, 2
		peindre(eclaire)
	end
	eclaire = b
	if b then
		local force = 0.5 + 0.5 * math.sin(t * 7)
		b.contour.Color, b.contour.Thickness, b.contour.Transparency = UI.JAUNE, 2 + 4 * force, 0.35 * (1 - force)
	end
end

local prochain = 0
local grappinPret = true
RunService.RenderStepped:Connect(function()
	majVisible()
	local t = os.clock()
	if not gui.Enabled or edition then
		return
	end
	eclairer(t)
	if t < prochain then
		return
	end
	prochain = t + 0.1
	cacherSautRoblox()
	-- l'état se lit sur les boutons : charges de dash, grappin prêt, arme en main, balles
	majNoms()
	local charges = if nomsVus then `DASH {Etat.chargesDash}` else tostring(Etat.chargesDash)
	local etiquette, dessinDash, dessinGrappin = dash.etiquette, dash.dessin, grappin.dessin
	if etiquette and dessinDash and etiquette.Text ~= charges then
		etiquette.Text = charges
		dessinDash:transparence(if Etat.chargesDash > 0 then 0.05 else 0.65)
	end
	local pret = Etat.grappinPretA <= t
	if dessinGrappin and pret ~= grappinPret then
		grappinPret = pret
		dessinGrappin:transparence(if pret then 0.05 else 0.65)
	end
	if grappin ~= eclaire then
		grappin.contour.Color = if pret and Etat.cibleGrappin then UI.JAUNE else UI.BLANC
	end
	allumer(viser, Etat.vise)
	allumer(auto, Reglages.valeurs.tirAuto)
	recharge.contour.Color = if (Etat.munitions[Etat.arme] or 1) <= 0 then UI.ROUGE else UI.BLANC
	local o = Reglages.valeurs.opaciteBoutons
	for _, c in cases do
		local enMain = c.nom == Etat.arme
		local n = Etat.munitions[c.nom] or 0
		c.objet.BackgroundColor3 = if enMain then UI.ACCENT else UI.FOND
		c.objet.BackgroundTransparency = 1 - (if enMain then 0.85 else 0.6) * math.max(o, 0.5)
		c.contour.Transparency = if enMain then 0.1 else 1 - 0.5 * o
		c.balles.Text = tostring(n)
		c.balles.TextColor3 = if n <= 0 then UI.ROUGE else UI.BLANC
	end
end)
