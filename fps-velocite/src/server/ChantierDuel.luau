--!strict
-- 🚧 CONSTRUIRE UNE ARÈNE DE DUEL
-- Chaque duel a sa propre copie, posée loin de la grande arène. Les plans sont dans CartesDuel/ :
-- on dessine une moitié, l'autre est la même tournée d'un demi-tour (personne n'est avantagé).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Decors3D = require(ReplicatedStorage.Shared.Decors3D)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Kit = require(script.Parent.Cartes.Kit)
local CartesDuel = script.Parent.CartesDuel

local Chantier = {}

local V = Vector3.new

export type Plan = {
	demi: Vector2, -- demi-largeur (X) et demi-longueur (Z) de la zone de jeu
	haut: number, -- hauteur du plafond invisible
	vide: number, -- plus bas que ça, on est ramené au départ
	departs: { Vector3 }, -- côté +Z ; l'autre côté s'en déduit
	construire: (k: Kit.Kit) -> (),
}
export type Arene = {
	dossier: Folder,
	centre: Vector3,
	demi: Vector2,
	haut: number,
	vide: number,
	departs: { { CFrame } }, -- pour chaque côté
	soins: { Model },
}

--------------------------------------------------------------------------------
-- Les outils des plans
--------------------------------------------------------------------------------

local function copier(o: Kit.Options?): Kit.Options
	return if o then { A = o.A, B = o.B, C = o.C, V = o.V, ombre = o.ombre } else {}
end

-- Construit f() deux fois : d'un côté, et de l'autre après un demi-tour
function Chantier.symetrique(k: Kit.Kit, f: (cote: number) -> ())
	f(1)
	k:dans(CFrame.Angles(0, math.pi, 0), function()
		f(2)
	end)
end

-- Certains modèles sont creusés : leur corps est bien plus fin que ce qui dépasse (socle, gravures, chapiteau).
-- Ici, la part que ce corps occupe vraiment, en largeur et en épaisseur (mesurée sur les modèles). Sans ça, les
-- balles s'arrêteraient dans le vide à côté d'une colonne.
local PLEIN: { [string]: { number } } = {
	ForgeOrgue = { 0.8, 0.8 },
	GlacierBlocA = { 0.67, 0.67 },
	GlacierLame = { 1, 0.55 },
	GlacierSeracA = { 0.62, 0.62 },
	NeonPilier = { 0.84, 0.84 },
	OrbiteColonne = { 0.74, 0.74 },
	TempleBloc = { 0.8, 0.8 },
	TempleColonne = { 0.61, 0.61 },
	TempleMur = { 1, 0.58 },
	TempleObelisque = { 0.78, 0.78 },
	TempleRuine = { 0.6, 0.6 },
	ToitsCiterne = { 0.75, 0.75 },
}

-- Les modèles à la silhouette trop découpée pour une seule boîte. Chaque ligne : le centre puis la taille d'un
-- morceau (x, y, z), en parts de la boîte complète (0 à 1, y depuis le bas), relevés sur des coupes du modèle.
local FORMES: { [string]: { { number } } } = {
	ForgeEnclume = {
		-- (la pointe reste traversable : sans elle, le bloc est le même vu des deux côtés)
		{ 0.37, 0.09, 0.5, 0.46, 0.18, 0.84 },
		{ 0.37, 0.36, 0.5, 0.36, 0.38, 0.64 },
		{ 0.37, 0.7, 0.5, 0.72, 0.3, 0.84 },
	},
	TempleSerpent = {
		{ 0.5, 0.36, 0.42, 0.32, 0.72, 0.7 },
		{ 0.5, 0.25, 0.06, 0.92, 0.5, 0.12 },
	},
	ToitsVoiture = {
		{ 0.5, 0.25, 0.5, 0.88, 0.5, 1 },
		{ 0.5, 0.66, 0.58, 0.74, 0.34, 0.56 },
	},
	NeonVoiture = {
		{ 0.5, 0.27, 0.5, 0.88, 0.54, 1 },
		{ 0.5, 0.76, 0.56, 0.7, 0.45, 0.48 },
	},
}

-- Une boîte solide habillée d'un modèle 3D, étiré pour la remplir.
-- `cf` : le centre du dessous.
function Chantier.boite(k: Kit.Kit, modele: string, cf: CFrame, taille: Vector3, style: Kit.Style, options: Kit.Options?)
	local m = Decors3D[modele]
	-- modèle creusé : on coupe la poire en deux, la boîte un peu plus fine et le modèle un peu plus gros
	local plein = PLEIN[modele]
	local px, pz = if plein then math.sqrt(plein[1]) else 1, if plein then math.sqrt(plein[2]) else 1
	local ech = V(taille.X / px / m.taille.X, taille.Y / m.taille.Y, taille.Z / pz / m.taille.Z)
	local solide = V(taille.X * px, taille.Y, taille.Z * pz)
	local o: Kit.Options = copier(options)
	o.ech = ech
	k:habiller(modele, cf * CFrame.new(-m.centre.X * ech.X, taille.Y / 2 - m.centre.Y * ech.Y, -m.centre.Z * ech.Z), o, function()
		local formes = FORMES[modele]
		if formes then
			for _, f in formes do
				k:bloc(V(taille.X * f[4], taille.Y * f[5], taille.Z * f[6]), cf * CFrame.new(taille.X * (f[1] - 0.5), taille.Y * f[2], taille.Z * (f[3] - 0.5)), style)
			end
			return
		end
		k:bloc(solide, cf * CFrame.new(0, taille.Y / 2, 0), style)
	end)
end

-- Pareil, sans collision (`taille` nil : la taille d'origine)
function Chantier.orner(k: Kit.Kit, modele: string, cf: CFrame, ech: Vector3?, options: Kit.Options?): boolean
	local o: Kit.Options = copier(options)
	o.ech = ech
	return k:modele(modele, cf, o)
end

-- Une rampe qui monte vers +Z (`cf` : centre du dessous)
function Chantier.rampe(k: Kit.Kit, modele: string, cf: CFrame, taille: Vector3, style: Kit.Style, options: Kit.Options?)
	local o: Kit.Options = copier(options)
	o.ech = V(taille.X / 16, taille.Y / 8, taille.Z / 32)
	local centre = cf * CFrame.new(0, taille.Y / 2, 0)
	k:habiller(modele, centre, o, function()
		k:coin(taille, centre, style)
	end)
	-- les flancs de la rampe néon sont tout lisses : trois chevrons lumineux de chaque côté, qui montrent par où ça monte
	if modele == "NeonRampe" and o.B then
		local neon = Kit.style(o.B.R * 255, o.B.G * 255, o.B.B * 255, Enum.Material.Neon)
		local pente = math.atan2(taille.Y, taille.Z)
		k:decor(function()
			for _, cote in { -1, 1 } do
				for _, f in { 0.44, 0.67, 0.9 } do
					local long = 0.34 * f * taille.Y
					local pointe = cf * CFrame.new(cote * (taille.X / 2 + 0.12), 0.62 * f * taille.Y, (f - 0.5) * taille.Z) * CFrame.Angles(-pente, 0, 0)
					for _, sens in { -1, 1 } do
						k:bloc(V(0.16, 0.42, long), pointe * CFrame.Angles(sens * math.pi / 4, 0, 0) * CFrame.new(0, 0, 0.21 - long / 2), neon)
					end
				end
			end
		end)
	end
end

-- Un trampoline qui fait atterrir pile sur `cible`, en passant bien au-dessus (`marge`, en studs)
function Chantier.rebond(k: Kit.Kit, depart: Vector3, cible: Vector3, marge: number?)
	local m = marge or 11
	local plat = V(cible.X - depart.X, 0, cible.Z - depart.Z)
	local g = k.gravite
	local saut = math.sqrt(2 * g * (math.max(0, cible.Y - depart.Y) + m))
	local vol = (saut + math.sqrt(2 * g * m)) / g
	k:trampoline(depart, saut, plat.Unit, plat.Magnitude / vol)
end

export type Mur = { modeles: { string }, cote: Vector2, style: Kit.Style, options: Kit.Options?, neon: Kit.Style?, recul: number? }

-- Un bloc habillé de façades sur ses quatre côtés (un immeuble, un gros pilier). `cf` : centre du dessous.
function Chantier.immeuble(k: Kit.Kit, cf: CFrame, taille: Vector3, mur: Mur, toit: string?)
	local ok = k:murer(mur.modeles, cf, taille.X, taille.Y, taille.Z, mur.cote, mur.options)
	if toit then
		k:carreler(toit, cf * CFrame.new(0, taille.Y + 0.04, 0), taille.X, taille.Z, 16)
	else
		-- un dessus tout simple : vu d'en haut, l'immeuble n'est pas creux
		k:decor(function()
			k:bloc(V(taille.X - 0.3, 0.5, taille.Z - 0.3), cf * CFrame.new(0, taille.Y - 0.3, 0), mur.style)
		end)
	end
	k:cacher(ok, function()
		k:bloc(taille, cf * CFrame.new(0, taille.Y / 2, 0), mur.style)
	end)
	local neon = mur.neon
	if neon then
		-- une lisière lumineuse : on voit de loin où sont les bords
		k:decor(function()
			for i = 0, 3 do
				local l, d = if i % 2 == 0 then taille.X else taille.Z, (if i % 2 == 0 then taille.Z else taille.X) / 2
				k:bloc(V(l + 0.5, 0.35, 0.35), cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, taille.Y - 0.1, d + 0.1), neon)
			end
		end)
	end
end

-- Les quatre murs qu'on voit autour de l'arène (on peut courir dessus), du sol `bas` jusqu'à `haut`
function Chantier.enceinte(k: Kit.Kit, demi: Vector2, bas: number, haut: number, mur: Mur)
	local h = haut - bas
	for i = 0, 3 do
		local surX = i % 2 == 1
		local large, d = if surX then demi.Y * 2 else demi.X * 2, if surX then demi.X else demi.Y
		k:dans(CFrame.new(0, bas, 0) * CFrame.Angles(0, i * math.pi / 2, 0), function()
			local ok = k:tapisser(mur.modeles, CFrame.new(0, 0, d + (mur.recul or 0)) * CFrame.Angles(0, math.pi, 0), large, h, mur.cote, mur.options)
			k:cacher(ok, function()
				k:bloc(V(large + 8, h, 4), CFrame.new(0, h / 2, d + 2), mur.style)
			end)
			-- une doublure sombre derrière les panneaux : pas de jour entre deux modèles
			k:decor(function()
				k:bloc(V(large + 6, h - 0.5, 1), CFrame.new(0, h / 2 - 0.25, d + (mur.recul or 0) + 2.6), mur.style)
			end)
			local neon = mur.neon
			if neon then
				k:decor(function()
					k:bloc(V(large, 0.5, 0.5), CFrame.new(0, h - 0.2, d - 0.1), neon)
				end)
			end
		end)
	end
end

-- Un sol plat (dalle épaisse) carrelé en 3D
function Chantier.sol(k: Kit.Kit, modele: string, y: number, large: number, long: number, style: Kit.Style, z: number?)
	local ok = k:carreler(modele, CFrame.new(0, y + 0.04, z or 0), large, long)
	k:cacher(ok, function()
		k:bloc(V(large, 6, long), CFrame.new(0, y - 3, z or 0), style)
	end)
end

-- Les bords invisibles, très hauts, et le plafond
local function limites(k: Kit.Kit, plan: Plan)
	local rien = Kit.style(0, 0, 0, Enum.Material.SmoothPlastic, 1)
	local h = plan.haut - plan.vide
	local y = (plan.haut + plan.vide) / 2
	local murs = {
		k:bloc(V(8, h, plan.demi.Y * 2 + 16), CFrame.new(plan.demi.X + 4, y, 0), rien),
		k:bloc(V(8, h, plan.demi.Y * 2 + 16), CFrame.new(-plan.demi.X - 4, y, 0), rien),
		k:bloc(V(plan.demi.X * 2 + 16, h, 8), CFrame.new(0, y, plan.demi.Y + 4), rien),
		k:bloc(V(plan.demi.X * 2 + 16, h, 8), CFrame.new(0, y, -plan.demi.Y - 4), rien),
		k:bloc(V(plan.demi.X * 2 + 16, 8, plan.demi.Y * 2 + 16), CFrame.new(0, plan.haut + 4, 0), rien),
	}
	for _, m in murs do
		m.Name = "Limite"
		m.CanQuery = false
		CollectionService:AddTag(m, "Limite")
	end
end

--------------------------------------------------------------------------------

-- Les deux hélices d'un climatiseur (ToitsClim) qui tournent. `cf` : le milieu du dessus ; `taille` : celle de sa boîte.
function Chantier.ventilos(k: Kit.Kit, cf: CFrame, taille: Vector3)
	local ACIER = Kit.style(70, 76, 88, Enum.Material.Metal)
	local r = taille.Z * 0.62
	k:decor(function()
		for _, c in { -1, 1 } do
			local ici = cf * CFrame.new(c * taille.X * 0.245, -0.06, 0)
			local helice = k:groupe("Helice", ici, function()
				k:bloc(V(r, 0.08, r * 0.2), ici, ACIER)
				k:bloc(V(r * 0.2, 0.08, r), ici, ACIER)
			end)
			k:animer(helice, "Tourne", { Vitesse = 7 + c })
		end
	end)
end

-- DE L'EAU : elle tombe de `pied + haut` dans un bassin rond, puis file vers le centre (-Z) dans une rigole à ras du sol.
-- Du décor seulement : on marche dessus, rien ne bloque et rien ne blesse. `rigole` : sa longueur (0 : pas de rigole).
function Chantier.cascade(k: Kit.Kit, pied: Vector3, haut: number, rigole: number, bord: Kit.Style, rayon: number?)
	local r = rayon or 4
	local EAU = Kit.style(70, 176, 190, Enum.Material.Glass, 0.3, 0.2)
	local ECUME = Kit.style(214, 242, 246, Enum.Material.SmoothPlastic, 0.3)
	k:decor(function()
		-- la nappe, un peu plus large en bas, et des filets d'écume de toutes les tailles qui tombent
		k:bloc(V(2.7, haut, 0.4), CFrame.new(pied + V(0, haut / 2, 1.5)), EAU)
		k:bloc(V(3.5, haut * 0.62, 0.3), CFrame.new(pied + V(0.1, haut * 0.31, 1.3)), EAU)
		for i = 1, 7 do
			local long, x = 2.2 + (i * 5) % 4 * 0.9, ((i * 3) % 7 - 3) * 0.42
			local filet = k:bloc(V(0.14 + i % 3 * 0.13, long, 0.16), CFrame.new(pied + V(x, haut - long / 2, 1.12 - i % 2 * 0.1)), ECUME)
			k:animer(filet, "Defile", { Vers = (k.repere * CFrame.new(pied + V(x * 1.2, long / 2 - 0.4, 0.9))).Position, Duree = 1 + i * 0.09 })
		end
		k:cylindre(r, 0.5, CFrame.new(pied + V(0, 0.25, 0)), bord)
		CollectionService:AddTag(k:cylindre(r - 0.6, 0.56, CFrame.new(pied + V(0, 0.28, 0)), EAU), "SonEau") -- (client/AmbianceSonore)
		if rigole > 0 then
			local milieu = pied - V(0, 0, 3 + rigole / 2)
			k:bloc(V(3.2, 0.16, rigole), CFrame.new(milieu + V(0, 0.08, 0)), bord)
			k:bloc(V(2.3, 0.2, rigole), CFrame.new(milieu + V(0, 0.1, 0)), EAU)
			for i = 1, 4 do -- l'écume qui avance avec le courant
				local ecume = k:bloc(V(0.3 + i % 2 * 0.25, 0.23, 2.6), CFrame.new(pied + V((i - 2.5) * 0.5, 0.12, -4)), ECUME)
				k:animer(ecume, "Defile", { Vers = (k.repere * CFrame.new(pied + V((i - 2.5) * 0.5, 0.12, -2 - rigole))).Position, Duree = 5 + i * 0.9 })
			end
		end
	end)
	k:particules(V(3.4, 0.6, 2), CFrame.new(pied + V(0, 0.8, 0.6)), {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 7, Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1.5, 4),
		SpreadAngle = Vector2.new(40, 40), Size = NumberSequence.new(1.2, 3), Transparency = NumberSequence.new(0.8, 1), Color = ColorSequence.new(Color3.fromRGB(226, 246, 250)),
	})
