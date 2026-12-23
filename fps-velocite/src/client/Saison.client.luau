--!strict
-- 🗓️ FIN DE SAISON : au menu, on montre une fois le meilleur rang de la saison finie, le cadeau reçu et les
-- trophées avec lesquels on repart (shared/Saisons.luau pour les règles, server/Profil.luau les applique)

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Saisons = require(ReplicatedStorage.Shared.Saisons)
local Sons = require(ReplicatedStorage.Shared.Sons)
local DuelLocal = require(script.Parent.DuelLocal)
local Etat = require(script.Parent.Etat)
local ProfilLocal = require(script.Parent.ProfilLocal)
local RangUI = require(script.Parent.RangUI)
local UI = require(script.Parent.UI)

local MILIEU = Vector2.new(0.5, 0.5)
local CENTRE = Enum.TextXAlignment.Center

local gui, racine = UI.ecran("SaisonVelocite", 16)
gui.Enabled = false
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, Active = true }, racine)
local carte = UI.panneau({ Size = UDim2.fromOffset(560, 560), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = MILIEU, BackgroundTransparency = 0 }, racine)
local titre = UI.texte({ Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 34), Font = UI.TITRE, TextSize = 52, TextXAlignment = CENTRE }, carte)
UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 94), Text = "Ton meilleur rang", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, carte)
local blason = RangUI.blason(carte, 140, { Position = UDim2.new(0.5, 0, 0, 200), AnchorPoint = MILIEU })
local rangNom = UI.texte({ Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 278), Font = UI.TITRE, TextSize = 46, TextXAlignment = CENTRE }, carte)
local cadeau = UI.riche({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 342), TextSize = 25, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE }, carte)
local gagnes = UI.texte({ Size = UDim2.new(1, -80, 0, 46), Position = UDim2.fromOffset(40, 382), TextSize = 19, TextColor3 = UI.JAUNE, TextWrapped = true, TextXAlignment = CENTRE }, carte)
local trait = UI.filet(UDim2.fromOffset(40, 392), UDim2.new(1, -80, 0, 1), carte)
local suite = UI.texte({ Size = UDim2.new(1, -80, 0, 50), Position = UDim2.fromOffset(40, 404), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextWrapped = true, TextXAlignment = CENTRE }, carte)

local vue = 0 -- la dernière saison montrée
local bouton = UI.bouton("CONTINUER", UDim2.fromOffset(300, 56), UDim2.new(0.5, -150, 1, -84), carte, { plein = true, couleur = UI.ACCENT, taille = 22, clic = function()
	gui.Enabled = false
	GuiService.SelectedObject = nil
end })

local function maj()
	local fin = ProfilLocal.donnees.finSaison
	if not fin or fin.numero == vue or not Etat.pageOuverte or DuelLocal.enDuel() then
		return
	end
	vue = fin.numero
	local rang = Rangs.de(fin.meilleur)
	titre.Text = `SAISON {fin.numero} TERMINÉE`
	blason:montrer(fin.meilleur)
	rangNom.Text, rangNom.TextColor3 = rang.nom, rang.couleur:Lerp(UI.BLANC, 0.25)
	local coffre = Economie.coffre(fin.coffre)
	cadeau:texte(if fin.eclats > 0 then `+{fin.eclats} {Economie.SYMBOLE}` .. (if coffre then ` + {coffre.nom}` else "") else `Pas de cadeau : il fallait {Saisons.DUELS_MINI} duels`)
	-- les objets de saison gagnés : sous le cadeau, et la suite descend d'autant
	local noms: { string } = {}
	for _, id in fin.objets do
		local o = Economie.objet(id)
		if o then
			table.insert(noms, `{Economie.NOMS_TYPES[o.type]} {o.nom}`)
		end
	end
	gagnes.Text = if #noms > 0 then (if #noms > 1 then "Objets de saison gagnés\n" else "Objet de saison gagné\n") .. table.concat(noms, ", ") else ""
	local plus = if #noms > 0 then 52 else 0
	carte.Size = UDim2.fromOffset(560, 560 + plus)
	trait.Position, suite.Position = UDim2.fromOffset(40, 392 + plus), UDim2.fromOffset(40, 404 + plus)
	suite.Text = `Une nouvelle saison commence !\nTu repars avec {fin.apres} trophées (la moitié de {fin.avant}).`
	gui.Enabled = true
	Sons.jouer("partie_fin", { groupe = "Interface", volume = 0.7 })
	if UserInputService.GamepadEnabled then
		task.defer(function()
			GuiService.SelectedObject = bouton.objet
		end)
	end
end
ProfilLocal.surChangement(maj) -- (le menu redemande le profil à chaque ouverture)
maj()
