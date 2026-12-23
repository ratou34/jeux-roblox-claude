--!strict
-- 🏟️ L'ARÈNE
-- Construit l'arène à partir de la disposition faite dans Blender, et règle l'éclairage.

local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Config = require(ReplicatedStorage.Shared.Config)
local Ornements3D = require(ReplicatedStorage.Shared.Ornements3D)
local Viseurs3D = require(ReplicatedStorage.Shared.Viseurs3D)

local Kit = require(script.Parent.Cartes.Kit)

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

-- Toutes les pièces d'armes attendues dans VelociteArmes.glb (Pulsar_Corps, Skin_Pulsar_Or…)
local function piecesAttendues(ancienne: boolean): { [string]: boolean }
	local noms: { [string]: boolean } = {}
	for nom, def in Armes3D.armes do
		local pieces: { [string]: Armes3D.Piece } = if ancienne then def.anciennes else def.pieces
		for _, piece in pieces do
			noms[piece.nom] = true
		end
		for i, skin in Armes3D.skins do
			if i > 1 and skin.paquet == 1 then
				noms[`Skin_{nom}_{skin.id}`] = true
			end
		end
	end
	return noms
end

-- Les pièces des fichiers en plus. Le jeu marche sans elles ; elles ajoutent :
--   VelociteSkins2.glb et 3 : les nouveaux skins (et leurs sculptures)
--   VelociteSkins4.glb : les sculptures des skins qui étaient déjà là (tête du Dragon…)
--   VelociteSkins5.glb : Infernal Wrath, et les lunettes en rectangle
--   VelociteSkins6.glb et 7 : la collection (Frostbite, Cyber Core… Phantom Reaper)
--   VelociteSkins8.glb : Shogun, Phoenix, Géode, Pixel Arcade, Fenrir
local PAQUET_RELIEFS = 4
local PAQUET_LUNETTES = 5
local DERNIER_PAQUET = 8
local function piecesDuPaquet(paquet: number): { [string]: boolean }
	local noms: { [string]: boolean } = {}
	for nom in Armes3D.armes do
		for _, skin in Armes3D.skins do
			if skin.paquet == paquet then
				noms[`Skin_{nom}_{skin.id}`] = true
			end
			if skin.paquet == paquet or (skin.paquet == 1 and paquet == PAQUET_RELIEFS) then
				local parSkin = Ornements3D[nom]
				local morceaux = parSkin and parSkin[skin.id]
				if morceaux then
					for piece in morceaux do
						noms[`{piece}_{nom}_{skin.id}`] = true
					end
				end
			end
		end
	end
	if paquet == PAQUET_LUNETTES then
		for _, pieces in Viseurs3D do
			for _, piece in pieces do
				noms[piece.nom] = true
			end
		end
	end
	return noms
end

-- Cherche les pièces d'armes dans les endroits donnés et les range ensemble dans ReplicatedStorage.
-- Peu importe le nom du modèle importé, ou s'il est rangé dans des sous-dossiers.
local rangees: { [string]: MeshPart } = {}
local function rassembler(lieux: { Instance }): number
	local attendues = piecesAttendues(false)
	for paquet = 2, DERNIER_PAQUET do
		for nom in piecesDuPaquet(paquet) do
			attendues[nom] = true
		end
	end
	local nouvelles: { [string]: MeshPart } = {}
	local nb = 0
	for _, lieu in lieux do
		for _, d in lieu:GetDescendants() do
			if d:IsA("MeshPart") then
				local nom = Assembleur.nomPieceArme(d.Name)
				if attendues[nom] then
					if nouvelles[nom] or rangees[nom] then
						d.Transparency = 1 -- importé deux fois : on ne garde que la première copie
						d.CanCollide = false
					else
						nouvelles[nom] = d
						nb += 1
					end
				end
			end
		end
	end
	if nb > 0 then
		local ancien = ReplicatedStorage:FindFirstChild(Config.ARMES_3D.NOM_MODELE)
		local modele: Instance
		if ancien and ancien:GetAttribute("Range") then
			modele = ancien
		else
			modele = Instance.new("Model")
			modele.Name = Config.ARMES_3D.NOM_MODELE
			modele:SetAttribute("Range", true)
			for nom, piece in nouvelles do
				piece.Parent = modele
			end
			if ancien then
				ancien:Destroy()
			end
		end
		for nom, piece in nouvelles do
			piece.Name = nom
			piece.Anchored = true
			piece.Parent = modele
			rangees[nom] = piece
		end
		modele:SetAttribute("Version", if rangees["Pulsar_CorpsChargeur"] then 2 else 1)
		modele.Parent = ReplicatedStorage
		Assembleur.oublierArmes()
		-- les écrans des joueurs refont leurs armes quand ce nombre change
		ReplicatedStorage:SetAttribute("PiecesArmes", ((ReplicatedStorage:GetAttribute("PiecesArmes") :: number?) or 0) + nb)
	end
	return nb
