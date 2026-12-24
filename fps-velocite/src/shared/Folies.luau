--!strict
-- 🎲 LA FOLIE DU JOUR : un 1V1 rapide avec une règle spéciale, la même pour tout le monde pendant une journée.
-- On n'y gagne ni ne perd de trophées. La règle en cours est dans l'attribut « Folie » de chaque combattant
-- (posé par server/Duels.luau) ; le serveur et l'écran du joueur la lisent tous les deux ici.

local Folies = {}

export type Folie = {
	id: string,
	nom: string,
	regle: string, -- affichée avant le duel
	icone: string,
	arme: string?, -- imposée à tout le monde
	gravite: number?, -- part de la gravité normale
	saut: number?, -- hauteur du saut (1 : normale)
	tetes: boolean?, -- presque rien dans le corps, énorme dans la tête
	fragile: boolean?, -- un seul tir suffit
	vol: number?, -- part des dégâts rendue en vie à celui qui les fait
	dash: number?, -- temps de recharge du dash (1 : normal)
	melange: boolean?, -- une autre règle à chaque manche
}

-- Une par jour, dans cet ordre
Folies.ORDRE = { "Chaos", "Lune", "Verre", "Vampire", "Voltige", "Roquettes", "Tetes", "Snipers", "Dash", "Corps" }

Folies.liste = {
	Lune = { id = "Lune", nom = "Gravité lunaire", regle = "Tu sautes très haut et tu retombes tout doucement.", icone = "air", gravite = 0.4, saut = 1.7 },
	Verre = { id = "Verre", nom = "Fragiles", regle = "Tout le monde au sniper, et une seule balle suffit.", icone = "tir", arme = "Aiguille", fragile = true },
	Vampire = { id = "Vampire", nom = "Vampires", regle = "Chaque tir qui touche te rend de la vie.", icone = "vie", vol = 0.6 },
	Roquettes = { id = "Roquettes", nom = "Roquettes sur la Lune", regle = "Que des roquettes, et presque plus de gravité.", icone = "trampoline", arme = "Comete", gravite = 0.5, saut = 1.5 },
	Tetes = { id = "Tetes", nom = "Têtes seulement", regle = "Dans le corps, tes tirs ne font presque rien.", icone = "tete", arme = "Pulsar", tetes = true },
	Dash = { id = "Dash", nom = "Dash à gogo", regle = "Le dash se recharge presque tout de suite.", icone = "dash", dash = 0.2 },
	Voltige = { id = "Voltige", nom = "Voltige", regle = "Presque plus de gravité, et le dash revient vite.", icone = "enchainement", gravite = 0.45, saut = 1.5, dash = 0.3 },
	Snipers = { id = "Snipers", nom = "Snipers volants", regle = "Tout le monde au sniper, et presque plus de gravité.", icone = "tir", arme = "Aiguille", gravite = 0.45, saut = 1.6 },
	Corps = { id = "Corps", nom = "Corps à corps", regle = "Que des Éventails, et le dash se recharge vite.", icone = "dash", arme = "Eventail", dash = 0.35 },
	Chaos = { id = "Chaos", nom = "Chaos total", regle = "Une autre règle folle à chaque manche.", icone = "eclair", melange = true },
} :: { [string]: Folie }

Folies.CORPS = 0.1 -- « Têtes seulement » : part des dégâts dans le corps
Folies.TETE = 1.6 -- et dans la tête

function Folies.duJour(t: number): Folie
	return Folies.liste[Folies.ORDRE[t // 86400 % #Folies.ORDRE + 1]]
end

-- La règle que suit ce combattant en ce moment (nil : aucune)
function Folies.de(c: Instance?): Folie?
	local id = c and c:GetAttribute("Folie")
	return if typeof(id) == "string" then Folies.liste[id] else nil
end

return Folies
