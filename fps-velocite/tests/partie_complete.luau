-- 🎮 Joue une partie complète dans le faux Roblox : menu, arsenal, boutique, coffres, combat, bilan, vote.
--   lune run tests/partie_complete.luau build/Hookshot.rbxlx [fichier.json des écrans]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
if process.args[3] then F.pieces = serde.decode("json", fs.readFile(process.args[3])) local ids = F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).ARMES_3D.ID_SKINS for k = 2, 8 do if ids[k] then F.pieces[tostring(ids[k])] = F.pieces[tostring(k)] end end end
local D = F.donnees

local photo, ecrire = require("./photo")(F, process.args[2])
local function contient(t)
	for _, x in F.textes() do if string.find(x, t, 1, true) then return true end end
	return false
end
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then F.rate = (F.rate or 0) + 1 end end

local function partie()
F.demarrerServeur()
F.connecter()
F.avancer(3)
for _, x in F.fils do if coroutine.status(x.fil) ~= "dead" then print("  ⏳ script encore en attente : " .. x.nom .. "\n" .. debug.traceback(x.fil)) F.rate = (F.rate or 0) + 1 end end
verifier((contient("HOOKSHOT") or contient("FACE À FACE") or contient("Face à face")) and contient("JOUER"), "le menu principal s'affiche")
if F.pieces then
	local nb = 0
	for _, d in F.service("Workspace"):GetDescendants() do if d:IsA("MeshPart") and string.sub(d.Name, 1, 2) == "D_" then nb += 1 end end
	-- le seul message permis : un fichier de décors dont l'ID n'est pas encore rempli dans Config
	local message = F.service("ReplicatedStorage"):GetAttribute("MessageDecors") or ""
	local envoye = (F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).DECORS_3D.ID_PLUS[2] or 0) > 0
	local decorsOK = message == "" or (not envoye and not string.find(message, "\n") and string.find(message, "HookshotDecors2.glb", 1, true) ~= nil)
	if message ~= "" then print("  ℹ️ " .. message) end
	verifier(nb > 500 and decorsOK, `décors 3D téléchargés avec leur ID : {nb} pièces posées sur la première carte`)
end
photo("01_accueil")
local RS = F.service("ReplicatedStorage")
local depart = F.joueur:GetAttribute("Eclats")
verifier(type(depart) == "number" and depart > 0, `profil reçu : {depart} éclats, niveau {F.joueur:GetAttribute("Niveau")}`)

do -- (le cadeau et les défis n'arrivent qu'après le premier duel : un nouveau joueur ne voit que de quoi jouer)
	verifier(not contient("RÉCUPÉRER"), "rien d'autre que JOUER pour un nouveau joueur")
	local P = F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true))
	P.fixer(F.joueur, "duels", 8) P.envoyer(F.joueur) F.avancer(0.5) photo("01_accueil_habitue")
end
F.cliquer("RÉCUPÉRER MON CADEAU") F.avancer(0.6)
verifier(F.joueur:GetAttribute("Eclats") == depart + 150 and contient("REVIENS DEMAIN") and not contient("RÉCUPÉRER"), "cadeau du jour")

F.cliquer("ARSENAL") F.avancer(2)
verifier(contient("COLLECTION"), "arsenal ouvert") photo("02_arsenal")
F.cliquer("Infernal Wrath") F.avancer(2) photo("03_arsenal_demon")
verifier(contient("Disponible aussi dans les coffres") and not contient("ACHETER"), "Infernal Wrath est aussi dans les coffres")
F.cliquer("COFFRES") F.avancer(1) verifier(contient("DÉTAILS"), "le bouton emmène aux coffres")
F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true)).donnees(F.joueur).objets["skin:Pulsar:Infernal"] = true
F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true)).envoyer(F.joueur) F.avancer(1)
F.cliquer("ARSENAL") F.avancer(1) F.cliquer("Infernal Wrath") F.avancer(1)
F.cliquer("ÉQUIPER") F.avancer(0.6)
verifier(F.joueur:GetAttribute("Skin_Pulsar") == "Infernal", "skin gagné et équipé")
F.cliquer("ESSAYER") F.avancer(1)
for _, c in { "ÉVENTAIL", "COMÈTE", "AIGUILLE", "TRAÎNÉE", "GRAPPIN", "ÉLIMINATION" } do F.cliquer(c) F.avancer(0.7) end
for _, nom in { "Confettis", "Esprit libéré", "Désintégration", "Coup de foudre", "Statue de glace", "Brasier", "Toucher de Midas", "Trou noir", "Sacrifice" } do F.cliquer(nom) F.avancer(4) end
photo("04_eliminations")
F.cliquer("TRAÎNÉE") F.avancer(0.5)
for _, nom in { "Sillage blanc", "Néon", "Étincelles", "Arc-en-ciel", "Pétales", "Traînée de feu", "Poussière", "Ombres" } do F.cliquer(nom) F.avancer(0.6) end
F.cliquer("GRAPPIN") F.avancer(0.5)
for _, nom in { "Liane", "Laser", "Fil de soie", "Pic de glace", "Chaîne d'or", "Éclair", "Chaîne infernale" } do F.cliquer(nom) F.avancer(0.6) end
photo("05_grappins")

