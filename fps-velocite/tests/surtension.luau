-- ⚡ Le mode Surtension : choisir le mode, ramasser le noyau, marquer selon la vitesse, le perdre, gagner.
--   lune run tests/surtension.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local V, CF = roblox.Vector3.new, roblox.CFrame
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, ws = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Modes = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(RS.Shared.Modes)
local Combat, Profil, Bots, Surtension = F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Bots), F.requerirServeur(serveur.Surtension)
verifier(Modes.actuel().id == "Melee", "la première partie est en mêlée")
F.avancer(3) F.cliquer("AUTRES MODES") F.cliquer("CHOISIR L'ARÈNE") F.cliquer("GRANDES ARÈNES") F.avancer(0.1) verifier(vu("SURTENSION"), "le menu propose le mode") photo("menu")
F.cliquer("SURTENSION") F.avancer(1)
verifier(Modes.actuel().id == "Surtension", "seul, on change de mode depuis le menu")
F.cliquer("JOUER") F.avancer(1) photo("annonce")
verifier(vu("Porte le noyau et cours"), "la règle est annoncée") F.avancer(4)
local function racine() return J.Character.HumanoidRootPart end
local function points(c) return c:GetAttribute("Points") or 0 end
verifier(RS:GetAttribute("NoyauPosition") ~= nil or RS.NoyauPorteur.Value ~= nil, "le noyau est en jeu")

-- les bots jouent le mode
F.avancer(12)
local n, prises = 0, 0
for _, b in Combattants.bots() do n += points(b) end
verifier(n > 0, `les bots marquent des points ({n} en 12 s)`)
photo("bots")
-- on le prend
local p = RS.NoyauPorteur.Value
if p then Surtension.lacher(p) F.avancer(0.2) end
F.avancer(1.5)
-- (les bots se sont battus : si le joueur vient d'être éliminé, on attend qu'il revienne)
local t0 = F.horloge
while not (J.Character and J.Character:FindFirstChild("Humanoid") and J.Character.Humanoid.Health > 0) and F.horloge - t0 < 10 do F.avancer(0.25) end
J.Character.Humanoid.Health = 100
for _, b in Combattants.bots() do local q = Combattants.personnage(b) if q then q:PivotTo(CF.new(200, 60, 200)) end end
if RS.NoyauPorteur.Value then Surtension.lacher(RS.NoyauPorteur.Value) end
local pos = RS:GetAttribute("NoyauPosition")
J.Character:PivotTo(CF.new(pos.X, pos.Y, pos.Z)) F.avancer(0.2)
-- (si c'est nous qui venions de le lâcher, le jeu empêche de le reprendre pendant REPRISE secondes)
t0 = F.horloge
while RS.NoyauPorteur.Value ~= J and F.horloge - t0 < 2 do F.avancer(0.1) end
verifier(RS.NoyauPorteur.Value == J, "on ramasse le noyau en passant dessus")
verifier(vu("TU AS LE NOYAU"), "le bandeau le dit") photo("porteur")
local bouclier = Instance and nil
local function courir(v, duree)
	local a = points(J)
	local t0 = F.horloge
	local sens = 1
	while F.horloge - t0 < duree do
		local q = racine().Position
		if (F.horloge - t0) % 2 > 1 then sens = -1 else sens = 1 end
		J.Character:PivotTo(CF.new(q.X + v * sens / 30, q.Y, q.Z)) J.Character.Humanoid.Health = 100 F.avancer(1 / 30, 1 / 30)
	end
	return points(J) - a
end
local lent, moyen, vite = courir(5, 4), courir(32, 4), courir(75, 4)
verifier(lent <= 1, `à 5 studs/s : {lent} point en 4 s`)
verifier(moyen >= 3 and moyen <= 5, `à 32 studs/s : {moyen} points`)
verifier(vite >= 9 and vite <= 13, `à 75 studs/s : {vite} points`)
verifier(F.requerirServeur(RS.Shared.Combattants).classement()[1] ~= nil, "classement")
-- éliminé : on le lâche là où on était ; celui qui nous élimine gagne 5 points
local bot = Combattants.bots()[1]
local avant = points(bot)
local b = J.Character:FindFirstChildOfClass("ForceField") if b then b:Destroy() end
Combat.infliger(J, 500, bot, "Pulsar") F.avancer(0.15)
verifier(points(bot) - avant == Modes.POINTS_PORTEUR, `éliminer le porteur : +{points(bot) - avant}`)
verifier(RS.NoyauPorteur.Value ~= J, "le noyau est lâché")
F.avancer(4) photo("apres")
-- nous éliminons le porteur
for _ = 1, 40 do if RS.NoyauPorteur.Value then break end F.avancer(0.5) end
p = RS.NoyauPorteur.Value
if p and p ~= J then
	local corps = Combattants.personnage(p)
	local bb = corps:FindFirstChildOfClass("ForceField") if bb then bb:Destroy() end
	local mes = points(J)
	Combat.infliger(p, 500, J, "Pulsar") F.avancer(0.1)
	verifier(points(J) - mes >= 5, `nous éliminons le porteur : +{points(J) - mes}`)
end
F.touche("Tab") F.avancer(0.3) verifier(vu("POINTS") and vu("premier à 100"), "le tableau compte les points") photo("tableau") F.touche("Tab", true)
-- la victoire
J:SetAttribute("Points", 99)
if RS.NoyauPorteur.Value then Surtension.lacher(RS.NoyauPorteur.Value) end F.avancer(1.4)
if RS.NoyauPorteur.Value and RS.NoyauPorteur.Value ~= J then Surtension.lacher(RS.NoyauPorteur.Value) end
pos = RS:GetAttribute("NoyauPosition")
if pos then J.Character:PivotTo(CF.new(pos.X, pos.Y, pos.Z)) F.avancer(0.2) end
if RS.NoyauPorteur.Value == J then courir(75, 1) else J:SetAttribute("Points", 100) local c = Combattants.bots()[2] Combat.infliger(c, 500, J, "Pulsar") end
F.avancer(1.5)
verifier(RS:GetAttribute("EtatPartie") == "Fin" and vu("VICTOIRE"), "la partie se termine à 100 points") photo("bilan")
verifier(vu("PROCHAINE PARTIE EN MÊLÉE"), "la partie suivante sera en mêlée")
verifier(RS.NoyauPorteur.Value == nil and RS:GetAttribute("NoyauPosition") == nil, "plus de noyau")
verifier((Profil.donnees(J).stats.points_noyau or 0) > 10, `points marqués avec le noyau : {Profil.donnees(J).stats.points_noyau}`)
F.avancer(16) verifier(Modes.actuel().id == "Melee", "retour en mêlée") F.avancer(5)
verifier(vu("Premier à 25") and not vu("noyau"), "l'affichage de la mêlée revient")
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
