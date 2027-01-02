-- 🗓️ Les saisons : calendrier, ancienne sauvegarde, cadeau donné une seule fois, absence, changement en plein jeu.
--   lune run tests/saisons.luau build/Hookshot.rbxlx [fichier.json des écrans | -]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local JOUR = 86400
local DEPART = 1766401000 -- l'heure du simulateur
local function le(annee, mois, jour, heure) -- décalage pour être à cette date (calendrier universel)
	local m, a = (mois + 9) % 12, annee - (if mois <= 2 then 1 else 0)
	local jours = 365 * a + a // 4 - a // 100 + a // 400 + (m * 306 + 5) // 10 + jour - 1 - 719468
	return jours * JOUR + (heure or 12) * 3600
end
local magasin, trophees = {}, {}
local function demarrer(temps, ecrans)
	local F = Faux.creer(process.args[1])
	F.magasin, F.trophees, F.studio, F.temps = magasin, trophees, false, temps - DEPART
	local photo, ecrire = require("./photo")(F, ecrans)
	F.demarrerServeur() F.connecter() F.avancer(3)
	local P = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
	return F, P, photo, ecrire
end
local function vu(F, t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function partir(F) F.retirerJoueur(F.joueur) F.avancer(1) for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end end

print("Calendrier")
do
	local F = Faux.creer(process.args[1])
	local S = F.requerirServeur(F.service("ReplicatedStorage").Shared.Saisons)
	local R = F.requerirServeur(F.service("ReplicatedStorage").Shared.Rangs)
	verifier(S.numero(le(2026, 12, 1, 0)) == 1 and S.numero(le(2026, 12, 31, 23)) == 1 and S.numero(le(2027, 1, 1, 0)) == 2 and S.numero(le(2028, 1, 5)) == 14, "une saison par mois, la première en décembre 2026")
	verifier(S.reste(le(2026, 12, 31, 23)) == 1 and S.reste(le(2026, 12, 23)) == 9 and S.reste(le(2028, 2, 1)) == 29 and S.reste(le(2027, 2, 1)) == 28, "les jours restants (années bissextiles aussi)")
	local avant, bon = 0, true
	for _, r in R.liste do local c = S.cadeau(r.mini) bon = bon and c ~= nil and c.eclats > avant avant = c.eclats end
	verifier(bon, "un cadeau par rang, de plus en plus gros")
	verifier(table.concat(S.objets(5000, 2), " ") == "elim:Eclipse trainee:Couronne corde:Constellation" and table.concat(S.objets(5000, 3), " ") == "elim:Envol trainee:Papillon corde:Nuee" and #S.objets(5000, 4) == 3 and S.objets(5000, 4)[1] == "elim:Sacre", "la collection change d'une saison à l'autre, puis revient")
	verifier(S.prochaine(1, 1) == 1 and S.prochaine(2, 1) == 2 and S.prochaine(3, 1) == 3 and S.prochaine(1, 4) == 4 and S.prochaine(2, 4) == 5, "on sait quand elle revient")
	verifier(#S.objets(299, 1) == 0 and table.concat(S.objets(300, 1), " ") == "elim:Sacre" and #S.objets(540, 1) == 2 and #S.objets(5000, 1) == 3, "les objets de saison : Or, Platine, Diamant")
end

print("Une sauvegarde d'avant les saisons")
local F, P = demarrer(le(2026, 12, 23))
P.fixer(F.joueur, "trophees", 700) P.fixer(F.joueur, "rang_recompense", 4) P.envoyer(F.joueur) partir(F)
local cle = next(magasin)
magasin[cle].stats.saison = nil magasin[cle].stats.saison_max = nil magasin[cle].stats.saison_duels = nil
local photoAvant, ecrireAvant
F, P, photoAvant, ecrireAvant = demarrer(le(2026, 12, 24), if process.args[2] and process.args[2] ~= "-" then (process.args[2]:gsub("%.json$", "_avant.json")) else nil)
local d = P.donnees(F.joueur)
verifier(d.stats.trophees == 700 and d.stats.saison == 1 and d.stats.saison_max == 700 and not vu(F, "TERMINÉE"), "elle garde ses trophées et entre dans la saison en cours")
F.cliquer("JOUER ENTRE AMIS") F.cliquer("CLASSEMENT") F.avancer(0.3)
verifier(vu(F, "Saison 1 : encore 8 jours") and vu(F, "+500"), "le classement dit quand la saison finit, et le cadeau prévu")

print("Les objets de saison avant de les gagner")
local boutique = F.service("ReplicatedStorage").Remotes.Boutique
d.eclats += 50000
local r = F.demander(boutique, "acheter", "trainee:Lauriers")
verifier(not r.ok and not d.objets["trainee:Lauriers"] and d.eclats > 50000, "ils ne s'achètent pas : " .. r.message)
r = F.demander(boutique, "equiper", "trainee", "Lauriers") verifier(not r.ok, "ni ne s'équipent sans les avoir")
F.cliquer("ARSENAL") F.avancer(0.5) F.cliquer("TRAÎNÉE") F.avancer(0.3) verifier(vu(F, "Saison 1 : Diamant") and vu(F, "Saison 2 : Diamant"), "l'arsenal dit comment les gagner")
F.cliquer("Lauriers") F.avancer(0.3) verifier(vu(F, "RANG DIAMANT") and vu(F, "finis cette saison de duels"), "la fiche aussi, sans bouton ACHETER")
if photoAvant then photoAvant("arsenal_saison") end
F.cliquer("Couronne solaire") F.avancer(0.3) verifier(vu(F, "finis la saison 2 de duels"), "et quand revient l'autre collection")
F.cliquer("Ailes de papillon") F.avancer(0.3) verifier(vu(F, "finis la saison 3 de duels"), "la troisième aussi")

print("Fin de saison")
P.fixer(F.joueur, "trophees", 860) P.fixer(F.joueur, "trophees", 820) -- monté en Diamant, redescendu en Platine
for _ = 1, 3 do P.compter(F.joueur, "duels") end
local eclats, forge = d.eclats, d.coffres.Forge or 0
partir(F) ecrireAvant()
local photo, ecrire
F, P, photo, ecrire = demarrer(le(2027, 1, 4), if process.args[2] ~= "-" then process.args[2] else nil)
d = P.donnees(F.joueur)
verifier(d.stats.trophees == 410 and d.stats.saison == 2 and d.stats.saison_max == 410 and d.stats.saison_duels == 0, `on repart avec la moitié ({d.stats.trophees})`)
verifier(d.eclats == eclats + 750 and (d.coffres.Forge or 0) == forge + 1, "le cadeau suit le meilleur rang de la saison (Diamant), même redescendu")
verifier(d.stats.rang_recompense == 4, "les cadeaux de rang déjà reçus ne se redonnent pas")
verifier(vu(F, "SAISON 1 TERMINÉE") and vu(F, "Diamant") and vu(F, "+750") and vu(F, "410 trophées"), "l'écran de fin de saison raconte tout") photo("saison")
verifier(d.objets["elim:Sacre"] and d.objets["corde:Branche"] and d.objets["trainee:Lauriers"] and vu(F, "Élimination Sacre") and vu(F, "Traînée Lauriers"), "les trois objets de saison sont gagnés et annoncés")
verifier(F.demander(F.service("ReplicatedStorage").Remotes.Boutique, "equiper", "trainee", "Lauriers").ok, "et on peut les équiper")
verifier(F.classementOuvert == "VelociteTrophees2", "le classement mondial repart de zéro")
F.cliquer("CONTINUER") F.avancer(0.5) verifier(not vu(F, "SAISON 1 TERMINÉE"), "on le ferme")
P.envoyer(F.joueur) F.avancer(0.5) verifier(not vu(F, "SAISON 1 TERMINÉE"), "il ne revient pas")
F.cliquer("JOUER ENTRE AMIS") F.cliquer("CLASSEMENT") F.avancer(0.3) verifier(vu(F, "Testeur") and not vu(F, "Joueur1"), "il montre mes trophées du moment, pas ceux de la saison finie") photo("classement_saison")
eclats = d.eclats partir(F) ecrire()
F, P = demarrer(le(2027, 1, 5)) d = P.donnees(F.joueur)
verifier(d.eclats == eclats and d.stats.trophees == 410 and not vu(F, "TERMINÉE"), "en revenant : pas de deuxième cadeau, rien de perdu en plus")
verifier(d.objets["trainee:Lauriers"] and d.equipe.trainee == "Lauriers", "les objets gagnés sont gardés, et restent équipés")
partir(F)

print("Longue absence, sans jouer")
F, P = demarrer(le(2027, 9, 10)) d = P.donnees(F.joueur)
verifier(d.stats.trophees == 205 and d.stats.saison == 10 and d.eclats == eclats + 100, `sept mois plus tard : une seule moitié perdue, pas de cadeau sans avoir joué (+{d.eclats - eclats} : ce qui l'attendait dans son vieux pass)`)
verifier(vu(F, "SAISON 2 TERMINÉE") and vu(F, "il fallait 3 duels"), "et on explique pourquoi")
partir(F)

print("Le mois change en plein jeu")
F, P = demarrer(le(2027, 9, 30, 23)) d = P.donnees(F.joueur)
for _ = 1, 4 do P.compter(F.joueur, "duels") end
eclats = d.eclats
F.joueur:SetAttribute("Duel", "test") F.temps += 7200 F.avancer(130, 2)
verifier(d.stats.saison == 10 and d.stats.trophees == 205, "pendant un duel, rien ne bouge")
verifier(F.classementOuvert == "VelociteTrophees11" and trophees["j" .. F.joueur.UserId] == nil, "ses anciens trophées n'entrent pas dans le nouveau classement")
F.joueur:SetAttribute("Duel", nil) F.avancer(130, 2)
verifier(d.stats.saison == 11 and d.stats.trophees == 102 and d.eclats == eclats + 200, "juste après, la saison change")
F.avancer(61, 2) verifier(trophees["j" .. F.joueur.UserId] == 102, "et il entre dans le nouveau classement")
partir(F)
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
