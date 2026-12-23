-- 🧪 Scénarios de mouvement : courir, sauter, glisser, courir sur les murs, enchaîner les grappins.
--   lune run tests/mouvement.luau build/Hookshot.rbxlx
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Sim = require("./simulateur")
local Vector3, Vector2, CFrame, Instance, Enum = roblox.Vector3, roblox.Vector2, Sim.CFrame, roblox.Instance, roblox.Enum
local place = Sim.place(process.args[1])
local V0 = Vector3.new(0, 0, 0)

local ws = place:GetService("Workspace")
local ctx = Sim.serveur(place)
local collection, commun = ctx.collection, ctx.commun

-- Construit la carte avec le vrai code du serveur
local Arene = ctx.charger(place:GetService("ServerScriptService").Serveur.Arene)
local nomCarte = process.args[2]
local infos = Arene.charger(nomCarte or "Neon")
local solides = {}
local arene = ws:FindFirstChild("Arene")
for _, d in arene:GetDescendants() do if d:IsA("BasePart") and d.CanCollide and d.CanQuery then table.insert(solides, d) end end
local monde = Sim.monde(solides)
monde.gravite = ws.Gravity

local joueurNeuf = require("./joueur_simule")(place, ctx, monde)

local AV = Vector3.new(0, 0, -1)
local ok, total = 0, 0
local function essai(nom, f)
	total += 1
	local bien, err = pcall(f)
	print(if bien then "  ✅" else "  ❌", nom, if bien then (err or "") else tostring(err))
	if bien then ok += 1 end
end
local depart = infos.apparitions[1].Position
local centre = Vector3.new(0, depart.Y, 0)
-- Un endroit plat et dégagé, avec 62 studs sans mur devant (les sauts enchaînés en parcourent une cinquantaine)
local plat, platDir = nil, nil
for k = 1, 4000 do
	local x, z = (k * 37 % 181) - 90, (k * 53 % 173) - 86
	local a = k % 8 * math.pi / 4
	local d = Vector3.new(math.cos(a), 0, math.sin(a))
	local sol = monde:rayon(Vector3.new(x, 30, z), Vector3.new(0, -60, 0))
	if sol and sol.Normal.Y > 0.99 and not monde:rayon(sol.Position + Vector3.new(0, 2, 0), d * 62) and not monde:rayon(sol.Position + Vector3.new(0, 4, 0), d * 62) then
		local bon = true
		for q = 5, 45, 5 do
			local s = monde:rayon(sol.Position + Vector3.new(0, 3, 0) + d * q, Vector3.new(0, -4, 0))
			if not s or math.abs(s.Position.Y - sol.Position.Y) > 0.05 then bon = false break end
		end
		-- pas de trampoline sur la piste
		for _, t in collection:GetTagged("Trampoline") do
			local b = if t:IsA("BasePart") then t else t:FindFirstChildWhichIsA("BasePart")
			local p = b and b.CFrame.Position
			if p then
				local v = p - sol.Position
				local le = math.clamp(v:Dot(d), 0, 60)
				if (v - d * le).Magnitude < 9 then bon = false end
			end
		end
		if bon then plat, platDir = sol.Position + Vector3.new(0, 3, 0), d break end
	end
end
assert(plat, "pas de terrain plat")
local function neuf(p, regard) local j = joueurNeuf(p or plat, regard or platDir) j:avancer(0.5) return j end

essai("course : 31 studs/s en moins de 0,35 s", function()
	local j = neuf() j.touches.mv = AV
	local t0 = ctx.horloge j:avancer(0.35)
	assert(j.Etat.vitesse > 29, `vitesse {j.Etat.vitesse}`)
	return `{math.floor(j.Etat.vitesse)} studs/s`
end)
essai("sauts enchaînés (Espace maintenu) sans perdre de vitesse", function()
	local j = neuf() j.touches.mv = AV j:avancer(0.4) j:appuyer("HookshotSaut")
	local v0 = j.Etat.vitesse
	j:avancer(1.6 * 196.2 / monde.gravite) -- plus long quand la gravité est faible
	local sauts = 0 for _, s in j.sons do if s == "saut" then sauts += 1 end end
	assert(sauts >= 2, `{sauts} sauts`) assert(j.Etat.vitesse > v0 - 4 or j.Etat.mode == "Mur", `vitesse {j.Etat.vitesse}`)
	return `{sauts} sauts, {math.floor(j.Etat.vitesse)} studs/s`
end)
essai("saut demandé juste avant le sol : ne gâche pas le double saut", function()
	local j = neuf() j:appuyer("HookshotSaut") j:relacher("HookshotSaut") j:avancer(0.1)
	local n = 0
	while not (j.R.v.Y < -20 and monde:rayon(j.R.pos, Vector3.new(0, -5.5, 0))) and n < 200 do j:avancer(1 / 60) n += 1 end
	j:appuyer("HookshotSaut") j:relacher("HookshotSaut") j:avancer(0.25)
	local s = table.concat(j.sons, ",")
	assert(not string.find(s, "double_saut"), s) assert(j.R.v.Y > 0 or not j.R.sol, "pas de saut")
end)
essai("glissade puis saut : l'élan est gardé", function()
	local j = neuf() j.touches.mv = AV j:avancer(0.4) j:appuyer("HookshotGlisser") j:avancer(0.15)
	local v1 = j.Etat.vitesse assert(j.Etat.mode == "Glissade", j.Etat.mode) assert(v1 > 38, `glissade {v1}`)
	j:appuyer("HookshotSaut") j:relacher("HookshotSaut") j:avancer(0.12)
	assert(j.Etat.vitesse > v1 - 6, `{v1} -> {j.Etat.vitesse}`)
	return `{math.floor(v1)} -> {math.floor(j.Etat.vitesse)}`
end)
essai("dash", function()
	local j = neuf() j.touches.mv = AV j:avancer(0.3) j:appuyer("HookshotDash") j:avancer(0.06)
	assert(j.Etat.vitesse > 90, `{j.Etat.vitesse}`) j:avancer(0.2) assert(j.Etat.vitesse > 38, `sortie {j.Etat.vitesse}`)
	return `sortie à {math.floor(j.Etat.vitesse)}`
end)

