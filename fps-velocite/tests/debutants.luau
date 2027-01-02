-- 🧭 Les premiers duels d'un nouveau joueur : la flèche vers l'adversaire, l'escalier de difficulté, l'aide à la visée, les cadeaux, le duel suivant.
--   [TACTILE=1 ECRAN=667x375] lune run tests/debutants.luau build/Hookshot.rbxlx [fichier.json des écrans, ou -] [fleche | escalier | suite | arene]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local rate = 0
local images = if process.args[2] ~= "-" then process.args[2] else nil
local function partie(nom) return process.args[3] == nil or process.args[3] == nom end
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function erreurs(F) for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end end

local function lancer(stats)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = {}, false
	F.demarrerServeur() F.connecter() F.avancer(3)
	local J, RS = F.joueur, F.service("ReplicatedStorage")
	local serveur = F.service("ServerScriptService").Serveur
	local P = F.requerirServeur(serveur.Profil)
	for k, v in stats or {} do P.donnees(J).stats[k] = v end
	P.envoyer(J) F.avancer(0.5)
	local x = { F = F, J = J, RS = RS, P = P, Combat = F.requerirServeur(serveur.Combat), Combattants = F.requerirServeur(RS.Shared.Combattants), stats = function() return P.donnees(J).stats end }
	function x.config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
	function x.bot() local id = J:GetAttribute("Duel") for _, b in x.Combattants.bots() do if b:GetAttribute("Duel") == id then return b end end return nil end
	function x.attendre(f, duree) local t = F.horloge while not f() and F.horloge - t < duree do F.avancer(0.1) end return f() end
	function x.duel() F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas") return x.attendre(function() return x.config() ~= nil end, 20) end
	-- joue toutes les manches ; `gagne` : c'est le joueur qui les gagne
	function x.finir(gagne)
		local c = x.config()
		while c.Parent and c:GetAttribute("Etat") ~= "Fin" do
			if not x.attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 30) then break end
			F.avancer(0.3)
			if gagne then x.Combat.infliger(x.bot(), 500, J, "Pulsar") else J.Character.Humanoid.Health = 0 end
			x.attendre(function() return c:GetAttribute("Etat") ~= "EnCours" end, 5)
		end
		F.avancer(0.5)
	end
	return x
end

