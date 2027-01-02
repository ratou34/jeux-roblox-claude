-- 🎯 Vérifie le tir : le recul revient, la visée ne se décale jamais, les balles touchent.
--   lune run tests/tir.luau build/Hookshot.rbxlx [images par seconde] [recul|cible|cible1|cible2|cible3]   (sans rien : tout)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Faux = require("./faux_roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local ips = tonumber(process.args[2] or "60")
local dt = 1 / ips
local F = Faux.creer(process.args[1])
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(7)
local Etat = F.requerirClient(F.client.Etat)
local Armes = F.requerirClient(RS.Shared.Armes)
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local cam = WS.CurrentCamera
F.cameraLibre = true
-- plus aucun bot ne bouge ni ne tire : ce sont des cibles
local perso = F.joueur.Character
local function deg(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end
-- une roquette de bot qui explose tout près secoue l'écran, c'est voulu : on refait alors la mesure
local explosion = -99
RS.Remotes.Explosion.OnClientEvent:Connect(function(centre, rayon) if (cam.CFrame.Position - centre).Magnitude < rayon * 5 then explosion = F.horloge end end)
local function mesurer(code, nom, vise, essai)
	local debut = F.horloge
	F.action("HookshotArme", true, code) F.avancer(0.6)
	perso.Humanoid.Health = 100
	F.action("HookshotVisee", vise) F.avancer(0.5, dt)
	local avant = cam.CFrame.LookVector
	local pire = 0
	F.souris = true
	for _ = 1, 2.5 * ips do -- (moins d'un chargeur : la recharge a sa propre petite secousse)
		if not Armes.liste[nom].auto then F.action("HookshotTir", false) F.action("HookshotTir", true) else F.action("HookshotTir", true) end
		F.avancer(dt, dt)
		pire = math.max(pire, deg(avant, cam.CFrame.LookVector))
	end
	F.action("HookshotTir", false) F.souris = false
	F.avancer(1, dt)
	local reste = deg(avant, cam.CFrame.LookVector)
	F.action("HookshotVisee", false) F.avancer(2.5)
	if nom ~= "Comete" and explosion > debut and (essai or 1) < 5 then return mesurer(code, nom, vise, (essai or 1) + 1) end
	verifier(reste < 0.25 and pire < 3.2, string.format("%s %s à %d images/s : écart maximum %.2f°, une seconde après %.2f°", nom, if vise then "en visant" else "à la hanche", ips, pire, reste))
end
local partie = process.args[3]
if not partie or partie == "recul" then
for code, nom in { One = "Pulsar", Two = "Eventail", Three = "Comete", Four = "Aiguille" } do
	mesurer(code, nom, false) mesurer(code, nom, true)
end
-- une explosion et des dégâts ne déplacent pas la visée
local avant = cam.CFrame.LookVector
RS.Remotes.Explosion:FireAllClients(cam.CFrame.Position + V.new(0, 0, 8), 14, "Standard")
for _ = 1, 5 do RS.Remotes.Degats:FireClient(F.joueur, V.new(0, 0, 0), 20) F.avancer(0.1, dt) end
F.avancer(1, dt)
verifier(deg(avant, cam.CFrame.LookVector) < 0.2, string.format("explosion et dégâts : visée décalée de %.2f°", deg(avant, cam.CFrame.LookVector)))
end
if partie ~= "recul" then
-- toucher un ennemi qui court : on vise à côté de lui, de quelques studs (comme en vrai)
F.cameraLibre = false
local function cibler(code, nom, decalage)
	F.action("HookshotArme", true, code) F.avancer(0.6)
	F.action("HookshotVisee", true) F.avancer(0.4)
	local tirs, touches, loin, autres, tournes = 0, 0, 0, 0, 0
	local M = F.requerirClient(F.client.Etat)
	for _ = 1, 40 do
		perso.Humanoid.Health = 100
		local oeil = perso.Head.Position
		local but, d = nil, 1e9
		for _, b in Combattants.bots() do
			local p = Combattants.personnage(b)
			if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") then
				local v = p.HumanoidRootPart.Position - oeil
				if v.Magnitude < d and v.Magnitude > 8 and not F.murs(oeil, v) then but, d = p, v.Magnitude end
			end
		end
		if not but then -- personne en vue : on amène un bot à un endroit visible
			for _ = 1, 60 do
				local a, l = math.random() * 2 * math.pi, 40 + math.random() * 90
				local sol = WS:Raycast(oeil + V.new(math.cos(a) * l, 30, math.sin(a) * l), V.new(0, -140, 0), { FilterDescendantsInstances = { WS.Arene }, FilterType = "Include" })
				local q = sol and sol.Position + V.new(0, 3, 0)
				if q and not F.murs(oeil, q - oeil) then
					for _, b in Combattants.bots() do
						local p = Combattants.personnage(b)
						if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") then p:PivotTo(CF.new(q.X, q.Y, q.Z)) but = p d = (q - oeil).Magnitude F.avancer(0.2) break end
					end
					break
				end
			end
		end
		if but then -- pas pendant un bond au grappin : le tir part une image plus tard, la cible est déjà loin
			local x = but.HumanoidRootPart.Position
			F.avancer(dt, dt)
			if (but.HumanoidRootPart.Position - x).Magnitude > 50 * dt or but.Humanoid.Health <= 0 then but = nil end
		end
		if but then
			-- le bot bouge pendant l'image où l'on tourne la tête : on vise là où il sera (à l'écran, un joueur le voit déjà là)
			local p0 = but.HumanoidRootPart.Position
			F.avancer(dt, dt)
			local p1 = but.HumanoidRootPart.Position
			oeil = perso.Head.Position
			local v = p1 + (p1 - p0) - oeil
			local cote = v:Cross(V.new(0, 1, 0)).Unit -- bien perpendiculaire, même si la cible est très haut
			local vers = v + cote * decalage
			F.regard = CF.Angles(0, math.atan2(-vers.X, -vers.Z), 0) * CF.Angles(math.asin(vers.Unit.Y), 0, 0)
			F.avancer(dt, dt)
			local vie = but.Humanoid.Health
			local vies = {}
			for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p then vies[b.Name] = p.Humanoid.Health end end
			local m = M.munitions[nom]
			F.souris = true F.action("HookshotTir", true)
			-- à quelle distance du milieu du corps la balle est-elle vraiment passée ? (le bot peut avoir tourné entre-temps)
			local ecart, cache = 0, false
			for _ = 1, 2 do
				local x0 = but.HumanoidRootPart.Position
				local avantTir = M.munitions[nom]
				F.avancer(dt, dt)
				if M.munitions[nom] < avantTir then
					local rayon = M.regard or cam.CFrame
					for _, x in { x0, but.HumanoidRootPart.Position } do
						local w = x - rayon.Position
						local visible = false -- caché derrière un mur, il ne doit justement pas être touché
						for _, h in { 0.6, 1.5, -0.6, -1.8 } do visible = visible or not F.murs(rayon.Position, w + V.new(0, h, 0)) end
						cache = cache or not visible
						ecart = math.max(ecart, (w - rayon.LookVector * w:Dot(rayon.LookVector)).Magnitude)
					end
				end
			end
			F.action("HookshotTir", false) F.souris = false
			if M.munitions[nom] < m and decalage < 5 and (cache or ecart > decalage + 0.15) then
				tournes += 1 -- ce tir ne dit rien sur le rattrapage
				but.Humanoid.Health = 100
			elseif M.munitions[nom] < m then
				tirs += 1 loin += d
				if but.Humanoid.Health < vie then
					touches += 1
				else -- la balle a pu toucher un autre bot, passé devant
					local autre, mur = nil, WS:Raycast(cam.CFrame.Position, vers)
					for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p and p ~= but and p.Humanoid.Health < (vies[b.Name] or 0) then autre = p.Name end end
					if autre then touches += 1 autres += 1 end
					if decalage < 5 and not autre then print(string.format("    raté à %.2f stud : cible", ecart), but.Name, but.Humanoid.Health, "distance", d, "bouclier", but:FindFirstChildOfClass("ForceField") ~= nil, "sur la ligne", mur and mur.Instance:GetFullName(), mur and mur.Distance) end
				end
				but.Humanoid.Health = 100
			end
		end
		F.avancer(if nom == "Aiguille" then 0.9 else 0.35)
		if M.munitions[nom] <= 1 then F.action("HookshotRecharge", true) F.avancer(2.6) end
	end
	F.action("HookshotVisee", false)
	-- quand on vise loin de la cible, une balle prise par un autre bot n'est pas un rattrapage
	return if tirs < 8 then (if decalage < 5 then 0 else 1) else (if decalage < 5 then touches else touches - autres) / tirs, string.format("%s, visée à %.1f stud du milieu du corps : %d touches sur %d tirs (dont %d sur un autre bot ; %d tirs écartés : mal visés ou ennemi caché ; distance moyenne %.0f)", nom, decalage, touches, tirs, autres, tournes, loin / math.max(1, tirs))
end
-- Les bots tournent au hasard : on ne compte que les tirs passés aussi près que prévu. Ceux-là doivent toucher.
for k, e in { { "One", "Pulsar", 1.7, 0.9 }, { "Four", "Aiguille", 1.5, 0.9 }, { "One", "Pulsar", 6, -0.1 } } do
	if partie and partie ~= "cible" and partie ~= `cible{k}` then continue end
	local part, texte = cibler(e[1], e[2], e[3])
	verifier(if e[4] < 0 then part < 0.1 else part >= e[4], texte)
end
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else rate .. " problèmes")
if rate > 0 then process.exit(1) end