end

local function compter(noms: { [string]: boolean }): (number, number)
	local nb, total = 0, 0
	for nom in noms do
		total += 1
		if rangees[nom] then
			nb += 1
		end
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

-- Quels fichiers manquent ? (affiché dans le menu, avec quoi faire)
local function bilan()
	local ancienne = not rangees["Pulsar_CorpsChargeur"]
	local nb, total = compter(piecesAttendues(ancienne))
	local manque: { string } = {}
	for paquet = 2, DERNIER_PAQUET do
		local n, t = compter(piecesDuPaquet(paquet))
		ReplicatedStorage:SetAttribute(`Paquet{paquet}`, t > 0 and n >= t)
		if n < t then
			table.insert(manque, `VelociteSkins{paquet}.glb`)
		end
	end
	local suite = if #manque > 0 then ` · à importer pour les nouveaux skins : {table.concat(manque, ", ")}` else ""
	if nb == 0 then
		dire("probleme", "Armes détaillées pas encore importées : Importer 3D > VelociteArmes.glb.")
	elseif nb < total then
		dire("probleme", `Armes incomplètes : {nb} pièces sur {total}. Réimporte VelociteArmes.glb.`)
	elseif ancienne then
		dire("ok", "Armes chargées · réimporte le nouveau VelociteArmes.glb pour voir bouger les chargeurs")
	else
		dire("ok", "Armes détaillées chargées" .. suite)
	end
end

local function chargerAsset(id: number): (Instance?, string)
	local ok, resultat: any = pcall(function(): any
		return InsertService:LoadAsset(id)
	end)
	if ok then
		return resultat, ""
	end
	local premiere = tostring(resultat)
	ok, resultat = pcall(function(): any
		return AssetService:LoadAssetAsync(id)
	end)
	if ok then
		return resultat, ""
	end
	return nil, premiere
end

