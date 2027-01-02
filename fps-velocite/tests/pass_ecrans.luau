-- 🎫 Le pass de saison et les packs à l'écran : l'onglet PASS, le panneau de l'accueil, la fin d'un duel, la boutique.
--   [TACTILE=1 ECRAN=667x375] [LANGUE=en] lune run tests/pass_ecrans.luau build/Hookshot.rbxlx <fichier.json des écrans, ou ->
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local tr = function(t) return t end
local function vu(t) return table.concat(F.textes(), "|"):find(tr(t), 1, true) ~= nil end
F.magasin, F.studio, F.passes, F.temps = {}, false, {}, 4 * 3600
F.prixRobux = { [301] = 79, [302] = 199, [303] = 799, [304] = 1999, [401] = 249 }
local RS = F.service("ReplicatedStorage")
local ENVENTE = process.env.SANSID ~= "1" -- (SANSID=1 : rien n'est encore créé sur le site de Roblox)
for _, C in { F.requerirServeur(RS.Shared.Config), F.requerirClient(RS.Shared.Config) } do
	local n = if ENVENTE then 1 else 0
	C.ROBUX.PASSES, C.ROBUX.PASS_SAISON = { DEPART = 301 * n, VIP = 302 * n, SAKURA = 303 * n, PHOENIX = 304 * n }, 401 * n
end
F.demarrerServeur() F.connecter() F.avancer(3)
if process.env.LANGUE then tr = F.requerirClient(F.client.Langue).traduire end
local J = F.joueur
local serveur = F.service("ServerScriptService").Serveur
local P, Combat, Co = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
J:SetAttribute("Charge", true) F.avancer(1.5)
F.cliquer("VOIR LE MENU") F.avancer(1)
local racine = J.PlayerGui.MenuHookshot.Racine
photo("menu_debut")
local page = racine:FindFirstChild("PageCadeaux", true) -- (rangée derrière l'accueil ; un nouveau joueur n'y va qu'après son premier duel)
local ecrits = {} for _, o in page:GetDescendants() do if o:IsA("TextLabel") then table.insert(ecrits, o.Text) end end
verifier(table.find(ecrits, "Pass de saison, niveau 0") and table.concat(ecrits, "|"):find("×2", 1, true) ~= nil, "la page des cadeaux montre le pass et la prochaine heure dorée")

-- son deuxième duel (après le tout premier, l'écran de fin est court : tests/debutants.luau), puis l'écran de fin
P.donnees(J).stats.duels, P.donnees(J).stats.debuts = 1, 1 P.envoyer(J) F.avancer(0.5)
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function attendre(f, s) local t = F.horloge while not f() and F.horloge - t < s do F.avancer(0.1) end end
F.dire(J, RS.Remotes.Duel, "chercher", "1V1") attendre(config, 20)
local c = config()
while c.Parent and c:GetAttribute("Etat") ~= "Fin" do
	attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 30)
	if c:GetAttribute("Etat") ~= "EnCours" then break end
	F.avancer(0.6)
	for _, b in Co.bots() do if b:GetAttribute("Duel") == c.Name then Combat.infliger(b, 500, J, "Pulsar") end end
	attendre(function() return c:GetAttribute("Etat") ~= "EnCours" end, 5)
end
attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 20) F.avancer(3)
photo("fin")
verifier(vu("PASS, niveau 1") and vu("+100") and vu("Niveau gagné : ta récompense t'attend"), "la fin du duel : +100 points, et une récompense")
F.cliquer("PASS, niveau 1") F.avancer(2)
verifier(not J.PlayerGui.ResultatDuel.Enabled and vu("PASS DE SAISON"), "un clic dessus ouvre le pass")
photo("pass")
verifier(vu("PREMIUM") == ENVENTE, if ENVENTE then "la piste premium est proposée" else "sans produit : pas de piste premium")
if ENVENTE then verifier(vu("249"), "avec son prix") end
local eclats = P.donnees(J).eclats
F.cliquer("RÉCUPÉRER") F.avancer(1)
verifier(P.donnees(J).eclats == eclats + 100 and vu("Récompense récupérée !"), "RÉCUPÉRER : +100 Éclats")
verifier(vu("JOUER EN 1V1"), "le bouton propose ensuite de jouer")
P.donnees(J).pass.points = 1200 P.donnees(J).pass.gratuit = 6 P.envoyer(J) F.avancer(1)
photo("pass_milieu")
local function tout() return `TOUT RÉCUPÉRER ({F.requerirClient(RS.Shared.PassSaison).aPrendre(P.donnees(J).pass)})` end
verifier(vu(tout()), "plusieurs récompenses : tout récupérer")
if ENVENTE then
	F.payer(J, 401, "r1") F.avancer(1) photo("pass_premium")
	verifier(vu("PREMIUM ACTIF") and vu("MERCI !"), "premium payé : c'est affiché")
	F.cliquer(tout()) F.avancer(1) photo("pass_pris")
end
F.cliquer("COFFRES") F.avancer(0.5) F.cliquer("JOUER") F.avancer(0.6) photo("menu")
F.cliquer("BOUTIQUE") F.avancer(1) photo("boutique")
verifier(vu("PACKS") == ENVENTE, "la boutique : les packs")
if ENVENTE then
	for _, x in { { "Pack de départ", "79", "depart" }, { "VIP", "199", "vip" }, { "Collection Phoenix", "1999", "phoenix" } } do
		F.cliquer(x[1]) F.avancer(1) photo("pack_" .. x[3])
		verifier(vu(x[2]) and racine:FindFirstChild("FichePack", true).Visible, `{x[1]} : contenu et prix`)
	end
	F.cliquer("Pack de départ") F.avancer(0.5)
	F.acheterPasse(J, 301) F.avancer(1) photo("pack_achete")
	verifier(vu("À TOI") and vu("À toi"), "acheté : à toi")
	F.acheterPasse(J, 302) F.avancer(1)
end
F.onglet("Arsenal") F.avancer(1) F.cliquer("TRAÎNÉE") F.avancer(1) photo("arsenal")
verifier(vu("Ailes boréales") == ENVENTE and vu("Sillage royal") == ENVENTE, if ENVENTE then "l'arsenal montre les objets réservés" else "l'arsenal ne montre pas ce qui ne peut pas s'obtenir")
ecrire()
for i, x in F.erreurs do if type(i) == "number" then rate += 1 print("  💥 " .. x) end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
