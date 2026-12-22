--!strict
-- 🎆 LES EFFETS DE TIR DES 11 AUTRES SKINS (complète EffetsSkins.luau, même principe)
--
--   Desert      sable soufflé, douilles, impact de poussière
--   Foret       feuilles qui tourbillonnent, lianes de lumière verte
--   Toxique     acide : gouttes, bulles et flaque à l'impact
--   Graffiti    jets de peinture de toutes les couleurs, taches sur les murs
--   Givre       cristaux de glace qui poussent à l'impact
--   Circuit     arcs électriques et impulsions qui suivent des angles droits
--   Sakura      pétales, fleur à cinq pétales à l'impact
--   Vapeur      jets de vapeur, engrenages de cuivre
--   Cosmos      mini trou noir, étoiles, balle qui courbe la lumière
--   Abysses     bulles, ondes sonar, tentacules de lumière
--   Celeste     ailes de lumière, halo, rayon doré qui tombe du ciel
--
-- `o` contient les outils de dessin d'EffetsSkins (anneau, jet, éclats, particules…).

local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local PI2 = 2 * math.pi

type Repere = () -> CFrame?
export type Style = {
	couleurs: { Color3 },
	son: number,
	tir: (r: Repere, cf: CFrame, f: number, cle: any) -> (),
	balle: (a: Vector3, b: Vector3, f: number, leger: boolean) -> (),
	impact: (cf: CFrame, f: number, leger: boolean) -> (),
	explosion: (centre: Vector3, rayon: number) -> (),
	recharge: (r: Repere, cf: CFrame, etape: string) -> (),
	mouvement: (t: number, f: number, cote: number) -> CFrame,
	lumieres: (neon: Color3, maintenant: number, eclat: number) -> Color3,
	trainee: { string },
}

local StylesPlus = {}

local PEINTURES = { rgb(242, 13, 71), rgb(5, 140, 242), rgb(255, 158, 5), rgb(26, 217, 77), rgb(140, 20, 242), rgb(255, 245, 235) }
local FEUILLES = { rgb(120, 200, 60), rgb(70, 150, 45), rgb(180, 220, 80) }
local PETALES = { rgb(255, 175, 200), rgb(255, 130, 170), rgb(255, 225, 235) }
local ETOILES = { rgb(170, 110, 255), rgb(255, 245, 255), rgb(90, 160, 255), rgb(255, 120, 220) }

StylesPlus.PALETTES = { Graffiti = PEINTURES, Foret = FEUILLES, Sakura = PETALES, Cosmos = ETOILES } :: { [string]: { Color3 } }