if partie("fleche") then
print("La flèche")
do
	local x = lancer() local F, J = x.F, x.J
	local photo, ecrire = require("./photo")(F, images)
	x.duel()
	local c = x.config()
	verifier(c:GetAttribute("Debut") == 1 and c:GetAttribute("Aide") == 2, "tout premier duel : première marche, visée très aidée")
	verifier(not J.PlayerGui.Boussole.Enabled, "rien pendant le compte à rebours")
	x.attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 15)
	local bot = x.Combattants.personnage(x.bot())
	verifier(bot.Humanoid.MaxHealth == 65, "un bot à 65 points de vie")
	x.bot():SetAttribute("Force", 0)
	local ecran = J.PlayerGui.Boussole.Racine
	local fleche, losange
	for _, o in ecran:GetChildren() do if o:IsA("Frame") then if o:FindFirstChildOfClass("Frame") then fleche = o else losange = o end end end
	-- le bot est posé où on veut autour du joueur
	local function essayer(devant, droite, duree)
		local r = J.Character.HumanoidRootPart
		local t = F.horloge
		while F.horloge - t < duree do
			bot:PivotTo(CF.new(r.Position + V.new(droite, 0, -devant)))
			F.regard = CF.new()
			F.avancer(0.05, 1 / 60)
		end
	end
	essayer(-30, 0, 1.2) photo("fleche")
	verifier(J.PlayerGui.Boussole.Enabled and fleche.Visible and not losange.Visible, "derrière lui : la flèche")
	verifier(math.abs(math.abs(fleche.Rotation) - 180) < 25, string.format("elle montre l'arrière (%.0f°)", fleche.Rotation))
	essayer(0, 30, 1.2)
	verifier(fleche.Visible and math.abs(fleche.Rotation - 90) < 25, string.format("à droite : elle montre la droite (%.0f°)", fleche.Rotation))
	essayer(0, -30, 1.2)
	verifier(fleche.Visible and math.abs((fleche.Rotation + 90 + 180) % 360 - 180) < 25, string.format("à gauche : elle montre la gauche (%.0f°)", fleche.Rotation))
	-- devant lui : rien s'il le voit, un losange s'il y a un mur entre eux (on essaie plusieurs places)
	-- (depuis la vraie caméra, comme le jeu ; caché : le corps et la tête à la fois. La vue bouge un peu : au bord d'un mur,
	-- il apparaît et disparaît sans arrêt ; ces places-là ne prouvent rien, on ne les compte pas)
	local function cache()
		local oeil, b = F.service("Workspace").CurrentCamera.CFrame.Position, bot.HumanoidRootPart.Position
		return (F.murs(oeil, b - oeil) and F.murs(oeil, b + V.new(0, 1.8, 0) - oeil)) and true or false
	end
	local vus, caches, limites, justes = 0, 0, 0, true
	for _, d in { 4, 7, 12, 20, 30, 45, 60, 80 } do
		essayer(d, d * 0.15, 0.4)
		local non, oui = 0, 0
		for _ = 1, 20 do essayer(d, d * 0.15, 0.05) if cache() then oui += 1 else non += 1 end end
		local montre = J.PlayerGui.Boussole.Enabled
		if oui > 0 and non > 0 then limites += 1 print(`    à {d} : au bord d'un mur, caché {oui} fois sur {oui + non}`) continue end
		if oui > 0 then caches += 1 photo("losange") else vus += 1 end
		local juste = if oui > 0 then montre and losange.Visible and not fleche.Visible else not montre
		if not juste then print("    à", d, "caché", oui > 0, "montré", montre, "losange", losange.Visible) end
		justes = justes and juste
	end
	verifier(justes and vus > 0 and caches > 0, `devant lui : rien quand il le voit ({vus} fois), un losange derrière un mur ({caches} fois)`)
	F.regard = nil
	ecrire()
	erreurs(F)
end
do
	local x = lancer({ duels = 30, marche = 7 }) x.duel()
	verifier(x.config():GetAttribute("Debut") == nil and x.config():GetAttribute("Aide") == nil and x.config():GetAttribute("Manches") == 5, "un habitué : duel normal, sans aide")
	x.attendre(function() return x.config():GetAttribute("Etat") == "EnCours" end, 15) x.F.avancer(3)
	verifier(not x.J.PlayerGui.Boussole.Enabled, "et jamais de flèche") erreurs(x.F)
end

end

