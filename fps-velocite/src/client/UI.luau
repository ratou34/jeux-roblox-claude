--!strict
-- 🎨 LA BOÎTE À OUTILS DE L'INTERFACE
-- Couleurs, polices, boutons, cartes, jauges et animations : tous les écrans du jeu se servent ici,
-- pour garder le même style partout. L'écran est dessiné pour 1600 × 900 puis mis à l'échelle.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Sons = require(ReplicatedStorage.Shared.Sons)
local Icones = require(script.Parent.Icones)

local UI = {}

export type Proprietes = { [string]: any }

local rgb = Color3.fromRGB
-- Le style : du graphite neutre, du blanc, et UNE couleur (le bleu de course). Le rouge est réservé aux
-- adversaires et aux dégâts, l'or à la monnaie. Pas de contours lumineux ni de dégradés de couleur, sauf autour des
-- deux coffres du cadeau du jour (UI.briller, demandé par le propriétaire).
UI.ACCENT = rgb(38, 98, 240) -- aplats : boutons principaux, onglet actif
UI.BLEU = rgb(120, 164, 255) -- le même bleu, pour écrire sur fond sombre
UI.JAUNE = rgb(232, 188, 92)
UI.VERT = rgb(92, 196, 132)
UI.ROUGE = rgb(238, 72, 60)
UI.BLANC = rgb(243, 242, 238)
UI.GRIS = rgb(158, 162, 169)
UI.FOND = rgb(13, 14, 16)
UI.PANNEAU = rgb(23, 25, 28)
UI.CLAIR = rgb(40, 43, 48)
UI.LIGNE = rgb(62, 66, 73)

local FAMILLE = "rbxasset://fonts/families/RobotoCondensed.json"
UI.TITRE = Font.new(FAMILLE, Enum.FontWeight.Bold, Enum.FontStyle.Italic) -- grands titres et chiffres
UI.GRAS = Font.new(FAMILLE, Enum.FontWeight.Bold)
UI.TEXTE = Font.new(FAMILLE, Enum.FontWeight.Regular)

--------------------------------------------------------------------------------
-- Création
--------------------------------------------------------------------------------

function UI.creer(classe: string, proprietes: Proprietes, parent: Instance?): any
	local objet: any = Instance.new(classe :: any)
	for cle, valeur in proprietes do
		objet[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

function UI.cadre(proprietes: Proprietes, parent: Instance?): Frame
	local p = table.clone(proprietes)
	p.BorderSizePixel = 0
	if p.BackgroundColor3 == nil then
		p.BackgroundColor3 = UI.PANNEAU
	end
	return UI.creer("Frame", p, parent)
end

-- Un cadre invisible, pour ranger d'autres éléments
function UI.boite(proprietes: Proprietes, parent: Instance?): Frame
	local p = table.clone(proprietes)
	p.BackgroundTransparency = 1
	return UI.cadre(p, parent)
end

-- Une boîte dont le contenu défile quand il est plus haut qu'elle (`hauteur` : celle du contenu)
function UI.defile(proprietes: Proprietes, hauteur: number, parent: Instance?): ScrollingFrame
	local p = table.clone(proprietes)
	p.BackgroundTransparency, p.BorderSizePixel = 1, 0
	p.CanvasSize = UDim2.fromOffset(0, hauteur)
	p.ScrollingDirection = Enum.ScrollingDirection.Y
	p.ScrollBarThickness, p.ScrollBarImageColor3, p.ScrollBarImageTransparency = 5, UI.GRIS, 0.4
	return UI.creer("ScrollingFrame", p, parent) :: ScrollingFrame
end

-- Sur un petit écran (téléphone), tout est réduit : les petits textes deviendraient illisibles. On les agrandit
-- donc, sans toucher aux grands. (`taille` est dans nos unités de 1600 × 900)
function UI.lisible(taille: number): number
	if taille >= 26 or UI.facteur() >= 0.62 then
		return taille
	end
	return math.min(26, math.floor(taille * 1.28 + 0.5))
end

function UI.texte(proprietes: Proprietes, parent: Instance?): TextLabel
	local p = table.clone(proprietes)
	if p.BackgroundTransparency == nil and p.BackgroundColor3 == nil then
		p.BackgroundTransparency = 1
	end
	p.BorderSizePixel = 0
	p.FontFace = p.Font or UI.GRAS
	p.Font = nil
	p.TextColor3 = p.TextColor3 or UI.BLANC
	p.TextSize = if p.Fixe then p.TextSize or 16 else UI.lisible(p.TextSize or 16)
	p.Fixe = nil -- (« Fixe » : la place est comptée, on garde la taille écrite)
	p.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
	return UI.creer("TextLabel", p, parent)
end

function UI.arrondi(objet: Instance, rayon: number?)
	UI.creer("UICorner", { CornerRadius = UDim.new(0, rayon or 3) }, objet)
end

function UI.contour(objet: Instance, couleur: Color3, transparence: number?, epaisseur: number?): UIStroke
	return UI.creer("UIStroke", { Color = couleur, Thickness = epaisseur or 1.5, Transparency = transparence or 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, objet)
end

-- Un contour qui brille : un reflet en fait le tour sans arrêt, et un halo respire autour. L'objet ne doit pas couper ce qui dépasse.
-- Renvoie de quoi l'allumer et l'éteindre.
function UI.briller(objet: GuiObject, couleur: Color3, rayon: number?): (oui: boolean) -> ()
	local r = rayon or 3
	local trait = UI.contour(objet, UI.BLANC, 0, 3)
	local reflet = UI.creer("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, couleur), ColorSequenceKeypoint.new(0.4, couleur), ColorSequenceKeypoint.new(0.5, UI.BLANC),
			ColorSequenceKeypoint.new(0.6, couleur), ColorSequenceKeypoint.new(1, couleur),
		}),
	}, trait)
	local halo = UI.boite({ Name = "Halo", Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3), ZIndex = 0 }, objet)
	UI.arrondi(halo, r + 3)
	local lueur = UI.contour(halo, couleur, 0.5, 6)
	TweenService:Create(reflet, TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	TweenService:Create(lueur, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.88 }):Play()
	return function(oui: boolean)
		trait.Enabled, halo.Visible = oui, oui
	end
