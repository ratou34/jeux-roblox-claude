--!strict
-- 🔣 LES ICÔNES DU JEU
-- Toutes dessinées ici, au trait, sur une grille de 24 × 24 : même épaisseur, mêmes bouts arrondis partout.
-- Elles sont faites de cadres : aucune image à importer, nettes à toutes les tailles.
--   Icones.creer(parent, "coffres", 28, UI.BLANC, { Position = … })
--   Icones.eclat(parent, 18)   la pièce (les Éclats)

local Icones = {}

type Traits = { { number } }
-- Une icône : des lignes brisées (x, y, x, y…), des arcs { x, y, rayon, début, fin } (degrés, 90 = vers le bas),
-- des disques { x, y, rayon } et des rectangles pleins { x, y, largeur, hauteur, rotation, arrondi }
type Dessin = { l: Traits?, a: Traits?, d: Traits?, r: Traits?, large: number?, e: number? }

local DESSINS: { [string]: Dessin } = {
	-- menu
	jouer = { l = { { 8, 4.5, 19, 12, 8, 19.5, 8, 4.5 } } },
	arsenal = { a = { { 12, 12, 6.5, 0, 360 } }, l = { { 12, 2.5, 12, 7 }, { 12, 17, 12, 21.5 }, { 2.5, 12, 7, 12 }, { 17, 12, 21.5, 12 } }, d = { { 12, 12, 1.3 } } },
	boutique = { l = { { 4.5, 8.5, 19.5, 8.5, 18.3, 20.5, 5.7, 20.5, 4.5, 8.5 } }, a = { { 12, 8.5, 4, 180, 360 } } },
	coffres = { l = { { 3.5, 11, 20.5, 11, 20.5, 19.5, 3.5, 19.5, 3.5, 11 }, { 3.5, 11, 5.5, 5, 18.5, 5, 20.5, 11 } }, r = { { 10.2, 9.3, 3.6, 5, 0, 0.3 } } },
	profil = { a = { { 12, 7.5, 4, 0, 360 }, { 12, 20.5, 7.5, 180, 360 } } },
	reglages = { l = { { 3.5, 6, 20.5, 6 }, { 3.5, 12, 20.5, 12 }, { 3.5, 18, 20.5, 18 } }, d = { { 8.5, 6, 2.7 }, { 15.5, 12, 2.7 }, { 7, 18, 2.7 } } },
	menu = { l = { { 4, 6.5, 20, 6.5 }, { 4, 12, 20, 12 }, { 4, 17.5, 20, 17.5 } } },
	scores = { r = { { 3.5, 13, 4.6, 7.5, 0, 0.15 }, { 9.7, 4, 4.6, 16.5, 0, 0.15 }, { 15.9, 9, 4.6, 11.5, 0, 0.15 } } },
	oeil = { a = { { 12, 17.2, 10.4, 210, 330 }, { 12, 6.8, 10.4, 30, 150 } }, d = { { 12, 12, 2.9 } } },
	coche = { l = { { 4.5, 12.5, 10, 18, 19.5, 6.5 } }, e = 2.6 },
	cadeau = { l = { { 4.5, 11.5, 4.5, 20.5, 19.5, 20.5, 19.5, 11.5 }, { 3, 7.5, 21, 7.5, 21, 11.5, 3, 11.5, 3, 7.5 }, { 12, 7.5, 12, 20.5 } }, a = { { 9.2, 5.2, 2.4, 60, 330 }, { 14.8, 5.2, 2.4, 210, 480 } } },
	-- mouvement
	dash = { l = { { 4.5, 5, 11.5, 12, 4.5, 19 }, { 12, 5, 19, 12, 12, 19 } }, e = 2.5 },
	grappin = { l = { { 12, 7.5, 12, 20 }, { 4, 13.5, 4.2, 9.8, 7.4, 11.4 }, { 20, 13.5, 19.8, 9.8, 16.6, 11.4 } }, a = { { 12, 4.8, 2.5, 0, 360 }, { 12, 12, 8, 10, 170 } } },
	trainee = { l = { { 3, 8, 14, 8 }, { 2.5, 12, 18.5, 12 }, { 5.5, 16, 12, 16 } }, a = { { 14, 5.4, 2.6, 90, -140 }, { 18.5, 14.6, 2.6, -90, 140 }, { 12, 18.3, 2.3, -90, 140 } } },
	air = { l = { { 5.5, 11, 12, 4.5, 18.5, 11 }, { 5.5, 18.5, 12, 12, 18.5, 18.5 } }, e = 2.5 },
	glisse = { l = { { 5.5, 5.5, 12, 12, 18.5, 5.5 }, { 5.5, 13, 12, 19.5, 18.5, 13 } }, e = 2.5 },
	mur = { l = { { 19.5, 3, 19.5, 21 }, { 4.5, 20, 15.5, 13, 5.5, 5 }, { 4.8, 10.3, 5.2, 4.8, 10.7, 4.4 } } },
	enchainement = { a = { { 7.3, 12, 4.3, 45, 315 }, { 16.7, 12, 4.3, -135, 135 } }, l = { { 10.3, 15, 13.7, 9 }, { 10.3, 9, 13.7, 15 } } },
	parcours = { l = { { 5.5, 3, 5.5, 21 }, { 5.5, 4, 19, 4, 15.5, 8.2, 19, 12.5, 5.5, 12.5 } } },
	trampoline = { l = { { 4, 19.5, 20, 19.5 }, { 6, 19.5, 6, 16.5 }, { 18, 19.5, 18, 16.5 }, { 12, 14, 12, 4 }, { 7.5, 8.2, 12, 3.7, 16.5, 8.2 } } },
	-- combat
	vie = { r = { { 9, 3.5, 6, 17, 0, 0.2 }, { 3.5, 9, 17, 6, 0, 0.2 } } },
	elim = { a = { { 12, 10, 7.2, 152, 388 } }, l = { { 5.7, 13.4, 8, 16, 8, 20.5, 16, 20.5, 16, 16, 18.3, 13.4 }, { 12, 17.6, 12, 20.5 } }, d = { { 9.1, 10.4, 1.8 }, { 14.9, 10.4, 1.8 } } },
	tete = { a = { { 12, 12, 8.2, 0, 360 } }, d = { { 12, 12, 3.6 } } },
	ratio = { l = { { 3.5, 18.5, 9, 12, 13.5, 15.5, 20, 6 }, { 14.6, 5.6, 20.3, 5.4, 20.5, 11 } } },
	serie = { l = { { 12.5, 2.8, 17, 9, 18.8, 14.5, 16.4, 19.2, 12, 21, 7.6, 19.2, 5.2, 14.5, 7, 10, 9.6, 12.4, 12.5, 2.8 } } },
	record = { l = { { 12, 3, 14.7, 8.8, 21, 9.6, 16.4, 14, 17.6, 20.4, 12, 17.3, 6.4, 20.4, 7.6, 14, 3, 9.6, 9.3, 8.8, 12, 3 } } },
	recharge = { a = { { 12, 12.5, 7.4, -50, 230 } }, l = { { 12.6, 2.8, 17.2, 6.6, 12.4, 10.2 } } },
	tir = { a = { { 12, 12, 8, 20, 70 }, { 12, 12, 8, 110, 160 }, { 12, 12, 8, 200, 250 }, { 12, 12, 8, 290, 340 } }, d = { { 12, 12, 3 } } },
	eclair = { l = { { 13.2, 2.8, 5.5, 13.4, 11.4, 13.4, 10.6, 21.2, 18.5, 10.2, 12.6, 10.2, 13.2, 2.8 } } },
	robot = { l = { { 5, 8, 19, 8, 19, 19.5, 5, 19.5, 5, 8 }, { 12, 8, 12, 4.8 }, { 9.5, 16.3, 14.5, 16.3 }, { 2.4, 12, 2.4, 15.5 }, { 21.6, 12, 21.6, 15.5 } }, d = { { 12, 3.8, 1.5 }, { 9, 12.3, 1.5 }, { 15, 12.3, 1.5 } } },
	aucun = { a = { { 12, 12, 8.6, 0, 360 } }, l = { { 6, 6, 18, 18 } } },
	-- parties
	victoire = { a = { { 12, 9, 5, 0, 180 }, { 6.6, 7, 2.9, 80, 280 }, { 17.4, 7, 2.9, -100, 100 } }, l = { { 7, 9, 7, 3.8, 17, 3.8, 17, 9 }, { 12, 14, 12, 19.5 }, { 7.8, 20.3, 16.2, 20.3 } } },
	medaille = { a = { { 12, 15, 6, 0, 360 } }, l = { { 8.6, 9.5, 5.6, 2.8 }, { 15.4, 9.5, 18.4, 2.8 }, { 10.4, 6.6, 12, 3 }, { 13.6, 6.6, 12, 3 } }, d = { { 12, 15, 2.6 } } },
	parties = { l = { { 3, 15.8, 4.6, 8.2, 7, 6.5, 17, 6.5, 19.4, 8.2, 21, 15.8, 19.2, 17.8, 16.6, 17, 15, 14.6, 9, 14.6, 7.4, 17, 4.8, 17.8, 3, 15.8 }, { 7.2, 10.5, 10.4, 10.5 }, { 8.8, 8.9, 8.8, 12.1 } }, d = { { 15.6, 10.5, 1.3 } } },
	temps = { a = { { 12, 12, 8.6, 0, 360 } }, l = { { 12, 7, 12, 12, 15.4, 14.4 } } },
	-- les armes, de profil (grille de 52 × 24)
	Pulsar = { large = 52, r = {
		{ 14, 8.6, 21, 5.6, 0, 0.15 }, { 2, 10, 13, 2.6, 0, 0.3 }, { 34, 9.6, 14, 4.4, 0, 0.2 }, { 42.5, 9.8, 5.6, 7, 0, 0.15 }, { 24.4, 13, 5, 8.4, 12, 0.15 }, { 32.8, 13, 3.8, 7, -14, 0.2 }, { 18, 4.6, 11, 2.6, 0, 0.3 }, { 21, 6, 2, 3.4, 0, 0 },
	} },
	Eventail = { large = 52, r = {
		{ 2, 7.6, 30, 3.4, 0, 0.3 }, { 5, 11.8, 21, 3, 0, 0.4 }, { 25, 7.6, 13, 7, 0, 0.15 }, { 11, 10.8, 10.5, 5.2, 0, 0.25 }, { 36, 10.6, 13, 5, 14, 0.2 }, { 32.6, 13, 3.8, 6.4, -16, 0.2 },
	} },
	Comete = { large = 52, r = {
		{ 7, 7, 37, 7.4, 0, 0.15 }, { 2, 5.4, 6.6, 10.6, 0, 0.2 }, { 43, 6, 6, 9.4, 0, 0.2 }, { 22, 13, 4, 7.6, -10, 0.2 }, { 32, 13, 4, 7.6, -10, 0.2 }, { 17.5, 2.6, 8, 3.2, 0, 0.25 }, { 20.5, 5, 2, 3, 0, 0 },
	} },
	Aiguille = { large = 52, r = {
		{ 1, 10.4, 23, 1.9, 0, 0.4 }, { 1, 9.6, 3.6, 3.5, 0, 0.2 }, { 22, 9, 15, 4.8, 0, 0.15 }, { 36, 9.8, 13, 4.2, 0, 0.2 }, { 44, 10, 5.4, 6.6, 0, 0.2 }, { 19, 4, 15, 3.2, 0, 0.4 }, { 24, 6.6, 1.8, 3, 0, 0 }, { 30, 6.6, 1.8, 3, 0, 0 }, { 26, 13, 4, 5.4, 6, 0.15 }, { 33.4, 13, 3.6, 6.4, -15, 0.2 },
	} },
}

