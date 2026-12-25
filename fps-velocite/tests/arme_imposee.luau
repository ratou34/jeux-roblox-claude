-- 🎯 Les duels à arme imposée : le choix dans le menu, personne ne peut changer d'arme, et chacun retrouve la sienne après.
--   lune run tests/arme_imposee.luau build/Hookshot.rbxlx [fichier.json des écrans | -]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local photo, ecrire = require("./photo")(F, if process.args[2] ~= "-" then process.args[2] else nil)
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.ignorer = { Mondes = true }
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Combat = F.requerirServeur(serveur.Combat)
local Etat, DuelLocal = F.requerirClient(F.client.Etat), F.requerirClient(F.client.DuelLocal)
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function etat() local c = config() return c and c:GetAttribute("Etat") end
local function attendre(quoi, limite) local t = F.horloge while etat() ~= quoi and F.horloge - t < limite do F.avancer(0.1) end return etat() == quoi end
local function ennemis(c) local r = {} for _, x in Combattants.dans(J:GetAttribute("Duel")) do if not Combattants.allies(c, x) then table.insert(r, x) end end return r end
local function lignes() local n = 0 for _, a in { "PULSAR", "ÉVENTAIL", "COMÈTE", "AIGUILLE" } do if vu(a) then n += 1 end end return n end

-- (des duels normaux : ceux des débutants sont vérifiés par premier_duel.luau)
table.clear(F.requerirServeur(RS.Shared.Config).DUEL.DEBUTS)
print("Contre un bot, tout le monde au sniper")
DuelLocal.choisirArme("Aiguille") F.avancer(0.3) photo("choix")
F.cliquer("Face à face") F.avancer(4.2) photo("presentation")
verifier(config() ~= nil and config():GetAttribute("Arme") == "Aiguille", "le duel impose l'Aiguille")
verifier(vu("AIGUILLE seulement"), "la présentation le dit")
verifier(attendre("EnCours", 8), "la manche commence") F.avancer(0.3)
local lui = ennemis(J)[1]
verifier(Combat.arme(J) == "Aiguille" and Etat.arme == "Aiguille", "on a l'Aiguille en main")
verifier(Combat.arme(lui) == "Aiguille", "le bot aussi") photo("manche")
verifier(lignes() == 1, "une seule arme dans la liste")
F.action("HookshotArme", true, "One") F.avancer(0.3)
verifier(Etat.arme == "Aiguille" and Combat.arme(J) == "Aiguille", "la touche 1 ne change pas d'arme")
F.dire(J, RS.Remotes.ChangerArme, "Eventail") F.avancer(0.2)
verifier(Combat.arme(J) == "Aiguille", "un message triché non plus : le serveur refuse")
for _ = 1, 30 do F.avancer(0.5) if J.Character then J.Character.Humanoid.Health = 100 end end
verifier(Combat.arme(lui) == "Aiguille", "le bot n'en change jamais")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(2)
verifier(J:GetAttribute("ArmeImposee") == nil, "après le duel, plus rien n'est imposé")
verifier(Etat.arme == "Pulsar", "on retrouve le Pulsar")

print("Entre joueurs")
local B = F.ajouterJoueur("Nova") F.avancer(1)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", nil, "Aiguille") F.dire(B, RS.Remotes.Duel, "chercher", "1V1", nil, "Comete") F.avancer(1.5)
verifier(config() ~= nil and J:GetAttribute("Duel") == B:GetAttribute("Duel") and config():GetAttribute("Arme") == nil, "deux choix différents : toutes les armes")
attendre("EnCours", 10) F.avancer(0.3) F.action("HookshotArme", true, "Three") F.avancer(0.3)
verifier(Etat.arme == "Comete" and Combat.arme(J) == "Comete", "là, on change d'arme librement")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", nil, "Eventail") F.dire(B, RS.Remotes.Duel, "chercher", "1V1", nil, "Eventail") F.avancer(1.5)
verifier(config() ~= nil and J:GetAttribute("Duel") == B:GetAttribute("Duel") and config():GetAttribute("Arme") == "Eventail", "le même choix : arme imposée")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
verifier(Etat.arme == "Comete", `on retrouve l'arme choisie avant ({Etat.arme})`)
F.dire(B, RS.Remotes.Duel, "defier", J, "1V1", nil, "Comete") F.avancer(0.4) photo("invitation")
verifier(vu("COMÈTE seulement"), "l'invitation annonce l'arme")
F.cliquer("ACCEPTER") F.avancer(1.5)
verifier(config() ~= nil and config():GetAttribute("Arme") == "Comete" and Combat.arme(B) == "Comete" and Combat.arme(J) == "Comete", "le défi impose la Comète aux deux")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", nil, "Bazooka") F.dire(B, RS.Remotes.Duel, "chercher", "1V1", nil, { 1 }) F.avancer(1.5)
verifier(config() ~= nil and config():GetAttribute("Arme") == nil, "une arme inventée est ignorée")

print("L'arme surprise")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
DuelLocal.choisirArme("Surprise") F.avancer(0.3) photo("choix_surprise")
verifier(DuelLocal.arme == "Surprise", "on la choisit dans le menu")
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", nil, "Surprise") F.dire(B, RS.Remotes.Duel, "chercher", "1V1", nil, "Surprise") F.avancer(1.5)
verifier(config() ~= nil and J:GetAttribute("Duel") == B:GetAttribute("Duel") and config():GetAttribute("Surprise") == true, "le même choix : duel à arme surprise")
verifier(vu("arme surprise à chaque manche"), "la présentation le dit")
local vues, avant, pareil, main = {}, nil, true, true
for manche = 1, 6 do
	-- (chacun gagne à son tour : le duel dure plus que les quatre armes)
	if not attendre("EnCours", 14) then break end F.avancer(0.3)
	local arme = config():GetAttribute("Arme")
	if manche == 1 then photo("surprise") end
	pareil = pareil and arme ~= avant
	main = main and Combat.arme(J) == arme and Combat.arme(B) == arme and Etat.arme == arme
	if manche <= 4 then vues[arme] = true end
	avant = arme
	local mort = if manche % 2 == 0 then J else B
	local perso = Combattants.personnage(mort) perso.Humanoid.Health = 0
	local t = F.horloge while etat() == "EnCours" and F.horloge - t < 5 do F.avancer(0.1) end
	if manche == 1 then attendre("Depart", 10) F.avancer(0.6) photo("surprise_manche") end
end
local combien = 0 for _ in vues do combien += 1 end
verifier(combien == 4, `les quatre armes passent en quatre manches ({combien})`)
verifier(pareil, "jamais deux fois de suite la même")
verifier(main, "les deux joueurs ont bien la même arme en main, chez eux et au serveur")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
verifier(J:GetAttribute("ArmeImposee") == nil, "après le duel, plus rien n'est imposé")

if ecrire then ecrire() end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else rate .. " problèmes")
if rate > 0 then process.exit(1) end
