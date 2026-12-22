--!strict
-- 🏟️ L'ARÈNE
-- Construit l'arène à partir de la disposition faite dans Blender, et règle l'éclairage.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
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

-- Toutes les pièces d'armes attendues (Pulsar_Corps, Skin_Pulsar_Demon…)
local function piecesAttendues(ancienne: boolean): { [string]: boolean }
	local noms: { [string]: boolean } = {}
	for nom, def in Armes3D.armes do
		local pieces: { [string]: Armes3D.Piece } = if ancienne then def.anciennes else def.pieces
		for _, piece in pieces do
			noms[piece.nom] = true
		end
		for i, skin in Armes3D.skins do
			if i > 1 then
				noms[`Skin_{nom}_{skin.id}`] = true
			end
		end
	end
	return noms
end

-- Cherche les pièces d'armes dans les endroits donnés et les range ensemble dans ReplicatedStorage.
-- Peu importe le nom du modèle importé, ou s'il est rangé dans des sous-dossiers.
local function rassembler(lieux: { Instance }): (number, number)
	local attendues = piecesAttendues(false)
	local trouvees: { [string]: MeshPart } = {}
	local nb, total = 0, 0
	for _, lieu in lieux do
		for _, d in lieu:GetDescendants() do
			if d:IsA("MeshPart") then
				local nom = Assembleur.nomPieceArme(d.Name)
				if attendues[nom] then
					if trouvees[nom] then
						d.Transparency = 1 -- importé deux fois : on ne garde que la première copie
						d.CanCollide = false
					else
						trouvees[nom] = d
						nb += 1
					end
				end
			end
		end
	end
	if nb > 0 then
		local ancienne = not trouvees["Pulsar_CorpsChargeur"]
		for _ in piecesAttendues(ancienne) do
			total += 1
		end
		local modele = Instance.new("Model")
		modele.Name = Config.ARMES_3D.NOM_MODELE
		modele:SetAttribute("Version", if ancienne then 1 else 2)
		for nom, piece in trouvees do
			piece.Name = nom
			piece.Anchored = true
			piece.Parent = modele
		end
		for _, ancien in ReplicatedStorage:GetChildren() do
			if ancien.Name == modele.Name then
				ancien:Destroy()
			end
		end
		modele.Parent = ReplicatedStorage
	end
	return nb, total
end

-- L'état des armes, affiché dans le menu du jeu (« ok », « chargement », « probleme »)
local function dire(etat: string, message: string)
	ReplicatedStorage:SetAttribute("MessageArmes", message)
	ReplicatedStorage:SetAttribute("EtatArmes", etat)
	if etat == "probleme" then
		warn("[Velocite] " .. message)
	end
end

local function bilan(nb: number, total: number, origine: string)
	local modele = ReplicatedStorage:FindFirstChild(Config.ARMES_3D.NOM_MODELE)
	if nb >= total and modele and modele:GetAttribute("Version") == 1 then
		dire("ok", `Armes chargées ({origine}) · réimporte le nouveau VelociteArmes.glb pour voir bouger les chargeurs`)
	elseif nb >= total then
		dire("ok", `Armes détaillées chargées ({origine})`)
	else
		dire("probleme", `Armes incomplètes ({origine}) : {nb} pièces sur {total}. Réimporte VelociteArmes.glb.`)
	end
end

-- Les armes détaillées : importées dans Studio (n'importe où), sinon chargées avec leur ID.
-- Le chargement par ID ne bloque pas le jeu ; `fini` est appelé quand les armes arrivent.
function Arene.rangerArmesImportees(fini: () -> ())
	local nb, total = rassembler({ workspace, ServerStorage, ReplicatedStorage })
	if nb > 0 then
		bilan(nb, total, "importées dans Studio")
		return
	end
	local id = tonumber(ReplicatedStorage:GetAttribute("IdArmes")) or Config.ARMES_3D.ID_MODELE
	if not id or id <= 0 then
		dire("probleme", "Armes détaillées pas encore importées : Importer 3D > VelociteArmes.glb.")
		return
	end
	dire("chargement", "Chargement des armes…")
	task.spawn(function()
		local ok, resultat: any = pcall(function(): any
			return InsertService:LoadAsset(id)
		end)
		if not ok then
			local premiere = tostring(resultat)
			ok, resultat = pcall(function(): any
				return AssetService:LoadAssetAsync(id)
			end)
			if not ok then
				dire("probleme", `Roblox refuse l'ID {id} : {string.sub(premiere, 1, 140)}`)
				return
			end
		end
		local trouvees, attendues = rassembler({ resultat })
		if trouvees == 0 then
			local contenu: { string } = {}
			for _, d in resultat:GetDescendants() do
				if #contenu < 4 then
					table.insert(contenu, `{d.Name} ({d.ClassName})`)
				end
			end
			dire("probleme", `L'ID {id} ne contient pas les armes. Dedans : {table.concat(contenu, ", ")}`)
			return
		end
		bilan(trouvees, attendues, "avec leur ID")
		fini()
	end)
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
