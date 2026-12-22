--!strict
-- 🏟️ L'ARÈNE
-- Construit l'arène à partir de la disposition faite dans Blender, et règle l'éclairage.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Config = require(ReplicatedStorage.Shared.Config)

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

-- Les armes détaillées (VelociteArmes.glb importé dans Studio) : on range le modèle dans
-- ReplicatedStorage, ou on le charge depuis Roblox avec son ID s'il a été enregistré.
function Arene.rangerArmesImportees()
	local nom = Config.ARMES_3D.NOM_MODELE
	if ReplicatedStorage:FindFirstChild(nom) then
		return
	end
	for _, lieu in { workspace, ServerStorage } :: { Instance } do
		local trouve = lieu:FindFirstChild(nom)
		if trouve then
			trouve.Parent = ReplicatedStorage
			return
		end
	end
	local id = tonumber(ReplicatedStorage:GetAttribute("IdArmes")) or Config.ARMES_3D.ID_MODELE
	if not id or id <= 0 then
		warn("[Velocite] Armes détaillées pas encore importées : formes simples utilisées. Voir le README (Importer 3D > VelociteArmes.glb).")
		return
	end
	local ok, resultat = pcall(function()
		return InsertService:LoadAsset(id)
	end)
	if not ok or not resultat then
		warn(`[Velocite] Impossible de charger les armes (ID {id}) : {resultat}`)
		-- affiché dans le menu SKINS
		ReplicatedStorage:SetAttribute("ErreurArmes", `Roblox refuse l'ID {id} : {string.sub(tostring(resultat), 1, 120)}`)
		return
	end
	-- on garde tout ce que contient l'ID : les pièces sont retrouvées par leur nom, même rangées plus bas
	resultat.Name = nom
	if not resultat:FindFirstChild("Pulsar_Corps", true) then
		warn(`[Velocite] L'ID {id} se charge, mais ne contient pas les armes (pièce « Pulsar_Corps » introuvable).`)
		ReplicatedStorage:SetAttribute("ErreurArmes", `L'ID {id} ne contient pas les armes : enregistre le modèle VelociteArmes en entier.`)
	end
	resultat.Parent = ReplicatedStorage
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
	-- Nuit sous les étoiles : la lumière vient surtout des néons et des projecteurs placés dans
	-- Blender (voir « a.lumiere(...) » dans blender/generer_modeles.py).
	Lighting.ClockTime = 0
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 1.6
	Lighting.ExposureCompensation = 0.3
	Lighting.Ambient = Color3.fromRGB(38, 40, 62)
	Lighting.OutdoorAmbient = Color3.fromRGB(72, 78, 112)
	Lighting.ColorShift_Top = Color3.fromRGB(120, 140, 200)
	Lighting.ColorShift_Bottom = Color3.fromRGB(40, 20, 60)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.85
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25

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

	local ciel = effet("Sky", "Ciel") :: Sky
	ciel.StarCount = 4500
	ciel.CelestialBodiesShown = true
	ciel.MoonAngularSize = 14

	local halo = effet("BloomEffect", "Halo") :: BloomEffect
	halo.Intensity = 0.9
	halo.Size = 26
	halo.Threshold = 1.15

	local couleur = effet("ColorCorrectionEffect", "Couleurs") :: ColorCorrectionEffect
	couleur.Brightness = 0.02
	couleur.Contrast = 0.16
	couleur.Saturation = 0.18
	couleur.TintColor = Color3.fromRGB(235, 240, 255)

	local atmosphere = effet("Atmosphere", "Brume") :: Atmosphere
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(58, 66, 118)
	atmosphere.Decay = Color3.fromRGB(34, 22, 66)
	atmosphere.Glare = 0.35
	atmosphere.Haze = 1.6

	local rayons = effet("SunRaysEffect", "Rayons") :: SunRaysEffect
	rayons.Intensity = 0.04
	rayons.Spread = 0.6
end

return Arene
