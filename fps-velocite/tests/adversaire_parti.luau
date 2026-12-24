-- 🚪 L'adversaire quitte pendant la présentation, pendant le compte à rebours, ou entre deux manches : on gagne tout de suite.
--   lune run tests/adversaire_parti.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Profil = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Profil)
local Etat, Survol = F.requerirClient(F.client.Etat), F.requerirClient(F.client.Survol)
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function etat() local c = config() return c and c:GetAttribute("Etat") end
local function attendre(e, duree) local t = F.horloge while etat() ~= e and F.horloge - t < duree do F.avancer(0.1) end return etat() == e end
for i, cas in { "pendant la présentation", "pendant le compte à rebours", "entre deux manches" } do
	print("Il part " .. cas)
	local B = F.ajouterJoueur("Ami" .. i) F.avancer(0.5)
	F.dire(B, RS.Remotes.Duel, "defier", J, "1V1", "Sas") F.avancer(0.3)
	F.dire(J, RS.Remotes.Duel, "repondre", B, true) F.avancer(0.3)
	verifier(config() ~= nil and #Combattants.dans(config().Name) == 2, "le duel commence, sans bot")
	attendre("Depart", 10) F.avancer(1)
	if i == 2 then F.avancer(3.6) verifier(etat() == "Depart", "le compte à rebours tourne") end
	if i == 3 then
		attendre("EnCours", 10) F.avancer(0.2)
		Combattants.personnage(B):FindFirstChildOfClass("Humanoid").Health = 0
		verifier(attendre("FinManche", 5), "une manche gagnée") F.avancer(0.5)
	end
	local gagnes, etats = Profil.donnees(J).stats.duels_gagnes or 0, {}
	local c, restent = config(), 0
	c:GetAttributeChangedSignal("Etat"):Connect(function() table.insert(etats, c:GetAttribute("Etat")) restent = #Combattants.dans(c.Name) end)
	F.retirerJoueur(B) F.avancer(0.6)
	verifier(table.concat(etats, " ") == "Fin", "le duel finit tout de suite (" .. table.concat(etats, " ") .. ")")
	verifier(restent == 1, "aucun bot n'est venu pour rien")
	F.avancer(3)
	verifier(vu("VICTOIRE") and vu("quitté") and (Profil.donnees(J).stats.duels_gagnes or 0) == gagnes + 1, "victoire : l'adversaire a quitté")
	verifier(not Etat.fige and not Etat.survol, "l'arène n'est plus survolée, on n'est plus figé")
	F.avancer(6) F.cliquer("MENU") F.avancer(1)
	verifier(J:GetAttribute("Duel") == nil and #RS.Duels:GetChildren() == 0 and vu("1V1"), "retour au menu")
end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
