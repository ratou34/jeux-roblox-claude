--!strict
-- 🎭 LE STYLE D'UN BOT EN DUEL : il change sa façon de jouer, jamais ses dégâts ni sa précision.
-- Il est annoncé à la présentation : à toi de t'adapter.

export type Style = {
	id: string,
	nom: string,
	conseil: string, -- affiché à la présentation d'un 1V1
	distance: number, -- où il aime se battre (studs)
	peur: number, -- sous ce nombre de points de vie, il se met à l'abri
	courir: number, -- chance de courir plutôt que de bondir
	sauts: number, -- à quelle fréquence il saute en se battant (1 : normal)
	esquive: number, -- la même chose pour ses dashs d'esquive
	patience: number, -- secondes avant d'aller chercher quelqu'un qui se cache
	eventail: number, -- sous cette distance, il sort l'Éventail
	comete: number, -- chance de prendre la Comète
}

local StylesBots = {}

StylesBots.liste = {
	{ id = "fonceur", nom = "Fonceur", conseil = "Il te colle : garde tes distances", distance = 11, peur = 18, courir = 0.75, sauts = 1, esquive = 1, patience = 1.2, eventail = 32, comete = 0.05 },
	{ id = "acrobate", nom = "Acrobate", conseil = "Il est souvent en l'air : vise où il va atterrir", distance = 24, peur = 38, courir = 0.4, sauts = 2.6, esquive = 1.6, patience = 2.5, eventail = 18, comete = 0.16 },
	{ id = "tireur", nom = "Tireur", conseil = "Il reste loin : approche à couvert", distance = 44, peur = 38, courir = 0.85, sauts = 0.5, esquive = 0.8, patience = 4, eventail = 10, comete = 0.1 },
	{ id = "malin", nom = "Malin", conseil = "Blessé, il court se soigner : ne le lâche pas", distance = 28, peur = 62, courir = 0.7, sauts = 1, esquive = 1.2, patience = 3, eventail = 18, comete = 0.35 },
} :: { Style }

function StylesBots.de(id: any): Style?
	for _, s in StylesBots.liste do
		if s.id == id then
			return s
		end
	end
	return nil
end

return StylesBots
