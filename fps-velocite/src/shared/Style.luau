--!strict
-- 🌀 L'ENCHAÎNEMENT : varier les mouvements sans s'arrêter fait monter un compteur.
-- Le joueur le voit à l'écran ; le serveur fait le même calcul de son côté pour les récompenses.

local Style = {}

export type Chaine = { nombre: number, dernier: string, quand: number }

Style.FENETRE = 3 -- secondes pour placer le mouvement suivant
Style.MINIMUM = 3 -- à partir de là, une élimination est « stylée »

-- Le palier atteint donne son nom à l'enchaînement
local PALIERS = { { 14, "HOOKSHOT" }, { 9, "INSAISISSABLE" }, { 6, "RAPIDE" }, { 3, "FLUIDE" } } :: { { any } }

Style.NOMS = {
	glisse = "Glissade",
	mur = "Course murale",
	saut_mural = "Saut mural",
	dash = "Dash",
	grappin = "Grappin",
	trampoline = "Trampoline",
	double_saut = "Double saut",
	escalade = "Escalade",
	frappe = "Plongeon",
} :: { [string]: string }

function Style.nouvelle(): Chaine
	return { nombre = 0, dernier = "", quand = -100 }
end

-- Répéter le même mouvement garde l'enchaînement en vie, mais seul un mouvement différent le fait monter.
function Style.noter(c: Chaine, nom: string, t: number): number
	if t - c.quand > Style.FENETRE then
		c.nombre, c.dernier = 0, ""
	end
	if nom ~= c.dernier then
		c.nombre += 1
		c.dernier = nom
	end
	c.quand = t
	return c.nombre
end

function Style.nombre(c: Chaine, t: number): number
	return if t - c.quand <= Style.FENETRE then c.nombre else 0
end

function Style.palier(nombre: number): string?
	for _, p in PALIERS do
		if nombre >= p[1] then
			return p[2]
		end
	end
	return nil
end

-- Éclats en plus pour une élimination en plein enchaînement
function Style.bonus(nombre: number): number
	return if nombre < Style.MINIMUM then 0 else math.min(5 * (nombre - Style.MINIMUM + 1), 30)
end

return Style
