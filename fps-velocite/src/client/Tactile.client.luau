--!strict
-- 📱 LES COMMANDES TACTILES : tous les boutons du jeu autour du bouton de saut de Roblox.
-- Tir et viser suivent le doigt : on peut tirer et tourner la vue en même temps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local camera = workspace.CurrentCamera
local SENSIBILITE = 0.0052 -- radians par pixel de doigt

local gui = UI.creer("ScreenGui", {
	Name = "TactileVelocite", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2, Enabled = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")) :: ScreenGui

type Bouton = { nom: string, icone: string, dessin: Icones.Icone, etiquette: TextLabel, objet: TextButton, contour: UIStroke, place: (number, Vector2) -> (UDim2, number), doigt: InputObject?, avant: Vector3 }
local boutons: { Bouton } = {}

local function commande(nom: string, debut: boolean)
	local f = Etat.commandes[nom]
	if f then
		f(debut)
	end
end

-- `place(t, saut)` : où poser le bouton ; t = la taille du bouton de saut, saut = son centre depuis le coin bas droit
local function bouton(nom: string, icone: string, texte: string, place: (number, Vector2) -> (UDim2, number), viseAussi: boolean?, appui: (boolean) -> ())
	local objet = UI.creer("TextButton", {
		Name = nom, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.55,
		AutoButtonColor = false, BorderSizePixel = 0,
	}, gui) :: TextButton
	UI.arrondi(objet, 100)
	local dessin = Icones.creer(objet, icone, 20, UI.BLANC, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if texte == "" then 0.5 else 0.4) })
	local etiquette = UI.texte({ Text = texte, Size = UDim2.fromScale(1, 0.24), Position = UDim2.fromScale(0, 0.64), TextXAlignment = Enum.TextXAlignment.Center }, objet)
	local b: Bouton = { nom = nom, icone = icone, dessin = dessin, etiquette = etiquette, objet = objet, contour = UI.contour(objet, UI.BLANC, 0.55, 2), place = place, doigt = nil, avant = Vector3.zero }
	table.insert(boutons, b)
	local function relacher()
		if b.doigt then
			b.doigt = nil
			objet.BackgroundColor3, objet.BackgroundTransparency = UI.FOND, 0.55
			appui(false)
		end
	end
	objet.InputBegan:Connect(function(e: InputObject)
		if e.UserInputType ~= Enum.UserInputType.Touch or b.doigt or e.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		b.doigt, b.avant = e, e.Position
		objet.BackgroundColor3, objet.BackgroundTransparency = UI.ACCENT, 0.25
		appui(true)
	end)
	local uis = game:GetService("UserInputService")
	-- le doigt peut sortir du bouton : on suit le doigt, pas le bouton
	uis.InputChanged:Connect(function(e: InputObject)
		if viseAussi and b.doigt == e then
			local d = e.Position - b.avant
			b.avant = e.Position
			local zoom = if Etat.zoomFov then camera.FieldOfView / Reglages.valeurs.fov * Reglages.valeurs.sensibiliteVisee else 1
			Etat.tourner -= Vector2.new(d.X, d.Y) * (SENSIBILITE * Reglages.valeurs.sensibilite * zoom)
		end
	end)
	uis.InputEnded:Connect(function(e: InputObject)
		if b.doigt == e then
			relacher()
		end
	end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled then
			relacher()
		end
	end)
	return b
end

-- autour du bouton de saut (en bas à droite), en nombre de fois sa taille
local function autour(dx: number, dy: number, taille: number): (number, Vector2) -> (UDim2, number)
	return function(t: number, saut: Vector2)
		return UDim2.new(1, saut.X + dx * t, 1, saut.Y + dy * t), taille * t
	end
end

