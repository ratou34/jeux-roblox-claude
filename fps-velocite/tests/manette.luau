-- 🎮 La manette : stick plus doux en visant, aide à la visée au sol, vibrations.  lune run tests/manette.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local F = require("./faux_roblox").creer(process.args[1])
local uis = F.donnees[F.service("UserInputService")].extra
uis.GamepadEnabled, uis.KeyboardEnabled = true, false
local moteurs = { Large = 0, Small = 0, appels = 0, maxi = 0 }
F.donnees[F.service("HapticService")].extra = { SetMotor = function(_, _, m, v) moteurs[m.Name] = v moteurs.appels += 1 moteurs.maxi = math.max(moteurs.maxi, v) end }
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
F.cameraLibre = true
local Etat, Reglages, Visee = F.requerirClient(F.client.Etat), F.requerirClient(F.client.Reglages), F.requerirClient(F.client.ViseeAir)
local Combattants = F.requerirServeur(RS.Shared.Combattants)
verifier(F.requerirClient(F.client.Entrees).genre() == "Manette", "on joue à la manette")

print("Le stick")
local function tourner(aide) -- combien de degrés en une demi-seconde, à 2° par image
	Reglages.valeurs.aideManette, Reglages.valeurs.aideAir = aide == true, aide == true
	local function lacet() local l = Etat.regard.LookVector return math.deg(math.atan2(-l.X, -l.Z)) end
	F.avancer(1 / 60, 1 / 60) F.souris2 = { math.rad(2), 0 }
	local total, avant = 0, lacet()
	for _ = 1, 30 do F.avancer(1 / 60, 1 / 60) local n = lacet() total += (n - avant + 180) % 360 - 180 avant = n end
	F.souris2 = nil F.avancer(0.1)
	return total
end
local normal = tourner()
verifier(math.abs(normal - 60) < 4, string.format("sans viser : %.0f° (attendu : 60)", normal))
Reglages.valeurs.sensibilite = 1.5
local vif = tourner() Reglages.valeurs.sensibilite = 1
verifier(math.abs(vif / normal - 1.5) < 0.08, string.format("le réglage de sensibilité compte aussi à la manette : %.0f°", vif))
Etat.commandes.HookshotVisee(true) F.avancer(1)
local prevu = math.tan(math.rad(Etat.zoomFov / 2)) / math.tan(math.rad(Reglages.valeurs.fov / 2))
local vise = tourner() Etat.commandes.HookshotVisee(false) F.avancer(0.5)
verifier(math.abs(vise / normal - prevu) < 0.06, string.format("en visant, le stick est plus doux : %.0f°", vise))

print("L'aide au sol")
local bot, c, cote, recul
local function chercher()
	for _, b in Combattants.bots() do
		local p = Combattants.personnage(b)
		if p and p.Humanoid.Health > 0 then
			local ici = p.HumanoidRootPart.CFrame.Position
			for k = 0, 23 do
				local a = k / 24 * 2 * math.pi
				local r = V.new(math.cos(a), 0.05, math.sin(a)) * 40
				local cc = r:Cross(V.new(0, 1, 0)).Unit
				if not F.murs(ici + r, r * -1) and not F.murs(ici + r - cc * 6, r * -1 + cc * 6) and not F.murs(ici + r + cc * 6, r * -1 - cc * 6) then
					bot, c, recul, cote = p, ici, r, cc
					return true
				end
			end
		end
	end
	return false
end
-- on se déplace de côté à 20 studs/s devant une cible. Le « joueur » la suit au stick, avec 0,2 s de réaction.
-- Rend l'écart moyen avec la cible, et de combien la visée a tourné.
local function derive(aide, actif, decalage, bouge)
	F.avancer(0.2)
	for _ = 1, 60 do if chercher() then break end F.avancer(0.25) end
	assert(c, "aucune cible dégagée")
	Etat.mode, Etat.zoomFov, Reglages.valeurs.aideManette = "Sol", 55, aide
	local oeil = c + recul
	Visee.corriger(CF.new(oeil), oeil, 0)
	local d = (c - oeil).Unit
	local cf = CF.new(oeil) * CF.Angles(0, math.atan2(-d.X, -d.Z) + math.rad(decalage), 0) * CF.Angles(math.asin(d.Y), 0, 0)
	local depart = cf.LookVector
	local function deg(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end
	local vus, somme = {}, 0
	for i = 1, 60 do
		if bouge then oeil += cote * (20 / 60) end
		cf = Visee.corriger(cf, oeil, 1 / 60, actif)
		local voulu, r = (c - oeil).Unit, cf.LookVector
		vus[i] = (math.atan2(-voulu.X, -voulu.Z) - math.atan2(-r.X, -r.Z) + math.pi) % (2 * math.pi) - math.pi
		if bouge and vus[i - 12] then
			cf = CF.new(oeil) * CF.Angles(0, math.atan2(-r.X, -r.Z) + vus[i - 12] * 4 / 60, 0) * CF.Angles(math.asin(r.Y), 0, 0)
		end
		somme += deg(cf.LookVector, voulu)
	end
	return somme / 60, deg(cf.LookVector, depart)
end
local sans, avec = (derive(false, true, 0, true)), (derive(true, true, 0, true))
verifier(avec < sans * 0.7 and avec > sans * 0.3, string.format("en se déplaçant, on reste mieux sur la cible : %.1f° au lieu de %.1f°, sans que le jeu vise à notre place", avec, sans))
local _, tourne = derive(true, true, 2, false)
verifier(tourne < 0.05, "la visée n'est jamais tirée vers l'adversaire")
local fige = (derive(true, false, 0, true))
verifier(math.abs(fige - sans) < 0.3, "sans toucher aux sticks, aucune aide")
Etat.zoomFov = nil

print("Les vibrations")
-- (les bots au loin : un tir reçu fait vibrer la manette aussi, et fausserait la mesure)
local function calme(duree)
	local fin = F.horloge + duree
	while F.horloge < fin - 1e-6 do
		for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p then p:PivotTo(CF.new(0, 5000, 0)) end end
		F.avancer(math.min(1 / 30, fin - F.horloge))
	end
end
calme(1) moteurs.maxi, moteurs.appels = 0, 0 calme(0.5)
verifier(moteurs.appels == 0, "au repos, on ne parle pas à la manette")
Etat.commandes.HookshotTir(true) calme(0.12) Etat.commandes.HookshotTir(false) local fort = moteurs.maxi calme(0.6)
verifier(fort > 0.1 and moteurs.Large == 0 and moteurs.Small == 0, string.format("elle vibre au tir (%.2f), puis s'arrête", fort))
Reglages.valeurs.vibrations = false moteurs.maxi = 0
Etat.commandes.HookshotTir(true) calme(0.12) Etat.commandes.HookshotTir(false) calme(0.4)
verifier(moteurs.maxi == 0, "réglage éteint : rien")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