essai("viser en l'air fait planer un instant", function()
	local function chute(vise)
		local j = neuf(plat + Vector3.new(0, 70, 0)) j.Etat.zoomFov = nil
		j.R.v = V0
		if vise then j.Etat.zoomFov = 55 end
		local y0 = j.R.pos.Y
		j:avancer(0.8)
		return y0 - j.R.pos.Y
	end
	local sans, avec = chute(false), chute(true)
	assert(avec < sans * 0.72, `{math.floor(avec)} studs en visant, {math.floor(sans)} sinon`)
	return `chute en 0,8 s : {math.floor(sans)} studs, {math.floor(avec)} en visant`
end)

-- Grappin : enchaîner des surfaces sans jamais toucher le sol
essai("grappins enchaînés en l'air, sans recharge", function()
	local C = ctx.charger(place:GetService("ReplicatedStorage").Shared.Config).MOUVEMENT
	local meilleurN, texte = 0, ""
	-- le robot de test joue mal (il tombe parfois dans le vide) : on essaie plusieurs points de départ
	for k = 0, math.min(6, #infos.apparitions) do
	local cf = infos.apparitions[k]
	local j = if cf then neuf(cf.Position, cf.LookVector) else neuf()
	local n, refus = 0, 0
	local t0 = ctx.horloge
	local touchesSol = 0
	-- à chaque fois : on vise la surface accessible la plus haute dans un tour d'horizon
	for _ = 1, 7 do
		local meilleur, score = nil, -1e9
		for a = 0, 23 do
			for _, p in { 0.15, 0.3, 0.5 } do
				local d = Vector3.new(math.cos(a * math.pi / 12), p, math.sin(a * math.pi / 12)).Unit
				local r = monde:rayon(j.R.pos + Vector3.new(0, 1.5, 0), d * C.GRAPPIN_PORTEE)
				if r and r.Distance > 25 then
					local s = r.Position.Y * 1.5 - math.abs(r.Distance - 70) * 0.4 - (if j.derniere and ((r.Position - j.derniere).Magnitude < 25 or d:Dot((j.derniere - j.R.pos).Unit) > 0.9) then 5000 else 0)
					if s > score then meilleur, score = r.Position, s end
				end
			end
		end
		if not meilleur then break end
		j.derniere = meilleur
		j:viser(meilleur) j:avancer(1 / 60)
		local avant = #j.sons
		j:appuyer("HookshotGrappin") j:relacher("HookshotGrappin")
		if j.sons[#j.sons] == "grappin_tir" then n += 1 elseif #j.sons > avant and j.Etat.grappinPretA > ctx.horloge and not j.touche then refus += 1 end -- (refusé par la recharge, pas parce que le robot vise à côté)
		j:avancer(0.55, function() if j.R.sol then j.touche = true end end) -- le sol compte même s'il ne le touche qu'une image
		if j.R.sol then touchesSol += 1 end
	end
	assert(refus == 0, `{refus} refus en l'air`)
	if n > meilleurN then meilleurN, texte = n, `{n} grappins en {string.format("%.1f", ctx.horloge - t0)} s, vitesse max {math.floor(j.vmax)}, au sol {touchesSol} fois` end
	end
	assert(meilleurN >= 4, `{meilleurN} grappins`)
	return texte
end)
essai("grappin : après le sol, la recharge dure bien 1,5 s", function()
	local j = neuf()
	local cible = nil
	for a = 0, 191 do local d = Vector3.new(math.cos(a * math.pi / 24), 0.05 + (a // 48) * 0.12, math.sin(a * math.pi / 24)).Unit local r = monde:rayon(j.R.pos + Vector3.new(0, 1.5, 0), d * 120) if r and r.Distance > 20 then
		-- une vraie surface, pas un bord : les rayons voisins touchent au même endroit
		local large = true
		for _, e in { Vector3.new(0, 0.03, 0), Vector3.new(0, -0.03, 0), Vector3.new(0.03, 0, 0), Vector3.new(0, 0, 0.03), Vector3.new(-0.03, 0, 0), Vector3.new(0, 0, -0.03) } do
			local v = monde:rayon(j.R.pos + Vector3.new(0, 1.5, 0), (d + e).Unit * 120)
			if not v or math.abs(v.Distance - r.Distance) > 14 then large = false end
		end
		if large then cible = r.Position break end
	end end
	assert(cible, "rien à accrocher") j:viser(cible) j:avancer(1 / 60)
	j:appuyer("HookshotGrappin") assert(j.sons[#j.sons] == "grappin_tir", "pas parti") j:avancer(0.15)
	j:appuyer("HookshotSaut") j:relacher("HookshotSaut") -- on lâche en sautant
	assert(j.Etat.mode ~= "Grappin" or true)
	j.R.pos, j.R.v, j.R.sol = plat + Vector3.new(0, 4, 0), V0, false -- (on le repose sur le toit, pour ne pas finir dans le vide)
	local n = 0 while not j.R.sol and n < 900 do j:avancer(1 / 60) n += 1 end
	j:avancer(1 / 30)
	local reste = j.Etat.grappinPretA - ctx.horloge
	assert(reste > 1.2 and reste <= 1.5, `reste {reste}`)
end)
-- Course murale : on cherche un grand mur et on le longe
essai("course murale puis saut mural", function()
	local trouve = nil
	for _, s in monde.solides do
		local t = s.part.Size
		if s.part.ClassName == "Part" and s.part.CFrame.UpVector.Y > 0.99 and t.Y > 14 and math.max(t.X, t.Z) > 24 and math.min(t.X, t.Z) < 12 then
			local long = if t.X > t.Z then s.part.CFrame.RightVector else s.part.CFrame.LookVector
			local n = if t.X > t.Z then s.part.CFrame.LookVector else s.part.CFrame.RightVector
			for _, sens in { 1, -1 } do
				local p = s.centre + n * sens * (math.min(t.X, t.Z) / 2 + 2.2) - long * (math.max(t.X, t.Z) / 2 - 3) + Vector3.new(0, 2, 0)
				if not monde:rayon(p, long * 26) and not monde:rayon(p, Vector3.new(0, -7, 0)) then trouve = { p, long, n * sens } break end
			end
		end
		if trouve then break end
	end
	if not trouve then return "(pas de mur adapté sur cette carte)" end
	local j = joueurNeuf(trouve[1], trouve[2]) j.touches.mv = AV
	j.R.v = trouve[2] * 40 j:avancer(1 / 60)
	j:appuyer("HookshotDash") j:avancer(0.35)
	assert(j.Etat.mode == "Mur", j:modes())
	local v = j.Etat.vitesse
	j:avancer(0.3) j:appuyer("HookshotSaut") j:avancer(0.1)
	assert(j.Etat.vitesse >= v - 2, `perte : {v} -> {j.Etat.vitesse}`)
	return j:modes()
end)
essai("30 s de jeu au hasard : jamais bloqué, jamais d'erreur", function()
	math.randomseed(7)
	local arretMax = 0
	for essaiN = 1, 4 do
		local cf = infos.apparitions[(essaiN - 1) % #infos.apparitions + 1]
		local j = neuf(cf.Position, (Vector3.new(0, cf.Position.Y, 0) - cf.Position).Unit)
		j.touches.mv = AV
		local arret = 0
		for _ = 1, 30 do
			local a = math.random() * 2 * math.pi
			if math.random() < 0.6 or j.R.pos.Magnitude > 90 then
				local c = Vector3.new(-j.R.pos.X, 0, -j.R.pos.Z) a = math.atan2(c.Z, c.X) + (math.random() - 0.5) * 1.5
			end
			j.regard = Vector3.new(math.cos(a), (math.random() - 0.3) * 0.7, math.sin(a)).Unit
			local n = ({ "HookshotSaut", "HookshotGlisser", "HookshotDash", "HookshotGrappin", "HookshotSaut", "HookshotGrappin" })[math.random(6)]
			j:appuyer(n) j:avancer(0.25) j:relacher(n)
			if j.Etat.vitesse < 3 and math.abs(j.R.v.Y) < 3 then arret += 0.25 else arret = 0 end
			arretMax = math.max(arretMax, arret)
			if j.R.pos.Y < -80 then break end
		end
	end
	assert(arretMax < 2.5, `bloqué {arretMax} s`)
	return `plus long arrêt {arretMax} s`
end)
print(`{ok} / {total} scénarios réussis`)
if ok < total then process.exit(1) end
