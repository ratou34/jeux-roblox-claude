--!strict
-- 🧭 LE GPS DES BOTS : par où passer, et comment franchir un vide.
-- Chaque carte devient un réseau d'endroits reliés en courant ou en volant (saut, double saut, course
-- sur un mur, grappin). Les bots y cherchent le chemin le plus rapide. Rien ici ne les fait bouger.

local Lieux = require(game:GetService("ReplicatedStorage").Shared.Lieux)

local Nav = {}

-- Un morceau de vol : une courbe de `depart`, avec sa propre gravité
export type Segment = { depart: Vector3, vitesse: Vector3, g: number, duree: number, genre: string, cote: number }
export type Vol = { segments: { Segment }, i: number, debut: number, duree: number }
export type Lien = { vers: number, cout: number, vol: boolean }
export type Etape = { p: Vector3, vol: boolean, depart: Vector3, lien: Lien? }
export type Reseau = {
	points: { Vector3 },
	liens: { { Lien } },
	cases: { [number]: { number } },
	pas: number, -- distance entre deux endroits voisins
	pret: boolean,
	annule: boolean, -- la carte a changé : inutile de finir le calcul
}

type Candidat = { j: number, d: number }

local HAUT = Vector3.yAxis
local CASE = 24 -- les endroits sont rangés par cases, pour trouver vite les plus proches
local TAILLE = 3 -- du sol au milieu du personnage
-- le réseau se calcule petit à petit, sans faire ramer le serveur : au plus ceci par image
local RAYONS_PAR_IMAGE = 800
local TEMPS_PAR_IMAGE = 0.003 -- secondes

local decor = RaycastParams.new()
decor.FilterType = Enum.RaycastFilterType.Include
Nav.decor = decor

local rayons = 0
local function rayon(depart: Vector3, vers: Vector3): RaycastResult?
	rayons += 1
	return workspace:Raycast(depart, vers, decor)
end

function Nav.actualiser()
	decor.FilterDescendantsInstances = Lieux.solides()
end

local function aPlat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

--------------------------------------------------------------------------------
-- Courir
--------------------------------------------------------------------------------

-- Peut-on courir tout droit de a à b ? On avance pas à pas : du sol, pas de marche trop haute, pas de mur.
-- Le deuxième résultat dit si le retour est possible aussi.
function Nav.courir(a: Vector3, b: Vector3): (boolean, boolean)
	local vers = b - a
	local plat = aPlat(vers)
	local longueur = plat.Magnitude
	if longueur < 0.5 then
		return math.abs(vers.Y) < 3, false
	elseif math.abs(vers.Y) > longueur * 0.9 + 3 then
		return false, false
	end
	local dir = plat / longueur
	local cote = Vector3.new(-dir.Z, 0, dir.X) * 1.1
	local n = math.ceil(longueur / 2.6)
	local pas = dir * (longueur / n)
	local sol = a - HAUT * TAILLE
	local descente = 0
	for i = 1, n do
		local genou = sol + HAUT * 2.3
		if rayon(genou, pas) then
			return false, false
		end
		-- (les épaules passent aussi : on vérifie un pas sur deux)
		if i % 2 == 1 and (rayon(genou + cote + HAUT * 0.7, pas * 2) or rayon(genou - cote + HAUT * 1.8, pas * 2)) then
			return false, false
		end
		local touche = rayon(genou + pas, Vector3.new(0, -7.3, 0))
		if not touche then
			return false, false
		end
		descente = math.max(descente, sol.Y - touche.Position.Y)
		sol = touche.Position
	end
	return math.abs(sol.Y + TAILLE - b.Y) < 2.5, descente < 2.1
end

-- Y a-t-il la place de faire `distance` studs par là, avec du sol au bout ?
function Nav.libre(ici: Vector3, dir: Vector3, distance: number): boolean
	if rayon(ici - HAUT * 0.7, dir * (distance + 1.6)) then
		return false
	end
	return rayon(ici + dir * distance + HAUT, Vector3.new(0, -9, 0)) ~= nil and rayon(ici + dir * (distance * 0.5) + HAUT, Vector3.new(0, -9, 0)) ~= nil
