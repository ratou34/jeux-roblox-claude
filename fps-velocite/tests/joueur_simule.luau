-- 🕹️ UN JOUEUR SIMULÉ : fait tourner le vrai Mouvement.client.luau avec la physique simplifiée de simulateur.luau.
--   local joueurNeuf = require("./joueur_simule")(place, ctx, monde)
local roblox = require("@lune/roblox")
local Sim = require("./simulateur")
local Vector3, Vector2, CFrame, Enum = roblox.Vector3, roblox.Vector2, Sim.CFrame, roblox.Enum
local V0 = Vector3.new(0, 0, 0)

return function(place, ctx, monde)
local ws = place:GetService("Workspace")
local collection, commun = ctx.collection, ctx.commun

-- Un joueur neuf pour chaque scénario
local function joueurNeuf(depart, regard, genre)
	local R = Sim.personnage(monde, depart)
	local actions, touches = {}, {}
	local presim, rendu = {}, {}
	local racine = { Name = "HumanoidRootPart", AssemblyMass = 12, enfants = {} }
	local function attache(nom) return { Name = nom, WorldPosition = V0, IsA = function(_, c) return c == "Attachment" end } end
	setmetatable(racine, {
		__index = function(_, k)
			if k == "Position" then return R.pos elseif k == "AssemblyLinearVelocity" then return R.v elseif k == "CFrame" then return CFrame.new(R.pos) end
			return ({ FindFirstChild = function(_, n) return n == "AttacheCorde" and { WorldPosition = R.pos, IsA = function() return true end } or nil end, GetChildren = function() return {} end, GetDescendants = function() return {} end, IsA = function(_, c) return c == "BasePart" end, ChildAdded = Sim.signal(), Parent = {} })[k]
		end,
		__newindex = function(_, k, v) if k == "AssemblyLinearVelocity" then assert(v.X == v.X and v.Y == v.Y and v.Z == v.Z, "vitesse NaN") R.v = v end end,
	})
	local hum = { Health = 100, MaxHealth = 100, StateChanged = Sim.signal(), Died = Sim.signal(), MoveDirection = V0 }
	setmetatable(hum, { __index = function(_, k)
		if k == "FloorMaterial" then return if R.sol then Enum.Material.Plastic else Enum.Material.Air end
		return function() end
	end })
	local perso = { WaitForChild = function(_, n) return if n == "Humanoid" then hum else racine end, GetDescendants = function() return {} end, DescendantAdded = Sim.signal(), FindFirstChild = function(_, n) return if n == "HumanoidRootPart" then racine else nil end }
	local avantCamera = {}
	local camera = { CFrame = CFrame.lookAt(depart, depart + regard), FieldOfView = 80, ViewportSize = Vector2.new(1280, 720) }
	local joueur = { Character = nil, CharacterAdded = Sim.signal(), PlayerScripts = {}, WaitForChild = function() return { WaitForChild = function() return { __module = { GetControls = function() return { GetMoveVector = function() return touches.mv or V0 end } end } } end } end, GetAttribute = function() return nil end, SetAttribute = function() end, UserId = 1 }
	local bus = setmetatable({}, { __index = function(t, k) local r = { FireServer = function() end, OnClientEvent = Sim.signal() } rawset(t, k, r) return r end })
	local services = {
		CollectionService = collection, Players = { LocalPlayer = joueur },
		ContextActionService = { BindActionAtPriority = function(_, n, f) actions[n] = f end, BindAction = function(_, n, f) actions[n] = f end, SetTitle = function() end },
		RunService = { PreSimulation = { Connect = function(_, f) table.insert(presim, f) end }, BindToRenderStep = function(_, _, prio, f) table.insert(if prio < Enum.RenderPriority.Camera.Value then avantCamera else rendu, f) end, Heartbeat = Sim.signal(), RenderStepped = Sim.signal() },
		UserInputService = { JumpRequest = Sim.signal(), TouchEnabled = false, KeyboardEnabled = true, WindowFocusReleased = Sim.signal(), InputChanged = Sim.signal() },
		TweenService = { Create = function() return { Play = function() end } end },
	}
	local e = table.clone(commun)
	e.game = { GetService = function(_, n) return services[n] or place:GetService(n) end }
	e.workspace = setmetatable({ CurrentCamera = camera, ChildAdded = Sim.signal(), Gravity = monde.gravite, Terrain = nil, Raycast = function(_, o, d) ctx.rayons = (ctx.rayons or 0) + 1 return monde:rayon(o, d) end, FindFirstChild = function(_, n) return ws:FindFirstChild(n) end }, {})
	e.RaycastParams = { new = function() return {} end }
	e.Instance = { new = function(c)
		if c == "LinearVelocity" then local m = { Enabled = false, PlaneVelocity = Vector2.new(0, 0), VectorVelocity = V0, VelocityConstraintMode = Enum.VelocityConstraintMode.Plane } R.moteur = m return m end
		return setmetatable({ Destroy = function() end }, {})
	end }
	e.task = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end, wait = function() end }
	local charger, cache = Sim.chargeur(place, e)
	local client = place:GetService("StarterPlayer").StarterPlayerScripts.Client
	local boucle = { volume = function() end, vitesse = function() end, arreter = function() end }
	local sons = {}
	cache.Sons = { jouer = function(n) table.insert(sons, n) end, boucle = function() return boucle end, etat = function() return "ok" end, volumeGroupe = function() end }
	cache.Reseau = bus
	cache.EffetsVisuels = { corde = function() return { mou = 0, detruire = function() end } end }
	cache.Entrees = { genre = function() return genre or "Clavier" end } -- (les touches affichées à l'écran)
	cache.Degager = { ecart = function() return V0 end } -- (la caméra près des murs : tests/degager.luau)
	cache.Vibrations = { choc = function() end }
	cache.Reglages = { valeurs = { sprintAuto = true, secousses = true, balancement = true, fov = 80, sensibilite = 1, sensibiliteTactile = 1, sensibiliteVisee = 1, viragesVifs = true } }
	local Etat = charger(client.Etat)
	Etat.menuOuvert = false
	charger(client.Mouvement)
	joueur.Character = perso
	joueur.CharacterAdded:tirer(perso)
	local J = { R = R, Etat = Etat, sons = sons, regard = regard, camera = camera, trace = {}, touches = touches, vmax = 0 }
	function J:appuyer(nom) actions[nom](nom, Enum.UserInputState.Begin, {}) end
	function J:relacher(nom) actions[nom](nom, Enum.UserInputState.End, {}) end
	function J:viser(p) self.cible = p end
	function J:avancer(duree, f)
		local fin = ctx.horloge + duree
		while ctx.horloge < fin do
			local dt = 1 / (tonumber(require("@lune/process").env.IMAGES or "") or 60) -- IMAGES=240 : à 240 images par seconde
			ctx.horloge += dt
			for _, g in avantCamera do g(dt) end
			if self.cible then self.regard = (self.cible - R.pos).Unit end
			camera.CFrame = CFrame.lookAt(R.pos + Vector3.new(0, 1.5, 0), R.pos + Vector3.new(0, 1.5, 0) + self.regard)
			if f then f(self) end
			for _, g in presim do g(dt) end
			R:pas(dt)
			for _, g in rendu do g(dt) end
			local m = self.trace[#self.trace]
			if not m or m.mode ~= Etat.mode then table.insert(self.trace, { mode = Etat.mode, t = ctx.horloge, v = Etat.vitesse }) end
			self.vmax = math.max(self.vmax, Etat.vitesse)
			assert(R.pos.X == R.pos.X, "position NaN")
		end
	end
	function J:modes() local r = {} for _, m in self.trace do table.insert(r, string.format("%s(%d)", m.mode, m.v)) end return table.concat(r, " > ") end
	return J
end

return joueurNeuf
end