if partie("escalier") then
print("L'escalier et les cadeaux")
do
	local x = lancer() local F, J, stats = x.F, x.J, x.stats
	local eclats, arene, forge = x.P.donnees(J).eclats, x.P.donnees(J).coffres.Arene or 0, x.P.donnees(J).coffres.Forge or 0
	local photo, ecrire = require("./photo")(F, images and images:gsub("%.json", "2.json"))
	x.duel() x.finir(true)
	verifier(stats().marche == 2 and stats().debuts == 1, `gagné : marche {stats().marche}, cadeau n°{stats().debuts}`)
	verifier(x.P.donnees(J).eclats >= eclats + 200, `+200 Éclats ({eclats} → {x.P.donnees(J).eclats})`)
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(1) photo("fin1")
	local t = table.concat(F.textes(), "|")
	verifier(t:find("Duel 1", 1, true) and t:find("Coffre d'arène", 1, true) and t:find("Coffre de la forge", 1, true), "l'écran de fin montre les trois cadeaux")
	verifier(not t:find("Précision", 1, true) and not t:find("Bien joué !", 1, true) and not t:find("INVITER UN AMI", 1, true) and not t:find("CHOISIS TON SKIN", 1, true) and t:find("Offert, gagné ou perdu", 1, true), "… et rien d'autre : ni tableau, ni forge, ni phrases")
	verifier(t:find("DUEL SUIVANT", 1, true) and not t:find("DUEL SUIVANT  ", 1, true), "il n'a pas tiré : le duel suivant ne part pas tout seul")
	F.avancer(14) verifier(J:GetAttribute("Duel") == nil, "… et 14 s après, il est toujours là")
	F.cliquer("MENU") F.avancer(1)
	verifier(table.concat(F.textes(), "|"):find("Un coffre à gagner", 1, true) ~= nil, "au menu, la case 1V1 annonce le coffre du deuxième duel")
	x.duel()
	verifier(x.config():GetAttribute("Debut") == 2, "deuxième duel : une marche plus haut")
	x.finir(false)
	verifier(stats().marche == 1 and stats().debuts == 2 and (x.P.donnees(J).coffres.Arene or 0) == arene + 1, "perdu : une marche de moins, et le coffre d'arène quand même")
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(8)
	verifier(table.concat(F.textes(), "|"):find("Bien joué !", 1, true) ~= nil and table.concat(F.textes(), "|"):find("Offert, gagné ou perdu", 1, true) == nil, "après le deuxième : l'écran complet")
	F.cliquer("OUVRIR MON COFFRE") F.avancer(12) photo("coffre")
	F.cliquer("ÉQUIPER") F.avancer(0.5) photo("coffre_equipe")
	verifier((x.P.donnees(J).coffres.Arene or 0) == arene, "« OUVRIR MON COFFRE » l'ouvre tout de suite")
	verifier(table.concat(F.textes(), "|"):find("DUEL SUIVANT", 1, true) ~= nil and not table.concat(F.textes(), "|"):find("PLUS DE COFFRE", 1, true), "puis propose le duel suivant")
	F.cliquer("DUEL SUIVANT") x.attendre(function() return x.config() ~= nil end, 20)
	verifier(x.config() ~= nil and not F.requerirClient(F.client.Etat).pageOuverte, "et il y part")
	verifier(x.config():GetAttribute("Debut") == 1 and x.config():GetAttribute("Manches") == 2, "troisième duel : on redescend, premier à 2")
	-- cette fois il tire
	x.attendre(function() return x.config():GetAttribute("Etat") == "EnCours" end, 15)
	x.finir(true)
	verifier(stats().debuts == 3 and (x.P.donnees(J).coffres.Forge or 0) == forge + 1, "troisième cadeau : le coffre de la forge")
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(1) photo("fin3") ecrire()
	F.cliquer("OUVRIR MON COFFRE") F.avancer(9)
	verifier(not J.PlayerGui.ResultatDuel.Enabled and F.requerirClient(F.client.Etat).pageOuverte and table.concat(F.textes(), "|"):find("DUEL SUIVANT", 1, true) ~= nil and (x.P.donnees(J).coffres.Forge or 0) == forge, "« OUVRIR MON COFFRE » : il s'ouvre")
	F.cliquer("RETOUR") F.avancer(1) verifier(table.concat(F.textes(), "|"):find("Coffre du rituel", 1, true) ~= nil, "RETOUR : la page des coffres")
	local avant = table.clone(x.P.donnees(J).coffres)
	x.duel() verifier(x.config():GetAttribute("Debut") == 2, "quatrième duel : toujours dans l'escalier")
	x.finir(true)
	verifier(stats().debuts == 4 and x.P.donnees(J).coffres.Forge == avant.Forge and x.P.donnees(J).coffres.Arene == avant.Arene, "quatrième cadeau : des Éclats")
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(1)
	t = table.concat(F.textes(), "|")
	verifier(t:find("Duel 3", 1, true) and t:find("Duel 4", 1, true) and t:find("Duel 5", 1, true) and not t:find("Duel 2", 1, true), "l'écran de fin montre ceux d'après")
	F.cliquer("MENU") F.avancer(1)
	for _ = 5, 7 do x.duel() x.finir(true) x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(1) if stats().debuts == 6 then photo("fin6") end F.cliquer("MENU") F.avancer(1) end
	local c = x.P.donnees(J).coffres
	verifier(stats().debuts == 6 and c.Arene == (avant.Arene or 0) + 1 and c.Rituel == (avant.Rituel or 0) + 1, "duel 5 : un coffre d'arène ; duel 6 : un coffre du rituel ; ensuite, plus rien")
	ecrire()
	erreurs(F)
