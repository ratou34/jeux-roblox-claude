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
local monde, nav
local rayons = 0
local env = table.clone(ctx.commun)
env.workspace = setmetatable({ Raycast = function(_, o, d) rayons += 1 return monde:rayon(o, d) end }, { __index = function(_, k) if k == "FindFirstChild" then return function(_, n) return ws:FindFirstChild(n) end end return ws[k] end })
env.RaycastParams = { new = function() return {} end }
local rien = setmetatable({}, { __index = function() return { FireAllClients = function() end } end })
local vrais = { Config = true, Economie = true, Armes = true, Armes3D = true, Combattants = true, Lieux = true }
env.game = { GetService = function(_, n) return if n == "RunService" then {} else place:GetService(n) end }
env.require = function(m)
	if vrais[m.Name] then return ctx.charger(m) end
	if m.Name == "NavBots" then return nav end
	if m.Name == "Combat" then return { arme = function() return "Pulsar" end, diffuser = function() end } end
	return rien
end
env.script = serveur.Bots
env.task = { spawn = function(f, ...) f(...) end, wait = function() end } -- (ici, le réseau se calcule d'un coup)
local source = string.gsub(serveur.Bots.Source, "return Bots%s*$", "return { Bots = Bots, reseau = function() return grandeArene end }")
local soucis = 0
for _, id in Arene.ordre do
	if process.args[2] and process.args[2] ~= id then continue end
	local infos = Arene.charger(id)
	local solides = {}
	for _, d in ws.Arene:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.CanQuery then table.insert(solides, d) end
	end
	monde = Sim.monde(solides)
	rayons = 0
	local Nav = luau.load(luau.compile(serveur.NavBots.Source), { debugName = "NavBots", environment = setmetatable(env, { __index = getfenv() }) })()
	nav = Nav
	local M = luau.load(luau.compile(source), { debugName = "Bots", environment = setmetatable(env, { __index = getfenv() }) })()
	local t0 = os.clock()
	M.Bots.preparerCarte(infos.apparitions, Arene.vide)
	local r = M.reseau()
	local calcul, marches, vols, seuls, genres = os.clock() - t0, 0, 0, 0, {}
	local cout = rayons
	for i, l in r.liens do
		if #l == 0 then seuls += 1 end
		for _, x in l do if x.vol then vols += 1 else marches += 1 end end
	end
	-- des trajets au hasard à travers toute la carte : y a-t-il un chemin, et combien de temps prend-il ?
	local alea = env.Random.new(7)
	local trouves, temps, etapes, envol, tRoute = 0, 0, 0, 0, os.clock()
	for k = 1, 60 do
		local a, b = r.points[alea:NextInteger(1, #r.points)], r.points[alea:NextInteger(1, #r.points)]
		local route = Nav.route(r, a, b, 1.2, k)
		if route then
			trouves += 1
			for _, e in route do
				etapes += 1
				if e.lien then temps += e.lien.cout end
				if e.vol then
					envol += 1
					local v = Nav.voler(e.depart, e.p, ws.Gravity)
					if v then for _, s in v.segments do genres[s.genre] = (genres[s.genre] or 0) + 1 end end
				end
			end
		end
	end
	tRoute = os.clock() - tRoute
	-- des murs à longer sur une ligne droite ?
	local murs = 0
	for _ = 1, 400 do
		local a = r.points[alea:NextInteger(1, #r.points)]
		local pres = Nav.autour(r, a, 45)
		if Nav.mur(a, r.points[pres[alea:NextInteger(1, #pres)]], ws.Gravity) then murs += 1 end
	end
	local g = "" for nom, n in genres do g ..= ` {nom} {n}` end
	print(string.format("%s: %d points (%d isolés), %d liens en courant, %d en volant, %d rayons (%.1f s)", id, #r.points, seuls, marches, vols, cout, calcul))
	print(string.format("   %d trajets trouvés sur 60, %.1f s et %.0f étapes en moyenne dont %.1f vols (%s ), %.1f ms par recherche, murs %d/400", trouves, temps / math.max(1, trouves), etapes / math.max(1, trouves), envol / math.max(1, trouves), g, tRoute / 60 * 1000, murs))
	if #r.points < 40 or trouves < 54 then soucis += 1 print("   ❌ les bots circulent mal ici") end
end
print(if soucis == 0 then "OK" else `{soucis} cartes à revoir`)
process.exit(if soucis == 0 then 0 else 1)
