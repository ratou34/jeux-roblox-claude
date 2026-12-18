-- 🏢 LES BÂTIMENTS DU LABEL
-- Ils s'achètent dans l'ordre de la liste, en marchant sur leur bouton.
-- Chaque bâtiment rapporte de l'argent par seconde, pour toujours.
-- `position` : place sur le terrain (X = gauche/droite, Z = avant/arrière).

export type Batiment = {
	id: string,
	nom: string,
	prix: number,
	revenu: number,
	position: Vector2,
	taille: Vector2, -- Emprise au sol, pour dessiner le bouton.
}

local Batiments: { Batiment } = {
	{ id = "garage", nom = "Garage du label", prix = 0, revenu = 2, position = Vector2.new(-50, 15), taille = Vector2.new(22, 20) },
	{ id = "micro", nom = "Coin micro", prix = 120, revenu = 5, position = Vector2.new(-50, -20), taille = Vector2.new(16, 14) },
	{ id = "studio", nom = "Petit studio", prix = 900, revenu = 15, position = Vector2.new(0, 15), taille = Vector2.new(26, 20) },
	{ id = "repetition", nom = "Salle de répétition", prix = 4000, revenu = 40, position = Vector2.new(0, -20), taille = Vector2.new(26, 20) },
	{ id = "bureaux", nom = "Bureaux du label", prix = 15000, revenu = 100, position = Vector2.new(50, 15), taille = Vector2.new(24, 22) },
	{ id = "scene", nom = "Scène de concert", prix = 60000, revenu = 250, position = Vector2.new(50, -20), taille = Vector2.new(28, 20) },
	{ id = "usine", nom = "Usine de vinyles", prix = 250000, revenu = 600, position = Vector2.new(-50, -58), taille = Vector2.new(30, 26) },
	{ id = "radio", nom = "Station radio", prix = 1000000, revenu = 1500, position = Vector2.new(0, -58), taille = Vector2.new(22, 22) },
	{ id = "tour", nom = "Tour du label", prix = 4000000, revenu = 4000, position = Vector2.new(50, -58), taille = Vector2.new(22, 22) },
	{ id = "stade", nom = "Stade géant", prix = 18000000, revenu = 10000, position = Vector2.new(0, -112), taille = Vector2.new(70, 46) },
	{ id = "jet", nom = "Jet privé du label", prix = 75000000, revenu = 25000, position = Vector2.new(-58, -112), taille = Vector2.new(30, 30) },
	{ id = "statue", nom = "Statue de la gloire", prix = 300000000, revenu = 60000, position = Vector2.new(58, -112), taille = Vector2.new(22, 22) },
}

return Batiments
