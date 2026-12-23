--!strict
-- 🧩 ASSEMBLEUR DE MODÈLES
-- Construit un modèle du jeu (arme, mur, trampoline…) à partir du manifeste généré par Blender.
--
-- • Si le fichier FBX a été importé dans Studio (un modèle nommé « ModelesBlender » rangé dans
--   ReplicatedStorage), on utilise les vraies MeshParts Blender.
-- • Sinon, on construit le modèle avec des Parts simples (blocs, cylindres, coins) qui ont
--   exactement les mêmes dimensions : le jeu marche tout de suite, juste en moins joli.
--
-- Les collisions utilisent toujours les Parts simples (invisibles quand les meshes sont là),
-- pour que les mouvements (course murale, glissade…) se comportent pareil dans les deux cas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Manifeste = require(script.Parent.Modeles3D)
local Armes3D = require(script.Parent.Armes3D)
local Config = require(script.Parent.Config)
local Ornements3D = require(script.Parent.Ornements3D)
local Viseurs3D = require(script.Parent.Viseurs3D)

export type Options = {
	ancre: boolean?, -- true pour les éléments du décor, false pour ce qui bouge (armes portées)
	collisions: boolean?, -- false pour ne jamais créer de collisions
	lumieres: boolean?, -- false pour ne pas créer les lumières placées dans Blender
	ornements: boolean?, -- false pour une arme sans ses sculptures 3D
	skin: string?, -- pour les armes : l'id du skin (« Standard », « Carbone », « Infernal »…)
}

local Assembleur = {}

local NOM_DOSSIER = "ModelesBlender"
local cache: { [string]: MeshPart }? = nil
local avertis: { [string]: boolean } = {}

local function meshesImportes(): { [string]: MeshPart }
	if cache then
		return cache
	end
	local trouves: { [string]: MeshPart } = {}
	local dossier = ReplicatedStorage:FindFirstChild(NOM_DOSSIER)
	if dossier then
		for _, d in dossier:GetDescendants() do
			if d:IsA("MeshPart") then
				trouves[d.Name] = d
				-- Studio ajoute parfois un suffixe (« Pulsar_Coque.001 », « Pulsar_Coque_1 »…)
				local court = string.match(d.Name, "^([%a]+_[%a]+)")
				if court and not trouves[court] then
					trouves[court] = d
				end
			end
		end
	end
	cache = trouves
	return trouves
end

