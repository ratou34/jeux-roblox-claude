--!strict
-- 🏋️ ENTRAÎNEMENT : les trois parcours et le stand de tir, leurs médailles et les records

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Etat = require(script.Parent.Parent.Etat)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local Icones = require(script.Parent.Parent.Icones)
local UI = require(script.Parent.Parent.UI)

local Page = {}

local DROITE = Enum.TextXAlignment.Right

-- `entrer` : passe en jeu sans rejoindre l'arène
function Page.creer(parent: Frame, entrer: () -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.05, ZIndex = 0 }, cadre)
	UI.texte({ Size = UDim2.fromOffset(900, 64), Position = UDim2.fromOffset(64, 96), Text = "ENTRAÎNEMENT", Font = UI.TITRE, TextSize = 70 }, cadre)
	UI.texte({
		Size = UDim2.fromOffset(1200, 26), Position = UDim2.fromOffset(66, 166), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS,
		Text = "Traverse les anneaux le plus vite possible, ou exerce ta visée. Personne ne te tire dessus ici. Chaque médaille est payée une fois.",
	}, cadre)

	local rangee = UI.boite({ Size = UDim2.new(1, -128, 0, 520), Position = UDim2.fromOffset(64, 218) }, cadre)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(1 / 4, -12, 1, 0), CellPadding = UDim2.fromOffset(16, 0), SortOrder = Enum.SortOrder.LayoutOrder }, rangee)

	type Ligne = { fond: Frame, etat: UI.Riche }
	type Fiche = { id: string, nom: string, niveau: string, description: string, gains: { number }, buts: { string } }
	type Carte = { def: Fiche, lignes: { Ligne }, moi: TextLabel, serveur: TextLabel, titreServeur: TextLabel, bouton: UI.Bouton }
	local cartes: { Carte } = {}
	local fiches: { Fiche } = {}
	local function fiche(d: any, buts: { string })
		table.insert(fiches, { id = d.id, nom = d.nom, niveau = d.niveau, description = d.description, gains = d.gains, buts = buts })
	end
	for _, d in Parcours.liste do
		local textes: { string } = {}
		for m, temps in d.temps do
			textes[m] = if temps >= 600 then "arriver" else Parcours.format(temps)
		end
		fiche(d, textes)
	end
	local cibles: { string } = {}
	for m, s in Parcours.STAND.scores do
		cibles[m] = `{s} cibles`
	end
	fiche(Parcours.STAND, cibles)
	-- un record : un temps, ou un nombre de cibles
	local function valeur(id: string, v: number): string
		return if id == Parcours.STAND.id then `{v} cibles` else Parcours.format(v)
	end
	for i, def in fiches do
		local c = UI.panneau({ LayoutOrder = i }, rangee)
		UI.texte({ Size = UDim2.new(1, -48, 0, 20), Position = UDim2.fromOffset(24, 22), Text = def.niveau, TextSize = 18, TextColor3 = UI.ACCENT }, c)
		UI.texte({ Size = UDim2.new(1, -48, 0, 42), Position = UDim2.fromOffset(24, 44), Text = def.nom, Font = UI.TITRE, TextSize = 46 }, c)
		UI.texte({
			Size = UDim2.new(1, -48, 0, 70), Position = UDim2.fromOffset(24, 94), Text = def.description, Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		}, c)
		local lignes: { Ligne } = {}
		for m, nom in Parcours.MEDAILLES do
			local l = UI.cadre({ Size = UDim2.new(1, -48, 0, 46), Position = UDim2.fromOffset(24, 172 + (m - 1) * 52), BackgroundColor3 = UI.CLAIR }, c)
			UI.arrondi(l)
			Icones.creer(l, "medaille", 28, Parcours.COULEURS[m], { Position = UDim2.fromOffset(8, 9) })
			UI.texte({ Size = UDim2.fromOffset(90, 46), Position = UDim2.fromOffset(42, 0), Text = nom, TextSize = 20 }, l)
			UI.texte({ Size = UDim2.fromOffset(110, 46), Position = UDim2.fromOffset(132, 0), Text = def.buts[m], Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS }, l)
			lignes[m] = { fond = l, etat = UI.riche({ Size = UDim2.fromOffset(110, 46), Position = UDim2.new(1, -14, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 20, TextColor3 = UI.JAUNE, TextXAlignment = DROITE }, l) }
		end
		UI.texte({ Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(24, 344), Text = "Ton record", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, c)
		local titreServeur = UI.texte({ Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(24, 374), Text = "Record du serveur", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, c)
		cartes[i] = {
			def = def,
			lignes = lignes,
			titreServeur = titreServeur,
			moi = UI.texte({ Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.new(1, -24, 0, 344), AnchorPoint = Vector2.new(1, 0), TextSize = 22, TextXAlignment = DROITE }, c),
			serveur = UI.texte({ Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.new(1, -24, 0, 374), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextXAlignment = DROITE, TextTruncate = Enum.TextTruncate.AtEnd }, c),
			bouton = UI.bouton("COMMENCER", UDim2.new(1, -48, 0, 60), UDim2.new(0, 24, 1, -84), c, { plein = true, taille = 24, icone = "parcours", clic = function()
				if Etat.entrainement ~= def.id then
					Remotes.Entrainement:FireServer("entrer", def.id)
				end
				entrer()
			end }),
		}
	end

	local retour = UI.bouton("RETOUR À L'ARÈNE", UDim2.fromOffset(300, 56), UDim2.fromOffset(64, 764), cadre, { taille = 20, clic = function()
		Remotes.Entrainement:FireServer("quitter")
		entrer()
	end })

	local function maj()
		local stats = ProfilLocal.donnees.stats
		local monde = ReplicatedStorage:GetAttribute("RecordsMonde") == true
		for _, c in cartes do
			c.titreServeur.Text = if monde then "Record du monde" else "Record du serveur"
			local gagnee = stats["medaille_" .. c.def.id] or 0 -- 3 = or, 2 = argent, 1 = bronze
			for m, l in c.lignes do
				local prise = 4 - m <= gagnee
				l.etat:texte(if prise then "Obtenue" else `+{c.def.gains[m]} {Economie.SYMBOLE}`)
				l.etat:couleur(if prise then UI.VERT else UI.JAUNE)
			end
			local temps = stats["temps_" .. c.def.id]
			local ms = if c.def.id == Parcours.STAND.id then stats.score_Stand elseif temps then temps / 1000 else nil
			c.moi.Text = if ms then valeur(c.def.id, ms) else "pas encore"
			c.moi.TextColor3 = if ms then UI.BLANC else UI.GRIS
			local t, nom = ReplicatedStorage:GetAttribute("RecordTemps_" .. c.def.id), ReplicatedStorage:GetAttribute("RecordNom_" .. c.def.id)
			c.serveur.Text = if typeof(t) == "number" then `{valeur(c.def.id, t)}  {nom}` else "à prendre"
			c.serveur.TextColor3 = if typeof(t) == "number" then UI.BLANC else UI.GRIS
			c.bouton:texte(if Etat.entrainement == c.def.id then "CONTINUER" else "COMMENCER")
		end
		retour.objet.Visible = Etat.entrainement ~= nil
	end

	return { cadre = cadre, vitrine = false, ouvrir = function(_: any)
		maj()
	end, fermer = function() end, maj = maj }
end

return Page
