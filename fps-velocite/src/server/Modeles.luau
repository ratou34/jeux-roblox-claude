--!strict
-- 📥 TÉLÉCHARGER LES MODÈLES 3D (armes, skins, décors) avec leur ID
-- Si Roblox a un raté, on réessaie. S'il refuse, on cherche pourquoi : presque toujours, Studio (ou le jeu publié)
-- n'est pas sur le compte qui possède les modèles. Le menu affiche alors quoi faire.

local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ATTENTES = { 1.5, 4 } -- secondes avant de réessayer

local Modeles = {}

local function essayer(id: number): (Instance?, string)
	local ok, resultat: any = pcall(function(): any
		return InsertService:LoadAsset(id)
	end)
	if ok and resultat then
		return resultat, ""
	end
	local premiere = tostring(resultat)
	ok, resultat = pcall(function(): any
		return AssetService:LoadAssetAsync(id)
	end)
	if ok and resultat then
		return resultat, ""
	end
	return nil, premiere
end

-- « pas le droit » : réessayer ne changerait rien
local function interdit(message: string): boolean
	local m = string.lower(message)
	return string.find(m, "authoriz") ~= nil or string.find(m, "permission") ~= nil or string.find(m, "403") ~= nil or string.find(m, "access") ~= nil
end

-- Pourquoi Roblox refuse ce modèle, en clair
local function expliquer(id: number, message: string): string
	local ok, infos: any = pcall(function(): any
		return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Asset)
	end)
	local createur = if ok and typeof(infos) == "table" then infos.Creator else nil
	if createur and createur.CreatorType == "User" then
		local proprietaire: number, nom: string = createur.CreatorTargetId, createur.Name
		if RunService:IsStudio() then
			local fin = os.clock() + 8
			while #Players:GetPlayers() == 0 and os.clock() < fin do
				task.wait(0.2)
			end
			local joueur = Players:GetPlayers()[1]
			if joueur and joueur.UserId > 0 and joueur.UserId ~= proprietaire then
				return `Modèles 3D bloqués : ils sont au compte {nom}, mais Studio est connecté avec {joueur.Name}. Change de compte dans Studio.`
			end
		elseif game.CreatorId ~= proprietaire then
			return `Modèles 3D bloqués : ils sont au compte {nom}. Publie le jeu avec ce compte.`
		end
	end
	return `Roblox n'a pas donné le modèle {id} : {string.sub(message, 1, 110)}`
end

-- Donne le modèle, ou rien et l'explication. `surRate` : appelé si le premier essai échoue (la suite peut être longue).
function Modeles.charger(id: number, surRate: (() -> ())?): (Instance?, string)
	local contenu, message = essayer(id)
	if not contenu and surRate then
		surRate()
	end
	for _, attente in ATTENTES do
		if contenu or interdit(message) then
			break
		end
		task.wait(attente)
		contenu, message = essayer(id)
	end
	if contenu then
		return contenu, ""
	end
	return nil, expliquer(id, message)
end

return Modeles
