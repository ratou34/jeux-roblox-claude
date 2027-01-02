-- 📅 Le défi de la semaine : il se remplit, donne un seul coffre, et repart à zéro le lundi.
--   [ECRAN=844x390] lune run tests/semaine.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local J = F.joueur
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
local E = F.requerirServeur(F.service("ReplicatedStorage").Shared.Economie)
local d = Profil.donnees(J)
-- le calendrier : lundi 5 janvier 2026 et dimanche 11 sont dans la même semaine ; lundi 12, non
local function jour(a, m, j) return E.jour(os.time({ year = a, month = m, day = j, hour = 12 })) end
verifier(E.semaine(jour(2026, 1, 5)) == E.semaine(jour(2026, 1, 11)) and E.semaine(jour(2026, 1, 12)) == E.semaine(jour(2026, 1, 5)) + 1, "la semaine va du lundi au dimanche")
local vus = {} for k = 0, 11 do vus[E.defiSemaine(k).id] = true end
local n = 0 for _ in vus do n += 1 end verifier(n == 6, `{n} défis différents, à tour de rôle`)
local s = E.defiSemaine(E.semaine(E.jour(1766400000 + (F.temps or 0))))
local forge = d.coffres.Forge or 0
Profil.compter(J, "duels", 1) Profil.envoyer(J) F.avancer(0.5) -- (avant son premier duel, un nouveau joueur ne voit pas les défis)
local function onglet() if vu("Défis du jour") and vu("VOIR") then F.cliquer("Défis du jour") F.avancer(0.3) end end
onglet()
verifier(vu(s.texte) and vu("+1 coffre") and vu(`0 / {s.but}`), `affiché au menu : {s.texte}`) photo("semaine_debut")
Profil.compter(J, s.mesure, s.but - 2) F.avancer(0.2) Profil.envoyer(J) F.avancer(0.8) onglet()
verifier(vu(`{s.but - 2} / {s.but}`) and (d.coffres.Forge or 0) == forge, "il avance, pas encore de coffre")
Profil.compter(J, s.mesure, 2) F.avancer(0.6)
for _ = 1, 30 do if vu("DÉFI DE LA SEMAINE") then break end F.avancer(0.5) end -- (les annonces passent une par une)
verifier((d.coffres.Forge or 0) == forge + 1 and vu("DÉFI DE LA SEMAINE"), "réussi : un coffre, et on le dit") photo("semaine_fini")
Profil.compter(J, s.mesure, 3) F.avancer(0.5) verifier((d.coffres.Forge or 0) == forge + 1, "un seul coffre par semaine")
F.temps = (F.temps or 0) + 7 * 86400
local s2 = E.defiSemaine(E.semaine(E.jour(1766400000 + F.temps)))
verifier(s2.id ~= s.id, "la semaine suivante : un autre défi")
Profil.compter(J, s2.mesure, 1) F.avancer(0.2) Profil.envoyer(J) F.avancer(0.8) onglet()
verifier(d.stats.semaine_fait == 1 and vu(`1 / {s2.but}`), "et le compteur est reparti de zéro")
for i, x in F.erreurs do if type(i) == "number" then rate += 1 print("  💥 " .. x) end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
