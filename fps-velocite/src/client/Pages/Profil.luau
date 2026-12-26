--!strict
-- 👤 PROFIL : niveau, statistiques, collection et équipement

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Titres = require(ReplicatedStorage.Shared.Titres)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local Icones = require(script.Parent.Parent.Icones)
local RangUI = require(script.Parent.Parent.RangUI)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)

local Profil = {}

local LIGNE_DUEL = 68 -- la hauteur d'une ligne des derniers duels

function Profil.creer(parent: Frame, aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.05, ZIndex = 0 }, cadre)
	local d = ProfilLocal.donnees

	-- identité et niveau, en grand, sans cadre
	local haut = UI.boite({ Size = UDim2.new(1, -128, 0, 130), Position = UDim2.fromOffset(64, 100) }, cadre)
	local niveau = UI.texte({ Size = UDim2.fromOffset(130, 110), Font = UI.TITRE, TextSize = 122 }, haut)
	UI.texte({ Size = UDim2.fromOffset(600, 44), Position = UDim2.fromOffset(150, 14), Text = Players.LocalPlayer.DisplayName, TextSize = 40 }, haut)
	local xp = UI.texte({ Size = UDim2.fromOffset(600, 22), Position = UDim2.fromOffset(150, 60), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, haut)
	local jaugeXp = UI.jauge(UDim2.fromOffset(560, 6), UDim2.fromOffset(150, 94), haut, UI.BLANC)
	local eclats = UI.riche({ Size = UDim2.fromOffset(300, 50), Position = UDim2.new(1, 0, 0, 12), AnchorPoint = Vector2.new(1, 0), TextSize = 42, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, haut)
	local sauvegarde = UI.texte({ Size = UDim2.fromOffset(400, 20), Position = UDim2.new(1, 0, 0, 66), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, haut)

	-- le rang en duel
	local blason = RangUI.blason(haut, 84, { Position = UDim2.new(0.5, 24, 0, 14) })
	local rangNom = UI.texte({ Size = UDim2.fromOffset(300, 44), Position = UDim2.new(0.5, 124, 0, 14), TextSize = 36 }, haut)
	local rangTexte = UI.texte({ Size = UDim2.fromOffset(300, 22), Position = UDim2.new(0.5, 124, 0, 60), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, haut)
	local rangJauge = UI.jauge(UDim2.fromOffset(260, 6), UDim2.new(0.5, 124, 0, 94), haut, UI.BLANC)

	-- statistiques
	local stats = UI.boite({ Size = UDim2.new(0.5, -88, 1, -304), Position = UDim2.fromOffset(64, 256) }, cadre)
	-- trois vues : les derniers duels, toutes les statistiques, ou les titres
	local vues: { [string]: Frame } = {}
	local onglets: { [string]: UI.Bouton } = {}
	local function montrer(id: string)
		for nom, v in vues do
			v.Visible = nom == id
			onglets[nom]:couleur(if nom == id then UI.ACCENT else UI.CLAIR)
		end
	end
	local hautOnglet = if UI.telephone() then 60 else 34 -- (assez haut pour un doigt)
	for i, v in { { "Duels", "DERNIERS DUELS" }, { "Stats", "STATISTIQUES" }, { "Titres", "TITRES" } } do
		vues[v[1]] = UI.boite({ Name = v[1], Size = UDim2.new(1, 0, 1, -8 - hautOnglet), Position = UDim2.fromOffset(0, 8 + hautOnglet), Visible = false }, stats)
		onglets[v[1]] = UI.bouton(v[2], UDim2.fromOffset(190, hautOnglet), UDim2.fromOffset((i - 1) * 198, -6), stats, { taille = 17, plein = true, couleur = UI.CLAIR, clic = function()
			montrer(v[1])
		end })
	end
	montrer("Duels")

	-- les derniers duels, une ligne chacun
	local rienEncore = UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 16), Text = "Tes duels apparaîtront ici. Lance un 1V1 depuis l'accueil !", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, vues.Duels)
	local listeDuels = UI.defile({ Size = UDim2.new(1, 6, 1, 0) }, Economie.HISTORIQUE * LIGNE_DUEL, vues.Duels)
	local function ilYA(date: number): string
		local s = math.max(0, os.time() - date)
		if s < 90 then
			return "à l'instant"
		elseif s < 3600 then
			return `il y a {s // 60} min`
		elseif s < 86400 then
			return `il y a {s // 3600} h`
		end
		return `il y a {s // 86400} j`
	end
	local function majDuels()
		UI.vider(listeDuels)
		rienEncore.Visible = #d.historique == 0
		for i, h in d.historique do
			local arene = ArenesDuel.liste[h.carte]
			local arme = if h.arme then Armes.liste[h.arme] else nil
			local couleur = if h.victoire then UI.VERT else UI.ROUGE
			local l = UI.cadre({ Size = UDim2.new(1, -20, 0, LIGNE_DUEL - 8), Position = UDim2.fromOffset(0, (i - 1) * LIGNE_DUEL), BackgroundColor3 = UI.PANNEAU }, listeDuels)
			UI.arrondi(l)
			UI.cadre({ Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = couleur }, l)
			UI.texte({ Size = UDim2.new(0, 90, 1, 0), Position = UDim2.fromOffset(22, 0), Text = `{h.pour} – {h.contre}`, Font = UI.TITRE, TextSize = 34 }, l)
			UI.texte({ Size = UDim2.new(1, -310, 0, 24), Position = UDim2.new(0, 124, 0.5, -24), Text = `{h.mode}  {if arene then arene.nom else h.carte}`, TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd }, l)
			UI.texte({ Size = UDim2.new(1, -310, 0, 20), Position = UDim2.new(0, 124, 0.5, 2), Text = (if h.bots then "Contre des bots" else "Contre des joueurs") .. (if h.arme == "Surprise" then ", arme surprise" elseif arme then `, {arme.affichage} seulement` else ""), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, l)
			UI.texte({ Size = UDim2.fromOffset(160, 24), Position = UDim2.new(1, -18, 0.5, -24), AnchorPoint = Vector2.new(1, 0), Text = `{if h.trophees >= 0 then "+" else ""}{h.trophees} trophées`, TextSize = 19, TextColor3 = couleur, TextXAlignment = Enum.TextXAlignment.Right }, l)
			UI.texte({ Size = UDim2.fromOffset(160, 20), Position = UDim2.new(1, -18, 0.5, 2), AnchorPoint = Vector2.new(1, 0), Text = ilYA(h.date), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, l)
		end
	end

	type Stat = { nom: string, icone: string, lire: () -> string }
	local function brut(cle: string): () -> string
		return function()
			return UI.nombre(d.stats[cle] or 0)
		end
	end
	local STATS: { Stat } = {
		{ nom = "Éliminations", icone = "tir", lire = brut("elims") },
		{ nom = "Ratio élim. / morts", icone = "ratio", lire = function()
			return (string.gsub(string.format("%.2f", (d.stats.elims or 0) / math.max(1, d.stats.morts or 0)), "%.", ","))
		end },
		{ nom = "Tirs dans la tête", icone = "tete", lire = brut("tetes") },
		{ nom = "Élim. en l'air", icone = "air", lire = brut("elims_air") },
		{ nom = "Duels gagnés", icone = "victoire", lire = function()
			return `{UI.nombre(d.stats.duels_gagnes or 0)} / {UI.nombre(d.stats.duels or 0)}`
		end },
		{ nom = "Record de trophées", icone = "medaille", lire = brut("record_trophees") },
		{ nom = "Duels gagnés d'affilée", icone = "record", lire = brut("meilleure_serie_duels") },
		{ nom = "Victoires en arène", icone = "victoire", lire = brut("victoires") },
		{ nom = "Précision en duel", icone = "arsenal", lire = function()
			local tirs = d.stats.duel_tirs or 0
			return if tirs > 0 then `{math.floor((d.stats.duel_touches or 0) / tirs * 100 + 0.5)} %` else "—"
		end },
		{ nom = "Parties jouées", icone = "parties", lire = brut("parties") },
		{ nom = "Minutes de jeu", icone = "temps", lire = brut("minutes") },
		{ nom = "Meilleure série", icone = "serie", lire = brut("meilleure_serie") },
		{ nom = "Record sur une partie", icone = "record", lire = brut("record_elims") },
		{ nom = "Élim. en enchaînement", icone = "enchainement", lire = brut("elims_style") },
		{ nom = "Plus long enchaînement", icone = "dash", lire = brut("meilleur_enchainement") },
		{ nom = "Sauts muraux", icone = "mur", lire = brut("saut_mural") },
		{ nom = "Coffres ouverts", icone = "coffres", lire = brut("coffres") },
		{ nom = "Arme préférée", icone = "arsenal", lire = function()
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
	local grille = UI.defile({ Size = UDim2.new(1, 6, 1, 0) }, 6 * 90, vues.Stats)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(1 / 3, -16, 0, 90), CellPadding = UDim2.fromOffset(20, 0), SortOrder = Enum.SortOrder.LayoutOrder }, grille)
	local valeurs: { TextLabel } = {}
	for i, s in STATS do
		local c = UI.boite({ LayoutOrder = i }, grille)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), c)
		Icones.creer(c, s.icone, 34, UI.BLEU, { Position = UDim2.fromOffset(2, 22) })
		valeurs[i] = UI.texte({ Size = UDim2.new(1, -52, 0, 44), Position = UDim2.fromOffset(52, 8), TextSize = 34 }, c)
		UI.texte({ Size = UDim2.new(1, -52, 0, 40), Position = UDim2.fromOffset(52, 51), Text = s.nom, Font = UI.TEXTE, TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = UI.GRIS }, c)
	end

	-- les titres : une case chacun, avec l'avancement ; un clic pour le porter, un autre pour l'enlever
	-- (elle défile : il y en a plus que de place, surtout sur un téléphone ; ceux qu'on a sont en haut)
	local grilleTitres = UI.creer("ScrollingFrame", {
		Size = UDim2.new(1, 12, 1, -10), Position = UDim2.fromOffset(0, 6), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = UI.GRIS, ScrollBarImageTransparency = 0.4,
	}, vues.Titres) :: ScrollingFrame
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.5, -18, 0, 49), CellPadding = UDim2.fromOffset(12, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grilleTitres)
	local cases: { [Titres.Titre]: { cadre: Frame, nom: TextLabel, etat: TextLabel, jauge: UI.Jauge } } = {}
	local function titrePorte(): string?
		local t = Players.LocalPlayer:GetAttribute("Titre")
		return if typeof(t) == "string" then t else nil
	end
	for _, t in Titres.liste do
		local c = UI.cadre({ LayoutOrder = t.ordre, BackgroundColor3 = UI.CLAIR }, grilleTitres)
		UI.arrondi(c)
		cases[t] = {
			cadre = c,
			nom = UI.texte({ Size = UDim2.new(1, -120, 0, 24), Position = UDim2.fromOffset(12, 3), Text = t.nom, TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd }, c),
			etat = UI.texte({ Size = UDim2.fromOffset(100, 24), Position = UDim2.new(1, -12, 0, 3), AnchorPoint = Vector2.new(1, 0), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right }, c),
			jauge = UI.jauge(UDim2.new(1, 0, 0, 3), UDim2.new(0, 0, 1, -3), c, Economie.rarete(t.rarete).couleur),
		}
		UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 25), Text = t.comment, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, c)
		UI.zone(c, function()
			if Titres.gagne(t, d.stats) then
				ProfilLocal.demander("titre", if titrePorte() == t.id then Titres.AUCUN else t.id)
			end
		end)
	end
	local function majTitres()
		local eus = 0
		for t, c in cases do
			local ok, porte = Titres.gagne(t, d.stats), titrePorte() == t.id
			local n = math.min(d.stats[t.stat] or 0, t.but)
			eus += if ok then 1 else 0
			c.cadre.BackgroundTransparency = if porte then 0 elseif ok then 0.4 else 0.75
			c.cadre.LayoutOrder = if ok then -t.ordre else t.ordre
			c.nom.TextColor3 = if ok then Titres.couleur(t) else UI.GRIS
			c.etat.Text = if porte then "PORTÉ" elseif ok then "GAGNÉ" else `{UI.nombre(n)} / {UI.nombre(t.but)}`
			c.etat.TextColor3 = if porte then UI.JAUNE elseif ok then UI.VERT else UI.GRIS
			c.jauge:regler(n / t.but, 0.4)
		end
		onglets.Titres:texte(`TITRES  {eus}/{#Titres.liste}`)
	end

	-- équipement et collection
	local droite = UI.defile({ Size = UDim2.new(0.5, -78, 1, -276), Position = UDim2.new(0.5, 24, 0, 256) }, 590, cadre)
	UI.section("ÉQUIPEMENT", UDim2.fromOffset(0, 0), droite)
	local equipement = UI.boite({ Size = UDim2.new(1, -14, 0, 190), Position = UDim2.fromOffset(0, 42) }, droite)
	UI.creer("UIGridLayout", { CellSize = UDim2.new(0.25, -9, 1, 0), CellPadding = UDim2.fromOffset(12, 0), SortOrder = Enum.SortOrder.LayoutOrder }, equipement)
	UI.section("COLLECTION", UDim2.fromOffset(0, 266), droite)
	local lignes: { [string]: { jauge: UI.Jauge, texte: TextLabel } } = {}
	for i, nom in Economie.ORDRE_RARETES do
		local r = Economie.rarete(nom)
		local l = UI.boite({ Size = UDim2.new(1, -14, 0, 44), Position = UDim2.fromOffset(0, 308 + (i - 1) * 46) }, droite)
		UI.texte({ Size = UDim2.fromOffset(130, 24), Text = nom, TextSize = 20, TextColor3 = r.couleur:Lerp(UI.BLANC, 0.25) }, l)
		lignes[nom] = {
			jauge = UI.jauge(UDim2.new(1, -220, 0, 6), UDim2.fromOffset(130, 10), l, r.couleur),
			texte = UI.texte({ Size = UDim2.fromOffset(80, 24), Position = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right }, l),
		}
	end

	local function maj()
		local n, dans, pour = ProfilLocal.niveau()
		niveau.Text = tostring(n)
		xp.Text = `{UI.nombre(dans)} / {UI.nombre(pour)} XP avant le niveau {n + 1}`
		jaugeXp:regler(dans / math.max(1, pour), 0.4)
		eclats:texte(`{UI.nombre(ProfilLocal.eclats())} {Economie.SYMBOLE}`)
		sauvegarde.Text = if d.sauvegarde then "Profil sauvegardé" else "Profil non sauvegardé (jeu pas encore publié)"
		local trophees = d.stats.trophees or 0
		local rang, _, part, suivant = Rangs.de(trophees)
		blason:montrer(trophees)
		rangNom.Text, rangNom.TextColor3 = rang.nom, rang.couleur:Lerp(UI.BLANC, 0.25)
		rangTexte.Text = if suivant then `{trophees} / {suivant} trophées` else `{trophees} trophées`
		rangJauge.barre.BackgroundColor3 = rang.couleur
		rangJauge:regler(part, 0.4)
		majDuels()
		majTitres()
		for i, s in STATS do
			valeurs[i].Text = s.lire()
		end
		local eus: { [string]: number }, total: { [string]: number } = {}, {}
		for _, o in Economie.objets() do
			if not ProfilLocal.montrable(o) then
				continue
			end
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
				local c = UI.cadre({ LayoutOrder = i }, equipement)
				UI.arrondi(c)
				Vignettes.arme(UI.boite({ Size = UDim2.new(1, -8, 1, -64), Position = UDim2.fromOffset(4, 4) }, c), nom, skin.id, skin.neon)
				UI.texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 1, -54), Text = Armes.liste[nom].affichage, TextSize = 18 }, c)
				UI.texte({ Size = UDim2.new(1, -24, 0, 20), Position = UDim2.new(0, 12, 1, -30), Text = skin.nom, TextSize = 16, Font = UI.TEXTE, TextColor3 = skin.couleurRarete:Lerp(UI.BLANC, 0.35), TextTruncate = Enum.TextTruncate.AtEnd }, c)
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
