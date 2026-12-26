--!strict
-- 🎬 LES ANIMATIONS DES ARMES (recharge et mécanique après chaque tir)
-- Tout est décrit avec des CLÉS : { moment, position }. Entre deux clés, le mouvement est adouci.
-- Pour la recharge, le moment va de 0 (début) à 1 (fin) ; après un tir, il est en secondes.
--
-- Repère : celui de l'arme. (0, 0, 0) = la main droite, -Z = vers le canon, +Y = vers le haut.
-- Pièces mobiles (séparées dans Blender) : Chargeur, Culasse, Pompe, Ogive.

export type Pose = {
	arme: CFrame, -- décalage de l'arme entière
	gauche: CFrame, -- position de la main gauche
	droite: CFrame, -- décalage de la main droite
	pieces: { [string]: CFrame }, -- décalage des pièces mobiles
	caches: { [string]: boolean }, -- pièces invisibles
	objet: CFrame?, -- cartouche ou roquette tenue dans la main (nil = rien)
}

export type Evenement = { p: number, son: string?, effet: string?, choc: number? }

type Cle = { t: number, v: CFrame, sec: boolean }

local Animations = {}

-- Une clé : à l'instant t, l'objet est en v. « sec » : il y arrive en accélérant (claquement).
local function cle(t: number, v: CFrame, sec: string?): Cle
	return { t = t, v = v, sec = sec ~= nil }
end

