-- 🌍 Les records du monde des parcours : lus, battus, envoyés ; rien n'est écrit depuis Studio.
--   lune run tests/records_monde.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(records, studio, sans)
	local F = Faux.creer(process.args[1])
	if not sans then F.magasin = {} end
	F.studio, F.records = studio, records
	F.demarrerServeur() F.connecter() F.avancer(8)
	return F, F.requerirServeur(F.service("ServerScriptService").Serveur.RecordsMonde), F.service("ReplicatedStorage")
end
local function erreurs(F) for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end end
local FAILLE, STAND = "HookshotRecords_Faille", "HookshotRecords_Stand"

local records = { [FAILLE] = { j500 = 31000, j600 = 45000 }, [STAND] = { j700 = 28, j800 = 12 } }
local F, R, RS = lancer(records, false)
local J = F.joueur
local photo, ecrire = require("./photo")(F, process.args[2])
verifier(RS:GetAttribute("RecordTemps_Faille") == 31 and RS:GetAttribute("RecordNom_Faille") == "Joueur500", "le plus rapide du monde est affiché")
verifier(RS:GetAttribute("RecordTemps_Stand") == 28, "au stand, c'est celui qui a le plus de cibles")
F.requerirServeur(F.service("ServerScriptService").Serveur.Profil).fixer(J, "medaille_Decouverte", 1)
F.requerirServeur(F.service("ServerScriptService").Serveur.Profil).envoyer(J) F.avancer(0.3)
F.cliquer("AUTRES MODES") F.cliquer("ENTRAÎNEMENT") F.avancer(0.5) photo("records")
verifier(table.concat(F.textes(), "|"):find("Record du monde", 1, true) ~= nil and table.concat(F.textes(), "|"):find("Joueur500", 1, true) ~= nil, "la page dit « Record du monde »")
verifier(R.connu("Faille") and R.connu("Stand"), "les records du monde sont connus")
verifier(not R.proposer("Faille", 40, "Testeur") and R.proposer("Faille", 30.5, "Testeur"), "40 s ne bat pas 31 s ; 30,5 s oui")
verifier(RS:GetAttribute("RecordNom_Faille") == "Testeur", "le nouveau record s'affiche tout de suite")
R.envoyer(J, "Faille", 30500) F.avancer(0.5)
verifier(records[FAILLE].j1 == 30500, "et il est envoyé aux autres serveurs")
R.envoyer(J, "Faille", 38000) F.avancer(0.5)
verifier(records[FAILLE].j1 == 30500, "un moins bon temps ne l'efface pas")
R.envoyer(J, "Stand", 30) F.avancer(0.2) R.envoyer(J, "Stand", 9) F.avancer(0.2)
verifier(records[STAND].j1 == 30, "pareil au stand")
records[FAILLE].j900 = 29000 F.avancer(190, 1)
verifier(RS:GetAttribute("RecordTemps_Faille") == 29, "battu sur un autre serveur : on le voit au bout de quelques minutes")
ecrire() erreurs(F)

records = { [FAILLE] = { j500 = 31000 } }
F, R, RS = lancer(records, true)
R.envoyer(F.joueur, "Faille", 1000) F.avancer(0.5)
verifier(records[FAILLE].j1 == nil and RS:GetAttribute("RecordTemps_Faille") == 31, "depuis Studio : on lit, on n'écrit pas") erreurs(F)
F, R, RS = lancer(nil, true, true)
verifier(not R.connu("Faille") and not RS:GetAttribute("RecordsMonde") and R.proposer("Faille", 40, "Testeur"), "jeu pas publié : record du serveur, comme avant") erreurs(F)
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
