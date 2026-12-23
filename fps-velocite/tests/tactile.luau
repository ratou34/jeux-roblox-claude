-- 📱 Joue sur un téléphone (écran tactile, pas de clavier), puis à la manette.
--   lune run tests/tactile.luau build/Velocite.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local roblox = require("@lune/roblox")
local photo, ecrire = require("./photo")(F, process.args[2])
local E = roblox.Enum
local uis = F.service("UserInputService")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end

F.donnees[uis].extra.TouchEnabled = true
F.donnees[uis].extra.KeyboardEnabled = false
F.donnees[uis].extra.MouseEnabled = false
F.taille = roblox.Vector2.new(844, 390)
F.demarrerServeur() F.connecter() F.avancer(3)
F.cliquer("GRANDE ARÈNE") F.avancer(6)
-- (les bots se battent autour : le joueur doit rester en vie pendant tout le test)
do local h = F.joueur.Character.Humanoid if h.Health <= 0 then F.avancer(6) h = F.joueur.Character.Humanoid end h.MaxHealth = 1e6 h.Health = 1e6 end
local gui = F.joueur.PlayerGui:FindFirstChild("TactileVelocite")
verifier(gui ~= nil and gui.Enabled, "les boutons tactiles sont affichés")
photo("tactile")
local Etat = F.requerirClient(F.client.Etat)
local function doigt(x, y) return { UserInputType = E.UserInputType.Touch, UserInputState = E.UserInputState.Begin, Position = roblox.Vector3.new(x, y, 0), KeyCode = E.KeyCode.Unknown } end
local function poser(nom, x, y) local e = doigt(x or 0, y or 0) F.signalDe(gui:FindFirstChild(nom), "InputBegan"):tirer(e) return e end
local function lever(e) F.signalDe(uis, "InputEnded"):tirer(e, true) end

-- tirer en tournant la vue
F.avancer(2)
local avant = Etat.munitions[Etat.arme]
local vueAvant = F.service("Workspace").CurrentCamera.CFrame.LookVector
F.cameraLibre = true
local e = poser("VelociteTir", 600, 200) F.avancer(0.5)
for i = 1, 10 do e.Position = roblox.Vector3.new(600 + i * 12, 200, 0) F.signalDe(uis, "InputChanged"):tirer(e, true) F.avancer(0.04) end
verifier(Etat.munitions[Etat.arme] < avant, `TIR tire tant que le doigt est posé ({avant} -> {Etat.munitions[Etat.arme]})`)
local angle = math.deg(math.acos(math.clamp(F.service("Workspace").CurrentCamera.CFrame.LookVector:Dot(vueAvant), -1, 1)))
verifier(angle > 15 and angle < 90, `le même doigt tourne la vue ({math.floor(angle)}°)`)
lever(e) F.avancer(0.3)
local apres = Etat.munitions[Etat.arme] F.avancer(1)
verifier(Etat.munitions[Etat.arme] == apres, "doigt levé : plus de tir")
lever(poser("VelociteVisee")) F.avancer(0.3) verifier(Etat.vise, "VISER : un appui vise") lever(poser("VelociteVisee")) F.avancer(0.3) verifier(not Etat.vise, "VISER : un deuxième arrête")
local arme = Etat.arme lever(poser("ArmeSuivante")) F.avancer(0.8) verifier(Etat.arme ~= arme, `ARME change d'arme ({arme} -> {Etat.arme})`)
local charges = Etat.chargesDash e = poser("VelociteDash") F.avancer(0.1) lever(e) verifier(Etat.chargesDash == charges - 1, "DASH consomme une charge") F.avancer(0.5)
e = poser("Scores") F.avancer(0.3) local vu = table.concat(F.textes(), "|") verifier(vu:find("RATIO", 1, true) ~= nil, "SCORES montre le tableau") lever(e) F.avancer(0.2)
verifier(table.concat(F.textes(), "|"):find("RATIO", 1, true) == nil, "SCORES le cache")
lever(poser("Menu")) F.avancer(1) verifier(Etat.pageOuverte and not gui.Enabled, "MENU ouvre le menu, les boutons disparaissent")

-- on branche une manette
F.touche("ButtonB") F.avancer(0.5) verifier(not Etat.pageOuverte, "manette : B ferme le menu")
F.signalDe(uis, "LastInputTypeChanged"):tirer(E.UserInputType.Gamepad1) F.avancer(0.5)
verifier(not gui.Enabled, "manette : les boutons tactiles s'effacent") photo("manette")
F.touche("ButtonStart") F.avancer(0.5) F.touche("ButtonR1") F.avancer(0.5)
verifier(table.concat(F.textes(), "|"):find("COLLECTION", 1, true) ~= nil, "manette : R1 passe à l'arsenal")
F.touche("ButtonL1") F.avancer(0.3)
F.cliquer("RÉGLAGES") F.avancer(0.5) local r = table.concat(F.textes(), "|")
verifier(r:find("Croix gauche", 1, true) ~= nil and r:find("Clic gauche", 1, true) == nil, "réglages : les boutons de la manette") photo("reglages_manette")
F.signalDe(uis, "LastInputTypeChanged"):tirer(E.UserInputType.Touch) F.avancer(0.5) r = table.concat(F.textes(), "|")
verifier(r:find("GLISSE", 1, true) ~= nil and r:find("Croix gauche", 1, true) == nil, "réglages : les boutons du téléphone") photo("reglages_tactile")
F.touche("ButtonB") F.avancer(0.3)
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