bouton("VelociteTir", "tir", "", autour(-1.35, -0.1, 1.15), true, function(d)
	commande("VelociteTir", d)
end)
-- le même à gauche : on tire du pouce gauche en visant du droit
bouton("VelociteTir", "tir", "", function(t: number, _saut: Vector2)
	return UDim2.new(0, t * 0.85, 0.48, 0), t * 0.9
end, true, function(d)
	commande("VelociteTir", d)
end)
local viser = bouton("VelociteVisee", "arsenal", "", autour(-1.9, -1.2, 0.82), true, function(d)
	if d then -- un appui vise, un autre arrête
		commande("VelociteVisee", not Etat.vise)
	end
end)
local dash = bouton("VelociteDash", "dash", "2", autour(0.05, -1.12, 0.86), false, function(d)
	commande("VelociteDash", d)
end)
local grappin = bouton("VelociteGrappin", "grappin", "", autour(-0.93, -1.2, 0.9), true, function(d)
	commande("VelociteGrappin", d)
end)
bouton("VelociteGlisser", "glisse", "", autour(-2.45, -0.05, 0.86), false, function(d)
	commande("VelociteGlisser", d)
end)
local recharge = bouton("VelociteRecharge", "recharge", "", autour(0.1, -2.05, 0.76), false, function(d)
	commande("VelociteRecharge", d)
end)
local arme = bouton("ArmeSuivante", "Pulsar", "PULSAR", autour(-0.85, -2.15, 0.8), false, function(d)
	if d then
		commande("ArmeSuivante", true)
	end
end)
-- en 2V2 seulement : montrer un ennemi à son coéquipier
local montrer = bouton("Signaler", "arsenal", "MONTRER", autour(-1.75, -2.2, 0.76), false, function(d)
	commande("Signaler", d)
end)
montrer.objet.Visible = false
-- en haut : scores et menu
bouton("Scores", "scores", "", function(t: number)
	return UDim2.new(1, -t * 1.45, 0, t * 0.5), t * 0.72
end, false, function(d)
	commande("Scores", d)
end)
bouton("Menu", "menu", "", function(t: number)
	return UDim2.new(1, -t * 0.6, 0, t * 0.5), t * 0.72
end, false, function(d)
	if d then
		commande("Menu", true)
	end
end)

-- l'icône occupe la moitié du bouton (une arme, plus longue, en prend les trois quarts)
local function dimensionner(b: Bouton, taille: number)
	local large = Armes.liste[b.icone] ~= nil
	b.dessin.cadre.Size = if large then UDim2.fromOffset(taille * 0.78, taille * 0.36) else UDim2.fromOffset(taille * 0.48, taille * 0.48)
	b.etiquette.TextSize = math.floor(taille * (if large then 0.15 else 0.2))
end

-- Le bouton de saut de Roblox : 70 pixels sur téléphone, 120 sur tablette
local function placer()
	local v = camera.ViewportSize
	local petit = math.min(v.X, v.Y) <= 500
	local t = if petit then 70 else 120
	local saut = if petit then Vector2.new(-60, -55) else Vector2.new(-110, -150)
	for _, b in boutons do
		local position, taille = b.place(t, saut)
		b.objet.Position = position
		b.objet.Size = UDim2.fromOffset(taille, taille)
		dimensionner(b, taille)
	end
end
placer()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placer)

local prochain = 0
local grappinPret = true
RunService.RenderStepped:Connect(function()
	local visible = Entrees.genre() == "Tactile" and not Etat.menuOuvert and not Etat.hudCache
	if gui.Enabled ~= visible then
		gui.Enabled = visible
	end
	local t = os.clock()
	if not visible or t < prochain then
		return
	end
	prochain = t + 0.1
	-- l'état se lit sur les boutons : charges de dash, grappin prêt, arme en main
	local charges = tostring(Etat.chargesDash)
	if dash.etiquette.Text ~= charges then
		dash.etiquette.Text = charges
		dash.dessin:transparence(if Etat.chargesDash > 0 then 0.05 else 0.65)
	end
	local pret = Etat.grappinPretA <= t
	if pret ~= grappinPret then
		grappinPret = pret
		grappin.dessin:transparence(if pret then 0.05 else 0.65)
	end
	grappin.contour.Color = if pret and Etat.cibleGrappin then UI.JAUNE else UI.BLANC
	montrer.objet.Visible = Etat.duel ~= nil and Etat.duel:GetAttribute("Mode") == "2V2"
	viser.contour.Color = if Etat.vise then UI.JAUNE else UI.BLANC
	recharge.contour.Color = if (Etat.munitions[Etat.arme] or 1) <= 0 then UI.ROUGE else UI.BLANC
	local a = Armes.liste[Etat.arme]
	if a and arme.icone ~= Etat.arme then
		arme.icone = Etat.arme
		arme.etiquette.Text = a.affichage
		arme.dessin.cadre:Destroy()
		arme.dessin = Icones.creer(arme.objet, Etat.arme, 20, UI.BLANC, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4) })
		dimensionner(arme, arme.objet.Size.X.Offset)
	end
end)
