-- 🚪 Fermer le jeu en plein duel compte comme une défaite, et c'est sauvegardé ; pas si le serveur s'arrête.
--   lune run tests/depart.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end

-- joue un duel jusqu'à la phase voulue, fait partir le joueur, et renvoie ce qui est dans la sauvegarde
local function essai(etat, fermeture)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.trophees = {}, false, {}
	F.demarrerServeur() F.connecter() F.avancer(3)
	local J, RS = F.joueur, F.service("ReplicatedStorage")
	local serveur = F.service("ServerScriptService").Serveur
	local Profil, Combat, Combattants = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
	Profil.fixer(J, "trophees", 500) Profil.fixer(J, "serie_duels", 4) Profil.donnees(J).stats.rang_recompense = 9 Profil.envoyer(J)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 14 do F.avancer(0.2) end
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
	t = F.horloge
	while c:GetAttribute("Etat") ~= etat and F.horloge - t < 120 do
		if c:GetAttribute("Etat") == "EnCours" then for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then Combat.infliger(b, 500, J, "Pulsar") end end end
		F.avancer(0.1)
	end
	assert(c:GetAttribute("Etat") == etat, "phase jamais atteinte")
	F.avancer(0.3)
	local avant = Profil.donnees(J).stats.trophees
	if fermeture then coroutine.wrap(F.fermeture)() end
	J.Parent = nil F.signalDe(F.service("Players"), "PlayerRemoving"):tirer(J) F.avancer(12)
	for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
	local _, garde = next(F.magasin)
	verifier(RS.Duels:FindFirstChild(c.Name) == nil, `{etat} : le duel est rangé`)
	return avant, garde.stats, garde, F.trophees["j" .. J.UserId]
end

local avant, s, garde, mondial = essai("EnCours")
verifier(s.trophees < avant and s.trophees >= avant - 60, `jeu fermé en plein duel : {avant} -> {s.trophees} trophées, sauvegardé`)
verifier(s.serie_duels == 0 and s.duels == 1 and #garde.historique == 1 and garde.historique[1].victoire == false, "série arrêtée, défaite dans l'historique")
verifier(mondial == s.trophees, `le classement mondial a le même score ({mondial})`)
avant, s, garde = essai("Fin")
verifier(s.trophees == avant and s.serie_duels == 5 and s.duels == 1 and garde.historique[1].victoire, "jeu fermé après la victoire : rien de perdu")
avant, s, garde = essai("EnCours", true)
verifier(s.trophees == avant and s.serie_duels == 4, "le serveur s'arrête en plein duel : personne n'est puni")
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
