--!strict
-- ➕ LE VISEUR : plusieurs formes et couleurs, choisies dans les réglages

local UI = require(script.Parent.UI)

local Viseur = {}

Viseur.STYLES = { "CroixPoint", "Croix", "Point", "Cercle", "Chevron" }
Viseur.NOMS = { CroixPoint = "Croix + point", Croix = "Croix", Point = "Point", Cercle = "Cercle", Chevron = "Chevron" } :: { [string]: string }
Viseur.COULEURS = { "Blanc", "Cyan", "Vert", "Jaune", "Rouge", "Rose" }
Viseur.VALEURS = {
	Blanc = UI.BLANC, Cyan = Color3.fromRGB(0, 225, 255), Vert = Color3.fromRGB(80, 255, 120), Jaune = Color3.fromRGB(255, 214, 64), Rouge = Color3.fromRGB(255, 60, 60), Rose = Color3.fromRGB(255, 90, 200),
} :: { [string]: Color3 }

Viseur.ECHELLE = 1.6 -- taille de base (réglable dans le menu)

export type Viseur = {
	cadre: Frame,
	-- écart entre les branches (elles s'écartent quand on tire ou qu'on court)
	maj: (self: Viseur, ecart: number) -> (),
	style: (self: Viseur, forme: string, couleur: string, taille: number?) -> (),
}

function Viseur.creer(parent: Instance): Viseur
	local milieu = Vector2.new(0.5, 0.5)
	local noir = Color3.new(0, 0, 0)
	local cadre = UI.boite({ Name = "Viseur", Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5) }, parent)
	local point = UI.cadre({ Size = UDim2.fromOffset(4, 4), AnchorPoint = milieu }, cadre)
	UI.arrondi(point, 20)
	UI.contour(point, noir, 0.55, 1)
	local branches: { Frame } = {}
	for i = 1, 4 do
		local b = UI.cadre({ AnchorPoint = milieu, Size = if i <= 2 then UDim2.fromOffset(2, 9) else UDim2.fromOffset(9, 2) }, cadre)
		UI.contour(b, noir, 0.55, 1)
		branches[i] = b
	end
	local cercle = UI.boite({ AnchorPoint = milieu, Size = UDim2.fromOffset(30, 30) }, cadre)
	UI.arrondi(cercle, 200)
	local trait = UI.contour(cercle, UI.BLANC, 0.1, 2)
	local ailes: { Frame } = {}
	for i = 1, 2 do
		local b = UI.cadre({ AnchorPoint = milieu, Size = UDim2.fromOffset(12, 2.5), Rotation = if i == 1 then -48 else 48 }, cadre)
		UI.contour(b, noir, 0.55, 1)
		ailes[i] = b
	end
	local formeActuelle = ""
	local e = Viseur.ECHELLE
	local DIRECTIONS = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }
	return {
		cadre = cadre,
		maj = function(_: Viseur, ecart: number)
			for i, b in branches do
				local d = DIRECTIONS[i] * (ecart + 4.5 * e)
				b.Position = UDim2.fromOffset(d.X, d.Y)
			end
			local d = (ecart + 5 * e) * 2
			cercle.Size = UDim2.fromOffset(d, d)
			for i, b in ailes do
				b.Position = UDim2.fromOffset((if i == 1 then -4 else 4) * e, 5 * e + ecart * 0.35)
			end
		end,
		style = function(_: Viseur, forme: string, couleur: string, taille: number?)
			local c = Viseur.VALEURS[couleur] or UI.BLANC
			e = Viseur.ECHELLE * (taille or 1)
			local epais = math.max(2, math.round(2 * e))
			point.Size = UDim2.fromOffset(3.6 * e, 3.6 * e)
			for i, b in branches do
				b.Size = if i <= 2 then UDim2.fromOffset(epais, 9 * e) else UDim2.fromOffset(9 * e, epais)
			end
			for _, b in ailes do
				b.Size = UDim2.fromOffset(12 * e, 2.4 * e)
			end
			trait.Thickness = epais
			if forme ~= formeActuelle then
				formeActuelle = forme
				point.Visible = forme ~= "Croix"
				cercle.Visible = forme == "Cercle"
				for _, b in branches do
					b.Visible = forme == "CroixPoint" or forme == "Croix"
				end
				for _, b in ailes do
					b.Visible = forme == "Chevron"
				end
			end
			point.BackgroundColor3 = c
			trait.Color = c
			for _, b in branches do
				b.BackgroundColor3 = c
			end
			for _, b in ailes do
				b.BackgroundColor3 = c
			end
		end,
	}
end

return Viseur
