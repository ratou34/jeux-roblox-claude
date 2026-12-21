--!strict
-- ✨ EFFETS VISUELS LOCAUX (traînées de balles, impacts, éclairs, explosions)
-- Tous ces objets n'existent que sur l'écran du joueur : ils ne gênent ni les tirs ni la physique.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local EffetsVisuels = {}

local function dossier(): Folder
	local d = workspace:FindFirstChild("EffetsLocaux")
	if not d then
		d = Instance.new("Folder")
		d.Name = "EffetsLocaux"
		d.Parent = workspace
	end
	return d :: Folder
end

local function partNeon(taille: Vector3, cf: CFrame, couleur: Color3, forme: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = couleur
	p.Shape = forme or Enum.PartType.Block
	p.Size = taille
	p.CFrame = cf
	p.Parent = dossier()
	return p
end

local function disparaitre(part: BasePart, duree: number, tailleFinale: Vector3?)
	local objectif: { [string]: any } = { Transparency = 1 }
	if tailleFinale then
		objectif.Size = tailleFinale
	end
	TweenService:Create(part, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), objectif):Play()
	Debris:AddItem(part, duree + 0.05)
end

function EffetsVisuels.traceur(depart: Vector3, fin: Vector3, couleur: Color3, epaisseur: number?)
	local longueur = (fin - depart).Magnitude
	if longueur < 0.5 then
		return
	end
	local e = epaisseur or 0.07
	local milieu = (depart + fin) / 2
	local p = partNeon(Vector3.new(e, e, longueur), CFrame.lookAt(milieu, fin), couleur)
	p.Transparency = 0.15
	disparaitre(p, if e > 0.1 then 0.35 else 0.12)
end

function EffetsVisuels.impact(position: Vector3, normale: Vector3, couleur: Color3)
	local p = partNeon(Vector3.new(0.35, 0.35, 0.35), CFrame.new(position + normale * 0.05), couleur, Enum.PartType.Ball)
	disparaitre(p, 0.2, Vector3.new(1.2, 1.2, 1.2))
end

function EffetsVisuels.eclair(position: Vector3, couleur: Color3)
	local p = partNeon(Vector3.new(0.45, 0.45, 0.45), CFrame.new(position), couleur, Enum.PartType.Ball)
	p.Transparency = 0.2
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = 10
	lumiere.Brightness = 4
	lumiere.Parent = p
	disparaitre(p, 0.06, Vector3.new(0.8, 0.8, 0.8))
end

function EffetsVisuels.explosion(centre: Vector3, rayon: number, couleur: Color3)
	local boule = partNeon(Vector3.new(2, 2, 2), CFrame.new(centre), couleur, Enum.PartType.Ball)
	boule.Transparency = 0.1
	local lumiere = Instance.new("PointLight")
	lumiere.Color = couleur
	lumiere.Range = rayon * 2.5
	lumiere.Brightness = 6
	lumiere.Parent = boule
	disparaitre(boule, 0.35, Vector3.one * rayon * 2)
	local coeur = partNeon(Vector3.new(1, 1, 1), CFrame.new(centre), Color3.new(1, 1, 1), Enum.PartType.Ball)
	disparaitre(coeur, 0.2, Vector3.one * rayon)
	-- éclats
	for _ = 1, 10 do
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		local eclat = partNeon(Vector3.new(0.25, 0.25, 1.4), CFrame.lookAt(centre, centre + direction), couleur)
		local objectif = { CFrame = CFrame.lookAt(centre + direction * rayon, centre + direction * (rayon + 1)), Transparency = 1 }
		TweenService:Create(eclat, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), objectif):Play()
		Debris:AddItem(eclat, 0.45)
	end
end

-- Corde de grappin d'un autre joueur.
function EffetsVisuels.corde(depart: Attachment, point: Vector3): Instance
	local a1 = Instance.new("Attachment")
	a1.WorldPosition = point
	a1.Parent = workspace.Terrain
	local b = Instance.new("Beam")
	b.Attachment0 = depart
	b.Attachment1 = a1
	b.Width0 = 0.18
	b.Width1 = 0.18
	b.FaceCamera = true
	b.LightEmission = 1
	b.Segments = 1
	b.Color = ColorSequence.new(Color3.fromRGB(255, 220, 40))
	b.Parent = a1
	return a1
end

return EffetsVisuels
