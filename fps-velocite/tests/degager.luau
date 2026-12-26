-- 👁️ Collé à un mur, le décor 3D ne bouche jamais la vue : le vrai Degager.luau, dans la vraie arène avec ses modèles.
--   lune run tests/degager.luau build/Hookshot.rbxlx [arène de duel ou carte] [des positions d'œil en JSON] [où écrire les écarts]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./simulateur")
local V = roblox.Vector3.new
local place = Sim.place(process.args[1])
local ws = place:GetService("Workspace")
local ctx = Sim.serveur(place)
local nom = process.args[2] or "Atrium"
Sim.decors(place, ctx)
local serveur = place:GetService("ServerScriptService").Serveur
local centre = V(0, 0, 0)
local dossier = roblox.Instance.new("Folder")
dossier.Name = "Duels"
if table.find(ctx.charger(place:GetService("ReplicatedStorage").Shared.ArenesDuel).ORDRE, nom) then
	local a = ctx.charger(serveur.ChantierDuel).construire(nom, 1, dossier)
	centre = a.centre
	dossier.Parent = ws
else
	ctx.charger(serveur.Arene).charger(nom)
	dossier = ws:FindFirstChild("Arene")
end
local solides = {}
for _, d in dossier:GetDescendants() do if d:IsA("BasePart") and d.CanCollide and d.CanQuery then table.insert(solides, d) end end
local monde = Sim.monde(solides)
-- le module, avec les seuls services dont il a besoin (LocalTransparencyModifier n'existe pas dans Lune : on note les morceaux effacés)
local battement
local collection = setmetatable({ GetTags = function(_, i) local l = {} for _, t in { "Soin", "PointGrappin", "Trampoline", "Decor_Tourne", "Decor_Flotte", "Decor_Defile", "Decor_Clignote" } do if table.find(ctx.collection:GetTagged(t), i) then table.insert(l, t) end end return l end }, { __index = ctx.collection })
local muet = { Connect = function() end }
local e = table.clone(ctx.commun)
e.game = { GetService = function(_, n) return ({ CollectionService = collection, RunService = { Heartbeat = { Connect = function(_, f) battement = f end } } })[n] or place:GetService(n) end }
e.RaycastParams = { new = function() return {} end }
e.task = { delay = function() end, defer = function() end }
local function lieu(l) return setmetatable({ DescendantAdded = muet, ChildRemoved = muet, GetDescendants = function() return l:GetDescendants() end }, {}) end
e.workspace = setmetatable({ ChildAdded = muet, ChildRemoved = muet, Raycast = function(_, o, d) return monde:rayon(o, d) end, FindFirstChild = function(_, n) return if n == dossier.Name then lieu(dossier) else nil end }, {})
local charger = Sim.chargeur(place, e)
local source = place:GetService("StarterPlayer").StarterPlayerScripts.Client.Degager
source.Source = source.Source:gsub("f%.part%.LocalTransparencyModifier = f%.voile", "EFFACES[f.part] = f.voile"):gsub("f%.part:IsDescendantOf%(workspace%)", "f.part.Parent ~= nil"):gsub("i == workspace", "i == PLACE")
e.EFFACES, e.PLACE = {}, ws
local Degager = charger(source)
for _ = 1, 400 do battement() end
local function efface() local l = {} for p, v in e.EFFACES do if v > 0.5 then table.insert(l, p) end end return l end
local function voir(oeil) for _ = 1, 40 do Degager.ecart(V(0, -5000, 0), 1 / 20) end local r for _ = 1, 30 do r = Degager.ecart(oeil, 1 / 30) end return r end
if process.args[3] then
	local sortie = {}
	for _, p in serde.decode("json", fs.readFile(process.args[3])) do
		local r = voir(centre + V(p[1], p[2], p[3]))
		table.insert(sortie, { r.X, r.Y, r.Z, if #efface() > 0 then 1 else 0 })
	end
	fs.writeFile(process.args[4], serde.encode("json", sortie))
	process.exit(0)
end
-- des yeux collés aux murs
local alea = 11
local function hasard() alea = (alea * 16807) % 2147483647 return alea / 2147483647 end
local murs, ecartes, trop, traverse, grands, temps = 0, 0, 0, 0, 0, 0
while murs < 1500 do
	local s = solides[1 + math.floor(hasard() * #solides)]
	local r = math.max(s.Size.X, s.Size.Z) / 2 + 5
	local p = s.CFrame.Position + V((hasard() * 2 - 1) * r, s.Size.Y / 2 + 12, (hasard() * 2 - 1) * r)
	local sol = monde:rayon(p, V(0, -60, 0))
	if not sol or sol.Normal.Y < 0.9 then alea += 1 continue end
	local a = hasard() * 2 * math.pi
	local d = V(math.cos(a), 0, math.sin(a))
	local ici = sol.Position + V(0, 4.5, 0)
	local mur = monde:rayon(ici, d * 14)
	if not mur or mur.Distance < 1.2 then alea += 1 continue end
	murs += 1
	local oeil = mur.Position - d
	local t = os.clock()
	local v = voir(oeil)
	temps += os.clock() - t
	if v.Magnitude > 0.05 then ecartes += 1 end
	if v.Magnitude > 1.81 then trop += 1 end
	if v.Magnitude > 0.05 and monde:rayon(oeil, v) then traverse += 1 end
	for _, x in efface() do if math.max(x.Size.X, x.Size.Y, x.Size.Z) > 16 then grands += 1 end end
end
local vide = voir(centre + V(0, 900, 0))
local reste = #efface()
print(string.format("%s : %d murs touchés, caméra écartée %d fois, %.3f ms par image", nom, murs, ecartes, temps / murs / 70 * 1000))
local soucis = 0
local function verifier(ok, texte) print(if ok then "  ✅" else "  ❌", texte) if not ok then soucis += 1 end end
verifier(ecartes > 0, "la caméra s'écarte quand un modèle dépasse")
verifier(trop == 0, "jamais de plus de 1,8 stud")
verifier(traverse == 0, "jamais à travers un mur")
verifier(grands == 0, "aucun grand modèle ne devient transparent")
verifier(vide.Magnitude == 0 and reste == 0, "loin des murs : la caméra est à sa place, tout est de nouveau visible")
print(if soucis == 0 then "OK" else `{soucis} soucis`)
if soucis > 0 then process.exit(1) end
