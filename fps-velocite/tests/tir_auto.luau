-- 📱 LE TIR AUTOMATIQUE AU DOIGT, avec un pouce qui tremble et réagit en retard, contre un adversaire qui bouge.
--   lune run tests/tir_auto.luau build/Hookshot.rbxlx
-- Pour chaque arme : le temps avant le premier tir, la part du temps où l'arme tire, les balles qui touchent.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local F = require("./faux_roblox").creer(process.args[1])
local V, CF, E = roblox.Vector3, roblox.CFrame, roblox.Enum
local mesurer = process.env.MESURE == "1" -- montre les chiffres sans rien exiger
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok and not mesurer then rate += 1 end end
local uis = F.service("UserInputService")
F.donnees[uis].extra.TouchEnabled, F.donnees[uis].extra.KeyboardEnabled, F.donnees[uis].extra.MouseEnabled = true, false, false
F.taille = roblox.Vector2.new(844, 390)
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(3) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(6)
local perso = F.joueur.Character
perso.Humanoid.MaxHealth = 1e6 perso.Humanoid.Health = 1e6
local Etat, Reglages = F.requerirClient(F.client.Etat), F.requerirClient(F.client.Reglages)
local Combattants = F.requerirClient(RS.Shared.Combattants)
local Visee = F.requerirClient(F.client.ViseeAir)
local Armes = F.requerirClient(RS.Shared.Armes)
Reglages.changer("tirAuto", true)
F.cameraLibre = false
local touches = 0
RS.Remotes.Touche.OnClientEvent:Connect(function() touches += 1 end)
local function angles(d) return math.atan2(-d.X, -d.Z), math.asin(math.clamp(d.Y, -1, 1)) end