-- Les armes détaillées : importées dans Studio (n'importe où), sinon chargées avec leur ID.
-- Le chargement par ID ne bloque pas le jeu ; `fini` est appelé quand des armes arrivent.
function Arene.rangerArmesImportees(fini: () -> ())
	rassembler({ workspace, ServerStorage, ReplicatedStorage })
	local ids: { { id: number, armes: boolean } } = {}
	local idArmes = tonumber(ReplicatedStorage:GetAttribute("IdArmes")) or Config.ARMES_3D.ID_MODELE
	if not rangees["Pulsar_Corps"] and idArmes and idArmes > 0 then
		table.insert(ids, { id = idArmes, armes = true })
	end
	for paquet = 2, DERNIER_PAQUET do
		local id = tonumber(ReplicatedStorage:GetAttribute(`IdSkins{paquet}`)) or Config.ARMES_3D.ID_SKINS[paquet]
		local n, t = compter(piecesDuPaquet(paquet))
		if id and id > 0 and n < t then
			table.insert(ids, { id = id, armes = false })
		end
	end
	if #ids == 0 then
		bilan()
		return
	end
	dire("chargement", "Chargement des armes…")
	task.spawn(function()
		local erreur: string? = nil
		for _, demande in ids do
			local contenu, message = chargerAsset(demande.id)
			if not contenu then
				erreur = `Roblox refuse l'ID {demande.id} : {string.sub(message, 1, 140)}`
			elseif rassembler({ contenu }) == 0 then
				local dedans: { string } = {}
				for _, d in contenu:GetDescendants() do
					if #dedans < 4 then
						table.insert(dedans, `{d.Name} ({d.ClassName})`)
					end
				end
				erreur = `L'ID {demande.id} ne contient pas les armes. Dedans : {table.concat(dedans, ", ")}`
			else
				fini()
			end
		end
		bilan()
		if erreur then
			dire("probleme", erreur)
		end
	end)
end

--------------------------------------------------------------------------------
-- Les cartes
--------------------------------------------------------------------------------

local Cartes = script.Parent.Cartes
local CARTES: { [string]: any } = {
	Neon = require(Cartes.Neon),
	Toits = require(Cartes.Toits),
	Forge = require(Cartes.Forge),
	Orbite = require(Cartes.Orbite),
	Temple = require(Cartes.Temple),
	Glacier = require(Cartes.Glacier),
}
local ORDRE = { "Neon", "Toits", "Forge", "Orbite", "Temple", "Glacier" }

export type Lumiere = {
	ClockTime: number,
	Brightness: number,
	ExposureCompensation: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShift_Top: Color3,
	ColorShift_Bottom: Color3,
	etoiles: number,
	brume: { Density: number, Offset: number, Color: Color3, Decay: Color3, Glare: number, Haze: number },
	teinte: Color3,
	lune: number?, -- taille de la lune et du soleil dans le ciel
	nuages: { Cover: number, Density: number, Color: Color3 }?,
}

Arene.ordre = ORDRE
Arene.carte = ""
Arene.vide = Config.PARTIE.HAUTEUR_VIDE

function Arene.infosCarte(id: string): { id: string, nom: string, description: string, accent: Color3 }
	local c = CARTES[id]
	return { id = id, nom = c.nom, description = c.description, accent = c.accent }
end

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

-- Règle un objet et note chaque valeur en attribut : l'écran des joueurs s'en sert pour y ajouter
-- leur réglage de luminosité et pour quitter l'éclairage du studio (client/Eclairage.luau).
local function regler(objet: Instance, valeurs: { [string]: any })
	for nom, v in valeurs do
		(objet :: any)[nom] = v
		objet:SetAttribute("Carte_" .. nom, v)
	end
end

function Arene.eclairage(l: Lumiere)
	Lighting.GeographicLatitude = 30
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	regler(Lighting, {
		ClockTime = l.ClockTime,
		Brightness = l.Brightness,
		ExposureCompensation = l.ExposureCompensation,
		Ambient = l.Ambient,
		OutdoorAmbient = l.OutdoorAmbient,
		ColorShift_Top = l.ColorShift_Top,
		ColorShift_Bottom = l.ColorShift_Bottom,
		EnvironmentDiffuseScale = 0.45,
		EnvironmentSpecularScale = 0.5,
	})

	local ciel = effet("Sky", "Ciel") :: Sky
	ciel.CelestialBodiesShown = true
	regler(ciel, { StarCount = l.etoiles, MoonAngularSize = l.lune or 14, SunAngularSize = l.lune or 14 })

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local ancien = terrain:FindFirstChildOfClass("Clouds")
		if ancien then
			ancien:Destroy()
		end
		if l.nuages then
			local nuages = Instance.new("Clouds")
			nuages.Cover = l.nuages.Cover
			nuages.Density = l.nuages.Density
			nuages.Color = l.nuages.Color
			nuages.Parent = terrain
		end
	end

	-- Un halo discret : seuls les néons très vifs brillent un peu, l'image reste nette
	regler(effet("BloomEffect", "Halo"), { Intensity = 0.3, Size = 14, Threshold = 1.8 })
	regler(effet("ColorCorrectionEffect", "Couleurs"), { Brightness = 0, Contrast = 0.1, Saturation = 0.1, TintColor = l.teinte })
	regler(effet("Atmosphere", "Brume"), {
		Density = l.brume.Density, Offset = l.brume.Offset, Color = l.brume.Color,
		Decay = l.brume.Decay, Glare = l.brume.Glare, Haze = l.brume.Haze,
	})
	regler(effet("SunRaysEffect", "Rayons"), { Intensity = 0.03, Spread = 0.6 })
end

-- Démonte la carte actuelle et construit celle demandée (murs, lumière, gravité).
function Arene.charger(id: string): Infos
	local carte = CARTES[id] or CARTES[ORDRE[1]]
	local ancienne = workspace:FindFirstChild("Arene")
	if ancienne then
		ancienne:Destroy()
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "Arene"
	dossier:SetAttribute("Carte", carte.id)
	workspace.Gravity = carte.gravite
	ReplicatedStorage:SetAttribute("Gravite", carte.gravite)
	local kit = Kit.nouveau(dossier, carte.accent)
	carte.construire(kit)
	dossier.Parent = workspace

	if not workspace:FindFirstChild("Effets") then
		local effets = Instance.new("Folder")
		effets.Name = "Effets"
		effets.Parent = workspace
	end

	Arene.eclairage(carte.lumiere)
	Arene.carte = carte.id
	Arene.vide = carte.vide
	ReplicatedStorage:SetAttribute("Carte", carte.id)
	ReplicatedStorage:SetAttribute("NomCarte", carte.nom)
	return kit.infos
end

return Arene
