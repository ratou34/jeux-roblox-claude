--!strict
-- 🏗️ LES DÉCORS 3D
-- Range les modèles de blender/export/HookshotDecors.glb et HookshotDecors2.glb (importés dans Studio, ou chargés avec leur ID),
-- puis les pose sur les cartes. Tant qu'ils ne sont pas là, les cartes gardent leurs formes simples :
-- le jeu marche pareil, car les collisions viennent toujours des formes simples.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Decors3D = require(ReplicatedStorage.Shared.Decors3D)
local Modeles = require(script.Parent.Modeles)

export type Options = {
	ech: Vector3?, -- agrandir ou étirer le modèle
	A: Color3?, -- couleurs des néons (NeonA, NeonB), des fenêtres (NeonC) et des vitres (Verre)
	B: Color3?,
	C: Color3?,
	V: Color3?,
	ombre: boolean?,
}

local Decors = {}

local meshes: { [string]: MeshPart } = {}
local inverse: { [string]: boolean } = {} -- cartes dont l'import a fait demi-tour

local attendus: { [string]: boolean } = {}
for nom, modele in Decors3D do
	for zone in modele.pieces do
		attendus[`D_{nom}_{zone}`] = true
	end
end

local function nomPropre(nom: string): string
	local n = string.gsub(nom, "%.%d+$", "")
	n = string.gsub(n, "_%d+$", "")
	return n
end

-- Les fichiers à importer, dans l'ordre de leur numéro de paquet
local FICHIERS = { "HookshotDecors.glb", "HookshotDecors2.glb" }

local function compter(paquet: number): (number, number)
	local nb, total = 0, 0
	for nom, modele in Decors3D do
		if modele.paquet == paquet then
			for zone in modele.pieces do
				total += 1
				if meshes[`D_{nom}_{zone}`] then
					nb += 1
				end
			end
		end
	end
	return nb, total
end

-- Dans Blender, les modèles d'une carte sont alignés vers la droite. Si on les retrouve dans l'autre
-- sens, c'est que l'import a fait demi-tour aux meshes : on les remet à l'endroit en les posant.
local function verifierSens()
	local gauche: { [string]: { x: number, part: MeshPart } } = {}
	local droite: { [string]: { x: number, part: MeshPart } } = {}
	for nom, modele in Decors3D do
		for zone, piece in modele.pieces do
			local part = meshes[`D_{nom}_{zone}`]
			if part then
				local x = modele.x + piece.centre.X
				local g, d = gauche[modele.carte], droite[modele.carte]
				if not g or x < g.x then
					gauche[modele.carte] = { x = x, part = part }
				end
				if not d or x > d.x then
					droite[modele.carte] = { x = x, part = part }
				end
			end
		end
	end
	for carte, g in gauche do
		local d = droite[carte]
		inverse[carte] = d.part ~= g.part and g.part.CFrame:PointToObjectSpace(d.part.CFrame.Position).X < -0.01
		local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
		if reserve then
			reserve:SetAttribute("Inverse_" .. carte, inverse[carte]) -- (client/Passants.luau copie aussi ces modèles)
		end
	end
end

local function rassembler(lieux: { Instance }): number
	local trouves: { MeshPart } = {}
	local modeles: { [Instance]: boolean } = {}
	for _, lieu in lieux do
		for _, d in lieu:GetDescendants() do
			if d:IsA("MeshPart") and string.sub(d.Name, 1, 2) == "D_" and attendus[nomPropre(d.Name)] then
				table.insert(trouves, d)
			end
		end
	end
	if #trouves == 0 then
		return 0
	end
	-- (dans ReplicatedStorage : l'écran de chargement des joueurs peut les préparer à l'avance)
	local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
	if not reserve then
		local r = Instance.new("Folder")
		r.Name = "DecorsRanges"
		r.Parent = ReplicatedStorage
		reserve = r
	end
	local nb = 0
	for _, part in trouves do
		local nom = nomPropre(part.Name)
		if part.Parent and part.Parent:IsA("Model") then
			modeles[part.Parent] = true
		end
		if meshes[nom] then
			if meshes[nom] ~= part then
				part:Destroy() -- importé deux fois : une seule copie suffit
			end
			continue
		end
		part.Name = nom
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = reserve
		meshes[nom] = part
		nb += 1
	end
	for m in modeles do -- les modèles vidés de leurs pièces ne servent plus à rien
		if #m:GetChildren() == 0 then
			m.Parent = nil
		end
	end
	if nb > 0 then
		verifierSens()
	end
	return nb
end

local refus: string? = nil -- pourquoi Roblox a refusé un fichier

