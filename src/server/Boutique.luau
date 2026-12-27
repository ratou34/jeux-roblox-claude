-- 💰 BOUTIQUE ROBUX
-- Vérifie les Game Pass et donne les récompenses des produits achetés.
-- Les ID se règlent dans ReplicatedStorage > Shared > Config.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(script.Parent.Donnees)

export type Actions = {
	-- Appelées après un achat. Elles renvoient `true` si la récompense a bien été donnée.
	produits: { [number]: (player: Player) -> boolean },
	-- Appelée quand un joueur vient d'acheter un Game Pass pendant la partie.
	surNouveauPass: (player: Player, nomDuPass: string) -> (),
}

local Boutique = {}

-- passes[player][NOM_DU_PASS] = true/false
local passes: { [Player]: { [string]: boolean } } = {}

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

	-- Roblox appelle cette fonction à chaque achat d'un produit, et la rappelle plus tard
	-- (même sur un autre serveur) tant qu'on ne répond pas « PurchaseGranted ».
	-- Méthode conseillée par Roblox, pour que le joueur ne perde jamais ses Robux :
	--   1. on donne la récompense une seule fois (le numéro d'achat est noté dans sa sauvegarde) ;
	--   2. on sauvegarde tout de suite ;
	--   3. on répond « PurchaseGranted » seulement si la sauvegarde a réussi.
	MarketplaceService.ProcessReceipt = function(recu)
		local player = Players:GetPlayerByUserId(recu.PlayerId)
		local donnerRecompense = actions.produits[recu.ProductId]
		local profil = player and Donnees.obtenir(player)
		-- Sauvegarde pas chargée (ou en panne) : on réessaiera plus tard.
		if not player or not donnerRecompense or not profil or not Donnees.peutSauvegarder(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local numero = tostring(recu.PurchaseId)
		if not table.find(profil.achatsTraites, numero) then
			local ok, donne = pcall(donnerRecompense, player)
			if not ok or not donne then
				warn("[Boutique] Récompense non donnée pour l'achat " .. numero .. " : " .. tostring(donne))
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			table.insert(profil.achatsTraites, numero)
			-- On garde seulement les 50 derniers numéros (largement assez).
			while #profil.achatsTraites > 50 do
				table.remove(profil.achatsTraites, 1)
			end
		end
		if Donnees.sauvegarder(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	Players.PlayerRemoving:Connect(function(player)
		passes[player] = nil
	end)
end

return Boutique