end

-- Dégradé de couleur (multiplie la couleur du fond) ou de transparence
function UI.degrade(objet: Instance, a: Color3, b: Color3, rotation: number?): UIGradient
	return UI.creer("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 90 }, objet)
end

function UI.fondu(objet: Instance, a: number, b: number, rotation: number?): UIGradient
	return UI.creer("UIGradient", { Transparency = NumberSequence.new(a, b), Rotation = rotation or 0 }, objet)
end

function UI.liste(objet: Instance, vertical: boolean, ecart: number, alignement: Enum.HorizontalAlignment?): UIListLayout
	return UI.creer("UIListLayout", {
		FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, ecart),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = alignement or Enum.HorizontalAlignment.Left,
	}, objet)
end

function UI.marge(objet: Instance, haut: number, droite: number, bas: number, gauche: number)
	UI.creer("UIPadding", {
		PaddingTop = UDim.new(0, haut),
		PaddingRight = UDim.new(0, droite),
		PaddingBottom = UDim.new(0, bas),
		PaddingLeft = UDim.new(0, gauche),
	}, objet)
end

-- Panneau standard : un aplat sombre, sans contour
function UI.panneau(proprietes: Proprietes, parent: Instance?): Frame
	local p = table.clone(proprietes)
	if p.BackgroundTransparency == nil then
		p.BackgroundTransparency = 0.04
	end
	local f = UI.cadre(p, parent)
	UI.arrondi(f)
	return f
end

-- Fine ligne de séparation
function UI.filet(position: UDim2, taille: UDim2, parent: Instance): Frame
	return UI.cadre({ Size = taille, Position = position, BackgroundColor3 = UI.LIGNE }, parent)
end

-- Titre de section
function UI.section(titre: string, position: UDim2, parent: Instance): TextLabel
	return UI.texte({ Size = UDim2.new(1, -40, 0, 26), Position = position, Text = titre, TextSize = 21 }, parent)
end

-- Rend un texte lisible sur n'importe quel décor (affichage en jeu)
function UI.ombre(t: TextLabel): TextLabel
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.TextStrokeTransparency = 0.72
	return t
end

--------------------------------------------------------------------------------
-- Animations
--------------------------------------------------------------------------------

