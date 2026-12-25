--!strict
-- 🔔 LE RAPPEL DU LENDEMAIN : une notification Roblox « ton skin est prêt », pour ceux qui ont accepté d'en recevoir.
-- Éteint tant que Config.RAPPELS.MESSAGE est vide : il faut d'abord écrire le texte et créer une clé sur le site de Roblox
-- (la marche à suivre est dans le README). Rien n'en dépend : si l'envoi échoue, le jeu continue normalement.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Rappels = {}

local ADRESSE = "https://apis.roblox.com/cloud/v2/"

function Rappels.actif(): boolean
	return Config.RAPPELS.MESSAGE ~= "" and game.GameId > 0
end

local function envoyer(chemin: string, corps: any?): (boolean, any)
	local ok, reponse = pcall(function(): any
		return HttpService:RequestAsync({
			Url = ADRESSE .. chemin,
			Method = "POST",
			Headers = { ["x-api-key"] = HttpService:GetSecret(Config.RAPPELS.SECRET), ["Content-Type"] = "application/json" } :: any,
			Body = if corps then HttpService:JSONEncode(corps) else nil,
		})
	end)
	return ok and reponse.Success, reponse
end

-- Programme le rappel et renvoie son numéro. Attend la réponse.
-- (il vient d'être invité à les accepter : on lui laisse le temps de répondre, et une deuxième chance)
function Rappels.programmer(joueur: Player, quand: number): string?
	if not Rappels.actif() then
		return nil
	end
	for _, attente in { 20, 70 } do
		task.wait(attente)
		if not joueur.Parent then
			return nil
		end
		local ok, reponse = envoyer(`users/{joueur.UserId}/notifications`, {
			source = { universe = `universes/{game.GameId}` },
			payload = { messageId = Config.RAPPELS.MESSAGE, type = "MOMENT", scheduleTime = DateTime.fromUnixTimestamp(quand):ToIsoDate(), analyticsData = { category = "Forge" } },
		})
		if ok then
			local lu, cree = pcall(function(): any
				return HttpService:JSONDecode(reponse.Body)
			end)
			return if lu and typeof(cree) == "table" and typeof(cree.id) == "string" then cree.id else nil
		end
	end
	return nil
end

-- Il est revenu avant : plus besoin de le lui rappeler
function Rappels.annuler(numero: any)
	if typeof(numero) == "string" and Rappels.actif() then
		task.spawn(envoyer, `notifications/{numero}:cancel`)
	end
end

function Rappels.demarrer()
	ReplicatedStorage:SetAttribute("Rappels", Rappels.actif())
end

return Rappels