-- Vérifie que le mesh importé a les mêmes proportions que dans Blender (sinon il a été
-- tourné pendant l'import et on préfère les formes de secours).
local function proportionsOk(mesh: MeshPart, taille: Vector3): boolean
	local ok, tailleMesh = pcall(function()
		return mesh.MeshSize
	end)
	if not ok or typeof(tailleMesh) ~= "Vector3" or tailleMesh.Magnitude < 1e-3 then
		return true
	end
	local a = tailleMesh / tailleMesh.Magnitude
	local b = taille / taille.Magnitude
	return (a - b).Magnitude < 0.08
end

local function materiau(nom: string): Enum.Material
	local ok, valeur = pcall(function()
		return (Enum.Material :: any)[nom]
	end)
	return if ok and valeur then valeur else Enum.Material.SmoothPlastic
end

local function regler(part: BasePart, ancre: boolean, collision: boolean)
	part.Anchored = ancre
	part.CanCollide = collision
	part.CanQuery = collision
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function creerPrimitive(prim: any, piece: any, visible: boolean, collision: boolean, ancre: boolean): BasePart
	local part: BasePart
	if prim.forme == "Coin" then
		part = Instance.new("WedgePart")
	else
		local p = Instance.new("Part")
		if prim.forme == "Cylindre" then
			p.Shape = Enum.PartType.Cylinder
		elseif prim.forme == "Boule" then
			p.Shape = Enum.PartType.Ball
		end
		part = p
	end
	part.Name = piece.nom
	part.Size = prim.taille
	part.CFrame = prim.cf
	part.Color = piece.couleur
	part.Material = materiau(piece.materiau)
	part.Transparency = if visible then 0 else 1
	part.CastShadow = visible and piece.materiau ~= "Neon"
	regler(part, ancre, collision)
	return part
end

--------------------------------------------------------------------------------
-- ARMES DÉTAILLÉES ET SKINS
-- Les armes viennent du fichier HookshotArmes.glb (meshes + textures PBR cuites dans Blender).
-- Dans Studio, « Importer 3D » crée un modèle « HookshotArmes » avec des MeshParts :
--   Pulsar_Corps (avec sa SurfaceAppearance = skin Usine), Pulsar_Lumieres, Pulsar_Verre…
--   Skin_Pulsar_Carbone, Skin_Pulsar_Or… : des petits carrés qui « portent » la texture de
--   chaque skin. Pour changer de skin, on recopie leur SurfaceAppearance sur le corps.
--------------------------------------------------------------------------------

local cacheArmes: { [string]: MeshPart } = {}
local armesCompletes = false
local dernierEssai = -math.huge
local dernierNombre = 0

local problemeForme: string? = nil

local function nomPropre(nom: string): string
	-- Studio ajoute parfois un suffixe : « Pulsar_Corps.001 », « Pulsar_Corps_1 »…
	local n = string.gsub(nom, "%.%d+$", "")
	n = string.gsub(n, "_%d+$", "")
	return n
end

-- Le premier fichier d'armes n'avait pas de chargeur, de pompe… séparés : on le reconnaît,
-- les armes s'affichent pareil mais ces pièces ne bougent pas.
function Assembleur.piecesDe(def: Armes3D.Arme, meshes: { [string]: any }): { [string]: Armes3D.Piece }
	return if meshes["Pulsar_CorpsChargeur"] then def.pieces else def.anciennes
end

local function meshesArmes(): { [string]: MeshPart }
	local attendues = (ReplicatedStorage:GetAttribute("PiecesArmes") :: number?) or 0
	if attendues ~= dernierNombre then -- le serveur a reçu un autre fichier d'armes
		dernierNombre = attendues
		armesCompletes = false
		dernierEssai = -math.huge
	end
	-- tant que tout n'est pas arrivé (import en cours, réplication…), on recherche de temps en temps
	if armesCompletes or os.clock() - dernierEssai < 0.5 then
		return cacheArmes
	end
	dernierEssai = os.clock()
	local trouves: { [string]: MeshPart } = {}
	local nomModele = Config.ARMES_3D.NOM_MODELE
	for _, lieu in { ReplicatedStorage, workspace } :: { Instance } do
		local modele = lieu:FindFirstChild(nomModele)
		if modele then
			for _, d in modele:GetDescendants() do
				if d:IsA("MeshPart") then
					local n = nomPropre(d.Name)
					if not trouves[n] then
						trouves[n] = d
					end
				end
			end
		end
	end
	cacheArmes = trouves
	-- le serveur note la version du fichier quand il a tout rangé
	local modele = ReplicatedStorage:FindFirstChild(nomModele)
	armesCompletes = modele ~= nil and modele:GetAttribute("Version") ~= nil and #modele:GetChildren() >= attendues
	for nom, def in Armes3D.armes do
		for _, piece in Assembleur.piecesDe(def, trouves) do
			armesCompletes = armesCompletes and not not trouves[piece.nom]
		end
		for i, skin in Armes3D.skins do
			armesCompletes = armesCompletes and (i == 1 or skin.paquet > 1 or not not trouves[`Skin_{nom}_{skin.id}`])
		end
	end
	return trouves
end

-- Dans Blender, l'Éventail est rangé 4 unités à droite du Pulsar. Si on le retrouve à gauche,
-- c'est que l'import a fait demi-tour aux meshes : on les remet à l'endroit.
local function importInverse(meshes: { [string]: MeshPart }): boolean
	local a: MeshPart?, b: MeshPart? = meshes["Pulsar_Corps"], meshes["Eventail_Corps"]
	if a and b then
		return a.CFrame:PointToObjectSpace(b.CFrame.Position).X < -0.01
	end
	return false
end

local function skinParId(id: string?): Armes3D.Skin
	for _, s in Armes3D.skins do
		if s.id == id then
			return s
		end
	end
	return Armes3D.skins[1]
end

local function apparenceDe(part: MeshPart?): SurfaceAppearance?
	return if part then part:FindFirstChildOfClass("SurfaceAppearance") else nil
end

-- Habille le corps de l'arme avec le skin (texture PBR complète si possible).
local function habillerCorps(corps: MeshPart, nom: string, skin: Armes3D.Skin, meshes: { [string]: MeshPart })
	corps.Color = Color3.new(1, 1, 1)
	if skin.id == Armes3D.skins[1].id then
		return
	end
	local porteur: MeshPart? = meshes[`Skin_{nom}_{skin.id}`]
	-- si l'import a fait d'abord un sous-modèle, la SurfaceAppearance peut être un niveau plus bas
	if porteur and not apparenceDe(porteur) then
		local d = porteur:FindFirstChildWhichIsA("SurfaceAppearance", true)
		if d then
			d:Clone().Parent = porteur
		end
	end
	local apparence = apparenceDe(porteur)
	if apparence then
		local ancienne = corps:FindFirstChildOfClass("SurfaceAppearance")
		if ancienne then
			ancienne:Destroy()
		end
		apparence:Clone().Parent = corps
		return
	end
	-- Pas de SurfaceAppearance : l'import a peut-être mis la texture dans TextureID
	local ok = porteur ~= nil and pcall(function()
		local p = porteur :: MeshPart
		if p.TextureID ~= "" then
			corps.TextureID = p.TextureID
		else
			error("pas de texture")
		end
	end)
	if not ok then
		corps.Color = skin.secours[1].couleur
	end
end

local function construireArme(nom: string, opts: Options): Model
	local def = Armes3D.armes[nom]
	local skin = skinParId(opts.skin)
	local ancre = opts.ancre ~= false
	local meshes = meshesArmes()

	local modele = Instance.new("Model")
	modele.Name = nom
	modele:SetAttribute("Skin", skin.id)
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(0.2, 0.2, 0.2)
	racine.Transparency = 1
	racine.CFrame = CFrame.identity
	regler(racine, ancre, false)
	racine.Parent = modele
	modele.PrimaryPart = racine

	local pieces = Assembleur.piecesDe(def, meshes)
	local corpsSource: MeshPart? = meshes[pieces.Corps.nom]
	local avecMeshes = if corpsSource then proportionsOk(corpsSource, pieces.Corps.taille) else false
	if corpsSource and not avecMeshes and not avertis[nom] then
		avertis[nom] = true
		local t = corpsSource.MeshSize
		problemeForme = string.format("%s importé de travers (%.2f × %.2f × %.2f) : formes simples utilisées.", nom, t.X, t.Y, t.Z)
		warn("[Hookshot] " .. tostring(problemeForme))
	end

	if avecMeshes then
		local retournement = if importInverse(meshes) then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		local larges: { [string]: Viseurs3D.Piece } = Viseurs3D[nom] or {}
		for nomPiece, origine in pieces do
			local source = meshes[origine.nom]
			if not source then
				continue
			end
			-- la lunette en rectangle, si son fichier est là (elle garde la texture de la pièce d'origine)
			local large = larges[nomPiece]
			local forme = if large then meshes[large.nom] else nil
			local piece = if large and forme then large else origine
			-- les grosses pièces sont découpées : Corps, Corps2, Corps3… (même texture)
			local genre = if string.sub(nomPiece, 1, 5) == "Corps"
				then "Corps"
				elseif string.sub(nomPiece, 1, 8) == "Lumieres" then "Lumieres"
				else "Verre"
			local mesh = (forme or source):Clone()
			if forme and genre == "Corps" then
				mesh:ClearAllChildren()
				local apparence = apparenceDe(source)
				if apparence then
					apparence:Clone().Parent = mesh
				else
					pcall(function()
						mesh.TextureID = source.TextureID
					end)
				end
			end
			for _, enfant in mesh:GetChildren() do
				if not (genre == "Corps" and enfant:IsA("SurfaceAppearance")) then
					enfant:Destroy()
				end
			end
			mesh.Name = nomPiece
			-- « CorpsChargeur » → pièce mobile « Chargeur » (les numéros ne comptent pas : « Corps2 »)
			local mobile = string.match(nomPiece, "^%u%l+(%u%l+)$")
			if mobile then
				mesh:SetAttribute("Mobile", mobile)
			end
			mesh.Size = piece.taille
			mesh.CFrame = CFrame.new(piece.centre) * retournement
			mesh.Transparency = 0
			if genre == "Corps" then
				habillerCorps(mesh, nom, skin, meshes)
				mesh.CastShadow = true
			elseif genre == "Lumieres" then
				mesh.Material = Enum.Material.Neon
				mesh.Color = skin.neon
				mesh.CastShadow = false
				pcall(function()
					mesh.TextureID = ""
				end)
			else
				mesh.Material = Enum.Material.Glass
				mesh.Color = skin.verre
				mesh.Transparency = 0.6
				mesh.CastShadow = false
			end
			regler(mesh, ancre, false)
			mesh.Parent = modele
		end
	else
		-- Formes simples aux couleurs du skin (si le .glb n'a pas encore été importé)
		for i, prim in def.secours do
			local part = Instance.new("Part")
			if prim.forme == "Cylindre" then
				part.Shape = Enum.PartType.Cylinder
			end
			local palette = skin.secours[prim.zone + 1] or skin.secours[1]
			part.Name = `Forme{i}`
			part.Size = prim.taille
			part.CFrame = prim.cf
			part.Color = palette.couleur
			part.Material = materiau(palette.materiau)
			regler(part, ancre, false)
			part.Parent = modele
		end
	end

	-- Les sculptures du skin (cornes, plumes, cristaux…) et leurs parties qui brillent
	if avecMeshes and opts.ornements ~= false then
		local retournement = if importInverse(meshes) then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		local parSkin = Ornements3D[nom]
		local morceaux: { [string]: Ornements3D.Morceau } = {}
		if parSkin and parSkin[skin.id] then
			morceaux = parSkin[skin.id]
		end
		for nomPiece, morceau in morceaux do
			local source = meshes[`{nomPiece}_{nom}_{skin.id}`]
			if source then
				local lueurs = string.sub(nomPiece, 1, 7) == "OrneLum"
				local verre = string.sub(nomPiece, 1, 9) == "OrneVerre" -- glace, verre, gelée
				local mesh = source:Clone()
				for _, enfant in mesh:GetChildren() do
					if lueurs or verre or not enfant:IsA("SurfaceAppearance") then
						enfant:Destroy()
					end
				end
				mesh.Name = nomPiece
				if string.sub(nomPiece, -8) == "Chargeur" then
					mesh:SetAttribute("Mobile", "Chargeur")
				end
				mesh.Size = morceau.taille
				mesh.CFrame = CFrame.new(morceau.centre) * retournement
				mesh.Transparency = 0
				mesh.CastShadow = not (lueurs or verre)
				if lueurs then
					mesh.Material = Enum.Material.Neon
					mesh.Color = skin.neon
					pcall(function()
						mesh.TextureID = ""
					end)
				elseif verre then
					mesh.Material = Enum.Material.Glass
					mesh.Color = skin.verre
					mesh.Transparency = 0.38
					pcall(function()
						mesh.TextureID = ""
					end)
				else
					mesh.Color = Color3.new(1, 1, 1)
				end
				regler(mesh, ancre, false)
				mesh.Parent = modele
			end
		end
	end

	-- une lueur douce de la couleur du skin
	local attache = Instance.new("Attachment")
	attache.Name = "Lueur"
	attache.Position = def.pieces.Corps.centre
	local lueur = Instance.new("PointLight")
	lueur.Color = skin.neon
	lueur.Brightness = 0.5
	lueur.Range = 3.5
	lueur.Shadows = false
	lueur.Parent = attache
	attache.Parent = racine

	if not ancre then
		for _, part in modele:GetDescendants() do
			if part:IsA("BasePart") and part ~= racine then
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = racine
				soudure.Part1 = part
				soudure.Parent = part
			end
		end
	end
	return modele
end

function Assembleur.existe(nom: string): boolean
	return Manifeste.assets[nom] ~= nil or Armes3D.armes[nom] ~= nil
end

-- La liste des skins (dans l'ordre du menu) et l'id d'un skin valide.
function Assembleur.skins(): { Armes3D.Skin }
	return Armes3D.skins
end

function Assembleur.skinValide(id: any): string
	if typeof(id) == "string" then
		for _, s in Armes3D.skins do
			if s.id == id then
				return id
			end
		end
	end
	return Armes3D.skins[1].id
end

-- Ce skin a-t-il sa vraie texture ? (sinon il faut importer HookshotSkins2/3.glb)
function Assembleur.skinCharge(nom: string, id: string): boolean
	return id == Armes3D.skins[1].id or not not meshesArmes()[`Skin_{nom}_{id}`]
end

function Assembleur.skin(id: string?): Armes3D.Skin
	return skinParId(id)
end

-- Le serveur vient de ranger de nouvelles pièces : il faut les rechercher à nouveau.
function Assembleur.oublierArmes()
	armesCompletes = false
end

-- Indique si les armes détaillées (.glb) sont disponibles.
function Assembleur.armesDetaillees(): boolean
	return next(meshesArmes()) ~= nil
end

-- « Pulsar_Corps.001 » -> « Pulsar_Corps »
function Assembleur.nomPieceArme(nom: string): string
	return nomPropre(nom)
end

-- Si une arme importée a une forme inattendue, l'explication (pour l'afficher dans le menu).
function Assembleur.problemeForme(): string?
	return problemeForme
end

-- Un point d'accroche défini dans Blender (bouche du canon, main gauche…), dans le repère du modèle.
function Assembleur.point(nom: string, point: string): Vector3?
	local arme = Armes3D.armes[nom]
	if arme then
		return arme.points[point]
	end
	local def = Manifeste.assets[nom]
	return def and def.points[point]
end

-- Indique si les vrais meshes Blender sont disponibles.
function Assembleur.meshesDisponibles(): boolean
	return next(meshesImportes()) ~= nil
end

-- Construit le modèle à l'origine (son pivot = l'origine du modèle dans Blender).
-- Déplace-le ensuite avec modele:PivotTo(cframe).
function Assembleur.construire(nom: string, options: Options?): Model
	local opts: Options = options or {}
	if Armes3D.armes[nom] then
		return construireArme(nom, opts)
	end
	local def = Manifeste.assets[nom]
	assert(def, "Modèle inconnu : " .. tostring(nom))
	local ancre = opts.ancre ~= false
	local solide = def.solide and opts.collisions ~= false
	local meshes = meshesImportes()

	local modele = Instance.new("Model")
	modele.Name = nom
	local racine = Instance.new("Part")
	racine.Name = "Racine"
	racine.Size = Vector3.new(0.2, 0.2, 0.2)
	racine.Transparency = 1
	racine.CFrame = CFrame.identity
	regler(racine, ancre, false)
	racine.Parent = modele
	modele.PrimaryPart = racine

	for _, piece in def.pieces do
		local source: MeshPart? = meshes[piece.nom]
		if source and not proportionsOk(source, piece.taille) then
			if not avertis[piece.nom] then
				avertis[piece.nom] = true
				warn(`[Hookshot] Le mesh « {piece.nom} » n'a pas les bonnes proportions (import tourné ?) : formes simples utilisées.`)
			end
			source = nil
		end

		if source then
			local mesh = source:Clone()
			for _, enfant in mesh:GetChildren() do
				enfant:Destroy()
			end
			mesh.Size = piece.taille
			mesh.CFrame = CFrame.new(piece.centre)
			mesh.Color = piece.couleur
			mesh.Material = materiau(piece.materiau)
			mesh.Transparency = 0
			mesh.CastShadow = piece.materiau ~= "Neon"
			pcall(function()
				mesh.TextureID = ""
			end)
			regler(mesh, ancre, false)
			mesh.Parent = modele
			if solide then
				for _, prim in piece.primitives do
					if prim.collision then
						creerPrimitive(prim, piece, false, true, ancre).Parent = modele
					end
				end
			end
		else
			for _, prim in piece.primitives do
				creerPrimitive(prim, piece, true, solide and prim.collision, ancre).Parent = modele
			end
		end
	end

	-- Lumières placées dans Blender (néons, projecteurs…) : accrochées à la racine
	if opts.lumieres ~= false then
		for i, li in def.lumieres do
			local attache = Instance.new("Attachment")
			attache.Name = `Lumiere{i}`
			attache.Position = li.position
			local lumiere: Light
			if li.type == "Spot" then
				local spot = Instance.new("SpotLight")
				spot.Angle = li.angle
				spot.Face = (Enum.NormalId :: any)[li.face] or Enum.NormalId.Bottom
				lumiere = spot
			else
				lumiere = Instance.new("PointLight")
			end
			lumiere.Color = li.couleur
			lumiere.Brightness = li.luminosite
			lumiere.Shadows = li.ombres
			;(lumiere :: any).Range = li.portee
			lumiere:SetAttribute("LuminositeBase", li.luminosite)
			lumiere.Parent = attache
			attache.Parent = racine
		end
	end

	if not ancre then
		for _, part in modele:GetDescendants() do
			if part:IsA("BasePart") and part ~= racine then
				local soudure = Instance.new("WeldConstraint")
				soudure.Part0 = racine
				soudure.Part1 = part
				soudure.Parent = part
			end
		end
	end

	return modele
end

-- La disposition de l'arène exportée depuis Blender.
function Assembleur.carte(): { { any } }
	return Manifeste.carte
end

return Assembleur