end

function Chantier.plan(id: string): Plan
	return (require :: any)(CartesDuel:FindFirstChild(id))
end

-- L'emplacement n° `place` : une grille à l'écart de la grande arène et du centre d'entraînement
function Chantier.emplacement(place: number): Vector3
	return V(((place - 1) % 4 - 1.5) * 700, 0, 4000 + ((place - 1) // 4) * 700)
end

function Chantier.construire(id: string, place: number, parent: Instance, duel: string?): Arene
	local plan = Chantier.plan(id)
	local infos = ArenesDuel.liste[id]
	local centre = Chantier.emplacement(place)
	local dossier = Instance.new("Folder")
	dossier.Name = `Arene_{place}`
	dossier:SetAttribute("Carte", id)
	dossier:SetAttribute("Duel", duel) -- (les écrans des autres joueurs la rangent, voir Mondes.client.luau)
	local kit = Kit.nouveau(dossier, infos.accent)
	kit.repere = CFrame.new(centre)
	kit.gravite = Parcours.GRAVITE
	plan.construire(kit)
	limites(kit, plan)
	local departs: { { CFrame } } = { {}, {} }
	for cote = 1, 2 do
		local tour = CFrame.new(centre) * CFrame.Angles(0, (cote - 1) * math.pi, 0)
		for _, p in plan.departs do
			kit.repere = tour
			kit:module("Apparition", CFrame.new(p), infos.accent)
			local ici = (tour * CFrame.new(p + V(0, 3.5, 0))).Position
			table.insert(departs[cote], CFrame.lookAt(ici, V(centre.X, ici.Y, centre.Z)))
		end
	end
	dossier.Parent = parent
	return {
		dossier = dossier, centre = centre, demi = plan.demi, haut = plan.haut, vide = plan.vide,
		departs = departs, soins = kit.infos.soins,
	}
end

-- La lumière de l'arène, écrite dans l'état du duel : l'écran des joueurs l'applique (client/Eclairage)
function Chantier.ecrireLumiere(id: string, config: Instance)
	local l = (require :: any)(script.Parent.Cartes:FindFirstChild(ArenesDuel.liste[id].theme)).lumiere
	local groupes: { [string]: { [string]: any } } = {
		Lighting = {
			ClockTime = l.ClockTime, Brightness = l.Brightness, ExposureCompensation = l.ExposureCompensation,
			Ambient = l.Ambient, OutdoorAmbient = l.OutdoorAmbient, ColorShift_Top = l.ColorShift_Top, ColorShift_Bottom = l.ColorShift_Bottom,
		},
		Couleurs = { TintColor = l.teinte },
		Brume = l.brume,
		Ciel = { StarCount = l.etoiles, MoonAngularSize = l.lune or 14, SunAngularSize = l.lune or 14 },
	}
	for nom, valeurs in groupes do
		local g = Instance.new("Configuration")
		g.Name = nom
		for cle, v in valeurs do
			g:SetAttribute(cle, v)
		end
		g.Parent = config
	end
end

return Chantier
