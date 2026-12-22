--!strict
-- ✨ EFFETS VISUELS LOCAUX : la corde de grappin des autres joueurs.
-- (Les effets de tir sont dans EffetsSkins.luau : un style par skin.)

local EffetsVisuels = {}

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
