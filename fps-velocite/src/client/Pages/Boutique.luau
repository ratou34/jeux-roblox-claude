--!strict
-- 🛒 BOUTIQUE : les offres du jour (les mêmes pour tout le monde, renouvelées à minuit UTC) et les coffres.
-- Tout s'achète avec les Éclats gagnés en jouant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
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
	local cartes: { { objet: Economie.Objet, carte: Vignettes.Carte, prix: number } } = {}

	-- à droite : les offres, puis les coffres
	local droite = UI.panneau({ Size = UDim2.new(0, 700, 1, -140), Position = UDim2.new(1, -40, 0, 104), AnchorPoint = Vector2.new(1, 0) }, cadre)
	UI.section("OFFRES DU JOUR", UDim2.fromOffset(20, 18), droite, UI.JAUNE)
	local chrono = UI.texte({ Size = UDim2.fromOffset(340, 22), Position = UDim2.new(1, -20, 0, 18), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 14, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, droite)
	local grille = UI.boite({ Size = UDim2.new(1, -40, 0, 366), Position = UDim2.fromOffset(20, 52) }, droite)
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(212, 176), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grille)

	UI.section("COFFRES", UDim2.fromOffset(20, 440), droite, UI.MAGENTA)
	local rangee = UI.boite({ Size = UDim2.new(1, -40, 0, 210), Position = UDim2.fromOffset(20, 472) }, droite)
	UI.liste(rangee, false, 12)
	local compteurs: { [string]: TextLabel } = {}
	for i, c in Economie.coffres() do
		local b = UI.cadre({ Size = UDim2.fromOffset(212, 204), LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, rangee)
		UI.arrondi(b, 8)
		UI.degrade(b, c.couleur2:Lerp(Color3.new(0, 0, 0), 0.3), c.couleur:Lerp(Color3.new(0, 0, 0), 0.62))
		local trait = UI.contour(b, c.couleur, 0.55)
		local image = UI.boite({ Size = UDim2.new(1, 0, 0, 136) }, b)
		Vignettes.coffre(image, c.id)
		UI.texte({ Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(12, 142), Text = c.nom, TextSize = 16 }, b)
		UI.texte({ Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(12, 166), Text = `{UI.nombre(c.prix)} {Economie.SYMBOLE}`, TextSize = 15, TextColor3 = UI.JAUNE }, b)
		compteurs[c.id] = UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 166), TextSize = 13, TextColor3 = UI.VERT, TextXAlignment = Enum.TextXAlignment.Right }, b)
		UI.zone(b, function()
			aller("Coffres", c.id)
		end, function(oui)
			trait.Transparency = if oui then 0 else 0.55
		end)
	end
	UI.texte({ Size = UDim2.new(1, -40, 0, 18), Position = UDim2.new(0, 20, 1, -34), Text = `Les {Economie.MONNAIE} ({Economie.SYMBOLE}) se gagnent en jouant. Rien ne s'achète avec de l'argent réel.`, Font = UI.TEXTE, TextSize = 13, TextColor3 = UI.GRIS }, droite)

	local fiche = Fiche.creer(cadre, UDim2.new(0, 40, 1, -36), UDim2.new(1, -40 - 760, 0, 146), message)
	UI.bouton("TOUT L'ARSENAL", UDim2.fromOffset(210, 42), UDim2.fromOffset(40, 104), cadre, { couleur = UI.ORANGE, taille = 14, clic = function()
		aller("Arsenal")
	end })

	local function maj()
		local actuel = choisi
		local idChoisi = if actuel then actuel.id else ""
		for _, c in cartes do
			c.carte:choisir(idChoisi == c.objet.id)
			if ProfilLocal.possede(c.objet.id) then
				c.carte:etat("POSSÉDÉ", UI.VERT)
			else
				c.carte:etat(`{UI.nombre(c.prix)} {Economie.SYMBOLE}`, UI.JAUNE)
			end
		end
		for id, t in compteurs do
			local n = ProfilLocal.coffres(id)
			t.Text = if n > 0 then `×{n} à ouvrir` else ""
		end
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
		for i, offre in Economie.offres(jourAffiche) do
			local ob = offre.objet
			local carte = Vignettes.carte(grille, ob, UDim2.fromOffset(212, 176), i, function()
				choisir(ob)
			end, Vignettes.genre(ob))
			local badge = UI.texte({ Size = UDim2.fromOffset(54, 24), Position = UDim2.new(1, -62, 0, 8), Text = `-{offre.remise}%`, TextSize = 14, TextColor3 = UI.FOND, BackgroundColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, carte.cadre)
			UI.arrondi(badge, 6)
			table.insert(cartes, { objet = ob, carte = carte, prix = offre.prix })
		end
	end

	local function majChrono()
		local reste = (Economie.jour(os.time()) + 1) * 86400 - os.time()
		chrono.Text = string.format("Nouvelles offres dans %d h %02d", reste // 3600, (reste % 3600) // 60)
	end

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(_: any)
			Vitrine.decalage = 0.72
			remplir()
			majChrono()
			if cartes[1] then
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
