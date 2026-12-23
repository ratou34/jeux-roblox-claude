-- 🤖 Vérifie que les bots peuvent circuler sur chaque carte (sans Roblox).
--   lune run tests/bots.luau build/Velocite.rbxlx [carte]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local luau = require("@lune/luau")
local Sim = require("./simulateur")
local place = Sim.place(process.args[1])
local ctx = Sim.serveur(place)
local ws = place:GetService("Workspace")
local serveur = place:GetService("ServerScriptService").Serveur
local Arene = ctx.charger(serveur.Arene)
local monde
local env = table.clone(ctx.commun)
env.workspace = setmetatable({ Raycast = function(_, o, d) return monde:rayon(o, d) end }, { __index = function(_, k) if k == "FindFirstChild" then return function(_, n) return ws:FindFirstChild(n) end end return ws[k] end })
env.RaycastParams = { new = function() return {} end }
local rien = setmetatable({}, { __index = function() return { FireAllClients = function() end } end })
local vrais = { Config = true, Economie = true, Armes = true, Armes3D = true, Combattants = true, Lieux = true }
env.game = { GetService = function(_, n) return if n == "RunService" then {} else place:GetService(n) end }
env.require = function(m)
	if vrais[m.Name] then return ctx.charger(m) end
	if m.Name == "Combat" then return { arme = function() return "Pulsar" end, diffuser = function() end } end
	return rien
end
env.script = serveur.Bots
local source = string.gsub(serveur.Bots.Source, "return Bots%s*$", "return { Bots = Bots, points = points, direct = cheminDirect, bond = calculerBond }")
local soucis = 0
for _, id in Arene.ordre do
	if process.args[2] and process.args[2] ~= id then continue end
	local infos = Arene.charger(id)
	local solides = {}
	for _, d in ws.Arene:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.CanQuery then table.insert(solides, d) end
	end
	monde = Sim.monde(solides)
	local M = luau.load(luau.compile(source), { debugName = "Bots", environment = setmetatable(env, { __index = getfenv() }) })()
	M.Bots.preparerCarte(infos.apparitions, Arene.vide)
	local pts = M.points
	local alea = env.Random.new(7)
	-- depuis chaque apparition, on se promène comme un bot : combien d'endroits atteint-on ?
	local ici, vus, nbVus, bonds, marches, echecs = pts[1], {}, 0, 0, 0, 0
	for _ = 1, 160 do
		local fait = false
		local proches = {}
		for _, p in pts do local d = (p - ici).Magnitude if d > 10 and d < 84 then table.insert(proches, p) end end
		for _ = 1, 16 do
			local p = proches[alea:NextInteger(1, math.max(1, #proches))]
			if p then
				if M.direct(ici, p) then marches += 1 fait = true
				elseif M.bond(ici, p) then bonds += 1 fait = true end
				if fait then
					ici = p
					if not vus[p] then vus[p] = true nbVus += 1 end
					break
				end
			end
		end
		if not fait then echecs += 1 end
	end
	print(`{id}: {#pts} points, {marches} marches, {bonds} bonds, {echecs} blocages, {nbVus} endroits visités`)
	if #pts < 40 or echecs > 40 or nbVus < 30 then soucis += 1 print("   ⚠️ les bots circulent mal ici") end
end
print(if soucis == 0 then "OK" else `{soucis} cartes à revoir`)
