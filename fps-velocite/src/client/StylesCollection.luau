--!strict
-- 🎆 LES EFFETS DE TIR DE LA COLLECTION (fichiers VelociteSkins6, 7 et 8)
--
--   Frostbite       flocon géant devant le canon, stalagmites de glace à l'impact
--   CyberCore       hexagones holographiques, le mur se couvre de tuiles bleues
--   AbyssGalaxy     une petite galaxie tourne au canon, une planète et ses anneaux à l'impact
--   GoldenSun       rayons de soleil, un astre se lève à l'explosion
--   ToxicMutation   gros bulbes visqueux, tentacules à l'impact
--   Steampunk       engrenages emboîtés, jets de vapeur
--   Stormbreaker    éclairs brisés, la foudre tombe du ciel
--   CandyPop        bonbons et vermicelles de toutes les couleurs
--   JadeSerpent     deux serpents de lumière s'enroulent autour de la balle
--   PhantomReaper   coup de faux, âmes qui s'échappent
--   Shogun          deux coups de sabre croisés, pétales de cerisier
--   Phoenix         un oiseau de feu ouvre ses ailes
--   Geode           gerbes d'améthystes, la roche se fend d'or
--   PixelArcade     cubes de couleur en damier, cœurs et explosion en gros pixels
--   Fenrir          trois griffures de loup, runes et givre
--
-- Tous suivent la même recette (`style`) ; chaque skin donne ses couleurs, ses particules et ses
-- figures : `canon` (devant l'arme), `trajet` (le long de la balle), `mur` (à l'impact), `final` (explosion).

local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local PI2 = 2 * math.pi
local LISSE, VERRE, METAL = Enum.Material.SmoothPlastic, Enum.Material.Glass, Enum.Material.Metal

type Repere = () -> CFrame?
type Fiche = {
	a: Color3, -- la couleur du skin
	b: Color3, -- la couleur claire
	son: number,
	particule: string,
	debris: { Color3 }, -- morceaux qui volent
	matiere: Enum.Material?,
	canon: (r: Repere, f: number) -> (),
	trajet: ((a: Vector3, b: Vector3, f: number) -> ())?,
	mur: (cf: CFrame, f: number) -> (),
	final: (c: Vector3, haut: CFrame, rayon: number) -> (),
	mouvement: (t: number, f: number, cote: number) -> CFrame,
	pouls: (maintenant: number) -> number, -- comment la lumière de l'arme vit : 0 → 1
}

local StylesCollection = {}

StylesCollection.BONBONS = { rgb(255, 80, 150), rgb(90, 225, 235), rgb(255, 220, 90), rgb(255, 250, 245), rgb(180, 120, 255) }

