--!strict
-- ⚙️ RÉGLAGES : commandes, image, son, viseur ; et la liste des touches (clavier, manette ou téléphone)

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Entrees = require(script.Parent.Parent.Entrees)
local Etat = require(script.Parent.Parent.Etat)
local Reglages = require(script.Parent.Parent.Reglages)
local Sons = require(game:GetService("ReplicatedStorage").Shared.Sons)
local UI = require(script.Parent.Parent.UI)
local Viseur = require(script.Parent.Parent.Viseur)

local ReglagesPage = {}

function ReglagesPage.creer(parent: Frame)
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.05, ZIndex = 0 }, cadre)
	local valeurs = Reglages.valeurs :: any
	local afficheurs: { () -> () } = {}
	-- téléphone : tout est réduit de moitié ; les lignes et les boutons sont plus hauts, pour un doigt
	local tel = UI.telephone()
	local HAUT = if tel then 72 else 47

	local gauche = UI.creer("ScrollingFrame", {
		Size = UDim2.new(0.5, -84, 1, -120), Position = UDim2.fromOffset(64, 100), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 5, ScrollBarImageColor3 = UI.GRIS, CanvasSize = UDim2.new(),
	}, cadre) :: ScrollingFrame
	local y = 0

	local function section(nom: string)
		y += if y > 0 then 18 else 0
		UI.section(nom, UDim2.fromOffset(0, y), gauche)
		y += 36
	end
	local function ligne(nom: string, aide: string?): Frame
		local l = UI.boite({ Size = UDim2.new(1, -22, 0, HAUT), Position = UDim2.fromOffset(0, y) }, gauche)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), l)
		UI.texte({ Size = UDim2.new(0.48, 0, 0, 20), Position = UDim2.new(0, 0, 0.5, if aide then -20 else -10), Text = nom, TextSize = 19, Font = UI.TEXTE }, l)
		if aide then
			UI.texte({ Size = UDim2.new(0.8, 0, 0, 18), Position = UDim2.new(0, 0, 0.5, if tel then 4 else 1), Text = aide, TextSize = 15, Font = UI.TEXTE, TextColor3 = UI.GRIS }, l)
		end
		y += HAUT
		return l
	end

	local function curseur(nom: string, min: number, max: number, pas: number, cle: string, format: (number) -> string)
		local l = ligne(nom)
		local barre = UI.cadre({ Size = UDim2.new(0.52, -86, 0, 4), Position = UDim2.new(0.48, 0, 0.5, -2), BackgroundColor3 = UI.CLAIR }, l)
		local rempli = UI.cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.ACCENT }, barre)
		local poignee = UI.cadre({ Size = if tel then UDim2.fromOffset(18, 40) else UDim2.fromOffset(12, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = UI.BLANC }, barre)
		UI.arrondi(poignee)
		local t = UI.texte({ Size = UDim2.fromOffset(76, 20), Position = UDim2.new(1, 0, 0.5, -10), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right }, l)
		local function afficher()
			local v = valeurs[cle] :: number
			local f = math.clamp((v - min) / (max - min), 0, 1)
			rempli.Size = UDim2.fromScale(f, 1)
			poignee.Position = UDim2.fromScale(f, 0.5)
			t.Text = format(v)
		end
		table.insert(afficheurs, afficher)
		local doigt: InputObject? = nil -- celui qui tient le curseur (la page ne défile pas pendant ce temps)
		local function regler(x: number)
			local f = math.clamp((x - barre.AbsolutePosition.X) / math.max(barre.AbsoluteSize.X, 1), 0, 1)
			Reglages.changer(cle, math.floor((min + f * (max - min)) / pas + 0.5) * pas)
			afficher()
		end
		local zone = UI.creer("TextButton", { Size = UDim2.new(1, 24, 0, HAUT - 11), Position = UDim2.new(0, -12, 0.5, -(HAUT - 11) / 2), BackgroundTransparency = 1, Text = "" }, barre) :: TextButton
		zone.InputBegan:Connect(function(e: InputObject)
			if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
				doigt = e
				gauche.ScrollingEnabled = false
				regler(e.Position.X)
			end
		end)
		-- à la manette : le curseur choisi se règle avec la croix, à gauche et à droite
		zone.NextSelectionLeft, zone.NextSelectionRight = zone, zone
		UserInputService.InputBegan:Connect(function(e: InputObject)
			local sens = if e.KeyCode == Enum.KeyCode.DPadLeft then -1 elseif e.KeyCode == Enum.KeyCode.DPadRight then 1 else 0
			if sens ~= 0 and cadre.Visible and GuiService.SelectedObject == zone then
				local saut = math.max(pas, (max - min) / 20)
				Reglages.changer(cle, math.clamp(math.floor((valeurs[cle] + sens * saut) / pas + 0.5) * pas, min, max))
				afficher()
			end
		end)
		UserInputService.InputChanged:Connect(function(e: InputObject)
			if doigt and (e == doigt or (e.UserInputType == Enum.UserInputType.MouseMovement and doigt.UserInputType == Enum.UserInputType.MouseButton1)) then
				regler(e.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(e: InputObject)
			if doigt and (e == doigt or e.UserInputType == Enum.UserInputType.MouseButton1) then
				doigt = nil
				gauche.ScrollingEnabled = true
			end
		end)
	end

	local function interrupteur(nom: string, aide: string?, cle: string)
		local l = ligne(nom, aide)
		local fond = UI.cadre({ Size = UDim2.fromOffset(56, 28), Position = UDim2.new(1, 0, 0.5, -14), AnchorPoint = Vector2.new(1, 0) }, l)
		UI.arrondi(fond)
		local bille = UI.cadre({ Size = UDim2.fromOffset(24, 20), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = UI.BLANC }, fond)
		UI.arrondi(bille, 2)
		local function afficher()
			local v = valeurs[cle] == true
			UI.anim(fond, 0.15, { BackgroundColor3 = if v then UI.ACCENT else UI.CLAIR })
			UI.anim(bille, 0.15, { Position = UDim2.fromOffset(if v then 28 else 4, 4) })
		end
		table.insert(afficheurs, afficher)
		if tel then
			UI.creer("UIScale", { Scale = 1.4 }, fond)
			fond.AnchorPoint, fond.Position = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)
		end
		-- (au doigt, toute la ligne répond)
		UI.zone(if tel then l else fond, function()
			Reglages.changer(cle, not (valeurs[cle] == true))
			afficher()
		end)
	end

	-- une ligne avec quelques mots ; celui qui est choisi est en bleu
	-- `affiches` : ce qu'on écrit à la place du nom enregistré
	local function choix(nom: string, options: { string }, cle: string, large: number?, apres: (() -> ())?, sous: string?, affiches: { [string]: string }?)
		local l = ligne(nom, sous)
		local pas = large or 53
		local mots: { [string]: TextLabel } = {}
		local function afficher()
			for o, m in mots do
				m.BackgroundTransparency = if o == valeurs[cle] then 0 else 1
				m.TextColor3 = if o == valeurs[cle] then UI.BLANC else UI.GRIS
			end
		end
		for i, o in options do
			local m = UI.texte({ Size = UDim2.fromOffset(pas - 3, if tel then 56 else 32), Position = UDim2.new(1, (i - 1 - #options) * pas + 3, 0.5, if tel then -28 else -16), Text = if affiches and affiches[o] then affiches[o] else o, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = UI.ACCENT }, l)
			UI.arrondi(m)
			mots[o] = m
			UI.zone(m, function()
				if apres then
					apres()
				end
				Reglages.changer(cle, o)
				afficher()
			end)
		end
		table.insert(afficheurs, afficher)
	end

	local function pourcent(v: number): string
		return `{math.floor(v * 100 + 0.5)} %`
	end
	local function decimal(v: number): string
		return string.format("%.2f", v)
	end
	section("LANGUE")
	choix("Langue / Language", { "Auto", "Français", "English", "Español", "Português" }, "langue", 84)
	if UserInputService.TouchEnabled then
		section("TÉLÉPHONE ET TABLETTE")
		local l = ligne("Boutons à l'écran", "Mets-les où tu veux, à la taille que tu veux")
		UI.bouton("PLACER", if tel then UDim2.fromOffset(150, 56) else UDim2.fromOffset(130, 38), UDim2.new(1, 0, 0.5, if tel then -28 else -19), l, { plein = true, couleur = UI.ACCENT, taille = 17, clic = function()
			local f = Etat.commandes.PlacerBoutons
			if f then
				f(true)
			end
		end }).objet.AnchorPoint = Vector2.new(1, 0)
		curseur("Taille des boutons", 0.7, 1.4, 0.05, "tailleBoutons", pourcent)
		curseur("Opacité des boutons", 0.2, 1, 0.05, "opaciteBoutons", pourcent)
		curseur("Sensibilité au doigt", 0.2, 3, 0.05, "sensibiliteTactile", decimal)
		interrupteur("Virages rapides", "Un geste vif du doigt tourne la vue plus loin", "viragesVifs")
		interrupteur("Tir automatique", "Vise un ennemi : l'arme tire toute seule (bouton AUTO)", "tirAuto")
		choix("Vitesse du tir automatique", { "Lent", "Normal", "Rapide" }, "vitesseTirAuto", 74)
		interrupteur("Double appui pour tirer", "Touche deux fois l'écran, sans lâcher la deuxième fois", "doubleAppui")
	end
	section("COMMANDES")
	if not Reglages.mobile then
		curseur("Sensibilité", 0.2, 3, 0.05, "sensibilite", decimal)
	end
	curseur("Sensibilité en visant", 0.3, 1.5, 0.05, "sensibiliteVisee", decimal)
	interrupteur("Sprint automatique", "Sans ça, il faut tenir Maj pour courir", "sprintAuto")
	interrupteur("Aide à la visée en l'air", "Garde le viseur posé sur l'adversaire pendant un saut", "aideAir")
	interrupteur("Aide à la visée au sol", "Seulement à la manette et au téléphone", "aideManette")
	curseur("Force de l'aide au sol", 0.4, 1.6, 0.1, "forceAide", pourcent)
	interrupteur("Vibrations de la manette", nil, "vibrations")
	section("IMAGE")
	curseur("Champ de vision", 70, 110, 1, "fov", function(v)
		return `{math.floor(v + 0.5)}°`
	end)
	curseur("Luminosité", -1, 1, 0.05, "luminosite", function(v)
		return (if v > 0.01 then "+" else "") .. `{math.floor(v * 100 + (if v < 0 then -0.5 else 0.5)) // 1} %`
	end)
	curseur("Halo des lumières", 0, 2, 0.1, "halo", pourcent)
	interrupteur("Contour des adversaires", nil, "contours")
	choix("Couleur du contour", { "Auto", "Rouge", "Cyan", "Vert", "Jaune", "Rose" }, "couleurContour", if UserInputService.TouchEnabled then 74 else 60)
	interrupteur("Auras autour des armes", nil, "auras")
	-- (« Auto » baisse la qualité toute seule si le jeu rame ; les deux anciens réglages ne servent plus)
	choix("Qualité", { "Auto", "Haute", "Moyenne", "Basse" }, Reglages.cleQualite, 82, function()
		Reglages.changer("effetsReduits", false)
		Reglages.changer("qualiteAuto", true)
	end, if Reglages.mobile then "Mode téléphone : image plus simple, jeu plus fluide" else nil, if Reglages.mobile then { Auto = "Téléphone" } else nil)
	section("CONFORT")
	do
		local l = ligne("Mode confort", "Si le mouvement te donne mal à la tête : coupe tout d'un coup")
		local b = UI.bouton("", if tel then UDim2.fromOffset(150, 56) else UDim2.fromOffset(120, 32), UDim2.new(1, 0, 0.5, if tel then -28 else -16), l, { plein = true, taille = 17, clic = function()
			local activer = not Reglages.confort()
			for _, cle in Reglages.CONFORT do
				Reglages.changer(cle, not activer)
			end
			for _, f in afficheurs do
				f()
			end
		end })
		b.objet.AnchorPoint = Vector2.new(1, 0)
		table.insert(afficheurs, function()
			b:texte(if Reglages.confort() then "ACTIVÉ" else "ACTIVER")
			b:couleur(if Reglages.confort() then UI.ACCENT else UI.CLAIR)
		end)
	end
	interrupteur("La caméra penche", "Course murale, virages, glissade", "inclinaison")
	interrupteur("L'image s'élargit avec la vitesse", nil, "fovVitesse")
	interrupteur("Traits de vitesse", nil, "lignesVitesse")
	interrupteur("Balancement de la tête", nil, "balancement")
	interrupteur("Secousses de caméra", nil, "secousses")
	section("SON")
	curseur("Volume des effets", 0, 1, 0.05, "volumeEffets", pourcent)
	gauche.CanvasSize = UDim2.fromOffset(0, y + 20)

	-- le viseur
	local droite = UI.boite({ Size = UDim2.new(0.5, -104, 0, if tel then 400 else 290), Position = UDim2.new(0.5, 40, 0, 100) }, cadre)
	UI.section("VISEUR", UDim2.fromOffset(0, 0), droite)
	local apercu = UI.cadre({ Size = UDim2.fromOffset(200, 200), Position = UDim2.fromOffset(0, 40), BackgroundColor3 = Color3.fromRGB(92, 100, 108), ClipsDescendants = true }, droite)
	UI.arrondi(apercu)
	local mire = Viseur.creer(apercu)
	mire:maj(7)
	local boutonsForme: { [string]: UI.Bouton } = {}
	local pastilles: { [string]: UIStroke } = {}
	local formes = UI.boite({ Size = UDim2.new(1, -224, 0, if tel then 208 else 140), Position = UDim2.fromOffset(224, 40) }, droite)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, if tel then 64 else 42), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, formes)
	local function afficherViseur()
		mire:style(valeurs.viseur, valeurs.couleurViseur, valeurs.tailleViseur)
		for forme, b in boutonsForme do
			b:couleur(if forme == valeurs.viseur then UI.ACCENT else UI.CLAIR)
		end
		for couleur, t in pastilles do
			t.Transparency = if couleur == valeurs.couleurViseur then 0 else 1
		end
	end
	for i, forme in Viseur.STYLES do
		boutonsForme[forme] = UI.bouton(Viseur.NOMS[forme], UDim2.fromScale(1, 1), UDim2.new(), formes, { plein = true, taille = 18, ordre = i, clic = function()
			Reglages.changer("viseur", forme)
			afficherViseur()
		end })
	end
	for i, couleur in Viseur.COULEURS do
		local p = UI.cadre({ Size = if tel then UDim2.fromOffset(62, 56) else UDim2.fromOffset(40, 36), Position = if tel then UDim2.fromOffset(227 + (i - 1) * 72, 262) else UDim2.fromOffset(227 + (i - 1) * 52, 201), BackgroundColor3 = Viseur.VALEURS[couleur] }, droite)
		UI.arrondi(p)
		pastilles[couleur] = UI.contour(p, UI.BLANC, 1, 3)
		UI.zone(p, function()
			Reglages.changer("couleurViseur", couleur)
			afficherViseur()
		end)
	end
	table.insert(afficheurs, afficherViseur)

	-- la taille du viseur : cinq boutons sous l'aperçu
	local tailles: { [number]: UI.Bouton } = {}
	UI.texte({ Size = UDim2.fromOffset(74, 30), Position = UDim2.fromOffset(0, if tel then 352 else 250), Text = "Taille", TextSize = 19, Font = UI.TEXTE }, droite)
	local function afficherTaille()
		for v, b in tailles do
			b:couleur(if math.abs(v - valeurs.tailleViseur) < 0.01 then UI.ACCENT else UI.CLAIR)
		end
	end
	for i, v in { 0.6, 0.8, 1, 1.4, 1.8 } do
		tailles[v] = UI.bouton(({ "Petit", "Moyen", "Normal", "Grand", "Géant" })[i], if tel then UDim2.fromOffset(108, 60) else UDim2.fromOffset(86, 32), if tel then UDim2.fromOffset(78 + (i - 1) * 114, 337) else UDim2.fromOffset(78 + (i - 1) * 90, 249), droite, { plein = true, taille = 17, clic = function()
			Reglages.changer("tailleViseur", v)
			afficherViseur()
			afficherTaille()
		end })
	end
	table.insert(afficheurs, afficherTaille)

	-- les touches
	local touches = UI.boite({ Size = UDim2.new(0.5, -104, 1, -450), Position = UDim2.new(0.5, 40, 0, 414) }, cadre)
	UI.section("TOUCHES", UDim2.fromOffset(0, 0), touches)
	local K = Enum.KeyCode
	local T = UI.touche
	local E = Entrees.touche
	local function listeTouches(): { { string } }
		local liste: { { string } } = {
			{ E("courir"), "Courir" },
			{ E("saut"), "Saut, double saut" },
			{ `{E("saut")} (mur)`, "Saut mural" },
			{ if Entrees.genre() == "Clavier" then `{E("glisser")} / Ctrl` else E("glisser"), "Glisser, plonger" },
			{ E("dash"), "Dash" },
			{ E("grappin"), "Grappin" },
			{ E("tirer"), "Tirer" },
			{ E("viser"), "Viser" },
			{ E("recharger"), "Recharger" },
			{ if Entrees.genre() == "Clavier" then T(K.V) else E("recharger"), if Entrees.genre() == "Clavier" then "Admirer ton arme" else "Chargeur plein : admirer ton arme" },
			{ if Entrees.genre() == "Clavier" then `{E("armes")}, molette` else E("armes"), "Armes" },
			{ E("signaler"), "Montrer un ennemi (2V2)" },
			{ E("scores"), "Tableau des scores" },
			{ E("menu"), "Menu" },
		}
		if Entrees.genre() == "Clavier" then
			for _, l in { { T(K.K), "Arsenal" }, { T(K.B), "Boutique" }, { T(K.P), "Réglages" }, { T(K.H), "Aide" } } do
				table.insert(liste, l)
			end
		end
		return liste
	end
	local grille = UI.boite({ Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40) }, touches)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.5, -8, 1 / 9, -6), CellPadding = UDim2.fromOffset(16, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	local function majTouches()
		UI.vider(grille)
		for i, l in listeTouches() do
			local c = UI.boite({ LayoutOrder = i }, grille)
			local t = UI.texte({ Size = UDim2.new(0.44, 0, 1, 0), Text = l[1], TextSize = 17, BackgroundColor3 = UI.CLAIR, TextXAlignment = Enum.TextXAlignment.Center }, c)
			UI.arrondi(t)
			UI.texte({ Size = UDim2.new(0.52, 0, 1, 0), Position = UDim2.fromScale(0.48, 0), Text = l[2], Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, c)
		end
	end
	majTouches()
	Entrees.surChangement(majTouches)
	-- pas la place sur un téléphone : l'aide du début de partie dit déjà à quoi sert chaque bouton
	local function placerTouches()
		touches.Visible = not UI.telephone()
	end
	placerTouches()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placerTouches)

	local function maj()
		for _, f in afficheurs do
			f()
		end
	end
	return {
		cadre = cadre,
		vitrine = false,
		ouvrir = function(_: any)
			placerTouches()
			maj()
			Sons.jouer("menu_survol", { groupe = "Interface", volume = 0 })
		end,
		fermer = function() end,
		maj = function() end,
	}
end

return ReglagesPage
