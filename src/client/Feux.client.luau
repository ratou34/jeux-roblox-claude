-- 🎆 FEUX D'ARTIFICE
-- Les jours de fête (Config.JOURS_DE_FETE), des feux d'artifice éclatent dans le ciel autour du joueur.
-- Seul ce joueur les voit (rien n'est créé sur le serveur), et il n'y en a qu'un à la fois.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer

local COULEURS = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 205, 50),
	Color3.fromRGB(110, 255, 130),
	Color3.fromRGB(120, 200, 255),
	Color3.fromRGB(255, 120, 220),
	Color3.new(1, 1, 1),
}

local function estUnJourDeFete(): boolean
	local fete = workspace:GetAttribute("Fete")
	-- L'option « Feux d'artifice » de la fenêtre Options peut les couper.
	return type(fete) == "string" and fete ~= "" and joueur:GetAttribute("OptionFeux") ~= false
end

local function lancerFeu(centre: Vector3)
	local couleur = COULEURS[math.random(1, #COULEURS)]
	local depart = centre + Vector3.new(math.random(-50, 50), 0, math.random(-50, 50))
	local hauteur = math.random(45, 70)

	-- La fusée : une petite boule lumineuse qui monte.
	local fusee = Instance.new("Part")
	fusee.Name = "FeuDArtifice"
	fusee.Shape = Enum.PartType.Ball
	fusee.Size = Vector3.new(0.6, 0.6, 0.6)
	fusee.Material = Enum.Material.Neon
	fusee.Color = couleur
	fusee.Anchored = true
	fusee.CanCollide = false
	fusee.CanQuery = false
	fusee.CanTouch = false
	fusee.Position = depart
	fusee.Parent = workspace

	local montee = TweenService:Create(
		fusee,
		TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = depart + Vector3.new(0, hauteur, 0) }
	)
	montee.Completed:Once(function()
		-- L'explosion : des étincelles dans toutes les directions.
		fusee.Transparency = 1
		local etincelles = Instance.new("ParticleEmitter")
		etincelles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		etincelles.Color = ColorSequence.new(couleur)
		etincelles.LightEmission = 1
		etincelles.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		etincelles.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		etincelles.Speed = NumberRange.new(18, 26)
		etincelles.Lifetime = NumberRange.new(1.2, 1.8)
		etincelles.Drag = 2
		etincelles.Acceleration = Vector3.new(0, -8, 0)
		etincelles.SpreadAngle = Vector2.new(180, 180)
		etincelles.Rate = 0
		etincelles.Parent = fusee
		etincelles:Emit(70)
		task.delay(2.5, function()
			fusee:Destroy()
		end)
	end)
	montee:Play()
end

task.spawn(function()
	while true do
		task.wait(math.random(30, 60) / 10) -- Entre 3 et 6 secondes.
		local personnage = joueur.Character
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
		if estUnJourDeFete() and racine and racine:IsA("BasePart") then
			lancerFeu(racine.Position)
		end
	end
end)
