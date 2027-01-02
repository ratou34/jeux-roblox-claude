-- 🌍 Le classement mondial : lu, trié, mis à jour après un duel, écrit seulement dans le jeu publié.
--   lune run tests/classement.luau build/Hookshot.rbxlx [fichier.json des écrans | -]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local photo, ecrire = require("./photo")(F, if process.args[2] ~= "-" then process.args[2] else nil)
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.magasin, F.studio, F.trophees = {}, false, {}
for i = 2, 20 do F.trophees["j" .. i * 100] = i * 90 end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
F.cliquer("JOUER ENTRE AMIS") F.cliquer("CLASSEMENT") F.avancer(0.3)
verifier(vu("Joueur2000") and vu("1800"), "le premier mondial est affiché")
verifier(vu("Joueur600") and not vu("Joueur500"), "les 15 premiers, pas plus") photo("classement")
verifier(not vu("Testeur"), "sans trophées, on n'y est pas")
Profil.fixer(J, "trophees", 1000) Profil.envoyer(J) F.avancer(0.5)
verifier(vu("Testeur") and vu("1000"), "on y entre dès qu'on a assez de trophées") photo("classement_moi")
verifier(F.trophees["j" .. J.UserId] == nil, "l'écriture est groupée") F.avancer(61, 2)
verifier(F.trophees["j" .. J.UserId] == 1000, "le score est envoyé")
F.trophees.j9999 = 5000 F.avancer(126, 2) verifier(vu("Joueur9999"), "le classement se relit tout seul")
Profil.fixer(J, "trophees", 1010) Profil.envoyer(J) F.avancer(0.2) F.retirerJoueur(J) F.avancer(0.5)
verifier(F.trophees["j" .. J.UserId] == 1010, "envoyé aussi quand on part")
for i, x in F.erreurs do if type(i) == "number" then rate += 1 print("  💥 " .. x) end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