local function pos(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
end

-- Position à l'instant t sur une suite de clés.
local function piste(cles: { Cle }, t: number): CFrame
	local avant = cles[1]
	if t <= avant.t then
		return avant.v
	end
	for i = 2, #cles do
		local suivante = cles[i]
		if t < suivante.t then
			local a = (t - avant.t) / math.max(suivante.t - avant.t, 1e-4)
			return avant.v:Lerp(suivante.v, if suivante.sec then a * a else a * a * (3 - 2 * a))
		end
		avant = suivante
	end
	return avant.v
end

local ZERO = CFrame.identity

--------------------------------------------------------------------------------
-- PULSAR : cellule d'énergie changée, puis levier d'armement tiré
--------------------------------------------------------------------------------

local function rechargePulsar(p: number, repos: CFrame): Pose
	local levee = pos(-0.24, 0.24, 0.12, 0.2, 0.2, -0.5)
	return {
		arme = piste({
			cle(0, ZERO),
			cle(0.13, levee),
			cle(0.17, levee * pos(0, -0.05, 0.02, -0.05)), -- la cellule cède
			cle(0.3, levee * pos(0.02, 0.03, 0, 0.04)),
			cle(0.62, levee * pos(0, 0, 0, 0.02, 0, 0.05)),
			cle(0.69, levee * pos(0, 0.09, 0.02, 0.09), "sec"), -- la nouvelle claque
			cle(0.76, pos(-0.12, 0.1, 0.05, 0.1, 0.05, -0.08)),
			cle(0.81, pos(-0.1, 0.08, 0.14, 0.13, 0.04, 0.05), "sec"),
			cle(0.92, pos(-0.1, 0.08, 0.12, 0.11, 0.04, 0.05)),
			cle(0.945, pos(-0.05, 0.04, -0.04, 0, 0.02, 0), "sec"),
			cle(1, ZERO),
		}, p),
		gauche = piste({
			cle(0, repos),
			cle(0.12, pos(-0.02, -0.42, -0.6, -0.2)),
			cle(0.3, pos(-0.05, -1.3, -0.5, -0.4)),
			cle(0.42, pos(-0.4, -2.1, 0.1, -0.6)),
			cle(0.48, pos(-0.4, -2.1, 0, -0.6)),
			cle(0.62, pos(-0.03, -1.0, -0.52, -0.35)),
			cle(0.69, pos(-0.02, -0.42, -0.6, -0.2), "sec"),
			cle(0.77, pos(-0.3, 0.2, -0.32, -0.25, 0, -0.3)), -- levier sur le flanc gauche
			cle(0.81, pos(-0.3, 0.2, -0.13, -0.25, 0, -0.3), "sec"),
			cle(0.9, pos(-0.3, 0.2, -0.13, -0.25, 0, -0.3)),
			cle(1, repos),
		}, p),
		droite = ZERO,
		pieces = {
			Chargeur = piste({
				cle(0.14, ZERO),
				cle(0.3, pos(0, -0.85, 0.12, 0.25)),
				cle(0.42, pos(-0.35, -1.7, 0.7, 0.6)),
				cle(0.4201, pos(-0.35, -1.7, 0.6, 0.6)),
				cle(0.62, pos(0, -0.58, 0.08, 0.18)),
				cle(0.69, ZERO, "sec"),
			}, p),
			Culasse = piste({ cle(0.77, ZERO), cle(0.81, pos(0, 0, 0.17), "sec"), cle(0.92, pos(0, 0, 0.17)), cle(0.945, ZERO, "sec") }, p),
		},
		caches = {},
	}
end

--------------------------------------------------------------------------------
-- ÉVENTAIL : trois cartouches glissées une par une, puis un coup de pompe
--------------------------------------------------------------------------------

local CARTOUCHES: { number } = { 0.1, 0.28, 0.46 }

local function rechargeEventail(p: number, repos: CFrame): Pose
	local couche = pos(-0.26, 0.3, 0.1, 0.18, 0.25, -0.85)
	local cles: { Cle } = { cle(0, ZERO), cle(0.1, couche) }
	local main: { Cle } = { cle(0, repos) }
	local objet: CFrame? = nil
	for _, debut in CARTOUCHES do
		table.insert(main, cle(debut, pos(-0.35, -1.5, 0, -0.5)))
		table.insert(main, cle(debut + 0.09, pos(-0.02, -0.38, -0.42, -0.3)))
		table.insert(main, cle(debut + 0.12, pos(-0.02, -0.26, -0.58, -0.25), "sec"))
		table.insert(cles, cle(debut + 0.1, couche))
		table.insert(cles, cle(debut + 0.125, couche * pos(0, 0.05, -0.02, 0.04), "sec"))
		if p >= debut and p < debut + 0.118 then
			objet = piste({
				cle(debut, pos(-0.33, -1.25, -0.2, 0.5)),
				cle(debut + 0.09, pos(0, -0.12, -0.52, 0.15)),
				cle(debut + 0.12, pos(0, 0.1, -0.75), "sec"),
			}, p)
		end
	end
	for _, c in
		{
			cle(0.62, pos(-0.1, 0.12, 0.05, 0.1, 0.06, -0.1)),
			cle(0.75, pos(-0.1, 0.12, 0.05, 0.1, 0.06, -0.1)),
			cle(0.79, pos(-0.1, 0.1, 0.16, 0.16, 0.05, -0.05), "sec"),
			cle(0.87, pos(-0.06, 0.06, -0.06, 0, 0.03, 0), "sec"),
			cle(1, ZERO),
		} :: { Cle }
	do
		table.insert(cles, c)
	end
	local pompe = piste({ cle(0.74, ZERO), cle(0.79, pos(0, 0, 0.32), "sec"), cle(0.82, pos(0, 0, 0.32)), cle(0.87, ZERO, "sec") }, p)
	table.insert(main, cle(0.7, repos))
	return {
		arme = piste(cles, p),
		gauche = pompe * piste(main, p),
		droite = ZERO,
		pieces = { Pompe = pompe, Culasse = pompe * pos(0, 0, 0) },
		caches = {},
		objet = objet,
	}
end

--------------------------------------------------------------------------------
-- COMÈTE : une nouvelle roquette poussée dans le tube, puis verrouillée
--------------------------------------------------------------------------------

local function rechargeComete(p: number, repos: CFrame): Pose
	local penchee = pos(-0.3, -0.04, 0.85, -0.06, 0.4, -0.12)
	local objet: CFrame? = nil
	if p >= 0.16 and p < 0.64 then
		objet = piste({
			cle(0.16, pos(-0.9, -1.7, -2.4, 0.5, 0.4)),
			cle(0.42, pos(-0.02, 0.5, -3.55, 0.04)),
			cle(0.48, pos(0, 0.506, -3.5)),
			cle(0.63, pos(0, 0.506, -1.5), "sec"),
		}, p)
	end
	return {
		arme = piste({
			cle(0, ZERO),
			cle(0.16, penchee),
			cle(0.48, penchee * pos(0, -0.03, 0, 0.03)),
			cle(0.63, penchee * pos(0, 0.02, 0.2, 0.05), "sec"),
			cle(0.7, penchee),
			cle(0.76, penchee * pos(0, 0.02, 0, 0, 0, 0.16), "sec"), -- quart de tour : verrouillé
			cle(0.82, pos(-0.12, 0.04, 0.1, 0.05, 0.1, 0)),
			cle(1, ZERO),
		}, p),
		gauche = piste({
			cle(0, repos),
			cle(0.14, pos(-0.9, -2.0, -1.9, -0.3)),
			cle(0.42, pos(-0.02, 0.18, -3.1, -0.15)),
			cle(0.48, pos(-0.02, 0.18, -3.05)),
			cle(0.62, pos(-0.02, 0.12, -2.45), "sec"),
			cle(0.7, pos(-0.33, 0.35, -2.2, 0, 0, -0.5)),
			cle(0.76, pos(-0.2, 0.18, -2.2, 0, 0, 0.2), "sec"),
			cle(0.92, repos),
		}, p),
		droite = ZERO,
		pieces = {},
		caches = { Ogive = p < 0.635 },
		objet = objet,
	}
end

--------------------------------------------------------------------------------
-- AIGUILLE : chargeur changé, puis verrou manœuvré de la main droite
--------------------------------------------------------------------------------

-- Le verrou : on le lève, on le tire, on le repousse, on le rabat. `a` = instant de départ, `d` = durée.
local function verrou(t: number, a: number, d: number): (CFrame, CFrame)
	local culasse = piste({
		cle(a + 0.25 * d, ZERO),
		cle(a + 0.36 * d, pos(0, 0.05, 0)),
		cle(a + 0.52 * d, pos(0, 0.05, 0.3), "sec"),
		cle(a + 0.6 * d, pos(0, 0.05, 0.3)),
		cle(a + 0.74 * d, pos(0, 0.05, 0), "sec"),
		cle(a + 0.8 * d, ZERO, "sec"),
	}, t)
	local main = piste({
		cle(a, ZERO),
		cle(a + 0.25 * d, pos(0.22, 0.4, 0.24, 0.35, 0, -0.35)),
		cle(a + 0.82 * d, pos(0.22, 0.4, 0.24, 0.35, 0, -0.35)),
		cle(a + d, ZERO),
	}, t)
	return culasse, (culasse - culasse.Position) * main + culasse.Position
end

local function rechargeAiguille(p: number, repos: CFrame): Pose
	local levee = pos(-0.26, 0.26, 0.1, 0.16, 0.22, -0.55)
	local culasse, droite = verrou(p, 0.68, 0.27)
	return {
		arme = piste({
			cle(0, ZERO),
			cle(0.12, levee),
			cle(0.15, levee * pos(0, -0.04, 0, -0.04)),
			cle(0.52, levee * pos(0, 0, 0, 0.03)),
			cle(0.58, levee * pos(0, 0.08, 0.01, 0.07), "sec"),
			cle(0.68, pos(-0.14, 0.12, 0.05, 0.08, 0.08, 0.12)),
			cle(0.82, pos(-0.14, 0.12, 0.1, 0.12, 0.08, 0.16), "sec"),
			cle(0.88, pos(-0.1, 0.08, 0.02, 0.04, 0.05, 0.06), "sec"),
			cle(1, ZERO),
		}, p),
		gauche = piste({
			cle(0, repos),
			cle(0.11, pos(-0.02, -0.34, -0.55, -0.2)),
			cle(0.25, pos(-0.05, -1.2, -0.45, -0.4)),
			cle(0.36, pos(-0.4, -2.1, 0.1, -0.6)),
			cle(0.42, pos(-0.4, -2.1, 0, -0.6)),
			cle(0.52, pos(-0.03, -0.92, -0.5, -0.35)),
			cle(0.58, pos(-0.02, -0.34, -0.55, -0.2), "sec"),
			cle(0.7, repos),
		}, p),
		droite = droite,
		pieces = {
			Chargeur = piste({
				cle(0.13, ZERO),
				cle(0.25, pos(0, -0.85, 0.1, 0.2)),
				cle(0.36, pos(-0.35, -1.75, 0.6, 0.5)),
				cle(0.3601, pos(-0.35, -1.75, 0.5, 0.5)),
				cle(0.52, pos(0, -0.58, 0.05, 0.15)),
				cle(0.58, ZERO, "sec"),
			}, p),
			Culasse = culasse,
		},
		caches = {},
	}
end

local RECHARGES: { [string]: (number, CFrame) -> Pose } = {
	Pulsar = rechargePulsar,
	Eventail = rechargeEventail,
	Comete = rechargeComete,
	Aiguille = rechargeAiguille,
}

-- Les sons, effets et secousses de la recharge, dans l'ordre.
local EVENEMENTS: { [string]: { Evenement } } = {
	Pulsar = {
		{ p = 0.14, son = "recharge_sortie", choc = 0.4 },
		{ p = 0.46, effet = "apparition" },
		{ p = 0.685, son = "recharge_entree", effet = "insertion", choc = 1 },
		{ p = 0.805, son = "recharge_culasse", choc = 0.6 },
	},
	Eventail = {
		{ p = 0.212, son = "recharge_cartouche", effet = "insertion", choc = 0.4 },
		{ p = 0.392, son = "recharge_cartouche", effet = "insertion", choc = 0.4 },
		{ p = 0.572, son = "recharge_cartouche", effet = "insertion", choc = 0.4 },
		{ p = 0.785, son = "recharge_pompe", choc = 0.8 },
	},
	Comete = {
		{ p = 0.18, effet = "apparition" },
		{ p = 0.52, son = "recharge_roquette" },
		{ p = 0.625, effet = "insertion", choc = 1 },
		{ p = 0.745, son = "recharge_entree", choc = 0.7 },
	},
	Aiguille = {
		{ p = 0.13, son = "recharge_sortie", choc = 0.4 },
		{ p = 0.4, effet = "apparition" },
		{ p = 0.575, son = "recharge_entree", effet = "insertion", choc = 1 },
		{ p = 0.779, son = "recharge_verrou", choc = 0.6 },
	},
}

function Animations.recharge(nom: string, p: number, repos: CFrame): Pose
	return RECHARGES[nom](math.clamp(p, 0, 1), repos)
end

-- La pompe et le verrou qu'on entend après chaque tir : { retard en secondes, son }
Animations.SONS_TIR = {
	Eventail = { retard = 0.335, son = "recharge_pompe" },
	Aiguille = { retard = 0.536, son = "recharge_verrou" },
} :: { [string]: { retard: number, son: string } }

function Animations.evenements(nom: string): { Evenement }
	return EVENEMENTS[nom]
end

-- La mécanique juste après un tir (t = secondes depuis le tir). `vide` : plus rien dans le chargeur.
function Animations.tir(nom: string, t: number, repos: CFrame, vide: boolean): Pose
	local pose: Pose = { arme = ZERO, gauche = repos, droite = ZERO, pieces = {}, caches = {} }
	if nom == "Pulsar" then
		-- la culasse recule à chaque balle, et reste ouverte quand c'est vide
		local x = if t < 0.02 then t / 0.02 elseif vide then 1 else math.max(0, 1 - (t - 0.02) / 0.05)
		pose.pieces.Culasse = pos(0, 0, 0.15 * x)
	elseif nom == "Eventail" and t < 0.8 then
		local pompe = piste({ cle(0.24, ZERO), cle(0.35, pos(0, 0, 0.32), "sec"), cle(0.42, pos(0, 0, 0.32)), cle(0.52, ZERO, "sec") }, t)
		pose.pieces.Pompe = pompe
		pose.pieces.Culasse = pompe
		pose.gauche = pompe * repos
		pose.arme = piste({ cle(0.22, ZERO), cle(0.36, pos(-0.02, 0.03, 0.05, 0.07, 0, 0.05)), cle(0.52, pos(0, 0, -0.04, -0.02), "sec"), cle(0.7, ZERO) }, t)
	elseif nom == "Comete" then
		-- la roquette suivante monte dans le tube
		pose.caches.Ogive = vide or t < 0.3
		pose.pieces.Ogive = piste({ cle(0.3, pos(0, 0, 0.45)), cle(0.55, ZERO, "sec") }, t)
	elseif nom == "Aiguille" and t < 1.1 and not vide then
		local culasse, droite = verrou(t, 0.22, 0.8)
		pose.pieces.Culasse = culasse
		pose.droite = droite
		pose.arme = piste({ cle(0.3, ZERO), cle(0.5, pos(-0.03, 0.03, 0.02, 0.05, 0.02, 0.1)), cle(0.8, pos(-0.02, 0.02, 0.05, 0.03, 0.02, 0.07)), cle(1.02, ZERO) }, t)
	end
	return pose
end

-- Petite figure de style à la fin de la recharge, selon le skin (Or : l'arme tourne sur elle-même).
function Animations.figure(skin: string, p: number, hauteurCanon: number): CFrame
	if skin == "Or" and p > 0.86 and p < 1 then
		local a = (p - 0.86) / 0.14
		a = a * a * (3 - 2 * a)
		return CFrame.new(0, hauteurCanon, 0) * CFrame.Angles(0, 0, -2 * math.pi * a) * CFrame.new(0, -hauteurCanon, 0)
	end
	return ZERO
end

-- Admirer son arme : un côté, puis l'autre (p de 0 à 1). Les mains restent dessus.
Animations.INSPECTION = 3.4 -- secondes
local ADMIRE: { Cle } = {
	cle(0, ZERO),
	cle(0.13, pos(-0.5, 0.5, -0.2, 0.12, 0.95, 0.3)),
	cle(0.42, pos(-0.45, 0.56, -0.25, 0.04, 1.2, 0.08)),
	cle(0.57, pos(-1.55, 0.5, -0.35, 0.1, -0.9, -0.3)),
	cle(0.86, pos(-1.5, 0.56, -0.35, 0.02, -1.15, -0.08)),
	cle(1, ZERO),
}
function Animations.inspection(p: number): CFrame
	return piste(ADMIRE, p)
end

return Animations
