-- 💌 Inviter un ami, l'arrivée d'un ami, et les étapes d'un nouveau joueur envoyées aux Analyses.
--   lune run tests/invitations.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function erreurs(F) for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end end
local function lancer(avant)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = {}, false
	if avant then avant(F) end
	F.publier() F.demarrerServeur() F.connecter() F.avancer(3)
	return F
end
local function etapes(F) local l = {} for _, a in F.analyses do if a[1] == "etape" and a.qui == F.joueur.Name then table.insert(l, a[2]) end end return table.concat(l, " ") end

-- un nouveau joueur : ses étapes, dans l'ordre et une seule fois
local F = lancer()
local photo, ecrire = require("./photo")(F, process.args[2])
verifier(etapes(F) == "1", `il arrive, son écran charge encore (étapes {etapes(F)})`)
F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Profil, "charge") F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Profil, "charge") F.avancer(0.2)
local function comptes(F, nom) local l = {} for _, a in F.analyses do if a[1] == "compte" and a[2] == nom then table.insert(l, a.n or a[3] or 0) end end return l end
verifier(etapes(F) == "1 2" and #comptes(F, "Chargement en secondes") == 1, `il voit le menu (étapes {etapes(F)}), et on sait combien de secondes il a attendu`)
F.cliquer("JOUER ENTRE AMIS") F.avancer(0.3) photo("seul")
F.cliquer("INVITER UN AMI") F.avancer(0.2)
verifier(F.invitations == 1, "INVITER UN AMI ouvre la fenêtre de Roblox")
F.amis.Lea = true
local lea = F.ajouterJoueur("Lea") F.avancer(1) photo("ami")
verifier(table.concat(F.textes(), "|"):find("est là", 1, true) ~= nil, "un ami arrive : on le dit, et on montre où le défier")
local serveur0 = F.service("ServerScriptService").Serveur
local Amis = F.requerirServeur(serveur0.Amis)
verifier(F.joueur:GetAttribute("Amis") == 1 and lea:GetAttribute("Amis") == 1 and Amis.part(F.joueur) == 1.2, "un ami est là : +20 % d'Éclats, pour les deux")
verifier(table.concat(F.textes(), "|"):find("Un ami est là", 1, true) ~= nil, "et c'est écrit")
local inconnu = F.ajouterJoueur("Inconnu") F.avancer(1)
verifier(inconnu:GetAttribute("Amis") == nil and Amis.part(inconnu) == 1, "quelqu'un d'autre n'a pas le bonus") F.retirerJoueur(inconnu) F.avancer(0.3)
F.cliquer("INVITER UN AMI") F.avancer(0.2) verifier(F.invitations == 2, "on peut encore inviter quand quelqu'un est là")
F.retirerJoueur(lea) F.avancer(0.5)
verifier(F.joueur:GetAttribute("Amis") == nil and Amis.part(F.joueur) == 1, "il part : plus de bonus")
local RS = F.service("ReplicatedStorage")
local serveur = F.service("ServerScriptService").Serveur
local Combat, Combattants = F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
local J = F.joueur
local function duel(avantMenu)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 20 do F.avancer(0.2) end
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
	F.avancer(0.5)
	local force for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then force = b:GetAttribute("Force") end end
	t = F.horloge
	while J:GetAttribute("Duel") and F.horloge - t < 200 do
		if c:GetAttribute("Etat") == "EnCours" then for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then Combat.infliger(b, 500, J, "Pulsar") end end end
		F.avancer(0.15)
	end
	F.avancer(1) if avantMenu then F.avancer(6) avantMenu() end F.cliquer("MENU") F.avancer(3)
	return force
end
local f1 = duel(function() verifier(not table.concat(F.textes(), "|"):find("Précision", 1, true) and table.concat(F.textes(), "|"):find("Offert, gagné ou perdu", 1, true) ~= nil, "premier duel : l'écran court") end)
verifier(etapes(F) == "1 2 3 4 5", `après son premier duel : {etapes(F)}`)
local f2 = duel(function() verifier(table.concat(F.textes(), "|"):find("OUVRIR MON COFFRE", 1, true) ~= nil, "deuxième duel : un coffre à ouvrir, à la place") end)
local ami = F.ajouterJoueur("Zoe") F.avancer(1)
F.retirerJoueur(ami) F.avancer(0.5) verifier(F.favoris == 0, "deux victoires : on ne demande rien")
local f3 = duel() verifier(F.favoris == 1, `3e victoire, de retour au menu : proposé en favori ({F.favoris} fois)`)
duel(function()
	local n = F.invitations photo("fin_seul") F.cliquer("INVITER UN AMI") F.avancer(0.2)
	local boutons = 0 for _, t in F.textes() do if t == "INVITER UN AMI" then boutons += 1 end end
	verifier(boutons == 1 and F.invitations == n + 1, "seul contre des bots : la fin du duel propose d'inviter un ami")
end) verifier(F.favoris == 1, "plus jamais ensuite")
verifier(f1 < 0.2 and f2 < 0.25 and f3 < 0.35, `bots de plus en plus forts pendant les 3 premiers duels : {f1}, {f2}, puis {f3}`)
verifier(etapes(F) == "1 2 3 4 5 6 7", `après trois duels : {etapes(F)}`)
local finis = 0 for _, a in F.analyses do if a[1] == "compte" and string.sub(a[2], 1, 9) == "Duel fini" then finis += 1 end end
verifier(finis == 4, `{finis} duels comptés`)
ecrire() erreurs(F)

-- un ancien joueur ne compte pas comme un nouveau ; sans droit d'inviter, pas de bouton ; service en panne : on joue
F.avancer(125) -- (le temps que son profil soit sauvegardé)
local garde = F.magasin
F = lancer(function(f) f.magasin = garde f.invitationInterdite = true end)
verifier(F.favoris == 0, "il revient demain : on ne redemande pas")
verifier(etapes(F) == "", `un ancien joueur ne refait pas les étapes ({etapes(F)})`)
F.cliquer("JOUEURS") F.avancer(0.3)
verifier(not table.concat(F.textes(), "|"):find("INVITER UN AMI", 1, true), "pas le droit d'inviter : pas de bouton") erreurs(F)
F = lancer(function(f) f.analysesPanne = true end) F.avancer(1)
verifier(#F.analyses == 0, "Analyses en panne : le jeu continue") erreurs(F)
-- il s'en va au milieu de son premier duel, ou pendant le chargement
for _, enDuel in { true, false } do
	F = lancer()
	if enDuel then
		F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Profil, "charge")
		F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "premier") F.avancer(12)
	end
	local avant = #F.analyses
	F.retirerJoueur(F.joueur) F.avancer(0.5)
	local parti = #comptes(F, if enDuel then "Quitte son premier duel" else "Part pendant le chargement")
	-- (un duel quitté compte comme joué : la forge lui prépare quand même un skin pour demain)
	local forge = #comptes(F, "Forge : toute seule")
	verifier(parti == 1 and forge == (if enDuel then 1 else 0) and #F.analyses == avant + 1 + forge, if enDuel then "il ferme le jeu pendant son premier duel : on le sait" else "il part pendant le chargement : on le sait") erreurs(F)
end
-- il s'arrête après son premier duel : devant l'écran de fin, ou après avoir choisi MENU ?
for _, menu in { false, true } do
	F = lancer()
	local RS, J = F.service("ReplicatedStorage"), F.joueur
	local serveur = F.service("ServerScriptService").Serveur
	local Combat, Combattants = F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
	F.dire(J, RS.Remotes.Duel, "premier") F.avancer(1)
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
	local t = F.horloge
	while c:GetAttribute("Etat") ~= "Fin" and F.horloge - t < 60 do
		F.avancer(0.2)
		if c:GetAttribute("Etat") == "EnCours" then for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then Combat.infliger(b, 500, J, "Pulsar") end end end
	end
	F.avancer(6.5)
	if menu then F.cliquer("MENU") F.avancer(1) end
	F.retirerJoueur(J) F.avancer(0.5)
	local ecran, auMenu, choisi = comptes(F, "Part après un duel : écran de fin"), comptes(F, "Part après un duel : menu"), comptes(F, "Après le premier duel : MENU")
	verifier(((ecran[1] or auMenu[1]) or 0) >= 5 and #ecran == (if menu then 0 else 1) and #auMenu == (if menu then 1 else 0) and #choisi == #auMenu, `il part après un duel, {if menu then "depuis le menu" else "devant l'écran de fin"} : on le sait ({(ecran[1] or auMenu[1])} s après)`) erreurs(F)
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