end
do
	local x = lancer({ marche = 6, duels = 8 }) x.duel()
	verifier(x.config():GetAttribute("Debut") == 6 and x.config():GetAttribute("Aide") == 1, "dernière marche") x.finir(true)
	verifier(x.stats().marche == 7, "gagnée : il est sorti de l'escalier") x.F.avancer(8) x.F.cliquer("MENU") x.F.avancer(1)
	x.duel() verifier(x.config():GetAttribute("Debut") == nil and x.config():GetAttribute("Manches") == 5, "le duel d'après est normal") erreurs(x.F)
end
do
	local x = lancer({ duels = 20, marche = 2 }) x.duel()
	verifier(x.config():GetAttribute("Debut") == nil, "après 20 duels, on arrête l'escalier de toute façon") erreurs(x.F)
	x = lancer({ duels = 40 }) x.duel()
	verifier(x.config():GetAttribute("Debut") == nil, "sauvegarde d'avant : un joueur de 40 duels n'y entre pas") x.finir(true)
	verifier(x.stats().debuts == nil, "et ne reçoit pas les cadeaux de début") erreurs(x.F)
end

end

if partie("suite") then
print("Le duel suivant, et partir au milieu")
do
	local x = lancer() local F, J = x.F, x.J
	x.duel() x.attendre(function() return x.config():GetAttribute("Etat") == "EnCours" end, 15) F.avancer(0.5)
	local v = x.Combat.visee(J) v.tirs, v.touches = 12, 4
	x.finir(true) v = x.Combat.visee(J)
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) F.avancer(1)
	verifier(table.concat(F.textes(), "|"):find("DUEL SUIVANT", 1, true) ~= nil, "il a joué : « DUEL SUIVANT » avec un compte à rebours")
	local id = J:GetAttribute("Duel")
	-- il tapote l'écran sans arrêt : ça part quand même
	local t0 = F.horloge
	local function tapoter(n) while (J:GetAttribute("Duel") == nil or J:GetAttribute("Duel") == id) and F.horloge - t0 < n do F.avancer(0.5) F.touche("Unknown") end return F.horloge - t0 end
	local s1 = tapoter(20)
	verifier(s1 < 6, string.format("il tapote l'écran : le duel suivant part quand même (%.1f s)", s1))
	-- le deuxième : toucher donne du temps pour lire, mais pas sans fin
	x.attendre(function() return x.config() and x.config():GetAttribute("Etat") == "EnCours" end, 15) F.avancer(0.5)
	v = x.Combat.visee(J) v.tirs, v.touches = 12, 4 x.finir(true)
	x.attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 15) id, t0 = J:GetAttribute("Duel"), F.horloge
	local s2 = tapoter(40)
	verifier(s2 > 10 and s2 < 17, string.format("après le deuxième, toucher l'écran donne plus de temps, mais pas sans fin (%.1f s)", s2))
	F.dire(J, x.RS.Remotes.Duel, "quitter") F.avancer(1)
	verifier(x.stats().duels == 3 and x.stats().debuts == 2 and x.stats().marche == 2, `il quitte : une marche de moins, le cadeau l'attend encore (duels {x.stats().duels}, cadeaux {x.stats().debuts}, marche {x.stats().marche})`)
	erreurs(F)
