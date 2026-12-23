--!strict
-- 🗺️ OÙ SONT LES MURS : la carte de la partie, les arènes de duel, et le centre d'entraînement
-- quand il est construit.
-- Le mouvement, le grappin, la visée et les tirs lancent leurs rayons seulement là-dedans.

local Lieux = {}

function Lieux.solides(): { Instance }
	local liste: { Instance } = {}
	for _, nom in { "Arene", "Duels", "Entrainement" } do
		local l = workspace:FindFirstChild(nom)
		if l then
			table.insert(liste, l)
		end
	end
	return liste
end

return Lieux
