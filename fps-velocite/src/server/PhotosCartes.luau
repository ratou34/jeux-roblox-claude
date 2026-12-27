--!strict
-- 📷 LES PHOTOS DES CARTES : trouve l'adresse des deux grandes images à partir des ID de Config.PHOTOS_CARTES.
-- Roblox donne deux numéros à une image envoyée : celui du « décalque » (le plus facile à copier) et celui de l'image elle-même.
-- Les deux marchent ici.

local InsertService = game:GetService("InsertService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Photos = require(ReplicatedStorage.Shared.PhotosCartes)

local DECALQUE = 13 -- le type « Decal » de Roblox (1 : une image)

local PhotosCartes = {}

local function adresse(id: number): string?
	local ok, infos: any = pcall(function(): any
		return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Asset)
	end)
	if not ok or typeof(infos) ~= "table" then
		return nil
	elseif infos.AssetTypeId ~= DECALQUE then
		return `rbxassetid://{id}`
	end
	local bon, contenu: any = pcall(function(): any
		return InsertService:LoadAsset(id)
	end)
	if not bon or not contenu then
		return nil
	end
	local modele: Instance = contenu
	local decal = modele:FindFirstChildWhichIsA("Decal", true) :: Decal?
	local texture = if decal then decal.Texture else ""
	modele:Destroy()
	return if texture ~= "" then texture else nil
end

function PhotosCartes.demarrer()
	for nom in Photos.FEUILLES do
		local id = Config.PHOTOS_CARTES[nom]
		if id and id > 0 then
			ReplicatedStorage:SetAttribute(Photos.attribut(nom), `rbxassetid://{id}`) -- tout de suite ; corrigée ensuite si c'est un décalque
			task.spawn(function()
				for essai = 1, 4 do
					local a = adresse(id)
					if a then
						ReplicatedStorage:SetAttribute(Photos.attribut(nom), a)
						return
					end
					task.wait(4 * essai)
				end
				warn(`[PhotosCartes] Roblox n'a pas donné l'image {id} ({nom}) : est-ce le bon numéro ?`)
			end)
		end
	end
end

return PhotosCartes
