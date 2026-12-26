-- 📱 GRAPPIN MALIN et ESCALADE au doigt, dans une vraie carte : depuis plein d'endroits au sol, en regardant droit devant,
-- un appui sur GRAPPIN nous pose-t-il debout sur le toit montré ? Et en courant contre un mur, arrive-t-on en haut ?
--   lune run tests/toits_doigt.luau build/Hookshot.rbxlx [carte ou arène de duel] [nombre d'endroits]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Sim = require("./simulateur")
local Vector3 = roblox.Vector3
local place = Sim.place(process.args[1])
local ws = place:GetService("Workspace")
local ctx = Sim.serveur(place)
local nom = process.args[2] or "Neon"
local serveur = place:GetService("ServerScriptService").Serveur
local infos
if table.find(ctx.charger(place:GetService("ReplicatedStorage").Shared.ArenesDuel).ORDRE, nom) then
	-- une arène de duel : posée au milieu du monde
	local a = ctx.charger(serveur.ChantierDuel).construire(nom, 1, ws)
	a.dossier.Name = "Arene"
	infos = { apparitions = {} }
	for _, c in a.departs do for _, cf in c do table.insert(infos.apparitions, cf) end end
	infos.centre, infos.demi = a.centre, a.demi
else
	infos = ctx.charger(serveur.Arene).charger(nom)
end
local C = ctx.charger(place:GetService("ReplicatedStorage").Shared.Config).MOUVEMENT
local solides, limites = {}, {}
for _, d in ws:FindFirstChild("Arene"):GetDescendants() do
	if d:IsA("BasePart") and d.CanCollide then
		if d.CanQuery then table.insert(solides, d) elseif d.Name == "Limite" then table.insert(limites, d) end
	end
end
local monde = Sim.monde(solides)
monde.gravite = ws.Gravity
local joueurNeuf = require("./joueur_simule")(place, ctx, monde)
local function dehors(p)
	for _, m in limites do
		local l, t = m.CFrame:PointToObjectSpace(p), m.Size / 2
		if math.abs(l.X) < t.X and math.abs(l.Y) < t.Y and math.abs(l.Z) < t.Z then return true end
	end
	return false
end
-- des endroits au sol, autour des apparitions
local alea = 7
local function hasard() alea = (alea * 16807) % 2147483647 return alea / 2147483647 end
local endroits = {}
local voulus = tonumber(process.args[3]) or 40
for _ = 1, 4000 do
	if #endroits >= voulus then break end
	local a = infos.apparitions[1 + math.floor(hasard() * #infos.apparitions)].Position
	local p = Vector3.new(a.X * (hasard() * 2 - 1), a.Y, a.Z * (hasard() * 2 - 1))
	if infos.centre then p = infos.centre + Vector3.new(infos.demi.X * (hasard() * 1.9 - 0.95), a.Y - infos.centre.Y, infos.demi.Y * (hasard() * 1.9 - 0.95)) end
	local sol = monde:rayon(p + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
	if sol and sol.Normal.Y > 0.95 and not dehors(p) and not monde:rayon(sol.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, 6, 0)) then
		local libre = true
		for k = 0, 7 do if monde:rayon(sol.Position + Vector3.new(0, 2, 0), Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4)) * 3) then libre = false end end
		if libre then table.insert(endroits, { sol.Position + Vector3.new(0, 3, 0), hasard() * 2 * math.pi }) end
	end
end
local detail = process.env.DETAIL
local montres, poses, temps, vmax, rates, hautMoyen = 0, 0, 0, 0, 0, 0
for _, e in endroits do
	local regard = Vector3.new(math.cos(e[2]), -0.03, math.sin(e[2])).Unit
	local j = joueurNeuf(e[1], regard, "Tactile")
	j:avancer(0.6)
	local cible = j.Etat.cibleGrappin
	if j.Etat.cibleGrappinToit then
		montres += 1
		hautMoyen += cible.Y - (j.R.pos.Y - 3)
		if hasard() < 0.7 then j.touches.mv = Vector3.new(0, 0, -1) end -- (souvent, on court en même temps)
		j.Etat.commandes.HookshotGrappin(true) j.Etat.commandes.HookshotGrappin(false)
		local t, arrive = 0, nil
		while t < 3 do
			j:avancer(1 / 60) t += 1 / 60
			if j.Etat.mode == "Grappin" or j.Etat.mode == "Escalade" then vmax = math.max(vmax, j.R.v.Magnitude) end
			if j.R.sol and t > 0.15 and j.Etat.mode == "Sol" then arrive = j.R.pos break end
		end
		if arrive and arrive.Y - 3 > cible.Y - 1.2 and arrive.Y - 3 < cible.Y + 4.6 and not dehors(arrive) then poses += 1 temps += t
		elseif detail then print("  raté", e[1], "->", cible, "arrivé", arrive, j:modes()) end
	end
end
print(string.format("%s : %d toits montrés sur %d endroits (%.0f studs de haut en moyenne), %d arrivés debout, %.2f s, vitesse au plus %.0f", nom, montres, #endroits, hautMoyen / math.max(1, montres), poses, temps / math.max(1, poses), vmax))
-- grimper : chaque mur assez grand touché en regardant devant soi
local essais, hauts, vy, duree, clavier, coince = 0, 0, 0, 0, 0, 0
for _, e in endroits do
	local d = Vector3.new(math.cos(e[2]), 0, math.sin(e[2]))
	local mur = monde:rayon(e[1], d * 90)
	if mur and math.abs(mur.Normal.Y) < 0.1 and (-mur.Normal):Dot(d) > 0.5 then
		local n = mur.Normal
		local pied = mur.Position + n * 4
		local sol = monde:rayon(pied, Vector3.new(0, -5, 0))
		local sommet = nil
		for h = 3, 60, 3 do
			if not monde:rayon(pied + Vector3.new(0, h, 0), -n * 8) then
				local s = monde:rayon(mur.Position - n * 1.4 + Vector3.new(0, h, 0), Vector3.new(0, -3.4, 0))
				if s and s.Normal.Y > 0.9 then sommet = s.Position end
				break
			end
		end
		if sol and sommet and sommet.Y > sol.Position.Y + 9 and not dehors(sommet + Vector3.new(0, 3, 0) - n) and not dehors(sommet + Vector3.new(0, 3, 0)) and not monde:rayon(sommet + Vector3.new(0, 0.3, 0), Vector3.new(0, 6, 0)) and not monde:rayon(pied, Vector3.new(0, sommet.Y + 6 - pied.Y, 0)) then
			essais += 1
			local j = joueurNeuf(sol.Position + Vector3.new(0, 3, 0), -n, "Tactile")
			j:avancer(0.2)
			j.touches.mv = Vector3.new(0, 0, -1)
			local t, bien = 0, false
			while t < 4 do
				j:avancer(1 / 60) t += 1 / 60
				if j.Etat.mode == "Escalade" then vy = math.max(vy, j.R.v.Y) end
				if j.R.pos.Y - 3 > sommet.Y - 0.6 and t > 0.3 then bien = true break end
			end
			-- au clavier, rien n'a changé : on ne grimpe pas, et pas de toit montré ; au doigt, on peut lâcher ou sauter en route
			if essais <= 8 then
				local c = joueurNeuf(sol.Position + Vector3.new(0, 3, 0), -n, "Clavier")
				c.touches.mv = Vector3.new(0, 0, -1)
				c:avancer(1)
				if (c.R.pos.Y > sol.Position.Y + 6 and not table.find(c.sons, "trampoline")) or c.Etat.cibleGrappinToit then clavier += 1 end
				local l = joueurNeuf(sol.Position + Vector3.new(0, 3, 0), -n, "Tactile")
				l.touches.mv = Vector3.new(0, 0, -1)
				local w = 0
				while l.Etat.mode ~= "Escalade" and w < 60 do l:avancer(1 / 60) w += 1 end
				l:avancer(0.1)
				if l.Etat.mode == "Escalade" and sommet.Y > sol.Position.Y + 14 then
					local avant = (l.R.pos - mur.Position):Dot(n)
					if essais % 2 == 0 then
						l.touches.mv = Vector3.new(0, 0, 0)
						l:avancer(1)
						if not l.R.sol and l.R.v.Y > -5 then coince += 1 end
					else
						l.Etat.commandes.HookshotSaut(true) l.Etat.commandes.HookshotSaut(false)
						l:avancer(0.25)
						if (l.R.pos - mur.Position):Dot(n) < avant + 2 and l.R.pos.Y < sommet.Y then coince += 1 end
					end
				end
			end
			if bien then hauts += 1 duree += t elseif detail then print("  mur raté", sol.Position, "haut", sommet.Y - sol.Position.Y, "arrivé", j.R.pos, j:modes()) end
		end
	end
end
print(string.format("%s : %d murs montés jusqu'en haut sur %d, %.2f s, monte à %.0f studs/s au plus", nom, hauts, essais, duree / math.max(1, hauts), vy))
print(`au clavier, {clavier} montées (il n'en faut aucune) ; au doigt, {coince} fois coincé en lâchant ou en sautant`)
local bien = clavier == 0 and coince == 0 and montres >= #endroits * 0.3 and poses >= montres * 0.95 and vmax <= C.GRAPPIN_VITESSE_MAX + 12 and hauts >= essais - math.max(1, essais * 0.15)
print(if bien then "OK" else "❌")
if not bien then process.exit(1) end
