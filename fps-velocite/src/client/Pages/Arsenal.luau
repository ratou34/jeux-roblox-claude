--!strict
-- 🔫 ARSENAL : tous les skins et cosmétiques, avec l'aperçu 3D au milieu de l'écran

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Saisons = require(ReplicatedStorage.Shared.Saisons)
local Fiche = require(script.Parent.Parent.Fiche)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local Icones = require(script.Parent.Parent.Icones)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Arsenal = {}

type Categorie = { id: string, nom: string, sous: string, icone: string }

function Arsenal.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local categorie = Armes.ORDRE[1]
	local choisi: Economie.Objet? = nil

	local CATEGORIES: { Categorie } = {}
	for i, nom in Armes.ORDRE do
		table.insert(CATEGORIES, { id = nom, nom = Armes.liste[nom].affichage, sous = `Arme {i}`, icone = nom })
	end
	table.insert(CATEGORIES, { id = "elim", nom = "ÉLIMINATION", sous = "Effet sur les adversaires", icone = "elim" })
	table.insert(CATEGORIES, { id = "trainee", nom = "TRAÎNÉE", sous = "Quand tu vas vite", icone = "trainee" })
	table.insert(CATEGORIES, { id = "corde", nom = "GRAPPIN", sous = "La corde de ton grappin", icone = "grappin" })

	-- à droite : la collection
	local droite = UI.panneau({ Size = UDim2.new(0, 472, 1, -104), Position = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(1, 0) }, cadre)
	local compte = UI.section("COLLECTION", UDim2.fromOffset(24, 20), droite)
	local grille = UI.creer("ScrollingFrame", {
		Size = UDim2.new(1, -34, 1, -72),
		Position = UDim2.fromOffset(21, 60),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = UI.GRIS,
		CanvasSize = UDim2.fromOffset(0, 0),
	}, droite) :: ScrollingFrame
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(206, 156), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	UI.marge(grille, 3, 0, 3, 3)

	local fiche = Fiche.creer(cadre, UDim2.new(0, 330, 1, -44), UDim2.new(1, -330 - 520, 0, 164), message, aller)
	local conseil = UI.ombre(UI.texte({ Size = UDim2.new(1, -850, 0, 20), Position = UDim2.new(0, 330, 1, -238), Text = if UserInputService.TouchEnabled then "Fais glisser ton doigt pour tourner l'arme" else "Fais glisser la souris pour tourner · molette pour zoomer", Font = UI.TEXTE, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center }, cadre))
	-- (la fiche est plus haute sur un petit téléphone)
	local function placerConseil()
		conseil.Position = UDim2.new(0, 330, 1, if workspace.CurrentCamera.ViewportSize.X / UI.facteur() < 1410 then -278 else -238)
	end
	placerConseil()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placerConseil)

	type Entree = { objet: Economie.Objet?, carte: Vignettes.Carte? }
	local entrees: { Entree } = {}
	local baseTrait: UIStroke? = nil
	local baseEtat: TextLabel? = nil

	local function objets(): { Economie.Objet }
		local liste: { Economie.Objet } = {}
		for _, ob in Economie.objets() do
			if ProfilLocal.emplacement(ob) == categorie and ProfilLocal.montrable(ob) then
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
					carte:etat("Équipé", UI.VERT)
					eus += 1
				elseif ProfilLocal.possede(ob.id) then
					carte:etat("Possédé", UI.BLANC)
					eus += 1
				elseif ob.exclusif then
					carte:etat(if ob.exclusif == "vip" then "VIP" else "Pass premium", UI.GRIS)
				elseif ob.saison then
					local actuelle = Saisons.numero(os.time())
					local quand = Saisons.prochaine(ob.collection or 1, actuelle)
					carte:etat(`Saison {quand} : {Rangs.liste[ob.saison].nom}`, if quand == actuelle then UI.JAUNE else UI.GRIS)
				else
					carte:prix(ob)
				end
			end
		end
		compte.Text = `COLLECTION   {eus} / {total}`
		if baseTrait and baseEtat then
			baseTrait.Transparency = if choisi == nil then 0 else 1
			local parDefaut = if Armes.liste[categorie] then equipe == Assembleur.skinValide(nil) else equipe == ""
			baseEtat.Text = if parDefaut then "Équipé" else "Offert"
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

	local boutons: { [string]: { sous: TextLabel, fond: Frame } } = {}

	local function remplir()
		UI.vider(grille)
		table.clear(entrees)
		-- la carte « de base »
		local c = UI.cadre({ LayoutOrder = 0, BackgroundColor3 = UI.CLAIR }, grille)
		UI.arrondi(c)
		baseTrait = UI.contour(c, UI.BLANC, 1, 2)
		local image = UI.boite({ Size = UDim2.new(1, -8, 1, -58), Position = UDim2.fromOffset(4, 4) }, c)
		if Armes.liste[categorie] then
			Vignettes.arme(image, categorie, Assembleur.skinValide(nil), UI.BLANC)
		else
			Vignettes.vide(image, categorie)
		end
		UI.texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 14, 1, -50), Text = if Armes.liste[categorie] then "Usine" else "Aucun", TextSize = 18 }, c)
		baseEtat = UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 1, -28), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right }, c)
		UI.zone(c, function()
			choisir(nil)
		end)
		local actuel: Economie.Objet? = nil
		local liste = objets()
		for i, ob in liste do
			local carte = Vignettes.carte(grille, ob, UDim2.fromOffset(206, 156), i, function()
				choisir(ob)
			end)
			table.insert(entrees, { objet = ob, carte = carte })
			if ob.cle == ProfilLocal.equipe(categorie) then
				actuel = ob
			end
		end
		grille.CanvasSize = UDim2.fromOffset(0, math.ceil((#liste + 1) / 2) * 168 + 6)
		grille.CanvasPosition = Vector2.zero
		for id, b in boutons do
			b.fond.BackgroundColor3 = if id == categorie then UI.ACCENT else UI.PANNEAU
			b.sous.TextColor3 = if id == categorie then UI.BLANC else UI.GRIS
		end
		choisir(actuel)
	end

	-- à gauche : les catégories
	local gauche = UI.boite({ Size = UDim2.new(0, 226, 1, -140), Position = UDim2.fromOffset(64, 104) }, cadre)
	UI.liste(gauche, true, 2)
	for i, c in CATEGORIES do
		local b = UI.cadre({ Size = UDim2.fromOffset(226, 66), LayoutOrder = i }, gauche)
		UI.texte({ Size = UDim2.new(1, -36, 0, 26), Position = UDim2.fromOffset(18, 10), Text = c.nom, TextSize = 22 }, b)
		Icones.carre(b, c.icone, if Armes.liste[c.id] then 62 else 30, UI.BLANC, UDim2.new(1, -14, 0, if Armes.liste[c.id] then 26 else 33), Vector2.new(1, 0.5))
		local sous = UI.texte({ Size = UDim2.new(1, -36, 0, 18), Position = UDim2.fromOffset(18, 36), Text = c.sous, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, b)
		UI.zone(b, function()
			if categorie ~= c.id then
				categorie = c.id
				remplir()
			end
		end)
		boutons[c.id] = { sous = sous, fond = b }
	end

	return {
		cadre = cadre,
		vitrine = true,
		-- arg : un objet à montrer tout de suite
		ouvrir = function(arg: any)
			Vitrine.decalage = 0.26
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
