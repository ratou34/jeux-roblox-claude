-- Les niveaux de rareté des artistes, du plus courant au plus rare.

export type Rarete = {
	nom: string,
	couleur: Color3,
	ordre: number,
	multiplicateur: number, -- Combien de fois plus l'artiste rapporte qu'un « Commun ».
}

local Raretes: { [string]: Rarete } = {
	Commun = { nom = "Commun", couleur = Color3.fromRGB(200, 200, 200), ordre = 1, multiplicateur = 1 },
	PeuCommun = { nom = "Peu commun", couleur = Color3.fromRGB(90, 220, 110), ordre = 2, multiplicateur = 2 },
	Rare = { nom = "Rare", couleur = Color3.fromRGB(70, 160, 255), ordre = 3, multiplicateur = 4 },
	Epique = { nom = "Épique", couleur = Color3.fromRGB(180, 90, 255), ordre = 4, multiplicateur = 10 },
	Legendaire = { nom = "Légendaire", couleur = Color3.fromRGB(255, 200, 40), ordre = 5, multiplicateur = 25 },
	Mythique = { nom = "Mythique", couleur = Color3.fromRGB(255, 70, 140), ordre = 6, multiplicateur = 75 },
}

return Raretes
