-- ⚔️ Les duels de bout en bout : chercher, manches, score, mort subite, victoire, trophées, abandon, défi entre amis, 2V2.
--   lune run tests/duels.luau build/Hookshot.rbxlx [fichier.json des écrans | -] [1v1|2v2|amis]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local photo, ecrire = require("./photo")(F, if process.args[2] ~= "-" then process.args[2] else nil)
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
-- (Mondes range la grande arène sur l'écran du joueur ; ici serveur et écran partagent le même monde : avec un
-- deuxième joueur dans la grande arène, il ne faut pas la lui enlever)
if process.args[3] ~= "1v1" and process.args[3] ~= "2v2" then F.ignorer = { Mondes = true } end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, ws = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local serveur = F.service("ServerScriptService").Serveur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Combat, Profil, Bots, Duels = F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Bots), F.requerirServeur(serveur.Duels)
local Etat = F.requerirClient(F.client.Etat)
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function etat() local c = config() return c and c:GetAttribute("Etat") end
local function attendre(quoi, limite) local t = F.horloge while etat() ~= quoi and F.horloge - t < limite do F.avancer(0.1) end return etat() == quoi end
local function ennemis(c) local r = {} for _, x in Combattants.dans(J:GetAttribute("Duel")) do if not Combattants.allies(c, x) then table.insert(r, x) end end return r end
local function tuer(c, par) Combat.infliger(c, 500, par, "Pulsar") end

