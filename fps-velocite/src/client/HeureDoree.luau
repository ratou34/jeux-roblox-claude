--!strict
-- 🌟 L'HEURE DORÉE, côté joueur : la phrase à afficher (la règle : Economie.heureDoree)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economie = require(ReplicatedStorage.Shared.Economie)

local HeureDoree = {}

-- « encore 42 min » pendant, « à 19 h » (l'heure de chez lui) avant. Vrai : c'est maintenant.
function HeureDoree.texte(): (string, boolean)
	local t = os.time()
	local maintenant, reste = Economie.heureDoree(t)
	if maintenant then
		return `HEURE DORÉE : tout compte ×{Economie.HEURE_DOREE}, encore {math.max(1, math.ceil(reste / 60))} min`, true
	end
	local d = os.date("*t", math.floor(t + reste)) :: any
	return `Heure dorée à {d.hour} h{if d.min > 0 then string.format(" %02d", d.min) else ""} : Éclats et pass ×{Economie.HEURE_DOREE}`, false
end

return HeureDoree