function UI.anim(objet: Instance, duree: number, but: Proprietes, style: Enum.EasingStyle?, sens: Enum.EasingDirection?): Tween
	local t = TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), but)
	t:Play()
	return t
end

--------------------------------------------------------------------------------
-- Texte avec icône et monnaie, sur une ligne
--------------------------------------------------------------------------------

export type Riche = {
	cadre: Frame,
	texte: (self: Riche, t: string) -> (),
	couleur: (self: Riche, c: Color3, duree: number?) -> (),
	transparence: (self: Riche, t: number, duree: number?) -> (),
	icone: (self: Riche, nom: string?) -> (),
}

local PIECE = "◈" -- dans un texte, ce signe est remplacé par une vraie pièce d'or

-- Mêmes propriétés qu'un texte (Size, Position, TextSize, TextXAlignment…), plus `Icone` : le nom d'une icône
function UI.riche(proprietes: Proprietes, parent: Instance?): Riche
	local p = table.clone(proprietes)
	local taille: number, encre: Color3, police = p.TextSize or 16, p.TextColor3 or UI.BLANC, p.Font or UI.GRAS
	local z: number = p.ZIndex or 1
	local alignement: Enum.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
	local depart: string, nomIcone: string? = p.Text or "", p.Icone
	local ombre = p.Ombre == true
	for _, cle in { "TextSize", "TextColor3", "Font", "TextXAlignment", "Text", "Icone", "Ombre" } do
		p[cle] = nil
	end
	local rang = UI.boite(p, parent)
	UI.creer("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = if alignement == Enum.TextXAlignment.Center then Enum.HorizontalAlignment.Center elseif alignement == Enum.TextXAlignment.Right then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, math.floor(taille * 0.32)),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, rang)
	local icone: Icones.Icone? = nil
	local piece: Frame? = nil
	local textes: { TextLabel } = {}
	for i = 1, 2 do
		textes[i] = UI.texte({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = i * 2, TextSize = taille, TextColor3 = encre, Font = police, Text = "", ZIndex = z, Visible = false }, rang)
		if ombre then
			UI.ombre(textes[i])
		end
	end
	local voile = 0
	local r: Riche
	r = {
		cadre = rang,
		texte = function(_: Riche, t: string)
			local a, b = string.find(t, PIECE, 1, true)
			local avant, apres = t, ""
			if a and b then
				avant, apres = string.sub(t, 1, a - 1), string.sub(t, b + 1)
			end
			for i, morceau in { avant, apres } do
				-- les espaces au bord de la pièce sont remplacés par l'écart entre les éléments
				local net = if a then (string.gsub(string.gsub(morceau, "^%s+", ""), "%s+$", "")) else morceau
				textes[i].Text = net
				textes[i].Visible = net ~= ""
			end
			if a and not piece then
				piece = Icones.eclat(rang, math.floor(taille * 0.92), { LayoutOrder = 3, ZIndex = z })
			end
			if piece then
				piece.Visible = a ~= nil and voile < 0.5
			end
		end,
		couleur = function(_: Riche, c: Color3, duree: number?)
			encre = c
			for _, t in textes do
				if duree and duree > 0 then
					UI.anim(t, duree, { TextColor3 = c })
				else
					t.TextColor3 = c
				end
			end
			if icone then
				icone:couleur(c)
			end
		end,
		transparence = function(_: Riche, v: number, duree: number?)
			voile = v
			for _, t in textes do
				if duree and duree > 0 then
					UI.anim(t, duree, { TextTransparency = v })
				else
					t.TextTransparency = v
				end
			end
			if icone then
				icone:transparence(v)
			end
			if piece then
				piece.Visible = v < 0.5
			end
		end,
		icone = function(_: Riche, nom: string?)
			if icone then
				icone.cadre:Destroy()
				icone = nil
			end
			if nom then
				icone = Icones.creer(rang, nom, math.floor(taille * 1.12), encre, { LayoutOrder = 1, ZIndex = z })
			end
		end,
	}
	r:icone(nomIcone)
	r:texte(depart)
	return r
end

--------------------------------------------------------------------------------
-- Boutons
--------------------------------------------------------------------------------

export type OptionsBouton = {
	couleur: Color3?,
	plein: boolean?, -- fond coloré (bouton principal)
	taille: number?, -- taille du texte
	police: Font?,
	ordre: number?,
	icone: string?, -- une icône devant le texte
	clic: (() -> ())?,
}
export type Bouton = {
	objet: TextButton,
	texte: (self: Bouton, t: string) -> (),
	actif: (self: Bouton, oui: boolean) -> (),
	couleur: (self: Bouton, c: Color3) -> (),
}

function UI.bouton(libelle: string, taille: UDim2, position: UDim2, parent: Instance, options: OptionsBouton?): Bouton
	local o: OptionsBouton = options or {}
	local accent = o.couleur or UI.ACCENT
	local plein = o.plein == true
	local actif = true
	local b = UI.creer("TextButton", {
		Size = taille,
		Position = position,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = o.ordre or 0,
	}, parent) :: TextButton
	UI.arrondi(b)
	local ligne = UI.riche({ Size = UDim2.fromScale(1, 1), Text = libelle, Icone = o.icone, Font = o.police, TextSize = o.taille or 20, TextXAlignment = Enum.TextXAlignment.Center }, b)
	local survol = false
	local function peindre(duree: number)
		local fond, encre = UI.CLAIR, UI.BLANC
		if not actif then
			fond, encre = UI.CLAIR:Lerp(UI.PANNEAU, 0.5), UI.GRIS
		elseif plein then
			fond = if survol then accent:Lerp(UI.BLANC, 0.18) else accent
			-- texte sombre sur un aplat clair
			encre = if accent.R * 0.3 + accent.G * 0.59 + accent.B * 0.11 > 0.56 then UI.FOND else UI.BLANC
		elseif survol then
			fond, encre = UI.BLANC, UI.FOND
		end
		UI.anim(b, duree, { BackgroundColor3 = fond })
		ligne:couleur(encre, duree)
	end
	peindre(0)
	b.MouseEnter:Connect(function()
		if actif then
			survol = true
			Sons.jouer("menu_survol", { groupe = "Interface", volume = 0.6 })
			peindre(0.12)
		end
	end)
	b.MouseLeave:Connect(function()
		survol = false
		peindre(0.15)
	end)
	b.Activated:Connect(function()
		if actif then
			Sons.jouer("menu_clic", { groupe = "Interface" })
			if o.clic then
				o.clic()
			end
		end
	end)
	return {
		objet = b,
		texte = function(_: Bouton, t: string)
			ligne:texte(t)
		end,
		actif = function(_: Bouton, oui: boolean)
			actif = oui
			b.Active = oui
			if not oui then
				survol = false
			end
			peindre(0.1)
		end,
		couleur = function(_: Bouton, c: Color3)
			accent = c
			peindre(0.1)
		end,
	}
end

-- Rend n'importe quel cadre cliquable, avec le son et une petite réaction au survol
function UI.zone(parent: Instance, clic: () -> (), survol: ((boolean) -> ())?): TextButton
	local z = UI.creer("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 20, AutoButtonColor = false }, parent) :: TextButton
	z.Activated:Connect(function()
		Sons.jouer("menu_clic", { groupe = "Interface" })
		clic()
	end)
	z.MouseEnter:Connect(function()
		Sons.jouer("menu_survol", { groupe = "Interface", volume = 0.6 })
		if survol then
			survol(true)
		end
	end)
	z.MouseLeave:Connect(function()
		if survol then
			survol(false)
		end
	end)
	return z
end

--------------------------------------------------------------------------------
-- Jauge
--------------------------------------------------------------------------------

export type Jauge = { fond: Frame, barre: Frame, regler: (self: Jauge, part: number, duree: number?) -> () }

function UI.jauge(taille: UDim2, position: UDim2, parent: Instance, couleur: Color3): Jauge
	local fond = UI.cadre({ Size = taille, Position = position, BackgroundColor3 = UI.CLAIR }, parent)
	local barre = UI.cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = couleur }, fond)
	return {
		fond = fond,
		barre = barre,
		regler = function(_: Jauge, part: number, duree: number?)
			local but = UDim2.fromScale(math.clamp(part, 0, 1), 1)
			if duree and duree > 0 then
				UI.anim(barre, duree, { Size = but })
			else
				barre.Size = but
			end
		end,
	}
