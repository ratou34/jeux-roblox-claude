-- 💰 BOUTIQUE ROBUX
-- Vérifie les Game Pass et donne les récompenses des produits achetés.
-- Les ID se règlent dans ReplicatedStorage > Shared > Config.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Actions = {
	-- Appelées après un achat. Elles renvoient `true` si la récompense a bien été donnée.
	produits: { [number]: (player: Player) -> boolean },
	-- Appelée quand un joueur vient d'acheter un Game Pass pendant la partie.
	surNouveauPass: (player: Player, nomDuPass: string) -> (),
}

local Boutique = {}

-- passes[player][NOM_DU_PASS] = true/false
local passes: { [Player]: { [string]: boolean } } = {}
local achatsDejaTraites: { [string]: boolean } = {}

local function nomDuPass(idDuPass: number): string?
	for nom, id in Config.GAME_PASS do
		if id ~= 0 and id == idDuPass then
			return nom
		end
	end
	return nil
end

-- Le joueur possède-t-il ce Game Pass ? (`nom` = ARGENT_X2, VIP ou OREILLE_D_OR)
function Boutique.possede(player: Player, nom: string): boolean
	local id = (Config.GAME_PASS :: any)[nom]
	if not id or id == 0 then
		return false
	end
	local cache = passes[player]
	if not cache then
		cache = {}
		passes[player] = cache
	end
	if cache[nom] ~= nil then
		return cache[nom]
	end
	local ok, possede = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	if ok then
		cache[nom] = possede == true
		return possede == true
	end
	-- Roblox n'a pas répondu : on considère « non » pendant 30 secondes, puis on redemandera.
	-- (Sinon on redemanderait chaque seconde et Roblox finirait par nous bloquer.)
	cache[nom] = false
	task.delay(30, function()
		local cacheActuel = passes[player]
		if cacheActuel and cacheActuel[nom] == false then
			cacheActuel[nom] = nil
		end
	end)
	return false
end

-- Vérifie tous les Game Pass d'un joueur d'un coup (à son arrivée).
function Boutique.chargerPasses(player: Player)
	for nom in Config.GAME_PASS do
		Boutique.possede(player, nom)
	end
end

function Boutique.demarrer(actions: Actions)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, idDuPass, achete)
		local nom = nomDuPass(idDuPass)
		if achete and nom then
			local cache = passes[player] or {}
			cache[nom] = true
			passes[player] = cache
			actions.surNouveauPass(player, nom)
		end
	end)

	-- Roblox appelle cette fonction à chaque achat d'un produit (même plusieurs fois
	-- si on ne répond pas « PurchaseGranted »). Il faut donc donner la récompense
	-- une seule fois, puis répondre « PurchaseGranted ».
	MarketplaceService.ProcessReceipt = function(recu)
		if achatsDejaTraites[recu.PurchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local player = Players:GetPlayerByUserId(recu.PlayerId)
		local donnerRecompense = actions.produits[recu.ProductId]
		if not player or not donnerRecompense then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, donne = pcall(donnerRecompense, player)
		if ok and donne then
			achatsDejaTraites[recu.PurchaseId] = true
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		warn("[Boutique] Récompense non donnée pour l'achat " .. tostring(recu.PurchaseId) .. " : " .. tostring(donne))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	Players.PlayerRemoving:Connect(function(player)
		passes[player] = nil
	end)
end

return Boutique
