-- ❄️ LA NEIGE D'HIVER
-- Pendant les mois choisis dans Config.MOIS_DE_NEIGE, de la neige tombe autour du joueur.
-- Elle suit la caméra : seul ce joueur la voit, et elle ne coûte presque rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local mois = (os.date("!*t") :: any).month
if not table.find(Config.MOIS_DE_NEIGE, mois) then
	return
end

-- Une plaque invisible au-dessus de la caméra, d'où tombent les flocons.
local plaque = Instance.new("Part")
plaque.Name = "Neige"
plaque.Anchored = true
plaque.CanCollide = false
plaque.CanQuery = false
plaque.CanTouch = false
plaque.Transparency = 1
plaque.Size = Vector3.new(120, 1, 120)
plaque.Parent = workspace

local flocons = Instance.new("ParticleEmitter")
flocons.Texture = "rbxasset://textures/particles/sparkles_main.dds"
flocons.Color = ColorSequence.new(Color3.new(1, 1, 1))
flocons.Size = NumberSequence.new(0.25)
flocons.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.2),
	NumberSequenceKeypoint.new(0.8, 0.2),
	NumberSequenceKeypoint.new(1, 1),
})
flocons.EmissionDirection = Enum.NormalId.Bottom
flocons.Speed = NumberRange.new(6, 9)
flocons.Lifetime = NumberRange.new(7, 9)
flocons.Rate = 120
flocons.SpreadAngle = Vector2.new(15, 15)
flocons.Acceleration = Vector3.new(1, 0, 0.5) -- Un petit vent.
flocons.Parent = plaque

-- L'option « Neige » de la fenêtre Options peut la couper.
local joueur = Players.LocalPlayer
local function majOption()
	flocons.Enabled = joueur:GetAttribute("OptionNeige") ~= false
end
joueur:GetAttributeChangedSignal("OptionNeige"):Connect(majOption)
majOption()

-- La plaque suit la caméra, 45 studs au-dessus.
RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if camera then
		plaque.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
	end
end)
