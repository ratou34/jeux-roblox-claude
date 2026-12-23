--!strict
-- 🛒 BOUTIQUE : la sélection du jour (la même pour tout le monde, renouvelée à minuit UTC) et les coffres.
-- Les skins s'y vendent en Robux ; avec des Éclats, on achète des coffres.
-- Les coffres en Robux n'apparaissent que s'ils sont en vente et permis pour ce joueur (shared/VentesRobux.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local Fiche = require(script.Parent.Parent.Fiche)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Boutique = {}

function Boutique.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local jourAffiche = -1
	local choisi: Economie.Objet? = nil
	local cartes: { { objet: Economie.Objet, carte: Vignettes.Carte } } = {}

	-- à droite : la sélection, puis les coffres
	local droite = UI.panneau({ Size = UDim2.new(0, 724, 1, -64), Position = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(1, 0) }, cadre)
	local liste = UI.defile({ Size = UDim2.fromScale(1, 1) }, 812, droite)
	UI.section("SÉLECTION DU JOUR", UDim2.fromOffset(24, 20), liste)
	local chrono = UI.texte({ Size = UDim2.fromOffset(340, 22), Position = UDim2.new(1, -24, 0, 22), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, liste)
	local grille = UI.boite({ Size = UDim2.new(1, -48, 0, 404), Position = UDim2.fromOffset(24, 62) }, liste)
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(217, 192), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)

	UI.section("COFFRES", UDim2.fromOffset(24, 492), liste)
	local rangee = UI.boite({ Size = UDim2.new(1, -48, 0, 220), Position = UDim2.fromOffset(24, 534) }, liste)
	UI.liste(rangee, false, 12)
	local titreRobux = UI.section("COFFRES EN ROBUX, MEILLEURES CHANCES", UDim2.fromOffset(24, 776), liste)
	local rangeeRobux = UI.boite({ Size = UDim2.new(1, -48, 0, 220), Position = UDim2.fromOffset(24, 818) }, liste)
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

	local fiche = Fiche.creer(cadre, UDim2.new(0, 64, 1, -44), UDim2.new(1, -64 - 772, 0, 164), message, aller, true)
	UI.bouton("VOIR TOUS LES OBJETS", UDim2.fromOffset(260, 44), UDim2.fromOffset(64, 104), cadre, { taille = 18, icone = "arsenal", clic = function()
		aller("Arsenal")
	end })

	local function maj()
		local actuel = choisi
		local idChoisi = if actuel then actuel.id else ""
		for _, c in cartes do
			c.carte:choisir(idChoisi == c.objet.id)
			if ProfilLocal.possede(c.objet.id) then
				c.carte:etat("Possédé", UI.VERT)
			else
				local ob, carte = c.objet, c.carte
				if VentesRobux.vendable(ob) then
					ProfilLocal.ecrirePrix(ob.rarete, function(t)
						if not ProfilLocal.possede(ob.id) then
							carte:etat(t, UI.BLANC)
						end
					end)
				else
					carte:etat("Coffres", UI.GRIS)
				end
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
		pied.cadre.Position = UDim2.fromOffset(24, if robux then 1060 else 776)
		liste.CanvasSize = UDim2.fromOffset(0, if robux then 1096 else 812)
		fiche:maj()
	end

	local function choisir(ob: Economie.Objet)
		choisi = ob
		Vitrine.objet(ob, 0.45)
		fiche:montrer(ob)
		maj()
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
		-- arg : un objet à montrer tout de suite
		ouvrir = function(arg: any)
			Vitrine.decalage = 0.72
			remplir()
			majChrono()
			local ob = Economie.objet(arg)
			if ob then
				choisir(ob)
			elseif cartes[1] then
				choisir(cartes[1].objet)
			end
		end,
		fermer = function()
			UI.vider(grille)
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
