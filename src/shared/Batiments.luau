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
	{ id = "garage", nom = "Garage du label", prix = 0, revenu = 1, position = Vector2.new(-50, 15), taille = Vector2.new(22, 20) },
	{ id = "micro", nom = "Coin micro", prix = 100, revenu = 3, position = Vector2.new(-50, -20), taille = Vector2.new(16, 14) },
	{ id = "studio", nom = "Petit studio", prix = 750, revenu = 10, position = Vector2.new(0, 15), taille = Vector2.new(26, 20) },
	{ id = "repetition", nom = "Salle de répétition", prix = 4000, revenu = 30, position = Vector2.new(0, -20), taille = Vector2.new(26, 20) },
	{ id = "bureaux", nom = "Bureaux du label", prix = 20000, revenu = 90, position = Vector2.new(50, 15), taille = Vector2.new(24, 22) },
	{ id = "scene", nom = "Scène de concert", prix = 100000, revenu = 250, position = Vector2.new(50, -20), taille = Vector2.new(28, 20) },
	{ id = "usine", nom = "Usine de vinyles", prix = 500000, revenu = 700, position = Vector2.new(-50, -58), taille = Vector2.new(30, 26) },
	{ id = "radio", nom = "Station radio", prix = 2500000, revenu = 2000, position = Vector2.new(0, -58), taille = Vector2.new(22, 22) },
	{ id = "tour", nom = "Tour du label", prix = 12000000, revenu = 5500, position = Vector2.new(50, -58), taille = Vector2.new(22, 22) },
	{ id = "stade", nom = "Stade géant", prix = 60000000, revenu = 15000, position = Vector2.new(0, -112), taille = Vector2.new(70, 46) },
	{ id = "jet", nom = "Jet privé du label", prix = 300000000, revenu = 40000, position = Vector2.new(-58, -112), taille = Vector2.new(30, 30) },
	{ id = "statue", nom = "Statue de la gloire", prix = 1500000000, revenu = 110000, position = Vector2.new(58, -112), taille = Vector2.new(22, 22) },
}

return Batiments