end

function UI.vider(parent: Instance)
	for _, e in parent:GetChildren() do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
end

--------------------------------------------------------------------------------
-- Écran à l'échelle
--------------------------------------------------------------------------------

local LARGEUR, HAUTEUR = 1600, 900
local echelles: { { echelle: UIScale, racine: Frame } } = {}
local camera = workspace.CurrentCamera

-- Un petit écran qu'on touche (téléphone) : tout y est plus gros, et les pages se rangent autrement
function UI.telephone(): boolean
	local v = camera.ViewportSize
	return UserInputService.TouchEnabled and math.min(v.X, v.Y) <= 500
end

function UI.facteur(): number
	local v = camera.ViewportSize
	if UI.telephone() then
		return math.clamp(math.min(v.X / 1360, v.Y / 720), 0.44, 0.8)
	end
	return math.clamp(math.min(v.X / LARGEUR, v.Y / HAUTEUR), 0.42, 2.2)
end

-- Un écran peu large (téléphone 16:9) : 1360 unités au lieu de 1600. « f » est appelée tout de suite, puis à chaque changement.
function UI.etroit(): boolean
	return camera.ViewportSize.X / UI.facteur() < 1480
end
function UI.suivreEtroit(f: (boolean) -> ())
	f(UI.etroit())
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		f(UI.etroit())
	end)
