--!strict
-- 🏋️ ENTRAÎNEMENT : les trois parcours, leurs médailles et les meilleurs temps

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Etat = require(script.Parent.Parent.Etat)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)

local Page = {}

local DROITE = Enum.TextXAlignment.Right

-- `entrer` : passe en jeu sans rejoindre l'arène
function Page.creer(parent: Frame, entrer: () -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.05, ZIndex = 0 }, cadre)
	UI.texte({ Size = UDim2.fromOffset(900, 64), Position = UDim2.fromOffset(64, 96), Text = "ENTRAÎNEMENT", Font = UI.TITRE, TextSize = 70 }, cadre)
	UI.texte({
		Size = UDim2.fromOffset(1000, 26), Position = UDim2.fromOffset(66, 166), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS,
		Text = "Traverse les anneaux le plus vite possible. Personne ne te tire dessus ici. Chaque médaille est payée une fois.",
	}, cadre)

	local rangee = UI.boite({ Size = UDim2.new(1, -128, 0, 520), Position = UDim2.fromOffset(64, 218) }, cadre)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(1 / 3, -14, 1, 0), CellPadding = UDim2.fromOffset(20, 0), SortOrder = Enum.SortOrder.LayoutOrder }, rangee)

	type Ligne = { fond: Frame, etat: TextLabel }
	type Carte = { def: Parcours.Def, lignes: { Ligne }, moi: TextLabel, serveur: TextLabel, bouton: UI.Bouton }
	local cartes: { Carte } = {}
	for i, def in Parcours.liste do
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
			local pastille = UI.cadre({ Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(14, 15), BackgroundColor3 = Parcours.COULEURS[m] }, l)
			UI.arrondi(pastille, 100)
			UI.texte({ Size = UDim2.fromOffset(90, 46), Position = UDim2.fromOffset(42, 0), Text = nom, TextSize = 20 }, l)
			UI.texte({ Size = UDim2.fromOffset(110, 46), Position = UDim2.fromOffset(132, 0), Text = if def.temps[m] >= 600 then "arriver" else Parcours.format(def.temps[m]), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS }, l)
			lignes[m] = { fond = l, etat = UI.texte({ Size = UDim2.fromOffset(110, 46), Position = UDim2.new(1, -14, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 20, TextColor3 = UI.JAUNE, TextXAlignment = DROITE }, l) }
		end
		UI.texte({ Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(24, 344), Text = "Ton record", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, c)
		UI.texte({ Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(24, 374), Text = "Record du serveur", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, c)
		cartes[i] = {
			def = def,
			lignes = lignes,
			moi = UI.texte({ Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.new(1, -24, 0, 344), AnchorPoint = Vector2.new(1, 0), TextSize = 22, TextXAlignment = DROITE }, c),
			serveur = UI.texte({ Size = UDim2.new(0.6, 0, 0, 24), Position = UDim2.new(1, -24, 0, 374), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextXAlignment = DROITE, TextTruncate = Enum.TextTruncate.AtEnd }, c),
			bouton = UI.bouton("COMMENCER", UDim2.new(1, -48, 0, 60), UDim2.new(0, 24, 1, -84), c, { plein = true, taille = 24, clic = function()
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
		for _, c in cartes do
			local gagnee = stats["medaille_" .. c.def.id] or 0 -- 3 = or, 2 = argent, 1 = bronze
			for m, l in c.lignes do
				local prise = 4 - m <= gagnee
				l.etat.Text = if prise then "Obtenue" else `+{c.def.gains[m]} {Economie.SYMBOLE}`
				l.etat.TextColor3 = if prise then UI.VERT else UI.JAUNE
			end
			local ms = stats["temps_" .. c.def.id]
			c.moi.Text = if ms then Parcours.format(ms / 1000) else "pas encore"
			c.moi.TextColor3 = if ms then UI.BLANC else UI.GRIS
			local t, nom = ReplicatedStorage:GetAttribute("RecordTemps_" .. c.def.id), ReplicatedStorage:GetAttribute("RecordNom_" .. c.def.id)
			c.serveur.Text = if typeof(t) == "number" then `{Parcours.format(t)}  {nom}` else "à prendre"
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
