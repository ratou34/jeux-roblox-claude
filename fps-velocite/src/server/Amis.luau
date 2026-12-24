--!strict
-- 🤝 LE BONUS ENTRE AMIS : tant qu'un ami Roblox est sur le même serveur, ce qu'on gagne en jouant rapporte plus d'Éclats.
-- L'expérience, elle, ne change pas. L'attribut « Amis » du joueur dit combien il en a ici (Accueil.luau l'affiche).

local Players = game:GetService("Players")

local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)

local Amis = {}

local liens: { [Player]: { [Player]: boolean } } = {}

local function maj(joueur: Player)
	local n = 0
	local siens = liens[joueur]
	if siens then
		for _ in siens do
			n += 1
		end
	end
	joueur:SetAttribute("Amis", if n > 0 then n else nil)
end

-- Roblox peut ne pas répondre : on réessaie, puis on fait sans
local function sontAmis(a: Player, b: Player): boolean
	for essai = 1, 3 do
		local ok, oui = pcall(function(): boolean
			return a:IsFriendsWithAsync(b.UserId)
		end)
		if ok then
			return oui
		end
		task.wait(3 * essai)
	end
	return false
end

local function surJoueur(joueur: Player)
	if liens[joueur] then
		return
	end
	liens[joueur] = {} :: { [Player]: boolean }
	for _, autre in Players:GetPlayers() do
		if autre ~= joueur and liens[autre] then
			task.spawn(function()
				if sontAmis(joueur, autre) and liens[joueur] and liens[autre] then
					liens[joueur][autre], liens[autre][joueur] = true, true
					maj(joueur)
					maj(autre)
				end
			end)
		end
	end
end

-- Ce qu'il gagne en jouant est multiplié par ça
function Amis.part(joueur: Player): number
	return if (joueur:GetAttribute("Amis") :: number? or 0) > 0 then 1 + Economie.BONUS_AMIS else 1
end

function Amis.demarrer()
	Players.PlayerAdded:Connect(surJoueur)
	for _, j in Players:GetPlayers() do
		surJoueur(j)
	end
	Players.PlayerRemoving:Connect(function(joueur: Player)
		local siens: { [Player]: boolean } = liens[joueur] or {}
		liens[joueur] = nil
		for autre in siens do
			if liens[autre] then
				liens[autre][joueur] = nil
				maj(autre)
			end
		end
	end)
end

return Amis