F.cliquer("BOUTIQUE") F.avancer(1.5) photo("06_boutique")
verifier(contient("SÉLECTION DU JOUR"), "boutique ouverte")
F.cliquer("COFFRES", 1) F.avancer(1.5) photo("07_coffres")
verifier(contient("CHANCES") and contient("GARANTIE"), "les chances sont affichées")
local n = 0
for _, coffre in { "Coffre d'arène", "Coffre de la forge", "Coffre du rituel" } do
	F.cliquer(coffre) F.avancer(0.5)
	F.cliquer("OUVRIR  (") F.avancer(1.6) if n == 0 then photo("08_ouverture") end F.avancer(5)
	verifier(contient("RETOUR"), `{coffre} ouvert`)
	photo("09_revelation_" .. n) n += 1
	F.cliquer("RETOUR", 1) F.avancer(0.5)
end
F.cliquer("ACHETER ×1") F.avancer(0.5)
F.cliquer("PROFIL") F.avancer(1) photo("10_profil") verifier(contient("STATISTIQUES"), "profil ouvert")
F.onglet("Reglages") F.avancer(1) photo("11_reglages") verifier(contient("VISEUR"), "réglages ouverts")
F.cliquer("Cercle") F.avancer(2)
F.cliquer("Croix + point") F.avancer(0.3)
-- les interrupteurs : la zone cliquable est à côté du texte
local Regl = F.requerirClient(F.client.Reglages)
local avant = Regl.valeurs.effetsReduits
Regl.changer("effetsReduits", true) F.avancer(2) Regl.changer("effetsReduits", avant) F.avancer(2)
verifier(D[F.joueur].attributs.Reglage_effetsReduits == false, "réglages enregistrés sur le joueur")

F.onglet("Accueil") F.avancer(0.5)
F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(1.5)
verifier(F.joueur.Character ~= nil, "le personnage apparaît")
photo("12_jeu_debut") F.avancer(5) photo("13_jeu")
verifier(contient("Premier à") and not contient("COLLECTION"), "l'affichage de jeu est là, le menu est fermé")

-- on tire avec chaque arme, on bouge, on ouvre les menus en jeu
for i, code in { "One", "Two", "Three", "Four" } do
	F.action("HookshotArme", true, code) F.avancer(0.9)
	F.souris = true F.action("HookshotTir", true) F.avancer(1.2) F.action("HookshotTir", false) F.souris = false
	F.action("HookshotVisee", true) F.avancer(0.6) photo(({ "14_vise_pulsar", "14_vise_eventail", "14_vise_comete", "14_lunette" })[i]) F.action("HookshotVisee", false)
	F.action("HookshotRecharge", true) F.avancer(0.4) if i == 1 then photo("15_recharge") end F.avancer(2.6)
end
for _, a in { "HookshotSaut", "HookshotDash", "HookshotGlisser", "HookshotGrappin" } do F.action(a, true) F.avancer(0.5) F.action(a, false) F.avancer(0.5) end
F.touche("Tab") F.avancer(0.4) photo("16_scores") verifier(contient("RATIO"), "tableau des scores") F.touche("Tab", true)
F.touche("K") F.avancer(1) verifier(contient("COLLECTION"), "arsenal en jeu (K)")
verifier(F.service("Workspace").CurrentCamera:FindFirstChild("VueArme") == nil, "l'arme en main est cachée dans le menu")
verifier(F.service("Lighting").Brightness == 0, "le studio a sa propre lumière")
F.touche("K") F.avancer(0.5) verifier(not contient("COLLECTION"), "refermé")
verifier(F.service("Workspace").CurrentCamera:FindFirstChild("VueArme") ~= nil, "l'arme revient")
verifier(F.service("Lighting").Brightness > 0, "la lumière de la carte revient")