end

--------------------------------------------------------------------------------
-- Voler
--------------------------------------------------------------------------------

local function courbe(a: Vector3, b: Vector3, duree: number, g: number, genre: string, cote: number?): Segment
	return { depart = a, vitesse = (b - a) / duree + Vector3.new(0, g * duree / 2, 0), g = g, duree = duree, genre = genre, cote = cote or 0 }
end

local function sur(s: Segment, t: number): Vector3
	return s.depart + s.vitesse * t - Vector3.new(0, s.g * t * t / 2, 0)
end

local function fin(s: Segment): Vector3
	return sur(s, s.duree)
end

-- Rien ne gêne ce vol ? (le milieu du corps, et les pieds sauf au décollage et à l'atterrissage)
local function degage(segments: { Segment }): boolean
	for k, s in segments do
		local n = math.clamp(math.ceil(s.vitesse.Magnitude * s.duree / 8), 3, 14)
		local jusqua = if k == #segments then s.duree * 0.98 else s.duree
		local avant = s.depart
		for i = 1, n do
			local p = sur(s, jusqua * i / n)
			if rayon(avant, p - avant) then
				return false
			end
			if (k > 1 or i > 1) and (k < #segments or i < n) and rayon(avant - HAUT * 2.2, p - avant) then
				return false
			end
			avant = p
		end
	end
	return true
end

local function vol(segments: { Segment }): Vol?
	if not degage(segments) then
		return nil
	end
	local duree = 0
	for _, s in segments do
		duree += s.duree
	end
	return { segments = segments, i = 1, debut = 0, duree = duree }
end

-- Un saut ou un double saut, comme ceux des joueurs
function Nav.sauter(a: Vector3, b: Vector3, g: number): Vol?
	local dy, longueur = b.Y - a.Y, aPlat(b - a).Magnitude
	local v1 = math.sqrt(2 * g * 8)
	local reste = v1 * v1 - 2 * g * dy
	if dy < 6 and reste > 0 then
		local duree = (v1 + math.sqrt(reste)) / g
		if longueur / duree < 40 then
			local v = vol({ courbe(a, b, duree, g, "saut") })
			if v then
				return v
			end
		end
	end
	local t1 = v1 / g * 0.85
	local h1 = v1 * t1 - g * t1 * t1 / 2
	local v2 = math.sqrt(2 * g * 7.4)
	reste = v2 * v2 - 2 * g * (dy - h1)
	if dy < 13.5 and reste > 0 then
		local t2 = (v2 + math.sqrt(reste)) / g
		if longueur / (t1 + t2) < 48 then
			local milieu = a + aPlat(b - a) * (t1 / (t1 + t2)) + HAUT * h1
			return vol({ courbe(a, milieu, t1, g, "saut"), courbe(milieu, b, t2, g, "double_saut") })
		end
	end
	return nil
end

-- Une course sur un mur qui longe le chemin : on saute dessus, on court, on repart d'un saut mural
function Nav.mur(a: Vector3, b: Vector3, g: number): Vol?
	local plat = aPlat(b - a)
	local longueur = plat.Magnitude
	if longueur < 20 or longueur > 70 or math.abs(b.Y - a.Y) > 9 then
		return nil
	end
	local dir = plat / longueur
	local haut = a + HAUT * 5
	for _, sens in { 1, -1 } do
		local cote = Vector3.new(-dir.Z, 0, dir.X) * sens
		local m1 = rayon(haut + dir * (longueur * 0.28), cote * 10)
		if m1 and math.abs(m1.Normal.Y) < 0.2 and math.abs(m1.Normal:Dot(dir)) < 0.3 then
			local m2 = rayon(haut + dir * (longueur * 0.7), cote * 14)
			if m2 and m2.Normal:Dot(m1.Normal) > 0.97 then
				local p1 = m1.Position + m1.Normal * 1.9
				local p2 = m2.Position + m2.Normal * 1.9 + HAUT * (b.Y - a.Y) * 0.4
				local t3 = math.max(aPlat(b - p2).Magnitude / 40, math.sqrt(2 * math.max(1, p2.Y - b.Y) / g))
				local v = vol({
					courbe(a, p1, math.max(0.2, (p1 - a).Magnitude / 38), g, "saut"),
					courbe(p1, p2, (p2 - p1).Magnitude / 44, g * 0.18, "mur", sens),
					courbe(p2, b, t3, g, "saut_mural"),
				})
				if v then
					return v
				end
			end
		end
	end
	return nil
end

-- Un mur tout près, à peu près dans la direction où il court : il le longe, puis retombe devant
function Nav.longer(a: Vector3, dir: Vector3, g: number): Vol?
	local haut = a + HAUT * 5
	for _, sens in { 1, -1 } do
		local cote = Vector3.new(-dir.Z, 0, dir.X) * sens
		local m1 = rayon(haut + dir * 5, cote * 15)
		if m1 and math.abs(m1.Normal.Y) < 0.1 then
			local n = m1.Normal
			local longe = aPlat(dir - n * dir:Dot(n))
			if longe.Magnitude > 0.75 then
				longe = longe.Unit
				local p1 = m1.Position + n * 1.9 + longe * 5
				for _, longueur in { 32, 20 } do
					local p2 = p1 + longe * longueur
					local m2 = rayon(p2, n * -4)
					local milieu = m2 and rayon(p1 + longe * (longueur * 0.5), n * -4)
					if m2 and milieu and m2.Normal:Dot(n) > 0.97 and milieu.Normal:Dot(n) > 0.97 then
						local sol = rayon(p2 + n * 7 + longe * 12, HAUT * -22)
						if sol and sol.Normal.Y > 0.85 then
							local b = sol.Position + HAUT * TAILLE
							local v = vol({
								courbe(a, p1, math.max(0.2, (p1 - a).Magnitude / 38), g, "saut"),
								courbe(p1, p2, longueur / 44, g * 0.18, "mur", sens),
								courbe(p2, b, math.max(0.42, math.sqrt(2 * math.max(1, p2.Y - b.Y) / g) * 1.15), g, "saut_mural"),
							})
							if v then
								return v
							end
						end
					end
				end
			end
		end
	end
	return nil
end

-- Le grappin : une grande courbe rapide
function Nav.grappin(a: Vector3, b: Vector3, g: number): Vol?
	local d = (b - a).Magnitude
	for _, base in { 0.5 + d / 80, 0.8 + d / 68, 1.2 + d / 60 } do
		local s = courbe(a, b, base * math.sqrt(196.2 / g), g, "grappin")
		if s.vitesse.Magnitude < 150 then
			local v = vol({ s })
			if v then
				return v
			end
		end
	end
	return nil
end

function Nav.voler(a: Vector3, b: Vector3, g: number): Vol?
	return Nav.sauter(a, b, g) or Nav.mur(a, b, g) or Nav.grappin(a, b, g)
end

-- Où est-on dans ce vol ? (position et vitesse voulues ; `nil` quand il est fini). Passe tout seul au morceau suivant.
function Nav.suivre(v: Vol, t: number): (Segment?, Vector3, Vector3, boolean)
	local s = v.segments[v.i]
	local nouveau = false
	while s and t - v.debut >= s.duree do
		v.debut += s.duree
		v.i += 1
		s = v.segments[v.i]
		nouveau = true
	end
	if not s then
		local dernier = v.segments[#v.segments]
		return nil, fin(dernier), dernier.vitesse - HAUT * dernier.g * dernier.duree, false
	end
	local e = t - v.debut
	return s, sur(s, e), s.vitesse - HAUT * s.g * e, nouveau
end

--------------------------------------------------------------------------------
-- Le réseau
--------------------------------------------------------------------------------

local function case(x: number, z: number): number
	return math.floor(x / CASE) * 100003 + math.floor(z / CASE)
end

function Nav.creer(points: { Vector3 }, pas: number): Reseau
	local r: Reseau = { points = points, liens = {}, cases = {}, pas = pas, pret = false, annule = false }
	for i, p in points do
		r.liens[i] = {}
		local cle = case(p.X, p.Z)
		local liste = r.cases[cle]
		if liste then
			table.insert(liste, i)
		else
			r.cases[cle] = { i }
		end
	end
	return r
end

-- Les endroits à moins de `portee` studs (à plat)
function Nav.autour(r: Reseau, p: Vector3, portee: number): { number }
	local liste: { number } = {}
	for x = -portee, portee + CASE, CASE do
		for z = -portee, portee + CASE, CASE do
			local ici = r.cases[case(p.X + x, p.Z + z)]
			if ici then
				for _, i in ici do
					if aPlat(r.points[i] - p).Magnitude < portee then
						table.insert(liste, i)
					end
				end
			end
		end
	end
	return liste
end

-- Relie les endroits entre eux. `pause` est appelé quand on a assez travaillé pour cette image.
function Nav.relier(r: Reseau, gravite: number, pause: () -> ())
	local points, liens = r.points, r.liens
	local travail, debut = 0, os.clock()
	local function souffler(cout: number): boolean
		travail += cout + rayons
		rayons = 0
		if travail > RAYONS_PAR_IMAGE or os.clock() - debut > TEMPS_PAR_IMAGE then
			travail = 0
			pause()
			debut = os.clock()
			rayons = 0
		end
		return r.annule
	end
	-- 1) en courant, d'un voisin à l'autre
	for i, a in points do
		for _, j in Nav.autour(r, a, r.pas * 1.5) do
			if j > i then
				local b = points[j]
				local cout = aPlat(b - a).Magnitude / 29
				local aller, retour = Nav.courir(a, b)
				if aller then
					table.insert(liens[i], { vers = j, cout = cout, vol = false })
					if not retour then
						retour = Nav.courir(b, a)
					end
				else
					retour = math.abs(b.Y - a.Y) > 2 and Nav.courir(b, a)
				end
				if retour then
					table.insert(liens[j], { vers = i, cout = cout, vol = false })
				end
				if souffler(1) then
					return
				end
			end
		end
	end
	-- 2) les « îlots » : ce qu'on peut parcourir sans jamais voler
	local ilot: { [number]: number } = {}
	for i in points do
		if not ilot[i] then
			ilot[i] = i
			local file = { i }
			while #file > 0 do
				for _, l in liens[table.remove(file) :: number] do
					if not ilot[l.vers] then
						ilot[l.vers] = i
						table.insert(file, l.vers)
					end
				end
			end
		end
	end
	-- 3) d'un îlot à l'autre, ou d'un étage à l'autre : en volant
	for i, a in points do
		local candidats: { Candidat } = {}
		for _, j in Nav.autour(r, a, 50) do
			local vers = points[j] - a
			local d = aPlat(vers).Magnitude
			if j ~= i and d > 3 and (ilot[j] ~= ilot[i] or (math.abs(vers.Y) > 7 and d < 30)) then
				table.insert(candidats, { j = j, d = vers.Magnitude + (if ilot[j] == ilot[i] then 20 else 0) })
			end
		end
		table.sort(candidats, function(x: Candidat, y: Candidat)
			return x.d < y.d
		end)
		local faits, essais = 0, 0
		local parIlot: { [number]: number } = {}
		for _, k in candidats do
			local autre = ilot[k.j]
			if (parIlot[autre] or 0) < 2 then
				essais += 1
				local v = Nav.voler(a, points[k.j], gravite)
				if v then
					faits += 1
					parIlot[autre] = (parIlot[autre] or 0) + 1
					table.insert(liens[i], { vers = k.j, cout = v.duree + (if v.segments[1].genre == "grappin" then 0.4 else 0.15), vol = true })
				end
				if souffler(1) then
					return
				end
				if faits >= 4 or essais >= 9 then
					break
				end
			end
		end
		if souffler(20) then
			return
		end
	end
	r.pret = true