local DUEL = "Face à face"
local partie = process.args[3] -- « 1v1 », « 2v2 » ou « amis » : une seule partie du test (sinon tout)
if not partie or partie == "1v1" then
print("1V1 contre un bot")
verifier(vu("JOUER") and vu("1V1") and vu("2V2") and vu("Cadeau du jour") and vu("Défis du jour") and not vu("Bronze") and not vu("CLASSEMENT"), "un nouveau joueur voit de quoi jouer et de quoi revenir demain") photo("accueil")
-- (le tout premier clic d'un débutant lance son duel sans recherche : premier_duel.luau. Ici, un joueur qui a déjà joué)
-- (et les trois premiers duels sont courts et sans recherche : on en a déjà joué dix)
Profil.fixer(J, "duels", 10) Profil.envoyer(J) F.avancer(0.3)
verifier(vu("Bronze") and vu("Cadeau du jour") and vu("Défis du jour") and vu("Arène au hasard") and vu("CLASSEMENT"), "après son premier duel, il voit aussi son rang et l'arène") photo("accueil_habitue")
F.cliquer("Face à face") F.avancer(0.3)
verifier(vu("Recherche d'un 1V1"), "la recherche s'affiche") photo("recherche")
F.cliquer("ANNULER") F.avancer(0.3) verifier(not vu("Recherche d'un"), "on peut annuler")
F.avancer(4) verifier(J:GetAttribute("Duel") == nil, "annulé : pas de duel")
Profil.fixer(J, "serie_duels", 3) Profil.record(J, "meilleure_serie_duels", 3) Profil.fixer(J, "duel_tirs", 100) Profil.fixer(J, "duel_touches", 33) Profil.envoyer(J) -- déjà trois victoires, et 33 % de précision
F.avancer(0.3) F.cliquer("Arène au hasard") F.cliquer("Ruelle") verifier(vu("Ruelle néon") and vu(DUEL), "choisir une arène ramène à l'accueil, où elle est montrée") F.cliquer(DUEL) F.avancer(3.2)
verifier(J:GetAttribute("Duel") ~= nil and config():GetAttribute("Carte") == "Ruelle", "le duel démarre dans l'arène choisie")
F.avancer(1.2) photo("presentation")
verifier(vu("VS") and vu("RUELLE NÉON") and vu("Testeur"), "la présentation montre les deux camps")
verifier(vu("3 victoires d'affilée"), "et la série de victoires")
local vitrines, bustes = 0, 0
for _, o in J.PlayerGui.DuelHookshot:GetDescendants() do if o.ClassName == "ViewportFrame" and #o:GetDescendants() > 5 then if o:FindFirstChild("Head", true) then bustes += 1 else vitrines += 1 end end end
if process.env.TACTILE then
	verifier(vitrines == 2, `l'arme de chacun est montrée en 3D ({vitrines})`)
	verifier(bustes == 1, `et le buste du bot ({bustes})`)
else
	local armes = 0
	for _, o in J.PlayerGui.DuelHookshot:GetDescendants() do if o.Name == "Combattant" and o:FindFirstChild("ArmeVisible", true) then armes += 1 end end
	verifier(bustes == 2 and armes == 2 and vitrines == 0, `les deux combattants sont montrés en grand, arme en main ({bustes}, {armes})`)
end
local place = J.Character.HumanoidRootPart.Position
verifier(place.Z > 3900, `on est dans l'arène de duel ({place})`)
verifier(J.Character.HumanoidRootPart.Anchored and Etat.fige, "on ne bouge pas avant le départ")
local lui = ennemis(J)[1]
local depart = Combattants.personnage(lui).HumanoidRootPart.Position F.avancer(1)
verifier((Combattants.personnage(lui).HumanoidRootPart.Position - depart).Magnitude < 0.5 and etat() ~= "EnCours", "l'adversaire attend lui aussi le départ")
verifier(#ennemis(J) == 1 and lui ~= nil, "un seul adversaire")
Combat.infliger(lui, 50, J, "Pulsar") verifier(Combattants.personnage(lui).Humanoid.Health == 100, "personne ne prend de dégâts avant le départ")
verifier(table.find(Combattants.classement(), J) == nil, "on n'est plus au classement de la grande arène")
verifier(attendre("EnCours", 8), "la manche commence") F.avancer(0.2)
verifier(not J.Character.HumanoidRootPart.Anchored and not Etat.fige, "on peut bouger") photo("manche")
if not F.ignorer then verifier(ws:FindFirstChild("Arene") == nil and #ws.Duels:GetChildren() == 1, "la grande arène est rangée pendant le duel") end
verifier(vu("Manche 1") and not vu("Premier à 25"), "l'affichage du duel remplace celui de la mêlée")
verifier(game == nil and F.service("Lighting"):FindFirstChild("Brume").Density == config():FindFirstChild("Brume"):GetAttribute("Density"), "la lumière de l'arène est appliquée")
local avant = Profil.donnees(J).stats.elims or 0
-- la visée se compte tir par tir (les tirs du test ci-dessous n'ont rien touché d'autre)
do
	local v, R, tete = Combat.visee(J), RS.Remotes, J.Character.Head
	local perso = Combattants.personnage(lui)
	local function tirer(p) perso.Humanoid.Health = 100 F.avancer(0.3) perso:PivotTo(J.Character.HumanoidRootPart.CFrame * roblox.CFrame.new(0, 0, -9)) F.dire(J, R.Tirer, "Pulsar", tete.Position, { { d = if p then p.Position - tete.Position else roblox.Vector3.new(0, 50, 0), p = p, x = p and p.Position } }) end
	v.tirs, v.touches, v.tetes = 0, 0, 0
	-- (le bot bouge au hasard : `tirer` le remet devant nous avant chaque tir)
	tirer(perso.HumanoidRootPart) tirer(perso.HumanoidRootPart) tirer(perso.Head) tirer(nil)
	verifier(v.tirs == 4 and v.touches == 3 and v.tetes == 1, `4 tirs, 3 touchés dont 1 dans la tête (compté : {v.tirs}, {v.touches}, {v.tetes})`)
	v.tirs, v.touches, v.tetes = 21, 6, 1
	perso.Humanoid.Health = 100
end
tuer(lui, J) F.avancer(0.3)
verifier(etat() == "FinManche" and config():GetAttribute("Score1") == 1, "éliminer l'adversaire gagne la manche") verifier(vu("MANCHE GAGNÉE") or vu("MANCHE PARFAITE"), "c'est annoncé") photo("manche_gagnee")
verifier((Profil.donnees(J).stats.elims or 0) == avant + 1, "l'élimination est comptée")
verifier(attendre("EnCours", 10) and config():GetAttribute("Manche") == 2, "la manche 2 commence")
F.avancer(0.2) verifier(J.Character.HumanoidRootPart.Position.Z ~= place.Z and math.abs(J.Character.HumanoidRootPart.Position.Z - place.Z) > 40, "on a changé de côté")
tuer(J, lui) F.avancer(0.4)
verifier(config():GetAttribute("Score2") == 1 and vu("MANCHE PERDUE"), "être éliminé perd la manche") photo("manche_perdue")
verifier(attendre("EnCours", 10) and J.Character.Humanoid.Health == 100, "on revient à la manche suivante")
-- mort subite : personne ne se bat
local tete = Combattants.personnage(lui)
for _ = 1, 620 do F.avancer(0.1) if etat() ~= "EnCours" or config():GetAttribute("MortSubite") then break end if J.Character then J.Character.Humanoid.Health = 100 end tete.Humanoid.Health = 100 end
verifier(config():GetAttribute("MortSubite") == true, "après 60 s : mort subite") F.avancer(0.5) photo("mort_subite")
verifier(vu("MORT SUBITE"), "c'est affiché")
for _ = 1, 200 do F.avancer(0.1) if etat() ~= "EnCours" then break end if tete.Humanoid.Health > 0 then tete.Humanoid.Health = math.min(tete.Humanoid.Health, 20) end end
verifier(etat() ~= "EnCours", `la mort subite finit la manche ({config():GetAttribute("Score1")} – {config():GetAttribute("Score2")})`)
F.touche("Tab") F.avancer(0.2) photo("tableau") F.touche("Tab", true)
local Reg = F.requerirClient(F.client.Reglages) if not process.env.TACTILE then Reg.changer(Reg.cleQualite, "Haute") end -- (l'action finale en pleine qualité)
local gardes = 0
local function jouerUnPeu() for _ = 1, 6 do F.avancer(0.2) if J.Character and etat() == "EnCours" then J.Character.Humanoid.Health = 100 end end end
while etat() ~= "Fin" and gardes < 10 do gardes += 1 if attendre("EnCours", 10) then jouerUnPeu() tuer(lui, J) F.avancer(0.3) end end
verifier(etat() == "Fin" and config():GetAttribute("Score1") == 5, "5 manches : le duel est gagné") photo("duel_gagne")
F.avancer(1.4) verifier(Etat.ralenti and vu("ACTION FINALE") and vu("Testeur  élimine") and ws:FindFirstChild("ActionFinale") ~= nil and not vu("VICTOIRE"), "on revoit l'action finale")
do
	-- l'armure du bot est revue aussi, chaque plaque collée à son corps
	local n, loin = 0, 0
	for _, p in ws.ActionFinale.Victime:GetChildren() do if p.Name == "Armure" then n += 1 local d = 99 for _, q in ws.ActionFinale.Victime:GetChildren() do if q:IsA("BasePart") and q.Name ~= "Armure" then d = math.min(d, (q.Position - p.Position).Magnitude) end end if d > 1.8 then loin += 1 end end end
	verifier(n >= 12 and loin == 0, `l'armure du bot est là aussi ({n} plaques, {loin} mal placées)`)
end
verifier(#ws.ActionFinale.Tueur:GetChildren() > 5 and #ws.ActionFinale.Victime:GetChildren() > 5, `les deux corps sont là ({#ws.ActionFinale.Tueur:GetChildren()} et {#ws.ActionFinale.Victime:GetChildren()} morceaux)`) photo("action_finale")
local function cinema() return ws.CurrentCamera:FindFirstChild("ActionFlou") ~= nil and ws.CurrentCamera:FindFirstChild("ActionCouleurs") ~= nil end
local leger = Reg.niveau() >= 2 or process.env.TACTILE ~= nil
verifier(cinema() == not leger, if leger then "appareil léger : pas de flou" else "le décor est flou derrière eux")
F.avancer(1) photo("action_finale_2") F.avancer(0.9) photo("action_finale_3") F.avancer(1.6) photo("resultat_debut") verifier(not Etat.ralenti and ws:FindFirstChild("ActionFinale") == nil and not cinema(), "elle se termine") Reg.changer(Reg.cleQualite, "Auto") F.avancer(1.2) photo("resultat")
local s = Profil.donnees(J).stats
verifier(vu("VICTOIRE") and vu("REJOUER") and vu("Bronze") or vu("BRONZE"), "l'écran de fin s'affiche")
do -- le vainqueur en 3D, sur ordinateur seulement
	local bloc = J.PlayerGui.ResultatDuel:FindFirstChild("Heros", true)
	local la = bloc.Visible and bloc:FindFirstChild("Head", true) ~= nil
	verifier(la == not process.env.TACTILE, `le vainqueur est montré en 3D ({if la then "oui" else "non"})`)
end
verifier(s.serie_duels == 4 and vu("4 victoires d'affilée : ton record !"), "la série continue, et c'est un record")
verifier(vu("Précision") and vu("29 %") and vu("17 %") and vu("33 %") and s.duel_tirs == 121 and s.duel_touches == 39, `la visée du duel est affichée, et comparée à d'habitude ({s.duel_touches} sur {s.duel_tirs} en tout)`)
verifier(s.duels == 11 and s.duels_gagnes == 1 and s.gagnes_1V1 == 1 and (s.trophees or 0) > 0 and s.manches == 5, `trophées : {s.trophees}, manches : {s.manches}`)
verifier(J:GetAttribute("Trophees") == s.trophees, "les trophées sont visibles des autres")
local RSModes = F.requerirClient(RS.Shared.Modes)
local function phrases() local n = 0 for _, x in F.textes() do if table.find(RSModes.PHRASES, x) then n += 1 end end return n end
F.cliquer("Bien joué !") F.avancer(0.3) local miennes = phrases() F.avancer(2.7)
verifier(miennes == 5 and phrases() == 6, "je dis « Bien joué ! », et le bot répond")
verifier(J:GetAttribute("Duel") == nil and #RS.Duels:GetChildren() == 0 and #ws.Duels:GetChildren() == 0, "l'arène est rangée")
verifier(Etat.duel == nil and Etat.menuPrincipal, "retour au menu") verifier(ws:FindFirstChild("Arene") ~= nil, "la grande arène est de retour")
verifier(ws.Gravity == RS:GetAttribute("Gravite"), "la gravité est rendue")
local n = 0 for _, b in Combattants.bots() do if b:GetAttribute("Duel") then n += 1 end end
verifier(n == 0, "les bots du duel sont partis")

print("Rejouer, puis abandonner")
F.cliquer("REJOUER") F.avancer(4) verifier(J:GetAttribute("Duel") ~= nil, "REJOUER relance un duel")
attendre("EnCours", 10) F.avancer(0.5) F.touche("Semicolon") F.avancer(0.5) photo("menu_duel")
verifier(vu("QUITTER"), "le menu propose de quitter")
local t0 = Profil.donnees(J).stats.trophees
F.cliquer("QUITTER") F.avancer(1)
verifier(J:GetAttribute("Duel") == nil and Profil.donnees(J).stats.duels == 12 and Profil.donnees(J).stats.trophees <= t0, "quitter compte comme une défaite")
verifier(Profil.donnees(J).stats.serie_duels == 0 and Profil.donnees(J).stats.meilleure_serie_duels == 4, "la série s'arrête, le record reste")
F.avancer(1) verifier(#ws.Duels:GetChildren() == 0, "l'arène est rangée") verifier(vu("Face à face"), "retour à l'accueil")
-- l'historique du profil : la défaite par abandon, puis la victoire
local h = Profil.donnees(J).historique
verifier(#h == 2 and h[1].victoire == false and h[1].trophees <= 0 and h[2].victoire and h[2].pour == 5 and h[2].carte == "Ruelle" and h[2].bots, "les deux duels sont dans l'historique")
F.cliquer("PROFIL") F.avancer(0.6) photo("profil") verifier(vu("DERNIERS DUELS") and vu("1V1  Ruelle néon") and vu("Contre des bots") and vu("à l'instant"), "ils se lisent dans le profil")
F.cliquer("STATISTIQUES") F.avancer(0.3) photo("profil_stats")
for i = 1, 12 do Profil.noterDuel(J, { mode = "1V1", carte = "Sas", victoire = i % 3 > 0, pour = i % 3 > 0 and 5 or i % 5, contre = i % 3 > 0 and i % 5 or 5, trophees = i % 3 > 0 and 16 or -4, date = os.time() - i * i * 1500, bots = i % 2 == 0, arme = i % 4 == 0 and "Aiguille" or nil }) end
Profil.envoyer(J) F.cliquer("DERNIERS DUELS") F.avancer(0.3) photo("profil_plein") verifier(#Profil.donnees(J).historique == 8, "on ne garde que les 8 derniers")

end
if not partie or partie == "2v2" then
print("2V2")
F.cliquer("Avec un coéquipier") F.avancer(4.2) photo("presentation_2v2")
verifier(#Combattants.dans(J:GetAttribute("Duel")) == 4 and #ennemis(J) == 2, "quatre combattants, deux adversaires")
local ami for _, c in Combattants.dans(J:GetAttribute("Duel")) do if c ~= J and Combattants.allies(J, c) then ami = c end end
attendre("EnCours", 8) F.avancer(0.3)
local pv = Combattants.personnage(ami).Humanoid.Health Combat.infliger(ami, 60, J, "Pulsar") verifier(Combattants.personnage(ami).Humanoid.Health == pv, "pas de tir ami")
local m = ennemis(J)
-- montrer un ennemi à son coéquipier
local function repere() for _, x in J.PlayerGui:GetChildren() do if x.Name == "Repere" then return x end end return nil end
local vue = Etat.regard
for _, loin in { 5, 9 } do -- (de tout près aussi)
	vue = Etat.regard
	Combattants.personnage(m[1]).HumanoidRootPart.CFrame = vue + vue.LookVector * loin
	local la = Combattants.personnage(m[1]).HumanoidRootPart.Position
	F.touche("F") F.avancer(0.05)
	local ecart = if repere() then (repere().Adornee.WorldPosition - la).Magnitude else math.huge
	verifier(ecart < 5, string.format("F montre l'ennemi visé à %d studs, pas le mur derrière (écart %.1f)", loin, ecart))
	if loin == 5 then -- le premier repère s'efface ; personne ne doit tomber en attendant
		for _ = 1, 45 do
			for _, c in Combattants.dans(J:GetAttribute("Duel")) do local p = Combattants.personnage(c) if p and p.Humanoid.Health > 0 then p.Humanoid.Health = 100 end end
			F.avancer(0.1)
		end
	end
end photo("signal")
local ecrite = false
for _, o in if repere() then repere():GetDescendants() else {} do ecrite = ecrite or (o:IsA("TextLabel") and o.Text:match("^%d+ m$") ~= nil) end
verifier(ecrite, "la distance est écrite")
local premier = repere() F.touche("F") F.avancer(0.1) verifier(repere() == premier, "pas deux signaux coup sur coup")
F.avancer(4.5) verifier(repere() == nil, "le repère s'efface")
local function tousVivants() for _, c in { J, ami, table.unpack(ennemis(J)) } do local p = Combattants.personnage(c) if not p or p.Humanoid.Health <= 0 then return false end end return etat() == "EnCours" end
local function attendreTous() for _ = 1, 5 do if tousVivants() then return end attendre("FinManche", 90) attendre("EnCours", 10) F.avancer(0.2) end end
attendreTous()
F.dire(J, RS.Remotes.Signal, J.Character.HumanoidRootPart.Position * (0 / 0)) F.dire(J, RS.Remotes.Signal, ami) F.dire(J, RS.Remotes.Signal, "x") F.avancer(0.1)
verifier(repere() == nil, "un signal invalide est ignoré")
attendreTous() m = ennemis(J)
-- (les bots continuent de se battre : on les soigne, sinon la manche peut finir toute seule pendant qu'on regarde)
local function regarder(duree) for _ = 1, math.round(duree / 0.1) do for _, c in { ami, m[1], m[2] } do Combattants.personnage(c).Humanoid.Health = 100 end F.avancer(0.1) end end
for _, c in { ami, m[1], m[2] } do assert(Combattants.personnage(c).Humanoid.Health > 0, "un bot est déjà éliminé") end
tuer(J, m[1]) regarder(0.5) verifier(etat() == "EnCours", "un coéquipier vivant : la manche continue") photo("mort_2v2")
regarder(2.6) photo("spectateur")
verifier(vu("Tu regardes"), "éliminé, on regarde son coéquipier")
for _, e in m do tuer(e, ami) end F.avancer(0.4)
verifier(etat() == "FinManche", "la manche se termine") attendre("EnCours", 10) verifier(repere() == nil, "plus de repère")
verifier(J.Character and J.Character.Humanoid.Health == 100, "tout le monde revient")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(2)

end
if not partie or partie == "amis" then
print("Défi entre amis")
local B, D = F.ajouterJoueur("Nova"), F.ajouterJoueur("Zed") F.dire(D, RS.Remotes.Rejoindre) F.avancer(1)
F.cliquer("JOUEURS") F.avancer(0.2) verifier(vu("DÉFIER EN 1V1") and vu("Nova"), "l'accueil montre l'autre joueur") photo("joueurs")
F.cliquer("DÉFIER EN 1V1") F.avancer(0.3)
local recu for _, r in F.recus or {} do if r[1] == B and r[2] == "Duel" and r[3] == "invitation" then recu = r end end
verifier(recu ~= nil and recu[4] == J, "l'invitation arrive")
F.dire(B, RS.Remotes.Duel, "repondre", J, true) F.avancer(1)
-- un duel entier contre Nova, puis la revanche
attendre("EnCours", 10) F.avancer(0.2) J.Character.Humanoid.Health = 100 B.Character.Humanoid.Health = 23 tuer(J, B) F.avancer(0.4)
verifier(vu("Vie restante : 23"), "éliminé : on voit la vie qui restait à l'adversaire") photo("vie_restante")
local g = 0 while etat() ~= "Fin" and g < 12 do g += 1 if attendre("EnCours", 10) then F.avancer(1) tuer(B, J) F.avancer(0.3) end end
F.avancer(1.6) F.touche("Space") F.avancer(0.2) verifier(not Etat.ralenti and vu("VICTOIRE"), "Espace passe l'action finale")
F.avancer(2) verifier(vu("REVANCHE") and vu("AUTRE DUEL"), "contre un vrai joueur, on propose la revanche") photo("revanche")
F.dire(B, RS.Remotes.Duel, "dire", 99) F.dire(B, RS.Remotes.Duel, "dire", "insulte") F.avancer(0.2)
local function dites(t) local n = 0 for _, x in F.textes() do if x == t then n += 1 end end return n end
verifier(dites("Bien joué !") == 1, "une phrase inventée est ignorée")
F.dire(B, RS.Remotes.Duel, "dire", 1) F.avancer(0.2)
verifier(dites("Bien joué !") == 2, "la phrase de Nova s'affiche dans le tableau (en plus du bouton)")
F.dire(B, RS.Remotes.Duel, "dire", 2) F.avancer(0.2) verifier(dites("Joli duel !") == 1, "pas deux phrases coup sur coup")
F.cliquer("Merci !") F.avancer(0.3) verifier(dites("Merci !") == 2, "la mienne aussi") photo("phrases")
F.avancer(5.2) verifier(dites("Merci !") == 1 and dites("Bien joué !") == 1, "elles disparaissent après cinq secondes")
local ancien = J:GetAttribute("Duel") F.dire(B, RS.Remotes.Duel, "revanche") F.avancer(0.2)
verifier(vu("Nova veut une revanche"), "on voit que l'autre la veut") photo("revanche_voulue")
F.avancer(4) verifier(J:GetAttribute("Duel") == nil, "elle ne part pas sans nous")
F.cliquer("REVANCHE") F.avancer(1.2)
verifier(J:GetAttribute("Duel") ~= nil and J:GetAttribute("Duel") ~= ancien and J:GetAttribute("Duel") == B:GetAttribute("Duel"), "les deux ont dit oui : c'est reparti")
verifier(not vu("VICTOIRE") and not Combattants.allies(J, B), "l'écran de fin se ferme, l'un contre l'autre")
Profil.fixer(J, "trophees", 290) -- tout près du rang Or : Argent et Or n'ont jamais été récompensés
Profil.fixer(J, "debuts", 6) -- (sans les cadeaux des premiers duels, comptés à part)
local coffresAvant = Profil.donnees(J).coffres.Arene or 0
g = 0 while etat() ~= "Fin" and g < 12 do g += 1 if attendre("EnCours", 10) then F.avancer(0.2) tuer(B, J) F.avancer(0.3) end end
F.avancer(7) photo("nouveau_rang")
verifier(vu("Rang Or : +700") and Profil.donnees(J).coffres.Arene == coffresAvant + 1 and Profil.donnees(J).stats.rang_recompense == 3, "rangs Argent et Or atteints : 700 Éclats et un coffre")
verifier(#Profil.recompenserRangs(J) == 0, "le cadeau d'un rang n'est donné qu'une fois")
F.dire(B, RS.Remotes.Duel, "revanche", false) F.avancer(0.3)
verifier(vu("Nova ne veut pas de revanche"), "un refus est annoncé") F.cliquer("MENU") F.avancer(0.5) photo("accueil_or")
F.dire(B, RS.Remotes.Duel, "revanche") F.avancer(1) verifier(J:GetAttribute("Duel") == nil, "trop tard pour changer d'avis")
F.dire(J, RS.Remotes.Duel, "defier", B, "1V1") F.avancer(0.3) F.dire(B, RS.Remotes.Duel, "repondre", J, true) F.avancer(1)
verifier(J:GetAttribute("Duel") ~= nil and J:GetAttribute("Duel") == B:GetAttribute("Duel") and not Combattants.allies(J, B), "accepté : l'un contre l'autre")
verifier(#Combattants.dans(J:GetAttribute("Duel")) == 2, "aucun bot")
attendre("EnCours", 10) F.avancer(0.2)
-- Zed est dans la grande arène, avec des bots : aucun des deux mondes ne peut toucher l'autre
verifier(D.Character ~= nil and #Combattants.classement() > 2, "la grande arène continue sans nous")
local bouclier = D.Character:FindFirstChildOfClass("ForceField") if bouclier then bouclier:Destroy() end
local va, vb = J.Character.Humanoid.Health, D.Character.Humanoid.Health -- (les bots ont pu blesser Zed avant)
tuer(J, D) tuer(D, J) verifier(va > 0 and vb > 0 and J.Character.Humanoid.Health == va and D.Character.Humanoid.Health == vb, "les deux mondes ne peuvent pas se toucher")
local gagnes = Profil.donnees(J).stats.duels_gagnes or 0
F.retirerJoueur(D) F.retirerJoueur(B) F.avancer(3) photo("abandon")
verifier(vu("VICTOIRE") and vu("quitté"), "l'autre s'en va : on gagne") verifier(Profil.donnees(J).stats.duels_gagnes == gagnes + 1, "la victoire compte")
F.avancer(3) F.cliquer("MENU") F.avancer(0.3)
local C = F.ajouterJoueur("Kaly") F.avancer(0.5)
F.dire(C, RS.Remotes.Duel, "defier", J, "2V2") F.avancer(0.3) photo("invitation") verifier(vu("Kaly t'invite en 2V2"), "on reçoit une invitation")
F.cliquer("ACCEPTER") F.avancer(1.5)
verifier(C:GetAttribute("Duel") == J:GetAttribute("Duel") and Combattants.allies(J, C) and #ennemis(J) == 2, "2V2 : dans la même équipe, contre deux bots")
F.dire(C, RS.Remotes.Duel, "quitter") attendre("EnCours", 10) F.avancer(3.5)
verifier(J:GetAttribute("Duel") ~= nil, "le coéquipier part : le duel continue")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(1.5)
-- deux joueurs cherchent en même temps (qui ne sont plus des débutants : eux jouent tout de suite contre un bot)
for _, j in { C, J } do Profil.fixer(j, "duels", 10) end
F.dire(C, RS.Remotes.Duel, "chercher", "1V1") F.dire(J, RS.Remotes.Duel, "chercher", "1V1") F.avancer(1.5)
verifier(J:GetAttribute("Duel") ~= nil and C:GetAttribute("Duel") == J:GetAttribute("Duel"), "deux joueurs qui cherchent se trouvent")
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(7)
verifier(#ws.Duels:GetChildren() == 0, "tout est rangé")
-- la grande arène marche toujours
F.retirerJoueur(C) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(4)
verifier(vu("Premier à 25") and J.Character ~= nil and J.Character.HumanoidRootPart.Position.Z < 1000, "on peut rejoindre la grande arène ensuite")
end
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
