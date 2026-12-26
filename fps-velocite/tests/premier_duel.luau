-- 🚀 Un tout nouveau joueur : après le chargement, on lui propose son premier duel, qui part tout seul contre un bot facile.
--   [TACTILE=1 ECRAN=667x375] lune run tests/premier_duel.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(langue)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = {}, false
	F.donnees[F.service("LocalizationService")].extra.RobloxLocaleId = langue or "fr-fr"
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F, F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
end
local function carte(F) return F.joueur.PlayerGui:FindFirstChild("PremierDuel").Enabled end
local function charge(F) F.joueur:SetAttribute("Charge", true) F.avancer(0.5) end -- (comme l'écran de chargement quand il s'en va)
local function erreurs(F) for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end end
local function dansUnDuel(F, duree) local t = F.horloge while not F.joueur:GetAttribute("Duel") and F.horloge - t < duree do F.avancer(0.1) end return F.joueur:GetAttribute("Duel") ~= nil, F.horloge - t end

do -- 1. il ne touche à rien
	local F = lancer()
	local photo, ecrire = require("./photo")(F, process.args[2])
	verifier(not carte(F), "pendant le chargement : rien")
	charge(F)
	verifier(carte(F), "chargement fini : la carte est là") photo("premier_duel") ecrire()
	local ok, t = dansUnDuel(F, 12)
	verifier(ok and t > 4 and t < 7, string.format("le duel part tout seul (%.1f s)", t))
	verifier(not carte(F), "la carte s'en va")
	F.avancer(1)
	local n, force = 0, 1
	for _, b in F.requerirServeur(F.service("ReplicatedStorage").Shared.Combattants).bots() do if b:GetAttribute("Duel") == F.joueur:GetAttribute("Duel") then n += 1 force = b:GetAttribute("Force") end end
	verifier(n == 1 and force < 0.4, string.format("contre un seul bot, facile (force %.2f)", force))
	local RS = F.service("ReplicatedStorage")
	local carteDuel = RS.Duels:FindFirstChild(F.joueur:GetAttribute("Duel")):GetAttribute("Carte")
	verifier(table.find(F.requerirServeur(RS.Shared.Config).DUEL.ARENES_PREMIER, carteDuel) ~= nil, `dans une arène simple ({carteDuel})`)
	local config = RS.Duels:FindFirstChild(F.joueur:GetAttribute("Duel"))
	verifier(config:GetAttribute("Manches") == 2, `un duel court : premier à {config:GetAttribute("Manches")} manches`)
	-- il est perdu : il ne bouge pas, ne tire pas. Le bot doit lui laisser le temps de comprendre
	local function attendre(etat, duree) local t0 = F.horloge while config:GetAttribute("Etat") ~= etat and F.horloge - t0 < duree do F.avancer(0.1) end return F.horloge - t0 end
	attendre("EnCours", 15)
	local tenu = attendre("FinManche", 90)
	verifier(tenu > 20, string.format("immobile, il tient %.0f s (avant : souvent 7 à 23 s)", tenu))
	-- (parfois la mort subite arrive d'abord et le bot, qui a moins de vie, tombe le premier : on perd alors la suivante)
	if (config:GetAttribute("Score2") or 0) == 0 then
		attendre("EnCours", 10) F.joueur.Character.Humanoid.Health = 0 F.avancer(0.2) attendre("FinManche", 10)
	end
	verifier(config:GetAttribute("Score2") == 1, "il a perdu une manche")
	attendre("EnCours", 10)
	for _, b in F.requerirServeur(RS.Shared.Combattants).bots() do if b:GetAttribute("Duel") == config.Name then local mene = config:GetAttribute("Score2") > config:GetAttribute("Score1") -- (à 1 partout, le bot garde sa force)
		verifier(if mene then b:GetAttribute("Force") < force else b:GetAttribute("Force") == force, string.format("%s (%.2f)", if mene then "il perd : le bot tape moins fort" else "1 partout : le bot ne change pas", b:GetAttribute("Force"))) end end
	erreurs(F)
end
do -- 2. il clique JOUER : aucune attente
	local F = lancer() charge(F)
	local ecran = F.joueur.PlayerGui.PremierDuel
	if process.env.TACTILE == "1" then -- au doigt, il choisit d'abord son tir : à la main au départ
		local Reglages = F.requerirClient(F.client.Reglages)
		verifier(not Reglages.valeurs.tirAuto, "au départ : tir à la main")
		F.avancer(4) F.appuyer(ecran:FindFirstChild("Tir2", true)) F.avancer(4)
		verifier(Reglages.valeurs.tirAuto and carte(F), "AUTOMATIQUE : allumé, et le compte à rebours repart de zéro")
		F.appuyer(ecran:FindFirstChild("Tir1", true)) F.avancer(0.2)
		verifier(not Reglages.valeurs.tirAuto, "À LA MAIN : éteint")
	end
	for _, b in F.boutons() do if b:IsDescendantOf(ecran) and not b.Name:match("^Tir%d") then F.appuyer(b) break end end -- (le premier bouton : JOUER)
	local ok, t = dansUnDuel(F, 5)
	verifier(ok and t < 1, string.format("JOUER : le duel commence tout de suite (%.1f s)", t)) erreurs(F)
end
do -- 3. il préfère le menu ; puis 1V1
	local F = lancer() charge(F)
	F.cliquer("VOIR LE MENU") F.avancer(12)
	verifier(not carte(F) and F.joueur:GetAttribute("Duel") == nil, "VOIR LE MENU : rien ne part tout seul") erreurs(F)
end
do -- 4. ceux qui ont déjà joué
	local F, Profil = lancer()
	Profil.donnees(F.joueur).stats.duels = 1 Profil.envoyer(F.joueur) F.avancer(0.5) charge(F)
	verifier(not carte(F), "déjà joué : pas de carte") F.avancer(8)
	verifier(F.joueur:GetAttribute("Duel") == nil, "et rien ne part tout seul") erreurs(F)
end
do -- 5. un tricheur ou un habitué demande encore le premier duel : la file normale
	local F, Profil = lancer()
	Profil.donnees(F.joueur).stats.duels = 5
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "premier") F.avancer(0.3)
	verifier(F.joueur:GetAttribute("Duel") == nil, "habitué : il passe par la file normale")
	verifier(dansUnDuel(F, 20), "et trouve un duel") erreurs(F)
end
do -- 6. en anglais
	local F = lancer("en-us") charge(F)
	local t = table.concat(F.textes(), "|")
	verifier(t:find("YOUR FIRST DUEL", 1, true) and t:find("SEE THE MENU", 1, true) and t:find("Starting in", 1, true) and t:find("easy bot", 1, true), "tout est en anglais") erreurs(F)
end
do -- 7. deuxième, troisième, quatrième duel ; et ce qui part aux Analyses
	for deja, prevu in { [1] = 2, [2] = 2, [3] = 5 } do
		local F, Profil = lancer()
		Profil.donnees(F.joueur).stats.duels = deja Profil.envoyer(F.joueur) F.avancer(0.5) charge(F)
		F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1")
		local ok, t = dansUnDuel(F, 20)
		local manches = ok and F.service("ReplicatedStorage").Duels:FindFirstChild(F.joueur:GetAttribute("Duel")):GetAttribute("Manches")
		verifier(ok and manches == prevu and (t < 1) == (deja < 3), string.format("duel n°%d : premier à %s, trouvé en %.1f s", deja + 1, tostring(manches), t)) erreurs(F)
	end
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
