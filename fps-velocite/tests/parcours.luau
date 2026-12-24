-- ⏱️ Les parcours d'entraînement sont-ils faisables ? Un robot joue avec les vrais contrôles : depuis
-- chaque porte, il essaie des enchaînements au hasard jusqu'à atteindre la suivante.
--   lune run tests/parcours.luau build/Hookshot.rbxlx [Parcours] [essais]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Sim = require("./simulateur")
local Vector3 = roblox.Vector3
local place = Sim.place(process.args[1])
local ws = place:GetService("Workspace")
local ctx = Sim.serveur(place)
local collection = ctx.collection

local entree = Sim.signal()
ctx.services.RunService = { Heartbeat = Sim.signal() }
ctx.services.Players = { PlayerRemoving = Sim.signal() }
ctx.cache.Reseau = { Entrainement = { OnServerEvent = entree } }
ctx.cache.Profil, ctx.cache.Combat = {}, {} -- (pas besoin d'eux : on ne finit pas de course, on n'est pas au stand)
local Parcours = ctx.charger(place:GetService("ReplicatedStorage").Shared.Parcours)
local Entrainement = ctx.charger(place:GetService("ServerScriptService").Serveur.Entrainement)
Entrainement.demarrer(function() end)
entree:tirer({ SetAttribute = function() end, GetAttribute = function() end }, "entrer", Parcours.liste[1].id)

local lieu = ws:FindFirstChild("Entrainement")
assert(lieu, "le centre n'est pas construit")
local parts, neons, solides = 0, 0, {}
for _, d in lieu:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
		if d.Material == roblox.Enum.Material.Neon then neons += 1 end
		if d.CanCollide and d.CanQuery then table.insert(solides, d) end
	end
end
print(`centre d'entraînement : {parts} pièces, {neons} néons, {#solides} solides`)