end
do
	-- il a couru sans jamais tirer : il est là, on l'emmène aussi
	local x = lancer() local F, J = x.F, x.J
	x.duel() x.attendre(function() return x.config():GetAttribute("Etat") == "EnCours" end, 15) F.avancer(0.5)
	J.Character:PivotTo(J.Character:GetPivot() + V.new(9, 0, 0)) F.avancer(0.5)
	x.finir(true)
	local id = J:GetAttribute("Duel")
	verifier(x.Combat.visee(J).tirs == 0 and x.attendre(function() local n = J:GetAttribute("Duel") return n ~= nil and n ~= id end, 15), "il a couru sans tirer : le duel suivant part aussi")
	erreurs(F)
end

end

if partie("arene") then
print("La grande arène")
do
	local x = lancer()
	verifier(x.J:GetAttribute("Debutant") == 1, "tout nouveau : ménagé")
	-- en 2V2 contre des bots, on le ménage aussi
	x.F.dire(x.J, x.RS.Remotes.Duel, "chercher", "2V2") x.attendre(function() return x.config() ~= nil end, 25)
	x.attendre(function() return x.config():GetAttribute("Etat") == "EnCours" end, 20) x.F.avancer(0.2)
	local bot for _, b in x.Combattants.bots() do if b:GetAttribute("Duel") == x.config().Name and b:GetAttribute("Equipe") ~= x.J:GetAttribute("Equipe") then bot = b end end
	local h = x.J.Character.Humanoid
	local function prend() local avant = h.Health x.Combat.infliger(x.J, 40, bot, "Pulsar") return avant - h.Health end
	h.Health = 100 local doux = prend() x.J:SetAttribute("Debutant", nil) h.Health = 100 local dur = prend()
	verifier(math.abs(doux / dur - 0.4) < 0.05, string.format("2V2 contre des bots : un coup lui fait %.0f au lieu de %.0f", doux, dur))
	x.stats().elims = 20 x.P.envoyer(x.J) verifier(math.abs(x.J:GetAttribute("Debutant") - 0.2) < 0.01, "20 éliminations : presque plus")
	x.stats().elims = 25 x.P.envoyer(x.J) verifier(x.J:GetAttribute("Debutant") == nil, "25 : comme tout le monde") erreurs(x.F)
end
do
	local x = lancer() local F, J = x.F, x.J
	local photo, ecrire = require("./photo")(F, images and images:gsub("%.json", "3.json"))
	J:SetAttribute("Charge", true) F.avancer(0.3)
	if J.PlayerGui:FindFirstChild("PremierDuel") and J.PlayerGui.PremierDuel.Enabled then F.cliquer("VOIR LE MENU") F.avancer(0.3) end
	F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(2)
	-- tous les bots derrière lui, le plus proche à 30 studs ; `devant` : l'un d'eux juste devant
	local function poser(duree, devant)
		local t = F.horloge
		while F.horloge - t < duree do
			local r = J.Character.HumanoidRootPart.Position J.Character.Humanoid.Health = 100
			for i, b in x.Combattants.bots() do local p = x.Combattants.personnage(b) if p and p:FindFirstChild("HumanoidRootPart") then p:PivotTo(CF.new(r + (if devant and i == 1 then V.new(0, 0, -6) else V.new(0, 0, 25 + i * 5)))) p.Humanoid.Health = 100 end end
			F.regard = CF.new() F.avancer(0.05, 1 / 60)
		end
	end
	local g = J.PlayerGui.Boussole
	poser(0.5, true) verifier(#x.Combattants.bots() > 1 and not g.Enabled, "un bot devant lui : pas de flèche")
	poser(1.5) verifier(not g.Enabled, "il ne voit plus personne : on lui laisse un moment")
	poser(2) photo("arene") verifier(g.Enabled, "… puis la flèche, vers le plus proche")
	local couleurs for _, o in g:GetDescendants() do if o:IsA("Frame") and o.BackgroundColor3 == F.requerirClient(F.client.Etat).couleurEnnemis then couleurs = true end end verifier(couleurs, "de la couleur du contour des ennemis")
	J:SetAttribute("Debutant", 0.2) poser(1) verifier(not g.Enabled, "il a l'habitude : plus de flèche")
	F.regard = nil ecrire() erreurs(F)
end
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
