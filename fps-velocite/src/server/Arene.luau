--!strict
-- 🏟️ L'ARÈNE
-- Construit l'arène à partir de la disposition faite dans Blender, et règle l'éclairage.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)

export type Infos = {
	apparitions: { CFrame },
	soins: { Model },
}

local Arene = {}

-- Si le modèle importé depuis le FBX a été laissé dans Workspace ou ServerStorage,
-- on le range dans ReplicatedStorage pour que les joueurs le voient aussi.
function Arene.rangerModelesImportes()
	if ReplicatedStorage:FindFirstChild("ModelesBlender") then
		return
	end
	for _, lieu in { workspace, ServerStorage } :: { Instance } do
		local trouve = lieu:FindFirstChild("ModelesBlender")
		if trouve then
			trouve.Parent = ReplicatedStorage
			return
		end
	end
	warn("[Velocite] Pas de modèle « ModelesBlender » : l'arène utilise les formes simples. Voir le README pour importer le FBX.")
end

function Arene.construire(): Infos
	local dossier = Instance.new("Folder")
	dossier.Name = "Arene"
	local infos: Infos = { apparitions = {}, soins = {} }

	for _, element in Assembleur.carte() do
		local nom: string, cf: CFrame, attributs: { [string]: any } = element[1], element[2], element[3]
		local modele = Assembleur.construire(nom, { ancre = true })
		modele:PivotTo(cf)
		for cle, valeur in attributs do
			modele:SetAttribute(cle, valeur)
		end
		if nom == "Trampoline" then
			CollectionService:AddTag(modele, "Trampoline")
		elseif nom == "PointGrappin" then
			CollectionService:AddTag(modele, "PointGrappin")
		elseif nom == "Apparition" then
			-- on regarde vers le centre de l'arène
			local pos = cf.Position + Vector3.new(0, 3.5, 0)
			local centre = Vector3.new(0, pos.Y, 0)
			table.insert(infos.apparitions, CFrame.lookAt(pos, centre))
		elseif nom == "Soin" then
			modele:SetAttribute("Disponible", true)
			CollectionService:AddTag(modele, "Soin")
			table.insert(infos.soins, modele)
		end
		modele.Parent = dossier
	end

	dossier.Parent = workspace

	local effets = Instance.new("Folder")
	effets.Name = "Effets"
	effets.Parent = workspace

	return infos
end

function Arene.eclairage()
	Lighting.ClockTime = 0
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(70, 74, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(95, 100, 135)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true

	local function effet(classe: string, nom: string): Instance
		local existant = Lighting:FindFirstChild(nom)
		if existant then
			return existant
		end
		local e = Instance.new(classe)
		e.Name = nom
		e.Parent = Lighting
		return e
	end

	local flou = effet("BloomEffect", "Halo") :: BloomEffect
	flou.Intensity = 0.7
	flou.Size = 28
	flou.Threshold = 1.4

	local couleur = effet("ColorCorrectionEffect", "Couleurs") :: ColorCorrectionEffect
	couleur.Contrast = 0.12
	couleur.Saturation = 0.15
	couleur.TintColor = Color3.fromRGB(235, 240, 255)

	local atmosphere = effet("Atmosphere", "Brume") :: Atmosphere
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(40, 50, 90)
	atmosphere.Decay = Color3.fromRGB(20, 20, 45)
	atmosphere.Glare = 0
	atmosphere.Haze = 1.2
end

return Arene