end

-- La place prise en haut à gauche par les boutons de Roblox (menu, discussion), dans nos unités
function UI.boutonsRoblox(): (number, number)
	local x, y = 170, 58
	pcall(function()
		local r = (GuiService :: any).TopbarInset :: Rect
		if r.Min.X > 0 and r.Max.Y > 0 then
			x, y = r.Min.X, r.Max.Y
		end
	end)
	local s = UI.facteur()
	return x / s, y / s
end

local function majEchelles()
	local s = UI.facteur()
	for _, e in echelles do
		e.echelle.Scale = s
		e.racine.Size = UDim2.fromScale(1 / s, 1 / s)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(majEchelles)

-- Crée un écran ; « racine » le remplit entièrement, dans des unités de 1600 × 900.
function UI.ecran(nom: string, ordre: number): (ScreenGui, Frame)
	local gui = UI.creer("ScreenGui", {
		Name = nom,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = ordre,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui")) :: ScreenGui
	local racine = UI.boite({ Name = "Racine", Size = UDim2.fromScale(1, 1) }, gui)
	local echelle = UI.creer("UIScale", {}, racine) :: UIScale
	table.insert(echelles, { echelle = echelle, racine = racine })
	majEchelles()
	return gui, racine
end

--------------------------------------------------------------------------------
-- Textes
--------------------------------------------------------------------------------

-- 12345 → « 12 345 »
function UI.nombre(n: number): string
	local t = tostring(math.floor(math.abs(n) + 0.5))
	local resultat = ""
	while #t > 3 do
		resultat = " " .. string.sub(t, -3) .. resultat
		t = string.sub(t, 1, -4)
	end
	return (if n < 0 then "-" else "") .. t .. resultat
end

local MINUSCULES = { "é", "è", "ê", "à", "â", "î", "ï", "ô", "û", "ù", "ç", "ë", "á", "í", "ó", "ú", "ñ", "ã", "õ", "ü" }
local MAJUSCULES = { "É", "È", "Ê", "À", "Â", "Î", "Ï", "Ô", "Û", "Ù", "Ç", "Ë", "Á", "Í", "Ó", "Ú", "Ñ", "Ã", "Õ", "Ü" }
-- Majuscules, accents compris (string.upper les oublie)
function UI.majuscules(t: string): string
	local r = string.upper(t)
	for i, m in MINUSCULES do
		r = string.gsub(r, m, MAJUSCULES[i])
	end
	return r
end

function UI.duree(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", secondes // 60, secondes % 60)
end

-- Roblox utilise la position physique des touches : on affiche la lettre réelle du clavier
-- du joueur (par exemple « A » au lieu de « Q » sur un clavier AZERTY).
function UI.touche(code: Enum.KeyCode): string
	local ok, lettre = pcall(function()
		return UserInputService:GetStringForKeyCode(code)
	end)
	if ok and typeof(lettre) == "string" and lettre ~= "" then
		return string.upper(lettre)
	end
	return code.Name
end

return UI