function StylesPlus.creer(o: any): { [string]: Style }
	local ajouter, fixe, sortie, hasard, emettre = o.ajouter, o.fixe, o.sortie, o.hasard, o.emettre
	local coeur, etoile, anneau, jet, eclats = o.coeur, o.etoile, o.anneau, o.jet, o.eclats
	local rayonDroit, projectile = o.rayonDroit, o.projectile
	local ID = CFrame.identity
	local LISSE = Enum.Material.SmoothPlastic

	local function versHaut(c: Vector3): CFrame
		return CFrame.lookAt(c, c + Vector3.yAxis, Vector3.xAxis)
	end
	local function parmi(liste: { Color3 }): Color3
		return liste[math.random(1, #liste)]
	end

	-- Petites plaques (feuilles, pétales) qui s'envolent en tourbillonnant
	local function envol(cf: CFrame, liste: { Color3 }, nombre: number, taille: number, vitesse: number, duree: number, ouverture: number)
		for _ = 1, nombre do
			local d = cf.LookVector + Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1)) * ouverture
			local v = (if d.Magnitude > 0.05 then d.Unit else cf.LookVector) * vitesse * hasard(0.5, 1.2)
			local phase, tour, t0 = hasard(0, PI2), hasard(4, 9), taille * hasard(0.7, 1.3)
			local p0 = cf.Position
			ajouter("Bloc", parmi(liste), duree * hasard(0.7, 1.25), fixe(ID), function(t: number, p: number): (CFrame, Vector3, number)
				-- freinées par l'air, puis elles planent
				local av = v * (1 - math.exp(-4 * t)) / 4
				local position = p0 + av + Vector3.new(math.sin(phase + t * 5) * 0.2 * t, -1.6 * t * t, math.cos(phase + t * 5) * 0.2 * t)
				return CFrame.new(position) * CFrame.Angles(phase + tour * t, phase * 2 + tour * 0.7 * t, 0), Vector3.new(t0, 0.02, t0 * 0.6), p ^ 3
			end, LISSE)
		end
	end

	-- Trajet brisé (électricité) entre deux points
	local function eclair(a: Vector3, b: Vector3, couleur: Color3, epaisseur: number, ecart: number, morceaux: number, duree: number)
		local distance = (b - a).Magnitude
		if distance < 0.4 then
			return
		end
		local cf = CFrame.lookAt(a, b)
		local precedent = a
		for k = 1, morceaux do
			local e = if k == morceaux then 0 else ecart
			local point = (cf * CFrame.new(hasard(-e, e), hasard(-e, e), -distance * k / morceaux)).Position
			rayonDroit(precedent, point, couleur, epaisseur, duree * hasard(0.7, 1.2))
			precedent = point
		end
	end

	-- Boules qui suivent une hélice le long du trajet
	local function helice(a: Vector3, b: Vector3, liste: { Color3 }, taille: number, rayon: number, brins: number, pas: number, duree: number)
		local distance = (b - a).Magnitude
		if distance < 3 then
			return
		end
		local cf = CFrame.lookAt(a, b)
		local n = math.min(9, math.floor(distance / pas))
		for brin = 1, brins do
			for k = 1, n do
				local d = distance * k / (n + 1)
				local angle = k * 1.1 + brin * PI2 / brins
				local retard = d / 1000
				ajouter("Boule", liste[(k + brin) % #liste + 1], duree + retard, fixe(cf), function(t: number, _: number): (CFrame, Vector3, number)
					if t < retard then
						return CFrame.new(0, 0, -d), Vector3.zero, 1
					end
					local q = math.clamp((t - retard) / duree, 0, 1)
					return CFrame.Angles(0, 0, angle + q * 2) * CFrame.new(rayon * (0.5 + q), 0, -d), Vector3.one * taille * (1 - q), q ^ 2
				end)
			end
		end
	end

	-- Disque posé contre une surface (flaque, tache)
	local function tache(cf: CFrame, couleur: Color3, rayon: number, duree: number, materiau: Enum.Material?)
		ajouter("Cylindre", couleur, duree, fixe(cf), function(t: number, p: number): (CFrame, Vector3, number)
			local d = 2 * rayon * sortie(math.min(1, t / 0.12))
			return CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.03, d, d), 0.05 + 0.95 * p ^ 4
		end, materiau or LISSE)
	end

	-- Piques qui poussent depuis un point (glace, cristaux)
	local function piques(cf: CFrame, liste: { Color3 }, nombre: number, longueur: number, epaisseur: number, duree: number, ouverture: number, materiau: Enum.Material?)
		for k = 1, nombre do
			local angle = k * PI2 / nombre + hasard(-0.3, 0.3)
			local incline = hasard(0.25, 1) * ouverture
			local l = longueur * hasard(0.55, 1.15)
			ajouter("Bloc", parmi(liste), duree * hasard(0.85, 1.15), fixe(cf * CFrame.Angles(0, 0, angle) * CFrame.Angles(0, incline, 0)), function(t: number, p: number): (CFrame, Vector3, number)
				local h = l * sortie(math.min(1, t / 0.1))
				local e = epaisseur * (1 - 0.5 * p)
				return CFrame.new(0, 0, -h / 2) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(e, e, h), 0.15 + 0.85 * p ^ 4
			end, materiau or Enum.Material.Glass)
		end
	end

	-- Engrenage : un anneau et ses dents, qui tourne
	local function engrenage(r: Repere, couleur: Color3, rayon: number, dents: number, epaisseur: number, duree: number, tour: number, avance: number?)
		anneau(r, couleur, rayon * 0.55, rayon * 0.8, epaisseur, duree, 14, avance, tour)
		for k = 1, dents do
			local angle = k * PI2 / dents
			ajouter("Bloc", couleur, duree, r, function(_: number, p: number): (CFrame, Vector3, number)
				local s = sortie(p)
				local ray = rayon * (0.6 + 0.4 * s)
				return CFrame.new(0, 0, -(avance or 0) * s) * CFrame.Angles(0, 0, angle + tour * s) * CFrame.new(ray, 0, 0),
					Vector3.new(rayon * 0.22, rayon * 0.2, epaisseur) * (1 - 0.6 * p), 0.05 + 0.95 * p ^ 2
			end)
		end
	end

	-- Bulles qui montent en se dandinant
	local function bulles(centre: Vector3, liste: { Color3 }, nombre: number, taille: number, etendue: number, montee: number, duree: number)
		for _ = 1, nombre do
			local depart = centre + Vector3.new(hasard(-1, 1), hasard(-0.5, 0.8), hasard(-1, 1)) * etendue
			local phase, t0 = hasard(0, PI2), taille * hasard(0.4, 1.2)
			ajouter("Boule", parmi(liste), duree * hasard(0.6, 1.2), fixe(CFrame.new(depart)), function(t: number, p: number): (CFrame, Vector3, number)
				local eclate = math.clamp((p - 0.85) / 0.15, 0, 1)
				return CFrame.new(math.sin(phase + t * 6) * taille, montee * t, math.cos(phase + t * 5) * taille), Vector3.one * t0 * (0.5 + 0.5 * sortie(p) + eclate * 0.6), 0.35 + 0.65 * eclate
			end, Enum.Material.Glass)
		end
	end

	-- Sphère de morceaux lancés dans toutes les directions
	local function partout(c: Vector3): CFrame
		local d = Vector3.new(hasard(-1, 1), hasard(-1, 1), hasard(-1, 1))
		return CFrame.lookAt(c, c + (if d.Magnitude > 0.05 then d.Unit else Vector3.yAxis))
	end

	local S: { [string]: Style } = {}
	local CALME = function(neon: Color3, maintenant: number, eclat: number): Color3
		return neon:Lerp(BLANC, 0.12 + 0.12 * math.sin(maintenant * 2)):Lerp(BLANC, eclat * 0.8)
	end

	----------------------------------------------------------------------------
	local SABLE, SABLE_CLAIR = rgb(214, 170, 105), rgb(245, 215, 160)
	S.Desert = {
		couleurs = { rgb(255, 190, 90), SABLE_CLAIR },
		son = 0.98,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, rgb(255, 235, 200), 0.24 * f, 0.06)
			jet(r, rgb(255, 185, 90), 1.3 * f, 0.13 * f, 0.08)
			anneau(r, SABLE_CLAIR, 0.12 * f, 0.75 * f, 0.05 * f, 0.2, 12, 0.5 * f)
			emettre("sable", cf, 6 * f)
			eclats(cf * CFrame.new(0.25, 0, 1.9) * CFrame.Angles(math.rad(35), math.rad(-85), 0), { rgb(205, 160, 70) }, 1, 0.16, 9, 0.7, 0.15, { materiau = Enum.Material.Metal })
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, SABLE, 0.1 * f, if leger then 0.1 else 0.28, 0.6)
			projectile(a, b, rgb(255, 220, 150), 0.09 * f, 10, 1250)
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("sable", cf, if leger then 2 else 10 * f)
			eclats(cf, { SABLE, SABLE_CLAIR, rgb(150, 110, 65) }, if leger then 2 else 8, 0.15, 11, 0.55, 0.9, { materiau = Enum.Material.Slate })
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			emettre("sable", haut, 60, true)
			emettre("etincelles", haut, 24, true)
			-- tornade de sable
			for k = 1, 30 do
				local h, ang = k / 30, k * 0.9
				ajouter("Bloc", if k % 2 == 0 then SABLE else SABLE_CLAIR, 0.95, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
					local s = sortie(p)
					return CFrame.Angles(0, ang + p * 9, 0) * CFrame.new(rayon * (0.15 + 0.5 * h) * s, rayon * 1.4 * h * s, 0), Vector3.new(0.25, 0.5, 1.6) * (1 - p), 0.2 + 0.8 * p ^ 2
				end, Enum.Material.Sand)
			end
			eclats(haut, { SABLE, rgb(150, 110, 65) }, 18, 0.6, rayon * 2.4, 1, 1, { materiau = Enum.Material.Slate })
		end,
		recharge = function(_r: Repere, cf: CFrame, etape: string)
			emettre("sable", cf, if etape == "insertion" then 6 else 2)
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame
			local x = math.exp(-11 * t)
			return CFrame.new(0, 0, 0.07 * f * x * math.cos(t * 34)) * CFrame.Angles(0.03 * f * x, 0, 0.025 * cote * f * x)
		end,
		lumieres = CALME,
		trainee = { "sable" },
	}

	----------------------------------------------------------------------------
	local VERT, VERT_CLAIR = rgb(130, 255, 80), rgb(215, 255, 160)
	S.Foret = {
		couleurs = { VERT, VERT_CLAIR },
		son = 0.99,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, VERT_CLAIR, 0.24 * f, 0.08)
			for k = 0, 2 do -- vrilles qui s'enroulent vers l'avant
				local dec = k * PI2 / 3
				for m = 1, 4 do
					ajouter("Bloc", if m % 2 == 0 then VERT else rgb(80, 180, 50), 0.2, r, function(_: number, p: number): (CFrame, Vector3, number)
						local s = sortie(p)
						return CFrame.Angles(0, 0, dec + m * 0.6 + s * 2) * CFrame.new(0.2 * f * (0.3 + s), 0, -0.22 * m * f * s), Vector3.new(0.04, 0.04, 0.26) * f * (1 - p), p ^ 2
					end)
				end
			end
			envol(cf, FEUILLES, math.floor(4 * f), 0.16 * f, 9, 0.7, 0.6)
			emettre("spores", cf, 4 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, VERT, 0.07 * f, if leger then 0.1 else 0.2, 0.3)
			projectile(a, b, VERT_CLAIR, 0.08 * f, 9, 1050)
			if not leger then
				local distance = (b - a).Magnitude
				for k = 1, math.min(5, math.floor(distance / 10)) do
					envol(CFrame.lookAt(a:Lerp(b, k / 6), b), FEUILLES, 1, 0.16, 3, 0.8, 1)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("spores", cf, if leger then 2 else 8 * f)
			envol(cf, FEUILLES, if leger then 1 else math.floor(6 * f), 0.2, 8, 0.9, 0.9)
			if not leger then -- racines qui poussent sur la surface
				for k = 1, 5 do
					local a = k * PI2 / 5 + hasard(-0.4, 0.4)
					ajouter("Bloc", rgb(70, 140, 45), 0.8, fixe(cf * CFrame.Angles(0, 0, a)), function(t: number, p: number): (CFrame, Vector3, number)
						local l = 0.7 * f * sortie(math.min(1, t / 0.2))
						return CFrame.new(l / 2, 0, 0) * CFrame.Angles(0, 0, 0.15), Vector3.new(l, 0.07 * f * (1 - p), 0.05), p ^ 4
					end, LISSE)
				end
			end
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			envol(haut, FEUILLES, 40, 0.7, rayon * 3.5, 1.6, 1.1)
			emettre("spores", haut, 45, true)
			for k = 1, 8 do -- ronces géantes qui jaillissent du sol
				piques(haut * CFrame.Angles(0, 0, k * PI2 / 8) * CFrame.new(rayon * 0.4, 0, 0), { rgb(60, 120, 40), rgb(95, 165, 55) }, 2, rayon * 0.8, 0.35, 1, 0.6, LISSE)
			end
			anneau(fixe(haut), VERT, 1, rayon * 1.1, 0.35, 0.45, 20)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			envol(cf, FEUILLES, if etape == "insertion" then 5 else 3, 0.09, 2, 0.5, 1)
			if etape == "insertion" then
				anneau(r, VERT, 0.1, 0.4, 0.02, 0.25, 12)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame
			local x = math.exp(-7 * t)
			return CFrame.new(0, 0, 0.04 * f * x) * CFrame.Angles(0.02 * f * x * math.sin(t * 14), 0, 0.06 * cote * f * x * math.cos(t * 9))
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3
			return neon:Lerp(rgb(220, 255, 120), 0.35 + 0.35 * math.sin(maintenant * 1.3)):Lerp(BLANC, eclat * 0.8)
		end,
		trainee = { "spores" },
	}

	----------------------------------------------------------------------------
	local ACIDE, ACIDE_CLAIR = rgb(150, 255, 20), rgb(220, 255, 130)
	S.Toxique = {
		couleurs = { ACIDE, ACIDE_CLAIR },
		son = 0.96,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, ACIDE_CLAIR, 0.3 * f, 0.09)
			jet(r, ACIDE, 1.2 * f, 0.16 * f, 0.1)
			emettre("acide", cf, 6 * f)
			for _ = 1, math.floor(4 * f) do -- crachat de gouttes
				eclats(cf, { ACIDE, ACIDE_CLAIR }, 1, 0.1 * f, 11, 0.4, 0.35, { cube = true, gravite = 30 })
			end
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, rgb(90, 200, 10), 0.13 * f, if leger then 0.12 else 0.28, 0.4)
			projectile(a, b, ACIDE_CLAIR, 0.13 * f, 5, 850)
			if not leger then -- gouttes qui tombent du trajet
				local distance = (b - a).Magnitude
				for k = 1, math.min(6, math.floor(distance / 8)) do
					local p0 = a:Lerp(b, (k + hasard(-0.3, 0.3)) / 7)
					ajouter("Boule", ACIDE, hasard(0.35, 0.6), fixe(CFrame.new(p0)), function(t: number, p: number): (CFrame, Vector3, number)
						return CFrame.new(0, -14 * t * t, 0), Vector3.one * 0.13 * f * (1 - p * 0.6), p ^ 3
					end)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			tache(cf, rgb(120, 220, 15), (if leger then 0.25 else 0.55) * f, if leger then 0.4 else 1.1, Enum.Material.Neon)
			emettre("acide", cf, if leger then 2 else 5 * f)
			if not leger then
				for _ = 1, 3 do -- coulures
					local x = hasard(-0.4, 0.4) * f
					ajouter("Bloc", ACIDE, 1.1, fixe(cf), function(_: number, p: number): (CFrame, Vector3, number)
						local l = 0.9 * f * sortie(p)
						return CFrame.new(x, -l / 2, -0.01), Vector3.new(0.1 * f, l, 0.03), p ^ 3
					end)
				end
				bulles(cf.Position + cf.LookVector * 0.1, { ACIDE, ACIDE_CLAIR }, 4, 0.14 * f, 0.4 * f, 0.8, 0.8)
			end
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			tache(haut, ACIDE, rayon * 0.9, 1.6, Enum.Material.Neon)
			emettre("acide", haut, 50, true)
			bulles(c, { ACIDE, ACIDE_CLAIR, rgb(70, 160, 10) }, 26, 1.1, rayon * 0.7, 6, 1.3)
			eclats(haut, { ACIDE, ACIDE_CLAIR }, 26, 0.5, rayon * 2.4, 1.1, 0.9, { cube = true, gravite = 42 })
		end,
		recharge = function(_r: Repere, cf: CFrame, etape: string)
			emettre("acide", cf, if etape == "insertion" then 7 else 3)
			if etape == "insertion" then
				bulles(cf.Position, { ACIDE, ACIDE_CLAIR }, 6, 0.06, 0.15, 0.7, 0.5)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- l'arme a un haut-le-cœur
			local x = math.exp(-5 * t)
			return CFrame.new(0.015 * cote * f * x * math.sin(t * 24), 0, 0.05 * f * math.exp(-14 * t)) * CFrame.Angles(0.03 * f * x * math.sin(t * 20), 0, 0.05 * f * cote * x * math.cos(t * 17))
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3
			local b = math.max(0, math.sin(maintenant * 3.1) * math.sin(maintenant * 1.7))
			return neon:Lerp(rgb(60, 130, 0), 0.4 * b):Lerp(rgb(240, 255, 190), eclat)
		end,
		trainee = { "acide" },
	}

	----------------------------------------------------------------------------
	S.Graffiti = {
		couleurs = { rgb(255, 60, 120), rgb(5, 160, 255) },
		son = 1.04,
		tir = function(r: Repere, cf: CFrame, f: number)
			local depart = math.random(1, #PEINTURES)
			for k = 1, 6 do -- jets de bombe de peinture en couronne
				jet(r, PEINTURES[(depart + k) % #PEINTURES + 1], hasard(0.6, 1.1) * f, 0.13 * f, 0.13, CFrame.Angles(0, 0, k * PI2 / 6) * CFrame.Angles(0, math.rad(26), 0))
			end
			coeur(r, PEINTURES[depart], 0.3 * f, 0.1)
			eclats(cf, PEINTURES, math.floor(6 * f), 0.1 * f, 12, 0.45, 0.6, { cube = true, gravite = 35, materiau = LISSE })
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			local c1 = parmi(PEINTURES)
			rayonDroit(a, b, c1, 0.14 * f, if leger then 0.14 else 0.32, 0.1)
			projectile(a, b, BLANC, 0.08 * f, 8, 1000)
			if not leger then
				helice(a, b, PEINTURES, 0.17 * f, 0.22 * f, 1, 6, 0.3)
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			local couleur = parmi(PEINTURES)
			tache(cf, couleur, (if leger then 0.25 else 0.5) * f, if leger then 0.6 else 2.2)
			for _ = 1, if leger then 2 else 7 do -- éclaboussures autour
				local ang, d = hasard(0, PI2), hasard(0.4, 1) * f
				tache(cf * CFrame.new(math.cos(ang) * d, math.sin(ang) * d, 0), couleur, hasard(0.06, 0.2) * f, if leger then 0.6 else hasard(1.4, 2.2))
			end
			if not leger then
				eclats(cf, { couleur, BLANC }, 5, 0.13, 9, 0.45, 0.9, { cube = true, materiau = LISSE })
			end
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			for k = 1, 14 do -- grosses taches au sol
				local ang, d = k * 2.4, rayon * math.sqrt(k / 14) * 0.9
				tache(haut * CFrame.new(math.cos(ang) * d, math.sin(ang) * d, 0.02 * k), PEINTURES[k % #PEINTURES + 1], hasard(0.12, 0.3) * rayon, 2)
			end
			for _ = 1, 46 do
				eclats(partout(c), PEINTURES, 1, hasard(0.3, 0.8), rayon * 2.6, 1.1, 0.2, { cube = true, gravite = 40, materiau = LISSE })
			end
			for k, couleur in PEINTURES do
				anneau(fixe(haut * CFrame.new(0, 0, -0.3 * k)), couleur, 0.5, rayon * (0.5 + 0.12 * k), 0.35, 0.35 + 0.05 * k, 18)
			end
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			eclats(cf, PEINTURES, if etape == "insertion" then 9 else 4, 0.05, 2.5, 0.4, 0.9, { cube = true, gravite = 8, materiau = LISSE })
			if etape == "insertion" then
				anneau(r, parmi(PEINTURES), 0.08, 0.4, 0.05, 0.25, 12)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- petit rebond joueur
			local x = math.exp(-8 * t)
			return CFrame.new(0, 0.03 * f * x * math.abs(math.sin(t * 13)), 0.03 * f * x) * CFrame.Angles(0, 0, 0.1 * f * cote * x * math.sin(t * 13))
		end,
		lumieres = function(_neon: Color3, maintenant: number, eclat: number): Color3
			return Color3.fromHSV((maintenant * 0.12) % 1, 0.85, 1):Lerp(BLANC, eclat * 0.8)
		end,
		trainee = { "etincelles" },
	}

	----------------------------------------------------------------------------
	local GLACE, GLACE_CLAIR = rgb(130, 220, 255), rgb(230, 248, 255)
	local GLACES = { GLACE, GLACE_CLAIR, rgb(170, 235, 255) }
	S.Givre = {
		couleurs = { GLACE, GLACE_CLAIR },
		son = 1.05,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, GLACE_CLAIR, 0.24 * f, 0.08)
			-- flocon : six branches, chacune avec deux barbes
			for k = 1, 6 do
				local ang = k * PI2 / 6
				local function branche(dist: number, long: number, inc: number)
					ajouter("Bloc", GLACE_CLAIR, 0.18, r, function(_: number, p: number): (CFrame, Vector3, number)
						local s = sortie(p)
						return CFrame.new(0, 0, -0.25 * f * s) * CFrame.Angles(0, 0, ang + 0.4 * s) * CFrame.new(dist * f * s, 0, 0) * CFrame.Angles(0, 0, inc), Vector3.new(long * f * s, 0.03 * f, 0.03 * f), 0.05 + 0.95 * p ^ 2
					end)
				end
				branche(0.3, 0.6, 0)
				branche(0.42, 0.2, 0.9)
				branche(0.42, 0.2, -0.9)
			end
			emettre("neige", cf, 6 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, GLACE, 0.1 * f, if leger then 0.12 else 0.35, 0.25)
			rayonDroit(a, b, BLANC, 0.035 * f, 0.14)
			if not leger then
				local distance = (b - a).Magnitude
				for k = 1, math.min(4, math.floor(distance / 12)) do
					emettre("neige", CFrame.new(a:Lerp(b, k / 5)), 2)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			piques(cf, GLACES, if leger then 2 else 7, 0.75 * f, 0.13 * f, if leger then 0.4 else 1.1, 1.05)
			emettre("neige", cf, if leger then 2 else 7 * f)
			if not leger then
				tache(cf, GLACE_CLAIR, 0.45 * f, 1.1, Enum.Material.Glass)
			end
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			piques(haut, GLACES, 20, rayon * 1.1, 0.9, 1.4, 1.35)
			emettre("neige", haut, 70, true)
			anneau(fixe(haut), GLACE_CLAIR, 1, rayon * 1.2, 0.4, 0.4, 24)
			eclats(haut, GLACES, 26, 0.5, rayon * 2.6, 1.1, 1.1, { materiau = Enum.Material.Glass })
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			emettre("neige", cf, if etape == "insertion" then 9 else 4)
			if etape == "insertion" then
				etoile(r, GLACE_CLAIR, 0.45, 6, 0.22, 0.3, 0.025)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- sec et net, comme la glace qui craque
			local x = math.exp(-20 * t)
			return CFrame.new(0, 0, 0.08 * f * x) * CFrame.Angles(0.02 * f * x * math.cos(t * 80), 0, 0.03 * cote * f * x)
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3
			return neon:Lerp(BLANC, 0.25 + 0.25 * math.sin(maintenant * 1.1)):Lerp(BLANC, eclat)
		end,
		trainee = { "neige" },
	}

	----------------------------------------------------------------------------
	local CIRC, CIRC_CLAIR = rgb(40, 255, 170), rgb(190, 255, 230)
	S.Circuit = {
		couleurs = { CIRC, CIRC_CLAIR },
		son = 1.05,
		tir = function(r: Repere, cf: CFrame, f: number)
			anneau(r, CIRC, 0.15 * f, 0.5 * f, 0.03 * f, 0.14, 8, 0.4 * f)
			coeur(r, CIRC_CLAIR, 0.2 * f, 0.06)
			for _ = 1, 4 do -- petites pistes à angle droit autour du canon
				local ang = math.floor(hasard(0, 8)) * math.pi / 4
				local l1, l2 = hasard(0.2, 0.45) * f, hasard(0.15, 0.35) * f
				ajouter("Bloc", CIRC, 0.16, r, function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.Angles(0, 0, ang) * CFrame.new(0.12 * f + l1 / 2, 0, 0), Vector3.new(l1 * sortie(p), 0.025 * f, 0.025 * f), p ^ 2
				end)
				ajouter("Bloc", CIRC_CLAIR, 0.2, r, function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.Angles(0, 0, ang) * CFrame.new(0.12 * f + l1, 0, -l2 / 2), Vector3.new(0.025 * f, 0.025 * f, l2 * sortie(p)), p ^ 2
				end)
			end
			emettre("electrique", cf, 5 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			local distance = (b - a).Magnitude
			eclair(a, b, CIRC, 0.05 * f, math.min(0.35, distance * 0.01) * f, if leger then 3 else 8, 0.16)
			rayonDroit(a, b, CIRC_CLAIR, 0.04 * f, 0.1)
			if leger or distance < 6 then
				return
			end
			-- paquets de données qui filent le long du tir
			local cf = CFrame.lookAt(a, b)
			for k = 1, 5 do
				local retard = k * 0.018
				ajouter("Bloc", if k % 2 == 0 then CIRC else BLANC, distance / 700 + retard, fixe(cf), function(t: number, _: number): (CFrame, Vector3, number)
					local d = math.clamp((t - retard) * 700, 0, distance)
					return CFrame.new(0, 0, -d) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(0.13, 0.13, 0.5) * f, if t < retard then 1 else 0
				end)
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("electrique", cf, if leger then 2 else 8 * f)
			if leger then
				return
			end
			for k = 1, 6 do -- la surface se couvre de pistes
				local ang = k * math.pi / 3
				local p1 = (cf * CFrame.new(math.cos(ang) * 0.3 * f, math.sin(ang) * 0.3 * f, -0.02)).Position
				local p2 = (cf * CFrame.new(math.cos(ang) * 0.3 * f + hasard(-0.5, 0.5) * f, math.sin(ang) * 0.3 * f + hasard(-0.5, 0.5) * f, -0.02)).Position
				rayonDroit(cf.Position, p1, CIRC, 0.05 * f, 0.5)
				rayonDroit(p1, p2, CIRC_CLAIR, 0.04 * f, 0.4)
			end
			anneau(fixe(cf * CFrame.new(0, 0, -0.04)), CIRC, 0.1, 0.6 * f, 0.04, 0.3, 8)
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			for k = 1, 14 do
				local bout = c + partout(c).LookVector * rayon * hasard(0.7, 1.1)
				eclair(c, bout, if k % 3 == 0 then BLANC else CIRC, 0.22, rayon * 0.12, 5, 0.4)
			end
			for k = 1, 3 do
				anneau(fixe(haut * CFrame.new(0, 0, -k)), CIRC, 1, rayon * (0.6 + 0.2 * k), 0.3, 0.3 + 0.1 * k, 8)
			end
			emettre("electrique", haut, 60, true)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			emettre("electrique", cf, if etape == "insertion" then 9 else 3)
			if etape == "insertion" then
				anneau(r, CIRC, 0.1, 0.4, 0.02, 0.2, 8)
				for _ = 1, 3 do
					local p = cf.Position + Vector3.new(hasard(-0.3, 0.3), hasard(-0.2, 0.4), hasard(-0.3, 0.3))
					eclair(cf.Position, p, CIRC_CLAIR, 0.015, 0.05, 3, 0.18)
				end
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- décharge : vibration très rapide
			local x = math.exp(-16 * t)
			return CFrame.new(0.01 * f * x * math.sin(t * 190), 0.01 * f * x * math.sin(t * 150), 0.04 * f * x) * CFrame.Angles(0, 0, 0.02 * cote * f * x)
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3 -- clignote comme des données
			local bloc = math.floor(maintenant * 9)
			local actif = math.noise(bloc * 0.77, 4.2) > 0.05
			return neon:Lerp(if actif then CIRC_CLAIR else rgb(10, 120, 80), 0.45):Lerp(BLANC, eclat)
		end,
		trainee = { "electrique" },
	}

	----------------------------------------------------------------------------
	local ROSE, ROSE_CLAIR = rgb(255, 130, 170), rgb(255, 220, 230)
	-- une fleur de cerisier : cinq pétales échancrés
	local function fleur(r: Repere, rayon: number, duree: number, tour: number)
		for k = 1, 5 do
			for cote = -1, 1, 2 do
				ajouter("Bloc", if cote == 1 then ROSE_CLAIR else rgb(255, 170, 198), duree, r, function(t: number, p: number): (CFrame, Vector3, number)
					local s = sortie(math.min(1, t / (duree * 0.4)))
					return CFrame.Angles(0, 0, k * PI2 / 5 + tour * p) * CFrame.new(rayon * 0.55 * s, rayon * 0.1 * cote * s, 0) * CFrame.Angles(0, 0, 0.16 * cote),
						Vector3.new(rayon * 0.72, rayon * 0.44, 0.025) * s, p ^ 3
				end, Enum.Material.Neon)
			end
		end
		coeur(r, rgb(255, 230, 130), rayon * 0.35, duree)
	end
	S.Sakura = {
		couleurs = { ROSE, ROSE_CLAIR },
		son = 1.02,
		tir = function(r: Repere, cf: CFrame, f: number)
			fleur(r, 0.5 * f, 0.18, 0.8)
			envol(cf, PETALES, math.floor(5 * f), 0.14 * f, 9, 0.9, 0.55)
			emettre("petales", cf, 4 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, ROSE, 0.09 * f, if leger then 0.12 else 0.26, 0.25)
			rayonDroit(a, b, BLANC, 0.03 * f, 0.12)
			if not leger then -- le vent emporte des pétales
				local distance = (b - a).Magnitude
				for k = 1, math.min(6, math.floor(distance / 8)) do
					envol(CFrame.lookAt(a:Lerp(b, k / 7), b), PETALES, 1, 0.18, 5, 1.1, 0.8)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			if leger then
				envol(cf, PETALES, 2, 0.14, 6, 0.6, 0.8)
				return
			end
			fleur(fixe(cf * CFrame.new(0, 0, -0.04)), 0.6 * f, 0.7, 0.5)
			envol(cf, PETALES, math.floor(6 * f), 0.18, 8, 1, 0.9)
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			fleur(fixe(haut), rayon * 1.05, 1, 0.9)
			envol(haut, PETALES, 60, 0.6, rayon * 4, 2, 1.2)
			anneau(fixe(haut), ROSE, 1, rayon * 1.2, 0.3, 0.5, 24)
			emettre("petales", haut, 50, true)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			envol(cf, PETALES, if etape == "insertion" then 8 else 4, 0.08, 2.2, 0.7, 1)
			if etape == "insertion" then
				fleur(r, 0.3, 0.35, 1)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- souple, comme une branche
			local x = math.exp(-4.5 * t)
			return CFrame.new(0.02 * cote * f * x * math.sin(t * 8), 0, 0.04 * f * math.exp(-12 * t)) * CFrame.Angles(0.02 * f * x * math.sin(t * 9), 0.02 * cote * f * x, 0.06 * cote * f * x * math.cos(t * 8))
		end,
		lumieres = CALME,
		trainee = { "petales" },
	}

	----------------------------------------------------------------------------
	local CUIVRE, LAITON = rgb(205, 115, 60), rgb(240, 190, 95)
	S.Vapeur = {
		couleurs = { rgb(255, 160, 50), LAITON },
		son = 0.93,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, rgb(255, 225, 170), 0.26 * f, 0.07)
			jet(r, rgb(255, 150, 50), 1.2 * f, 0.15 * f, 0.09)
			engrenage(r, LAITON, 0.5 * f, 8, 0.05 * f, 0.24, 1.6, 0.2 * f)
			for _, cote in { -1, 1 } do
				emettre("vapeur", cf * CFrame.new(cote * 0.15, 0, 0.5) * CFrame.Angles(0, cote * math.rad(80), 0), 3)
			end
			emettre("etincelles", cf, 4 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, CUIVRE, 0.1 * f, if leger then 0.1 else 0.22, 0.4)
			projectile(a, b, LAITON, 0.12 * f, 6, 950)
			if not leger then
				local distance = (b - a).Magnitude
				for k = 1, math.min(5, math.floor(distance / 10)) do
					emettre("vapeur", CFrame.new(a:Lerp(b, k / 6)), 1)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("etincelles", cf, if leger then 3 else 9 * f)
			if leger then
				return
			end
			engrenage(fixe(cf * CFrame.new(0, 0, -0.05)), LAITON, 0.55 * f, 8, 0.06, 0.5, 2)
			emettre("vapeur", cf, 4)
			eclats(cf, { CUIVRE, LAITON, rgb(120, 70, 40) }, 6, 0.15, 11, 0.6, 0.9, { materiau = Enum.Material.Metal })
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			engrenage(fixe(haut), LAITON, rayon, 12, 0.6, 0.9, 2.4)
			engrenage(fixe(haut * CFrame.new(0, 0, -1.5)), CUIVRE, rayon * 0.6, 9, 0.5, 0.9, -3)
			emettre("vapeur", haut, 45, true)
			emettre("etincelles", haut, 40, true)
			eclats(haut, { CUIVRE, LAITON }, 26, 0.5, rayon * 2.8, 1.2, 1.1, { materiau = Enum.Material.Metal })
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			for _, cote in { -1, 1 } do
				emettre("vapeur", cf * CFrame.Angles(0, cote * math.rad(80), 0), if etape == "insertion" then 3 else 1)
			end
			if etape == "insertion" then
				engrenage(r, LAITON, 0.32, 8, 0.03, 0.4, 2)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- piston : trois coups qui ralentissent
			local x = math.exp(-6.5 * t)
			return CFrame.new(0, 0, 0.09 * f * x * math.abs(math.cos(t * 26))) * CFrame.Angles(0.025 * f * x, 0, 0.02 * cote * f * x)
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3 -- la chaudière respire
			local b = 0.5 + 0.5 * math.sin(maintenant * 1.6) + 0.25 * math.noise(maintenant * 6, 1.3)
			return neon:Lerp(rgb(170, 60, 10), 0.45 * math.clamp(1 - b, 0, 1)):Lerp(rgb(255, 240, 200), eclat)
		end,
		trainee = { "vapeur", "etincelles" },
	}

	----------------------------------------------------------------------------
	local VIOLET, NUIT = rgb(170, 110, 255), rgb(18, 8, 40)
	S.Cosmos = {
		couleurs = { VIOLET, rgb(235, 215, 255) },
		son = 0.95,
		tir = function(r: Repere, cf: CFrame, f: number)
			-- une petite étoile s'effondre en trou noir devant le canon
			ajouter("Boule", NUIT, 0.2, r, function(_: number, p: number): (CFrame, Vector3, number)
				return CFrame.new(0, 0, -0.15 * f), Vector3.one * 0.3 * f * math.sin(math.min(1, p * 1.3) * math.pi), 0
			end, LISSE)
			anneau(r, VIOLET, 0.65 * f, 0.2 * f, 0.045 * f, 0.2, 16, 0.15 * f, 5)
			anneau(r, rgb(255, 170, 240), 0.5 * f, 0.16 * f, 0.025 * f, 0.22, 14, 0.15 * f, -4)
			etoile(r, BLANC, 0.6 * f, 4, 0.12, 0, 0.04 * f)
			emettre("etoiles", cf, 7 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, NUIT, 0.14 * f, if leger then 0.12 else 0.35, 0.1)
			rayonDroit(a, b, VIOLET, 0.05 * f, 0.2)
			if not leger then
				helice(a, b, ETOILES, 0.13 * f, 0.26 * f, 2, 5, 0.4)
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("etoiles", cf, if leger then 2 else 9 * f)
			if leger then
				return
			end
			-- tout est aspiré, puis relâché
			anneau(fixe(cf * CFrame.new(0, 0, -0.05)), VIOLET, 0.8 * f, 0.08, 0.05, 0.25, 14, 0, 4)
			ajouter("Boule", NUIT, 0.35, fixe(cf), function(_: number, p: number): (CFrame, Vector3, number)
				return CFrame.new(0, 0, -0.05), Vector3.one * 0.42 * f * math.sin(p * math.pi), 0
			end, LISSE)
			etoile(fixe(cf * CFrame.new(0, 0, -0.08)), BLANC, 0.8 * f, 4, 0.3, 0.2, 0.05)
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			ajouter("Boule", NUIT, 0.9, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
				return ID, Vector3.one * rayon * 0.7 * math.sin(math.min(1, p * 1.15) * math.pi), 0
			end, LISSE)
			for k = 1, 3 do -- disque d'accrétion
				anneau(fixe(haut * CFrame.Angles(0.35, 0.2, 0)), ETOILES[k], rayon * 1.2, rayon * (0.3 + 0.12 * k), 0.35, 0.8, 26, 0, 4 + k)
			end
			for k = 1, 40 do -- galaxie en spirale
				local d, ang = rayon * 1.2 * k / 40, k * 0.42 + (k % 2) * math.pi
				ajouter("Boule", ETOILES[k % #ETOILES + 1], 1.2, fixe(haut), function(_: number, p: number): (CFrame, Vector3, number)
					return CFrame.Angles(0, 0, ang + p * 5) * CFrame.new(d * sortie(p), 0, -1.5 * math.sin(p * math.pi)), Vector3.one * (0.55 - k * 0.006) * (1 - p), p ^ 3
				end)
			end
			emettre("etoiles", haut, 50, true)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			emettre("etoiles", cf, if etape == "insertion" then 10 else 5)
			anneau(r, VIOLET, 0.5, 0.08, 0.025, 0.3, 14, 0, 3)
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- aspirée vers l'avant, puis elle flotte
			local x = math.exp(-5 * t)
			return CFrame.new(0, 0.025 * f * x * math.sin(t * 7), -0.05 * f * math.exp(-10 * t) + 0.05 * f * x) * CFrame.Angles(0, 0, 0.07 * cote * f * x * math.sin(t * 6))
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3 -- scintille
			local s = math.max(0, math.noise(maintenant * 3, 8.1)) * 1.4
			return neon:Lerp(rgb(110, 70, 255), 0.5 + 0.5 * math.sin(maintenant * 0.9)):Lerp(BLANC, math.max(s * 0.6, eclat))
		end,
		trainee = { "etoiles" },
	}

	----------------------------------------------------------------------------
	local EAU, EAU_CLAIR = rgb(30, 255, 215), rgb(180, 255, 245)
	local EAUX = { EAU, EAU_CLAIR, rgb(20, 150, 190) }
	S.Abysses = {
		couleurs = { EAU, EAU_CLAIR },
		son = 0.92,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, EAU_CLAIR, 0.24 * f, 0.09)
			for k = 0, 2 do -- ondes de sonar
				anneau(r, EAU, 0.1 * f, (0.4 + 0.2 * k) * f, 0.025 * f, 0.18 + 0.07 * k, 14, (0.3 + 0.45 * k) * f)
			end
			bulles(cf.Position, EAUX, math.floor(3 * f), 0.13 * f, 0.25 * f, 1.4, 0.6)
			emettre("bulles", cf, 4 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, rgb(10, 120, 150), 0.14 * f, if leger then 0.12 else 0.3, 0.5)
			projectile(a, b, EAU_CLAIR, 0.09 * f, 8, 900)
			local distance = (b - a).Magnitude
			if not leger and distance > 6 then
				local cf = CFrame.lookAt(a, b)
				for k = 1, math.min(4, math.floor(distance / 12)) do -- anneaux de pression
					anneau(fixe(cf * CFrame.new(0, 0, -distance * k / 5)), EAU, 0.05, 0.35 * f, 0.025, 0.3 + 0.03 * k, 10)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("bulles", cf, if leger then 2 else 6 * f)
			if leger then
				return
			end
			for k = 1, 3 do
				anneau(fixe(cf * CFrame.new(0, 0, -0.04)), EAU, 0.05, 0.3 * k * f, 0.04, 0.25 + 0.12 * k, 14)
			end
			for k = 1, 6 do -- tentacules qui se tordent
				local ang = k * PI2 / 6
				for m = 1, 3 do
					ajouter("Boule", if m == 3 then EAU_CLAIR else EAU, 0.7, fixe(cf), function(t: number, p: number): (CFrame, Vector3, number)
						local s = sortie(math.min(1, t / 0.2))
						local a = ang + math.sin(t * 9 + m) * 0.25 * m
						return CFrame.Angles(0, 0, a) * CFrame.new(0.22 * m * f * s, 0, -0.12 * m * f * s), Vector3.one * 0.16 * f * (1.2 - m * 0.25) * (1 - p), p ^ 3
					end)
				end
			end
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			for k = 1, 4 do
				anneau(fixe(haut * CFrame.new(0, 0, -0.4 * k)), if k % 2 == 0 then EAU_CLAIR else EAU, 0.5, rayon * (0.4 + 0.22 * k), 0.35, 0.3 + 0.13 * k, 24)
			end
			for k = 1, 8 do -- tentacules géants
				local ang = k * PI2 / 8
				for m = 1, 6 do
					ajouter("Boule", if m > 4 then EAU else rgb(12, 90, 110), 1.2, fixe(haut), function(t: number, p: number): (CFrame, Vector3, number)
						local s = math.sin(math.min(1, p * 1.05) * math.pi)
						return CFrame.Angles(0, 0, ang + math.sin(t * 5 + m * 0.5) * 0.12 * m) * CFrame.new(rayon * (0.25 + 0.1 * m), 0, -rayon * 0.2 * m * s), Vector3.one * (1.9 - 0.25 * m) * s, 0.05
					end, if m > 4 then Enum.Material.Neon else LISSE)
				end
			end
			bulles(c, EAUX, 24, 1, rayon * 0.8, 7, 1.4)
			emettre("bulles", haut, 40, true)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			bulles(cf.Position, EAUX, if etape == "insertion" then 7 else 3, 0.05, 0.14, 0.7, 0.6)
			if etape == "insertion" then
				anneau(r, EAU, 0.08, 0.42, 0.02, 0.3, 14)
				anneau(r, EAU_CLAIR, 0.05, 0.28, 0.02, 0.4, 14)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- lourde, comme sous l'eau
			local x = math.exp(-3.8 * t)
			return CFrame.new(0.015 * cote * f * x * math.sin(t * 6), 0.02 * f * x * math.sin(t * 5), 0.06 * f * math.exp(-9 * t)) * CFrame.Angles(0.03 * f * x * math.sin(t * 6), 0, 0.05 * cote * f * x * math.sin(t * 7))
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3 -- bioluminescence : une vague lente
			local b = (0.5 + 0.5 * math.sin(maintenant * 1.2)) ^ 2
			return neon:Lerp(rgb(5, 70, 90), 0.55 * (1 - b)):Lerp(EAU_CLAIR, eclat)
		end,
		trainee = { "bulles" },
	}

	----------------------------------------------------------------------------
	local DORE, IVOIRE = rgb(255, 215, 120), rgb(255, 248, 225)
	-- une paire d'ailes faite de plumes de lumière
	local function ailes(r: Repere, envergure: number, duree: number)
		for cote = -1, 1, 2 do
			for k = 1, 6 do
				local ang = math.rad(12 + k * 13)
				local l = envergure * (1.05 - 0.1 * k)
				ajouter("Bloc", if k % 2 == 0 then DORE else IVOIRE, duree, r, function(t: number, p: number): (CFrame, Vector3, number)
					local s = sortie(math.min(1, t / (duree * 0.45)))
					local a = ang * s * (1 - 0.25 * p)
					return CFrame.new(cote * 0.06 * envergure, 0, 0) * CFrame.Angles(0, 0, if cote == 1 then a else math.pi - a) * CFrame.new(l / 2 * s, 0, 0), Vector3.new(l * s, envergure * 0.09, 0.02), 0.1 + 0.9 * p ^ 2
				end)
			end
		end
	end
	S.Celeste = {
		couleurs = { DORE, IVOIRE },
		son = 1.03,
		tir = function(r: Repere, cf: CFrame, f: number)
			coeur(r, IVOIRE, 0.3 * f, 0.1)
			ailes(r, 0.95 * f, 0.2)
			anneau(r, DORE, 0.25 * f, 0.4 * f, 0.035 * f, 0.22, 20, 0.5 * f)
			jet(r, IVOIRE, 1.5 * f, 0.09 * f, 0.1)
			emettre("lumiere", cf, 6 * f)
		end,
		balle = function(a: Vector3, b: Vector3, f: number, leger: boolean)
			rayonDroit(a, b, DORE, 0.15 * f, if leger then 0.14 else 0.32, 0.45)
			rayonDroit(a, b, IVOIRE, 0.06 * f, if leger then 0.1 else 0.2)
			if not leger then
				local distance = (b - a).Magnitude
				for k = 1, math.min(4, math.floor(distance / 12)) do
					emettre("lumiere", CFrame.new(a:Lerp(b, k / 5)), 2)
				end
			end
		end,
		impact = function(cf: CFrame, f: number, leger: boolean)
			emettre("lumiere", cf, if leger then 2 else 7 * f)
			if leger then
				return
			end
			local r = fixe(cf * CFrame.new(0, 0, -0.05))
			etoile(r, IVOIRE, 0.9 * f, 8, 0.3, 0.2, 0.05)
			anneau(r, DORE, 0.3 * f, 0.55 * f, 0.05, 0.4, 20)
			anneau(r, IVOIRE, 0.1 * f, 0.35 * f, 0.03, 0.4, 16)
		end,
		explosion = function(c: Vector3, rayon: number)
			local haut = versHaut(c)
			-- le rayon divin tombe du ciel
			for k = 1, 2 do
				ajouter("Cylindre", if k == 1 then DORE else IVOIRE, 0.9, fixe(CFrame.new(c)), function(_: number, p: number): (CFrame, Vector3, number)
					local e = rayon * (if k == 1 then 0.9 else 0.4) * math.sin(math.min(1, p * 1.4 + 0.15) * math.pi)
					return CFrame.new(0, 60, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(120, e, e), (if k == 1 then 0.78 else 0.5) + (if k == 1 then 0.22 else 0.5) * p
				end)
			end
			ailes(fixe(CFrame.new(c + Vector3.new(0, 2, 0))), rayon * 1.4, 1)
			for k = 0, 2 do
				anneau(fixe(haut * CFrame.new(0, 0, -2.5 * k)), if k == 1 then IVOIRE else DORE, rayon * 0.3, rayon * (1.2 - 0.3 * k), 0.35, 0.7, 26, 0, 0.6)
			end
			emettre("lumiere", haut, 60, true)
		end,
		recharge = function(r: Repere, cf: CFrame, etape: string)
			emettre("lumiere", cf, if etape == "insertion" then 10 else 5)
			if etape == "insertion" then
				ailes(function(): CFrame?
					local c = r()
					return if c then c * CFrame.Angles(-math.pi / 2, 0, 0) else nil
				end, 0.55, 0.45)
				anneau(r, DORE, 0.15, 0.35, 0.02, 0.35, 18)
			end
		end,
		mouvement = function(t: number, f: number, cote: number): CFrame -- elle s'élève avec grâce
			local x = math.sin(math.min(1, t / 0.6) * math.pi) * math.exp(-1.8 * t)
			return CFrame.new(0, 0.05 * f * x, 0.03 * f * math.exp(-12 * t)) * CFrame.Angles(0.05 * f * x, 0, 0.03 * cote * f * x)
		end,
		lumieres = function(neon: Color3, maintenant: number, eclat: number): Color3
			return neon:Lerp(IVOIRE, 0.4 + 0.35 * math.sin(maintenant * 1.4)):Lerp(BLANC, eclat)
		end,
		trainee = { "lumiere" },
	}

	return S
end

return StylesPlus
