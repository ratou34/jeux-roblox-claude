--!strict
-- ⚙️ RÉGLAGES : commandes, image, son, viseur ; et la liste des touches

local UserInputService = game:GetService("UserInputService")

local Reglages = require(script.Parent.Parent.Reglages)
local Sons = require(game:GetService("ReplicatedStorage").Shared.Sons)
local UI = require(script.Parent.Parent.UI)
local Viseur = require(script.Parent.Parent.Viseur)

local ReglagesPage = {}

function ReglagesPage.creer(parent: Frame)
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, ZIndex = 0 }, cadre)
	local valeurs = Reglages.valeurs :: any
	local afficheurs: { () -> () } = {}

	local gauche = UI.panneau({ Size = UDim2.new(0.5, -90, 1, -150), Position = UDim2.fromOffset(80, 110) }, cadre)
	local y = 18

	local function section(nom: string, couleur: Color3)
		UI.section(nom, UDim2.fromOffset(24, y), gauche, couleur)
		y += 36
	end
	local function ligne(nom: string, aide: string?): Frame
		local l = UI.boite({ Size = UDim2.new(1, -48, 0, 44), Position = UDim2.fromOffset(24, y) }, gauche)
		UI.texte({ Size = UDim2.new(0.48, 0, 0, 20), Position = UDim2.fromOffset(0, if aide then 2 else 11), Text = nom, TextSize = 15 }, l)
		if aide then
			UI.texte({ Size = UDim2.new(0.5, 0, 0, 16), Position = UDim2.fromOffset(0, 22), Text = aide, TextSize = 12, Font = UI.TEXTE, TextColor3 = UI.GRIS }, l)
		end
		y += 47
		return l
	end

	local function curseur(nom: string, min: number, max: number, pas: number, cle: string, format: (number) -> string)
		local l = ligne(nom)
		local barre = UI.cadre({ Size = UDim2.new(0.52, -86, 0, 8), Position = UDim2.new(0.48, 0, 0.5, -4), BackgroundColor3 = UI.CLAIR }, l)
		UI.arrondi(barre, 4)
		local rempli = UI.cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.CYAN }, barre)
		UI.arrondi(rempli, 4)
		local poignee = UI.cadre({ Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = UI.BLANC }, barre)
		UI.arrondi(poignee, 10)
		UI.contour(poignee, UI.CYAN, 0, 2)
		local t = UI.texte({ Size = UDim2.fromOffset(76, 20), Position = UDim2.new(1, 0, 0.5, -10), AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right }, l)
		local function afficher()
			local v = valeurs[cle] :: number
			local f = math.clamp((v - min) / (max - min), 0, 1)
			rempli.Size = UDim2.fromScale(f, 1)
			poignee.Position = UDim2.fromScale(f, 0.5)
			t.Text = format(v)
		end
		table.insert(afficheurs, afficher)
		local glisse = false
		local function regler(x: number)
			local f = math.clamp((x - barre.AbsolutePosition.X) / math.max(barre.AbsoluteSize.X, 1), 0, 1)
			Reglages.changer(cle, math.floor((min + f * (max - min)) / pas + 0.5) * pas)
			afficher()
		end
		local zone = UI.creer("TextButton", { Size = UDim2.new(1, 24, 0, 36), Position = UDim2.new(0, -12, 0.5, -18), BackgroundTransparency = 1, Text = "" }, barre) :: TextButton
		zone.InputBegan:Connect(function(e: InputObject)
			if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
				glisse = true
				regler(e.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(e: InputObject)
			if glisse and (e.UserInputType == Enum.UserInputType.MouseMovement or e.UserInputType == Enum.UserInputType.Touch) then
				regler(e.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(e: InputObject)
			if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
				glisse = false
			end
		end)
	end

	local function interrupteur(nom: string, aide: string?, cle: string)
		local l = ligne(nom, aide)
		local fond = UI.cadre({ Size = UDim2.fromOffset(64, 30), Position = UDim2.new(1, 0, 0.5, -15), AnchorPoint = Vector2.new(1, 0) }, l)
		UI.arrondi(fond, 15)
		local bille = UI.cadre({ Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = UI.BLANC }, fond)
		UI.arrondi(bille, 11)
		local function afficher()
			local v = valeurs[cle] == true
			UI.anim(fond, 0.15, { BackgroundColor3 = if v then UI.CYAN else UI.CLAIR })
			UI.anim(bille, 0.15, { Position = UDim2.fromOffset(if v then 38 else 4, 4) })
		end
		table.insert(afficheurs, afficher)
		UI.zone(fond, function()
			Reglages.changer(cle, not (valeurs[cle] == true))
			afficher()
		end)
	end

	local function pourcent(v: number): string
		return `{math.floor(v * 100 + 0.5)} %`
	end
	local function decimal(v: number): string
		return string.format("%.2f", v)
	end
	section("COMMANDES", UI.CYAN)
	curseur("Sensibilité de la souris", 0.2, 3, 0.05, "sensibilite", decimal)
	curseur("Sensibilité en visant", 0.3, 1.5, 0.05, "sensibiliteVisee", decimal)
	interrupteur("Sprint automatique", "Sans ça, il faut tenir Maj pour courir", "sprintAuto")
	section("IMAGE", UI.MAGENTA)
	curseur("Champ de vision", 70, 110, 1, "fov", function(v)
		return `{math.floor(v + 0.5)}°`
	end)
	interrupteur("Auras autour des armes", nil, "auras")
	interrupteur("Effets réduits", "Si le jeu rame : moins de particules, d'ombres et de lumières", "effetsReduits")
	interrupteur("Balancement de la tête", nil, "balancement")
	interrupteur("Secousses de caméra", nil, "secousses")
	section("SON", UI.VERT)
	curseur("Volume des effets", 0, 1, 0.05, "volumeEffets", pourcent)

	-- le viseur
	local droite = UI.panneau({ Size = UDim2.new(0.5, -90, 0, 300), Position = UDim2.new(0.5, 10, 0, 110) }, cadre)
	UI.section("VISEUR", UDim2.fromOffset(24, 18), droite, UI.JAUNE)
	local apercu = UI.cadre({ Size = UDim2.fromOffset(200, 200), Position = UDim2.fromOffset(24, 58), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, droite)
	UI.arrondi(apercu, 10)
	UI.degrade(apercu, Color3.fromRGB(70, 100, 140), Color3.fromRGB(40, 44, 58))
	local mire = Viseur.creer(apercu)
	mire:maj(7)
	local boutonsForme: { [string]: UI.Bouton } = {}
	local pastilles: { [string]: UIStroke } = {}
	local formes = UI.boite({ Size = UDim2.new(1, -270, 0, 110), Position = UDim2.fromOffset(246, 58) }, droite)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 36), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, formes)
	local function afficherViseur()
		mire:style(valeurs.viseur, valeurs.couleurViseur)
		for forme, b in boutonsForme do
			b:couleur(if forme == valeurs.viseur then UI.JAUNE else UI.CLAIR)
		end
		for couleur, t in pastilles do
			t.Transparency = if couleur == valeurs.couleurViseur then 0 else 0.8
		end
	end
	for i, forme in Viseur.STYLES do
		boutonsForme[forme] = UI.bouton(Viseur.NOMS[forme], UDim2.fromScale(1, 1), UDim2.new(), formes, { taille = 14, ordre = i, clic = function()
			Reglages.changer("viseur", forme)
			afficherViseur()
		end })
	end
	for i, couleur in Viseur.COULEURS do
		local p = UI.cadre({ Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(248 + (i - 1) * 50, 214), BackgroundColor3 = Viseur.VALEURS[couleur] }, droite)
		UI.arrondi(p, 19)
		pastilles[couleur] = UI.contour(p, UI.BLANC, 0.8, 4)
		UI.zone(p, function()
			Reglages.changer("couleurViseur", couleur)
			afficherViseur()
		end)
	end
	table.insert(afficheurs, afficherViseur)

	-- les touches
	local touches = UI.panneau({ Size = UDim2.new(0.5, -90, 1, -470), Position = UDim2.new(0.5, 10, 0, 430) }, cadre)
	UI.section("TOUCHES", UDim2.fromOffset(24, 18), touches, UI.ORANGE)
	local K = Enum.KeyCode
	local T = UI.touche
	local LISTE = {
		{ T(K.W) .. T(K.A) .. T(K.S) .. T(K.D), "Courir" },
		{ "Espace", "Saut, double saut" },
		{ "Espace (mur)", "Saut mural" },
		{ `{T(K.C)} / Ctrl`, "Glisser, plonger" },
		{ T(K.Q), "Dash" },
		{ T(K.E), "Grappin" },
		{ "Clic gauche", "Tirer" },
		{ "Clic droit", "Viser" },
		{ T(K.R), "Recharger" },
		{ "1 2 3 4, molette", "Armes" },
		{ "Tab", "Tableau des scores" },
		{ "M", "Menu" },
		{ T(K.K), "Arsenal" },
		{ T(K.B), "Boutique" },
		{ T(K.P), "Réglages" },
		{ T(K.H), "Aide" },
	}
	local grille = UI.boite({ Size = UDim2.new(1, -48, 1, -66), Position = UDim2.fromOffset(24, 52) }, touches)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.5, -8, 0.125, -6), CellPadding = UDim2.fromOffset(16, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	for i, l in LISTE do
		local c = UI.boite({ LayoutOrder = i }, grille)
		local t = UI.texte({ Size = UDim2.new(0.44, 0, 1, 0), Text = l[1], TextSize = 13, BackgroundColor3 = UI.CLAIR, TextXAlignment = Enum.TextXAlignment.Center }, c)
		UI.arrondi(t, 6)
		UI.texte({ Size = UDim2.new(0.52, 0, 1, 0), Position = UDim2.fromScale(0.48, 0), Text = l[2], Font = UI.TEXTE, TextSize = 14, TextColor3 = UI.GRIS }, c)
	end

	local function maj()
		for _, f in afficheurs do
			f()
		end
	end
	return {
		cadre = cadre,
		vitrine = false,
		ouvrir = function(_: any)
			maj()
			Sons.jouer("menu_survol", { groupe = "Interface", volume = 0 })
		end,
		fermer = function() end,
		maj = function() end,
	}
end

return ReglagesPage
