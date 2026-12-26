-- 🎲 « Au hasard » ne redonne pas une arène qu'on vient de jouer ; une arène choisie revient autant qu'on veut.
--   lune run tests/arenes_hasard.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
Profil.donnees(J).stats.elims = 100 Profil.donnees(J).stats.duels = 50
local Remote = RS.Remotes.Duel
local function jouer(arene)
	F.dire(J, Remote, "chercher", "2V2", arene) F.avancer(6)
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "?")
	local nom = c and c:GetAttribute("Carte")
	F.dire(J, Remote, "quitter") F.avancer(3)
	return nom
end
for essai = 1, 3 do
	math.randomseed(essai * 7)
	local vues, liste, doublon = {}, {}, false
	for k = 1, 12 do
		local nom = jouer(nil) or "?"
		for i = math.max(1, #liste - 4), #liste do if liste[i] == nom then doublon = true end end
		vues[nom] = true table.insert(liste, nom)
	end
	verifier(not doublon and not vues["?"], `essai {essai}, 12 duels au hasard : aucune des 5 dernières ne revient ({table.concat(liste, ", ")})`)
end
verifier(jouer("Arche") == "Arche" and jouer("Arche") == "Arche", "L'Arche choisie deux fois : on y joue deux fois")
for _, e in F.erreurs do verifier(false, tostring(e)) end
print(if rate == 0 then "OK" else rate .. " problème(s)") process.exit(if rate == 0 then 0 else 1)
