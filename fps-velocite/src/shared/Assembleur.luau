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

export type Options = {
	ancre: boolean?, -- true pour les éléments du décor, false pour ce qui bouge (armes portées)
	collisions: boolean?, -- false pour ne jamais créer de collisions
	lumieres: boolean?, -- false pour ne pas créer les lumières placées dans Blender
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

function Assembleur.existe(nom: string): boolean
	return Manifeste.assets[nom] ~= nil
end

-- Un point d'accroche défini dans Blender (bouche du canon, main gauche…), dans le repère du modèle.
function Assembleur.point(nom: string, point: string): Vector3?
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
	local def = Manifeste.assets[nom]
	assert(def, "Modèle inconnu : " .. tostring(nom))
	local opts: Options = options or {}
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
				warn(`[Velocite] Le mesh « {piece.nom} » n'a pas les bonnes proportions (import tourné ?) : formes simples utilisées.`)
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
