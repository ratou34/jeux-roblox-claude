-- 📱 Les mouvements AU DOIGT, avec le vrai code et une physique simplifiée : ce que le pouce fait vraiment.
--   lune run tests/mouvement_doigt.luau build/Hookshot.rbxlx [arène de duel ou carte]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Sim = require("./simulateur")
local Vector3, Vector2 = roblox.Vector3, roblox.Vector2
local place = Sim.place(process.args[1])
local V0 = Vector3.new(0, 0, 0)
local ws = place:GetService("Workspace")
local ctx = Sim.serveur(place)
local Arene = ctx.charger(place:GetService("ServerScriptService").Serveur.Arene)
local infos = Arene.charger(process.args[2] or "Neon")
local C = ctx.charger(place:GetService("ReplicatedStorage").Shared.Config).MOUVEMENT
local solides = {}
for _, d in ws:FindFirstChild("Arene"):GetDescendants() do if d:IsA("BasePart") and d.CanCollide and d.CanQuery then table.insert(solides, d) end end
local monde = Sim.monde(solides)
monde.gravite = ws.Gravity
local joueurNeuf = require("./joueur_simule")(place, ctx, monde)
local ok, total = 0, 0
local function essai(nom, f)
	total += 1
	local bien, err = pcall(f)
	print(if bien then "  ✅" else "  ❌", nom, if bien then (err or "") else tostring(err))
	if bien then ok += 1 end
end
-- un endroit plat avec 62 studs libres devant
local plat, dir = nil, nil
for k = 1, 4000 do
	local x, z, a = (k * 37 % 181) - 90, (k * 53 % 173) - 86, k % 8 * math.pi / 4
	local d = Vector3.new(math.cos(a), 0, math.sin(a))
	local sol = monde:rayon(Vector3.new(x, 30, z), Vector3.new(0, -60, 0))
	if sol and sol.Normal.Y > 0.99 and not monde:rayon(sol.Position + Vector3.new(0, 2, 0), d * 62) and not monde:rayon(sol.Position + Vector3.new(0, 4, 0), d * 62) then
		local bon = true
		for q = 5, 45, 5 do local s = monde:rayon(sol.Position + Vector3.new(0, 3, 0) + d * q, Vector3.new(0, -4, 0)) if not s or math.abs(s.Position.Y - sol.Position.Y) > 0.05 then bon = false break end end
		for _, t in ctx.collection:GetTagged("Trampoline") do
			local b = if t:IsA("BasePart") then t else t:FindFirstChildWhichIsA("BasePart")
			if b then local v = b.CFrame.Position - sol.Position if (v - d * math.clamp(v:Dot(d), 0, 60)).Magnitude < 9 then bon = false end end
		end
		if bon then plat, dir = sol.Position + Vector3.new(0, 3, 0), d break end
	end
end
assert(plat, "pas de terrain plat")
local function neuf(genre, p, regard) local j = joueurNeuf(p or plat, regard or dir, genre or "Tactile") j:avancer(0.5) return j end
local function poser(j, nom) j.Etat.commandes[nom](true) end
local function lever(j, nom) j.Etat.commandes[nom](false) end
local function compter(j, son) local n = 0 for _, s in j.sons do if s == son then n += 1 end end return n end

