--!strict
-- 🎮 LES MODES DE JEU
--   Melee      chacun pour soi : une élimination = un point
--   Surtension un noyau d'énergie à garder : on marque en le portant, et surtout en allant vite
-- Le mode en cours est dans l'attribut « Mode » de ReplicatedStorage (posé par server/Partie.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modes = {}

export type Mode = { id: string, nom: string, regle: string, but: number, duree: number, unite: string }

Modes.ORDRE = { "Melee", "Surtension" }

Modes.liste = {
	Melee = { id = "Melee", nom = "MÊLÉE", regle = "Chacun pour soi : élimine tes adversaires.", but = 25, duree = 8 * 60, unite = "éliminations" },
	Surtension = { id = "Surtension", nom = "SURTENSION", regle = "Porte le noyau et cours : plus tu vas vite, plus tu marques.", but = 100, duree = 7 * 60, unite = "points" },
} :: { [string]: Mode }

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
