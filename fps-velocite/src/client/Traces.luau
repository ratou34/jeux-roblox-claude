--!strict
-- 🕳️ LES TRACES DE BALLES sur les murs et le sol : un point brûlant qui refroidit, puis une marque sombre qui s'efface.
-- Une roquette laisse une brûlure : des taches sombres qui se fondent, des traits projetés, des braises qui refroidissent.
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

local function viserDecor()
	local decor: { Instance } = {}
	for _, nom in { "Arene", "Duels" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(decor, d)
		end
	end
	rayon.FilterDescendantsInstances = decor
end

-- `position` : là où la balle s'arrête ; `depuis` : d'où elle vient (seulement sa direction compte)
function Traces.poser(position: Vector3, depuis: Vector3)
	local max = if Reglages.telephone() then 0 else MAX[Reglages.niveau()]
	if max == 0 or depuis.Magnitude < 0.01 or (position - workspace.CurrentCamera.CFrame.Position).Magnitude > 130 then
		return
	end
	viserDecor()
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

-- Les brûlures
local MAX_BRULURES = { [0] = 5, 2, 0 }
local DUREE_BRULURE = 14
local TRAITS = 9
type Brulure = { taches: { Part }, traits: { Part }, braises: { Part }, debut: number }
local brulures: { Brulure } = {}
local prochaineBrulure = 1
local alea = Random.new()
local SUIE = Color3.fromRGB(18, 15, 15)
local AUTOUR = { -Vector3.yAxis, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis, Vector3.yAxis }

function Traces.bruler(centre: Vector3, taille: number)
	local max = if Reglages.telephone() then 0 else MAX_BRULURES[Reglages.niveau()]
	if max == 0 or (centre - workspace.CurrentCamera.CFrame.Position).Magnitude > 200 then
		return
	end
	viserDecor()
	local touche: RaycastResult? = nil
	for _, sens in AUTOUR do -- la surface la plus proche
		local r = workspace:Raycast(centre, sens * 3.5, rayon)
		if r and (not touche or r.Distance < touche.Distance) then
			touche = r
		end
	end
	if not touche then
		return -- (en l'air)
	end
	if prochaineBrulure > max then
		prochaineBrulure = 1
	end
	local b = brulures[prochaineBrulure]
	if not b then
		local neuve: Brulure = { taches = {}, traits = {}, braises = {}, debut = 0 }
		for k = 1, 3 do
			table.insert(neuve.taches, piece(1, 0.05 + 0.01 * k, SUIE, Enum.Material.SmoothPlastic))
		end
		for _ = 1, TRAITS do
			local p = piece(1, 0.05, SUIE, Enum.Material.SmoothPlastic)
			p.Shape = Enum.PartType.Block
			table.insert(neuve.traits, p)
		end
		for _ = 1, 8 do
			local p = piece(1, 0.1, Color3.fromRGB(255, 120, 50), Enum.Material.Neon)
			p.Shape = Enum.PartType.Block
			table.insert(neuve.braises, p)
		end
		brulures[prochaineBrulure] = neuve
		b = neuve
	end
	prochaineBrulure += 1
	local n = touche.Normal
	local plan = CFrame.lookAt(touche.Position, touche.Position + n, if math.abs(n.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0) -- (X sort du mur)
	for k, p in b.taches do
		local d = taille * ({ 1, 0.72, 0.42 })[k]
		p.Size = Vector3.new(p.Size.X, d, d)
		p.CFrame = plan * CFrame.new(0, alea:NextNumber(-0.09, 0.09) * taille, alea:NextNumber(-0.09, 0.09) * taille)
	end
	for k, p in b.traits do
		local long = taille * alea:NextNumber(0.22, 0.5)
		p.Size = Vector3.new(0.05, long, alea:NextNumber(0.05, 0.16) * taille * 0.4)
		p.CFrame = plan * CFrame.Angles((k + alea:NextNumber(-0.35, 0.35)) * 2 * math.pi / TRAITS, 0, 0) * CFrame.new(0, taille * 0.4 + long / 2, 0)
	end
	for _, p in b.braises do
		p.Size = Vector3.new(0.1, alea:NextNumber(0.1, 0.34), alea:NextNumber(0.06, 0.14))
		p.CFrame = plan * CFrame.Angles(alea:NextNumber(0, 2 * math.pi), 0, 0) * CFrame.new(0, taille * alea:NextNumber(0.04, 0.42), 0) * CFrame.Angles(alea:NextNumber(0, 3), 0, 0)
	end
	b.debut = os.clock()
end

local function vieillir(b: Brulure, age: number)
	if age > DUREE_BRULURE then
		b.debut = 0
		for _, liste in { b.taches, b.traits, b.braises } do
			for _, p in liste do
				p.CFrame = LOIN
			end
		end
		return
	end
	local efface = math.clamp((age - DUREE_BRULURE * 0.6) / (DUREE_BRULURE * 0.4), 0, 1)
	for _, p in b.taches do
		p.Transparency = 0.62 + 0.38 * efface
	end
	for _, p in b.traits do
		p.Transparency = 0.6 + 0.4 * efface
	end
	for k, p in b.braises do
		p.Transparency = math.clamp(age / (0.8 + 0.25 * k), 0, 1)
	end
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
	for _, b in brulures do
		if b.debut > 0 then
			vieillir(b, maintenant - b.debut)
		end
	end
end)

return Traces
