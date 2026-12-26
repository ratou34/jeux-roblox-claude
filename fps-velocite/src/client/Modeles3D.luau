--!strict
-- 🧩 COPIER UN MODÈLE 3D DES GRANDES CARTES sur l'écran du joueur (décor seulement : aucune collision, aucune ombre)
-- Les modèles sont rangés par le serveur dans ReplicatedStorage.DecorsRanges (server/Decors.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Decors3D = require(ReplicatedStorage.Shared.Decors3D)

local Modeles3D = {}

export type Morceau = { mesh: MeshPart, taille: Vector3, place: CFrame, couleur: Color3, neon: boolean }

-- Les morceaux d'un modèle, placés autour de `origine` (nil : pas chargé).
-- `couleurs` : celles des néons (NeonA, NeonB, NeonC) ; `etire` : l'agrandir ou l'étirer.
local function plan(nom: string, etire: Vector3, couleurs: { [string]: Color3 }, origine: Vector3): { Morceau }?
	local def = Decors3D[nom]
	local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
	if not def or not reserve then
		return nil
	end
	local retourne = if reserve:GetAttribute("Inverse_" .. def.carte) then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local l: { Morceau } = {}
	for zone, piece in def.pieces do
		local m = reserve:FindFirstChild(`D_{nom}_{zone}`)
		if not m or not m:IsA("MeshPart") then
			return nil
		end
		table.insert(l, {
			mesh = m, taille = piece.taille * etire, place = CFrame.new((piece.centre - origine) * etire) * retourne,
			couleur = couleurs[zone] or Color3.new(1, 1, 1), neon = string.sub(zone, 1, 4) == "Neon",
		})
	end
	return l
end

-- … autour de son milieu
function Modeles3D.plan(nom: string, ech: number, couleurs: { [string]: Color3 }): { Morceau }?
	local def = Decors3D[nom]
	return if def then plan(nom, Vector3.one * ech, couleurs, def.centre) else nil
end

-- Un morceau, prêt à être placé
function Modeles3D.part(m: Morceau, parent: Instance): MeshPart
	local x = m.mesh:Clone()
	if m.neon then -- (sans la peinture du modèle)
		x:ClearAllChildren()
		pcall(function()
			x.TextureID = ""
		end)
		x.Material = Enum.Material.Neon
	end
	x.Transparency = 0
	x.Size = m.taille
	x.Color = m.couleur
	x.Anchored = true
	x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = false, false, false, false
	x.Parent = parent
	return x
end

-- Un modèle entier, posé sur son pied. Renvoie faux s'il n'est pas chargé.
function Modeles3D.poser(nom: string, cf: CFrame, etire: Vector3, couleurs: { [string]: Color3 }, parent: Instance): boolean
	local l = plan(nom, etire, couleurs, Vector3.zero)
	if not l then
		return false
	end
	for _, m in l do
		Modeles3D.part(m, parent).CFrame = cf * m.place
	end
	return true
end

return Modeles3D
