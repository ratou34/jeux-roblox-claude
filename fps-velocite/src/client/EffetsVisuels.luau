--!strict
-- ✨ CORDES DE GRAPPIN ET TRAÎNÉES (les cosmétiques « corde » et « trainee » de la boutique)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Papillon = require(script.Parent.Papillon)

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

local function maillon(couleur: Color3, taille: Vector3, materiau: Enum.Material, forme: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Shape = forme or Enum.PartType.Block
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
	local cle = if def then def.modele or def.cle else ""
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
	elseif cle == "Ruban" then
		faisceaux = { faisceau(depart, bout, 0.42, c1, c1), faisceau(depart, bout, 0.3, c2, c2, 0.1) }
		for _, b in faisceaux do -- du tissu : il ne brille pas
			b.LightEmission = 0.15
			b.FaceCamera = false
			b.Brightness = 1
		end
	elseif cle == "Bulles" then
		faisceaux = { faisceau(depart, bout, 0.05, c2, c1, 0.3) }
		for k = 1, 26 do
			table.insert(maillons, maillon(c1:Lerp(c2, (k % 5) / 4), Vector3.one * (if k % 3 == 0 then 0.36 else 0.24), Enum.Material.Glass, Enum.PartType.Ball))
		end
	elseif cle == "Adn" then
		for k = 1, MAX_MAILLONS do -- un sur trois est un barreau, les autres suivent les deux brins
			local barreau = k % 3 == 0
			table.insert(maillons, maillon(if barreau then BLANC elseif k % 3 == 1 then c1 else c2, if barreau then Vector3.new(0.62, 0.06, 0.06) else Vector3.new(0.13, 0.13, 0.5), Enum.Material.Neon))
		end
	elseif cle == "Vertebres" then
		faisceaux = { faisceau(depart, bout, 0.12, c2, c2, 0.25) }
		for k = 1, MAX_MAILLONS do -- une vertèbre, puis ses côtes
			table.insert(maillons, maillon(if k % 2 == 0 then c1 else c1:Lerp(c2, 0.35), if k % 2 == 0 then Vector3.new(0.34, 0.4, 0.3) else Vector3.new(1.05, 0.12, 0.14), if k % 2 == 0 then Enum.Material.SmoothPlastic else Enum.Material.Neon))
		end
	elseif cle == "Comete" then
		faisceaux = { faisceau(depart, bout, 0.07, c1, c2, 0.35), faisceau(depart, bout, 0.24, c2, c1, 0.75) }
		for k = 1, 16 do
			table.insert(maillons, maillon(if k % 2 == 0 then c1 else BLANC, Vector3.new(0.16, 0.16, if k % 2 == 0 then 0.9 else 0.16), Enum.Material.Neon))
		end
	elseif cle == "Branche" then
		faisceaux = { faisceau(depart, bout, 0.09, c1, c2) }
		for k = 1, MAX_MAILLONS do -- les feuilles, deux par deux
			table.insert(maillons, maillon(if k % 4 < 2 then c1 else c1:Lerp(c2, 0.55), Vector3.new(0.17, 0.05, 0.5), Enum.Material.Neon))
		end
	elseif cle == "Constellation" then
		for k = 1, 24 do -- une étoile, puis le trait qui la relie à la suivante
			if k % 2 == 1 then
				table.insert(maillons, maillon(if k % 3 == 0 then c1 else c2, Vector3.one * (if k % 4 == 1 then 0.34 else 0.2), Enum.Material.Neon, Enum.PartType.Ball))
			else
				table.insert(maillons, maillon(c1, Vector3.new(0.045, 0.045, 1), Enum.Material.Neon))
			end
		end
	elseif cle == "Nuee" then
		faisceaux = { faisceau(depart, bout, 0.07, c1, c2, 0.15), faisceau(depart, bout, 0.2, c1, c2, 0.75) }
		for k = 1, 28 do -- deux ailes par papillon
			table.insert(maillons, maillon(if (k + 1) // 2 % 2 == 0 then c1 else c2, Vector3.new(0.42, 0.03, 0.26), Enum.Material.Neon))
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
		if a.style == "Constellation" then
			local nb = n // 2
			local ecart = math.min(0.62, distance * 0.05)
			local function etoile(i: number): Vector3 -- les étoiles ne sont pas en ligne : toujours au même endroit
				if i > nb then
					return q
				end
				local x = math.sin((i - 0.5) / nb * math.pi) * mou * 0.7
				return (cf * CFrame.new(math.sin(i * 2.4) * ecart, math.cos(i * 1.7) * ecart + x, -distance * (i - 0.5) / nb)).Position
			end
			for k, m in a.maillons do
				local i = (k + 1) // 2
				local point = etoile(i)
				if k % 2 == 1 then
					m.CFrame = CFrame.new(point)
					m.Transparency = 0.25 + 0.25 * math.sin(t * 5 + i * 1.9)
				else
					local d = etoile(i + 1) - point
					m.Size = Vector3.new(0.045, 0.045, math.max(d.Magnitude, 0.05))
					m.CFrame = if d.Magnitude > 0.01 then CFrame.lookAt(point + d / 2, point + d) else LOIN
				end
			end
			continue
		end
		if a.style == "Nuee" then
			local nb = n // 2
			for k, m in a.maillons do
				local i, cote = (k + 1) // 2, if k % 2 == 0 then 1 else -1
				local d = ((i - 0.5) / nb * distance + t * (5 + i % 3)) % distance -- ils remontent vers le crochet
				local ang = i * 2.4 + t * 1.6
				local x = math.sin(d / distance * math.pi) * mou * 0.7
				m.CFrame = cf * CFrame.new(math.cos(ang) * 0.4, x + math.sin(ang) * 0.4, -d)
					* CFrame.Angles(0, 0, cote * (0.35 + 0.75 * math.sin(t * 17 + i * 1.9)))
					* CFrame.new(cote * 0.18, 0, 0)
					* CFrame.Angles(0, cote * 0.6, 0)
			end
			continue
		end
		-- les maillons se suivent ; si la corde est très longue, ils s'espacent
		local chaine = a.style == "ChaineOr" or a.style == "Infernal"
		if a.style == "Vertebres" then
			chaine = true
		end
		local pas = if chaine then math.max(0.38, distance / n) else distance / n
		for k, m in a.maillons do
			local d = (k - 0.5) * pas
			if a.style == "Comete" then -- les étoiles glissent vers le crochet
				d = (d + t * 26) % distance
			end
			if d > distance then
				m.CFrame = LOIN
				continue
			end
			local x = math.sin(d / distance * math.pi) * mou * 0.7
			local pose = cf * CFrame.new(0, x, -d)
			if a.style == "Branche" then
				-- une paire de feuilles, une de chaque côté, qui pointent vers le crochet
				local cote = if k % 2 == 0 then 1 else -1
				local loin = ((k + 1) // 2 * 2 - 1.5) * pas
				local tige = cf * CFrame.new(0, math.sin(loin / distance * math.pi) * mou * 0.7, -loin)
				m.CFrame = tige * CFrame.Angles(0, 0, 0.5 + math.sin(t * 3 + k // 2) * 0.12) * CFrame.Angles(0, -cote * 0.62, 0) * CFrame.new(0, 0, -0.26)
			elseif a.style == "Vertebres" then
				m.CFrame = pose * CFrame.Angles(0, 0, math.sin(t * 2 + k * 0.35) * 0.35)
			elseif a.style == "Adn" then
				local tour = CFrame.Angles(0, 0, d * 0.9 + t * 2.5)
				m.CFrame = pose * tour * (if k % 3 == 0 then CFrame.identity else CFrame.new(if k % 3 == 1 then 0.33 else -0.33, 0, 0) * CFrame.Angles(if k % 3 == 1 then 0.3 else -0.3, 0, 0))
			elseif a.style == "Comete" or a.style == "Bulles" then
				m.CFrame = pose * CFrame.Angles(0, 0, k * 2.4 + t) * CFrame.new(if a.style == "Comete" then 0.16 else 0.05, 0, 0)
			elseif chaine then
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

-- Le sillage d'un dash : deux traits fins, un court instant, pour voir où l'autre est parti
type Sillage = { traits: { Trail }, jusqua: number }
local sillages: { [BasePart]: Sillage } = setmetatable({}, { __mode = "k" }) :: any
local DUREE_SILLAGE = 0.2
function EffetsVisuels.sillage(racine: BasePart, couleur: Color3)
	local s = sillages[racine]
	if not s then
		local neuf: Sillage = { traits = {}, jusqua = 0 }
		for _, y in { 1.1, -1.3 } do
			local t = bande(racine, y, y - 0.35, 0, ColorSequence.new(couleur), 0.28, 0.35)
			t.Name = "SillageDash"
			table.insert(neuf.traits, t)
		end
		sillages[racine] = neuf
		s = neuf
	end
	s.jusqua = os.clock() + DUREE_SILLAGE
	for _, t in s.traits do
		t.Color = ColorSequence.new(couleur)
		t.Enabled = true
	end
	task.delay(DUREE_SILLAGE + 0.02, function()
		if os.clock() >= s.jusqua then
			for _, t in s.traits do
				t.Enabled = false
			end
		end
	end)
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
	local style = def.modele or def.cle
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
	if style == "Vapeur" then
		ruban(0.9, 1.05, -0.9, sequence(c1, c2), 0.5, 0.35)
		ruban(0.9, 1.05, 0.9, sequence(c1, c2), 0.5, 0.35)
	elseif style == "Neon" then
		ruban(0.1, 0.9, 0, sequence(c1, c2), 0.6, 0.25)
		ruban(-0.9, -0.1, 0, sequence(c2, c1), 0.6, 0.25)
	elseif style == "Etincelles" then
		souffle(ETINCELLE, sequence(BLANC, c1, c2), 0.45, 0.6, 70, -20, 1, -2.4)
	elseif style == "ArcEnCiel" then
		for k = 0, 5 do
			local c = Color3.fromHSV(k / 6, 0.85, 1)
			ruban(1 - k * 0.32, 0.68 - k * 0.32, 0, sequence(c, c), 0.7, 0.15)
		end
	elseif style == "Petales" then
		souffle(ETINCELLE, sequence(c2, c1, Color3.fromRGB(255, 90, 140)), 0.55, 1.4, 55, -2, 0.6, 0)
		ruban(0.3, 0.6, 0, sequence(c2, c1), 0.4, 0.6)
	elseif style == "Flammes" then
		souffle(FEU, sequence(c2, c1, Color3.fromRGB(140, 15, 0)), 1.8, 0.7, 60, 7, 0.9, -1)
		souffle(ETINCELLE, sequence(BLANC, c1), 0.3, 0.8, 25, 4, 1, -1)
	elseif style == "Etoiles" then
		souffle(ETINCELLE, sequence(BLANC, c1, Color3.fromRGB(80, 90, 255)), 0.7, 1.3, 80, 0, 1, 0)
		ruban(-0.4, 0.8, 0, sequence(BLANC, c1), 0.8, 0.45)
	elseif style == "Ombres" then
		souffle(FUMEE, sequence(c1, c2), 2.2, 1, 45, 2, 0, -0.5)
		ruban(-1, 1.2, -0.3, sequence(c1, c2), 0.7, 0.3)
		ruban(-0.6, 0.9, 0.3, sequence(c2, c2), 0.9, 0.2)
	end
	local lissage = 0 -- part du chemin à faire à cette image (voir regler)
	local animer: ((force: number) -> ())? = nil
	if style == "Givre" then
		ruban(-0.2, 0.7, 0, sequence(c2, c1), 0.7, 0.35)
		souffle(ETINCELLE, sequence(BLANC, c2, c1), 0.35, 1.2, 40, -3, 0.8, 0.2)
	elseif style == "Helice" then
		ruban(-0.22, 0.22, 0, sequence(BLANC, c1), 0.9, 0.1)
		ruban(-0.22, 0.22, 0, sequence(BLANC, c2), 0.9, 0.1)
		local attaches: { Attachment } = {}
		for _, o in objets do
			if o:IsA("Attachment") then
				table.insert(attaches, o)
			end
		end
		animer = function(_: number)
			local t = os.clock() * 11
			for i, a in attaches do -- deux attaches par ruban, les rubans sont face à face
				local ang = t + (if i > 2 then math.pi else 0)
				local r = if i % 2 == 0 then 1.75 else 1.4
				a.Position = Vector3.new(math.cos(ang) * r, math.sin(ang) * r, 0.4)
			end
		end
	elseif style == "Ailes" then
		-- sept plumes par aile, qui s'ouvrent avec la vitesse et battent doucement
		local plumes: { { p: BasePart, cote: number, k: number } } = {}
		for _, cote in { -1, 1 } do
			for k = 0, 6 do
				local p = maillon(c1:Lerp(c2, k / 6), Vector3.new(0.05, 0.62 - k * 0.04, 4.4 - math.abs(k - 4) * 0.55), Enum.Material.Neon)
				p.Transparency = 1
				table.insert(objets, p)
				table.insert(plumes, { p = p, cote = cote, k = k })
			end
		end
		souffle(ETINCELLE, sequence(BLANC, c1, c2), 0.35, 1, 22, -2, 1, 0.6)
		local ouvert = 0
		animer = function(force: number)
			ouvert += (math.clamp(force * 1.5, 0, 1) - ouvert) * lissage
			local t = os.clock()
			for _, x in plumes do
				if ouvert < 0.03 then
					x.p.CFrame = LOIN
					continue
				end
				local bat = math.sin(t * 5 - x.k * 0.3) * 0.16 * ouvert
				local eventail = math.rad(12 + x.k * 14) * ouvert + bat
				x.p.Transparency = 0.12 + 0.88 * (1 - ouvert)
				x.p.CFrame = racine.CFrame
					* CFrame.new(x.cote * 0.35, 0.75, 0.62)
					* CFrame.Angles(0, 0, -x.cote * (math.rad(48) - eventail))
					* CFrame.Angles(0, x.cote * math.rad(90 - 22 * ouvert), 0)
					* CFrame.new(0, x.k * -0.05, x.p.Size.Z / 2 + 0.15)
			end
		end
	elseif style == "Lauriers" then
		-- deux branches de feuilles partent du bas et se rejoignent presque en haut, comme sur une médaille
		local feuilles: { { p: BasePart, cote: number, k: number } } = {}
		for _, cote in { -1, 1 } do
			for k = 0, 17 do -- à chaque nœud : une feuille dehors, une feuille dedans
				local p = maillon(if k % 2 == 0 then c1 else c1:Lerp(c2, 0.6), Vector3.new(0.3, 0.9, 0.06), Enum.Material.Neon)
				p.Transparency = 1
				table.insert(objets, p)
				table.insert(feuilles, { p = p, cote = cote, k = k })
			end
		end
		ruban(0.5, 0.75, -0.7, sequence(c2, c1), 0.5, 0.4)
		ruban(0.5, 0.75, 0.7, sequence(c2, c1), 0.5, 0.4)
		souffle(ETINCELLE, sequence(BLANC, c2, c1), 0.35, 1, 24, -3, 1, 0.4)
		local ouvert = 0
		animer = function(force: number)
			ouvert += (math.clamp(force * 1.5, 0, 1) - ouvert) * lissage
			local t = os.clock()
			for _, x in feuilles do
				local noeud = x.k // 2
				-- les feuilles poussent l'une après l'autre, du bas vers le haut
				local pousse = math.clamp(ouvert * 2.2 - noeud * 0.13, 0, 1)
				if pousse < 0.03 then
					x.p.CFrame = LOIN
					continue
				end
				local ang = math.rad(-90 + x.cote * (12 + noeud * 17.5))
				local dehors = if x.k % 2 == 0 then 1 else -1
				local taille = (1 - noeud * 0.045) * pousse
				x.p.Size = Vector3.new(0.3 * taille, 0.92 * taille, 0.06)
				x.p.Transparency = 0.08 + 0.92 * (1 - pousse)
				x.p.CFrame = racine.CFrame
					* CFrame.new(0, 0.55, 0.95)
					* CFrame.new(math.cos(ang) * 1.85, math.sin(ang) * 1.85, 0)
					* CFrame.Angles(0, 0, ang + (if x.cote > 0 then 0 else math.pi))
					* CFrame.Angles(0, 0, -x.cote * dehors * (0.55 + math.sin(t * 3 + noeud) * 0.06))
					* CFrame.new(0, 0.4 * taille, dehors * 0.04)
			end
		end
	elseif style == "Couronne" then
		-- un disque noir, un cercle de feu et des rayons inégaux qui ondulent
		local RAYONS, R = 22, 1.35
		local disque = maillon(Color3.fromRGB(6, 6, 14), Vector3.new(0.1, R * 2, R * 2), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		local feu = maillon(c1, Vector3.new(0.06, R * 2.2, R * 2.2), Enum.Material.Neon, Enum.PartType.Cylinder)
		disque.Transparency, feu.Transparency = 1, 1
		table.insert(objets, disque)
		table.insert(objets, feu)
		local rayons: { BasePart } = {}
		for k = 1, RAYONS do
			local p = maillon(if k % 2 == 0 then c2 else c1, Vector3.new(0.12, 0.8, 0.05), Enum.Material.Neon)
			p.Transparency = 1
			table.insert(objets, p)
			table.insert(rayons, p)
		end
		ruban(0.5, 0.75, -0.7, sequence(c2, c1), 0.5, 0.4)
		ruban(0.5, 0.75, 0.7, sequence(c2, c1), 0.5, 0.4)
		souffle(ETINCELLE, sequence(BLANC, c2, c1), 0.4, 0.9, 26, 3, 1, 0.6)
		local ouvert = 0
		animer = function(force: number)
			ouvert += (math.clamp(force * 1.5, 0, 1) - ouvert) * lissage
			local t = os.clock()
			local base = racine.CFrame * CFrame.new(0, 0.75, 1)
			if ouvert < 0.03 then
				disque.CFrame, feu.CFrame = LOIN, LOIN
				for _, p in rayons do
					p.CFrame = LOIN
				end
				return
			end
			local r = R * ouvert
			disque.Size, feu.Size = Vector3.new(0.1, r * 2, r * 2), Vector3.new(0.06, r * 2.2, r * 2.2)
			disque.Transparency, feu.Transparency = 1 - ouvert, 1 - ouvert * 0.95
			disque.CFrame = base * CFrame.Angles(0, math.pi / 2, 0)
			feu.CFrame = disque.CFrame -- (plus fin et plus large : il ne dépasse que sur le bord)
			for k, p in rayons do
				local long = (if k % 5 == 0 then 1.5 elseif k % 2 == 0 then 0.9 else 0.5) * ouvert * (1 + 0.3 * math.sin(t * 7 + k * 1.7))
				p.Size = Vector3.new(0.12, long, 0.05)
				p.Transparency = 0.05 + 0.95 * (1 - ouvert)
				p.CFrame = base * CFrame.Angles(0, 0, k / RAYONS * 2 * math.pi + t * 0.25) * CFrame.new(0, r * 1.12 + long / 2, 0)
			end
		end
	elseif style == "Papillon" then
		-- quatre ailes en éventail : de longues lames qui se touchent, le bout sombre, et un petit corps
		local lames: { { p: BasePart, bout: BasePart, cote: number, a: number, l: number, bas: boolean } } = {}
		local SOMBRE = Color3.fromRGB(34, 14, 60)
		for _, cote in { -1, 1 } do
			for i, x in Papillon.LAMES do
				local p = maillon(c1:Lerp(c2, x.teinte), Vector3.new(0.1, 0.1, 0.05), Enum.Material.Neon)
				local bout = maillon(SOMBRE, Vector3.new(0.1, 0.1, 0.05), Enum.Material.SmoothPlastic)
				p.Transparency, bout.Transparency = 1, 1
				table.insert(objets, p)
				table.insert(objets, bout)
				table.insert(lames, { p = p, bout = bout, cote = cote, a = math.rad(x.angle), l = x.long, bas = i > Papillon.HAUTES })
			end
		end
		souffle(ETINCELLE, sequence(BLANC, c2, c1), 0.35, 1.1, 24, 1, 1, 0.6)
		local ouvert = 0
		animer = function(force: number)
			ouvert += (math.clamp(force * 1.5, 0, 1) - ouvert) * lissage
			local t = os.clock()
			for _, x in lames do
				if ouvert < 0.03 then
					x.p.CFrame, x.bout.CFrame = LOIN, LOIN
					continue
				end
				-- les ailes du bas battent un peu en retard
				local bat = 0.42 + 0.34 * math.sin(t * 6 - (if x.bas then 0.7 else 0))
				local l = x.l * 0.82 * ouvert
				local large = l * Papillon.LARGE
				local base = racine.CFrame
					* CFrame.new(x.cote * 0.12, 0.6, 0.75)
					* CFrame.Angles(0, -x.cote * bat, 0)
					* CFrame.Angles(0, 0, x.cote * x.a)
				x.p.Size, x.bout.Size = Vector3.new(l * 0.84, large, 0.05), Vector3.new(l * 0.16, large, 0.05)
				x.p.Transparency, x.bout.Transparency = 0.12 + 0.88 * (1 - ouvert), 1 - ouvert
				x.p.CFrame = base * CFrame.new(x.cote * l * 0.42, 0, 0)
				x.bout.CFrame = base * CFrame.new(x.cote * l * 0.92, 0, 0)
			end
		end
	elseif style == "Echos" then
		-- quatre silhouettes gardées en réserve : à tour de rôle, elles prennent la pose du joueur
		ruban(-0.8, 0.9, 0, sequence(c1, c2), 0.45, 0.55)
		local perso = racine.Parent
		type Image = { a: number, parts: { BasePart } }
		local images: { Image } = {}
		local prochaine, tour = 0, 0
		animer = function(force: number)
			local t = os.clock()
			if force > 0.05 and t >= prochaine and perso then
				prochaine = t + 0.11
				tour = tour % 4 + 1
				local ancienne: Image? = images[tour]
				local image: Image = ancienne or { a = 0, parts = {} }
				images[tour] = image
				image.a = t
				local n = 0
				for _, d in perso:GetChildren() do
					if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and n < 16 then
						n += 1
						local connue: BasePart? = image.parts[n]
						local p = connue or maillon(if tour % 2 == 0 then c2 else c1, Vector3.one, Enum.Material.Neon)
						if not connue then
							image.parts[n] = p
							table.insert(objets, p)
						end
						p.Size = d.Size * 0.94
						p.CFrame = d.CFrame
					end
				end
			end
			for _, image in images do
				local q = (t - image.a) / 0.42
				for _, p in image.parts do
					if q < 1 then
						p.Transparency = 0.7 + 0.3 * q
					elseif p.Transparency < 1 then
						p.Transparency = 1
						p.CFrame = LOIN
					end
				end
			end
		end
	end
	local actif = false
	local trainee = {}
	local dernierReglage = os.clock()
	function trainee.regler(_: any, force: number)
		-- même vitesse d'ouverture à 30, 60 ou 240 images par seconde
		local maintenant = os.clock()
		lissage = 1 - math.exp(-7.7 * math.min(maintenant - dernierReglage, 0.1))
		dernierReglage = maintenant
		if animer then
			animer(force)
		end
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
