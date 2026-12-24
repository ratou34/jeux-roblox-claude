-- 🤝 Après plusieurs défaites de suite contre des bots, ceux du prochain duel sont un peu moins forts.
--   lune run tests/coup_de_pouce.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Profil, Combattants = F.requerirServeur(serveur.Profil), F.requerirServeur(RS.Shared.Combattants)
Profil.fixer(J, "duels", 20) -- (plus un débutant)
-- « historique » : du plus récent au plus ancien ; v = gagné, d = perdu contre des bots, j = perdu contre un joueur
local function forces(historique, ...)
	local d = Profil.donnees(J)
	table.clear(d.historique)
	for i = 1, #historique do
		local l = string.sub(historique, i, i)
		table.insert(d.historique, { mode = "1V1", carte = "Sas", victoire = l == "v", pour = 0, contre = 5, trophees = 0, date = os.time(), bots = l ~= "j" })
	end
	F.dire(J, RS.Remotes.Duel, ...)
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 20 do F.avancer(0.2) end
	F.avancer(0.5)
	local amis, ennemis = {}, {}
	for _, b in Combattants.bots() do
		if b:GetAttribute("Duel") == J:GetAttribute("Duel") then table.insert(if Combattants.allies(J, b) then amis else ennemis, b:GetAttribute("Force")) end
	end
	F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(2)
	local pire = 0 for _, f in ennemis do pire = math.max(pire, f) end
	return pire, amis[1], #ennemis
end
local function duel(h) return (forces(h, "chercher", "1V1", "Sas")) end
local function entre(f, a, b) return f >= a and f <= b end
-- (à 0 trophée, un bot normal fait 52 à 59 % des dégâts d'un joueur)
local f = duel("") verifier(entre(f, 0.51, 0.6), string.format("aucun duel : normal (%.2f)", f))
f = duel("dvd") verifier(entre(f, 0.51, 0.6), string.format("une défaite, après une victoire : normal (%.2f)", f))
f = duel("ddv") verifier(entre(f, 0.45, 0.53), string.format("deux défaites de suite : un peu moins fort (%.2f)", f))
f = duel("ddddddd") verifier(entre(f, 0.36, 0.41), string.format("beaucoup de défaites : nettement moins fort, mais pas plus que ça (%.2f)", f))
f = duel("vddddd") verifier(entre(f, 0.51, 0.6), string.format("il vient de gagner : normal (%.2f)", f))
f = duel("jjjj") verifier(entre(f, 0.51, 0.6), string.format("défaites contre de vrais joueurs : normal (%.2f)", f))
local e, a, n = forces("dddd", "chercher", "2V2", "Sas")
verifier(n == 2 and entre(e, 0.36, 0.41) and entre(a, 0.51, 0.6), string.format("en 2V2 : les deux d'en face baissent (%.2f), pas son coéquipier (%.2f)", e, a or 0))
for i, x in F.erreurs do if type(i) == "number" then print("💥", x) rate += 1 end end
print(if rate == 0 then "✅ tout est bon" else `❌ {rate} soucis`) process.exit(if rate == 0 then 0 else 1)
