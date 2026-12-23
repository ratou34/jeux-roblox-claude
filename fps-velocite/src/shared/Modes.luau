--!strict
-- 🎮 LES MODES DE JEU
--   Melee      chacun pour soi : une élimination = un point
--   Surtension un noyau d'énergie à garder : on marque en le portant, et surtout en allant vite
--   1V1, 2V2   les duels : des manches rapides dans une petite arène (voir server/Duels.luau).
--              Plusieurs duels tournent en même temps, à côté de la grande arène.
-- Le mode en cours dans la grande arène est dans l'attribut « Mode » de ReplicatedStorage (posé par server/Partie.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modes = {}

export type Mode = { id: string, nom: string, regle: string, but: number, duree: number, unite: string }

Modes.ORDRE = { "Melee", "Surtension" }

Modes.liste = {
	Melee = { id = "Melee", nom = "MÊLÉE", regle = "Chacun pour soi : élimine tes adversaires.", but = 25, duree = 8 * 60, unite = "éliminations" },
	Surtension = { id = "Surtension", nom = "SURTENSION", regle = "Porte le noyau et cours : plus tu vas vite, plus tu marques.", but = 100, duree = 7 * 60, unite = "points" },
} :: { [string]: Mode }

-- Les duels. `equipe` : joueurs par équipe ; `manches` : à gagner ; `duree` : avant la mort subite ;
-- `amical` : aucun trophée en jeu.
export type ModeDuel = { id: string, nom: string, regle: string, equipe: number, manches: number, duree: number, amical: boolean? }

-- Ce qu'on peut dire à l'écran de fin d'un duel : des phrases toutes faites, personne n'écrit rien
Modes.PHRASES = { "Bien joué !", "Joli duel !", "Quelle visée !", "Merci !" }

Modes.DUELS = { "1V1", "2V2" }
Modes.FILES = { "1V1", "2V2", "Folie" } -- ceux qui ont une file d'attente

Modes.duel = {
	["1V1"] = { id = "1V1", nom = "1V1", regle = "Un contre un. Le premier à 5 manches gagne.", equipe = 1, manches = 5, duree = 60 },
	["2V2"] = { id = "2V2", nom = "2V2", regle = "Deux contre deux. La première équipe à 5 manches gagne.", equipe = 2, manches = 5, duree = 75 },
	-- la Folie du jour : une règle spéciale qui change chaque jour (voir Folies.luau), sans trophées en jeu
	Folie = { id = "Folie", nom = "FOLIE", regle = "Une règle folle, différente chaque jour. Le premier à 3 manches gagne.", equipe = 1, manches = 3, duree = 60, amical = true },
} :: { [string]: ModeDuel }

-- La Coupe : trois duels 1V1 à la suite, contre des bots de plus en plus forts. Une défaite et c'est fini.
-- `niveau` : ajouté au niveau des bots que le joueur affronte d'habitude.
Modes.COUPE = {
	MANCHES = 3, -- à gagner à chaque tour
	TOURS = {
		{ nom = "Quart de finale", court = "QUART", niveau = -0.1 },
		{ nom = "Demi-finale", court = "DEMI-FINALE", niveau = 0.06 },
		{ nom = "Finale", court = "FINALE", niveau = 0.2 },
	},
}

function Modes.actuel(): Mode
	local id = ReplicatedStorage:GetAttribute("Mode")
	return Modes.liste[tostring(id)] or Modes.liste.Melee
end

-- Surtension : points par seconde selon la vitesse du porteur (studs/s)
Modes.PALIERS = { { 62, 3 }, { 40, 2 }, { 18, 1 } }
Modes.POINTS_PORTEUR = 5 -- pour avoir éliminé le porteur
Modes.POINTS_ELIMINATION = 1

function Modes.gain(vitesse: number): number
	for _, p in Modes.PALIERS do
		if vitesse >= p[1] then
			return p[2]
		end
	end
	return 0
end

return Modes
