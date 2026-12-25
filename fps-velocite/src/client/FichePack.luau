--!strict
-- 📦 LA FICHE D'UN PACK, en bas de la boutique : tout ce qu'il contient, exactement, avant le prix (shared/VentesRobux.PACKS)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local ProfilLocal = require(script.Parent.ProfilLocal)
local UI = require(script.Parent.UI)
local Vignettes = require(script.Parent.Vignettes)
local Vitrine = require(script.Parent.Vitrine)

export type FichePack = { cadre: Frame, montrer: (self: FichePack, pack: VentesRobux.Pack) -> (), maj: (self: FichePack) -> (), vider: (self: FichePack) -> () }

local FichePack = {}

function FichePack.creer(parent: Instance, position: UDim2, largeur: UDim, message: (string, Color3?) -> ()): FichePack
	local pack: VentesRobux.Pack? = nil
	local enCours = false
	local cadre = UI.boite({ Name = "FichePack", Size = UDim2.new(largeur, UDim.new(0, 282)), Position = position, AnchorPoint = Vector2.new(0, 1), Visible = false }, parent)
	UI.panneau({ Size = UDim2.new(1, 40, 1, 28), Position = UDim2.fromOffset(-20, -4), BackgroundTransparency = 0.12, ZIndex = 0 }, cadre)
	local nom = UI.texte({ Size = UDim2.new(1, -290, 0, 46), Position = UDim2.fromOffset(0, 12), Font = UI.TITRE, TextSize = 40, TextTruncate = Enum.TextTruncate.AtEnd }, cadre)
	local texte = UI.texte({ Size = UDim2.new(1, -290, 0, 44), Position = UDim2.fromOffset(0, 60), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local bouton: UI.Bouton
	bouton = UI.bouton("", UDim2.fromOffset(264, 60), UDim2.new(1, -264, 0, 20), cadre, { plein = true, taille = 24, couleur = UI.ACCENT, clic = function()
		local p = pack
		if not p or enCours or ProfilLocal.aPack(p) then
			return
		end
		enCours = true
		local r = ProfilLocal.demander("pack", p.cle)
		enCours = false
		if not r.ok then
			message(r.message or "Achat impossible.", UI.ROUGE)
		end
	end })
	local rangee = UI.boite({ Size = UDim2.new(1, 0, 0, 132), Position = UDim2.fromOffset(0, 112) }, cadre)
	local avis = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 254), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, cadre)

	local fiche: FichePack = {
		cadre = cadre,
		montrer = function(self: FichePack, p: VentesRobux.Pack)
			pack = p
			UI.vider(rangee)
			nom.Text, texte.Text = p.nom, p.texte
			for i, id in p.contenu do
				local ob = Economie.objet(id)
				if not ob then
					continue
				end
				local r = Economie.rarete(ob.rarete)
				local c = UI.cadre({ Size = UDim2.new(0.25, -9, 1, 0), Position = UDim2.new((i - 1) * 0.25, (i - 1) * 3, 0, 0), BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, rangee)
				UI.arrondi(c)
				Vignettes.image(UI.boite({ Size = UDim2.new(1, -8, 1, -56), Position = UDim2.fromOffset(4, 4) }, c), ob)
				UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = r.couleur }, c)
				UI.texte({ Size = UDim2.new(1, -16, 0, 22), Position = UDim2.new(0, 8, 1, -50), Text = ob.nom, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd }, c)
				UI.texte({ Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 1, -28), Text = Vignettes.genre(ob), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, c)
				UI.zone(c, function()
					Vitrine.objet(ob, 0.45)
				end, function(oui)
					c.BackgroundColor3 = if oui then UI.LIGNE else UI.CLAIR
				end)
			end
			local premier = Economie.objet(p.contenu[1])
			if premier then
				Vitrine.objet(premier, 0.45)
			end
			self:maj()
		end,
		maj = function(_: FichePack)
			local p = pack
			if not p then
				return
			end
			local deja = ProfilLocal.aPack(p)
			local possedes = 0
			for _, id in p.contenu do
				possedes += if ProfilLocal.donnees.objets[id] then 1 else 0
			end
			bouton:actif(not deja)
			avis.Text = if deja then "Tout est dans ton arsenal." elseif p.vip then "Acheté une fois, gardé pour toujours." elseif possedes > 0 then "Ce que tu as déjà devient un bon : tu choisis un autre objet de la même rareté." else "Acheté une fois, gardé pour toujours."
			avis.TextColor3 = if possedes > 0 and not deja then UI.JAUNE else UI.GRIS
			if deja then
				bouton:texte("À TOI")
			else
				ProfilLocal.ecrirePrix(p.cle, function(t)
					if pack == p and not ProfilLocal.aPack(p) then
						bouton:texte(t)
					end
				end)
			end
		end,
		vider = function(_: FichePack)
			UI.vider(rangee)
			pack = nil
		end,
	}
	return fiche
end

return FichePack
