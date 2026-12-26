--!strict
-- 🔔 LES BONNES NOUVELLES du menu et des duels : niveau, défi réussi, titre…
-- Un bandeau descend en haut de l'écran, une nouvelle après l'autre. Dans la grande arène, c'est le HUD qui les dit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Etat = require(script.Parent.Etat)
local Icones = require(script.Parent.Icones)
local Sons = require(ReplicatedStorage.Shared.Sons)
local UI = require(script.Parent.UI)

local Nouveautes = {}

type Nouvelle = { icone: string, titre: string, texte: string, couleur: Color3 }
local file: { Nouvelle } = {}
local occupe = false

local DUREE = 2.8
local CACHE = UDim2.new(0.5, 0, 0, -90)

local _, racine = UI.ecran("NouveautesHookshot", 30)
local cadre = UI.cadre({ Size = UDim2.fromOffset(520, 72), Position = CACHE, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.PANNEAU, Visible = false }, racine)
UI.arrondi(cadre)
UI.suivreEtroit(function(etroit: boolean)
	cadre.Size = UDim2.fromOffset(if etroit then 470 else 520, 72)
end)
local bord = UI.cadre({ Size = UDim2.new(0, 5, 1, 0) }, cadre)
local place = UI.boite({ Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(20, 14) }, cadre)
local titre = UI.texte({ Size = UDim2.new(1, -96, 0, 30), Position = UDim2.fromOffset(80, 8), TextSize = 24 }, cadre)
local texte = UI.texte({ Size = UDim2.new(1, -96, 0, 24), Position = UDim2.fromOffset(80, 39), Font = UI.TEXTE, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd }, cadre)

local function derouler()
	occupe = true
	while #file > 0 do
		while Etat.ralenti or (Etat.duel and not Etat.resultatOuvert) do
			task.wait(0.1) -- en duel, on ne dérange pas : tout est dit sur l'écran de fin
		end
		local n = table.remove(file, 1) :: Nouvelle
		bord.BackgroundColor3, titre.Text, titre.TextColor3, texte.Text = n.couleur, n.titre, n.couleur, n.texte
		UI.vider(place)
		Icones.creer(place, n.icone, 44, n.couleur)
		-- (écran de fin : au-dessus du score, le vainqueur est au milieu ; sur un petit écran, entre le titre et le score)
		local place_ = if not Etat.resultatOuvert then UDim2.new(0.5, 0, 0, 12) elseif UI.telephone() or UI.etroit() then UDim2.new(0.5, 90, 0, 12) else UDim2.new(1, -340, 0, 12)
		local cachee = place_ - UDim2.fromOffset(0, 102)
		cadre.Position = cachee
		cadre.Visible = true
		Sons.jouer("serie", { groupe = "Interface", volume = 0.7 })
		UI.anim(cadre, 0.3, { Position = place_ }, Enum.EasingStyle.Back)
		task.wait(DUREE)
		UI.anim(cadre, 0.2, { Position = cachee })
		task.wait(0.25)
		cadre.Visible = false
	end
	occupe = false
end

function Nouveautes.dire(icone: string, titre_: string, texte_: string, couleur: Color3)
	table.insert(file, { icone = icone, titre = titre_, texte = texte_, couleur = couleur })
	if not occupe then
		task.spawn(derouler)
	end
end

return Nouveautes
