--!strict
-- 🏅 LE BLASON D'UN RANG : un losange à la couleur du rang. Il gagne une bordure et des étoiles en montant.

local Rangs = require(game:GetService("ReplicatedStorage").Shared.Rangs)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local RangUI = {}

export type Blason = { cadre: Frame, montrer: (self: Blason, trophees: number) -> () }

local MILIEU = Vector2.new(0.5, 0.5)
local CENTRE = UDim2.fromScale(0.5, 0.5)
-- l'icône au centre, du premier au dernier rang
local ICONES = { "medaille", "medaille", "record", "record", "victoire", "victoire", "eclair" }

function RangUI.blason(parent: Instance, taille: number, proprietes: UI.Proprietes?): Blason
	local p = table.clone(proprietes or {} :: UI.Proprietes)
	p.Size = UDim2.fromOffset(taille, taille)
	local cadre = UI.boite(p, parent)
	local z: number = p.ZIndex or 1
	local cote = taille * 0.72
	local dehors = UI.cadre({ Size = UDim2.fromOffset(cote, cote), Position = CENTRE, AnchorPoint = MILIEU, Rotation = 45, ZIndex = z }, cadre)
	UI.arrondi(dehors, math.max(2, taille // 12))
	local bord = math.max(2, taille * 0.05)
	local dedans = UI.cadre({ Size = UDim2.new(1, -bord * 2, 1, -bord * 2), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.FOND, ZIndex = z }, dehors)
	UI.arrondi(dedans, math.max(2, taille // 14))
	local coeur = UI.cadre({ Size = UDim2.new(1, -bord * 2.6, 1, -bord * 2.6), Position = CENTRE, AnchorPoint = MILIEU, ZIndex = z }, dedans)
	UI.arrondi(coeur, math.max(1, taille // 18))
	local signe = UI.boite({ Size = UDim2.fromScale(1, 1), ZIndex = z + 1 }, cadre)
	local montre = 0
	return {
		cadre = cadre,
		montrer = function(_: Blason, trophees: number)
			local rang, i = Rangs.de(trophees)
			if i == montre then
				return
			end
			montre = i
			dehors.BackgroundColor3 = rang.couleur
			coeur.BackgroundColor3 = rang.couleur:Lerp(UI.FOND, 0.45)
			UI.vider(signe)
			Icones.creer(signe, ICONES[i], taille * 0.4, UI.BLANC, { Position = CENTRE, AnchorPoint = MILIEU, ZIndex = z + 1 })
		end,
	}
end

return RangUI
