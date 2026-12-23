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

-- Un rang de plus : le blason bondit, des losanges s'ouvrent autour et des éclats partent de tous les côtés
function RangUI.feter(blason: Blason, couleur: Color3)
	local cadre = blason.cadre
	local taille = cadre.Size.X.Offset
	if cadre.AnchorPoint ~= MILIEU then -- grossir depuis son centre, pas depuis son coin
		local a = cadre.AnchorPoint
		cadre.Position += UDim2.fromOffset((0.5 - a.X) * taille, (0.5 - a.Y) * taille)
		cadre.AnchorPoint = MILIEU
	end
	local z = cadre.ZIndex + 2
	local clair = couleur:Lerp(UI.BLANC, 0.35)
	local fete = UI.boite({ Size = UDim2.fromScale(1, 1), ZIndex = z }, cadre)
	local echelle = UI.creer("UIScale", { Scale = 1.5 }, cadre)
	UI.anim(echelle, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	for i = 1, 3 do
		local l = UI.cadre({ Size = UDim2.fromOffset(taille * 0.5, taille * 0.5), Position = CENTRE, AnchorPoint = MILIEU, Rotation = 45, BackgroundTransparency = 1, ZIndex = z }, fete)
		local trait = UI.contour(l, clair, 0, 6)
		local duree = 0.5 + i * 0.16
		UI.anim(l, duree, { Size = UDim2.fromOffset(taille * (0.9 + i * 0.45), taille * (0.9 + i * 0.45)) }, Enum.EasingStyle.Quint)
		UI.anim(trait, duree, { Transparency = 1, Thickness = 0 }, Enum.EasingStyle.Quad)
	end
	for i = 1, 14 do
		local a = i * 2 * math.pi / 14 + math.random() * 0.3
		local loin, cote = taille * (0.75 + math.random() * 0.6), taille * (0.05 + math.random() * 0.05)
		local e = UI.cadre({ Size = UDim2.fromOffset(cote, cote), Position = CENTRE, AnchorPoint = MILIEU, Rotation = 45, BackgroundColor3 = if i % 3 == 0 then UI.BLANC else clair, ZIndex = z }, fete)
		UI.anim(e, 0.7 + math.random() * 0.4, { Position = UDim2.new(0.5, math.cos(a) * loin, 0.5, math.sin(a) * loin), Rotation = 225, BackgroundTransparency = 1 }, Enum.EasingStyle.Quint)
	end
	task.delay(1.3, function()
		fete:Destroy()
		echelle:Destroy()
	end)
end

return RangUI
