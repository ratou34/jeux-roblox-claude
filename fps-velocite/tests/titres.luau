-- 🎖️ Les titres : les gagner, les porter, les enlever, et ne pas pouvoir tricher.
--   lune run tests/titres.luau build/Hookshot.rbxlx [fichier.json]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local magasin = {}
local photo, ecrire
local function demarrer()
	local F = Faux.creer(process.args[1])
	F.magasin = magasin
	photo, ecrire = require("./photo")(F, process.args[2])
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F, F.requerirServeur(F.service("ServerScriptService").Serveur.Profil), F.requerirServeur(F.service("ReplicatedStorage").Shared.Titres)
end
local F, Profil, Titres = demarrer()
local J, RS = F.joueur, F.service("ReplicatedStorage")
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function porte() return J:GetAttribute("Titre") end
local function demander(...) local r = F.demander(RS.Remotes.Boutique, ...) F.avancer(0.2) return r end
local ids, noms = {}, {}
for _, t in Titres.liste do assert(not ids[t.id] and not noms[t.nom], "titre en double " .. t.id) ids[t.id], noms[t.nom] = true, true assert(t.but > 0) end
verifier(porte() == nil, "au départ, aucun titre")
Profil.compter(J, "duels") F.avancer(0.3)
F.avancer(0.5) photo("bandeau") verifier(porte() == "recrue" and vu("NOUVEAU TITRE") and vu("Recrue"), "premier duel : « Recrue », annoncé et porté")
F.avancer(4) Profil.compter(J, "duels") F.avancer(0.3)
verifier(not vu("NOUVEAU TITRE"), "annoncé une seule fois")
Profil.compter(J, "elims_air", 99) F.avancer(0.2) verifier(porte() == "recrue", "99 sur 100 : pas encore")
verifier(demander("titre", "faucon").ok == false and porte() == "recrue", "on ne peut pas porter un titre non gagné")
for _, mauvais in { 0 / 0, {}, "nimporte", true, ("x"):rep(500) } do verifier(demander("titre", mauvais).ok == false and porte() == "recrue", "demande bizarre refusée") end
Profil.compter(J, "elims_air") F.avancer(0.3) verifier(porte() == "faucon", "100 sur 100 : le plus rare est porté tout seul")
Profil.record(J, "record_trophees", 850) F.avancer(0.3) verifier(porte() == "diamant", "le rang Diamant donne le sien")
F.avancer(1) F.cliquer("PROFIL") F.avancer(0.6) F.cliquer("TITRES  3/" .. #Titres.liste) F.avancer(0.6) photo("titres")
verifier(vu("Faucon") and vu("PORTÉ") and vu("0 / 250"), "la page du profil les montre tous, avec l'avancement")
local haut, tous = nil, 0
for _, g in J.PlayerGui:GetDescendants() do
	if g:IsA("ScrollingFrame") then
		local cases = {}
		for _, c in g:GetChildren() do if c:IsA("Frame") then table.insert(cases, c) end end
		if #cases == #Titres.liste then
			tous = #cases table.sort(cases, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
			for _, l in cases[1]:GetDescendants() do if l:IsA("TextLabel") and l.Text == "Taillé dans le diamant" then haut = l end end
		end
	end
end
verifier(tous > 0 and haut ~= nil, "la liste défile, et le plus rare de ceux qu'on a est tout en haut")
F.cliquer("Faucon") F.avancer(0.4) verifier(porte() == "faucon", "un clic : on le porte")
F.cliquer("Légende") F.avancer(0.4) verifier(porte() == "faucon", "un clic sur un titre non gagné ne fait rien")
F.cliquer("Faucon") F.avancer(0.4) verifier(porte() == nil, "un autre clic : on l'enlève") photo("titres_sans")
F.cliquer("Recrue") F.avancer(0.4) verifier(porte() == "recrue", "on choisit même un titre commun")
-- (des duels normaux : ceux des débutants sont vérifiés par premier_duel.luau)
table.clear(F.requerirServeur(RS.Shared.Config).DUEL.DEBUTS)
-- à la fin d'un duel : l'affichage du jeu est caché, le bandeau prend le relais
F.avancer(6) F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
Profil.fixer(J, "duels_gagnes", 14)
local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 9 do F.avancer(0.2) end
local Combat, Combattants = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
local config = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
F.avancer(1.2) photo("vs")
for _ = 1, 5 do
	t = F.horloge while config:GetAttribute("Etat") ~= "EnCours" and F.horloge - t < 12 do F.avancer(0.1) end
	for _, b in Combattants.bots() do if b:GetAttribute("Duel") == config.Name then Combat.infliger(b, 500, J, "Pulsar") end end
	F.avancer(0.3)
end
t = F.horloge
verifier(not vu("NOUVEAU TITRE") and not vu("DÉFI RÉUSSI"), "pas dérangé pendant le duel")
while not (vu("NOUVEAU TITRE") and vu("Duelliste")) and F.horloge - t < 22 do F.avancer(0.2) end
F.avancer(0.4) photo("titre_fin") verifier(vu("VICTOIRE") and vu("NOUVEAU TITRE") and vu("Duelliste"), "titre gagné à la fin d'un duel : annoncé par-dessus le résultat")
if ecrire then ecrire() end
J.Parent = nil F.signalDe(F.service("Players"), "PlayerRemoving"):tirer(J) F.avancer(1)
local avant = F.erreurs
F, Profil, Titres = demarrer() J, RS = F.joueur, F.service("ReplicatedStorage")
verifier(porte() == "recrue", "le choix est sauvegardé")
Profil.donnees(J).equipe.titre = nil Profil.envoyer(J) verifier(porte() == "diamant", "ancienne sauvegarde sans titre : on porte le plus rare mérité")
for _, liste in { avant, F.erreurs } do for i, e in liste do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
