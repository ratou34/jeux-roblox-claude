-- 🎲 La Folie du jour : chaque règle s'applique vraiment, pas de trophées en jeu, le bonus du jour une seule fois.
--   lune run tests/folie.luau build/Hookshot.rbxlx [fichier.json]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, W = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Combat, Profil, Folies, Parcours = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Profil), F.requerirServeur(RS.Shared.Folies), F.requerirServeur(RS.Shared.Parcours)
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function bot() for _, b in Combattants.bots() do if b:GetAttribute("Duel") == J:GetAttribute("Duel") then return b end end end
local function attendre(f, duree) local t = F.horloge while not f() and F.horloge - t < duree do F.avancer(0.1) end return f() end
local function hum(c) local p = Combattants.personnage(c) return p and p:FindFirstChildOfClass("Humanoid") end
local function etat(e) return attendre(function() local c = config() return c ~= nil and c:GetAttribute("Etat") == e end, 14) end

-- les dix règles, une par jour, et on revient au début
local vues, n = {}, 0
for j = 20000, 20009 do local f = Folies.duJour(j * 86400 + 5) if not vues[f.id] then vues[f.id] = true n += 1 end end
verifier(n == 10 and Folies.duJour(20000 * 86400).id == Folies.duJour(20010 * 86400 + 86399).id, "dix règles, une par jour")

local T0 = 1766400000
local jour = Folies.duJour(T0)
F.cliquer("AUTRES MODES") verifier(vu("FOLIE : ") and vu("+150"), "la page des modes montre la Folie du jour et son bonus : " .. jour.nom) photo("accueil")
local dernier, fixe
local function lancer(id)
	-- on avance le calendrier jusqu'au jour de cette règle
	F.temps = 0 while Folies.duJour(T0 + F.temps).id ~= id do F.temps += 86400 end
	if id == "Dash" then F.temps = fixe or F.temps fixe = F.temps end
	F.dire(J, RS.Remotes.Duel, "chercher", "Folie", "Sas", "Aiguille")
	local ok = attendre(function() return config() ~= nil and J:GetAttribute("Duel") ~= dernier end, 14)
	dernier = J:GetAttribute("Duel")
	return ok
end
local function quitter() F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(2) end
local trophees = Profil.donnees(J).stats.trophees or 0

for _, id in Folies.ORDRE do
	local f = Folies.liste[id]
	verifier(lancer(id), f.nom .. " : le duel part") F.avancer(2.5) verifier(vu("Folie du jour, " .. f.nom), "la règle est annoncée") photo("presentation_" .. id)
	verifier(etat("EnCours"), "la manche commence") F.avancer(0.3)
	local b = bot()
	b:SetAttribute("Force", 0)
	local regle = Folies.de(J)
	verifier(regle ~= nil and Folies.de(b) == regle and (f.melange and not regle.melange or regle == f), "la même règle pour les deux")
	verifier(J:GetAttribute("ArmeImposee") == regle.arme and b:GetAttribute("ArmeImposee") == regle.arme, "arme : " .. (regle.arme or "au choix (le choix du menu ne compte pas)"))
	verifier(math.abs(W.Gravity - Parcours.GRAVITE * (regle.gravite or 1)) < 0.1, `gravité : {math.floor(W.Gravity)}`)
	verifier(vu(regle.nom), "la règle reste écrite sous le score") photo("jeu_" .. id)
	if id == "Verre" then
		Combat.infliger(b, 5, J, "Aiguille") verifier(hum(b).Health <= 0, "une balle suffit")
	elseif id == "Tetes" then
		hum(b).Health = 100 Combat.infliger(b, 20, J, "Pulsar") verifier(math.abs(hum(b).Health - 98) < 0.1, "dans le corps : presque rien")
		Combat.infliger(b, 40, J, "Pulsar", nil, true) verifier(math.abs(hum(b).Health - 34) < 0.1, "dans la tête : énorme")
	elseif id == "Vampire" then
		hum(J).Health, hum(b).Health = 40, 100 Combat.infliger(b, 50, J, "Pulsar") verifier(math.abs(hum(J).Health - 70) < 0.1, "la vie prise revient au tireur")
		hum(b).Health = 100 Combat.infliger(b, 90, J, "Pulsar") verifier(hum(J).Health == 100, "sans dépasser le maximum")
		Combat.infliger(J, 20, J, "Comete") verifier(math.abs(hum(J).Health - 80) < 0.1, "se blesser soi-même ne soigne pas")
	elseif id == "Lune" then
		local r = Combattants.personnage(J).HumanoidRootPart
		F.action("HookshotSaut", true) F.avancer(0.03) F.action("HookshotSaut", false)
		local vy = r.AssemblyLinearVelocity.Y
		verifier(vy * vy / (2 * W.Gravity) > 11, string.format("un saut monte à %.1f studs (8 d'habitude)", vy * vy / (2 * W.Gravity)))
	end
	if id == "Chaos" then
		local tirees = { [regle.id] = true }
		for _ = 1, 2 do
			F.avancer(0.2) Combat.infliger(bot(), 5000, J, "Pulsar", nil, true) F.avancer(0.3) verifier(etat("Depart") and etat("EnCours"), "manche suivante") F.avancer(0.2)
			tirees[Folies.de(J).id] = true
			verifier(math.abs(W.Gravity - Parcours.GRAVITE * (Folies.de(J).gravite or 1)) < 0.1, "la gravité suit la règle : " .. Folies.de(J).nom)
		end
		local k = 0 for _ in tirees do k += 1 end
		verifier(k == 3, "trois règles différentes en trois manches")
	end
	quitter()
	verifier(J:GetAttribute("Folie") == nil and J:GetAttribute("ArmeImposee") == nil and W.Gravity == RS:GetAttribute("Gravite"), "la règle est retirée en sortant")
