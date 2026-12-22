--!strict
-- 🔫 ARSENAL : tous les skins et cosmétiques, avec l'aperçu 3D au milieu de l'écran

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Fiche = require(script.Parent.Parent.Fiche)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Arsenal = {}

type Categorie = { id: string, nom: string, sous: string }

function Arsenal.creer(parent: Frame, message: (string, Color3?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local categorie = Armes.ORDRE[1]
	local choisi: Economie.Objet? = nil

	local CATEGORIES: { Categorie } = {}
	for i, nom in Armes.ORDRE do
		table.insert(CATEGORIES, { id = nom, nom = Armes.liste[nom].affichage, sous = `Arme {i}` })
	end
	table.insert(CATEGORIES, { id = "elim", nom = "ÉLIMINATION", sous = "Effet sur les adversaires" })
	table.insert(CATEGORIES, { id = "trainee", nom = "TRAÎNÉE", sous = "Quand tu vas vite" })
	table.insert(CATEGORIES, { id = "corde", nom = "GRAPPIN", sous = "La corde de ton grappin" })

	-- à droite : la collection
	local droite = UI.panneau({ Size = UDim2.new(0, 446, 1, -140), Position = UDim2.new(1, -40, 0, 104), AnchorPoint = Vector2.new(1, 0) }, cadre)
	local compte = UI.section("COLLECTION", UDim2.fromOffset(18, 16), droite, UI.ORANGE)
	local grille = UI.creer("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -58),
		Position = UDim2.fromOffset(16, 48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = UI.GRIS,
		CanvasSize = UDim2.fromOffset(0, 0),
	}, droite) :: ScrollingFrame
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(198, 142), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	UI.marge(grille, 3, 0, 3, 3)

	local fiche = Fiche.creer(cadre, UDim2.new(0, 330, 1, -36), UDim2.new(1, -330 - 510, 0, 146), message)
	UI.texte({ Size = UDim2.new(1, -840, 0, 18), Position = UDim2.new(0, 330, 1, -206), Text = "Fais glisser la souris pour tourner · molette pour zoomer", Font = UI.TEXTE, TextSize = 13, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, cadre)

	type Entree = { objet: Economie.Objet?, carte: Vignettes.Carte? }
	local entrees: { Entree } = {}
	local baseTrait: UIStroke? = nil
	local baseEtat: TextLabel? = nil

	local function objets(): { Economie.Objet }
		local liste: { Economie.Objet } = {}
		for _, ob in Economie.objets() do
			if ProfilLocal.emplacement(ob) == categorie then
				table.insert(liste, ob)
			end
		end
		table.sort(liste, function(a: Economie.Objet, b: Economie.Objet)
			local ra, rb = Economie.rarete(a.rarete).ordre, Economie.rarete(b.rarete).ordre
			return if ra ~= rb then ra < rb else a.nom < b.nom
		end)
		return liste
	end

	local function maj()
		local equipe = ProfilLocal.equipe(categorie)
		local eus, total = 0, 0
		local actuel = choisi
		local idChoisi = if actuel then actuel.id else ""
		for _, e in entrees do
			local ob, carte = e.objet, e.carte
			if ob and carte then
				total += 1
				carte:choisir(idChoisi == ob.id)
				if ob.cle == equipe then
					carte:etat("ÉQUIPÉ", UI.VERT)
					eus += 1
				elseif ProfilLocal.possede(ob.id) then
					carte:etat("POSSÉDÉ", UI.BLANC)
					eus += 1
				else
					carte:etat(`{UI.nombre((ProfilLocal.prix(ob)))} {Economie.SYMBOLE}`, UI.GRIS)
				end
			end
		end
		compte.Text = `COLLECTION   {eus} / {total}`
		if baseTrait and baseEtat then
			baseTrait.Transparency = if choisi == nil then 0 else 0.65
			baseTrait.Thickness = if choisi == nil then 3 else 1.5
			local parDefaut = if Armes.liste[categorie] then equipe == Assembleur.skinValide(nil) else equipe == ""
			baseEtat.Text = if parDefaut then "ÉQUIPÉ" else "OFFERT"
			baseEtat.TextColor3 = if parDefaut then UI.VERT else UI.GRIS
		end
		fiche:maj()
	end

	local function choisir(ob: Economie.Objet?)
		choisi = ob
		if ob then
			Vitrine.objet(ob, 0.45)
		elseif Armes.liste[categorie] then
			Vitrine.arme(categorie, Assembleur.skinValide(nil), 0.45)
		elseif categorie == "elim" then
			Vitrine.elimination("")
		elseif categorie == "trainee" then
			Vitrine.trainee("")
		else
			Vitrine.corde("")
		end
		fiche:montrer(ob, categorie)
		maj()
	end

	local boutons: { [string]: { trait: UIStroke, fond: Frame } } = {}

	local function remplir()
		UI.vider(grille)
		table.clear(entrees)
		-- la carte « de base »
		local c = UI.cadre({ LayoutOrder = 0, BackgroundColor3 = UI.CLAIR }, grille)
		UI.arrondi(c, 8)
		baseTrait = UI.contour(c, UI.GRIS, 0.65)
		local image = UI.boite({ Size = UDim2.new(1, -8, 1, -46), Position = UDim2.fromOffset(4, 4) }, c)
		if Armes.liste[categorie] then
			Vignettes.arme(image, categorie, Assembleur.skinValide(nil), UI.BLANC)
		else
			UI.texte({ Size = UDim2.fromScale(1, 1), Text = "—", TextSize = 40, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, image)
		end
		UI.texte({ Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 9, 1, -38), Text = if Armes.liste[categorie] then "Usine" else "Aucun", TextSize = 14 }, c)
		baseEtat = UI.texte({ Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 9, 1, -20), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right }, c)
		UI.zone(c, function()
			choisir(nil)
		end)
		local actuel: Economie.Objet? = nil
		local liste = objets()
		for i, ob in liste do
			local carte = Vignettes.carte(grille, ob, UDim2.fromOffset(198, 142), i, function()
				choisir(ob)
			end)
			table.insert(entrees, { objet = ob, carte = carte })
			if ob.cle == ProfilLocal.equipe(categorie) then
				actuel = ob
			end
		end
		grille.CanvasSize = UDim2.fromOffset(0, math.ceil((#liste + 1) / 2) * 154 + 6)
		grille.CanvasPosition = Vector2.zero
		for id, b in boutons do
			b.trait.Transparency = if id == categorie then 0 else 0.8
			b.fond.BackgroundTransparency = if id == categorie then 0.05 else 0.35
			b.fond.BackgroundColor3 = if id == categorie then UI.CLAIR else UI.PANNEAU
		end
		choisir(actuel)
	end

	-- à gauche : les catégories
	local gauche = UI.boite({ Size = UDim2.new(0, 260, 1, -140), Position = UDim2.fromOffset(40, 104) }, cadre)
	UI.liste(gauche, true, 9)
	for i, c in CATEGORIES do
		local b = UI.cadre({ Size = UDim2.fromOffset(260, 66), LayoutOrder = i }, gauche)
		UI.arrondi(b, 8)
		local couleur = if Armes.liste[c.id] then Armes.liste[c.id].couleur else UI.MAGENTA
		local trait = UI.contour(b, couleur, 0.8, 2)
		local pastille = UI.cadre({ Size = UDim2.fromOffset(4, 38), Position = UDim2.fromOffset(12, 14), BackgroundColor3 = couleur }, b)
		UI.arrondi(pastille, 2)
		UI.texte({ Size = UDim2.new(1, -34, 0, 22), Position = UDim2.fromOffset(28, 12), Text = c.nom, Font = UI.TITRE, TextSize = 15 }, b)
		UI.texte({ Size = UDim2.new(1, -34, 0, 16), Position = UDim2.fromOffset(28, 36), Text = c.sous, Font = UI.TEXTE, TextSize = 13, TextColor3 = UI.GRIS }, b)
		UI.zone(b, function()
			if categorie ~= c.id then
				categorie = c.id
				remplir()
			end
		end)
		boutons[c.id] = { trait = trait, fond = b }
	end

	return {
		cadre = cadre,
		vitrine = true,
		-- arg : un objet à montrer tout de suite
		ouvrir = function(arg: any)
			Vitrine.decalage = 0.2
			local ob = Economie.objet(arg)
			if ob then
				categorie = ProfilLocal.emplacement(ob)
			end
			remplir()
			if ob then
				choisir(ob)
			end
		end,
		fermer = function()
			UI.vider(grille)
			table.clear(entrees)
			baseTrait, baseEtat = nil, nil
		end,
		maj = maj,
	}
end

return Arsenal
