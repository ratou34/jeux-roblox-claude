--!strict
-- 🛒 BOUTIQUE : la sélection du jour (la même pour tout le monde, renouvelée à minuit UTC), les packs et les coffres.
-- Les skins s'y vendent en Robux ; avec des Éclats, on achète des coffres.
-- Les coffres en Robux n'apparaissent que s'ils sont en vente et permis pour ce joueur (shared/VentesRobux.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local Fiche = require(script.Parent.Parent.Fiche)
local FichePack = require(script.Parent.Parent.FichePack)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Boutique = {}

function Boutique.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local jourAffiche = -1
	local choisi: Economie.Objet? = nil
	local packChoisi: VentesRobux.Pack? = nil
	local cartes: { { objet: Economie.Objet, carte: Vignettes.Carte } } = {}

	-- à droite : la sélection, puis les coffres
	local droite = UI.panneau({ Size = UDim2.new(0, 724, 1, -64), Position = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(1, 0) }, cadre)
	local liste = UI.defile({ Size = UDim2.fromScale(1, 1) }, 812, droite)
	UI.section("SÉLECTION DU JOUR", UDim2.fromOffset(24, 20), liste)
	local chrono = UI.texte({ Size = UDim2.fromOffset(340, 22), Position = UDim2.new(1, -24, 0, 22), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, liste)
	local grille = UI.boite({ Size = UDim2.new(1, -48, 0, 404), Position = UDim2.fromOffset(24, 62) }, liste)
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(217, 192), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)

	-- les packs : deux par ligne, ceux qu'il a déjà à la fin (leur contenu s'ouvre à gauche)
	local titrePacks = UI.section("PACKS", UDim2.fromOffset(24, 492), liste)
	local grillePacks = UI.boite({ Size = UDim2.new(1, -48, 0, 268), Position = UDim2.fromOffset(24, 534) }, liste)
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(331, 128), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grillePacks)
	local choisirPack: (VentesRobux.Pack) -> ()
	local cartesPacks: { { pack: VentesRobux.Pack, fond: Frame, trait: UIStroke, prix: TextLabel, ordre: number } } = {}
	for i, p in VentesRobux.PACKS do
		if not VentesRobux.visible(p.cle) then
			continue
		end
		local c = UI.cadre({ Name = "Pack" .. p.cle, LayoutOrder = i, BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, grillePacks)
		UI.arrondi(c)
		UI.fondu(UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = p.couleur, ZIndex = 0 }, c), 1, 0.72)
		local premier = Economie.objet(p.contenu[1])
		if premier then
			Vignettes.image(UI.boite({ Size = UDim2.new(0.52, 0, 1, -44), Position = UDim2.new(0.48, -6, 0, 40) }, c), premier)
		end
		UI.texte({ Size = UDim2.new(1, -28, 0, 26), Position = UDim2.fromOffset(14, 12), Text = p.nom, TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, c)
		UI.texte({ Size = UDim2.new(0.5, 0, 0, 22), Position = UDim2.fromOffset(14, 40), Text = `{#p.contenu} objets`, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, ZIndex = 3 }, c)
		local prix = UI.texte({ Size = UDim2.new(0.5, 0, 0, 24), Position = UDim2.new(0, 14, 1, -36), TextSize = 20, ZIndex = 3 }, c)
		table.insert(cartesPacks, { pack = p, fond = c, trait = UI.contour(c, UI.BLANC, 1, 2), prix = prix, ordre = i })
		UI.zone(c, function()
			choisirPack(p)
		end, function(oui)
			c.BackgroundColor3 = if oui then UI.LIGNE else UI.CLAIR
		end)
	end
	local BAS_PACKS = if #cartesPacks == 0 then 0 else 72 + 140 * math.ceil(#cartesPacks / 2) -- la place qu'ils prennent
	titrePacks.Visible, grillePacks.Visible = BAS_PACKS > 0, BAS_PACKS > 0

	UI.section("COFFRES", UDim2.fromOffset(24, 492 + BAS_PACKS), liste)
	local rangee = UI.boite({ Size = UDim2.new(1, -48, 0, 220), Position = UDim2.fromOffset(24, 534 + BAS_PACKS) }, liste)
	UI.liste(rangee, false, 12)
	local titreRobux = UI.section("COFFRES EN ROBUX, MEILLEURES CHANCES", UDim2.fromOffset(24, 776 + BAS_PACKS), liste)
	local rangeeRobux = UI.boite({ Size = UDim2.new(1, -48, 0, 220), Position = UDim2.fromOffset(24, 818 + BAS_PACKS) }, liste)
	UI.liste(rangeeRobux, false, 12)
	local compteurs: { [string]: TextLabel } = {}
	local casesRobux: { [Frame]: Economie.Coffre } = {}
	for i, c in Economie.coffres() do
		local b = UI.cadre({ Size = UDim2.fromOffset(if c.robux then 331 else 217, 216), LayoutOrder = i, BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, if c.robux then rangeeRobux else rangee)
		UI.arrondi(b)
		local image = UI.boite({ Size = UDim2.new(1, 0, 0, 136) }, b)
		Vignettes.coffre(image, c.id)
		UI.texte({ Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(14, 150), Text = c.nom, TextSize = 19 }, b)
		local prix = UI.riche({ Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(14, 180), Text = `{UI.nombre(c.prix)} {Economie.SYMBOLE}`, TextSize = 18, TextColor3 = UI.JAUNE }, b)
		if c.robux then
			casesRobux[b] = c
			ProfilLocal.ecrirePrix(c.id, function(t)
				prix:texte(t)
			end)
		end
		compteurs[c.id] = UI.texte({ Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 180), TextSize = 16, TextColor3 = UI.BLANC, TextXAlignment = Enum.TextXAlignment.Right }, b)
		UI.zone(b, function()
			aller("Coffres", c.id)
		end, function(oui)
			b.BackgroundColor3 = if oui then UI.LIGNE else UI.CLAIR
		end)
	end
	local pied = UI.riche({ Size = UDim2.new(1, -48, 0, 20), Position = UDim2.fromOffset(24, 776), Text = `{Economie.SYMBOLE} Les {Economie.MONNAIE} se gagnent en jouant. Aucun objet ne donne d'avantage en combat.`, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, liste)

	local fiche = Fiche.creer(cadre, UDim2.new(0, 64, 1, -44), UDim2.new(1, -64 - 772, 0, 164), message, aller)
	local fichePack = FichePack.creer(cadre, UDim2.new(0, 64, 1, -44), UDim.new(1, -64 - 772), message)
	local voirTout = UI.bouton("VOIR TOUS LES OBJETS", UDim2.fromOffset(260, 44), UDim2.fromOffset(64, 104), cadre, { taille = 18, icone = "arsenal", clic = function()
		aller("Arsenal")
	end })

	-- un code cadeau, donné dans une vidéo par exemple (le serveur vérifie, voir server/Codes.luau)
	local fondCode = UI.cadre({ Size = UDim2.fromOffset(230, 44), Position = UDim2.fromOffset(340, 104), BackgroundColor3 = UI.CLAIR }, cadre)
	UI.arrondi(fondCode)
	local indice = UI.texte({ Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(14, 0), Text = "Un code cadeau ?", Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, fondCode)
	local saisie = UI.creer("TextBox", {
		Name = "Code", Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		Text = "", PlaceholderText = "", ClearTextOnFocus = false, FontFace = UI.GRAS, TextSize = UI.lisible(18), TextColor3 = UI.BLANC, TextXAlignment = Enum.TextXAlignment.Left,
	}, fondCode) :: TextBox
	saisie:GetPropertyChangedSignal("Text"):Connect(function()
		if #saisie.Text > 24 then
			saisie.Text = string.sub(saisie.Text, 1, 24)
		end
		indice.Visible = saisie.Text == ""
	end)
	local envoi = false
	local function valider()
		if envoi or saisie.Text == "" then
			return
		end
		envoi = true
		local r = ProfilLocal.demander("code", saisie.Text)
		envoi = false
		if r.ok then
			saisie.Text = ""
		end
		message(r.message or "", if r.ok then UI.VERT else UI.ROUGE)
	end
	local boutonValider = UI.bouton("VALIDER", UDim2.fromOffset(120, 44), UDim2.fromOffset(578, 104), cadre, { taille = 18, clic = valider })
	UI.suivreEtroit(function(etroit: boolean) -- (téléphone peu large : le panneau de droite commence plus tôt)
		local haut = if UI.telephone() then 62 else 44 -- (assez haut pour un doigt)
		voirTout.objet.Size = UDim2.fromOffset(if etroit then 236 else 260, haut)
		fondCode.Size, fondCode.Position = UDim2.fromOffset(if etroit then 190 else 230, haut), UDim2.fromOffset(if etroit then 308 else 336, 104)
		boutonValider.objet.Size, boutonValider.objet.Position = UDim2.fromOffset(if etroit then 112 else 120, haut), UDim2.fromOffset(if etroit then 506 else 578, 104)
	end)
	saisie.FocusLost:Connect(function(entree: boolean)
		if entree then
			valider()
		end
	end)

	local function maj()
		local actuel = choisi
		local idChoisi = if actuel then actuel.id else ""
		for _, c in cartes do
			c.carte:choisir(idChoisi == c.objet.id)
			if ProfilLocal.possede(c.objet.id) then
				c.carte:etat("Possédé", UI.VERT)
			else
				c.carte:prix(c.objet)
			end
		end
		for id, t in compteurs do
			local n = ProfilLocal.coffres(id)
			t.Text = if n > 0 then `×{n} à ouvrir` else ""
		end
		local robux = false
		for b, c in casesRobux do
			b.Visible = VentesRobux.coffreVisible(Players.LocalPlayer, c)
			robux = robux or b.Visible
		end
		titreRobux.Visible, rangeeRobux.Visible = robux, robux
		pied.cadre.Position = UDim2.fromOffset(24, BAS_PACKS + (if robux then 1060 else 776))
		liste.CanvasSize = UDim2.fromOffset(0, BAS_PACKS + (if robux then 1096 else 812))
		fiche.cadre.Visible, fichePack.cadre.Visible = packChoisi == nil, packChoisi ~= nil
		for _, c in cartesPacks do
			local deja = ProfilLocal.aPack(c.pack)
			c.trait.Transparency = if packChoisi == c.pack then 0 else 1
			c.fond.LayoutOrder = c.ordre + (if deja then 10 else 0)
			if deja then
				c.prix.Text, c.prix.TextColor3 = "À toi", UI.VERT
			end
		end
		fichePack:maj()
		fiche:maj()
	end

	local function choisir(ob: Economie.Objet)
		choisi, packChoisi = ob, nil
		Vitrine.hauteur = 0
		Vitrine.objet(ob, 0.45)
		fiche:montrer(ob)
		maj()
	end

	choisirPack = function(p: VentesRobux.Pack)
		choisi, packChoisi = nil, p
		Vitrine.hauteur = 0.09
		fichePack:montrer(p)
		maj()
	end
	for _, c in cartesPacks do
		ProfilLocal.ecrirePrix(c.pack.cle, function(t)
			if not ProfilLocal.aPack(c.pack) then
				c.prix.Text = t
			end
		end)
	end

	local function remplir()
		jourAffiche = Economie.jour(os.time())
		UI.vider(grille)
		table.clear(cartes)
		for i, ob in Economie.selection(jourAffiche) do
			local carte = Vignettes.carte(grille, ob, UDim2.fromOffset(217, 192), i, function()
				choisir(ob)
			end, Vignettes.genre(ob))
			table.insert(cartes, { objet = ob, carte = carte })
		end
	end

	local function majChrono()
		local reste = (Economie.jour(os.time()) + 1) * 86400 - os.time()
		chrono.Text = string.format("Nouvelle sélection dans %d h %02d", reste // 3600, (reste % 3600) // 60)
	end

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(arg: any)
			Vitrine.decalage = 0.72
			remplir()
			majChrono()
			local pack = VentesRobux.pack(arg) -- (« Boutique, VIP » : on vient de la fiche d'un objet)
			liste.CanvasPosition = Vector2.zero
			if pack and VentesRobux.visible(pack.cle) then
				choisirPack(pack)
				liste.CanvasPosition = Vector2.new(0, 470 * UI.facteur())
			elseif cartes[1] then
				choisir(cartes[1].objet)
			end
		end,
		fermer = function()
			UI.vider(grille)
			fichePack:vider()
			packChoisi = nil
			table.clear(cartes)
		end,
		maj = function()
			if Economie.jour(os.time()) ~= jourAffiche then
				remplir()
			end
			majChrono()
			maj()
		end,
	}
end

return Boutique