end
verifier((Profil.donnees(J).stats.trophees or 0) == trophees, "abandonner ne coûte aucun trophée")

-- gagner : pas de trophées, la série ne bouge pas, le bonus une fois par jour
Profil.fixer(J, "trophees", 300) Profil.fixer(J, "serie_duels", 4)
local function gagner()
	for _ = 1, 3 do etat("EnCours") F.avancer(0.2) Combat.infliger(bot(), 5000, J, "Pulsar", nil, true) F.avancer(0.5) end
	return attendre(function() return vu("VICTOIRE") and vu("MENU") end, 25)
end
for i = 1, 2 do
	lancer("Dash")
	verifier(gagner(), "trois manches gagnées, duel gagné") F.avancer(2) photo("fin" .. i)
	verifier(Profil.donnees(J).stats.trophees == 300 and Profil.donnees(J).stats.serie_duels == 4, "ni trophées ni série")
	verifier(vu("Première Folie du jour") == (i == 1), if i == 1 then "le bonus du jour" else "pas deux fois le même jour")
	verifier(vu("rien à perdre ici"), "l'écran de fin le dit")
	F.cliquer("MENU") F.avancer(7)
end
verifier(not vu("+150"), "l'accueil ne promet plus le bonus")
F.cliquer("AUTRES MODES") F.cliquer("FOLIE : ") verifier(attendre(function() return config() ~= nil and J:GetAttribute("Duel") ~= dernier end, 14) and config():GetAttribute("Mode") == "Folie", "le bouton de l'accueil lance la Folie") quitter()

-- entre amis
local B = F.ajouterJoueur("Nova") F.avancer(1)
F.dire(B, RS.Remotes.Duel, "defier", J, "Folie") F.avancer(0.4) verifier(vu("Nova te défie : Dash à gogo"), "un ami peut défier en Folie") photo("invitation")
F.dire(J, RS.Remotes.Duel, "repondre", B, true) F.avancer(1)
verifier(J:GetAttribute("Duel") ~= nil and J:GetAttribute("Duel") == B:GetAttribute("Duel") and J:GetAttribute("Equipe") ~= B:GetAttribute("Equipe"), "et on se bat l'un contre l'autre")
etat("EnCours") verifier(Folies.de(B) == Folies.liste.Dash and Folies.de(J) == Folies.liste.Dash, "la même règle pour les deux joueurs")
quitter()
ecrire()
for _, e in F.erreurs do print("💥 " .. e) end
print(if rate == 0 and #F.erreurs == 0 then "OK" else `{rate} soucis, {#F.erreurs} erreurs`)
process.exit(if rate == 0 and #F.erreurs == 0 then 0 else 1)
