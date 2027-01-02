-- 🏃 Comment bougent les bots dans la grande arène ? Arrêts, vitesse, figures, chemin parcouru.
--   lune run tests/bots_mouvement.luau build/Hookshot.rbxlx [carte] [secondes] [graine]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local duree = tonumber(process.args[3]) or 25
math.randomseed(tonumber(process.args[4]) or 1)
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).CARTE_DEPART = process.args[2] or "Toits"
F.demarrerServeur() F.connecter() F.avancer(3)
F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(14)
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local figures, elims = {}, 0
RS.Remotes.MouvementAutre.OnClientEvent:Connect(function(_, nom) figures[nom] = (figures[nom] or 0) + 1 end)
RS.Remotes.GrappinAutre.OnClientEvent:Connect(function(_, p) if p then figures.grappin = (figures.grappin or 0) + 1 end end)
RS.Remotes.Elimination.OnClientEvent:Connect(function() elims += 1 end)
local DT = 1 / 30
local V3 = require("@lune/roblox").Vector3.new
local AXES, HAUT = V3(1, 0, 1), V3(0, 1, 0)
local avant, vitesses, depuis = {}, {}, {}
local temps, distance, arret, air, brusque, longs, murs = 0, 0, 0, 0, 0, 0, 0
local r0, pire = F.rayons or 0, 0
for _ = 1, duree / DT do
	local r = F.rayons
	F.avancer(DT, DT)
	pire = math.max(pire, F.rayons - r)
	for _, b in Combattants.bots() do
		local p = Combattants.personnage(b)
		local corps, h = p and p:FindFirstChild("HumanoidRootPart"), p and p:FindFirstChildOfClass("Humanoid")
		if corps and h and h.Health > 0 then
			local x = corps.Position
			if avant[b] and (x - avant[b]).Magnitude < 12 then
				local v = (x - avant[b]) / DT
				-- (un vrai mur : touché tout droit et à plat. Pas un atterrissage : le simulateur avance de 1/30 s à la
				-- fois et arrondit la dernière image, juste au-dessus du sol)
				local atterrit = v.Y < -25 and F.murs(x + HAUT, HAUT * -7)
				local plat = (x - avant[b]) * AXES
				if not atterrit and plat.Magnitude > 0.1 and F.murs(avant[b], x - avant[b]) and F.murs(avant[b], plat) then murs += 1 end
				temps += DT distance += v.Magnitude * DT
				if h.FloorMaterial.Name == "Air" then air += DT end
				if v.Magnitude < 3 then
					arret += DT depuis[b] = (depuis[b] or 0) + DT
					if depuis[b] > 1.5 and depuis[b] - DT <= 1.5 then longs += 1 end
				else depuis[b] = 0 end
				-- un joueur ne change pas de vitesse d'un coup : plus de 20 studs/s en une image, ce n'est pas naturel
				local w = vitesses[b]
				if w and math.sqrt((v.X - w.X) ^ 2 + (v.Z - w.Z) ^ 2) > 20 then brusque += 1 end
				vitesses[b] = v
			else vitesses[b] = nil depuis[b] = 0 end
			avant[b] = x
		else avant[b] = nil end
	end
end
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local minutes = temps / 60
local liste = {} for nom, n in figures do table.insert(liste, string.format("%s %.0f", nom, n / minutes)) end table.sort(liste)
print(string.format("%s : %d éliminations en %d s ; en l'air %.0f %% ; à-coups %.0f par minute ; rayons %.0f/s, au pire %d dans une image", process.args[2] or "Toits", elims, duree, air / temps * 100, brusque / minutes, (F.rayons - r0) / duree, pire))
print("  figures par bot et par minute : " .. table.concat(liste, ", "))
verifier(distance / temps > 24, string.format("vitesse moyenne %.1f studs/s", distance / temps))
verifier(arret / temps < 0.06, string.format("à l'arrêt %.1f %% du temps", arret / temps * 100))
verifier(longs / minutes < 1.5, string.format("arrêts de plus de 1,5 s : %d (%.1f par bot et par minute)", longs, longs / minutes))
verifier(murs / minutes < 0.6, string.format("murs traversés : %d", murs))
for i, e in F.erreurs do if type(i) == "number" then verifier(false, tostring(e)) end end
print(if rate == 0 then "OK" else `{rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
