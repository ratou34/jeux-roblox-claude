-- 🎯 LES OBJECTIFS
-- Des missions à accomplir, chacune avec une récompense à réclamer.
-- `type` :
--   « batiment »   : posséder le bâtiment `cible` (son id)
--   « auditions »  : faire `cible` auditions au total
--   « decouverts » : découvrir `cible` artistes différents (index)
--   « fusions »    : faire `cible` fusions dorées
--   « clics »      : cliquer `cible` fois sur « Promouvoir »
--   « rebirths »   : faire `cible` rebirths
--   « concerts »   : réussir `cible` concerts du serveur
--   « frenesie »   : faire `cible` clics pendant une seule frénésie (record)
-- `minutes` : la récompense vaut ce nombre de minutes de tes revenus
-- (au moins `minimum` $).

export type Objectif = {
	id: string,
	texte: string,
	type: string,
	cible: number | string,
	minutes: number,
	minimum: number,
}

local Objectifs: { Objectif } = {
	{ id = "premier_artiste", texte = "Fais passer ta première audition", type = "auditions", cible = 1, minutes = 3, minimum = 60 },
	{ id = "micro", texte = "Construis le Coin micro", type = "batiment", cible = "micro", minutes = 3, minimum = 100 },
	{ id = "studio", texte = "Construis le Petit studio", type = "batiment", cible = "studio", minutes = 3, minimum = 300 },
	{ id = "clics_100", texte = "Clique 100 fois sur Promouvoir", type = "clics", cible = 100, minutes = 3, minimum = 300 },
	{ id = "auditions_10", texte = "Fais 10 auditions", type = "auditions", cible = 10, minutes = 4, minimum = 500 },
	{ id = "decouverts_5", texte = "Découvre 5 artistes différents", type = "decouverts", cible = 5, minutes = 4, minimum = 800 },
	{ id = "bureaux", texte = "Construis les Bureaux du label", type = "batiment", cible = "bureaux", minutes = 4, minimum = 5000 },
	{ id = "fusion_1", texte = "Fais ta première fusion dorée", type = "fusions", cible = 1, minutes = 5, minimum = 5000 },
	{ id = "decouverts_10", texte = "Découvre 10 artistes différents", type = "decouverts", cible = 10, minutes = 5, minimum = 10000 },
	{ id = "usine", texte = "Construis l'Usine de vinyles", type = "batiment", cible = "usine", minutes = 5, minimum = 100000 },
	{ id = "auditions_50", texte = "Fais 50 auditions", type = "auditions", cible = 50, minutes = 5, minimum = 100000 },
	{ id = "clics_1000", texte = "Clique 1 000 fois sur Promouvoir", type = "clics", cible = 1000, minutes = 5, minimum = 100000 },
	{ id = "frenesie_150", texte = "Fais 150 clics pendant une frénésie", type = "frenesie", cible = 150, minutes = 5, minimum = 100000 },
	{ id = "concerts_3", texte = "Réussis 3 concerts du serveur", type = "concerts", cible = 3, minutes = 5, minimum = 100000 },
	{ id = "tour", texte = "Construis la Tour du label", type = "batiment", cible = "tour", minutes = 6, minimum = 2000000 },
	{ id = "decouverts_18", texte = "Découvre 18 artistes différents", type = "decouverts", cible = 18, minutes = 6, minimum = 2000000 },
	{ id = "stade", texte = "Construis le Stade géant", type = "batiment", cible = "stade", minutes = 6, minimum = 10000000 },
	{ id = "fusions_5", texte = "Fais 5 fusions dorées", type = "fusions", cible = 5, minutes = 6, minimum = 10000000 },
	{ id = "rebirth_1", texte = "Fais ton premier rebirth", type = "rebirths", cible = 1, minutes = 8, minimum = 1000 },
	{ id = "auditions_200", texte = "Fais 200 auditions", type = "auditions", cible = 200, minutes = 8, minimum = 1000000 },
	{ id = "decouverts_24", texte = "Découvre 24 artistes différents", type = "decouverts", cible = 24, minutes = 10, minimum = 50000000 },
	{ id = "statue", texte = "Construis la Statue de la gloire", type = "batiment", cible = "statue", minutes = 10, minimum = 100000000 },
	{ id = "rebirth_3", texte = "Fais 3 rebirths", type = "rebirths", cible = 3, minutes = 10, minimum = 1000000 },
	{ id = "decouverts_30", texte = "Découvre 30 artistes (le Casting du Panthéon t'attend !)", type = "decouverts", cible = 30, minutes = 10, minimum = 1000000000 },
	{ id = "index_complet", texte = "Complète tout l'index (34 artistes)", type = "decouverts", cible = 34, minutes = 12, minimum = 500000000 },
	{ id = "rebirth_5", texte = "Fais 5 rebirths", type = "rebirths", cible = 5, minutes = 15, minimum = 10000000 },
	{ id = "rebirth_7", texte = "Fais 7 rebirths", type = "rebirths", cible = 7, minutes = 20, minimum = 100000000 },
}

return Objectifs
