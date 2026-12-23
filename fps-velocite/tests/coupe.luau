-- 🏆 La Coupe : trois duels à la suite, la récompense, la défaite, l'abandon.
--   lune run tests/coupe.luau build/Velocite.rbxlx [fichier.json]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Combat, Profil = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Profil)
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function bot() for _, b in Combattants.bots() do if b:GetAttribute("Duel") == J:GetAttribute("Duel") then return b end end end
local function attendre(f, duree) local t = F.horloge while not f() and F.horloge - t < duree do F.avancer(0.1) end return f() end
local parfaites = { [true] = 0, [false] = 0 }
-- finit le duel en cours, gagné ou perdu, et attend l'écran de fin
local function finir(gagner)
	while true do
		local c = config()
		if not attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 14) then break end
		F.avancer(0.2)
		local b = bot()
		if gagner then Combat.infliger(b, 500, J, "Pulsar") else Combat.infliger(J, 500, b, "Pulsar") end
		F.avancer(0.3)
		if gagner and c:GetAttribute("Etat") == "FinManche" then
			-- une manche sur deux : touché avant, donc pas parfaite
			parfaites[vu("MANCHE PARFAITE")] += 1
			attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 14) F.avancer(0.2)
			Combat.infliger(J, 10, bot(), "Pulsar") Combat.infliger(bot(), 500, J, "Pulsar") F.avancer(0.3)
			if c:GetAttribute("Etat") == "FinManche" then parfaites[vu("MANCHE PARFAITE")] += 1 verifier(vu("MANCHE GAGNÉE"), "touché : manche gagnée, mais pas parfaite") end
		end
		if c:GetAttribute("Etat") == "Fin" then break end
	end
	return attendre(function() return vu("MENU") and (vu("VICTOIRE") or vu("DÉFAITE") or vu("CHAMPION")) end, 25)
end
local dernier
local function lancee() -- un nouveau duel, pas celui qui se termine
	local ok = attendre(function() return config() ~= nil and J:GetAttribute("Duel") ~= dernier end, 14)
	dernier = J:GetAttribute("Duel")
	return ok
end
local stats = Profil.donnees(J).stats
photo("accueil") verifier(vu("LA COUPE   +250 ◈ et un coffre") or vu("LA COUPE   +250"), "l'accueil propose la Coupe et ce qu'elle rapporte")
local coffres, arenes, forces = Profil.donnees(J).coffres.Arene or 0, {}, {}
stats.rang_recompense = 3 Profil.fixer(J, "trophees", 400) Profil.envoyer(J)
F.cliquer("LA COUPE")
for tour, nom in { "quart de finale", "demi-finale", "finale" } do
	verifier(lancee() and config():GetAttribute("Coupe") == tour and config():GetAttribute("Manches") == 3, `{nom} : le duel démarre, en 3 manches`)
	F.avancer(1.2) verifier(vu("La Coupe : " .. nom), "la présentation le dit") if tour == 3 then photo("vs_finale") end
	arenes[config():GetAttribute("Carte")] = true
	table.insert(forces, bot():GetAttribute("Force"))
	if tour == 3 then verifier(bot():GetAttribute("Titre") == "champion", "en finale, le tenant du titre") end
	verifier(finir(true), "gagné") F.avancer(2.5) photo("fin_" .. tour)
	if tour < 3 then
		verifier(J:GetAttribute("Coupe") == tour + 1 and vu("DEMI-FINALE") and vu("FINALE") and not vu("CHAMPION"), "le tour suivant est proposé")
		if tour == 1 then F.cliquer("MENU") F.avancer(6) verifier(vu("LA COUPE : DEMI-FINALE"), "on peut passer par le menu et continuer") photo("menu_demi") F.cliquer("LA COUPE") else F.cliquer("FINALE") end
	end
end
local n = 0 for _ in arenes do n += 1 end
verifier(n == 3, "trois arènes différentes")
verifier(vu("CHAMPION") and stats.coupes == 1 and Profil.donnees(J).coffres.Arene == coffres + 1, "la Coupe est gagnée : un coffre")
verifier(vu("Coupe : +250") and J:GetAttribute("Coupe") == nil, "et 250 Éclats, affichés")
verifier(forces[1] < forces[2] and forces[2] < forces[3], `des adversaires de plus en plus forts ({string.format("%.2f %.2f %.2f", forces[1], forces[2], forces[3])})`)
F.cliquer("MENU") F.avancer(6) verifier(vu("LA COUPE   +120") and not vu("et un coffre"), "la deuxième du jour rapporte moins") photo("accueil_2")
-- une défaite : c'est fini
F.cliquer("LA COUPE") verifier(lancee() and config():GetAttribute("Coupe") == 1, "une nouvelle Coupe reprend au quart")
verifier(finir(false), "perdu") F.avancer(2) photo("perdu") verifier(vu("DÉFAITE") and vu("NOUVELLE COUPE") and J:GetAttribute("Coupe") == nil, "une défaite élimine")
-- partir en plein match : éliminé aussi ; lancer un autre duel abandonne la Coupe
F.cliquer("NOUVELLE COUPE") verifier(lancee(), "on recommence") F.avancer(1) F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(1) verifier(J:GetAttribute("Coupe") == nil, "abandonner élimine")
F.avancer(6) F.dire(J, RS.Remotes.Duel, "coupe") verifier(lancee(), "relancée") finir(true) F.avancer(8) verifier(J:GetAttribute("Coupe") == 2, "quart gagné")
F.cliquer("MENU") F.avancer(1) F.dire(J, RS.Remotes.Duel, "chercher", "1V1") verifier(lancee() and J:GetAttribute("Coupe") == nil and config():GetAttribute("Coupe") == nil and config():GetAttribute("Manches") == 5, "un autre duel abandonne la Coupe")
F.dire(J, RS.Remotes.Duel, "coupe") F.avancer(1) verifier(config():GetAttribute("Coupe") == nil, "pas de Coupe pendant un duel")
verifier(parfaites[true] >= 4 and stats.manches_parfaites >= parfaites[true], `manches parfaites annoncées et comptées ({parfaites[true]}, puis {stats.manches_parfaites} au total)`)
verifier(stats.tours_coupe == 4, "quatre tours gagnés en tout")
verifier(stats.coupes == 1, "une seule Coupe comptée")
if ecrire then ecrire() end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
