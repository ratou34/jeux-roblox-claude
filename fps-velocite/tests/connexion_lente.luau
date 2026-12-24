-- 🐌 Avec une connexion lente, chaque balle vue à l'écran compte aussi pour le serveur, chargeur après chargeur.
--   lune run tests/connexion_lente.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(3) F.cliquer("GRANDE ARÈNE") F.avancer(9)
local J, Etat = F.joueur, F.requerirClient(F.client.Etat)
local Combat, Armes = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat), F.requerirServeur(RS.Shared.Armes)
J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 1e6, 1e6
local DT = 1 / 60
local ecran, avant = 0, Etat.dernierTir
local function image() F.avancer(DT, DT) if Etat.dernierTir ~= avant then avant = Etat.dernierTir ecran += 1 end end
for _, reseau in { { 0, 0 }, { 80, 0 }, { 200, 0 }, { 400, 0 }, { 60, 40 }, { 100, 90 }, { 200, 150 } } do
	local ping, gigue = reseau[1], reseau[2]
	F.latence, F.gigue = if ping > 0 then ping / 2000 else nil, gigue / 1000
	for _, nom in { "Pulsar", "Eventail", "Aiguille" } do
		local arme = Armes.liste[nom]
		Etat.commandes["Arme" .. table.find(Armes.ORDRE, nom)](true) for _ = 1, 60 do image() end
		Etat.commandes.HookshotRecharge(true) for _ = 1, 240 do image() end
		Combat.remettreVisee(J) ecran = 0
		-- la gâchette enfoncée sans arrêt pendant trois chargeurs (il se recharge tout seul)
		local fin = F.horloge + 3 * (arme.chargeur / arme.cadence + arme.rechargement) - 0.5
		while F.horloge < fin do Etat.commandes.HookshotTir(true) image() if not arme.auto then Etat.commandes.HookshotTir(false) end end
		Etat.commandes.HookshotTir(false) for _ = 1, 40 do image() end
		local serveur = Combat.visee(J).tirs
		verifier(ecran > arme.chargeur * 2 and serveur == ecran, `{ping} ms{if gigue > 0 then ` irrégulier (+0 à {gigue})` else ""}, {nom} : {ecran} balles à l'écran, {serveur} comptées`)
	end
end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
