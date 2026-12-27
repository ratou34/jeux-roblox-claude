--!strict
-- 📷 LES PHOTOS DES CARTES, pour les choisir dans les menus. Elles sont rangées sur deux grandes images de 1024 × 1024
-- (publication/photos_maps/, faites par blender/affiche/cartes/faire.sh) : une seule à charger pour les douze arènes de duel.
-- Leurs ID sont dans Config.PHOTOS_CARTES ; le serveur (server/PhotosCartes.luau) trouve l'adresse de l'image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Feuille = { colonnes: number, cote: Vector2, cartes: { string } } -- `cote` : la taille d'une photo, en pixels

local PhotosCartes = {}

PhotosCartes.FEUILLES = {
	DUELS = {
		colonnes = 3, cote = Vector2.new(340, 218),
		cartes = { "Ruelle", "Terrasse", "Fournaise", "Sas", "Sanctuaire", "Crevasse", "Anneau", "Atrium", "Rebond", "Dedale", "Fonderie", "Arche" },
	},
	GRANDES = { colonnes = 3, cote = Vector2.new(340, 340), cartes = { "Neon", "Forge", "Temple", "Orbite", "Glacier", "Toits" } },
} :: { [string]: Feuille }

PhotosCartes.COTE = 1024 -- le côté des grandes images, en pixels
PhotosCartes.MINIATURE = 420 -- celui de leur miniature

local BORD = 2 -- on laisse deux pixels, pour ne pas voir un bout de la photo voisine

function PhotosCartes.attribut(feuille: string): string
	return "PhotosCartes_" .. feuille
end

-- La miniature que Roblox fabrique pour chaque image. Elle est publique, comme les portraits des joueurs.
function PhotosCartes.miniature(adresse: string): string
	local numero = string.match(adresse, "%d+")
	return if numero then `rbxthumb://type=Asset&id={numero}&w={PhotosCartes.MINIATURE}&h={PhotosCartes.MINIATURE}` else ""
end

-- Où est la photo de cette carte : l'adresse de la grande image, et le morceau à montrer. Rien si elle n'est pas encore en ligne.
function PhotosCartes.trouver(id: string): (string?, Vector2, Vector2)
	for nom, f in PhotosCartes.FEUILLES do
		local i = table.find(f.cartes, id)
		if i then
			local adresse = ReplicatedStorage:GetAttribute(PhotosCartes.attribut(nom))
			local coin = Vector2.new((i - 1) % f.colonnes * f.cote.X + BORD, (i - 1) // f.colonnes * f.cote.Y + BORD)
			return if typeof(adresse) == "string" and adresse ~= "" then adresse else nil, coin, f.cote - Vector2.new(BORD, BORD) * 2
		end
	end
	return nil, Vector2.zero, Vector2.zero
end

return PhotosCartes