export type Icone = { cadre: Frame, couleur: (self: Icone, c: Color3) -> (), transparence: (self: Icone, t: number) -> () }

local EPAISSEUR = 2
local SEGMENT = 20 -- degrés par morceau d'arc

function Icones.existe(nom: string): boolean
	return DESSINS[nom] ~= nil
end

-- `taille` : la hauteur en pixels ; la largeur suit (les armes sont plus longues que hautes)
function Icones.creer(parent: Instance, nom: string, taille: number, couleur: Color3, proprietes: { [string]: any }?): Icone
	local dessin: Dessin = DESSINS[nom] or DESSINS.arsenal
	local large = dessin.large or 24
	local e = dessin.e or EPAISSEUR
	local boite = Instance.new("Frame")
	boite.Name = "Icone"
	boite.BackgroundTransparency = 1
	boite.BorderSizePixel = 0
	boite.Size = UDim2.fromOffset(taille * large / 24, taille)
	for cle, v in proprietes or {} :: { [string]: any } do
		(boite :: any)[cle] = v
	end
	local morceaux: { Frame } = {}
	-- tout est en proportions : l'icône grandit avec sa boîte
	local function plein(x: number, y: number, l: number, h: number, tour: number, arrondi: number)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x / large, y / 24)
		f.Size = UDim2.fromScale(l / large, h / 24)
		f.Rotation = tour
		f.BackgroundColor3 = couleur
		f.BorderSizePixel = 0
		f.ZIndex = boite.ZIndex
		if arrondi > 0 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(arrondi, 0)
			c.Parent = f
		end
		f.Parent = boite
		table.insert(morceaux, f)
	end
	local function trait(x1: number, y1: number, x2: number, y2: number)
		local dx, dy = x2 - x1, y2 - y1
		plein((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + e, e, math.deg(math.atan2(dy, dx)), 0.5)
	end
	for _, l in dessin.l or {} :: Traits do
		for i = 1, #l - 3, 2 do
			trait(l[i], l[i + 1], l[i + 2], l[i + 3])
		end
	end
	for _, a in dessin.a or {} :: Traits do
		local n = math.max(2, math.ceil(math.abs(a[5] - a[4]) / SEGMENT))
		local function point(k: number): (number, number)
			local ang = math.rad(a[4] + (a[5] - a[4]) * k / n)
			return a[1] + math.cos(ang) * a[3], a[2] + math.sin(ang) * a[3]
		end
		-- des morceaux à bouts droits, juste assez longs pour se toucher à l'extérieur du virage
		local pas = math.rad(math.abs(a[5] - a[4]) / n)
		local longueur = 2 * (a[3] + e / 2) * math.sin(pas / 2) + e * 0.4
		for k = 1, n do
			local ang = a[4] + (a[5] - a[4]) * (k - 0.5) / n
			local r = a[3] * math.cos(pas / 2)
			plein(a[1] + math.cos(math.rad(ang)) * r, a[2] + math.sin(math.rad(ang)) * r, longueur, e, ang + 90, 0.35)
		end
		if math.abs(a[5] - a[4]) < 360 then -- les deux bouts sont ronds
			for _, k in { 0, n } do
				local x, y = point(k)
				plein(x, y, e, e, 0, 0.5)
			end
		end
	end
	for _, d in dessin.d or {} :: Traits do
		plein(d[1], d[2], d[3] * 2, d[3] * 2, 0, 0.5)
	end
	for _, r in dessin.r or {} :: Traits do
		plein(r[1] + r[3] / 2, r[2] + r[4] / 2, r[3], r[4], r[5], r[6])
	end
	boite.Parent = parent
	return {
		cadre = boite,
		couleur = function(_: Icone, c: Color3)
			for _, f in morceaux do
				f.BackgroundColor3 = c
			end
		end,
		transparence = function(_: Icone, t: number)
			for _, f in morceaux do
				f.BackgroundTransparency = t
			end
		end,
	}
end

-- La même, au milieu d'un carré de ce côté (les armes, plus longues, y sont réduites pour tenir)
function Icones.carre(parent: Instance, nom: string, cote: number, couleur: Color3, position: UDim2?, ancre: Vector2?): Icone
	local large = (DESSINS[nom] or DESSINS.arsenal).large or 24
	local boite = Instance.new("Frame")
	boite.Name = "CarreIcone"
	boite.BackgroundTransparency = 1
	boite.BorderSizePixel = 0
	boite.Size = UDim2.fromOffset(cote, cote)
	boite.Position = position or UDim2.new()
	boite.AnchorPoint = ancre or Vector2.zero
	boite.Parent = parent
	return Icones.creer(boite, nom, cote * 24 / large, couleur, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
end

--------------------------------------------------------------------------------
-- La monnaie : une pièce d'or avec un éclat taillé gravé dessus.
-- (Rien n'est tourné : Roblox ne coupe pas les cadres tournés au bord des listes qui défilent.)
--------------------------------------------------------------------------------

local rgb = Color3.fromRGB

function Icones.eclat(parent: Instance, taille: number, proprietes: { [string]: any }?): Frame
	local b = Instance.new("Frame")
	b.Name = "Eclat"
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.Size = UDim2.fromOffset(taille, taille)
	for cle, v in proprietes or {} :: { [string]: any } do
		(b :: any)[cle] = v
	end
	local function disque(part: number, haut: Color3, bas: Color3)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(part, part)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.ZIndex = b.ZIndex
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(haut, bas)
		g.Rotation = 60
		g.Parent = f
		f.Parent = b
	end
	disque(1, rgb(255, 226, 140), rgb(190, 126, 34))
	disque(0.78, rgb(196, 134, 40), rgb(244, 192, 88))
	local t = Instance.new("TextLabel")
	t.Name = "Gravure"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "◆"
	t.TextSize = taille * 0.62
	t.TextColor3 = rgb(255, 244, 204)
	t.ZIndex = b.ZIndex
	t.Parent = b
	b.Parent = parent
	return b
end

return Icones
