-- 🧪 UN FAUX ROBLOX, pour faire tourner ensemble les vrais scripts du serveur ET du joueur (sans Studio).
-- Les propriétés et leurs types sont vérifiés avec la vraie base de données de Roblox (celle de Lune) :
-- une faute de frappe dans un nom de propriété fait échouer le test.
-- Pas de vraie physique : les personnages restent où on les pose.
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
-- ECRAN=844x390 lune run … : jouer le test sur un écran de téléphone
local largeur, hauteur = string.match(require("@lune/process").env.ECRAN or "", "^(%d+)x(%d+)$")
local TACTILE = require("@lune/process").env.TACTILE == "1" -- TACTILE=1 : un téléphone, sans clavier ni souris
local ECRAN = roblox.Vector2.new(tonumber(largeur) or 1600, tonumber(hauteur) or 900)
local Sim = require("./simulateur")

local Faux = {}
local V3, CF = roblox.Vector3, Sim.CFrame
local V0 = V3.new(0, 0, 0)
-- Dans Lune, Enum.KeyCode.K donne un nouvel objet à chaque fois : on garde le premier (pour s'en servir comme clé de table)
local genres = {}
local ENUM = setmetatable({}, { __index = function(_, genre)
	if not genres[genre] then
		local items = {}
		local vrai = roblox.Enum[genre]
		genres[genre] = setmetatable({}, { __index = function(_, n)
			if n == "GetEnumItems" then return function() return vrai:GetEnumItems() end end
			if items[n] == nil then items[n] = vrai[n] end
			return items[n]
		end })
	end
	return genres[genre]
end })

function Faux.creer(chemin)
	local F = { horloge = 1000, erreurs = {}, avertis = {}, tweens = {}, fils = {} }

	----------------------------------------------------------------------------
	-- Les tâches (task.wait, spawn, delay…) sur une horloge simulée
	----------------------------------------------------------------------------
	local file = {}
	local function noter(err, fil)
		local texte = tostring(err)
		if not F.erreurs[texte] then
			F.erreurs[texte] = 0
			table.insert(F.erreurs, texte .. "\n" .. (if fil then debug.traceback(fil) else ""))
		end
		F.erreurs[texte] += 1
	end
	local function reprendre(fil, ...)
		local r = table.pack(coroutine.resume(fil, ...))
		if not r[1] then noter(r[2], fil) end
	end
	local numero = 0
	local function suivant() numero += 1 return numero end
	local function lancer(f, ...)
		local fil = if type(f) == "thread" then f else coroutine.create(f)
		reprendre(fil, ...)
		return fil
	end
	local task = {
		spawn = lancer,
		defer = function(f, ...) local a = table.pack(...) table.insert(file, { n = suivant(), a = F.horloge, f = function() lancer(f, table.unpack(a, 1, a.n)) end }) end,
		delay = function(d, f, ...) local a = table.pack(...) table.insert(file, { n = suivant(), a = F.horloge + (d or 0), f = function() lancer(f, table.unpack(a, 1, a.n)) end }) end,
		wait = function(d)
			local fil, debut = coroutine.running(), F.horloge
			table.insert(file, { n = suivant(), a = F.horloge + math.max(d or 0, 1 / 60), fil = fil, f = function() reprendre(fil, F.horloge - debut) end })
			return coroutine.yield()
		end,
		cancel = function() end,
	}
	local function signal()
		local s = { liste = {} }
		local function connecter(_, f, une)
			local c = { Connected = true }
			local e = { f = f, une = une, c = c }
			function c.Disconnect() c.Connected = false local i = table.find(s.liste, e) if i then table.remove(s.liste, i) end end
			table.insert(s.liste, e)
			return c
		end
		function s:Connect(f) assert(type(f) == "function", "Connect sans fonction") return connecter(s, f, false) end
		function s:Once(f) return connecter(s, f, true) end
		function s:Wait()
			local fil = coroutine.running()
			connecter(s, function(...) reprendre(fil, ...) end, true)
			return coroutine.yield()
		end
		function s:tirer(...)
			for _, e in table.clone(s.liste) do
				if e.une then e.c.Disconnect() end
				lancer(e.f, ...)
			end
		end
		return s
	end
	F.signal = signal

	----------------------------------------------------------------------------
	-- Les instances
	----------------------------------------------------------------------------
	local meta = {}
	local donnees = setmetatable({}, { __mode = "k" }) -- objet -> { classe, props, enfants, signaux, attributs }
	local modeles = {} -- une vraie instance Lune par classe, pour les valeurs par défaut et les types
	local ABSTRAITES = { Players = "Folder", RunService = "Folder", UserInputService = "Folder" }
	local function modele(classe)
		local m = modeles[classe]
		if m == nil then
			local ok, r = pcall(roblox.Instance.new, ABSTRAITES[classe] or classe)
			m = if ok then r else false
			modeles[classe] = m
		end
		return m
	end
	local essais = {} -- une autre instance par classe, où l'on essaie les affectations
	local function essai(classe)
		if essais[classe] == nil and modele(classe) then essais[classe] = modele(classe):Clone() end
		return essais[classe]
	end
	local REFERENCES = { SelectedObject = true, Parent = true, PrimaryPart = true, CurrentCamera = true, Part0 = true, Part1 = true, Attachment0 = true, Attachment1 = true, Adornee = true, Value = true, Character = true, CameraSubject = true, SoundGroup = true, SelectedObject = true, NextSelectionLeft = true, NextSelectionRight = true, WorldRoot = true, Root = true }
	local EVENEMENTS = { PromptProductPurchaseFinished = true, TeleportInitFailed = true }
	for _, n in { "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "AncestryChanged", "Changed", "AttributeChanged", "Destroying", "MouseEnter", "MouseLeave", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up", "Activated", "InputBegan", "InputChanged", "InputEnded", "Died", "StateChanged", "Touched", "Ended", "Loaded", "OnClientEvent", "OnServerEvent", "PlayerAdded", "PlayerRemoving", "PromptGamePassPurchaseFinished", "CharacterAdded", "CharacterRemoving", "Heartbeat", "RenderStepped", "Stepped", "PreSimulation", "PostSimulation", "PreRender", "JumpRequest", "WindowFocusReleased", "WindowFocused", "LastInputTypeChanged", "FocusLost", "HealthChanged", "Running" } do EVENEMENTS[n] = true end
	local M = {} -- méthodes
	local nouveau
	local function sig(o, nom)
		local d = donnees[o]
		local s = d.signaux[nom]
		if not s then s = signal() d.signaux[nom] = s end
		return s
	end
	F.signalDe = sig
	local function estUn(o, classe)
		local d = donnees[o]
		if d.classe == classe or classe == "Instance" then return true end
		local m = modele(d.classe)
		return m and m:IsA(classe) or false
	end
	local proprio = {} -- propriétés calculées
	function proprio.Position(o) return if estUn(o, "BasePart") then o.CFrame.Position elseif estUn(o, "Attachment") then (donnees[o].props.CFrame or CF.identity).Position else nil end
	function proprio.WorldCFrame(o)
		local p = donnees[o].parent
		local base = if p and estUn(p, "BasePart") then p.CFrame else CF.identity
		return base * (donnees[o].props.CFrame or CF.identity)
	end
	function proprio.WorldPosition(o) return proprio.WorldCFrame(o).Position end
	function proprio.AbsolutePosition() return roblox.Vector2.new(0, 0) end
	function proprio.AbsoluteSize() return roblox.Vector2.new(400, 100) end
	function proprio.AssemblyMass() return 12 end
	function proprio.TextBounds() return roblox.Vector2.new(50, 20) end
	function proprio.TimeLength() return 72.596 end
	function proprio.IsLoaded() return not F.imagesLentes end -- F.imagesLentes : les images n'arrivent jamais
	-- F.solTard : comme dans le vrai Roblox, un bot qu'on vient de libérer met ce temps-là (secondes) à dire qu'il touche le sol
	function proprio.FloorMaterial(o)
		local m = o.Parent
		local r = F.solTard and m and m:GetAttribute("Bot") and m.PrimaryPart
		if r then
			if r.Anchored then donnees[o].fige = F.horloge elseif donnees[o].fige and F.horloge - donnees[o].fige < F.solTard then return roblox.Enum.Material.Air end
		end
		return donnees[o].sol or roblox.Enum.Material.Plastic
	end
	function proprio.ViewportSize() return F.taille or ECRAN end

	meta.__index = function(o, k)
		local d = donnees[o]
		if k == "Parent" then return d.parent elseif k == "ClassName" then return d.classe elseif k == "Name" then return d.nom end
		if M[k] then return M[k] end
		if EVENEMENTS[k] then return sig(o, k) end
		if d.extra and d.extra[k] ~= nil then return d.extra[k] end
		if proprio[k] then local v = proprio[k](o) if v ~= nil then return v end end
		local v = d.props[k]
		if v ~= nil then return v end
		if REFERENCES[k] and modele(d.classe) then
			local ok = pcall(function() return modele(d.classe)[k] end)
			if ok then
				if k == "Value" then return modele(d.classe)[k] end
				return nil
			end
		end
		local m = modele(d.classe)
		if m then
			local ok, val = pcall(function() return m[k] end)
			if ok and val ~= nil then
				if k == "CFrame" and val then return CF.identity end
				return val
			end
			if k == "CFrame" or k == "WorldCFrame" then return CF.identity end
			if k == "Size" and m:IsA("BasePart") then return V3.new(4, 1.2, 2) end
		end
		for _, e in d.enfants do if donnees[e].nom == k then return e end end
		local ANNEXES = { AssemblyLinearVelocity = V0, AssemblyAngularVelocity = V0, Reflectance = 0, LocalTransparencyModifier = 0, UserId = 1, DisplayName = d.nom, Character = false, CameraType = roblox.Enum.CameraType.Custom, MoveDirection = V0, AbsoluteRotation = 0, IsPlaying = false, TimePosition = 0, Length = 1, SelectedObject = false }
		if ANNEXES[k] ~= nil then return ANNEXES[k] or nil end
		if k == "PlayerModule" or REFERENCES[k] then return nil end
		error(`« {k} » n'existe pas dans {d.classe} ({o:GetFullName()})`, 2)
	end
	local verifies = {}
	local LIBRES = { SelectedObject = true, ProcessReceipt = true, AssemblyLinearVelocity = true, AssemblyAngularVelocity = true, LocalTransparencyModifier = true, Character = true, WorldPosition = true, WorldCFrame = true, OnServerInvoke = true, OnClientInvoke = true, RespawnTime = true, SelectedObject = true, UserId = true, DisplayName = true, Shape = true, TimePosition = true, SourceAssetId = true, MouseIconEnabled = true, MouseDeltaSensitivity = true, MouseBehavior = true, TextureID = true, FocusBehavior = true, WalkSpeed = true }
	meta.__newindex = function(o, k, v)
		local d = donnees[o]
		if F.compteurs and k ~= "Parent" then F.compteurs.ecrits += 1 local c = d.classe .. "." .. k F.compteurs[c] = (F.compteurs[c] or 0) + 1 end
		assert(not d.detruit or k == "Parent" and v == nil or d.classe ~= "RemoteEvent", "objet détruit")
		if k == "Parent" then
			if d.detruit then if v ~= nil then error(`{d.nom} est détruit : Parent verrouillé`, 2) end return end
			if v == d.parent then return end
			assert(v == nil or donnees[v], "Parent : ce n'est pas une instance")
			if d.parent then
				local e = donnees[d.parent].enfants
				table.remove(e, table.find(e, o))
				if donnees[d.parent].signaux.ChildRemoved then donnees[d.parent].signaux.ChildRemoved:tirer(o) end
			end
			d.parent = v
			if v then
				table.insert(donnees[v].enfants, o)
				if donnees[v].signaux.ChildAdded then donnees[v].signaux.ChildAdded:tirer(o) end
				local a = v
				while a do
					if donnees[a].signaux.DescendantAdded then donnees[a].signaux.DescendantAdded:tirer(o) for _, x in o:GetDescendants() do donnees[a].signaux.DescendantAdded:tirer(x) end end
					a = donnees[a].parent
				end
			end
			if d.signaux.AncestryChanged then d.signaux.AncestryChanged:tirer(o, v) end
			return
		elseif k == "Name" then d.nom = v return end
		if v ~= v then error(`{d.classe}.{k} = NaN`, 2) end
		if typeof(v) == "Vector3" and v.X ~= v.X or typeof(v) == "CFrame" and v.Position.X ~= v.Position.X then error(`{d.classe}.{k} contient NaN`, 2) end
		local m = modele(d.classe)
		local cle = d.classe .. "." .. k
		if m and not LIBRES[k] and not REFERENCES[k] and not (d.extra and d.extra[k] ~= nil) and (verifies[cle] or 0) < 40 then
			verifies[cle] = (verifies[cle] or 0) + 1
			local ok, err = pcall(function() essai(d.classe)[k] = v end)
			if not ok and not (string.find(tostring(err), "read%-only") or k == "Position" or k == "FaceCamera") then
				error(`{d.classe}.{k} = {typeof(v)} : {err}`, 2)
			end
		end
		if v == nil and not REFERENCES[k] and not LIBRES[k] then error(`{d.classe}.{k} = nil`, 2) end
		if k == "CFrame" and d.nom == "HumanoidRootPart" and d.parent and d.parent.PrimaryPart == o then d.parent:PivotTo(v)
		elseif k == "Position" and estUn(o, "BasePart") then d.props.CFrame = CF.new(v) * (o.CFrame - o.CFrame.Position)
		elseif k == "Position" and estUn(o, "Attachment") then d.props.CFrame = CF.new(v)
		elseif k == "WorldPosition" then d.props.CFrame = (function() local p = d.parent return if p and estUn(p, "BasePart") then p.CFrame:Inverse() * CF.new(v) else CF.new(v) end)()
		else d.props[k] = v end
		if k == "Health" and d.classe == "Humanoid" then
			if d.signaux.HealthChanged then d.signaux.HealthChanged:tirer(v) end
			if v <= 0 and not d.mort then d.mort = true sig(o, "Died"):tirer() end
		end
		local s = d.signaux["prop:" .. k]
		if s then s:tirer() end
	end
	meta.__tostring = function(o) return donnees[o].nom end
	meta.__type = "Instance"

	nouveau = function(classe, parent, nom)
		local o = setmetatable({}, meta)
		donnees[o] = { classe = classe, nom = nom or classe, props = {}, enfants = {}, signaux = {}, attributs = {}, parent = nil }
		if parent then o.Parent = parent end
		return o
	end
	F.nouveau, F.donnees = nouveau, donnees

	function M.GetFullName(o) local d = donnees[o] return (if d.parent then d.parent:GetFullName() .. "." else "") .. d.nom end
	function M.SetTeleportData(o, v) donnees[o].donnees = v end
	function M.IsA(o, c) return estUn(o, c) end
	function M.GetChildren(o) return table.clone(donnees[o].enfants) end
	function M.GetDescendants(o)
		if F.surParcours then F.surParcours(o) end
		local r = {}
		local function va(x) for _, e in donnees[x].enfants do table.insert(r, e) va(e) end end
		va(o)
		return r
	end
	function M.FindFirstChild(o, n, rec)
		for _, e in donnees[o].enfants do if donnees[e].nom == n then return e end end
		if rec then for _, e in o:GetDescendants() do if donnees[e].nom == n then return e end end end
		return nil
	end
	function M.WaitForChild(o, n, delai)
		local fin = F.horloge + (delai or 20)
		while true do
			local e = o:FindFirstChild(n)
			if e then return e end
			if F.horloge > fin then if delai then return nil end error(`WaitForChild : {o:GetFullName()}.{n} n'arrive jamais`, 2) end
			task.wait(0.1)
		end
	end
	function M.FindFirstChildOfClass(o, c) for _, e in donnees[o].enfants do if donnees[e].classe == c then return e end end return nil end
	function M.FindFirstChildWhichIsA(o, c, rec) for _, e in (if rec then o:GetDescendants() else donnees[o].enfants) do if estUn(e, c) then return e end end return nil end
	function M.FindFirstAncestor(o, n) local p = donnees[o].parent while p do if donnees[p].nom == n then return p end p = donnees[p].parent end return nil end
	function M.FindFirstAncestorOfClass(o, c) local p = donnees[o].parent while p do if donnees[p].classe == c then return p end p = donnees[p].parent end return nil end
	function M.FindFirstAncestorWhichIsA(o, c) local p = donnees[o].parent while p do if estUn(p, c) then return p end p = donnees[p].parent end return nil end
	function M.IsDescendantOf(o, a) local p = donnees[o].parent while p do if p == a then return true end p = donnees[p].parent end return false end
	function M.Destroy(o)
		local d = donnees[o]
		if d.detruit then return end
		if d.signaux.Destroying then d.signaux.Destroying:tirer() end
		for _, e in table.clone(d.enfants) do e:Destroy() end
		o.Parent = nil
		d.detruit = true
		F.retirerTags(o)
		for _, s in d.signaux do table.clear(s.liste) end
	end
	function M.ClearAllChildren(o) for _, e in o:GetChildren() do e:Destroy() end end
	function M.Clone(o)
		local d = donnees[o]
		local c = nouveau(d.classe, nil, d.nom)
		local e = donnees[c]
		e.props, e.attributs, e.extra = table.clone(d.props), table.clone(d.attributs), d.extra
		local corr = { [o] = c }
		for _, x in d.enfants do x:Clone().Parent = c end
		if d.props.PrimaryPart then e.props.PrimaryPart = c:FindFirstChild(donnees[d.props.PrimaryPart].nom) end
		return c, corr
	end
	function M.SetAttribute(o, n, v)
		assert(string.match(n, "^[%w_]+$"), `nom d'attribut interdit : {n}`)
		assert(v == nil or type(v) ~= "table", `attribut {n} : une table n'est pas permise`)
		local d = donnees[o]
		if d.attributs[n] == v then return end
		d.attributs[n] = v
		if d.signaux["att:" .. n] then d.signaux["att:" .. n]:tirer() end
		if d.signaux.AttributeChanged then d.signaux.AttributeChanged:tirer(n) end
	end
	function M.GetAttribute(o, n) return donnees[o].attributs[n] end
	function M.GetAttributes(o) return table.clone(donnees[o].attributs) end
	function M.GetAttributeChangedSignal(o, n) return sig(o, "att:" .. n) end
	function M.GetPropertyChangedSignal(o, n) return sig(o, "prop:" .. n) end
	function M.GetPivot(o)
		if estUn(o, "BasePart") then return o.CFrame end
		if o.PrimaryPart then return o.PrimaryPart.CFrame end
		return donnees[o].props.WorldPivot or CF.identity
	end
	function M.PivotTo(o, cf)
		if estUn(o, "BasePart") then o.CFrame = cf return end
		local delta = cf * o:GetPivot():Inverse()
		donnees[o].props.WorldPivot = cf
		for _, p in o:GetDescendants() do if estUn(p, "BasePart") then donnees[p].props.CFrame = delta * p.CFrame end end
	end
	function M.GetBoundingBox(o) return o:GetPivot(), V3.new(4, 5, 4) end
	function M.GetExtentsSize() return V3.new(4, 5, 4) end
	local function vide() end
	for _, n in { "Emit", "Clear", "Play", "Stop", "Pause", "Resume", "ChangeState", "SetStateEnabled", "AdjustSpeed", "AdjustWeight", "ApplyImpulse", "BreakJoints", "UnequipTools", "SetNetworkOwner", "SetCoreGuiEnabled", "SetCore", "Kick", "CaptureFocus", "SetNetworkOwnershipAuto" } do M[n] = vide end
	function M.Move(h, d) donnees[h].dir = d donnees[h].but = nil end
	function M.MoveTo(h, p) donnees[h].but = p end
	function M.TakeDamage(h, n) if not donnees[h].parent:FindFirstChildOfClass("ForceField") then h.Health = math.max(0, h.Health - n) end end
	function M.LoadAnimation() return { Play = vide, Stop = vide, AdjustSpeed = vide, AdjustWeight = vide, IsPlaying = false, Looped = false, Priority = nil } end
	function M.GetState() return roblox.Enum.HumanoidStateType.Running end
	function M.EquipTool(h, outil) outil.Parent = donnees[h].parent end
	function M.GetPlayingAnimationTracks() return {} end
	function M.WorldToViewportPoint(_, p) return V3.new(800 + p.X, 450 - p.Y, 10), true end
	M.WorldToScreenPoint = M.WorldToViewportPoint
	function M.ViewportPointToRay(c) return { Origin = c.CFrame.Position, Direction = c.CFrame.LookVector } end
	function M.GetMass() return 12 end

	-- RemoteEvent / RemoteFunction (un seul joueur)
	-- Roblox copie ce qu'on envoie, et perd sans rien dire ce qu'il ne sait pas copier : ici, on le signale.
	-- `sauvegarde` : pour un DataStore, qui ne garde que du texte, des nombres et des oui/non.
	local function copier(v, ou, sauvegarde, vus)
		local t = if v ~= nil and donnees[v] then "Instance" else typeof(v)
		if t == "table" then
			vus = vus or {}
			if vus[v] then error(`{ou} : une table qui se contient elle-même`, 0) end
			vus[v] = true
			if getmetatable(v) then error(`{ou} : une table avec une métatable`, 0) end
			local r, textes, nombres = {}, 0, 0
			for cle, x in v do
				if type(cle) == "string" then textes += 1
				elseif type(cle) == "number" then nombres += 1
				else error(`{ou} : clé de type {typeof(cle)}`, 0) end
				r[cle] = copier(x, `{ou}.{tostring(cle)}`, sauvegarde, vus)
			end
			if textes > 0 and nombres > 0 then error(`{ou} : clés en texte et en nombres mélangées`, 0) end
			if nombres > 0 and nombres ~= #v then error(`{ou} : liste à trous`, 0) end
			vus[v] = nil
			return r
		elseif t == "function" or t == "thread" then error(`{ou} : {t}`, 0)
		elseif sauvegarde then
			if t ~= "string" and t ~= "number" and t ~= "boolean" and t ~= "nil" then error(`{ou} : {t} ne se sauvegarde pas`, 0) end
			if t == "number" and (v ~= v or math.abs(v) == math.huge) then error(`{ou} : {v} ne se sauvegarde pas`, 0) end
			if t == "string" and not utf8.len(v) then error(`{ou} : texte illisible`, 0) end
		end
		return v
	end
	F.copier = copier
	local function envoi(nom, ...)
		local a = table.pack(...)
		for i = 1, a.n do
			local ok, x = pcall(copier, a[i], `{nom}[{i}]`)
			if ok then a[i] = x else table.insert(F.erreurs, "envoi impossible : " .. x) end
		end
		return a
	end
	-- F.latence : secondes que met un message pour arriver (nil : tout de suite)
	-- F.gigue : retard en plus, au hasard (connexion irrégulière) ; les messages gardent toujours leur ordre
	local arrivees, graine = {}, 7
	-- INTERNET=200,150 : n'importe quel test, avec 200 ms de ping et jusqu'à 150 ms de retard au hasard en plus
	local internet = require("@lune/process").env.INTERNET
	if internet then
		local ping, gigue = string.match(internet, "^(%d+),(%d+)$")
		F.latence, F.gigue = tonumber(ping) / 2000, tonumber(gigue) / 1000
	end
	local function enChemin(sens, f)
		if not F.latence then task.defer(f) return end
		graine = (graine * 16807) % 2147483647
		local quand = math.max(arrivees[sens] or 0, F.horloge + F.latence + (F.gigue or 0) * graine / 2147483647)
		arrivees[sens] = quand
		task.delay(quand - F.horloge, f)
	end
	function M.FireServer(r, ...) local a = envoi(r.Name, ...) enChemin("serveur", function() F.messages = (F.messages or 0) + 1 sig(r, "OnServerEvent"):tirer(F.joueur, table.unpack(a, 1, a.n)) end) end
	function M.FireClient(r, j, ...) assert(donnees[j].classe == "Player") if j ~= F.joueur then local l = F.recus or {} F.recus = l table.insert(l, { j, r.Name, table.unpack(envoi(r.Name, ...)) }) return end local a = envoi(r.Name, ...) enChemin("client", function() sig(r, "OnClientEvent"):tirer(table.unpack(a, 1, a.n)) end) end
	function M.FireAllClients(r, ...) local a = envoi(r.Name, ...) task.defer(function() sig(r, "OnClientEvent"):tirer(table.unpack(a, 1, a.n)) end) end
	-- (un test qui se mettrait lui-même en pause s'arrêterait là, sans erreur : il passe par F.demander)
	local filDuTest = coroutine.running()
	function F.demander(r, ...)
		local a, rep = table.pack(...), nil
		task.spawn(function() rep = table.pack(r:InvokeServer(table.unpack(a, 1, a.n))) end)
		F.avancer(0.2 + if F.latence then F.latence * 2 + (F.gigue or 0) else 0)
		assert(rep, `{r.Name} : pas de réponse`)
		return table.unpack(rep, 1, rep.n)
	end
	function M.InvokeServer(r, ...) if coroutine.running() == filDuTest then error("dans un test : F.demander(remote, …), pas InvokeServer", 2) end local a = envoi(r.Name, ...) task.wait(if F.latence then F.latence * 2 + (F.gigue or 0) else 0.05) return table.unpack(envoi(r.Name .. " (réponse)", donnees[r].props.OnServerInvoke(F.joueur, table.unpack(a, 1, a.n)))) end

	----------------------------------------------------------------------------
	-- Le jeu, chargé depuis le vrai fichier
	----------------------------------------------------------------------------
	local place = Sim.place(chemin)
	local jeu = nouveau("DataModel", nil, "Game")
	local services = {}
	local function convertir(vrai, parent)
		local o = nouveau(vrai.ClassName, nil, vrai.Name)
		if vrai:IsA("LuaSourceContainer") then donnees[o].source = vrai.Source end
		for n, v in vrai:GetAttributes() do donnees[o].attributs[n] = v end
		if vrai:IsA("SoundGroup") then donnees[o].props.Volume = vrai.Volume end
		for _, e in vrai:GetChildren() do convertir(e, o) end
		if parent then o.Parent = parent end
		return o
	end
	local function service(nom)
		if services[nom] then return services[nom] end
		local s = nouveau(nom, nil, nom)
		donnees[s].extra = {}
		services[nom] = s
		s.Parent = jeu
		return s
	end
	F.service = service
	for _, nom in { "Workspace", "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "SoundService", "Lighting", "Players", "StarterGui", "ReplicatedFirst" } do
		local s = service(nom)
		for _, e in place:GetService(nom):GetChildren() do convertir(e, s) end
	end
	donnees[services.SoundService].attributs.IdAudio = 1

	-- étiquettes
	local tags, sTags = {}, {}
	local function sTag(genre, t) local c = genre .. t sTags[c] = sTags[c] or signal() return sTags[c] end
	donnees[service("CollectionService")].extra = {
		AddTag = function(_, i, t) tags[t] = tags[t] or {} if not table.find(tags[t], i) then table.insert(tags[t], i) sTag("+", t):tirer(i) end end,
		RemoveTag = function(_, i, t) local k = tags[t] and table.find(tags[t], i) if k then table.remove(tags[t], k) sTag("-", t):tirer(i) end end,
		HasTag = function(_, i, t) return tags[t] ~= nil and table.find(tags[t], i) ~= nil end,
		GetTags = function(_, i) local r = {} for t, l in tags do if table.find(l, i) then table.insert(r, t) end end return r end,
		GetTagged = function(_, t) local r = {} for _, i in tags[t] or {} do if i:IsDescendantOf(services.Workspace) then table.insert(r, i) end end return r end,
		GetInstanceAddedSignal = function(_, t) return sTag("+", t) end,
		GetInstanceRemovedSignal = function(_, t) return sTag("-", t) end,
	}
	function F.retirerTags(o) for t, l in tags do local k = table.find(l, o) if k then table.remove(l, k) sTag("-", t):tirer(o) end end end

	-- monde : on lance les rayons dans la carte
	-- un « monde » par lieu : la carte, chaque arène de duel, le centre d'entraînement
	local mondes = {}
	local function mondeDe(lieu)
		local m, n = mondes[lieu], #donnees[lieu].enfants
		if not m or m.n ~= n then
			local l, a, b = {}, V3.new(1e6, 1e6, 1e6), V3.new(-1e6, -1e6, -1e6)
			for _, p in lieu:GetDescendants() do
				if estUn(p, "BasePart") and p.CanCollide and p.CanQuery then
					table.insert(l, p)
					local c, r = p.Position, p.Size.Magnitude / 2
					a, b = V3.new(math.min(a.X, c.X - r), 0, math.min(a.Z, c.Z - r)), V3.new(math.max(b.X, c.X + r), 0, math.max(b.Z, c.Z + r))
				end
			end
			m = { n = n, monde = Sim.monde(l), a = a, b = b }
			mondes[lieu] = m
		end
		return m
	end
	local ws = services.Workspace
	local camera = nouveau("Camera", ws, "Camera")
	donnees[ws].props.CurrentCamera = camera
	donnees[ws].props.Gravity = 196.2
	if not ws:FindFirstChild("Terrain") then nouveau("Folder", ws, "Terrain") end
	donnees[ws].extra = {
		Terrain = ws:FindFirstChild("Terrain"),
		Raycast = function(_, o, d, params)
			assert(typeof(o) == "Vector3" and typeof(d) == "Vector3", "Raycast : mauvais arguments")
			local lieux = {}
			for _, x in donnees[ws].enfants do
				local nom = donnees[x].nom
				if nom == "Arene" or nom == "Entrainement" then table.insert(lieux, x)
				elseif nom == "Duels" then for _, y in donnees[x].enfants do table.insert(lieux, y) end end
			end
			F.rayons = (F.rayons or 0) + 1
			local touche
			local e = o + d
			for _, lieu in lieux do
				local m = mondeDe(lieu)
				if math.max(o.X, e.X) >= m.a.X and math.min(o.X, e.X) <= m.b.X and math.max(o.Z, e.Z) >= m.a.Z and math.min(o.Z, e.Z) <= m.b.Z then
					local r = m.monde:rayon(o, d)
					if r and (not touche or r.Distance < touche.Distance) then touche = r end
				end
			end
			-- les corps : des boîtes, sauf ceux que le filtre exclut
			local filtre = params and params.FilterDescendantsInstances or {}
			local inclure = params and params.FilterType and tostring(params.FilterType):find("Include") ~= nil or false
			local u = d.Unit
			local personne = inclure -- (seulement la carte dans le filtre : inutile de regarder les corps)
			if inclure then for _, f in filtre do if f == ws or donnees[f].classe == "Model" then personne = false end end end
			for _, m in if personne then {} else donnees[ws].enfants do
				local c = m.PrimaryPart and donnees[m].classe == "Model" and m:FindFirstChildOfClass("Humanoid") and m
				if c then
					local dedans = false
					for _, f in filtre do if f == m or f == ws then dedans = true end end
					local vers = c.PrimaryPart.Position - o
					local t = vers:Dot(u)
					if dedans == inclure and t > -4 and (vers - u * t).Magnitude < 4 then
						local corps = {}
						for _, p in m:GetChildren() do if estUn(p, "BasePart") and p.CanQuery then table.insert(corps, p) end end
						local r = Sim.monde(corps):rayon(o, d)
						if r and (not touche or r.Distance < touche.Distance) then touche = r end
					end
				end
			end
			return touche
		end,
		BulkMoveTo = function(_, p, c) assert(#p == #c) for i, x in p do x.CFrame = c[i] end end,
		GetServerTimeNow = function() return F.horloge end,
		GetPartBoundsInRadius = function() return {} end,
		GetPartBoundsInBox = function() return {} end,
		Blockcast = function() return nil end,
		Spherecast = function() return nil end,
	}

	-- joueurs
	local joueurs = service("Players")
	local function joueurFactice(nom, numero)
	local J = nouveau("Player", nil, nom)
	donnees[J].extra = {
		UserId = numero, DisplayName = nom,
		IsFriendsWithAsync = function(_, id) for _, autre in joueurs:GetPlayers() do if autre.UserId == id then return (F.amis[autre.Name] == true and J == F.joueur) or (F.amis[nom] == true and autre == F.joueur) end end return false end,
		GetJoinData = function() return (F.entrees or {})[nom] or {} end, -- F.entrees[nom] : ce que la téléportation a transmis
		HasAppearanceLoaded = function() return true end,
		LoadCharacterAsync = function(j)
			local vieux = donnees[j].props.Character
			if vieux then vieux:Destroy() end
			local m = nouveau("Model", nil, nom)
			local function bout(n, taille, p) local x = nouveau("Part", m, n) x.Size = taille x.CFrame = CF.new(p) return x end
			local r = bout("HumanoidRootPart", V3.new(2, 2, 1), V0)
			r.Transparency = 1
			for n, d in { Head = { V3.new(1.2, 1.2, 1.2), V3.new(0, 1.6, 0) }, UpperTorso = { V3.new(2, 1.6, 1), V0 }, RightHand = { V3.new(1, 1, 1), V3.new(1.5, -1, 0) }, LeftHand = { V3.new(1, 1, 1), V3.new(-1.5, -1, 0) }, LeftFoot = { V3.new(1, 0.4, 1), V3.new(-0.5, -2.8, 0) } } do bout(n, d[1], d[2]) end
			local h = nouveau("Humanoid", m, "Humanoid")
			nouveau("Animator", h, "Animator")
			h.MaxHealth = 100 h.Health = 100
			for _, x in m:GetChildren() do if estUn(x, "BasePart") then x.LocalTransparencyModifier = 1 end end -- première personne
			m.PrimaryPart = r
			m.Parent = ws
			donnees[j].props.Character = m
			sig(j, "CharacterAdded"):tirer(m)
		end,
		GetMouse = function() return {} end,
	}
	return J
	end
	local J = joueurFactice("Testeur", 1)
	F.joueur = J
	-- un autre joueur, vu du serveur seulement : F.dire(j, remote, …) parle à sa place, F.recus garde ce qu'on lui envoie
	function F.ajouterJoueur(nom)
		local j = joueurFactice(nom, #joueurs:GetPlayers() + 1)
		j.Parent = joueurs
		sig(joueurs, "PlayerAdded"):tirer(j)
		return j
	end
	function F.dire(j, remote, ...)
		sig(remote, "OnServerEvent"):tirer(j, ...)
	end
	function F.retirerJoueur(j)
		sig(joueurs, "PlayerRemoving"):tirer(j)
		if donnees[j].props.Character then donnees[j].props.Character:Destroy() end
		j.Parent = nil
	end
	donnees[joueurs].extra = {
		LocalPlayer = J,
		GetPlayers = function() local r = {} for _, e in donnees[joueurs].enfants do if donnees[e].classe == "Player" then table.insert(r, e) end end return r end,
		GetPlayerByUserId = function(_, id) for _, e in joueurs:GetPlayers() do if e.UserId == id then return e end end return nil end,
		GetNameFromUserIdAsync = function(_, id) return "Joueur" .. id end,
		GetPlayerFromCharacter = function(_, m) if m ~= nil then for _, e in donnees[joueurs].enfants do if donnees[e].classe == "Player" and donnees[e].props.Character == m then return e end end end return nil end,
		-- F.corpsBot : pareil pour les bots
		-- F.avatar : une fonction qui fabrique le corps d'un vrai joueur ; sans elle (et pour les bots), Roblox ne donne aucun avatar
		CreateHumanoidModelFromDescription = function(_, desc) if F.avatar and type(desc) == "table" and rawget(desc, "joueur") then return F.avatar() end if F.corpsBot and not (type(desc) == "table" and rawget(desc, "joueur")) then return F.corpsBot() end error("hors ligne") end,
		GetHumanoidDescriptionFromUserId = function() if F.avatar then return { joueur = true } end error("hors ligne") end,
		RespawnTime = 5, MaxPlayers = 12,
	}

	-- souris, clavier, images par seconde
	local uis = service("UserInputService")
	donnees[uis].extra = {
		TouchEnabled = TACTILE, KeyboardEnabled = not TACTILE, MouseEnabled = not TACTILE, GamepadEnabled = false, MouseIconEnabled = true, MouseDeltaSensitivity = 1, MouseBehavior = roblox.Enum.MouseBehavior.Default,
		IsMouseButtonPressed = function() return F.souris == true end,
		GetMouseDelta = function() return roblox.Vector2.new(0, 0) end, GetLastInputType = function() return ENUM.UserInputType.Keyboard end, GetConnectedGamepads = function() return {} end,
		IsKeyDown = function() return false end,
		GetStringForKeyCode = function(_, c) return if #c.Name == 1 then ({ Q = "A", A = "Q", W = "Z", Z = "W", M = "," })[c.Name] or c.Name elseif c.Name == "Semicolon" then "M" else "" end,
		GetMouseLocation = function() return roblox.Vector2.new(800, 450) end,
	}
	local rendus = {}
	donnees[service("RunService")].extra = {
		BindToRenderStep = function(_, n, p, f) table.insert(rendus, { n = n, p = p, f = f }) table.sort(rendus, function(a, b) return a.p < b.p end) end,
		UnbindFromRenderStep = function() end,
		IsStudio = function() return F.studio ~= false end, IsClient = function() return true end, IsServer = function() return true end, IsRunning = function() return true end,
	}
	local actions = {}
	donnees[service("ContextActionService")].extra = {
		BindActionAtPriority = function(_, n, f) actions[n] = f end, BindAction = function(_, n, f) actions[n] = f end, UnbindAction = function(_, n) actions[n] = nil end,
		SetTitle = vide, SetPosition = vide, SetImage = vide, GetButton = function() return nil end,
	}
	donnees[service("TweenService")].extra = {
		Create = function(_, o, info, but)
			assert(donnees[o], "Tween : ce n'est pas une instance")
			for k in but do local _ = o[k] end
			return { Play = function()
				-- comme dans Roblox : une nouvelle animation remplace l'ancienne sur les mêmes propriétés
				for _, t in F.tweens do if t.o == o then for k in but do t.but[k] = nil end end end
				table.insert(F.tweens, { o = o, but = table.clone(but), fin = F.horloge + info.duree }) end, Cancel = vide, Completed = signal() }
		end,
		GetValue = function(_, a) return a end,
	}
	donnees[service("GuiService")].extra = { GetGuiInset = function() return roblox.Vector2.new(0, 36), roblox.Vector2.new(0, 0) end }
	donnees[service("Debris")].extra = { AddItem = function(_, o, d) task.delay(d or 10, function() o:Destroy() end) end }
	donnees[service("ContentProvider")].extra = { PreloadAsync = function(_, l, f)
		F.precharges = F.precharges or {} -- ce qui a été préparé à l'avance ; F.delaiChargement : secondes par demande
		if F.delaiChargement and l[1] and donnees[l[1]].classe ~= "Sound" then task.wait(F.delaiChargement) end
		for _, x in l do F.precharges[x] = true end
		for _, x in l do if f then local id = if type(x) == "string" then x else x.SoundId f(id, if F.refuserAudio and F.refuserAudio(id) then roblox.Enum.AssetFetchStatus.Failure else roblox.Enum.AssetFetchStatus.Success) end end end, GetAssetFetchStatus = function() return roblox.Enum.AssetFetchStatus.Success end }
	donnees[service("DataStoreService")].extra = { GetOrderedDataStore = function(_, nom) if F.magasin == nil then error("jeu pas publié") end if string.find(nom, "HookshotRecords", 1, true) then -- F.records[nom] : les records du monde
			F.records = F.records or {} local t = F.records[nom] or {} F.records[nom] = t
			return { UpdateAsync = function(_, k, f) local v = f(t[k]) if v ~= nil then assert(v == math.floor(v)) t[k] = v end return v end,
				GetSortedAsync = function(_, montant, n) local l = {} for k, v in t do table.insert(l, { key = k, value = v }) end table.sort(l, function(a, b) return if montant then a.value < b.value else a.value > b.value end) return { GetCurrentPage = function() return { unpack(l, 1, n) } end } end }
		end F.trophees = F.trophees or {} if F.classementOuvert ~= nil and F.classementOuvert ~= nom then table.clear(F.trophees) end F.classementOuvert = nom return {
		SetAsync = function(_, k, v) assert(type(k) == "string" and v == math.floor(v)) F.trophees[k] = v end,
		GetSortedAsync = function(_, montant, n) local l = {} for k, v in F.trophees do table.insert(l, { key = k, value = v }) end table.sort(l, function(a, b) return if montant then a.value < b.value else a.value > b.value end) return { GetCurrentPage = function() return table.move(l, 1, math.min(n, #l), 1, {}) end } end,
	} end, GetDataStore = function() if F.magasin == nil then error("jeu pas publié") end return { GetAsync = function(_, k) return copier(F.magasin[k], k, true) end, UpdateAsync = function(_, k, f) if (F.pannes or 0) > 0 then F.pannes -= 1 error("DataStore saturé") end local v = F.magasin[k] local r = f(copier(v, k, true)) if r ~= nil then local bon, x = pcall(copier, r, k, true) if not bon then table.insert(F.erreurs, "sauvegarde impossible : " .. x) error(x) end F.magasin[k] = x return copier(x, k, true) end return v end, SetAsync = function(_, k, v) F.magasin[k] = v end } end }
	-- F.pieces (facultatif) : { ["73733176316301"] = { { nom, taille, centre } … } }, les vraies pièces des .glb
	donnees[service("InsertService")].extra = { LoadAsset = function(_, id)
		local liste = F.pieces and F.pieces[tostring(id)]
		-- F.decalques : { [numéro] = "rbxassetid://…" }, des images envoyées sur Roblox comme « Decal »
		if F.decalques and F.decalques[id] then local m = nouveau("Model", nil, "Asset") nouveau("Decal", m, "Decal").Texture = F.decalques[id] return m end
		F.essaisModele = (F.essaisModele or 0) + 1
		if F.refusModele then error(F.refusModele) end -- « User is not authorized… » : pas le bon compte
		if (F.ratesModele or 0) > 0 then F.ratesModele -= 1 error("HTTP 500") end
		if not liste then error("hors ligne") end
		task.wait(0.5)
		local m = nouveau("Model", nil, "Asset")
		for _, p in liste do
			local x = nouveau("MeshPart", m, p.nom)
			local t = V3.new(p.taille[1], p.taille[2], p.taille[3])
			donnees[x].extra = { MeshSize = t }
			x.Size = t
			x.CFrame = CF.new(p.centre[1], p.centre[2], p.centre[3])
			x:SetAttribute("Mesh", p.nom) x:SetAttribute("Asset", id)
			if not string.find(p.nom, "Lum") and not string.find(p.nom, "Verre") then nouveau("SurfaceAppearance", x, p.nom) end
		end
		return m
	end }
	donnees[service("AssetService")].extra = {}
	donnees[service("HttpService")].extra = { GenerateGUID = function() return tostring(math.random(1, 2 ^ 30)) end, JSONEncode = function(_, t) return require("@lune/serde").encode("json", t) end, JSONDecode = function(_, t) return require("@lune/serde").decode("json", t) end }
	donnees[service("StarterGui")].extra = {}
	-- LANGUE=en (ou es, pt) lune run … : un joueur anglais (espagnol, brésilien)
	donnees[service("LocalizationService")].extra = { RobloxLocaleId = ({ en = "en-us", es = "es-es", pt = "pt-br" })[require("@lune/process").env.LANGUE or ""] or "fr-fr" }
	donnees[services.ReplicatedFirst].extra = { RemoveDefaultLoadingScreen = vide }
	-- les listes partagées entre serveurs : F.memoire (la même table pour deux simulateurs), F.memoirePanne
	donnees[service("MemoryStoreService")].extra = { GetSortedMap = function(_, nom)
		local function liste()
			if F.memoirePanne then error("MemoryStore en panne") end
			F.memoire = F.memoire or {}
			F.memoire[nom] = F.memoire[nom] or {}
			F.requetes = (F.requetes or 0) + 1
			for k, e in F.memoire[nom] do if e.fin <= F.horloge then F.memoire[nom][k] = nil end end
			return F.memoire[nom]
		end
		return {
			UpdateAsync = function(_, k, f, duree)
				task.wait(0.03)
				local l = liste()
				local e = l[k]
				local v, tri = f(if e then copier(e.value, k, true) else nil, if e then e.sortKey else nil)
				if v == nil then return nil end
				l[k] = { value = copier(v, k, true), sortKey = tri, fin = F.horloge + duree }
				return v, tri
			end,
			RemoveAsync = function(_, k) task.wait(0.03) liste()[k] = nil end,
			GetRangeAsync = function(_, _sens, n)
				task.wait(0.03)
				local r = {}
				for k, e in liste() do table.insert(r, { key = k, value = copier(e.value, k, true), sortKey = e.sortKey }) end
				table.sort(r, function(a, b) return if a.sortKey ~= b.sortKey then a.sortKey < b.sortKey else a.key < b.key end)
				return table.move(r, 1, math.min(n, #r), 1, {})
			end,
		}
	end }
	-- F.voyages : les téléportations demandées. F.voyagePanne : elles échouent tout de suite
	donnees[service("TeleportService")].extra = { GetLocalPlayerTeleportData = function() return F.arrivee end, TeleportAsync = function(_, lieu, liste, options)
		if F.voyagePanne then error("téléportation refusée") end
		F.voyages = F.voyages or {}
		table.insert(F.voyages, { lieu = lieu, joueurs = table.clone(liste), serveur = options.ServerInstanceId, donnees = donnees[options].donnees })
	end }
	-- F.fenetres : les achats proposés. F.payer(produit, numéro) : Roblox présente le reçu et renvoie notre réponse
	donnees[service("MarketplaceService")].extra = {
		PromptProductPurchase = function(_, j, produit) F.fenetres = F.fenetres or {} table.insert(F.fenetres, { j, produit }) end,
		-- les passes : F.passes[numéro] = "achete" ou "essai" ; F.passesPanne : Roblox ne répond pas ; F.acheterPasse(j, numéro)
		PromptGamePassPurchase = function(_, j, passe) F.fenetres = F.fenetres or {} table.insert(F.fenetres, { j, passe, "passe" }) end,
		GetPassOwnershipAsync = function(_, j, passe) task.wait(0.1) if F.passesPanne then error("indisponible") end local p = (F.passes or {})[passe] return { Owned = p == "achete", Active = p ~= nil } end,
		GetProductInfoAsync = function(_, produit) task.wait(0.1) if F.createur then return { Creator = F.createur } end return { PriceInRobux = (F.prixRobux or {})[produit], AssetTypeId = if F.decalques and F.decalques[produit] then 13 else 1 } end,
	}
	function F.acheterPasse(j, passe, comment)
		F.passes = F.passes or {}
		F.passes[passe] = comment or "achete"
		sig(services.MarketplaceService, "PromptGamePassPurchaseFinished"):tirer(j, passe, true)
	end
	function F.payer(j, produit, numero)
		local rep = "attend"
		task.spawn(function() rep = donnees[services.MarketplaceService].props.ProcessReceipt({ PlayerId = j.UserId, ProductId = produit, PurchaseId = numero }).Name end)
		return function() return rep end
	end
	donnees[service("PolicyService")].extra = { GetPolicyInfoForPlayerAsync = function() task.wait(0.1) if F.politiquePanne then error("indisponible") end return { ArePaidRandomItemsRestricted = F.hasardInterdit == true } end }
	-- inviter un ami : F.invitationInterdite, F.invitations ; les étapes envoyées aux Analyses : F.analyses ; F.amis[nom]
	F.invitations, F.analyses, F.amis = 0, {}, {}
	donnees[service("SocialService")].extra = { CanSendGameInviteAsync = function() task.wait(0.1) return F.invitationInterdite ~= true end, PromptGameInvite = function() F.invitations += 1 end }
	local function noter(genre) return function(_, j, ...) assert(j and j:IsA("Player"), "Analyses : il faut un joueur") if F.analysesPanne then error("indisponible") end table.insert(F.analyses, { genre, (...), select(2, ...), qui = j.Name }) end end
	F.favoris = 0 -- F.publier() : comme dans le jeu en ligne
	donnees[service("AvatarEditorService")].extra = { PromptSetFavorite = function() F.favoris += 1 end }
	function F.publier() donnees[jeu].extra.PlaceId = 123 end
	function F.changerCreateur(n) donnees[jeu].extra.CreatorId = n end
	donnees[service("AnalyticsService")].extra = { LogOnboardingFunnelStepEvent = noter("etape"), LogCustomEvent = noter("compte"), LogEconomyEvent = noter("depense") }
	donnees[jeu].extra = { GetService = function(_, n) return service(n) end, BindToClose = function(_, f)
		local avant = F.fermeture
		F.fermeture = if avant then function() task.spawn(avant) f() end else f
	end, IsLoaded = function() return F.jeuCharge ~= false end, CreatorId = F.createur or 0, CreatorType = ENUM.CreatorType.User, PlaceId = 0, JobId = F.serveurId or "", PrivateServerId = "", Workspace = ws, workspace = ws }

	----------------------------------------------------------------------------
	-- Exécuter les scripts
	----------------------------------------------------------------------------
	local base = Sim.serveur(place).commun
	local commun = table.clone(base)
	commun.game, commun.workspace, commun.task = jeu, ws, task
	commun.Instance = { new = function(c, p) if F.compteurs then F.compteurs.crees += 1 F.compteurs["new:" .. c] = (F.compteurs["new:" .. c] or 0) + 1 end if not modele(c) then error(`classe inconnue : {c}`, 2) end return nouveau(c, p) end }
	commun.os = setmetatable({ clock = function() return F.horloge end, time = function(date) if date then return os.time(date) end return 1766400000 + math.floor(F.horloge) + (F.temps or 0) end }, { __index = os })
	commun.TweenInfo = { new = function(d) return { duree = d or 1 } end }
	commun.RaycastParams = { new = function() return {} end }
	commun.OverlapParams = { new = function() return {} end }
	commun.Ray = roblox.Ray
	commun.NumberSequence = setmetatable({ new = function(a, b) -- Lune oublie la deuxième valeur
		if type(a) == "number" then return roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, a), roblox.NumberSequenceKeypoint.new(1, b or a) }) end
		return roblox.NumberSequence.new(a)
	end }, { __index = roblox.NumberSequence })
	commun.typeof = function(v) return if type(v) == "table" and getmetatable(v) == meta then "Instance" else typeof(v) end
	commun.warn = function(...) table.insert(F.avertis, table.concat({ ... }, " ")) end
	commun.math = setmetatable({ noise = function(a, b, c) return math.sin((a or 0) * 1.7 + (b or 0) * 2.3 + (c or 0) * 0.9) * 0.5 end }, { __index = math })
	commun.settings, commun.UserSettings = nil, nil
	commun.Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 1 }, RenderPriority = { Camera = { Value = 200 }, Last = { Value = 2000 }, First = { Value = 0 }, Input = { Value = 100 }, Character = { Value = 300 } } }, { __index = ENUM })

	-- le serveur et le joueur ont chacun leurs modules
	local function cote()
		local cache = {}
		local requerir
		local function executer(m)
			local e = setmetatable({}, { __index = getfenv() })
			for k, v in commun do e[k] = v end
			e.script = m
			e.require = requerir
			local f = luau.load(luau.compile(donnees[m].source, { debugLevel = 2 }), { debugName = donnees[m].nom, environment = e })
			return f()
		end
		requerir = function(m)
			if type(m) == "table" and donnees[m] == nil then return m.__module end
			local r = cache[m]
			if r == nil then
				assert(donnees[m].source, "require : pas un module")
				r = executer(m)
				cache[m] = r
			end
			assert(r ~= nil, m:GetFullName() .. " ne renvoie rien")
			return r
		end
		return executer, requerir
	end
	F.executerServeur, F.requerirServeur = cote()
	F.executerClient, F.requerirClient = cote()

	function F.demarrerServeur()
		for _, s in services.ServerScriptService:GetDescendants() do
			if donnees[s].classe == "Script" then lancer(function() F.executerServeur(s) end) end
		end
	end
	function F.connecter()
		nouveau("PlayerGui", J, "PlayerGui")
		local ps = nouveau("PlayerScripts", J, "PlayerScripts")
		local client = services.StarterPlayer:FindFirstChild("StarterPlayerScripts"):Clone()
		for _, e in client:GetChildren() do e.Parent = ps end
		-- les sources ne sont pas copiées par Clone : on les remet
		local function sources(a, b) donnees[b].source = donnees[a].source for i, e in donnees[a].enfants do sources(e, donnees[b].enfants[i]) end end
		for i, e in services.StarterPlayer:FindFirstChild("StarterPlayerScripts"):GetChildren() do sources(e, ps:GetChildren()[i]) end
		local pm = nouveau("ModuleScript", ps, "PlayerModule")
		donnees[pm].extra = { __module = nil }
		donnees[pm].source = "return { GetControls = function() return { GetMoveVector = function() return Vector3.new(0, 0, 0) end, Enable = function() end, Disable = function() end } end }"
		J.Parent = joueurs
		sig(joueurs, "PlayerAdded"):tirer(J)
		F.client = ps:FindFirstChild("Client")
		if F.chargement then -- (facultatif : l'écran de chargement, pour tests/chargement.luau)
			table.insert(F.fils, { nom = "Chargement", fil = lancer(function() F.executerClient(services.ReplicatedFirst.Premier.Chargement) end) })
		end
		for _, s in ps:GetDescendants() do
			if donnees[s].classe == "LocalScript" and not (F.ignorer and F.ignorer[donnees[s].nom]) then table.insert(F.fils, { nom = donnees[s].nom, fil = lancer(function() F.executerClient(s) end) }) end
		end
	end

	-- avance le temps, image par image
	-- y a-t-il un mur sur ce trajet ?
	local function solides()
		local l = {}
		for _, n in { "Arene", "Duels", "Entrainement" } do local d = ws:FindFirstChild(n) if d then table.insert(l, d) end end
		return l
	end
	function F.murs(o, d) return donnees[ws].extra.Raycast(ws, o, d, { FilterDescendantsInstances = solides(), FilterType = "Include" }) ~= nil end
	function F.avancer(duree, dt)
		dt = dt or 1 / (tonumber(require("@lune/process").env.IMAGES or "") or 30) -- IMAGES=15 : un très vieux téléphone
		local fin = F.horloge + duree
		while F.horloge < fin - 1e-6 do
			F.horloge += dt
			for passe = 1, 20 do
				local prets = {}
				for i = #file, 1, -1 do if file[i].a <= F.horloge then table.insert(prets, 1, table.remove(file, i)) end end
				if #prets == 0 then break end
				table.sort(prets, function(a, b) return if a.a ~= b.a then a.a < b.a else a.n < b.n end) -- (au même instant : dans l'ordre où c'est parti)
				for _, p in prets do p.f() end
			end
			for i = #F.tweens, 1, -1 do
				local t = F.tweens[i]
				if t.fin <= F.horloge then
					table.remove(F.tweens, i)
					if not donnees[t.o].detruit then for k, v in t.but do t.o[k] = v end end
				end
			end
			for _, m in ws:GetChildren() do -- les bots marchent (tout droit, posés sur le sol)
				local h = donnees[m].classe == "Model" and m:GetAttribute("Bot") ~= nil and m:FindFirstChildOfClass("Humanoid")
				local r = h and m.PrimaryPart
				if r and h.Health > 0 and not r.Anchored then
					-- des bots tombent, marchent sur l'arène et s'arrêtent aux murs (jamais sur les personnages)
					local filtre = { FilterDescendantsInstances = solides(), FilterType = "Include" }
					local d = if donnees[h].but then donnees[h].but - r.Position else donnees[h].dir or V0
					d = V3.new(d.X, 0, d.Z)
					local v = donnees[r].props.AssemblyLinearVelocity -- pendant un bond, la vitesse est imposée à chaque image
					local p = r.Position
					if v and v.Magnitude > 1 then
						-- (un petit élan donné à l'atterrissage, au ras du sol : son corps bute sur les murs, comme dans Roblox.
						-- Bots.luau le reconnaît à sa vitesse vers le bas : exactement 8. Un vol, lui, n'est jamais arrêté ici : les tests vérifient qu'il ne traverse rien)
						local plat = V3.new(v.X, 0, v.Z)
						if v.Y <= 0 and plat.Magnitude > 0.1 and (plat.Magnitude < 15 or v.Y == -8) and donnees[ws].extra.Raycast(ws, p, V3.new(0, -4, 0), filtre)
							and donnees[ws].extra.Raycast(ws, p, plat * dt + plat.Unit * 1.2, filtre) then v = V3.new(0, v.Y, 0) end
						p += v * dt
						donnees[r].props.AssemblyLinearVelocity = V0
						donnees[h].chute = 0
					elseif d.Magnitude > 0.3 then
						local pas = d.Unit * math.min(d.Magnitude, h.WalkSpeed * dt)
						local mur = donnees[ws].extra.Raycast(ws, p, pas + d.Unit * 1.2, filtre)
						if mur then -- comme dans Roblox : on glisse le long du mur au lieu de s'y coller
							local n = V3.new(mur.Normal.X, 0, mur.Normal.Z)
							pas = if n.Magnitude > 0.1 then pas - n.Unit * pas:Dot(n.Unit) else V0
							if pas.Magnitude > 0.01 and not donnees[ws].extra.Raycast(ws, p, pas + pas.Unit * 1.2, filtre) then p += pas end
						else p += pas end
					end
					local sol = donnees[ws].extra.Raycast(ws, p + V3.new(0, 1, 0), V3.new(0, -60, 0), filtre)
					local haut = sol and sol.Position.Y + 3
					if v and v.Magnitude > 1 and not (haut and p.Y < haut) then
						donnees[h].sol = roblox.Enum.Material.Air
					elseif haut and p.Y > haut + 1 or not haut then
						donnees[h].chute = (donnees[h].chute or 0) + ws.Gravity * dt
						p -= V3.new(0, donnees[h].chute * dt, 0)
						if haut and p.Y < haut then p = V3.new(p.X, haut, p.Z) end
						donnees[h].sol = roblox.Enum.Material.Air
					else
						donnees[h].chute = 0
						p = V3.new(p.X, haut, p.Z)
						donnees[h].sol = roblox.Enum.Material.Plastic
					end
					m:PivotTo(CF.new(p) * (r.CFrame - r.CFrame.Position)) -- les membres sont soudés : tout le corps suit
				end
			end
			local rs = services.RunService
			sig(rs, "PreSimulation"):tirer(dt) sig(rs, "Stepped"):tirer(F.horloge, dt) sig(rs, "Heartbeat"):tirer(dt)
			local perso = donnees[J].props.Character
			if perso and camera.CameraType.Name == "Custom" and perso:FindFirstChild("Head") then -- la caméra de Roblox suit le personnage
				-- comme la vraie caméra de Roblox : elle repart de la direction de l'image d'avant (le roulis est oublié)
				for _, r in rendus do if r.p < 200 then lancer(r.f, dt) end end
				local rot = F.regard or CF.identity
				if F.cameraLibre then
					local l = camera.CFrame.LookVector
					local tourne = F.souris2 or { 0, 0 }
					rot = CF.Angles(0, math.atan2(-l.X, -l.Z) + tourne[1], 0) * CF.Angles(math.asin(math.clamp(l.Y, -1, 1)) + tourne[2], 0, 0)
				end
				donnees[camera].props.CFrame = CF.new(perso.Head.Position) * rot
			end
			for _, r in rendus do if r.p >= 200 then lancer(r.f, dt) end end
			sig(rs, "RenderStepped"):tirer(dt) sig(rs, "PreRender"):tirer(dt)
		end
	end

	-- ce que fait le joueur
	function F.touche(code, relacher)
		local e = { KeyCode = ENUM.KeyCode[code], UserInputType = ENUM.UserInputType.Keyboard, Position = V0, UserInputState = ENUM.UserInputState.Begin }
		sig(uis, if relacher then "InputEnded" else "InputBegan"):tirer(e, false)
	end
	function F.action(nom, debut, code)
		local f = actions[nom]
		assert(f, "action inconnue : " .. nom)
		lancer(f, nom, if debut then ENUM.UserInputState.Begin else ENUM.UserInputState.End, { UserInputType = ENUM.UserInputType.MouseButton1, KeyCode = ENUM.KeyCode[code or "Unknown"], Position = V0 })
	end
	local function visible(o)
		local p = o
		while p do
			local c = donnees[p].classe
			if c == "ScreenGui" then return p.Enabled end
			if estUn(p, "GuiObject") and not p.Visible then return false end
			p = donnees[p].parent
		end
		return false
	end
	F.visible = visible
	-- clique sur le bouton (ou la zone cliquable) qui contient ce texte
	local ENV = require("@lune/process").env
	function F.cliquer(texte, numero)
		local n = 0
		if ENV.LANGUE == "en" or ENV.LANGUE == "es" or ENV.LANGUE == "pt" then texte = F.requerirClient(F.client.Langue).traduire(texte) end
		for _, o in J:FindFirstChild("PlayerGui"):GetDescendants() do
			if (donnees[o].classe == "TextLabel" or donnees[o].classe == "TextButton") and string.find(o.Text, texte, 1, true) and visible(o) then
				local b = if donnees[o].classe == "TextButton" then o else nil
				local p = o -- (un mot peut avoir sa propre zone à cliquer)
				while p and not b and donnees[p].classe ~= "ScreenGui" do
					if donnees[p].classe == "TextButton" then b = p break end
					for _, e in donnees[p].enfants do if donnees[e].classe == "TextButton" and e.Text == "" and donnees[e].props.ZIndex == 20 then b = e end end
					p = donnees[p].parent
				end
				if b then
					n += 1
					if n == (numero or 1) then sig(b, "MouseEnter"):tirer() sig(b, "Activated"):tirer() return true end
				end
			end
		end
		error(`rien à cliquer avec « {texte} »`, 2)
	end
	-- un onglet du menu (« Reglages » n'a pas de texte, juste son icône)
	function F.onglet(id) local o = J:FindFirstChild("PlayerGui"):FindFirstChild("Onglet" .. id, true) assert(o and visible(o), `pas d'onglet {id}`) F.appuyer(o:FindFirstChildOfClass("TextButton")) end
	function F.cliquerEn(texte) return F.cliquer(F.requerirClient(F.client.Langue).traduire(texte)) end
	-- tous les boutons qu'on voit (tests/singe.luau)
	function F.boutons()
		local r = {}
		for _, o in J:FindFirstChild("PlayerGui"):GetDescendants() do
			if donnees[o].classe == "TextButton" and visible(o) then table.insert(r, o) end
		end
		return r
	end
	function F.appuyer(b) sig(b, "MouseEnter"):tirer() sig(b, "Activated"):tirer() end
	function F.textes()
		local r = {}
		for _, o in J:FindFirstChild("PlayerGui"):GetDescendants() do
			if (donnees[o].classe == "TextLabel" or donnees[o].classe == "TextButton") and o.Text ~= "" and visible(o) then table.insert(r, o.Text) end
		end
		return r
	end
	-- pour chercher les fuites (tests/longue_session.luau) : tâches en attente, et écouteurs branchés sur les objets qui durent
	-- JOURNAL=fichier : note tous les textes vus pendant le test (avec LANGUE=en : ce qui n'est pas traduit)
	if ENV.JOURNAL then
		local avancer, vus, liste, prochain = F.avancer, {}, {}, 0
		function F.avancer(...)
			avancer(...)
			if F.horloge < prochain then return end
			prochain = F.horloge + 0.3
			local n = #liste
			for _, t in F.textes() do if not vus[t] then vus[t] = true table.insert(liste, (string.gsub(t, "\n", "\\n"))) end end
			if #liste > n then require("@lune/fs").writeFile(ENV.JOURNAL, table.concat(liste, "\n")) end
		end
	end
	function F.taches()
		local par = {}
		for _, t in file do
			local ou = if t.fil then (debug.traceback(t.fil):match("[^\n]*Lune[^\n]*") or debug.traceback(t.fil):match("[^\n]+\n([^\n]+)") or debug.traceback(t.fil)) else "delay/defer"
			par[ou] = (par[ou] or 0) + 1
		end
		return #file, par
	end
	function F.ecouteurs()
		local n, par = 0, {}
		local function ajouter(o)
			for nom, x in donnees[o].signaux or {} do
				if type(x) == "table" and x.liste then n += #x.liste par[o.Name .. "." .. nom] = (par[o.Name .. "." .. nom] or 0) + #x.liste end
			end
		end
		for _, nom in { "Players", "RunService", "UserInputService", "ReplicatedStorage", "Lighting", "SoundService", "CollectionService", "Workspace" } do
			local o = F.service(nom) ajouter(o)
			if nom == "ReplicatedStorage" or nom == "SoundService" then for _, d in o:GetDescendants() do ajouter(d) end end
		end
		ajouter(F.joueur) for _, d in F.joueur.PlayerGui:GetDescendants() do ajouter(d) end
		return n, par
	end
	return F
end

return Faux
