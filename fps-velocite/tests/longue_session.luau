-- ⏳ Beaucoup de duels à la suite : rien ne doit s'accumuler (objets, écouteurs), sinon le jeu ralentit au fil du temps.
--   lune run tests/longue_session.luau build/Hookshot.rbxlx [duels]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local duels = tonumber(process.args[2]) or 12
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, WS, J = F.service("ReplicatedStorage"), F.service("Workspace"), F.joueur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
local function compter(o) local n = 0 for _, d in o:GetDescendants() do if not (d.Parent and d.Parent.Name == "PointEffet") and d.Name ~= "PointEffet" then n += 1 end end return n end -- (la réserve d'effets se remplit, puis reste à 12 par sorte)
local function mesure()
	F.avancer(12) -- (le temps que les derniers effets disparaissent)
	return { monde = compter(WS), partage = compter(RS), ecran = compter(J.PlayerGui), son = compter(F.service("SoundService")), taches = (F.taches()), ecouteurs = (F.ecouteurs()) }
end
local function duel(i)
	F.dire(J, RS.Remotes.Duel, if i % 3 == 0 then "coupe" else "chercher", if i % 2 == 0 then "1V1" else "2V2", "Ruelle")
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 14 do F.avancer(0.1) end
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "")
	assert(c, "le duel ne démarre pas")
	t = F.horloge
	while c.Parent and F.horloge - t < 90 do
		if c:GetAttribute("Etat") == "EnCours" then
			F.action("HookshotTir", true) F.avancer(0.3) F.action("HookshotTir", false)
			for _, b in Combattants.dans(c.Name) do if b ~= J and b:GetAttribute("Equipe") ~= J:GetAttribute("Equipe") then Combat.infliger(b, 500, J, "Pulsar") end end
		end
		F.avancer(0.2)
	end
	F.cliquer("MENU")
end
for i = 1, 3 do duel(i) end
local avant = mesure()
local _, detailAvant = F.ecouteurs()
local _, tachesAvant = F.taches()
for i = 4, 3 + duels do duel(i) end
local apres = mesure()
local _, detail = F.ecouteurs()
local _, taches = F.taches()
for ou, n in taches do if n > (tachesAvant[ou] or 0) + 1 then print(`  {ou} : {tachesAvant[ou] or 0} -> {n} tâches`) end end
for nom, n in detail do if n > (detailAvant[nom] or 0) + 2 then print(`  {nom} : {detailAvant[nom] or 0} -> {n} écouteurs`) end end
local rate = 0
for nom, a in avant do
	local b = apres[nom]
	local ok = b - a <= math.max(if nom == "monde" or nom == "ecran" then 150 else 30, a * 0.03)
	print(string.format("  %s %-9s %d après 3 duels, %d après %d", if ok then "✅" else "❌", nom, a, b, 3 + duels))
	if not ok then rate += 1 end
end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