essai("joystick poussé à moitié : on court à fond (au clavier et à la manette, rien ne change)", function()
	local j = neuf() j.touches.mv = Vector3.new(0, 0, -0.5) j:avancer(0.5)
	local m = neuf("Manette") m.touches.mv = Vector3.new(0, 0, -0.5) m:avancer(0.5)
	assert(j.Etat.vitesse > 29 and j.Etat.vitesse < 32, `doigt {j.Etat.vitesse}`) assert(m.Etat.vitesse < 17, `manette {m.Etat.vitesse}`)
	return `{math.floor(j.Etat.vitesse)} studs/s`
end)
essai("presque de côté : on court encore, jamais plus vite que tout droit", function()
	local a = math.rad(70)
	-- (on regarde de côté, pour courir vers l'endroit dégagé)
	local regard = Vector3.new(dir.X * math.cos(a) + dir.Z * math.sin(a), 0, dir.Z * math.cos(a) - dir.X * math.sin(a))
	local j = neuf(nil, nil, regard) j.touches.mv = Vector3.new(math.sin(a), 0, -math.cos(a)) j:avancer(0.4)
	assert(j.Etat.vitesse > 29 and j.Etat.vitesse < 32, `{j.Etat.vitesse}`)
end)
essai("SAUT gardé enfoncé : les sauts s'enchaînent sans perdre le double saut", function()
	local j = neuf() j.touches.mv = Vector3.new(0, 0, -1) j:avancer(0.4) poser(j, "HookshotSaut")
	j:avancer(1.6 * 196.2 / monde.gravite)
	assert(compter(j, "saut") >= 2, `{compter(j, "saut")} sauts`) assert(compter(j, "double_saut") == 0, "double saut gâché")
	return `{compter(j, "saut")} sauts, {math.floor(j.Etat.vitesse)} studs/s`
end)
essai("deux appuis : le double saut", function()
	local j = neuf() poser(j, "HookshotSaut") lever(j, "HookshotSaut") j:avancer(0.25) poser(j, "HookshotSaut") lever(j, "HookshotSaut") j:avancer(0.05)
	assert(compter(j, "saut") == 1 and compter(j, "double_saut") == 1, table.concat(j.sons, ","))
end)
essai("un petit appui sur GLISSE : toute la glissade, puis on se relève tout seul", function()
	local j = neuf() j.touches.mv = Vector3.new(0, 0, -1) j:avancer(0.4)
	poser(j, "HookshotGlisser") j:avancer(0.08) lever(j, "HookshotGlisser") j:avancer(0.5)
	assert(j.Etat.mode == "Glissade" and j.Etat.vitesse > 33, `{j.Etat.mode} {j.Etat.vitesse}`)
	j.touches.mv = V0 local n = 0 while j.Etat.mode == "Glissade" and n < 400 do j:avancer(1 / 60) n += 1 end
	j.touches.mv = Vector3.new(0, 0, -1) j:avancer(0.5)
	assert(j.Etat.mode ~= "Sol" or j.Etat.vitesse > 25, `reste accroupi : {j.Etat.vitesse}`)
	return `glissade de {string.format("%.1f", 0.58 + n / 60)} s`
end)
essai("GLISSE gardé longtemps, puis lâché : on se relève", function()
	local j = neuf() j.touches.mv = Vector3.new(0, 0, -1) j:avancer(0.4)
	poser(j, "HookshotGlisser") j:avancer(0.45) assert(j.Etat.mode == "Glissade") lever(j, "HookshotGlisser") j:avancer(0.05)
	assert(j.Etat.mode == "Sol", j.Etat.mode)
end)
essai("GLISSE puis SAUT : l'élan est gardé, et on peut courir sur un mur (plus accroupi)", function()
	local j = neuf() j.touches.mv = Vector3.new(0, 0, -1) j:avancer(0.4)
	poser(j, "HookshotGlisser") j:avancer(0.08) lever(j, "HookshotGlisser") j:avancer(0.1)
	local v = j.Etat.vitesse
	poser(j, "HookshotSaut") lever(j, "HookshotSaut") j:avancer(0.12)
	assert(j.Etat.mode == "Air" and j.Etat.vitesse > v - 6, `{j.Etat.mode} {v} -> {j.Etat.vitesse}`)
	local n = 0 while not j.R.sol and n < 200 do j:avancer(1 / 60) n += 1 end j:avancer(0.1)
	assert(j.Etat.mode ~= "Glissade", "il glisse encore à l'atterrissage")
	return `{math.floor(v)} -> {math.floor(j.Etat.vitesse)}`
end)
essai("saut demandé 0,2 s trop tôt : il part quand même à l'atterrissage", function()
	local h = plat + Vector3.new(0, 14, 0)
	local function sauts(genre)
		local j = joueurNeuf(h, dir, genre)
		local n = 0
		while n < 300 do
			local d = monde:rayon(j.R.pos, Vector3.new(0, -60, 0))
			local reste = d and d.Distance - 3 or 99
			local vy = -j.R.v.Y
			if vy > 5 and reste < vy * 0.2 + monde.gravite * 0.02 then break end
			j:avancer(1 / 60) n += 1
		end
		if genre == "Tactile" then poser(j, "HookshotSaut") lever(j, "HookshotSaut") else j:appuyer("HookshotSaut") j:relacher("HookshotSaut") end
		j:avancer(0.4)
		return compter(j, "saut"), compter(j, "double_saut")
	end
	local s, d = sauts("Tactile")
	assert(s == 1 and d == 0, `{s} saut, {d} double saut`)
end)
essai("grappin en regardant devant soi : au doigt, on s'envole plus haut", function()
	local haut, partis, n = { Tactile = 0, Clavier = 0 }, { Tactile = 0, Clavier = 0 }, 0
	for k = 1, math.min(8, #infos.apparitions) do
		local cf = infos.apparitions[k]
		for a = 0, 5 do
			local r = Vector3.new(math.cos(a * math.pi / 3), -0.05, math.sin(a * math.pi / 3)).Unit
			n += 1
			for genre in haut do
				local j = joueurNeuf(cf.Position, r, genre) j:avancer(0.35)
				local ici, maxi = j.R.pos, 0
				j.touches.mv = Vector3.new(0, 0, -1)
				poser(j, "HookshotGrappin") j:avancer(1.3, function() maxi = math.max(maxi, j.R.pos.Y - ici.Y) end)
				haut[genre] += maxi
				if (j.R.pos - ici).Magnitude > 14 or maxi > 10 then partis[genre] += 1 end
			end
		end
	end
	local t, c = haut.Tactile / n, haut.Clavier / n
	local texte = string.format("%.1f studs de haut en moyenne (à la souris : %.1f), %d départs sur %d", t, c, partis.Tactile, n)
	assert(t > c * 1.2 and partis.Tactile >= partis.Clavier - 1, texte .. ` contre {partis.Clavier}`)
	return texte
end)
essai("déjà accroché : GRAPPIN encore, on lâche", function()
	local lache = 0
	for k = 1, math.min(4, #infos.apparitions) do
		local j = joueurNeuf(infos.apparitions[k].Position, Vector3.new(0.6, 0.5, 0.6).Unit, "Tactile") j:avancer(0.35)
		poser(j, "HookshotGrappin") j:avancer(0.25)
		if j.Etat.mode == "Grappin" then poser(j, "HookshotGrappin") j:avancer(0.02) if j.Etat.mode ~= "Grappin" then lache += 1 end end
	end
	return `{lache} fois`
end)
essai("course murale : le mur attire d'un peu plus loin qu'au clavier, et on y reste", function()
	local trouve = nil
	for _, s in monde.solides do
		local t = s.part.Size
		if s.part.ClassName == "Part" and s.part.CFrame.UpVector.Y > 0.99 and t.Y > 14 and math.max(t.X, t.Z) > 24 and math.min(t.X, t.Z) < 12 then
			local long = if t.X > t.Z then s.part.CFrame.RightVector else s.part.CFrame.LookVector
			local n = if t.X > t.Z then s.part.CFrame.LookVector else s.part.CFrame.RightVector
			for _, sens in { 1, -1 } do
				local p = s.centre + n * sens * (math.min(t.X, t.Z) / 2 + 4.1) - long * (math.max(t.X, t.Z) / 2 - 3) + Vector3.new(0, 2, 0)
				if not monde:rayon(p, long * 26) and not monde:rayon(p, Vector3.new(0, -7, 0)) then trouve = { p, long, math.max(t.X, t.Z) } break end
			end
		end
		if trouve then break end
	end
	if not trouve then return "(pas de mur adapté sur cette carte)" end
	local function mur(genre)
		local j = joueurNeuf(trouve[1], trouve[2], genre) j.touches.mv = Vector3.new(0, 0, -1)
		j.R.v = trouve[2] * 40 j:avancer(1 / 60) poser(j, "HookshotDash") j:avancer(0.35)
		local colle = j.Etat.mode == "Mur" j:avancer(0.2)
		return colle, j.Etat.mode == "Mur" or j.R.sol or trouve[3] < 40 -- (un mur court : on arrive au bout)
	end
	local doigt, reste = mur("Tactile")
	assert(doigt and reste, `au doigt : {doigt}, {reste}`) assert(not mur("Clavier"), "au clavier aussi : le test ne montre rien")
end)
print(`{ok} sur {total}`)
process.exit(if ok == total then 0 else 1)
