--!strict
-- 🗺️ LES CARTES DANS L'INTERFACE : leur photo pour choisir une carte et pour le vote, et leur plan vu du dessus pour la mini-carte
-- (et à la place de la photo, tant que Roblox ne l'a pas chargée).

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local PhotosCartes = require(ReplicatedStorage.Shared.PhotosCartes)
local Plans = require(ReplicatedStorage.Shared.PlansCartes)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local CartesUI = {}

CartesUI.DEMI = 262 -- le plan montre la carte de -262 à +262 studs
CartesUI.DEMI_DUEL = 60 -- pareil pour une arène de duel

export type Tuile = { cadre: Frame, marquer: (self: Tuile, active: boolean, texte: string) -> (), gagner: ((oui: boolean) -> ())? }

local milieu = Vector2.new(0.5, 0.5)

function CartesUI.liste(): { string }
	local t = ReplicatedStorage:GetAttribute("Cartes")
	return if typeof(t) == "string" and t ~= "" then string.split(t, ",") else {}
end

function CartesUI.nom(id: string): string
	local duel = ArenesDuel.liste[id]
	return if duel then duel.nom else tostring(ReplicatedStorage:GetAttribute("CarteNom_" .. id) or id)
end

function CartesUI.couleur(id: string): Color3
	local duel = ArenesDuel.liste[id]
	local c = if duel then duel.accent else ReplicatedStorage:GetAttribute("CarteCouleur_" .. id)
	return if typeof(c) == "Color3" then c else UI.ACCENT
end

-- Dessine le plan dans un carré de `cote` unités, entre deux teintes (sol → toits)
function CartesUI.plan(parent: Instance, id: string, cote: number, bas: Color3, haut: Color3, transparence: number?): Frame
	local toile = UI.boite({ Name = "Plan", Size = UDim2.fromOffset(cote, cote) }, parent)
	local demi = if ArenesDuel.liste[id] then CartesUI.DEMI_DUEL else CartesUI.DEMI
	local e = cote / (demi * 2)
	local formes: { { number } } = Plans[id] or {}
	for _, f in formes do
		local p = UI.cadre({
			Size = UDim2.fromOffset(f[3] * e, f[4] * e),
			Position = UDim2.fromOffset((f[1] + demi) * e, (f[2] + demi) * e),
			AnchorPoint = milieu,
			Rotation = -f[5],
			BackgroundColor3 = bas:Lerp(haut, f[6]),
			BackgroundTransparency = transparence or 0,
		}, toile)
		if f[7] == 1 then
			UI.arrondi(p, 400)
		end
	end
	return toile
end

-- Écrit une seule fois dans la console (F9) si chaque grande image est arrivée : utile quand Roblox en refuse une.
local verifiees: { [string]: boolean } = {}
local function verifier(adresse: string)
	if verifiees[adresse] then
		return
	end
	verifiees[adresse] = true
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ adresse } :: { any }, function(contenu, statut)
				print(`[HOOKSHOT] photos des maps : {contenu} : {statut.Name}`)
			end)
		end)
	end)
end

