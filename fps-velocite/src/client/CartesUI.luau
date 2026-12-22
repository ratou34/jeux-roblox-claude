--!strict
-- 🗺️ LES TUILES DES CARTES : un petit dessin de chaque arène, utilisé dans le menu et pour le vote

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(script.Parent.UI)

local CartesUI = {}

export type Tuile = { cadre: Frame, marquer: (self: Tuile, active: boolean, texte: string) -> () }

local rgb = Color3.fromRGB
local milieu = Vector2.new(0.5, 0.5)

function CartesUI.liste(): { string }
	local t = ReplicatedStorage:GetAttribute("Cartes")
	return if typeof(t) == "string" and t ~= "" then string.split(t, ",") else {}
end

function CartesUI.nom(id: string): string
	return tostring(ReplicatedStorage:GetAttribute("CarteNom_" .. id) or id)
end

function CartesUI.couleur(id: string): Color3
	local c = ReplicatedStorage:GetAttribute("CarteCouleur_" .. id)
	return if typeof(c) == "Color3" then c else UI.CYAN
end

-- Les dessins sont faits de rectangles et de ronds, dans une image de 272 × 176
type Pinceau = {
	bloc: (x: number, y: number, l: number, h: number, c: Color3, rotation: number?, transparence: number?) -> Frame,
	rond: (x: number, y: number, d: number, c: Color3, transparence: number?) -> Frame,
}
local DESSINS: { [string]: { ciel: { Color3 }, dessiner: (Pinceau) -> () } } = {
	Neon = { ciel = { rgb(14, 8, 34), rgb(80, 16, 92) }, dessiner = function(p)
		for i, h in { 70, 96, 54, 112, 76, 60, 88 } do
			p.bloc(i * 39 - 34, 176 - h, 34, h, rgb(16, 14, 34))
			for k = 0, math.floor(h / 22) - 1 do
				p.bloc(i * 39 - 28, 176 - h + 9 + k * 22, 22, 4, if (i + k) % 2 == 0 then rgb(0, 225, 255) else rgb(255, 45, 170))
			end
		end
	end },
	Toits = { ciel = { rgb(24, 18, 62), rgb(255, 128, 92) }, dessiner = function(p)
		p.rond(196, 58, 62, rgb(255, 214, 150))
		for i, h in { 62, 84, 46, 70, 98, 58 } do
			local x = i * 46 - 44
			p.bloc(x, 176 - h, 40, h, rgb(38, 26, 58))
			p.bloc(x - 2, 176 - h, 44, 5, rgb(74, 48, 84))
			for k = 0, 5 do
				if (i * 3 + k * 5) % 4 ~= 0 then
					p.bloc(x + 7 + (k % 2) * 16, 176 - h + 14 + (k // 2) * 17, 8, 9, rgb(255, 208, 120))
				end
			end
		end
		p.bloc(108, 104, 3, 28, rgb(38, 26, 58))
	end },
	Forge = { ciel = { rgb(26, 12, 10), rgb(196, 62, 12) }, dessiner = function(p)
		for i, h in { 100, 58, 122, 74 } do
			local x = i * 66 - 58
			p.bloc(x, 176 - h, 26, h, rgb(30, 20, 20))
			p.bloc(x - 4, 176 - h, 34, 9, rgb(74, 46, 36))
			p.rond(x + 13, 176 - h - 14, 26, rgb(90, 60, 54), 0.45)
			p.rond(x + 28, 176 - h - 30, 34, rgb(90, 60, 54), 0.65)
		end
		p.bloc(0, 142, 272, 34, rgb(46, 26, 22))
		p.bloc(0, 152, 272, 12, rgb(255, 150, 30))
		p.bloc(0, 155, 272, 5, rgb(255, 232, 130))
	end },
	Orbite = { ciel = { rgb(4, 6, 18), rgb(24, 36, 84) }, dessiner = function(p)
		for k = 1, 26 do
			p.rond((k * 73) % 272, (k * 47) % 130, 2 + k % 3, rgb(255, 255, 255), 0.25)
		end
		p.rond(206, 160, 150, rgb(60, 130, 220))
		p.rond(196, 150, 120, rgb(110, 190, 240), 0.6)
		p.bloc(52, 84, 120, 16, rgb(208, 216, 232), -14)
		p.bloc(96, 62, 24, 58, rgb(150, 162, 186), -14)
		for _, x in { 44, 146 } do
			p.bloc(x, if x < 100 then 88 else 62, 26, 34, rgb(60, 90, 200), -14)
		end
	end },
	Temple = { ciel = { rgb(16, 54, 58), rgb(150, 206, 120) }, dessiner = function(p)
		p.rond(136, 56, 74, rgb(236, 250, 190), 0.35)
		for k = 0, 4 do
			local l = 196 - k * 36
			p.bloc(136 - l / 2, 152 - k * 21, l, 22, if k % 2 == 0 then rgb(92, 98, 80) else rgb(110, 116, 92))
		end
		p.bloc(122, 60, 28, 114, rgb(136, 140, 110))
		p.bloc(127, 48, 18, 16, rgb(40, 255, 190))
		for _, x in { 6, 34, 226, 252 } do
			p.bloc(x + 6, 110, 7, 66, rgb(60, 44, 32))
			p.rond(x + 9, 104, 46, rgb(34, 92, 48))
		end
	end },
}

function CartesUI.tuile(parent: Instance, id: string, taille: UDim2, ordre: number, clic: () -> ()): Tuile
	local accent = CartesUI.couleur(id)
	local c = UI.cadre({ Size = taille, LayoutOrder = ordre, BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, parent)
	UI.arrondi(c, 10)
	local trait = UI.contour(c, accent, 0.6)
	local dessin = DESSINS[id]
	UI.degrade(c, if dessin then dessin.ciel[1] else UI.FOND, if dessin then dessin.ciel[2] else accent)
	local toile = UI.boite({ Size = UDim2.fromOffset(272, 176), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = milieu }, c)
	if dessin then
		dessin.dessiner({
			bloc = function(x: number, y: number, l: number, h: number, couleur: Color3, rotation: number?, transparence: number?)
				return UI.cadre({ Size = UDim2.fromOffset(l, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = couleur, Rotation = rotation or 0, BackgroundTransparency = transparence or 0 }, toile)
			end,
			rond = function(x: number, y: number, d: number, couleur: Color3, transparence: number?)
				local f = UI.cadre({ Size = UDim2.fromOffset(d, d), Position = UDim2.fromOffset(x, y), AnchorPoint = milieu, BackgroundColor3 = couleur, BackgroundTransparency = transparence or 0 }, toile)
				UI.arrondi(f, 200)
				return f
			end,
		})
	end
	local bas = UI.cadre({ Size = UDim2.new(1, 0, 0, 62), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 2 }, c)
	UI.fondu(bas, 1, 0.1, 90)
	UI.texte({ Size = UDim2.new(1, -24, 0, 24), Position = UDim2.new(0, 14, 1, -36), Text = UI.majuscules(CartesUI.nom(id)), Font = UI.TITRE, TextSize = 14, ZIndex = 3 }, c)
	local etiquette = UI.texte({ Size = UDim2.fromOffset(104, 26), Position = UDim2.new(1, -112, 0, 8), TextSize = 13, TextColor3 = UI.FOND, BackgroundColor3 = accent, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 3 }, c)
	UI.arrondi(etiquette, 6)
	local active = false
	local function peindre(survol: boolean)
		trait.Transparency = if active or survol then 0 else 0.6
		trait.Thickness = if active then 3 else 1.5
	end
	UI.zone(c, clic, peindre)
	return {
		cadre = c,
		marquer = function(_: Tuile, oui: boolean, texte: string)
			active = oui
			etiquette.Text = texte
			etiquette.Visible = texte ~= ""
			etiquette.BackgroundColor3 = if oui then accent else UI.BLANC
			peindre(false)
		end,
	}
end

return CartesUI