-- une élimination, puis notre mort
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local bots = Combattants.bots()
verifier(#bots >= 5, `{#bots} bots`)
-- (l'arène vit : on prend quatre bots qui ne viennent pas d'être éliminés)
local function debout()
	local l = {}
	for _, b in Combattants.bots() do local p = Combattants.personnage(b) if p and p:FindFirstChild("HumanoidRootPart") and p.Humanoid.Health > 0 then table.insert(l, b) end end
	return l
end
local t0 = F.horloge bots = debout()
while #bots < 4 and F.horloge - t0 < 10 do F.avancer(0.2) bots = debout() end
local R = RS.Remotes
local function elim(tueur, victime, plus)
	local info = { tueur = tueur, victime = victime, nomTueur = tueur and Combattants.nom(tueur), nomVictime = Combattants.nom(victime), arme = "Pulsar", tete = true, serie = 3, skin = "Infernal", position = Combattants.personnage(victime).HumanoidRootPart.Position }
	for k, v in plus or {} do info[k] = v end
	R.Elimination:FireAllClients(info)
end
R.Touche:FireClient(F.joueur, 22, true, true)
elim(F.joueur, bots[1]) F.avancer(0.2) elim(F.joueur, bots[2], { serie = 4, effet = "Rituel" }) F.avancer(0.2) elim(bots[3], bots[4], { skin = "Celeste", serie = 5 })
R.Degats:FireClient(F.joueur, bots[3]:FindFirstChild("Personnage").Value.HumanoidRootPart.Position, 30)
R.Gain:FireClient(F.joueur, "eclats", "Tir dans la tête", 28)
F.avancer(0.12) photo("17_combat") F.avancer(1)
F.joueur.Character.Humanoid.Health = 25 F.avancer(0.3) photo("18_blesse")
F.joueur.Character.Humanoid.Health = 0 F.avancer(0.8) photo("19_mort")
verifier(contient("Retour dans l'arène"), "écran de mort")
F.avancer(5) verifier(F.joueur.Character.Humanoid.Health > 0, "retour dans l'arène")

-- contour, barre de vie maison, mode sangsue
do
	local cible -- un bot vivant
	for _, b in bots do local p = Combattants.personnage(b) if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") and p:FindFirstChild("ContourAdversaire") then cible = b end end
	cible = cible or bots[#bots]
	local perso = Combattants.personnage(cible)
	local hum = perso.Humanoid
	verifier(perso:FindFirstChild("ContourAdversaire") ~= nil and perso:FindFirstChild("BarreAdversaire") ~= nil, "contour et barre de vie sur les adversaires")
	verifier(hum.HealthDisplayType.Name == "AlwaysOff", "la barre de Roblox est cachée")
	do -- touché : son contour flashe en blanc, puis reprend sa couleur
		local contour = perso.ContourAdversaire
		local couleur = F.requerirClient(F.client.Etat).couleurEnnemis -- (d'autres bots peuvent lui tirer dessus : on lui rend sa vie)
		hum.Health = hum.MaxHealth F.avancer(0.05)
		hum.Health = math.max(1, hum.Health - 5) F.avancer(0.05)
		local blanc = contour.OutlineColor ~= couleur and contour.OutlineColor.B > 0.8 and contour.OutlineColor.R > 0.9
		local revenu = false
		for _ = 1, 20 do F.avancer(0.05) if contour.OutlineColor == couleur then revenu = true break end end
		verifier(blanc and revenu, "touché : son contour flashe en blanc")
	end
	local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
	local bouclier = perso:FindFirstChildOfClass("ForceField") if bouclier then bouclier:Destroy() end
	local moi = F.joueur.Character.Humanoid
	moi.Health = 30
	Combat.infliger(cible, 500, F.joueur, "Pulsar", nil, false)
	verifier(moi.Health >= 70, `mode sangsue : 30 -> {math.floor(moi.Health)} points de vie`)
	F.avancer(0.3)
	verifier(contient("+40 vie"), "le gain de vie est affiché")
	photo("17b_sangsue")
end

-- on laisse les bots se battre, puis on atteint le score
F.avancer(30)
local total = 0
for _, c in Combattants.tous() do total += Combattants.score(c, "Élims") end
verifier(total > 0, `les bots se battent : {total} éliminations`)
F.requerirServeur(RS.Shared.Modes).liste.Melee.duree = 0
Combattants.valeur(F.joueur, "Élims").Value = 25
F.horloge = math.max(F.horloge, (RS:GetAttribute("FinPhase") or 0)) F.avancer(3)
photo("20_bilan")
verifier(contient("PROCHAINE PARTIE") and contient("TA PARTIE"), "bilan et vote")
local choix = string.split(RS:GetAttribute("VoteChoix"), ",")
F.touche("One") F.avancer(0.5)
verifier(RS:GetAttribute("Votes_" .. choix[1]) == 1, `vote pour {choix[1]}`) photo("21_vote")
F.requerirServeur(RS.Shared.Modes).liste.Melee.duree = 480
F.avancer(16)
verifier(RS:GetAttribute("Carte") == choix[1], `la carte {choix[1]} est chargée`)
verifier(not contient("PROCHAINE PARTIE"), "le bilan se referme")
F.avancer(3)
F.touche("Semicolon") F.avancer(1) photo("22_menu_en_jeu")
F.cliquer("AUTRES MODES") F.cliquer("CHOISIR L'ARÈNE") F.cliquer("GRANDES ARÈNES") F.avancer(0.3)
F.cliquer(RS:GetAttribute("CarteNom_" .. (if RS:GetAttribute("Carte") == "Forge" then "Neon" else "Forge"))) F.avancer(8)
verifier(RS:GetAttribute("Carte") ~= choix[1], `changement de carte tout seul : {RS:GetAttribute("Carte")}`)

end
local fini, arret = xpcall(partie, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not fini then print("  💥 LE TEST S'EST ARRÊTÉ : " .. arret) F.rate = (F.rate or 0) + 1 end

for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) end end
local avis = {}
for _, a in F.avertis do if not avis[a] then avis[a] = true print("  ⚠️ " .. a) end end
ecrire()
print(if #F.erreurs == 0 and not F.rate then "OK" else `{#F.erreurs} erreurs, {F.rate or 0} vérifications ratées`)
if #F.erreurs > 0 or F.rate then process.exit(1) end
