--!strict
-- 👤 PROFIL : niveau, statistiques, collection et équipement

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)

local Profil = {}

function Profil.creer(parent: Frame, aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, ZIndex = 0 }, cadre)
	local d = ProfilLocal.donnees

	-- identité et niveau
	local haut = UI.panneau({ Size = UDim2.new(1, -160, 0, 150), Position = UDim2.fromOffset(80, 110) }, cadre, UI.CYAN)
	local rond = UI.cadre({ Size = UDim2.fromOffset(104, 104), Position = UDim2.fromOffset(24, 23), BackgroundColor3 = UI.CLAIR }, haut)
	UI.arrondi(rond, 52)
	UI.contour(rond, UI.CYAN, 0, 4)
	local niveau = UI.texte({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 22), Font = UI.TITRE, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Center }, rond)
	UI.texte({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 68), Text = "NIVEAU", TextSize = 12, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, rond)
	UI.texte({ Size = UDim2.fromOffset(600, 36), Position = UDim2.fromOffset(152, 28), Text = Players.LocalPlayer.DisplayName, TextSize = 30 }, haut)
	local xp = UI.texte({ Size = UDim2.fromOffset(600, 20), Position = UDim2.fromOffset(152, 68), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS }, haut)
	local jaugeXp = UI.jauge(UDim2.new(1, -470, 0, 14), UDim2.fromOffset(152, 98), haut, UI.CYAN)
	local eclats = UI.texte({ Size = UDim2.fromOffset(280, 44), Position = UDim2.new(1, -24, 0, 32), AnchorPoint = Vector2.new(1, 0), TextSize = 34, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, haut)
	UI.texte({ Size = UDim2.fromOffset(280, 20), Position = UDim2.new(1, -24, 0, 78), AnchorPoint = Vector2.new(1, 0), Text = Economie.MONNAIE, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, haut)
	local sauvegarde = UI.texte({ Size = UDim2.fromOffset(300, 16), Position = UDim2.new(1, -24, 0, 106), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 12, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, haut)

	-- statistiques
	local stats = UI.panneau({ Size = UDim2.new(0.5, -90, 1, -320), Position = UDim2.fromOffset(80, 280) }, cadre)
	UI.section("STATISTIQUES", UDim2.fromOffset(20, 18), stats, UI.CYAN)
	type Stat = { nom: string, lire: () -> string }
	local function brut(cle: string): () -> string
		return function()
			return UI.nombre(d.stats[cle] or 0)
		end
	end
	local STATS: { Stat } = {
		{ nom = "Éliminations", lire = brut("elims") },
		{ nom = "Ratio élim. / morts", lire = function()
			return (string.gsub(string.format("%.2f", (d.stats.elims or 0) / math.max(1, d.stats.morts or 0)), "%.", ","))
		end },
		{ nom = "Tirs dans la tête", lire = brut("tetes") },
		{ nom = "Élim. en l'air", lire = brut("elims_air") },
		{ nom = "Victoires", lire = brut("victoires") },
		{ nom = "Podiums", lire = brut("podiums") },
		{ nom = "Parties jouées", lire = brut("parties") },
		{ nom = "Minutes de jeu", lire = brut("minutes") },
		{ nom = "Meilleure série", lire = brut("meilleure_serie") },
		{ nom = "Record sur une partie", lire = brut("record_elims") },
		{ nom = "Coffres ouverts", lire = brut("coffres") },
		{ nom = "Arme préférée", lire = function()
			local meilleure, combien = "—", 0
			for _, nom in Armes.ORDRE do
				local n = d.stats["elims_" .. nom] or 0
				if n > combien then
					meilleure, combien = Armes.liste[nom].affichage, n
				end
			end
			return meilleure
		end },
	}
	local grille = UI.boite({ Size = UDim2.new(1, -40, 1, -64), Position = UDim2.fromOffset(20, 52) }, stats)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0.25, -9), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	local valeurs: { TextLabel } = {}
	for i, s in STATS do
		local c = UI.cadre({ BackgroundColor3 = UI.CLAIR, BackgroundTransparency = 0.45, LayoutOrder = i }, grille)
		UI.arrondi(c, 8)
		valeurs[i] = UI.texte({ Size = UDim2.new(1, -28, 0, 32), Position = UDim2.new(0, 14, 0.5, -30), TextSize = 26 }, c)
		UI.texte({ Size = UDim2.new(1, -28, 0, 18), Position = UDim2.new(0, 14, 0.5, 8), Text = s.nom, Font = UI.TEXTE, TextSize = 14, TextColor3 = UI.GRIS }, c)
	end

	-- équipement et collection
	local droite = UI.panneau({ Size = UDim2.new(0.5, -90, 1, -320), Position = UDim2.new(0.5, 10, 0, 280) }, cadre)
	UI.section("MON ÉQUIPEMENT", UDim2.fromOffset(20, 18), droite, UI.ORANGE)
	local equipement = UI.boite({ Size = UDim2.new(1, -40, 0, 150), Position = UDim2.fromOffset(20, 52) }, droite)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.25, -9, 1, 0), CellPadding = UDim2.fromOffset(12, 0), SortOrder = Enum.SortOrder.LayoutOrder }, equipement)
	UI.section("COLLECTION", UDim2.fromOffset(20, 224), droite, UI.MAGENTA)
	local lignes: { [string]: { jauge: UI.Jauge, texte: TextLabel } } = {}
	for i, nom in Economie.ORDRE_RARETES do
		local r = Economie.rarete(nom)
		local l = UI.boite({ Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromOffset(20, 256 + (i - 1) * 34) }, droite)
		UI.texte({ Size = UDim2.fromOffset(130, 20), Text = nom, TextSize = 15, TextColor3 = r.couleur }, l)
		lignes[nom] = {
			jauge = UI.jauge(UDim2.new(1, -220, 0, 9), UDim2.fromOffset(130, 6), l, r.couleur),
			texte = UI.texte({ Size = UDim2.fromOffset(80, 20), Position = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right }, l),
		}
	end

	local function maj()
		local n, dans, pour = ProfilLocal.niveau()
		niveau.Text = tostring(n)
		xp.Text = `{UI.nombre(dans)} / {UI.nombre(pour)} XP avant le niveau {n + 1}`
		jaugeXp:regler(dans / math.max(1, pour), 0.4)
		eclats.Text = `{UI.nombre(ProfilLocal.eclats())} {Economie.SYMBOLE}`
		sauvegarde.Text = if d.sauvegarde then "Profil sauvegardé" else "Profil non sauvegardé (jeu pas encore publié)"
		for i, s in STATS do
			valeurs[i].Text = s.lire()
		end
		local eus: { [string]: number }, total: { [string]: number } = {}, {}
		for _, o in Economie.objets() do
			total[o.rarete] = (total[o.rarete] or 0) + 1
			if ProfilLocal.possede(o.id) then
				eus[o.rarete] = (eus[o.rarete] or 0) + 1
			end
		end
		for nom, l in lignes do
			l.texte.Text = `{eus[nom] or 0} / {total[nom] or 0}`
			l.jauge:regler((eus[nom] or 0) / math.max(1, total[nom] or 1), 0.4)
		end
	end

	return {
		cadre = cadre,
		vitrine = false,
		ouvrir = function(_: any)
			UI.vider(equipement)
			for i, nom in Armes.ORDRE do
				local skin = Assembleur.skin(ProfilLocal.equipe(nom))
				local c = UI.cadre({ BackgroundColor3 = UI.CLAIR, LayoutOrder = i }, equipement)
				UI.arrondi(c, 8)
				UI.contour(c, skin.couleurRarete, 0.4)
				Vignettes.arme(UI.boite({ Size = UDim2.new(1, -8, 1, -50), Position = UDim2.fromOffset(4, 4) }, c), nom, skin.id, skin.neon)
				UI.texte({ Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 10, 1, -44), Text = Armes.liste[nom].affichage, TextSize = 14 }, c)
				UI.texte({ Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 10, 1, -24), Text = skin.nom, TextSize = 12, Font = UI.TEXTE, TextColor3 = skin.couleurRarete, TextTruncate = Enum.TextTruncate.AtEnd }, c)
				UI.zone(c, function()
					aller("Arsenal", `skin:{nom}:{skin.id}`)
				end)
			end
			maj()
		end,
		fermer = function()
			UI.vider(equipement)
		end,
		maj = maj,
	}
end

return Profil
