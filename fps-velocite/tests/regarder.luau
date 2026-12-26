-- 📺 Regarder le duel d'un autre depuis le menu, et les défis qui attendent leur tour (un serveur plein de vrais joueurs).
--   [TACTILE=1 ECRAN=667x375] [LANGUE=en] lune run tests/regarder.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local tr = function(t) return t end
local function vu(t) return table.concat(F.textes(), "|"):find(tr(t), 1, true) ~= nil end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
if process.env.LANGUE then tr = F.requerirClient(F.client.Langue).traduire end
local J, RS, W = F.joueur, F.service("ReplicatedStorage"), F.donnees[F.service("Workspace")] and F.service("Workspace")
local serveur = F.service("ServerScriptService").Serveur
local Combat, Co = F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
J:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer(tr("VOIR LE MENU")) F.avancer(1)
local Duel = RS.Remotes.Duel
local A, B, C = F.ajouterJoueur("Alice"), F.ajouterJoueur("Bruno"), F.ajouterJoueur("Chloe")
for _, j in { A, B, C } do F.dire(j, RS.Remotes.Profil) end F.avancer(1)
F.cliquer(tr("JOUEURS (3)")) F.avancer(0.5)
verifier(vu("DÉFIER EN 1V1") and not vu("REGARDER"), "au menu : on peut défier les trois autres") photo("joueurs")
F.dire(A, Duel, "chercher", "1V1") F.avancer(2)
local id = A:GetAttribute("Duel")
verifier(id ~= nil and vu("REGARDER") and vu("DÉFIER APRÈS") and vu("En duel  0 – 0"), "Alice joue : on peut la regarder") photo("joueurs_duel")
-- regarder
F.cliquer(tr("REGARDER")) F.avancer(1)
local gui = J.PlayerGui.RegarderDuel
local camera = W.CurrentCamera
verifier(J:GetAttribute("Regarde") == id and gui.Enabled and not J.PlayerGui.MenuHookshot.Enabled, "le menu s'efface, l'écran du duel arrive")
F.avancer(4)
verifier(W.Duels:FindFirstChild(id, true) ~= nil or #W.Duels:GetChildren() == 1, "l'arène du duel est sortie de la réserve")
if process.env.TACTILE then verifier(not J.PlayerGui.TactileHookshot.Enabled, "pas de boutons de combat au doigt") end
verifier(vu("Tu regardes Alice") and vu("CHANGER DE JOUEUR"), "on suit Alice")
local function pres(c) local p = Co.personnage(c) return p and (camera.CFrame.Position - p.HumanoidRootPart.Position).Magnitude end
verifier(pres(A) ~= nil and pres(A) < 20, string.format("la caméra est derrière elle (%.1f studs)", pres(A) or -1)) photo("regarder")
verifier(camera.CameraType == require("@lune/roblox").Enum.CameraType.Scriptable, "la caméra est à nous")
-- les tirs arrivent
local recus = 0
Duel.Parent.EffetTir.OnClientEvent:Connect(function() recus += 1 end)
local bot for _, b in Co.bots() do if b:GetAttribute("Duel") == id then bot = b end end
Combat.diffuser(Duel.Parent.EffetTir, A, A, "Pulsar", camera.CFrame.Position, {}) F.avancer(0.2)
verifier(recus >= 1, "les tirs du duel regardé arrivent") recus = 0
for _, b in Co.bots() do if b:GetAttribute("Duel") == nil then Combat.diffuser(Duel.Parent.EffetTir, b, b, "Pulsar", camera.CFrame.Position, {}) break end end F.avancer(0.05)
F.cliquer(tr("CHANGER DE JOUEUR")) F.avancer(1.5)
verifier(pres(bot) ~= nil and pres(bot) < 20, "l'autre joueur, d'un clic")
F.cliquer(tr("CHANGER DE JOUEUR")) F.avancer(1)
-- défier après : Bruno, puis moi, puis Chloe
F.dire(B, Duel, "defier", A, "1V1") F.avancer(0.3)
F.cliquer(tr("LE DÉFIER APRÈS")) F.avancer(0.3)
verifier(vu("Ton défi attend : 1 avant toi.") and vu("DÉFI EN ATTENTE"), "mon défi attend son tour") photo("regarder_defi")
F.dire(C, Duel, "defier", A, "1V1") F.dire(C, Duel, "defier", A, "2V2") F.avancer(0.3)
verifier(A:GetAttribute("Defis") == 3, `trois défis en attente (un par personne) : {A:GetAttribute("Defis")}`)
-- le survivant quand elle tombe
local function attendre(f, s) local t = F.horloge while not f() and F.horloge - t < s do F.avancer(0.1) end return f() end
local c = RS.Duels:FindFirstChild(id)
attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 20) F.avancer(1)
F.avancer(2) Combat.infliger(bot, 500, A, "Pulsar") attendre(function() return c:GetAttribute("Etat") == "FinManche" end, 3) F.avancer(0.3)
verifier(vu("Manche pour") or vu(string.upper(tr("Manche pour"))), `la manche est annoncée ({c:GetAttribute("Etat")}, gagnant {c:GetAttribute("Gagnant")}, {c:GetAttribute("Score1")}-{c:GetAttribute("Score2")})`) photo("regarder_manche")
-- le duel finit : retour au menu
F.dire(A, Duel, "quitter") F.avancer(0.5)
attendre(function() return J:GetAttribute("Regarde") == nil end, 15) F.avancer(0.5)
verifier(J:GetAttribute("Regarde") == nil and not gui.Enabled and J.PlayerGui.MenuHookshot.Enabled, "duel fini : retour au menu tout seul")
-- les défis passent un par un, dans l'ordre
F.avancer(5)
verifier(A:GetAttribute("Defis") == 2, `Alice est libre : elle reçoit le premier, il en reste {A:GetAttribute("Defis")}`)
F.dire(A, Duel, "repondre", J, true) F.avancer(0.5)
verifier(A:GetAttribute("Duel") == nil, "impossible d'accepter un défi qui n'est pas encore passé")
F.dire(A, Duel, "repondre", B, false) F.avancer(3.5)
verifier(A:GetAttribute("Defis") == 1, "elle refuse Bruno : le mien passe")
F.dire(A, Duel, "repondre", J, true) F.avancer(1)
verifier(J:GetAttribute("Duel") ~= nil and J:GetAttribute("Duel") == A:GetAttribute("Duel"), "elle accepte : on joue l'un contre l'autre")
verifier(RS.Duels[J:GetAttribute("Duel")]:GetAttribute("ContreJoueurs") == true and not gui.Enabled, "un vrai 1V1 entre joueurs")
-- mon public : un œil et un nombre sous le score, seulement s'il y en a un
local public = J.PlayerGui.DuelHookshot:FindFirstChild("Public", true)
F.avancer(1) verifier(not public.Visible, "personne ne me regarde : rien sous le score")
F.dire(B, Duel, "regarder", J) F.dire(C, Duel, "regarder", A) F.avancer(6)
verifier(public.Visible and public:FindFirstChildOfClass("TextLabel").Text == "2", "deux personnes regardent mon duel : je le vois") photo("public")
F.dire(B, Duel, "regarder", nil) F.dire(C, Duel, "regarder", nil) F.avancer(0.5)
verifier(not public.Visible, "elles partent : ça disparaît")
-- un défi qui arrive pendant que j'en ai déjà un
F.dire(J, Duel, "quitter") F.avancer(3)
F.avancer(3)
F.dire(B, Duel, "defier", J, "1V1") F.avancer(0.5)
F.dire(C, Duel, "defier", J, "Folie") F.avancer(0.5)
verifier(vu("Bruno te défie en 1V1") and vu("+1 en attente"), "deux défis d'un coup : le premier reste affiché, l'autre attend") photo("defis")
F.cliquer(tr("REFUSER")) F.avancer(4)
verifier(vu("Chloe te défie"), "puis le deuxième")
F.retirerJoueur(C) F.avancer(1)
-- regarder quelqu'un qui part ; regarder depuis un duel : refusé
F.dire(B, Duel, "chercher", "1V1") F.avancer(3)
F.dire(J, Duel, "regarder", B) F.avancer(1)
verifier(J:GetAttribute("Regarde") == B:GetAttribute("Duel") and gui.Enabled, "on regarde Bruno")
F.retirerJoueur(B) F.avancer(3)
verifier(J:GetAttribute("Regarde") == nil and not gui.Enabled and J.PlayerGui.MenuHookshot.Enabled, "il quitte le jeu : retour au menu")
F.dire(J, Duel, "regarder", J) F.dire(J, Duel, "regarder", "n'importe quoi") F.dire(J, Duel, "regarder", A) F.avancer(0.5)
verifier(J:GetAttribute("Regarde") == nil, "rien à regarder : rien ne se passe")
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
