-- 🤖 Une minute de combat entre bots, avec un joueur immobile au milieu : mesure leur comportement.
--   lune run tests/bots_combat.luau build/Velocite.rbxlx [secondes] [graine]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local duree = tonumber(process.args[2]) or 40
math.randomseed(tonumber(process.args[3]) or 1)
F.demarrerServeur() F.connecter() F.avancer(3)
F.cliquer("JOUER") F.avancer(0.5) pcall(F.cliquer, "JOUER") F.avancer(6)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local n = { dash = 0, glisse = 0, double_saut = 0, elims = 0 }
RS.Remotes.MouvementAutre.OnClientEvent:Connect(function(_, nom) n[nom] = (n[nom] or 0) + 1 end)
RS.Remotes.Elimination.OnClientEvent:Connect(function() n.elims += 1 end)
local degats, agresseurs, distance, avant = 0, {}, 0, {}
RS.Remotes.Degats.OnClientEvent:Connect(function(_, d) degats += d end)
local soignes, vies = 0, {}
local rayons, pire = F.rayons or 0, 0
for _ = 1, duree * 5 do
	local r0 = F.rayons
	F.avancer(0.2)
	pire = math.max(pire, F.rayons - r0)
	for _, b in Combattants.bots() do
		local p = Combattants.personnage(b)
		local r = p and p:FindFirstChild("HumanoidRootPart")
		local h = p and p:FindFirstChildOfClass("Humanoid")
		if r and h then
			if avant[b] and (r.Position - avant[b]).Magnitude < 30 then distance += (r.Position - avant[b]).Magnitude end
			avant[b] = r.Position
			if vies[b] and h.Health - vies[b] > 15 and vies[b] > 0 and h.Health < 100 then soignes += 1 end
			vies[b] = h.Health
		end
	end
end
print(string.format("%d s : %d éliminations, %.0f dégâts reçus par le joueur, %d morts du joueur", duree, n.elims, degats, Combattants.score(J, "Morts")))
print(string.format("  dash %d, glissades %d, sauts %d, soins ramassés %d, vitesse moyenne %.1f studs/s", n.dash, n.glisse, n.double_saut, soignes, distance / duree / math.max(1, #Combattants.bots())))
print(string.format("  rayons : %.0f par seconde, au pire %d en 0,2 s", (F.rayons - rayons) / duree, pire))
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) end end
print(if next(F.erreurs) == nil then "OK" else "erreurs")
