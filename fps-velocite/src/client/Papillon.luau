--!strict
-- 🦋 LA FORME DES AILES DE PAPILLON, la même pour la traînée, l'élimination et leurs images.
-- Chaque aile est un éventail de lames : `angle` au-dessus de l'horizontale (degrés), `long`ueur, `teinte` (0 à 1).

local Papillon = {}

export type Lame = { angle: number, long: number, teinte: number }

Papillon.LARGE = 0.3 -- largeur d'une lame pour une longueur de 1
Papillon.HAUTES = 5 -- les premières lames font l'aile du haut, les autres celle du bas
Papillon.LAMES = {
	{ angle = 62, long = 2.5, teinte = 0 },
	{ angle = 47, long = 3.1, teinte = 0.15 },
	{ angle = 32, long = 3.2, teinte = 0.35 },
	{ angle = 17, long = 2.8, teinte = 0.6 },
	{ angle = 2, long = 2.2, teinte = 0.85 },
	{ angle = -22, long = 1.9, teinte = 1 },
	{ angle = -40, long = 2.3, teinte = 0.7 },
	{ angle = -58, long = 2.2, teinte = 0.35 },
} :: { Lame }

return Papillon