end

-- L'endroit du réseau le plus proche (un autre étage est « plus loin » qu'il n'y paraît).
-- `accessible` : on doit pouvoir y courir tout droit, pas le voir de l'autre côté d'un mur.
local function plusProche(r: Reseau, p: Vector3, accessible: boolean): number?
	for _, portee in { CASE, CASE * 3 } do
		local liste: { Candidat } = {}
		for _, i in Nav.autour(r, p, portee) do
			local e = r.points[i] - p
			if #r.liens[i] > 0 then
				table.insert(liste, { j = i, d = e.Magnitude + math.abs(e.Y) * 2 })
			end
		end
		table.sort(liste, function(x: Candidat, y: Candidat)
			return x.d < y.d
		end)
		if accessible then
			for k = 1, math.min(6, #liste) do
				if liste[k].d < 2 or Nav.courir(p, r.points[liste[k].j]) then
					return liste[k].j
				end
			end
		end
		if liste[1] then
			return liste[1].j
		end
	end
	return nil
end

-- Le chemin le plus rapide de a à b. `coutVol` > 1 : il préfère courir ; `graine` : chacun ses habitudes,
-- pour que tous les bots ne prennent pas la même route.
function Nav.route(r: Reseau, a: Vector3, b: Vector3, coutVol: number, graine: number): { Etape }?
	local depart, arrivee = plusProche(r, a, true), plusProche(r, b, false)
	if not depart or not arrivee then
		return nil
	end
	local points, liens = r.points, r.liens
	local but = points[arrivee]
	local cout: { [number]: number } = { [depart] = 0 }
	local parLien: { [number]: Lien } = {}
	local avant: { [number]: number } = {}
	local ferme: { [number]: boolean } = {}
	-- un tas : le plus prometteur est toujours en tête
	local tas: { number } = { depart }
	local note: { number } = { 0 }
	local function pousser(i: number, n: number)
		local k = #tas + 1
		tas[k], note[k] = i, n
		while k > 1 do
			local h = k // 2
			if note[h] <= note[k] then
				break
			end
			tas[h], tas[k], note[h], note[k] = tas[k], tas[h], note[k], note[h]
			k = h
		end
	end
	local function tirer(): number?
		local n = #tas
		if n == 0 then
			return nil
		end
		local premier = tas[1]
		tas[1], note[1] = tas[n], note[n]
		tas[n], note[n] = nil :: any, nil :: any
		n -= 1
		local k = 1
		while true do
			local g = k * 2
			if g > n then
				break
			end
			if g < n and note[g + 1] < note[g] then
				g += 1
			end
			if note[k] <= note[g] then
				break
			end
			tas[g], tas[k], note[g], note[k] = tas[k], tas[g], note[k], note[g]
			k = g
		end
		return premier
	end
	while true do
		local i = tirer()
		if not i then
			return nil
		elseif i == arrivee then
			break
		elseif not ferme[i] then
			ferme[i] = true
			for _, l in liens[i] do
				local j = l.vers
				if not ferme[j] then
					local gout = math.sin(j * 12.9898 + graine) * 43758.5453
					local c = cout[i] + l.cout * (if l.vol then coutVol else 1) * (1 + 0.45 * (gout - math.floor(gout)))
					if c < (cout[j] or math.huge) then
						cout[j], avant[j], parLien[j] = c, i, l
						pousser(j, c + (points[j] - but).Magnitude / 45)
					end
				end
			end
		end
	end
	local route: { Etape } = {}
	local i = arrivee
	while i ~= depart do
		local de = avant[i]
		table.insert(route, { p = points[i], vol = parLien[i].vol, depart = points[de], lien = parLien[i] })
		i = de
	end
	table.insert(route, { p = points[depart], vol = false, depart = a, lien = nil })
	for k = 1, #route // 2 do
		route[k], route[#route + 1 - k] = route[#route + 1 - k], route[k]
	end
	return route
end

return Nav