-- un adversaire qui va et vient à `vite` studs/s à `loin` studs ; le pouce le suit avec 0,2 s de retard et tremble
local function duel(nom, loin, vite, duree, graine)
	math.randomseed(graine)
	if Etat.arme ~= nom then Etat.commandes["Arme" .. table.find(Armes.ORDRE, nom)](true) F.avancer(0.5) end
	F.dire(F.joueur, RS.Remotes.Recharger) F.avancer(2.6)
	Etat.commandes.HookshotVisee(nom == "Aiguille")
	-- une place dégagée d'où l'adversaire se voit sur tout son trajet
	local oeil, bot, centre, cote = nil, nil, nil, nil
	for _ = 1, 60 do
		oeil = perso.Head.Position
		for _, b in Combattants.bots() do
			local p = Combattants.personnage(b)
			if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") then bot = p break end
		end
		if bot then
			for k = 0, 47 do
				local a = k / 48 * 2 * math.pi
				local r = V.new(math.cos(a), 0, math.sin(a))
				local cc = V.new(-r.Z, 0, r.X)
				-- (posé sur le sol, comme en vrai : le centre du corps à 3 studs)
				local bas = 0
				while bas < 11 and not F.murs(oeil + r * loin, V.new(0, -bas - 0.2, 0)) do bas += 0.2 end
				r += V.new(0, (3 - bas) / loin, 0)
				local libre = true
				for d = -7, 7 do libre = libre and not F.murs(oeil, r * loin + cc * d) end
				if bas < 11 and bas > 1 and libre
					and F.murs(oeil + r * loin + cc * 6.5, V.new(0, -4, 0)) and F.murs(oeil + r * loin - cc * 6.5, V.new(0, -4, 0)) then centre, cote = oeil + r * loin, cc break end
			end
		end
		if centre then break end
		-- pas de place ici : on essaie d'où est un autre bot
		local ailleurs = Combattants.personnage(Combattants.bots()[math.random(#Combattants.bots())])
		if ailleurs and ailleurs.Humanoid.Health > 0 then perso:PivotTo(ailleurs:GetPivot()) end
		F.avancer(0.3)
	end
	if not centre then return nil end
	local dt = 1 / 60
	-- (les explosions des autres bots le pousseraient : le serveur refuserait alors des tirs partis d'ailleurs)
	local place = CF.new(oeil - perso.Head.Position) * perso:GetPivot()
	local pos, sens = 0, 1
	local depart = (centre - oeil).Unit -- (pas CFrame.lookAt : celui de Lune se trompe de côté selon la direction)
	local lacet, tangage = angles(depart)
	lacet += math.rad(14) -- le pouce arrive sur lui
	local vus, tremble, t, premier, tirs, n = {}, V.zero, 0, nil, 0, Etat.munitions[nom]
	local surLui, actifs, avantTouches = 0, 0, touches
	while t < duree do
		pos += sens * vite * dt
		if math.abs(pos) > 6 or math.random() < 0.012 then sens = if pos > 0 then -1 else 1 end
		local but = centre + cote * pos
		bot.Humanoid.MaxHealth, bot.Humanoid.Health = 1e6, 1e6
		perso:PivotTo(place) perso.HumanoidRootPart.AssemblyLinearVelocity = V.zero
		bot:PivotTo(CF.new(but))
		for _, p in bot:GetDescendants() do if p:IsA("BasePart") then p.AssemblyLinearVelocity = cote * (sens * vite) end end
		-- le pouce : il corrige ce qu'il a vu il y a 0,2 s, et tremble d'environ 2 degrés
		local bl, bt = angles((bot.HumanoidRootPart.Position - oeil).Unit)
		table.insert(vus, { (bl - lacet + math.pi) % (2 * math.pi) - math.pi, bt - tangage })
		tremble = tremble * 0.94 + V.new(math.random() - 0.5, math.random() - 0.5, 0) * 0.0165
		local vu = vus[#vus - 12]
		if vu then lacet += (vu[1] * 3.2 * dt) * Etat.freinVisee tangage += (vu[2] * 3.2 * dt) * Etat.freinVisee end
		lacet += tremble.X * dt * 9 tangage += tremble.Y * dt * 9
		local cf = CF.new(oeil) * CF.Angles(0, lacet, 0) * CF.Angles(tangage, 0, 0)
		Etat.mode = "Sol"
		cf = Visee.corriger(cf, oeil, dt, true)
		lacet, tangage = angles(cf.LookVector)
		F.regard = CF.Angles(0, lacet, 0) * CF.Angles(tangage, 0, 0)
		F.avancer(dt, dt) t += dt
		local m = Etat.munitions[nom]
		if m < n then tirs += n - m premier = premier or t end
		n = m
	end
	Etat.commandes.HookshotVisee(false)
	F.avancer(0.6)
	return { premier = premier or duree, tirs = tirs / duree, touches = (touches - avantTouches) / duree, precision = if tirs > 0 then (touches - avantTouches) / tirs else 0 }
end

-- (arme, distance, vitesse de l'adversaire, balles par seconde qui touchent, au moins)
for _, e in { { "Pulsar", 30, 24, 2.5 }, { "Pulsar", 60, 30, 2.5 }, { "Eventail", 20, 22, 0.5 }, { "Comete", 45, 22, 0.25 }, { "Aiguille", 70, 24, 0.4 } } do
	local s, k = { premier = 0, tirs = 0, touches = 0, precision = 0 }, 0
	for g = 1, 2 do
		local r = duel(e[1], e[2], e[3], 3.2, g)
		if r then k += 1 for c, v in r do s[c] += v end end
	end
	for c in s do s[c] /= math.max(1, k) end
	verifier(k > 0 and s.touches >= e[4], string.format("%-8s à %d studs : 1er tir %.2f s, %.1f tirs/s, %.2f touches/s, précision %d %%", e[1], e[2], s.premier, s.tirs, s.touches, s.precision * 100))
end
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
-- personne en vue : l'arme à moitié vide se recharge toute seule ; et rien ne part dans le vide
do
	Etat.commandes.Arme1(true) F.avancer(3)
	F.requerirServeur(RS.Shared.Config).BOTS.NOMBRE = 0
	for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p then p:PivotTo(CF.new(0, 5000, 0)) end end
	F.regard = CF.Angles(1.2, 0, 0)
	Etat.munitions.Pulsar = 9
	local mini = 9
	for _ = 1, 40 do for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p then p:PivotTo(CF.new(0, 5000, 0)) end end F.avancer(0.1) mini = math.min(mini, Etat.munitions.Pulsar) end
	verifier(mini == 9 and Etat.munitions.Pulsar == 30, `personne en vue : aucune balle partie, l'arme s'est rechargée ({mini} -> {Etat.munitions.Pulsar})`)
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
