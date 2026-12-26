-- 🏁 Au signal de chaque manche, les bots partent-ils tout de suite ? (Même si Roblox tarde à dire qu'ils touchent le sol.)
--   lune run tests/depart_bots.luau build/Hookshot.rbxlx [arène] [manches] [graine] [1V1 ou 2V2] [retard du sol, en secondes]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local arene, manches, mode = process.args[2] or "Ruelle", tonumber(process.args[3]) or 3, process.args[5] or "1V1"
math.randomseed(tonumber(process.args[4]) or 1)
F.solTard = tonumber(process.args[6]) or 1.5
local soucis = 0
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
Profil.donnees(J).stats.elims = 100 Profil.donnees(J).stats.debuts = 99 Profil.donnees(J).stats.marche = 99 Profil.envoyer(J)
F.dire(J, RS.Remotes.Duel, "chercher", mode, arene) 
local t0 = F.horloge
while not J:GetAttribute("Duel") and F.horloge - t0 < 60 do F.avancer(0.2) end
local id = J:GetAttribute("Duel")
local c = id and RS.Duels:FindFirstChild(id)
if not c then print("pas de duel") process.exit(1) end
local function etat() return c:GetAttribute("Etat") end
for m = 1, manches do
	t0 = F.horloge
	while etat() ~= "EnCours" and F.horloge - t0 < 20 do F.avancer(0.05) for _, b in Combattants.dans(id) do local q = Combattants.personnage(b) local h = q and q:FindFirstChildOfClass("Humanoid") local _ = h and h.FloorMaterial end end
	if etat() ~= "EnCours" then break end
	local debut, dep, l = F.horloge, {}, {}
	while etat() == "EnCours" and F.horloge - debut < 8 do
		F.avancer(0.05)
		for _, b in Combattants.dans(id) do
			local p = Combattants.personnage(b)
			local r = p and p:FindFirstChild("HumanoidRootPart")
			if b ~= J and r then
				dep[b] = dep[b] or r.Position
				l[b] = l[b] or {}
				local d = (r.Position - dep[b]).Magnitude local _ = p:FindFirstChildOfClass("Humanoid").FloorMaterial
				for _, s in { 2, 6, 15 } do if d > s and not l[b][s] then l[b][s] = F.horloge - debut end end
			end
		end
	end
	for _, x in l do
		local ok = (x[2] or 9) < 0.6 and (x[6] or 9) < 1.5
		if not ok then soucis += 1 end
		print(string.format("%s %s manche %d : 2 studs %.2f s, 6 studs %.2f s, 15 studs %.2f s", if ok then "✅" else "❌", arene, m, x[2] or 9, x[6] or 9, x[15] or 9))
	end
	-- la manche suivante
	local p = Combattants.personnage(J) local h = p and p:FindFirstChildOfClass("Humanoid") if h then h.Health = 0 end
	F.avancer(1)
end
for i, x in F.erreurs do if type(i) == "number" then soucis += 1 print("  💥 " .. x) end end
print(if soucis == 0 then "OK" else `{soucis} soucis`)
if soucis > 0 then process.exit(1) end
