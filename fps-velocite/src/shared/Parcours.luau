--!strict
-- ⏱️ LES PARCOURS D'ENTRAÎNEMENT : noms, temps des médailles et récompenses.
-- Construits par server/Entrainement.luau, chronométrés par client/Entrainement.client.luau.

local Parcours = {}

export type Def = {
	id: string,
	nom: string,
	niveau: string,
	description: string,
	temps: { number }, -- secondes pour l'or, l'argent, le bronze
	gains: { number }, -- Éclats la première fois qu'on obtient l'or, l'argent, le bronze
}

Parcours.MEDAILLES = { "Or", "Argent", "Bronze" }
Parcours.COULEURS = { Color3.fromRGB(255, 200, 70), Color3.fromRGB(200, 208, 220), Color3.fromRGB(205, 130, 80) }
Parcours.RAYON_PORTE = 11 -- on valide une porte en passant à moins de cette distance de son centre
Parcours.RECUL = 16 -- le départ : à cette distance de la première porte (assez loin pour ne pas être déjà dedans)
Parcours.GRAVITE = 196.2 -- la même pour tout le monde, quelle que soit la carte de la partie

Parcours.liste = {
	{
		id = "Decouverte",
		nom = "PREMIERS PAS",
		niveau = "Débutant",
		description = "Le tutoriel : chaque mouvement du jeu, un par un, avec les touches affichées.",
		temps = { 24, 40, 600 },
		gains = { 200, 150, 250 },
	},
	{
		id = "Faille",
		nom = "LA FAILLE",
		niveau = "Confirmé",
		description = "Descentes, murs qui se répondent et grappins : garde ton élan du début à la fin.",
		temps = { 20, 28, 45 },
		gains = { 400, 250, 150 },
	},
	{
		id = "Vertige",
		nom = "VERTIGE",
		niveau = "Expert",
		description = "Une tour à gravir en tournant autour. Ici, tomber coûte très cher.",
		temps = { 22, 32, 55 },
		gains = { 600, 350, 200 },
	},
} :: { Def }

function Parcours.def(id: any): Def?
	for _, d in Parcours.liste do
		if d.id == id then
			return d
		end
	end
	return nil
end

-- 1 = or, 2 = argent, 3 = bronze, nil = pas de médaille
function Parcours.medaille(d: Def, temps: number): number?
	for i, t in d.temps do
		if temps <= t then
			return i
		end
	end
	return nil
end

-- 83.417 → « 1:23,42 »
function Parcours.format(t: number): string
	local centiemes = math.floor(t * 100 + 0.5)
	local s = centiemes // 100
	return string.format("%d:%02d,%02d", s // 60, s % 60, centiemes % 100)
end

-- Le trajet entre deux images passe-t-il dans la porte ?
function Parcours.traverse(avant: Vector3, apres: Vector3, porte: Vector3, marge: number): boolean
	local rayon = Parcours.RAYON_PORTE + marge
	if (avant - porte).Magnitude <= rayon then
		return false -- déjà dedans : une porte se passe en y entrant
	end
	local d = apres - avant
	local l = d.Magnitude
	local proche = if l < 1e-3 then apres else avant + d * math.clamp((porte - avant):Dot(d) / (l * l), 0, 1)
	return (proche - porte).Magnitude <= rayon
end

return Parcours