function StylesCollection.creer(o: any): { [string]: any }
	local ajouter, fixe, sortie, hasard, emettre = o.ajouter, o.fixe, o.sortie, o.hasard, o.emettre
	local coeur, etoile, anneau, jet, eclats = o.coeur, o.etoile, o.anneau, o.jet, o.eclats
	local rayonDroit, projectile = o.rayonDroit, o.projectile
	local BONBONS = StylesCollection.BONBONS

	local function partout(c: Vector3): CFrame
		local d = Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1))
		return CFrame.lookAt(c, c + (if d.Magnitude > 0.05 then d.Unit else Vector3.yAxis))
	end

	-- Un trait qui s'ouvre puis s'éteint, dans le plan perpendiculaire au tir
	local function trait(r: Repere, couleur: Color3, x: number, y: number, longueur: number, angle: number, epaisseur: number, duree: number, tour: number)
		ajouter("Bloc", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
			local s = sortie(math.min(1, p * 2.5))
			local e = epaisseur * (1 - 0.6 * p)
			return CFrame.Angles(0, 0, tour * p) * CFrame.new(x * s, y * s, 0) * CFrame.Angles(0, 0, angle), Vector3.new(longueur * s, e, e), 0.05 + 0.95 * p ^ 2.5
		end)
	end

	local function flocon(r: Repere, couleur: Color3, clair: Color3, taille: number, epaisseur: number, duree: number, tour: number)
		for k = 1, 6 do
			local ang = k * PI2 / 6
			local c, s = math.cos(ang), math.sin(ang)
			trait(r, clair, c * taille * 0.5, s * taille * 0.5, taille, ang, epaisseur, duree, tour)
			for q = -1, 1, 2 do
				local inc = ang + q * math.pi / 3
				trait(r, couleur, c * taille * 0.6 + math.cos(inc) * taille * 0.15, s * taille * 0.6 + math.sin(inc) * taille * 0.15, taille * 0.32, inc, epaisseur * 0.8, duree, tour)
			end
		end
	end

	local function hexagone(r: Repere, couleur: Color3, x: number, y: number, taille: number, epaisseur: number, duree: number, tour: number)
		for k = 1, 6 do
			local ang = k * PI2 / 6
			local d = taille * 0.866
			trait(r, couleur, x + math.cos(ang) * d, y + math.sin(ang) * d, taille, ang + math.pi / 2, epaisseur, duree, tour)
		end
	end

	-- Piques qui poussent (glace, os, rayons)
	local function piques(cf: CFrame, liste: { Color3 }, nombre: number, longueur: number, epaisseur: number, duree: number, ouverture: number, materiau: Enum.Material?)
		for k = 1, nombre do
			local base = fixe(cf * CFrame.Angles(0, 0, k * PI2 / nombre + hasard(-0.3, 0.3)) * CFrame.Angles(0, hasard(0.2, 1) * ouverture, 0))
			local l = longueur * hasard(0.55, 1.15)
			ajouter("Bloc", liste[k % #liste + 1], duree * hasard(0.85, 1.15), base, function(t: number, p: number): (CFrame, Vector3, number)
				local h = l * sortie(math.min(1, t / 0.1))
				local e = epaisseur * (1 - 0.5 * p)
				return CFrame.new(0, 0, -h / 2) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(e, e, h), 0.15 + 0.85 * p ^ 4
			end, materiau or VERRE)
		end
	end

	local function eclair(a: Vector3, b: Vector3, couleur: Color3, epaisseur: number, ecart: number, morceaux: number, duree: number)
		local distance = (b - a).Magnitude
		if distance < 0.4 then
			return
		end
		local cf = CFrame.lookAt(a, b)
		local avant = a
		for k = 1, morceaux do
			local e = if k == morceaux then 0 else ecart
			local point = (cf * CFrame.new(hasard(-e, e), hasard(-e, e), -distance * k / morceaux)).Position
			rayonDroit(avant, point, couleur, epaisseur, duree * hasard(0.7, 1.2))
			avant = point
		end
	end

	-- Boules le long du trajet, sur une ou deux spirales
	local function spirale(a: Vector3, b: Vector3, liste: { Color3 }, taille: number, rayon: number, brins: number, duree: number, materiau: Enum.Material?)
		local distance = (b - a).Magnitude
		if distance < 3 then
			return
		end
		local cf = CFrame.lookAt(a, b)
		local n = math.min(8, math.floor(distance / 4))
		for brin = 1, brins do
			for k = 1, n do
				local d = distance * k / (n + 1)
				local ang = k * 1.15 + brin * PI2 / brins
				ajouter("Boule", liste[(k + brin) % #liste + 1], duree, fixe(cf), function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.Angles(0, 0, ang + p * 2) * CFrame.new(rayon * (0.5 + p), 0, -d), Vector3.one * taille * (1 - p), p ^ 2
				end, materiau)
			end
		end
	end

	local function engrenage(r: Repere, couleur: Color3, x: number, rayon: number, dents: number, epaisseur: number, duree: number, tour: number)
		local function roue(): CFrame?
			local c = r()
			return if c then c * CFrame.new(x, 0, 0) else nil
		end
		anneau(roue, couleur, rayon * 0.6, rayon * 0.8, epaisseur, duree, 12, 0, tour)
		for k = 1, dents do
			ajouter("Bloc", couleur, duree, roue, function(_: number, p: number): (CFrame, Vector3, number)
				local s = sortie(p)
				return CFrame.Angles(0, 0, k * PI2 / dents + tour * s) * CFrame.new(rayon * (0.7 + 0.25 * s), 0, 0), Vector3.new(rayon * 0.24, rayon * 0.2, epaisseur) * (1 - 0.5 * p), 0.05 + 0.95 * p ^ 2
			end, METAL)
		end
	end

	-- Bulles qui gonflent, montent et éclatent
	local function bulles(centre: Vector3, liste: { Color3 }, nombre: number, taille: number, etendue: number, montee: number, duree: number, materiau: Enum.Material?)
		for k = 1, nombre do
			local depart = centre + Vector3.new(hasard(-1, 1), hasard(-0.4, 0.8), hasard(-1, 1)) * etendue
			local phase, t0 = hasard(0, PI2), taille * hasard(0.45, 1.2)
			ajouter("Boule", liste[k % #liste + 1], duree * hasard(0.6, 1.2), fixe(CFrame.new(depart)), function(t: number, p: number): (CFrame, Vector3, number)
				local fin = math.clamp((p - 0.82) / 0.18, 0, 1)
				return CFrame.new(math.sin(phase + t * 6) * taille * 0.6, montee * t, math.cos(phase + t * 5) * taille * 0.6), Vector3.one * t0 * (0.4 + 0.6 * sortie(p) + fin * 0.6), 0.25 + 0.75 * fin
			end, materiau or VERRE)
		end
	end

	-- Tentacule : boules le long d'une courbe qui se déroule
	local function tentacule(cf: CFrame, couleur: Color3, longueur: number, grosseur: number, duree: number)
		local tourne, sens = hasard(0, PI2), hasard(-1, 1)
		for k = 1, 6 do
			local q = k / 6
			ajouter("Boule", couleur, duree, fixe(cf * CFrame.Angles(0, 0, tourne)), function(t: number, p: number): (CFrame, Vector3, number)
				local s = sortie(math.min(1, t / 0.18)) * (1 - p ^ 5)
				local onde = math.sin(q * 5 + t * 9 + sens * 3) * 0.16 * longueur * q
				return CFrame.new(q * longueur * 0.75 * s, onde * s, -q * longueur * 0.55 * s), Vector3.one * grosseur * (1.15 - 0.8 * q) * (1 - 0.4 * p), p ^ 5
			end, LISSE)
		end
	end

	-- Lame en croissant
	local function faux(r: Repere, couleur: Color3, clair: Color3, rayon: number, duree: number, tour: number)
		for k = 1, 9 do
			local q = (k - 1) / 8
			local gros = math.sin(math.pi * math.min(1, 0.15 + 0.85 * (1 - q)))
			ajouter("Bloc", if k % 3 == 0 then clair else couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local s = sortie(math.min(1, p * 1.6))
				return CFrame.Angles(0, 0, -1.2 + q * 2.4 + tour * s) * CFrame.new(rayon * (0.7 + 0.3 * s), 0, 0), Vector3.new(rayon * 0.2 * gros, rayon * 0.33, rayon * 0.03) * (1 - 0.5 * p), 0.05 + 0.95 * p ^ 2
			end)
		end
	end

	-- Une âme : une boule pâle qui monte en serpentant, avec sa traîne
	local function ame(depart: Vector3, couleur: Color3, clair: Color3, taille: number, montee: number, duree: number)
		local phase = hasard(0, PI2)
		for k = 0, 3 do
			ajouter("Boule", if k == 0 then clair else couleur, duree, fixe(CFrame.new(depart)), function(t: number, p: number): (CFrame, Vector3, number)
				local q = math.max(0, t - k * 0.05)
				return CFrame.new(math.sin(phase + q * 7) * taille, montee * q, math.cos(phase + q * 6) * taille), Vector3.one * taille * (1 - 0.2 * k) * (1 - 0.5 * p), 0.25 + 0.12 * k + (0.75 - 0.12 * k) * p ^ 2
			end)
		end
	end

	------------------------------------------------------------------------
	local function style(s: Fiche): any
		return {
			couleurs = { s.a, s.b },
			son = s.son,
			tir = function(r: Repere, cf: CFrame, f: number)
				coeur(r, s.b, 0.27 * f, 0.07)
				jet(r, s.b, 1.3 * f, 0.1 * f, 0.09)
				s.canon(r, f)
				emettre(s.particule, cf, 5 * f)
			end,
			balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
				rayonDroit(a, b, s.a, 0.13 * f, if leger then 0.12 else 0.3, 0.45)
				projectile(a, b, s.b, 0.085 * f, 11, 1300)
				if not leger and s.trajet then
					s.trajet(a, b, f)
				end
			end,
			impact = function(cf: CFrame, f: number, leger: boolean)
				emettre(s.particule, cf, if leger then 2 else 6 * f)
				if leger then
					return
				end
				coeur(fixe(cf), s.b, 0.45 * f, 0.1)
				eclats(cf, s.debris, math.floor(5 * f), 0.13, 10, 0.5, 0.9, { materiau = s.matiere })
				s.mur(cf * CFrame.new(0, 0, -0.05), f)
			end,
			explosion = function(c: Vector3, rayon: number)
				local haut = CFrame.lookAt(c, c + Vector3.yAxis, Vector3.xAxis)
				ajouter("Boule", s.a, 0.42, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.identity, Vector3.one * 1.9 * rayon * sortie(p), 0.5 + 0.5 * p
				end)
				coeur(fixe(CFrame.new(c)), s.b, rayon * 0.7, 0.16)
				anneau(fixe(haut), s.a, rayon * 0.3, rayon * 1.25, 0.35, 0.5, 26)
				for _ = 1, 3 do
					eclats(partout(c), s.debris, 6, 0.5, 26, 0.9, 0.9, { materiau = s.matiere })
				end
				emettre(s.particule, haut, 40, true)
				s.final(c, haut, rayon)
			end,
			recharge = function(r: Repere, cf: CFrame, etape: string)
				emettre(s.particule, cf, if etape == "insertion" then 8 else 4)
				if etape == "insertion" then
					s.canon(r, 0.62)
				end
			end,
			mouvement = s.mouvement,
			lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3
				return neon:Lerp(s.b, 0.6 * s.pouls(maintenant)):Lerp(BLANC, eclat * 0.85)
			end,
			trainee = { s.particule },
		}
	end

	local function doux(vitesse: number): (number) -> number
		return function(m: number): number
			return 0.5 + 0.5 * math.sin(m * vitesse)
		end
	end

	-- Mouvements de l'arme après le tir
	local function sec(t: number, f: number, cote: number): CFrame -- recule net, sans vibrer
		local x = math.exp(-14 * t)
		return CFrame.new(0, 0, 0.06 * f * x) * CFrame.Angles(0.02 * f * x, 0, 0.02 * cote * f * x)
	end
	local function souple(t: number, f: number, cote: number): CFrame -- arc ample
		local x = math.sin(math.min(1, t / 0.45) * math.pi) * math.exp(-2.4 * t)
		return CFrame.new(0, 0.03 * f * x, 0.03 * f * math.exp(-12 * t)) * CFrame.Angles(0.045 * f * x, 0, 0.07 * cote * f * x)
	end
	local function nerveux(t: number, f: number, cote: number): CFrame -- tremble puis se calme
		local x = math.exp(-8 * t)
		return CFrame.new(0.012 * f * x * math.sin(t * 90), 0.02 * f * x, 0.04 * f * x) * CFrame.Angles(0, 0.012 * f * x * math.sin(t * 80), 0.05 * f * cote * x)
	end
	local function ressort(t: number, f: number, cote: number): CFrame -- rebondit
		local x = math.exp(-6.5 * t)
		return CFrame.new(0, 0.03 * f * x * math.sin(t * 26), 0.05 * f * x * math.cos(t * 22)) * CFrame.Angles(0.04 * f * x * math.cos(t * 24), 0, 0.05 * cote * f * x * math.sin(t * 24))
	end

	local S: { [string]: any } = {}

	local GLACE, NEIGE = rgb(60, 185, 255), rgb(225, 246, 255)
	S.Frostbite = style({
		a = GLACE, b = NEIGE, son = 1.08, particule = "neige", debris = { rgb(150, 220, 255), NEIGE }, matiere = VERRE,
		canon = function(r, f)
			flocon(r, GLACE, NEIGE, 0.72 * f, 0.045 * f, 0.24, 0.5)
		end,
		trajet = function(a, b, f)
			spirale(a, b, { NEIGE, GLACE }, 0.12 * f, 0.16 * f, 1, 0.4)
		end,
		mur = function(cf, f)
			piques(cf, { rgb(150, 220, 255), NEIGE, GLACE }, 7, 0.95 * f, 0.15 * f, 0.75, 0.95)
			flocon(fixe(cf), GLACE, NEIGE, 0.85 * f, 0.05, 0.45, 0.2)
		end,
		final = function(_c, haut, rayon)
			piques(haut, { rgb(150, 220, 255), NEIGE, GLACE }, 16, rayon * 1.05, 0.9, 1.3, 1.2)
			flocon(fixe(haut), GLACE, NEIGE, rayon * 1.35, 0.3, 0.9, 0.3)
		end,
		mouvement = sec, pouls = doux(1.5),
	})

	local CYAN, HOLO, ACIER = rgb(0, 225, 255), rgb(200, 252, 255), rgb(40, 50, 64)
	S.CyberCore = style({
		a = CYAN, b = HOLO, son = 1.12, particule = "electrique", debris = { ACIER, CYAN }, matiere = METAL,
		canon = function(r, f)
			hexagone(r, CYAN, 0, 0, 0.42 * f, 0.035 * f, 0.2, 0.8)
			hexagone(r, HOLO, 0, 0, 0.66 * f, 0.022 * f, 0.26, -0.7)
		end,
		trajet = function(a, b, f) -- anneaux de visée le long du tir
			local d = (b - a).Magnitude
			for k = 1, math.min(4, math.floor(d / 8)) do
				hexagone(fixe(CFrame.lookAt(a:Lerp(b, k / 5), b)), CYAN, 0, 0, 0.17 * f, 0.02 * f, 0.18 + 0.05 * k, 1)
			end
		end,
		mur = function(cf, f) -- le bouclier de tuiles apparaît
			local t = 0.3 * f
			for k = 0, 6 do
				local ang = k * PI2 / 6 + math.pi / 6
				local d = if k == 0 then 0 else t * 1.8
				hexagone(fixe(cf), if k % 2 == 0 then HOLO else CYAN, math.cos(ang) * d, math.sin(ang) * d, t, 0.03, 0.34 + 0.04 * k, 0)
			end
		end,
		final = function(c, haut, rayon)
			for k = 0, 3 do
				hexagone(fixe(haut * CFrame.new(0, 0, -1.6 * k)), if k % 2 == 0 then CYAN else HOLO, 0, 0, rayon * (1.25 - 0.24 * k), 0.24, 0.6 + 0.1 * k, if k % 2 == 0 then 0.8 else -0.8)
			end
			for k = 1, 6 do
				local ang = k * PI2 / 6
				rayonDroit(c, c + Vector3.new(math.cos(ang), 0.25, math.sin(ang)) * rayon * 1.3, HOLO, 0.25, 0.4)
			end
		end,
		mouvement = sec,
		pouls = function(m) -- impulsions régulières, comme une machine
			return math.max(0, 1 - (m % 0.9) * 2.4)
		end,
	})

	local VIOLET, LILAS, BLEU, ROSE = rgb(165, 80, 255), rgb(238, 220, 255), rgb(90, 150, 255), rgb(255, 110, 225)
	local function galaxie(r: Repere, taille: number, duree: number, points: number)
		for bras = 0, 2 do
			for k = 1, points do
				local q = k / points
				ajouter("Boule", (if k % 3 == 0 then LILAS elseif bras == 1 then ROSE else VIOLET), duree, r, function(_: number, p: number): (CFrame, Vector3, number)
					local s = sortie(math.min(1, p * 2))
					return CFrame.Angles(0, 0, bras * PI2 / 3 + q * 2.4 + p * 2.2) * CFrame.new(taille * (0.15 + 0.85 * q) * s, 0, 0), Vector3.one * taille * 0.13 * (1.1 - 0.7 * q) * (1 - p), p ^ 2
				end)
			end
		end
	end
	S.AbyssGalaxy = style({
		a = VIOLET, b = LILAS, son = 0.94, particule = "etoiles", debris = { VIOLET, BLEU, ROSE }, matiere = Enum.Material.Neon,
		canon = function(r, f)
			galaxie(r, 0.75 * f, 0.3, 4)
		end,
		trajet = function(a, b, f)
			spirale(a, b, { LILAS, BLEU, ROSE }, 0.1 * f, 0.22 * f, 2, 0.42)
		end,
		mur = function(cf, f) -- une planète et ses anneaux
			ajouter("Boule", VIOLET, 0.6, fixe(cf * CFrame.new(0, 0, -0.35 * f)), function(_: number, p: number): (CFrame, Vector3, number)
				return CFrame.identity, Vector3.one * 0.5 * f * math.sin(math.min(1, p * 1.2 + 0.15) * math.pi), 0.1
			end)
			for k = 0, 1 do
				anneau(fixe(cf * CFrame.new(0, 0, -0.35 * f) * CFrame.Angles(1.1 - 0.25 * k, 0.35, 0)), if k == 0 then LILAS else BLEU, 0.4 * f, (0.62 + 0.2 * k) * f, 0.035, 0.6, 16, 0, 1.4)
			end
			galaxie(fixe(cf), 0.8 * f, 0.45, 3)
		end,
		final = function(c, haut, rayon)
			galaxie(fixe(haut), rayon * 1.4, 1.1, 8)
			for k = 0, 1 do
				anneau(fixe(CFrame.new(c) * CFrame.Angles(1.2 + 0.5 * k, 0.4, 0)), if k == 0 then LILAS else BLEU, rayon * 0.6, rayon * 1.1, 0.25, 0.9, 24, 0, 1.2)
			end
		end,
		mouvement = souple, pouls = doux(1.1),
	})

	local OR, SOLEIL = rgb(255, 180, 50), rgb(255, 250, 225)
	S.GoldenSun = style({
		a = OR, b = SOLEIL, son = 1.02, particule = "lumiere", debris = { OR, rgb(255, 215, 120) }, matiere = METAL,
		canon = function(r, f)
			etoile(r, OR, 0.85 * f, 12, 0.22, 0.35, 0.06 * f)
			anneau(r, SOLEIL, 0.16 * f, 0.34 * f, 0.03 * f, 0.22, 16)
		end,
		mur = function(cf, f)
			local r = fixe(cf)
			etoile(r, OR, 1.05 * f, 16, 0.42, 0.2, 0.06)
			etoile(r, SOLEIL, 0.6 * f, 8, 0.34, -0.3, 0.05)
			anneau(r, OR, 0.2 * f, 0.36 * f, 0.05, 0.42, 18)
		end,
		final = function(c, haut, rayon) -- le soleil se lève
			ajouter("Boule", SOLEIL, 1, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
				return CFrame.new(0, rayon * 0.9 * sortie(p), 0), Vector3.one * rayon * 0.7 * math.sin(math.min(1, p + 0.2) * math.pi), 0.1 + 0.4 * p
			end)
			for k = 1, 12 do
				local ang = k * PI2 / 12
				ajouter("Bloc", if k % 2 == 0 then OR else SOLEIL, 1, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
					local l = rayon * (if k % 2 == 0 then 1.1 else 0.7) * sortie(math.min(1, p * 2))
					return CFrame.new(0, rayon * 0.9 * sortie(p), 0) * CFrame.Angles(0, 0, ang + p * 0.7) * CFrame.new(rayon * 0.4 + l / 2, 0, 0), Vector3.new(l, 0.3 * (1 - p), 0.3 * (1 - p)), 0.1 + 0.9 * p ^ 2
				end)
			end
			anneau(fixe(haut), SOLEIL, rayon * 0.2, rayon * 0.95, 0.25, 0.7, 24)
		end,
		mouvement = souple, pouls = doux(1.3),
	})

	local ACIDE, POISON, CHAIR = rgb(140, 255, 20), rgb(225, 255, 130), rgb(84, 120, 34)
	S.ToxicMutation = style({
		a = ACIDE, b = POISON, son = 0.88, particule = "acide", debris = { ACIDE, CHAIR, rgb(110, 40, 105) }, matiere = LISSE,
		canon = function(r, f)
			local cf = r()
			if cf then
				bulles(cf.Position + cf.LookVector * 0.2 * f, { ACIDE, POISON }, 5, 0.2 * f, 0.22 * f, 0.6, 0.3)
			end
			anneau(r, ACIDE, 0.12 * f, 0.5 * f, 0.06 * f, 0.2, 10)
		end,
		trajet = function(a, b, f)
			spirale(a, b, { ACIDE, POISON }, 0.16 * f, 0.08 * f, 1, 0.45, VERRE)
		end,
		mur = function(cf, f)
			ajouter("Cylindre", ACIDE, 0.8, fixe(cf), function(t: number, p: number): (CFrame, Vector3, number)
				local d = 1.4 * f * sortie(math.min(1, t / 0.12))
				return CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.03, d, d), 0.1 + 0.9 * p ^ 3
			end, LISSE)
			for _ = 1, 3 do
				tentacule(cf, CHAIR, 0.95 * f, 0.17 * f, 0.7)
			end
			bulles(cf.Position, { ACIDE, POISON }, 4, 0.24 * f, 0.4 * f, 0.9, 0.6)
		end,
		final = function(c, haut, rayon)
			for _ = 1, 7 do
				tentacule(haut, CHAIR, rayon * 1.2, 1.1, 1.3)
			end
			bulles(c, { ACIDE, POISON }, 16, 1.6, rayon * 0.8, 4, 1.1)
		end,
		mouvement = nerveux,
		pouls = function(m) -- respire, comme une bête
			return math.max(0, math.sin(m * 1.7)) ^ 2
		end,
	})

	local LAITON, CUIVRE, BRAISE = rgb(225, 165, 70), rgb(205, 105, 55), rgb(255, 170, 70)
	S.Steampunk = style({
		a = BRAISE, b = rgb(255, 232, 180), son = 0.92, particule = "vapeur", debris = { LAITON, CUIVRE }, matiere = METAL,
		canon = function(r, f) -- deux engrenages emboîtés
			engrenage(r, LAITON, 0.27 * f, 0.36 * f, 8, 0.05 * f, 0.3, 2.4)
			engrenage(r, CUIVRE, -0.33 * f, 0.27 * f, 6, 0.05 * f, 0.3, -3.2)
		end,
		mur = function(cf, f)
			engrenage(fixe(cf), LAITON, 0.3 * f, 0.5 * f, 9, 0.07, 0.55, 2)
			engrenage(fixe(cf), CUIVRE, -0.44 * f, 0.36 * f, 7, 0.07, 0.55, -2.8)
			eclats(cf, { LAITON }, 4, 0.09, 13, 0.7, 0.8, { cube = true, materiau = METAL })
		end,
		final = function(c, haut, rayon)
			engrenage(fixe(haut * CFrame.new(0, 0, -0.5)), LAITON, 0, rayon * 1.2, 14, 0.5, 1, 1.6)
			engrenage(fixe(haut * CFrame.new(0, 0, -1.6)), CUIVRE, 0, rayon * 0.7, 10, 0.45, 1, -2.4)
			for k = 1, 5 do
				local ang = k * PI2 / 5
				emettre("vapeur", CFrame.lookAt(c, c + Vector3.new(math.cos(ang), 0.8, math.sin(ang))), 6, true)
			end
		end,
		mouvement = ressort, pouls = doux(3.2),
	})

	local FOUDRE, ECLAT, IONS = rgb(110, 140, 255), rgb(240, 244, 255), rgb(255, 205, 80)
	S.Stormbreaker = style({
		a = FOUDRE, b = ECLAT, son = 1.05, particule = "electrique", debris = { IONS, FOUDRE }, matiere = Enum.Material.Neon,
		canon = function(r, f)
			local cf = r()
			if cf then
				for k = 1, 4 do
					local ang = k * PI2 / 4 + hasard(-0.4, 0.4)
					eclair(cf.Position, (cf * CFrame.new(math.cos(ang) * 0.75 * f, math.sin(ang) * 0.75 * f, -0.55 * f)).Position, if k % 2 == 0 then ECLAT else FOUDRE, 0.05 * f, 0.13 * f, 4, 0.14)
				end
			end
		end,
		trajet = function(a, b, f)
			eclair(a, b, ECLAT, 0.07 * f, 0.38 * f, 9, 0.2)
			eclair(a, b, FOUDRE, 0.05 * f, 0.7 * f, 7, 0.26)
		end,
		mur = function(cf, f)
			for k = 1, 6 do
				local ang = k * PI2 / 6 + hasard(-0.3, 0.3)
				eclair(cf.Position, (cf * CFrame.new(math.cos(ang) * 1.15 * f, math.sin(ang) * 1.15 * f, -0.1)).Position, if k % 2 == 0 then ECLAT else FOUDRE, 0.055, 0.16 * f, 4, 0.36)
			end
		end,
		final = function(c, _haut, rayon) -- la foudre tombe du ciel
			for k = 1, 3 do
				eclair(c + Vector3.new(hasard(-9, 9), 75, hasard(-9, 9)), c, if k == 1 then ECLAT else FOUDRE, if k == 1 then 0.9 else 0.45, 5, 9, 0.4 + 0.12 * k)
			end
			for k = 1, 8 do
				local ang = k * PI2 / 8
				eclair(c, c + Vector3.new(math.cos(ang), 0.15, math.sin(ang)) * rayon * 1.4, if k % 2 == 0 then IONS else FOUDRE, 0.25, rayon * 0.14, 5, 0.6)
			end
		end,
		mouvement = nerveux,
		pouls = function(m) -- l'orage : calme, puis un éclair
			return math.clamp(math.noise(m * 6, 2.3) * 3 - 0.5, 0, 1)
		end,
	})

	-- vermicelles et bonbons lancés partout
	local function bonbons(cf: CFrame, nombre: number, taille: number, vitesse: number, duree: number, ouverture: number)
		eclats(cf, BONBONS, nombre, taille, vitesse, duree, ouverture, { materiau = LISSE, gravite = 26 })
	end
	S.CandyPop = style({
		a = BONBONS[1], b = rgb(255, 225, 240), son = 1.18, particule = "petales", debris = BONBONS, matiere = LISSE,
		canon = function(r, f)
			local cf = r()
			if cf then
				bonbons(cf, math.floor(6 * f), 0.13 * f, 6, 0.5, 0.8)
			end
			for k = 1, 10 do -- une sucette
				local q = k / 10
				ajouter("Boule", if k % 2 == 0 then BONBONS[1] else BONBONS[4], 0.26, r, function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.Angles(0, 0, q * 8 + p * 3) * CFrame.new(0.42 * f * q * sortie(p), 0, 0), Vector3.one * 0.12 * f * (1 - 0.7 * p), p ^ 2
				end, LISSE)
			end
		end,
		trajet = function(a, b, f)
			spirale(a, b, BONBONS, 0.17 * f, 0.18 * f, 2, 0.45, LISSE)
		end,
		mur = function(cf, f)
			bonbons(cf, math.floor(9 * f), 0.16, 9, 0.8, 1)
			for k = 1, 5 do -- taches de glaçage
				local ang, d = k * PI2 / 5, hasard(0.25, 0.6) * f
				local taille = hasard(0.35, 0.7) * f
				ajouter("Cylindre", BONBONS[k], 0.8, fixe(cf), function(t: number, p: number): (CFrame, Vector3, number)
					local s = taille * sortie(math.min(1, t / 0.12))
					return CFrame.new(math.cos(ang) * d, math.sin(ang) * d - 0.25 * t, 0.002 * k) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.04, s, s), p ^ 4
				end, LISSE)
			end
		end,
		final = function(c, haut, rayon)
			for _ = 1, 3 do
				bonbons(haut, 12, 0.75, 34, 1.4, 0.8)
			end
			bulles(c, BONBONS, 12, 2, rayon * 0.7, 5, 1.1, LISSE)
			for k = 1, #BONBONS do
				anneau(fixe(haut * CFrame.new(0, 0, -0.5 * k)), BONBONS[k], rayon * 0.2, rayon * (1.35 - 0.2 * k), 0.32, 0.6 + 0.08 * k, 18)
			end
		end,
		mouvement = ressort, pouls = doux(2.4),
	})

	local JADE, MENTHE, DORE = rgb(50, 225, 130), rgb(205, 255, 225), rgb(255, 200, 80)
	local function serpent(r: Repere, taille: number, duree: number, sens: number)
		for k = 1, 11 do -- un corps qui s'enroule, la tête en avant
			local q = k / 11
			ajouter("Boule", (if k == 11 then DORE elseif k % 3 == 0 then MENTHE else JADE), duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local s = sortie(math.min(1, p * 1.7))
				local ang = sens * (q * 5.2 * s + p * 1.5)
				return CFrame.Angles(0, 0, ang) * CFrame.new(taille * (0.45 + 0.35 * q), 0, -taille * 1.1 * q * s), Vector3.one * taille * (0.1 + 0.13 * q) * (1 - 0.5 * p), p ^ 2.5
			end)
		end
	end
	S.JadeSerpent = style({
		a = JADE, b = MENTHE, son = 0.97, particule = "spores", debris = { JADE, DORE, rgb(20, 120, 75) }, matiere = LISSE,
		canon = function(r, f)
			serpent(r, 0.62 * f, 0.3, 1)
		end,
		trajet = function(a, b, f) -- deux serpents autour de la balle
			spirale(a, b, { JADE, MENTHE, DORE }, 0.15 * f, 0.2 * f, 2, 0.45)
		end,
		mur = function(cf, f) -- deux crocs plantés et le serpent
			serpent(fixe(cf * CFrame.new(0, 0, -0.1)), 0.9 * f, 0.55, -1)
			piques(cf, { DORE, MENTHE }, 4, 0.6 * f, 0.1 * f, 0.6, 0.7, METAL)
			anneau(fixe(cf), DORE, 0.3 * f, 0.7 * f, 0.04, 0.45, 18, 0, 0.8)
		end,
		final = function(_c, haut, rayon)
			serpent(fixe(haut), rayon * 1.5, 1.1, 1)
			serpent(fixe(haut * CFrame.Angles(0, 0, math.pi)), rayon * 1.5, 1.1, -1)
			anneau(fixe(haut), DORE, rayon * 0.4, rayon * 1.1, 0.3, 0.8, 26, 0, 1.2)
		end,
		mouvement = souple, pouls = doux(1.6),
	})

	local AME, PALE, NUIT = rgb(40, 245, 195), rgb(215, 255, 245), rgb(18, 26, 32)
	S.PhantomReaper = style({
		a = AME, b = PALE, son = 0.84, particule = "fumee_noire", debris = { NUIT, AME }, matiere = LISSE,
		canon = function(r, f)
			faux(r, AME, PALE, 0.62 * f, 0.24, 2.6)
		end,
		trajet = function(a, b, f)
			local d = (b - a).Magnitude
			for k = 1, math.min(3, math.floor(d / 10)) do
				ame(a:Lerp(b, k / 4), AME, PALE, 0.15 * f, 1.4, 0.55)
			end
		end,
		mur = function(cf, f) -- une croix de deux coups de faux, une âme s'échappe
			faux(fixe(cf), AME, PALE, 0.95 * f, 0.42, 2)
			faux(fixe(cf * CFrame.Angles(0, 0, math.pi)), AME, PALE, 0.95 * f, 0.42, 2)
			ame(cf.Position, AME, PALE, 0.28 * f, 2.6, 0.8)
		end,
		final = function(c, haut, rayon)
			for k = 0, 2 do
				faux(fixe(haut * CFrame.new(0, 0, -1.2) * CFrame.Angles(0, 0, k * PI2 / 3)), AME, PALE, rayon * 1.3, 0.75, 3)
			end
			for k = 1, 8 do
				local ang = k * PI2 / 8
				ame(c + Vector3.new(math.cos(ang), 0, math.sin(ang)) * rayon * 0.6, AME, PALE, 1.1, 9, 1.3)
			end
		end,
		mouvement = sec,
		pouls = function(m) -- une flamme qui vacille
			return math.clamp(math.noise(m * 1.9, 7.1) + 0.5, 0, 1)
		end,
	})

	local LAQUE, FLEUR, LAME = rgb(235, 40, 60), rgb(255, 190, 215), rgb(255, 205, 100)
	local function sabre(r: Repere, taille: number, duree: number, angle: number, sens: number)
		-- le fil de la lame traverse l'image en un éclair, la traîne reste un instant
		for k = 1, 7 do
			local q = (k - 1) / 6
			local x = (q - 0.5) * 2
			ajouter("Bloc", if k == 4 then BLANC elseif k % 2 == 0 then LAME else LAQUE, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local arrive = math.clamp(p * 5 - (if sens > 0 then q else 1 - q) * 0.9, 0, 1)
				local gros = (1 - x * x * 0.8) * (1 - 0.7 * p) * arrive
				return CFrame.Angles(0, 0, angle) * CFrame.new(x * taille, taille * 0.22 * (1 - x * x) * sens, 0) * CFrame.Angles(0, 0, -0.44 * x * sens), Vector3.new(taille * 0.36, taille * 0.09 * gros, taille * 0.02), if arrive <= 0 then 1 else 0.05 + 0.95 * p ^ 2.2
			end)
		end
	end
	local function fleur(r: Repere, couleur: Color3, taille: number, duree: number, tour: number)
		for k = 1, 5 do
			local ang = k * PI2 / 5
			ajouter("Boule", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local s = sortie(math.min(1, p * 2.2))
				return CFrame.Angles(0, 0, ang + tour * p) * CFrame.new(taille * 0.6 * s, 0, 0), Vector3.new(taille * 0.75 * s, taille * 0.5 * s, taille * 0.06), 0.15 + 0.85 * p ^ 2.5
			end, LISSE)
		end
		coeur(r, LAME, taille * 0.35, duree * 0.8)
	end
	S.Shogun = style({
		a = LAQUE, b = FLEUR, son = 0.96, particule = "petales", debris = { rgb(150, 22, 30), LAME }, matiere = LISSE,
		canon = function(r, f)
			sabre(r, 0.72 * f, 0.22, 0.6, 1)
			sabre(r, 0.72 * f, 0.26, -0.6, -1)
		end,
		trajet = function(a, b, f)
			spirale(a, b, { FLEUR, rgb(255, 235, 242) }, 0.11 * f, 0.2 * f, 1, 0.55, LISSE)
		end,
		mur = function(cf, f) -- la croix des deux sabres, une fleur au milieu
			sabre(fixe(cf), 1.05 * f, 0.42, 0.75, 1)
			sabre(fixe(cf), 1.05 * f, 0.46, -0.75, -1)
			fleur(fixe(cf * CFrame.new(0, 0, -0.06)), FLEUR, 0.36 * f, 0.6, 0.6)
		end,
		final = function(_c, haut, rayon)
			for k = 0, 2 do
				sabre(fixe(haut * CFrame.new(0, 0, -1 - 0.7 * k)), rayon * 1.25, 0.6 + 0.12 * k, k * PI2 / 6, if k % 2 == 0 then 1 else -1)
			end
			fleur(fixe(haut * CFrame.new(0, 0, -0.4)), FLEUR, rayon * 0.75, 1, 0.8)
		end,
		mouvement = sec, pouls = doux(1.3),
	})

	local FLAMME, TISON, OR_VIF = rgb(255, 96, 20), rgb(255, 176, 60), rgb(255, 232, 160)
	-- Deux ailes de plumes qui s'ouvrent de chaque côté, dans le plan du tir
	local function ailes(r: Repere, taille: number, duree: number, plumes: number)
		for cote = -1, 1, 2 do
			for k = 1, plumes do
				local q = k / plumes
				ajouter("Bloc", if k % 3 == 0 then OR_VIF elseif k % 3 == 1 then TISON else FLAMME, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
					local s = sortie(math.min(1, p * 2.4))
					local ang = (-0.35 + 1.45 * q) * s + 0.22 * math.sin(p * 9)
					local long = taille * (0.55 + 0.5 * math.sin(q * math.pi)) * s
					return CFrame.new(cote * taille * 0.12, 0, 0) * CFrame.Angles(0, 0, if cote == 1 then ang else math.pi - ang) * CFrame.new(long * 0.55, 0, 0), Vector3.new(long, taille * 0.13 * (1 - 0.6 * p), taille * 0.03), 0.08 + 0.92 * p ^ 2.4
				end)
			end
		end
	end
	S.Phoenix = style({
		a = FLAMME, b = OR_VIF, son = 0.93, particule = "feu", debris = { FLAMME, TISON, OR_VIF }, matiere = Enum.Material.Neon,
		canon = function(r, f)
			ailes(r, 0.8 * f, 0.26, 5)
		end,
		trajet = function(a, b, f)
			spirale(a, b, { TISON, FLAMME, OR_VIF }, 0.14 * f, 0.13 * f, 2, 0.35)
		end,
		mur = function(cf, f) -- une marque de flammes, deux petites ailes
			ailes(fixe(cf), 0.95 * f, 0.5, 5)
			piques(cf, { TISON, FLAMME }, 5, 0.7 * f, 0.1 * f, 0.4, 0.9, Enum.Material.Neon)
		end,
		final = function(c, haut, rayon) -- le phénix s'élève
			local debout = CFrame.new(c) * CFrame.Angles(0, hasard(0, PI2), 0)
			local debut = os.clock()
			ailes(function(): CFrame?
				return debout * CFrame.new(0, 1 + (os.clock() - debut) * 7, 0)
			end, rayon * 1.25, 1.1, 8)
			ajouter("Boule", OR_VIF, 1, fixe(debout), function(t: number, p: number): (CFrame, Vector3, number)
				return CFrame.new(0, 1 + t * 7, 0), Vector3.new(0.22, 0.5, 0.22) * rayon * (1 - 0.5 * p), 0.1 + 0.9 * p ^ 3
			end)
			anneau(fixe(haut), TISON, rayon * 0.4, rayon * 1.35, 0.4, 0.7, 24)
		end,
		mouvement = souple,
		pouls = function(m) -- des braises qui respirent
			return math.clamp(0.5 + 0.3 * math.sin(m * 1.8) + 0.35 * math.noise(m * 3, 2.7), 0, 1)
		end,
	})

	local AMETHYSTE, QUARTZ, VEINE = rgb(175, 80, 255), rgb(236, 205, 255), rgb(255, 200, 90)
	local ROCHE = rgb(62, 58, 72)
	S.Geode = style({
		a = AMETHYSTE, b = QUARTZ, son = 1.14, particule = "etoiles", debris = { ROCHE, AMETHYSTE, VEINE }, matiere = VERRE,
		canon = function(r, f) -- une couronne de cristaux
			for k = 1, 6 do
				local ang = k * PI2 / 6
				ajouter("Bloc", if k % 2 == 0 then QUARTZ else AMETHYSTE, 0.24, r, function(_: number, p: number): (CFrame, Vector3, number)
					local s = sortie(math.min(1, p * 2.4))
					return CFrame.Angles(0, 0, ang + 0.3 * p) * CFrame.new(0.34 * f * s, 0, -0.2 * f * s) * CFrame.Angles(0, 0.7, 0) * CFrame.Angles(math.pi / 4, 0, 0), Vector3.new(0.46 * s, 0.1, 0.1) * f, 0.1 + 0.9 * p ^ 2.5
				end)
			end
		end,
		trajet = function(a, b, f)
			spirale(a, b, { QUARTZ, AMETHYSTE }, 0.1 * f, 0.12 * f, 1, 0.4)
		end,
		mur = function(cf, f) -- le mur se fend d'or et des cristaux poussent dedans
			for k = 1, 5 do
				local ang = k * PI2 / 5 + hasard(-0.3, 0.3)
				local pli = ang + hasard(-0.7, 0.7)
				local x, y = math.cos(ang) * 0.34 * f, math.sin(ang) * 0.34 * f
				trait(fixe(cf), VEINE, x * 0.5, y * 0.5, 0.34 * f, ang, 0.035, 0.8, 0)
				trait(fixe(cf), VEINE, x + math.cos(pli) * 0.15 * f, y + math.sin(pli) * 0.15 * f, 0.3 * f, pli, 0.028, 0.9, 0)
			end
			piques(cf, { AMETHYSTE, QUARTZ, rgb(120, 50, 210) }, 6, 0.75 * f, 0.17 * f, 0.9, 0.8)
		end,
		final = function(_c, haut, rayon)
			piques(haut, { AMETHYSTE, QUARTZ, rgb(120, 50, 210) }, 14, rayon * 0.95, 1.1, 1.4, 1.1)
			eclats(haut, { ROCHE }, 8, 0.9, 24, 1.1, 0.9, { materiau = Enum.Material.Slate })
			anneau(fixe(haut), VEINE, rayon * 0.3, rayon * 1.2, 0.25, 0.8, 24)
		end,
		mouvement = sec, pouls = doux(1.1),
	})

	local VERT, CIEL, FANTOME, PIECE = rgb(70, 255, 150), rgb(70, 220, 255), rgb(255, 70, 160), rgb(255, 210, 70)
	local ARCADE = { VERT, CIEL, FANTOME, PIECE }
	local COEUR = { ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..." }
	-- Un dessin en gros pixels, qui s'allume case par case (`pas` : la taille d'un pixel)
	local function dessin(r: Repere, lignes: { string }, couleur: Color3, clair: Color3, pas: number, duree: number, monte: number)
		local large, haut = #lignes[1], #lignes
		for y, ligne in lignes do
			for x = 1, large do
				if string.sub(ligne, x, x) == "#" then
					local px, py = (x - (large + 1) / 2) * pas, ((haut + 1) / 2 - y) * pas
					local retard = hasard(0, 0.12)
					ajouter("Bloc", if y == 2 and x <= 3 then clair else couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
						local la = p >= retard and p < 1 - retard
						return CFrame.new(px, py + math.floor(p * 6) / 6 * monte, 0), Vector3.one * pas * 0.94, if la then 0.05 else 1
					end)
				end
			end
		end
	end
	-- Des cubes qui sautent de case en case : tout bouge par à-coups, comme sur une vieille borne
	local function cubes(r: Repere, taille: number, portee: number, nombre: number, duree: number)
		for k = 1, nombre do
			local ang = k * PI2 / nombre + hasard(-0.2, 0.2)
			ajouter("Bloc", ARCADE[k % #ARCADE + 1], duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local cran = math.floor(p * 6) / 5
				local d = portee * (0.25 + 0.75 * cran)
				local x = math.floor(math.cos(ang) * d / taille + 0.5) * taille
				local y = math.floor(math.sin(ang) * d / taille + 0.5) * taille
				return CFrame.new(x, y, 0), Vector3.one * taille * (1 - 0.6 * cran), 0.05
			end)
		end
	end
	S.PixelArcade = style({
		a = VERT, b = rgb(200, 255, 225), son = 1.2, particule = "electrique", debris = ARCADE, matiere = Enum.Material.Neon,
		canon = function(r, f)
			cubes(r, 0.11 * f, 0.62 * f, 10, 0.24)
		end,
		trajet = function(a, b, f) -- des pastilles alignées le long du tir
			local d = (b - a).Magnitude
			for k = 1, math.min(7, math.floor(d / 5)) do
				local point = CFrame.lookAt(a:Lerp(b, k / 8), b)
				ajouter("Bloc", if k % 2 == 0 then PIECE else CIEL, 0.16 + 0.05 * k, fixe(point), function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.identity, Vector3.one * 0.12 * f, if p > 0.92 then 1 else 0.05
				end)
			end
		end,
		mur = function(cf, f)
			cubes(fixe(cf), 0.16 * f, 0.9 * f, 12, 0.42)
			dessin(fixe(cf * CFrame.new(0, 0, -0.12)), COEUR, FANTOME, rgb(255, 215, 235), 0.09 * f, 0.6, 0.5 * f)
		end,
		final = function(c, haut, rayon)
			for k = 0, 2 do
				cubes(fixe(haut * CFrame.new(0, 0, -1.4 * k)), 1.1 - 0.2 * k, rayon * (1.25 - 0.25 * k), 16, 0.65 + 0.12 * k)
			end
			local debout = CFrame.new(c + Vector3.new(0, rayon * 0.35, 0)) * CFrame.Angles(0, hasard(0, PI2), 0)
			dessin(fixe(debout), COEUR, FANTOME, rgb(255, 215, 235), rayon * 0.12, 1.1, rayon * 0.5)
		end,
		mouvement = ressort,
		pouls = function(m) -- clignote par crans
			return math.floor((m * 1.6 % 1) * 4) / 3
		end,
	})

	local RUNE, GIVRE, FER = rgb(130, 195, 255), rgb(228, 243, 255), rgb(120, 128, 142)
	-- Trois coups de griffe parallèles, un peu courbés
	local function griffes(r: Repere, taille: number, duree: number, angle: number)
		for g = -1, 1 do
			for k = 1, 5 do
				local q = (k - 1) / 4
				local x = (q - 0.5) * 2
				ajouter("Bloc", if g == 0 then GIVRE else RUNE, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
					local arrive = math.clamp(p * 6 - q * 1.2 - math.abs(g) * 0.4, 0, 1)
					local gros = (1.05 - x * x) * arrive * (1 - 0.6 * p)
					local long = taille * (if g == 0 then 0.5 else 0.42)
					return CFrame.Angles(0, 0, angle) * CFrame.new(x * taille * (if g == 0 then 1 else 0.84), g * taille * 0.32 + taille * 0.14 * (1 - x * x), 0) * CFrame.Angles(0, 0, -0.28 * x), Vector3.new(long, taille * 0.11 * gros, taille * 0.03), if arrive <= 0 then 1 else 0.05 + 0.95 * p ^ 2.4
				end)
			end
		end
	end
	-- Une rune : un fût et une ou deux branches
	local function rune(r: Repere, x: number, y: number, taille: number, duree: number, sorte: number)
		trait(r, GIVRE, x, y, taille, math.pi / 2, taille * 0.1, duree, 0)
		if sorte % 3 == 0 then
			trait(r, RUNE, x - taille * 0.14, y + taille * 0.36, taille * 0.4, 0.8, taille * 0.09, duree, 0)
			trait(r, RUNE, x + taille * 0.14, y + taille * 0.36, taille * 0.4, -0.8, taille * 0.09, duree, 0)
		elseif sorte % 3 == 1 then
			trait(r, RUNE, x + taille * 0.16, y + taille * 0.3, taille * 0.45, -0.7, taille * 0.09, duree, 0)
			trait(r, RUNE, x + taille * 0.16, y + taille * 0.02, taille * 0.45, -0.7, taille * 0.09, duree, 0)
		else
			trait(r, RUNE, x, y, taille * 0.6, 0.6, taille * 0.09, duree, 0)
		end
	end
	S.Fenrir = style({
		a = RUNE, b = GIVRE, son = 0.86, particule = "neige", debris = { FER, rgb(78, 54, 40), GIVRE }, matiere = METAL,
		canon = function(r, f)
			griffes(r, 0.55 * f, 0.26, -0.7)
		end,
		trajet = function(a, b, f)
			local d = (b - a).Magnitude
			for k = 1, math.min(3, math.floor(d / 10)) do
				rune(fixe(CFrame.lookAt(a:Lerp(b, k / 4), b)), 0, 0, 0.42 * f, 0.4 + 0.08 * k, k)
			end
		end,
		mur = function(cf, f)
			griffes(fixe(cf), 0.95 * f, 0.6, -0.75)
			piques(cf, { GIVRE, RUNE }, 4, 0.5 * f, 0.1 * f, 0.6, 1)
		end,
		final = function(_c, haut, rayon) -- un cercle de runes, et la griffure du loup au milieu
			for k = 1, 6 do
				rune(fixe(haut * CFrame.new(0, 0, -0.5) * CFrame.Angles(0, 0, k * PI2 / 6)), 0, rayon * 0.95, rayon * 0.4, 1.1, k)
			end
			anneau(fixe(haut), RUNE, rayon * 0.5, rayon * 1.25, 0.22, 0.9, 28, 0, 0.4)
			griffes(fixe(haut * CFrame.new(0, 0, -1.2)), rayon * 1.05, 0.8, -0.7)
			eclats(haut, { FER }, 8, 0.45, 26, 1, 0.9, { materiau = METAL })
		end,
		mouvement = nerveux, pouls = doux(0.9),
	})

	return S
end

return StylesCollection