local rates = 0
for i, def in Parcours.liste do
	if process.args[2] and process.args[2] ~= "tous" and process.args[2] ~= def.id then continue end
	local portes = {}
	for _, m in collection:GetTagged("PorteParcours") do
		if m:GetAttribute("Parcours") == def.id then portes[m:GetAttribute("Numero")] = m.PrimaryPart.CFrame.Position end
	end
	assert(#portes >= 4, "pas assez de portes")
	local bas, haut = 1e9, -1e9
	for _, p in portes do bas, haut = math.min(bas, p.X), math.max(haut, p.X) end
	local ici = {}
	for _, p in solides do
		if p.CFrame.Position.X > 4200 + (i - 1) * 620 - 310 and p.CFrame.Position.X < 4200 + (i - 1) * 620 + 310 then table.insert(ici, p) end
	end
	local monde = Sim.monde(ici)
	monde.gravite = Parcours.GRAVITE
	local joueurNeuf = require("./joueur_simule")(place, ctx, monde)
	local grappins = {}
	for _, m in collection:GetTagged("PointGrappin") do table.insert(grappins, m.PrimaryPart.CFrame.Position) end

	print(`{def.nom} : {#portes} portes`)
	local total = 0
	for n = 1, #portes - 1 do
		local a, b = portes[n], portes[n + 1]
		local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local avant = plat.Unit
		local depart = a - Vector3.new(0, 3.4, 0) - (if n == 1 then avant * Parcours.RECUL else Vector3.new(0, 0, 0))
		assert(monde:rayon(depart, Vector3.new(0, -8, 0)), `porte {n} : pas de sol sous le point de retour`)
		math.randomseed(n * 100 + i)
		local meilleur, reussis, proche = nil, 0, 1e9
		local limite = if #portes > 0 and process.args[3] then tonumber(process.args[3]) else 60
		for essai = 1, limite do
			local j = joueurNeuf(depart, avant)
			j.touches.mv = Vector3.new(0, 0, -1)
			-- le « style » de cet essai
			local marge = 1.5 + math.random() * 4 -- saute à combien du bord
			local delai2 = 0.15 + math.random() * 0.5 -- double saut
			local dash = if math.random() < 0.6 then 0.25 + math.random() * 0.9 else 99
			local corde = if math.random() < 0.75 then math.random() * 0.5 else 99
			local lache = 0.35 + math.random() * 1.0
			local cote = (math.random() - 0.5) * 1.1 -- part un peu de biais, vers un mur
			local mur = 0.25 + math.random() * 0.9 -- reste combien de temps sur le mur
			local glisse = math.random() < 0.5
			local t0, passe = ctx.horloge, false
			local tAir, tMur, sauts, avantPos = nil, nil, 0, depart
			local rebond = 0
			local accroche, tCorde = nil, 0
			while ctx.horloge - t0 < 9 do
				local p = j.R.pos
				local vers = b - p
				local platVers = Vector3.new(vers.X, 0, vers.Z)
				if platVers.Magnitude < 0.5 then break end
				local dir = platVers.Unit
				local cotes = Vector3.new(-dir.Z, 0, dir.X)
				if j.Etat.mode == "Grappin" then
					if ctx.horloge - tCorde > lache then j:appuyer("HookshotSaut") j:relacher("HookshotSaut") accroche = nil end
				elseif j.R.sol then
					tAir, tMur, sauts = nil, nil, 0
					local bord = monde:rayon(p + dir * marge, Vector3.new(0, -9, 0)) == nil
					if glisse and j.Etat.mode == "Sol" and j.Etat.vitesse > 25 and math.random() < 0.05 then j:appuyer("HookshotGlisser") end
					if bord then j:appuyer("HookshotSaut") j:relacher("HookshotSaut") sauts = 1 tAir = ctx.horloge end
				elseif j.Etat.mode == "Mur" then
					tMur = tMur or ctx.horloge
					if ctx.horloge - tMur > mur then
						j:appuyer("HookshotSaut") j:relacher("HookshotSaut") tMur = nil rebond += 1 cote = -cote tAir = ctx.horloge sauts = 1
					end
				else
					tMur = nil
					tAir = tAir or ctx.horloge
					local dt = ctx.horloge - tAir
					if sauts == 1 and dt > delai2 then j:appuyer("HookshotSaut") j:relacher("HookshotSaut") sauts = 2 end
					if dt > dash and dt < dash + 0.05 then j:appuyer("HookshotDash") end
					if dt > corde and not accroche then
						local mieux, score = nil, 1e9
						for _, g in grappins do
							local v = g - p
							if v.Magnitude < 95 and v.Magnitude > 14 and v.Unit:Dot(vers.Unit) > 0.2 and (g - b).Magnitude < vers.Magnitude + 20 then
								if v.Magnitude < score then mieux, score = g, v.Magnitude end
							end
						end
						if mieux then
							accroche = mieux
							j.regard = (mieux - (p + Vector3.new(0, 1.5, 0))).Unit
							j:avancer(1 / 60)
							j:appuyer("HookshotGrappin") j:relacher("HookshotGrappin")
							tCorde = ctx.horloge
						end
					end
				end
				-- on regarde vers la porte, un peu de côté tant qu'elle est loin
				local biais = if platVers.Magnitude > 40 then cote else cote * platVers.Magnitude / 120
				j.regard = (dir + cotes * biais + Vector3.new(0, 0.1, 0)).Unit
				j:avancer(1 / 60)
				if Parcours.traverse(avantPos, j.R.pos, b, 0) then passe = true break end
				avantPos = j.R.pos
				proche = math.min(proche, (j.R.pos - b).Magnitude)
				if j.R.pos.Y < math.min(a.Y, b.Y) - 48 then break end
			end
			if passe then
				reussis += 1
				local t = ctx.horloge - t0
				meilleur = math.min(meilleur or 99, t)
				if reussis >= 4 and essai >= 12 then break end
			end
			if essai == limite and not meilleur then rates += 1 end
		end
		total += meilleur or 0
		print(if meilleur then "  ✅" else "  ❌", `porte {n} → {n + 1}`, if meilleur then string.format("%.1f s, %d réussites", meilleur, reussis) else string.format("jamais (au plus près : %.0f studs) écart %.0f, hauteur %+.0f", proche, plat.Magnitude, b.Y - a.Y))
	end
	print(string.format("  meilleur total du robot, arrêté à chaque porte : %.1f s (or %d, argent %d, bronze %d)", total, def.temps[1], def.temps[2], def.temps[3]))
end
print(if rates == 0 then "OK" else `{rates} passages impossibles pour le robot`)
if rates > 0 then process.exit(1) end
