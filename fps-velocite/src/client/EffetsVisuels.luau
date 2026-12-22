--!strict
-- ✨ CORDES DE GRAPPIN ET TRAÎNÉES (les cosmétiques « corde » et « trainee » de la boutique)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Economie = require(ReplicatedStorage.Shared.Economie)

local EffetsVisuels = {}

local BLANC = Color3.new(1, 1, 1)
local JAUNE = Color3.fromRGB(255, 225, 60)
local ETINCELLE, FEU, FUMEE =
	"rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds"

--------------------------------------------------------------------------------
-- Cordes
--------------------------------------------------------------------------------

export type Corde = { mou: number, detruire: (self: Corde) -> () }
type CordeActive = { corde: Corde, depart: Attachment, bout: Attachment, faisceaux: { Beam }, maillons: { BasePart }, style: string }

local actives: { CordeActive } = {}

local function dossier(): Instance
	return workspace:FindFirstChild("EffetsLocaux") or workspace
end

local function faisceau(depart: Attachment, bout: Attachment, largeur: number, couleur: Color3, couleur2: Color3, transparence: number?): Beam
	local b = Instance.new("Beam")
	b.Attachment0 = depart
	b.Attachment1 = bout
	b.Width0 = largeur * 0.75
	b.Width1 = largeur
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 3
	b.Segments = 12
	b.Color = ColorSequence.new(couleur, couleur2)
	b.Transparency = NumberSequence.new(transparence or 0)
	b.Parent = bout
	return b
end

local MAX_MAILLONS = 34

local function maillon(couleur: Color3, taille: Vector3, materiau: Enum.Material): BasePart
	local p = Instance.new("Part")
	p.Name = "Maillon"
	p.Size = taille
	p.Color = couleur
	p.Material = materiau
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = CFrame.new(0, 9000, 0)
	p.Parent = dossier()
	return p
end