-- La photo de la carte, sur toute la tuile, posée par-dessus le plan dessiné. Deux couches : la miniature publique que Roblox fait de
-- la grande image (moins nette, mais elle marche même si le jeu n'a pas la permission d'utiliser l'image), puis l'image elle-même.
-- Tant qu'une couche n'est pas chargée, elle est transparente et on voit celle d'en dessous. Elles restent donc toujours affichées :
-- Roblox ne charge pas forcément une image cachée.
local function photographier(tuile: Frame, id: string, hauteur: UDim2, dessous: { GuiObject })
	local function couche(nom: string): ImageLabel
		local image = UI.creer("ImageLabel", { Name = nom, Image = "", Size = hauteur, BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop }, tuile) :: ImageLabel
		UI.arrondi(image)
		return image
	end
	local miniature, photo = couche("Miniature"), couche("Photo")
	local function charger()
		local adresse, coin, taille = PhotosCartes.trouver(id)
		if adresse and photo.Image ~= adresse then
			local reduction = PhotosCartes.MINIATURE / PhotosCartes.COTE
			miniature.ImageRectOffset, miniature.ImageRectSize = coin * reduction, taille * reduction
			miniature.Image = PhotosCartes.miniature(adresse)
			photo.ImageRectOffset, photo.ImageRectSize = coin, taille
			photo.Image = adresse
			verifier(adresse)
			verifier(miniature.Image)
		end
	end
	local function ranger() -- (chargée : plus la peine de dessiner ce qu'elle cache)
		if photo.Image ~= "" and photo.IsLoaded then
			miniature.Visible = false
			for _, d in dessous do
				d.Visible = false
			end
		end
	end
	photo:GetPropertyChangedSignal("IsLoaded"):Connect(ranger)
	local lien = ReplicatedStorage:GetAttributeChangedSignal(PhotosCartes.attribut(if ArenesDuel.liste[id] then "DUELS" else "GRANDES")):Connect(charger)
	photo.Destroying:Once(function()
		lien:Disconnect()
	end)
	charger()
	ranger()
end

-- Une teinte douce, de la couleur de l'arène, sur une tuile
local function teinter(tuile: Frame, accent: Color3, angle: number): Frame
	local teinte = UI.cadre({ Name = "Teinte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent }, tuile)
	UI.arrondi(teinte)
	UI.creer("UIGradient", { Rotation = angle, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.55, 0.88), NumberSequenceKeypoint.new(1, 1) }) }, teinte)
	return teinte
end

function CartesUI.tuile(parent: Instance, id: string, taille: UDim2, ordre: number, clic: () -> ()): Tuile
	local accent = CartesUI.couleur(id)
	local c = UI.cadre({ Size = taille, LayoutOrder = ordre, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local teinte = teinter(c, accent, 115)
	local cote = taille.X.Offset - 16
	local plan = CartesUI.plan(c, id, cote, UI.CLAIR, accent:Lerp(UI.BLANC, 0.35))
	plan.Position = UDim2.fromOffset(8, math.max(8, (taille.Y.Offset - 40 - cote) // 2))
	photographier(c, id, UDim2.new(1, 0, 1, -40), { teinte, plan })
	local bas = UI.cadre({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = UI.PANNEAU, ZIndex = 2 }, c)
	local nom = UI.texte({ Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(10, 0), Text = CartesUI.nom(id), TextSize = if taille.X.Offset < 160 then 17 else 19, ZIndex = 3 }, bas)
	local etiquette = UI.texte({ Size = UDim2.fromOffset(104, 28), TextSize = 17, TextColor3 = UI.BLANC, BackgroundColor3 = UI.ACCENT, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 4 }, c)
	local active = false
	local function peindre(survol: boolean)
		bas.BackgroundColor3 = if active then UI.ACCENT elseif survol then UI.BLANC else UI.PANNEAU
		nom.TextColor3 = if survol and not active then UI.FOND else UI.BLANC
	end
	UI.zone(c, clic, peindre)
	return {
		cadre = c,
		marquer = function(_: Tuile, oui: boolean, texte: string)
			active = oui
			etiquette.Text = texte
			etiquette.Visible = texte ~= ""
			etiquette.BackgroundColor3 = if oui then UI.ACCENT else UI.CLAIR
			peindre(false)
		end,
	}
end

-- Une tuile couchée : la photo, le nom en bas (pour les listes sur deux rangées)
function CartesUI.tuileCouchee(parent: Instance, id: string, taille: Vector2, position: UDim2, clic: () -> ()): Tuile
	local accent = CartesUI.couleur(id)
	local c = UI.cadre({ Size = UDim2.fromOffset(taille.X, taille.Y), Position = position, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local teinte = teinter(c, accent, 160)
	local cote = taille.Y - 6
	local plan = CartesUI.plan(c, id, cote, UI.CLAIR, accent:Lerp(UI.BLANC, 0.35))
	plan.Position = UDim2.fromOffset(taille.X - cote + 6, 3)
	photographier(c, id, UDim2.fromScale(1, 1), { teinte, plan })
	-- le nom reste lisible sur la photo ; l'arène choisie a un cadre et un bandeau bleus
	local voile = UI.cadre({ Name = "Voile", Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(), ZIndex = 2 }, c)
	UI.fondu(voile, 1, 0.12, 90)
	local bandeau = UI.cadre({ Name = "Choisie", Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = UI.ACCENT, ZIndex = 2, Visible = false }, c)
	local bord = UI.contour(c, UI.ACCENT, 0, 3)
	local nom = UI.texte({ Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 12, 1, -32), Text = CartesUI.nom(id), TextSize = 18, ZIndex = 3 }, c)
	UI.ombre(nom)
	-- en haut à gauche : « NOUVEAU », puis une coche verte une fois qu'on y a gagné (le tour des arènes)
	local badge: Frame? = nil
	if ArenesDuel.nouvelle(id) then
		local b = UI.cadre({ Name = "Nouveau", Size = UDim2.fromOffset(76, 22), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = UI.JAUNE, ZIndex = 3 }, c)
		UI.arrondi(b)
		UI.texte({ Size = UDim2.fromScale(1, 1), Text = "NOUVEAU", TextSize = 15, TextColor3 = UI.FOND, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, b)
		badge = b
	end
	local coche = UI.cadre({ Name = "Gagnee", Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = UI.VERT, ZIndex = 3, Visible = false }, c)
	UI.arrondi(coche)
	Icones.carre(coche, "coche", 18, UI.FOND, UDim2.fromScale(0.5, 0.5), milieu)
	local active = false
	local function peindre(survol: boolean)
		c.BackgroundColor3 = if survol then UI.CLAIR else UI.PANNEAU
		bandeau.Visible = active
		bord.Enabled = active or survol
		bord.Color = if active then UI.ACCENT else UI.BLANC
	end
	UI.zone(c, clic, peindre)
	peindre(false)
	return {
		cadre = c,
		marquer = function(_: Tuile, oui: boolean, _texte: string)
			active = oui
			peindre(false)
		end,
		gagner = function(oui: boolean)
			coche.Visible = oui
			if badge then
				badge.Visible = not oui
			end
		end,
	}
end

return CartesUI
