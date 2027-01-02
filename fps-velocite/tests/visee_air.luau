-- 🪂 Vérifie la visée en l'air et les nouvelles statistiques :  lune run tests/visee_air.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Faux = require("./faux_roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local F = Faux.creer(process.args[1])
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
local Etat = F.requerirClient(F.client.Etat)
local Reglages = F.requerirClient(F.client.Reglages)
local Visee = F.requerirClient(F.client.ViseeAir)
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local function deg(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end
-- la cible la mieux dégagée : l'œil passe devant elle à 60 studs/s, sans toucher la souris
local bot, c, cote, recul = nil, nil, nil, nil
local function chercher()
	for _, b in Combattants.bots() do
		local p = Combattants.personnage(b)
		if p and p.Humanoid.Health > 0 then
			local ici = p.HumanoidRootPart.CFrame.Position
			for k = 0, 71 do
				local a = k / 24 * 2 * math.pi
				local r = V.new(math.cos(a), 0.4 + 0.5 * (k // 24), math.sin(a)) * 40
				local cc = r:Cross(V.new(0, 1, 0)).Unit
				if not F.murs(ici + r, r * -1) and not F.murs(ici + r - cc * 9, r * -1 + cc * 9) and not F.murs(ici + r + cc * 9, r * -1 - cc * 9) then
					bot, c, recul, cote = p, ici, r, cc
					return true
				end
			end
		end
	end
	return false
end
for _ = 1, 40 do if chercher() then break end F.avancer(0.25) end
assert(recul, "aucun endroit dégagé autour d'une cible")
local function derive(mode, vise, aide)
	-- (le jeu tourne aussi : on ne le laisse pas avancer pendant la mesure, ni chercher sa propre cible juste avant)
	Reglages.valeurs.aideAir = false
	F.avancer(0.2)
	for _ = 1, 40 do if chercher() then break end F.avancer(0.25) end
	Etat.mode, Etat.zoomFov = mode, if vise then 55 else nil
	Reglages.valeurs.aideAir = aide
	local dt = 1 / 60
	local oeil = c + recul - cote * 9 -- on vole devant la cible à 45 studs/s
	Visee.corriger(CF.lookAt(oeil, c), oeil, 0)
	local dir = (c - oeil).Unit
	local lacet, tangage = math.atan2(-dir.X, -dir.Z), math.asin(dir.Y)
	local cf = CF.new(oeil) * CF.Angles(0, lacet, 0) * CF.Angles(tangage, 0, 0)
	-- le « joueur » suit la cible à la souris, avec 0,15 s de réaction, comme un humain
	local retard, somme = {}, 0
	for i = 1, 36 do
		oeil += cote * (45 * dt)
		cf = Visee.corriger(cf, oeil, dt)
		local d, r = (c - oeil).Unit, cf.LookVector
		table.insert(retard, { math.atan2(-d.X, -d.Z) - math.atan2(-r.X, -r.Z), math.asin(d.Y) - math.asin(r.Y) })
		local vu = retard[i - 9]
		if vu then
			local l = (vu[1] + math.pi) % (2 * math.pi) - math.pi
			cf = CF.new(oeil) * CF.Angles(0, math.atan2(-r.X, -r.Z) + l * 5 * dt, 0) * CF.Angles(math.asin(r.Y) + vu[2] * 5 * dt, 0, 0)
		end
		somme += deg(cf.LookVector, d)
	end
	return somme / 36
end
local sans, avec, hanche, sol = derive("Air", true, false), derive("Air", true, true), derive("Air", false, true), derive("Sol", true, true)
verifier(avec < sans * 0.6, string.format("en visant en l'air, le viseur est en moyenne à %.1f° de la cible, au lieu de %.1f°", avec, sans))
verifier(hanche < sans and hanche > avec, string.format("sans viser : %.1f°", hanche))
verifier(math.abs(sol - sans) < 1.5, string.format("au sol, aucune aide : %.1f°", sol))
-- à côté de la cible, sans bouger : la visée ne doit pas être attirée
do
	Etat.mode, Etat.zoomFov, Reglages.valeurs.aideAir = "Air", 55, true
	F.avancer(0.2) chercher()
	Etat.mode, Etat.zoomFov = "Air", 55
	local oeil = c + recul
	local dir = (c - oeil).Unit
	local cf = CF.new(oeil) * CF.Angles(0, math.atan2(-dir.X, -dir.Z) + math.rad(2), 0) * CF.Angles(math.asin(dir.Y), 0, 0)
	local avant = cf.LookVector
	for _ = 1, 30 do cf = Visee.corriger(cf, oeil, 1 / 60) end
	verifier(deg(avant, cf.LookVector) < 0.05, "la visée n'est jamais tirée vers l'adversaire")
end
-- assistances, dégâts et tirs à la tête
local Combat = F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Combat", true))
Combat.actif = true
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
local J, victime, autre = F.joueur, Combattants.bots()[2], Combattants.bots()[3]
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 1
for _ = 1, 40 do
	local p = Combattants.personnage(victime)
	if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") then break end
	F.avancer(0.25)
end
local function att(x, n) return x:GetAttribute(n) or 0 end
local a0, d0, t0 = att(J, "Assists"), att(J, "Degats"), att(autre, "Tetes")
Combattants.personnage(victime).Humanoid.Health = 100 -- (un autre bot a pu la blesser entre-temps)
Combat.infliger(victime, 60, J, "Pulsar", nil, false)
Combat.infliger(victime, 500, autre, "Pulsar", nil, true)
F.avancer(0.3)
verifier(att(J, "Degats") - d0 > 0 and att(J, "Degats") - d0 <= 60, `dégâts comptés : {att(J, "Degats") - d0}`)
verifier(att(J, "Assists") - a0 == 1, `assistance comptée : {att(J, "Assists") - a0}`)
verifier(att(autre, "Tetes") - t0 == 1, "tir à la tête compté")
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
