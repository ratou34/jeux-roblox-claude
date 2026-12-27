-- 📅 LES QUÊTES DU JOUR
-- Chaque jour, chaque joueur reçoit 3 quêtes tirées au hasard dans cette liste,
-- avec une difficulté au hasard (une des 3 valeurs de `cibles`).
-- `type` :
--   « auditions » : faire des auditions
--   « rares »     : obtenir des artistes Rare ou mieux
--   « clics »     : cliquer sur « Promouvoir »
--   « ventes »    : vendre des artistes
--   « fusions »   : faire des fusions dorées
--   « minutes »   : jouer un certain nombre de minutes
--   « concerts »  : réussir des concerts du serveur
--   « frenesie »  : cliquer sur « Promouvoir » pendant les frénésies
--   « cadeaux »   : ouvrir des cadeaux de temps de jeu 🎁
-- `minutes` : la récompense vaut ce nombre de minutes de tes revenus (au moins MINIMUM $),
-- multiplié par la difficulté (x1, x2 ou x3).

export type Quete = {
	id: string,
	texte: string, -- %d est remplacé par la cible.
	type: string,
	cibles: { number },
	minutes: number,
}

local Quetes = {
	NOMBRE_PAR_JOUR = 3,
	MINIMUM = 300,
	liste = {
		{ id = "auditions", texte = "Fais %d auditions", type = "auditions", cibles = { 10, 25, 50 }, minutes = 3 },
		{ id = "rares", texte = "Obtiens %d artistes Rare ou mieux", type = "rares", cibles = { 2, 5, 10 }, minutes = 4 },
		{ id = "clics", texte = "Clique %d fois sur Promouvoir", type = "clics", cibles = { 100, 250, 500 }, minutes = 2.5 },
		{ id = "ventes", texte = "Vends %d artistes", type = "ventes", cibles = { 3, 6, 12 }, minutes = 2.5 },
		{ id = "fusions", texte = "Fais %d fusion(s) dorée(s)", type = "fusions", cibles = { 1, 2, 3 }, minutes = 5 },
		{ id = "minutes", texte = "Joue %d minutes", type = "minutes", cibles = { 10, 20, 30 }, minutes = 3 },
		{ id = "concerts", texte = "Réussis %d concert(s) du serveur", type = "concerts", cibles = { 1, 2, 3 }, minutes = 3 },
		{ id = "frenesie", texte = "Clique %d fois pendant les frénésies 🔥", type = "frenesie", cibles = { 50, 120, 250 }, minutes = 3 },
		{ id = "cadeaux", texte = "Ouvre %d cadeaux de temps de jeu 🎁", type = "cadeaux", cibles = { 2, 3, 4 }, minutes = 3 },
	} :: { Quete },
}

-- Les quêtes d'un joueur pour un jour donné : toujours les mêmes pour ce jour-là.
function Quetes.duJour(userId: number, jour: number): { { quete: Quete, cible: number, difficulte: number } }
	local aleatoire = Random.new(jour * 7919 + userId % 100000)
	local restantes = table.clone(Quetes.liste)
	local choisies = {}
	for _ = 1, math.min(Quetes.NOMBRE_PAR_JOUR, #restantes) do
		local quete = table.remove(restantes, aleatoire:NextInteger(1, #restantes)) :: Quete
		local difficulte = aleatoire:NextInteger(1, #quete.cibles)
		table.insert(choisies, { quete = quete, cible = quete.cibles[difficulte], difficulte = difficulte })
	end
	return choisies
end

return Quetes