local function bilan()
	local messages: { string } = {}
	for paquet, fichier in FICHIERS do
		local nb, total = compter(paquet)
		if nb == 0 then
			table.insert(messages, if paquet == 1 then `Décors 3D pas encore importés : Importer 3D > {fichier}.` else `Décors de la Base boréale : Importer 3D > {fichier}.`)
		elseif nb < total then
			table.insert(messages, `Décors 3D : {nb} pièces sur {total}. Réimporte {fichier}.`)
		end
	end
	-- (si Roblox a refusé, « importe le fichier » serait un mauvais conseil)
	ReplicatedStorage:SetAttribute("MessageDecors", if refus and #messages > 0 then refus else table.concat(messages, "\n"))
end

local function telecharger(id: number, surRate: () -> ())
	local contenu, message = Modeles.charger(id, surRate)
	if contenu then
		rassembler({ contenu })
	else
		refus = message
		warn("[Hookshot] " .. message)
	end
end

-- Cherche les décors. S'il faut les télécharger (ID dans Config), on patiente un peu pour que la
-- première carte soit déjà habillée ; au-delà, ils apparaîtront à la carte suivante.
function Decors.charger()
	rassembler({ workspace, ServerStorage, ReplicatedStorage })
	local enCours = 0
	for paquet in FICHIERS do
		local id: number? = if paquet == 1
			then tonumber(ReplicatedStorage:GetAttribute("IdDecors")) or Config.DECORS_3D.ID_MODELE
			else Config.DECORS_3D.ID_PLUS[paquet]
		local nb, total = compter(paquet)
		if nb < total and id and id > 0 then
			enCours += 1
			task.spawn(function()
				local attendu = true
				local function nePlusAttendre() -- (un raté : la partie commence, les autres essais se font derrière)
					if attendu then
						attendu = false
						enCours -= 1
					end
				end
				telecharger(id, nePlusAttendre)
				nePlusAttendre()
				bilan()
			end)
		end
	end
	local debut = os.clock()
	while enCours > 0 and os.clock() - debut < Config.DECORS_3D.ATTENTE do
		task.wait(0.1)
	end
	bilan()
end

function Decors.disponible(nom: string): boolean
	local modele = Decors3D[nom]
	if not modele then
		return false
	end
	for zone in modele.pieces do
		if not meshes[`D_{nom}_{zone}`] then
			return false
		end
	end
	return true
end

function Decors.taille(nom: string): Vector3
	return Decors3D[nom].taille
end

local BLANC = Color3.new(1, 1, 1)

-- Les fenêtres d'une ville ne brillent pas toutes pareil : selon l'endroit, certaines sont plus sombres, d'autres d'une lumière chaude.
-- (seulement du décor : le tirage dépend de l'endroit, pas du hasard)
local CHAUD = Color3.fromRGB(255, 196, 128)
local function fenetre(couleur: Color3, p: Vector3): Color3
	local h = (math.floor(math.abs(p.X) * 1.7 + 0.5) * 73 + math.floor(math.abs(p.Y) * 1.3 + 0.5) * 151 + math.floor(math.abs(p.Z) * 1.9 + 0.5) * 37) % 100
	if h < 22 then
		return couleur:Lerp(CHAUD, 0.75):Lerp(Color3.new(0, 0, 0), 0.12)
	elseif h < 60 then
		return couleur:Lerp(Color3.new(0, 0, 0), 0.2 + (h - 22) / 38 * 0.35)
	end
	return couleur
end

-- Pose un modèle : ses meshes sont copiés, mis à l'échelle et colorés dans `parent`.
function Decors.poser(nom: string, cf: CFrame, options: Options, parent: Instance): { MeshPart }
	local modele = Decors3D[nom]
	local ech = options.ech or Vector3.one
	local retourne = if inverse[modele.carte] then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local poses: { MeshPart } = {}
	for zone, piece in modele.pieces do
		local p = meshes[`D_{nom}_{zone}`]:Clone()
		p.Size = piece.taille * ech
		p.CFrame = cf * CFrame.new(piece.centre * ech) * retourne
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 0
		if zone == "Corps" then
			p.Color = BLANC
			p.CastShadow = options.ombre ~= false
		else
			for _, enfant in p:GetChildren() do
				enfant:Destroy()
			end
			pcall(function()
				p.TextureID = ""
			end)
			p.CastShadow = false
			if zone == "Verre" then
				p.Material = Enum.Material.Glass
				p.Color = options.V or BLANC
				p.Transparency = 0.45
			else
				p.Material = Enum.Material.Neon
				p.Color = (if zone == "NeonA" then options.A elseif zone == "NeonB" then options.B else options.C) or BLANC
				if zone == "NeonC" and (string.find(nom, "Facade") or string.find(nom, "Tour") or string.find(nom, "Immeuble")) then
					p.Color = fenetre(p.Color, p.CFrame.Position)
				end
			end
		end
		p.Parent = parent
		table.insert(poses, p)
	end
	return poses
end

return Decors
