--!strict
-- 🕳️ LES TRACES DE BALLES sur les murs et le sol : un point brûlant qui refroidit, puis une marque sombre qui s'efface.
-- Des pièces recyclées, jamais plus de quelques dizaines ; aucune sur téléphone ni en qualité basse.

local RunService = game:GetService("RunService")

local Reglages = require(script.Parent.Reglages)

local Traces = {}

local MAX = { [0] = 48, 18, 0 }
local DUREE, CHAUD = 9, 0.7
local LOIN = CFrame.new(0, 9000, 0)

type Trace = { marque: Part, braise: Part, debut: number }
local traces: { Trace } = {}
local prochaine = 1
local dossier = Instance.new("Folder")
dossier.Name = "Traces"
dossier.Parent = workspace

local function piece(taille: number, epais: number, couleur: Color3, materiau: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = "Trace"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(epais, taille, taille)
	p.Color = couleur
	p.Material = materiau
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = LOIN
	p.Parent = dossier
	return p
end

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include

-- `position` : là où la balle s'arrête ; `depuis` : d'où elle vient (seulement sa direction compte)
function Traces.poser(position: Vector3, depuis: Vector3)
	local max = if Reglages.telephone() then 0 else MAX[Reglages.niveau()]
	if max == 0 or depuis.Magnitude < 0.01 or (position - workspace.CurrentCamera.CFrame.Position).Magnitude > 130 then
		return
	end
	local decor: { Instance } = {}
	for _, nom in { "Arene", "Duels" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(decor, d)
		end
	end
	rayon.FilterDescendantsInstances = decor
	local sens = depuis.Unit
	-- (sur un joueur ou dans le vide, il n'y a pas de mur juste derrière : pas de trace)
	local r = workspace:Raycast(position + sens * 0.6, sens * -1.2, rayon)
	if not r then
		return
	end
	if prochaine > max then
		prochaine = 1
	end
	local t = traces[prochaine]
	if not t then
		t = { marque = piece(0.4, 0.05, Color3.fromRGB(16, 15, 17), Enum.Material.SmoothPlastic), braise = piece(0.2, 0.09, Color3.fromRGB(255, 176, 96), Enum.Material.Neon), debut = 0 }
		traces[prochaine] = t
	end
	prochaine += 1
	local n = r.Normal
	local cf = CFrame.lookAt(r.Position, r.Position + n, if math.abs(n.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
	t.debut = os.clock()
	t.marque.CFrame = cf
	t.marque.Transparency = 0.25
	t.braise.CFrame = cf
	t.braise.Transparency = 0
end

local prochainTour = 0
RunService.Heartbeat:Connect(function()
	local maintenant = os.clock()
	if maintenant < prochainTour then
		return
	end
	prochainTour = maintenant + 0.05
	for _, t in traces do
		if t.debut > 0 then
			local age = maintenant - t.debut
			if age > DUREE then
				t.debut = 0
				t.marque.CFrame, t.braise.CFrame = LOIN, LOIN
			else
				t.marque.Transparency = 0.25 + 0.75 * math.clamp((age - DUREE * 0.6) / (DUREE * 0.4), 0, 1)
				t.braise.Transparency = math.clamp(age / CHAUD, 0, 1)
			end
		end
	end
end)

return Traces
