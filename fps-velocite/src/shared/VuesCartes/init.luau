--!strict
-- 🧩 LES VUES 3D DES CARTES dans les menus : ce qu'on voit de chaque carte depuis un beau point de vue, avec les vrais morceaux du décor
-- (client/CartesUI.luau les montre, comme les coffres). Aucune image à envoyer sur Roblox.
-- Un fichier par carte, lu seulement quand on la montre ; ils sont faits par blender/affiche/cartes/ecrire_vues.py.

export type Vue = { champ: number, ambiante: Color3, soleil: Color3, haut: Color3, bas: Color3, pieces: string }
-- une pièce : le modèle (« D_… ») ou la forme, la matière, la taille, la place et l'orientation devant la caméra, la couleur, la transparence
export type Piece = { nom: string, matiere: string, taille: Vector3, place: CFrame, couleur: Color3, transparence: number }

local VuesCartes = {}

-- Largeur / hauteur de la vue : au-delà, il manquerait des morceaux sur les bords
VuesCartes.RAPPORT_DUEL = 1.56
VuesCartes.RAPPORT_GRANDE = 1

function VuesCartes.trouver(id: string): Vue?
	local m = script:FindFirstChild(id)
	return if m and m:IsA("ModuleScript") then (require :: any)(m) else nil
end

function VuesCartes.lire(pieces: string): { Piece }
	local l: { Piece } = {}
	for _, ligne in string.split(pieces, "\n") do
		local m = string.split(ligne, ",")
		if #m < 16 then
			continue
		end
		local function n(i: number): number
			return tonumber(m[i]) or 0
		end
		table.insert(l, {
			nom = m[1], matiere = m[2], taille = Vector3.new(n(3), n(4), n(5)), place = CFrame.new(n(6), n(7), n(8), n(9), n(10), n(11), n(12)),
			couleur = Color3.fromRGB(n(13), n(14), n(15)), transparence = n(16),
		})
	end
	return l
end

return VuesCartes
