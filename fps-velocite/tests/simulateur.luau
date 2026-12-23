-- 🧪 SIMULATEUR : fait tourner les vrais scripts du joueur hors de Roblox, dans la vraie arène,
-- avec une physique simplifiée (gravité, sol, murs, LinearVelocity). Utilisé par tests/mouvement.luau.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Sim = {}
local Vector3, VraiCFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance

-- CFrame.lookAt de Lune est faux vers +Z, et CFrame.identity n'existe pas
local CFrame = setmetatable({
	identity = VraiCFrame.new(),
	lookAt = function(p, q, haut)
		local z = (p - q).Unit
		local x = (haut or Vector3.new(0, 1, 0)):Cross(z)
		x = if x.Magnitude < 1e-4 then Vector3.new(1, 0, 0):Cross(z).Unit else x.Unit
		local y = z:Cross(x)
		return VraiCFrame.new(p.X, p.Y, p.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
	end,
}, { __index = VraiCFrame })
Sim.CFrame = CFrame

local function signal()
	local s = { liste = {} }
	function s:Connect(f)
		table.insert(s.liste, f)
		return { Disconnect = function() local i = table.find(s.liste, f) if i then table.remove(s.liste, i) end end }
	end
	s.Once = s.Connect
	function s:tirer(...)
		for _, f in table.clone(s.liste) do f(...) end
	end
	return s
end
Sim.signal = signal

-- Une part = un solide convexe : liste de plans (normale, décalage), pour lancer des rayons.
local function solide(p)
	local cf, t = p.CFrame, p.Size / 2
	local x, y, z = cf.RightVector, cf.UpVector, -cf.LookVector
	local c = cf.Position
	local plans = {}
	local function plan(n, d) table.insert(plans, { n = n, d = n:Dot(c) + d }) end
	plan(x, t.X) plan(-x, t.X) plan(-y, t.Y)
	if p.ClassName == "WedgePart" then
		plan(z, t.Z) -- dos vertical (+Z) ; la pente descend vers -Z
		local n = (y * (t.Z * 2) - z * (t.Y * 2)).Unit
		plan(n, 0)
	else
		plan(y, t.Y) plan(z, t.Z) plan(-z, t.Z)
	end
	-- demi-largeurs de la boîte alignée sur les axes (pour ranger le solide dans la grille)
	local bx = math.abs(x.X) * t.X + math.abs(y.X) * t.Y + math.abs(z.X) * t.Z
	local bz = math.abs(x.Z) * t.X + math.abs(y.Z) * t.Y + math.abs(z.Z) * t.Z
	return { plans = plans, centre = c, rayon = t.Magnitude, part = p, bx = bx, bz = bz, vu = 0 }
end

function Sim.monde(solides)
	local M = { solides = {}, gravite = 196.2 }
	for _, p in solides do table.insert(M.solides, solide(p)) end
	-- Une grille vue du dessus : un rayon court ne regarde que les solides des cases qu'il traverse
	local CASE, grille, tampon = 24, nil, 0
	local function ranger()
		grille = {}
		for _, s in M.solides do
			for i = math.floor((s.centre.X - s.bx) / CASE), math.floor((s.centre.X + s.bx) / CASE) do
				local col = grille[i] or {}
				grille[i] = col
				for j = math.floor((s.centre.Z - s.bz) / CASE), math.floor((s.centre.Z + s.bz) / CASE) do
					local l = col[j] or {}
					col[j] = l
					table.insert(l, s)
				end
			end
		end
	end
	local function candidats(ox, oz, ex, ez)
		local i0, i1 = math.floor(math.min(ox, ex) / CASE), math.floor(math.max(ox, ex) / CASE)
		local j0, j1 = math.floor(math.min(oz, ez) / CASE), math.floor(math.max(oz, ez) / CASE)
		if #M.solides < 40 or (i1 - i0 + 1) * (j1 - j0 + 1) > 60 then return M.solides end
		if not grille then ranger() end
		if i0 == i1 and j0 == j1 then return grille[i0] and grille[i0][j0] or {} end
		tampon += 1
		local l = {}
		for i = i0, i1 do
			local col = grille[i]
			if col then for j = j0, j1 do
				local c = col[j]
				if c then for _, s in c do if s.vu ~= tampon then s.vu = tampon table.insert(l, s) end end end
			end end
		end
		return l
	end
	function M:rayon(o, d)
		local L = d.Magnitude
		if L < 1e-6 then return nil end
		local u = d / L
		local ox, oy, oz, ux, uy, uz = o.X, o.Y, o.Z, u.X, u.Y, u.Z
		local meilleur, normale, touche = L, nil, nil
		for _, s in candidats(ox, oz, ox + ux * L, oz + uz * L) do
			local c = s.centre
			local mx, my, mz = c.X - ox, c.Y - oy, c.Z - oz
			local b = mx * ux + my * uy + mz * uz
			if b > -s.rayon and b < meilleur + s.rayon and mx * mx + my * my + mz * mz - b * b <= s.rayon * s.rayon then
				local entre, sort, ne = -math.huge, meilleur, nil
				local ok = true
				for _, pl in s.plans do
					local n = pl.n
					local nd = n.X * ux + n.Y * uy + n.Z * uz
					local dist = pl.d - (n.X * ox + n.Y * oy + n.Z * oz)
					if math.abs(nd) < 1e-9 then
						if dist < 0 then ok = false break end
					elseif nd < 0 then
						local t = dist / nd
						if t > entre then entre, ne = t, n end
					else
						sort = math.min(sort, dist / nd)
					end
					if entre > sort then ok = false break end
				end
				if ok and ne and entre >= 0 and entre < meilleur then
					meilleur, normale, touche = entre, ne, s.part
				end
			end
		end
		if touche then
			return { Instance = touche, Position = o + u * meilleur, Normal = normale, Distance = meilleur, Material = roblox.Enum.Material.Plastic }
		end
		return nil
	end
	return M
end

-- Le personnage : position, vitesse, moteur LinearVelocity ; sol et murs.
function Sim.personnage(monde, depart)
	local P = { pos = depart, v = Vector3.new(0, 0, 0), sol = false, moteur = nil }
	local dirs = {}
	for k = 0, 7 do local a = k * math.pi / 4 table.insert(dirs, Vector3.new(math.cos(a), 0, math.sin(a))) end
	function P:pas(dt)
		local m = self.moteur
		local sous = math.max(1, math.ceil(self.v.Magnitude * dt / 0.5))
		local h = dt / sous
		for _ = 1, sous do
			local v = self.v
			local vecteur = m and m.Enabled and m.VelocityConstraintMode.Name == "Vector"
			if vecteur then
				v = m.VectorVelocity
			elseif m and m.Enabled then
				v = Vector3.new(m.PlaneVelocity.X, v.Y - monde.gravite * h, m.PlaneVelocity.Y)
			else
				v = Vector3.new(v.X, v.Y - monde.gravite * h, v.Z)
			end
			local pos = self.pos + v * h
			-- murs : on repousse si une paroi est à moins d'un stud
			for _, y in { -1.3, 0.8 } do
				for _, d in dirs do
					local r = monde:rayon(pos + Vector3.new(0, y, 0), d * 1)
					if r and math.abs(r.Normal.Y) < 0.7 then
						local manque = 1 - r.Distance
						pos += r.Normal * manque * math.max(0, -d:Dot(r.Normal))
						local vn = v:Dot(r.Normal)
						if vn < 0 then v -= r.Normal * vn end
					end
				end
			end
			local plafond = monde:rayon(pos, Vector3.new(0, 2.2, 0))
			if plafond and v.Y > 0 then v = Vector3.new(v.X, 0, v.Z) end
			-- sol : la hanche tient le personnage 3 studs au-dessus
			local haut = nil
			for _, o in { Vector3.zero or Vector3.new(0, 0, 0), dirs[1] * 0.7, dirs[3] * 0.7, dirs[5] * 0.7, dirs[7] * 0.7 } do
				local r = monde:rayon(pos + o, Vector3.new(0, -3.35, 0))
				if r and r.Normal.Y > 0.5 and (not haut or r.Position.Y > haut) then haut = r.Position.Y end
			end
			self.sol = false
			if haut and v.Y <= 0.5 then
				local cible = haut + 3
				if pos.Y <= cible + 0.3 then
					pos = Vector3.new(pos.X, cible, pos.Z)
					v = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
					self.sol = true
				end
			end
			self.pos, self.v = pos, v
		end
	end
	return P
end

-- Charge un module du place construit, avec un environnement Roblox simulé.
function Sim.chargeur(place, env)
	local cache = {} -- rangé par nom de module
	local function charger(m, extra)
		local cle = m.Name
		if cache[cle] ~= nil then return cache[cle] end
		local e = setmetatable({}, { __index = getfenv() })
		for k, v in env do e[k] = v end
		for k, v in extra or {} do e[k] = v end
		e.script = m
		e.require = function(x) return if type(x) == "table" and x.__module ~= nil then x.__module else charger(x) end
		local f = luau.load(luau.compile(m.Source), { debugName = m.Name, environment = e })
		local r = f()
		cache[cle] = if r == nil then true else r
		return cache[cle]
	end
	return charger, cache
end

-- L'environnement d'un script du serveur : faux services, étiquettes, et les types que Lune n'a pas.
function Sim.serveur(place)
	local ctx = { horloge = 1000, services = {} } -- services : faux services en plus (par nom)
	local ws = place:GetService("Workspace")
	local tags = {}
	ctx.collection = {
		AddTag = function(_, i, t) tags[t] = tags[t] or {} table.insert(tags[t], i) end,
		HasTag = function(_, i, t) return tags[t] ~= nil and table.find(tags[t], i) ~= nil end,
		GetTagged = function(_, t)
			local r = {}
			for _, i in tags[t] or {} do if i.Parent then table.insert(r, i) end end
			return r
		end,
	}
	ctx.tags = function(t) return ctx.collection:GetTagged(t) end
	local V0 = Vector3.new(0, 0, 0)
	local vecteurs = setmetatable({ zero = V0, one = Vector3.new(1, 1, 1), xAxis = Vector3.new(1, 0, 0), yAxis = Vector3.new(0, 1, 0), zAxis = Vector3.new(0, 0, 1) }, { __index = Vector3 })
	local vec2 = setmetatable({ zero = roblox.Vector2.new(0, 0), one = roblox.Vector2.new(1, 1) }, { __index = roblox.Vector2 })
	ctx.commun = {
		Vector3 = vecteurs, Vector2 = vec2, CFrame = CFrame, Instance = Instance, Enum = roblox.Enum, Color3 = roblox.Color3, UDim2 = roblox.UDim2, UDim = roblox.UDim,
		ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberRange = roblox.NumberRange, Rect = roblox.Rect, Font = roblox.Font, TweenInfo = { new = function() return {} end },
		PhysicalProperties = roblox.PhysicalProperties, warn = function() end,
		Random = { new = function(graine)
			local etat = math.floor(graine or 12345) % 2147483647 + 1
			local R = {}
			local function suivant() etat = (etat * 48271) % 2147483647 return etat / 2147483647 end
			function R:NextNumber(a, b) return (a or 0) + suivant() * ((b or 1) - (a or 0)) end
			function R:NextInteger(a, b) return math.min(b, a + math.floor(suivant() * (b - a + 1))) end
			function R:NextUnitVector()
				local z, a = suivant() * 2 - 1, suivant() * 2 * math.pi
				local r = math.sqrt(1 - z * z)
				return Vector3.new(r * math.cos(a), z, r * math.sin(a))
			end
			return R
		end },
		os = setmetatable({ clock = function() return ctx.horloge end }, { __index = os }),
	}
	pcall(roblox.implementMethod, "Model", "GetPivot", function(m) return if m.PrimaryPart then m.PrimaryPart.CFrame else CFrame.new() end)
	pcall(roblox.implementMethod, "Model", "PivotTo", function(m, cf)
		local base = if m.PrimaryPart then m.PrimaryPart.CFrame else CFrame.new()
		local delta = cf * base:Inverse()
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame = delta * d.CFrame end end
	end)
	local env = table.clone(ctx.commun)
	env.game = { GetService = function(_, n) return if n == "CollectionService" then ctx.collection else ctx.services[n] or place:GetService(n) end }
	env.workspace = ws
	ctx.charger, ctx.cache = Sim.chargeur(place, env)
	return ctx
end

function Sim.place(chemin)
	return roblox.deserializePlace(fs.readFile(chemin))
end

-- Fait comme si HookshotDecors.glb avait été importé dans Studio (des MeshParts de la bonne taille).
function Sim.decors(place, contexte)
	local modele = Instance.new("Model")
	modele.Name = "HookshotDecors"
	for nom, m in contexte.charger(place:GetService("ReplicatedStorage").Shared.Decors3D) do
		for zone, piece in m.pieces do
			local p = Instance.new("MeshPart")
			p.Name = `D_{nom}_{zone}`
			p.Size = piece.taille
			p.CFrame = CFrame.new(piece.centre + Vector3.new(m.x, 0, 0))
			p.Parent = modele
		end
	end
	modele.Parent = place:GetService("Workspace")
	contexte.charger(place:GetService("ServerScriptService").Serveur.Decors).charger()
end

return Sim