-- `style` : la clé du cosmétique (« Laser », « ChaineOr »…) ou nil pour la corde de base.
function EffetsVisuels.corde(style: any, depart: Attachment, bout: Attachment): Corde
	local def = Economie.cosmetique("corde", style)
	local cle = if def then def.cle else ""
	local c1, c2 = JAUNE, JAUNE
	if def then
		c1, c2 = def.couleur, def.couleur2
	end
	local faisceaux: { Beam } = {}
	local maillons: { BasePart } = {}
	if cle == "Liane" then
		faisceaux = { faisceau(depart, bout, 0.16, c1, c2), faisceau(depart, bout, 0.1, c2, c1) }
		for _, b in faisceaux do
			b.LightEmission = 0.2
		end
		for k = 1, 14 do
			table.insert(maillons, maillon(if k % 2 == 0 then c1 else Color3.fromRGB(130, 220, 90), Vector3.new(0.34, 0.03, 0.2), Enum.Material.SmoothPlastic))
		end
	elseif cle == "Laser" then
		faisceaux = { faisceau(depart, bout, 0.22, c1, c1, 0.35), faisceau(depart, bout, 0.08, BLANC, c2) }
	elseif cle == "Toile" then
		faisceaux = { faisceau(depart, bout, 0.06, c1, c1), faisceau(depart, bout, 0.04, c2, c1, 0.2), faisceau(depart, bout, 0.04, c2, c1, 0.2) }
	elseif cle == "Glace" then
		faisceaux = { faisceau(depart, bout, 0.12, c1, c2, 0.1) }
		for k = 1, 18 do
			table.insert(maillons, maillon(if k % 2 == 0 then c1 else c2, Vector3.new(0.12, 0.12, 0.5), Enum.Material.Glass))
		end
	elseif cle == "ChaineOr" or cle == "Infernal" then
		local or_ = cle == "ChaineOr"
		if not or_ then
			faisceaux = { faisceau(depart, bout, 0.3, c1, c2, 0.55) }
		end
		for k = 1, MAX_MAILLONS do
			local brulant = not or_ and k % 3 == 0
			table.insert(maillons, maillon(if or_ then (if k % 2 == 0 then c1 else c2) elseif brulant then c1 else Color3.fromRGB(38, 20, 22), Vector3.new(0.26, 0.09, 0.46), if brulant then Enum.Material.Neon else Enum.Material.Metal))
		end
	elseif cle == "Eclair" then
		faisceaux = { faisceau(depart, bout, 0.05, c2, c2, 0.2) }
		for _ = 1, 16 do
			table.insert(maillons, maillon(if #maillons % 3 == 0 then c2 else c1, Vector3.new(0.07, 0.07, 1), Enum.Material.Neon))
		end
	else
		faisceaux = { faisceau(depart, bout, 0.18, c1, c1) }
	end
	local active: CordeActive
	local corde = { mou = 0 }
	function corde.detruire(_: any)
		local i = table.find(actives, active)
		if i then
			table.remove(actives, i)
		end
		for _, m in maillons do
			m:Destroy()
		end
		for _, b in faisceaux do
			b:Destroy()
		end
	end
	active = { corde = corde :: any, depart = depart, bout = bout, faisceaux = faisceaux, maillons = maillons, style = cle }
	table.insert(actives, active)
	return corde :: any
end

local LOIN = CFrame.new(0, 9000, 0)
local dernierEclair = 0

RunService.RenderStepped:Connect(function()
	if #actives == 0 then
		return
	end
	local t = os.clock()
	local nouvelEclair = t - dernierEclair > 0.045
	if nouvelEclair then
		dernierEclair = t
	end
	for _, a in actives do
		local mou = a.corde.mou
		for i, b in a.faisceaux do
			-- plusieurs brins : ils se croisent
			local s = if i == 1 then mou elseif i == 2 then -mou - 0.5 else mou * 0.4 + 0.5
			b.CurveSize0 = s
			b.CurveSize1 = -s
		end
		local n = #a.maillons
		if n == 0 or (a.style == "Eclair" and not nouvelEclair) then
			continue
		end
		local p, q = a.depart.WorldPosition, a.bout.WorldPosition
		local distance = (q - p).Magnitude
		if distance < 0.5 then
			for _, m in a.maillons do
				m.CFrame = LOIN
			end
			continue
		end
		local cf = CFrame.lookAt(p, q)
		if a.style == "Eclair" then
			local precedent = p
			for k, m in a.maillons do
				local e = if k == n then 0 else math.min(0.9, distance * 0.03)
				local point = (cf * CFrame.new((math.random() - 0.5) * 2 * e, (math.random() - 0.5) * 2 * e, -distance * k / n)).Position
				local d = (point - precedent).Magnitude
				m.Size = Vector3.new(0.07, 0.07, math.max(d, 0.05))
				m.CFrame = if d > 0.01 then CFrame.lookAt((point + precedent) / 2, point) else LOIN
				precedent = point
			end
			continue
		end
		-- les maillons se suivent ; si la corde est très longue, ils s'espacent
		local chaine = a.style == "ChaineOr" or a.style == "Infernal"
		local pas = if chaine then math.max(0.38, distance / n) else distance / n
		for k, m in a.maillons do
			local d = (k - 0.5) * pas
			if d > distance then
				m.CFrame = LOIN
				continue
			end
			local x = math.sin(d / distance * math.pi) * mou * 0.7
			local pose = cf * CFrame.new(0, x, -d)
			if chaine then
				m.CFrame = pose * CFrame.Angles(0, 0, (k % 2) * math.pi / 2 + t * 0.6)
			elseif a.style == "Liane" then
				m.CFrame = pose * CFrame.Angles(0, 0, k * 2.4) * CFrame.new(0.2, 0, 0) * CFrame.Angles(0.4, 0, 0.3)
			else
				m.CFrame = pose * CFrame.Angles(k * 1.3, k * 0.5, k * 2.4) -- givre
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- Traînées derrière les joueurs rapides
--------------------------------------------------------------------------------

export type Trainee = { regler: (self: Trainee, force: number) -> (), detruire: (self: Trainee) -> () }

local function bande(racine: BasePart, y0: number, y1: number, x: number, couleurs: ColorSequence, vie: number, transparence: number): (Trail, { Instance })
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(x, y0, 0.3), Vector3.new(x, y1, 0.3)
	a0.Parent, a1.Parent = racine, racine
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Color = couleurs
	t.Lifetime = vie
	t.LightEmission = 1
	t.LightInfluence = 0
	t.FaceCamera = true
	t.MinLength = 0.4
	t.Transparency = NumberSequence.new(transparence, 1)
	t.WidthScale = NumberSequence.new(1, 0.1)
	t.Enabled = false
	t.Parent = racine
	return t, { a0, a1 }
end

local function sequence(...: Color3): ColorSequence
	local c = { ... }
	local points = {}
	for i, couleur in c do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#c - 1), couleur))
	end
	return ColorSequence.new(points)
end

function EffetsVisuels.trainee(cle: any, racine: BasePart): Trainee?
	local def = Economie.cosmetique("trainee", cle)
	if not def then
		return nil
	end
	local c1, c2 = def.couleur, def.couleur2
	local bandes: { Trail } = {}
	local objets: { Instance } = {}
	local emetteurs: { { e: ParticleEmitter, debit: number } } = {}
	local function ruban(y0: number, y1: number, x: number, couleurs: ColorSequence, vie: number, transparence: number)
		local t, attaches = bande(racine, y0, y1, x, couleurs, vie, transparence)
		table.insert(bandes, t)
		table.insert(objets, t)
		for _, a in attaches do
			table.insert(objets, a)
		end
	end
	local function souffle(texture: string, couleurs: ColorSequence, taille: number, vie: number, debit: number, montee: number, emission: number, y: number)
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, y, 0.3)
		a.Parent = racine
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		e.Color = couleurs
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, taille * 0.4), NumberSequenceKeypoint.new(0.3, taille), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.15, 1)
		e.Lifetime = NumberRange.new(vie * 0.6, vie)
		e.Speed = NumberRange.new(0.5, 2.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, montee, 0)
		e.LightEmission = emission
		e.LightInfluence = 0
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rate = debit
		e.Enabled = false
		e.Parent = a
		table.insert(objets, a)
		table.insert(emetteurs, { e = e, debit = debit })
	end
	if def.cle == "Vapeur" then
		ruban(0.9, 1.05, -0.9, sequence(c1, c2), 0.5, 0.35)
		ruban(0.9, 1.05, 0.9, sequence(c1, c2), 0.5, 0.35)
	elseif def.cle == "Neon" then
		ruban(0.1, 0.9, 0, sequence(c1, c2), 0.6, 0.25)
		ruban(-0.9, -0.1, 0, sequence(c2, c1), 0.6, 0.25)
	elseif def.cle == "Etincelles" then
		souffle(ETINCELLE, sequence(BLANC, c1, c2), 0.45, 0.6, 70, -20, 1, -2.4)
	elseif def.cle == "ArcEnCiel" then
		for k = 0, 5 do
			local c = Color3.fromHSV(k / 6, 0.85, 1)
			ruban(1 - k * 0.32, 0.68 - k * 0.32, 0, sequence(c, c), 0.7, 0.15)
		end
	elseif def.cle == "Petales" then
		souffle(ETINCELLE, sequence(c2, c1, Color3.fromRGB(255, 90, 140)), 0.55, 1.4, 55, -2, 0.6, 0)
		ruban(0.3, 0.6, 0, sequence(c2, c1), 0.4, 0.6)
	elseif def.cle == "Flammes" then
		souffle(FEU, sequence(c2, c1, Color3.fromRGB(140, 15, 0)), 1.8, 0.7, 60, 7, 0.9, -1)
		souffle(ETINCELLE, sequence(BLANC, c1), 0.3, 0.8, 25, 4, 1, -1)
	elseif def.cle == "Etoiles" then
		souffle(ETINCELLE, sequence(BLANC, c1, Color3.fromRGB(80, 90, 255)), 0.7, 1.3, 80, 0, 1, 0)
		ruban(-0.4, 0.8, 0, sequence(BLANC, c1), 0.8, 0.45)
	elseif def.cle == "Ombres" then
		souffle(FUMEE, sequence(c1, c2), 2.2, 1, 45, 2, 0, -0.5)
		ruban(-1, 1.2, -0.3, sequence(c1, c2), 0.7, 0.3)
		ruban(-0.6, 0.9, 0.3, sequence(c2, c2), 0.9, 0.2)
	end
	local actif = false
	local trainee = {}
	function trainee.regler(_: any, force: number)
		local a = force > 0.05
		if a ~= actif then
			actif = a
			for _, b in bandes do
				b.Enabled = a
			end
			for _, s in emetteurs do
				s.e.Enabled = a
			end
		end
	end
	function trainee.detruire(_: any)
		for _, o in objets do
			o:Destroy()
		end
	end
	return trainee :: any
end

return EffetsVisuels
