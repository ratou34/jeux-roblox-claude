-- 📱 Joue sur un téléphone (écran tactile, pas de clavier), puis à la manette.
--   lune run tests/tactile.luau build/Hookshot.rbxlx [fichier.json des écrans]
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
do local l, h = string.match(process.env.ECRAN or "844x390", "(%d+)x(%d+)") F.taille = roblox.Vector2.new(tonumber(l), tonumber(h)) end
F.demarrerServeur() F.connecter() F.avancer(3)
F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(6)
-- (les bots se battent autour : le joueur doit rester en vie pendant tout le test)
do local h = F.joueur.Character.Humanoid if h.Health <= 0 then F.avancer(6) h = F.joueur.Character.Humanoid end h.MaxHealth = 1e6 h.Health = 1e6 end
local gui = F.joueur.PlayerGui:FindFirstChild("TactileHookshot")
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
local e = poser("HookshotTir", 600, 200) F.avancer(0.5)
for i = 1, 10 do e.Position = roblox.Vector3.new(600 + i * 12, 200, 0) F.signalDe(uis, "InputChanged"):tirer(e, true) F.avancer(0.04) end
verifier(Etat.munitions[Etat.arme] < avant, `TIR tire tant que le doigt est posé ({avant} -> {Etat.munitions[Etat.arme]})`)
local angle = math.deg(math.acos(math.clamp(F.service("Workspace").CurrentCamera.CFrame.LookVector:Dot(vueAvant), -1, 1)))
verifier(angle > 15 and angle < 90, `le même doigt tourne la vue ({math.floor(angle)}°)`)
lever(e) F.avancer(0.3)
local apres = Etat.munitions[Etat.arme] F.avancer(1)
verifier(Etat.munitions[Etat.arme] == apres, "doigt levé : plus de tir")
lever(poser("HookshotVisee")) F.avancer(0.3) verifier(Etat.vise, "VISER : un appui vise") lever(poser("HookshotVisee")) F.avancer(0.3) verifier(not Etat.vise, "VISER : un deuxième arrête")
-- SAUT : le nôtre ; celui de Roblox est mis de côté. SAUT, DASH et GLISSE tournent aussi la vue, sans trembler sur un simple appui
do
	local WS, V = F.service("Workspace"), roblox.Vector3
	local function regard() return WS.CurrentCamera.CFrame.LookVector end
	local function ecart(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end
	local tg = F.nouveau("ScreenGui", F.joueur.PlayerGui, "TouchGui") local c = F.nouveau("Frame", tg, "TouchControlFrame") local s = F.nouveau("ImageButton", c, "JumpButton")
	F.avancer(0.3) verifier(s.Position.X.Offset >= 500 and Etat.boutonSaut, "le bouton de saut de Roblox est hors de l'écran, le nôtre le remplace")
	F.avancer(2) e = poser("HookshotSaut", 780, 330) local monte = 0 for _ = 1, 9 do F.avancer(1 / 60, 1 / 60) monte = math.max(monte, F.joueur.Character.HumanoidRootPart.AssemblyLinearVelocity.Y) end verifier(monte > 20, string.format("SAUT fait sauter (%.0f studs/s vers le haut)", monte)) lever(e) F.avancer(1.5)
	for _, nom in { "HookshotSaut", "HookshotDash", "HookshotGlisser" } do
		F.avancer(1)
		-- (à deux doigts : la même chose sans bouger le doigt, pour ne mesurer que le geste)
		local r0 = regard() e = poser(nom, 780, 330) e.Position = V.new(785, 333, 0) F.signalDe(uis, "InputChanged"):tirer(e, true) F.avancer(0.03) local petit = ecart(r0, regard())
		r0 = regard() for i = 1, 8 do e.Position = V.new(785 - i * 14, 333, 0) F.signalDe(uis, "InputChanged"):tirer(e, true) F.avancer(1 / 30) end local grand = ecart(r0, regard()) lever(e)
		verifier(petit < 1.5 and grand > 30, string.format("%s : un appui ne bouge pas la vue (%.1f°), un geste la tourne (%.0f°)", nom, petit, grand))
	end
	-- 240 pixels, lentement puis d'un coup sec
	local Reglages = F.requerirClient(F.client.Reglages)
	local function geste(images)
		F.avancer(1) local r0, x = regard(), 760
		local t = poser("HookshotSaut", x, 330) t.Position = V.new(x - 10, 330, 0) F.signalDe(uis, "InputChanged"):tirer(t, true) F.avancer(1 / 60, 1 / 60)
		for i = 1, images do t.Position = V.new(x - 10 - i * 200 / images, 330, 0) F.signalDe(uis, "InputChanged"):tirer(t, true) F.avancer(1 / 60, 1 / 60) end
		lever(t) return ecart(r0, regard())
	end
	local lent, vif = geste(60), geste(10) Reglages.valeurs.viragesVifs = false local sans = geste(10) Reglages.valeurs.viragesVifs = true
	verifier(vif > lent * 1.25 and vif < lent * 1.75, string.format("un geste vif tourne plus loin : %.0f° (lent : %.0f°)", vif, lent))
	verifier(math.abs(sans - lent) < lent * 0.12, string.format("Virages rapides éteint : pareil dans les deux cas (%.0f°)", sans))
	F.avancer(2)
end
-- le débutant voit le nom des boutons ; après trois duels, seulement les dessins
do
	local P = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
	local function nom(b) return gui[b]:FindFirstChildWhichIsA("TextLabel").Text end
	F.avancer(0.3) verifier(nom("HookshotSaut") ~= "" and nom("HookshotGrappin") ~= "" and #nom("HookshotDash") > 2, `débutant : le nom des boutons ({nom("HookshotSaut")}, {nom("HookshotDash")})`) photo("noms")
	P.fixer(F.joueur, "duels", 3) P.envoyer(F.joueur) F.avancer(0.5)
	verifier(nom("HookshotSaut") == "" and nom("HookshotGrappin") == "" and #nom("HookshotDash") == 1, "après trois duels : seulement les dessins")
end
-- les armes : une case chacune, on prend directement celle qu'on veut
for _, k in { 3, 4, 2, 1 } do
	local ordre = { "Pulsar", "Eventail", "Comete", "Aiguille" }
	F.signalDe(gui.Armes["Arme" .. k], "InputBegan"):tirer(doigt()) F.avancer(0.5)
	verifier(Etat.arme == ordre[k], `case {k} : {Etat.arme}`)
end
local charges = Etat.chargesDash e = poser("HookshotDash") F.avancer(0.1) lever(e) verifier(Etat.chargesDash == charges - 1, "DASH consomme une charge") F.avancer(0.5)
-- le double appui : un petit appui, puis un doigt qui reste, tire ; un doigt qui glisse ne tire jamais
local function toucher(x, y) local t = doigt(x, y) F.signalDe(uis, "InputBegan"):tirer(t, false) return t end
F.avancer(1.5) avant = Etat.munitions[Etat.arme]
lever(toucher(600, 150)) F.avancer(0.1) e = toucher(604, 152) F.avancer(0.5)
verifier(Etat.munitions[Etat.arme] < avant, `double appui : ça tire ({avant} -> {Etat.munitions[Etat.arme]})`)
lever(e) F.avancer(0.3) avant = Etat.munitions[Etat.arme] F.avancer(0.6) verifier(Etat.munitions[Etat.arme] == avant, "doigt levé : plus de tir")
for _ = 1, 4 do e = toucher(600, 150) e.Position = roblox.Vector3.new(700, 150, 0) F.avancer(0.08) lever(e) F.avancer(0.06) end
e = toucher(600, 150) F.avancer(0.4) lever(e) verifier(Etat.munitions[Etat.arme] == avant, "tourner la vue par petits coups de doigt ne tire pas")

-- le tir automatique : rien tant qu'il est éteint ; allumé, il tire sur l'ennemi du viseur, et seulement sur lui
do
	local WS, V, CF = F.service("Workspace"), roblox.Vector3, roblox.CFrame
	local Combattants = F.requerirClient(F.service("ReplicatedStorage").Shared.Combattants)
	local Reglages = F.requerirClient(F.client.Reglages)
	local perso = F.joueur.Character
	F.cameraLibre = false
	-- un adversaire devant soi, bien visible, pendant `duree` secondes ; répond les balles parties
	local function viserUnBot(duree, decalage)
		F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Recharger) F.avancer(2.2)
		local parties, vu, n = 0, 0, Etat.munitions[Etat.arme]
		while vu < duree and parties < 8 do
			local oeil, but = perso.Head.Position, nil
			for _, b in Combattants.bots() do
				local p = Combattants.personnage(b)
				if p and p.Humanoid.Health > 0 and not p:FindFirstChildOfClass("ForceField") then
					for k = 0, 35 do
						local l = 26 - k // 12 * 8
						local q = oeil + V.new(math.cos(k * 0.52) * l, 0, math.sin(k * 0.52) * l)
						if not F.murs(oeil, q - oeil) then p:PivotTo(CF.new(q.X, q.Y, q.Z)) p.Humanoid.Health = 100 but = p break end
					end
				end
				if but then break end
			end
			for _ = 1, 24 do
				if but and but.Parent then
					local v = but.HumanoidRootPart.Position - perso.Head.Position
					local a = math.rad(decalage)
					F.regard = CF.Angles(0, math.atan2(-v.X, -v.Z) + a, 0) * CF.Angles(math.asin(v.Unit.Y), 0, 0)
				end
				F.avancer(1 / 60, 1 / 60) vu += 1 / 60
				local m = Etat.munitions[Etat.arme] if m < n then parties += n - m end n = m
			end
		end
		return parties
	end
	local eteint = viserUnBot(2, 0)
	lever(poser("TirAuto")) F.avancer(0.3)
	verifier(Reglages.valeurs.tirAuto, "AUTO allume le tir automatique")
	local allume = viserUnBot(12, 0)
	lever(poser("TirAuto")) F.avancer(0.3) verifier(not Reglages.valeurs.tirAuto, "AUTO l'éteint")
	verifier(eteint == 0 and allume >= 8, `tir automatique : {eteint} balle éteint, {allume} balles allumé`)
	F.cameraLibre, F.regard = true, nil
end

-- éliminé : les boutons de combat s'en vont, SCORES et MENU restent
do
	local h = F.joueur.Character.Humanoid h.Health = 0 F.avancer(0.5)
	verifier(not gui.HookshotTir.Visible and gui.Menu.Visible and gui.Scores.Visible, "éliminé : seuls SCORES et MENU restent")
	F.avancer(7) h = F.joueur.Character.Humanoid h.MaxHealth = 1e6 h.Health = 1e6 F.avancer(0.3)
	verifier(gui.HookshotTir.Visible, "de retour : les boutons aussi")
end

-- placer les boutons soi-même
do
	local Reglages = F.requerirClient(F.client.Reglages)
	lever(poser("Menu")) F.avancer(1) F.onglet("Reglages") F.avancer(0.5) photo("reglages") F.cliquer("PLACER") F.avancer(0.3)
	verifier(gui.Enabled and gui.HookshotSaut.Visible, "PLACER montre tous les boutons, même le saut") photo("placer")
	local b = gui.HookshotTir
	local x0, y0, t0 = b.Position.X.Offset, b.Position.Y.Offset, b.Size.X.Offset
	local g = poser("HookshotTir", x0, y0) g.Position = roblox.Vector3.new(x0 - 80, y0 - 40, 0) F.signalDe(uis, "InputChanged"):tirer(g, true) lever(g)
	F.cliquer("PLUS GRAND") F.cliquer("PLUS GRAND") F.avancer(0.1)
	verifier(math.abs(b.Position.X.Offset - (x0 - 80)) < 2 and math.abs(b.Position.Y.Offset - (y0 - 40)) < 2 and b.Size.X.Offset > t0 * 1.15, "un bouton se déplace et s'agrandit")
	verifier(Etat.munitions[Etat.arme] ~= nil and not Etat.vise, "rien ne se déclenche pendant ce temps")
	F.cliquer("TERMINÉ") F.avancer(0.3)
	verifier(not gui.Enabled and string.find(Reglages.valeurs.placeBoutons, "^Tir:%d+,%d+,120$") ~= nil, `la place est gardée ({Reglages.valeurs.placeBoutons})`)
	F.avancer(3)
	verifier(F.requerirServeur(F.service("ServerScriptService").Serveur.Profil).donnees(F.joueur).reglages.placeBoutons == Reglages.valeurs.placeBoutons, "et sauvegardée dans le profil")
	F.cliquer("PLACER") F.avancer(0.2) F.cliquer("REMETTRE À ZÉRO") F.cliquer("TERMINÉ") F.avancer(0.2)
	verifier(Reglages.valeurs.placeBoutons == "" and math.abs(b.Position.X.Offset - x0) < 1 and b.Size.X.Offset == t0, "REMETTRE À ZÉRO rend la place d'origine")
	F.touche("ButtonB") F.avancer(0.5)
	F.signalDe(uis, "LastInputTypeChanged"):tirer(E.UserInputType.Touch) F.avancer(0.5)
end
e = poser("Scores") F.avancer(0.3) local vu = table.concat(F.textes(), "|") verifier(vu:find("RATIO", 1, true) ~= nil, "SCORES montre le tableau") lever(e) F.avancer(0.2)
verifier(table.concat(F.textes(), "|"):find("RATIO", 1, true) == nil, "SCORES le cache")
lever(poser("Menu")) F.avancer(1) verifier(Etat.pageOuverte and not gui.Enabled, "MENU ouvre le menu, les boutons disparaissent")

-- on branche une manette
F.touche("ButtonB") F.avancer(0.5) verifier(not Etat.pageOuverte, "manette : B ferme le menu")
F.signalDe(uis, "LastInputTypeChanged"):tirer(E.UserInputType.Gamepad1) F.avancer(0.5)
verifier(not gui.Enabled, "manette : les boutons tactiles s'effacent") photo("manette")
F.touche("ButtonStart") F.avancer(0.5) F.touche("ButtonR1") F.avancer(0.5)
verifier(table.concat(F.textes(), "|"):find("PASS DE SAISON", 1, true) ~= nil, "manette : R1 passe au pass") F.touche("ButtonR1") F.avancer(0.5)
verifier(table.concat(F.textes(), "|"):find("COLLECTION", 1, true) ~= nil, "et encore à l'arsenal")
F.touche("ButtonL1") F.avancer(0.3)
if F.taille.Y < 501 then F.taille = roblox.Vector2.new(1180, 820) end -- (la liste des touches n'est montrée que sur un grand écran)
F.onglet("Reglages") F.avancer(0.5) local r = table.concat(F.textes(), "|")
verifier(r:find("Croix gauche", 1, true) ~= nil and r:find("Clic gauche", 1, true) == nil, "réglages : les boutons de la manette") photo("reglages_manette")
F.signalDe(uis, "LastInputTypeChanged"):tirer(E.UserInputType.Touch) F.avancer(0.5) r = table.concat(F.textes(), "|")
verifier(r:find("GLISSE", 1, true) ~= nil and r:find("Croix gauche", 1, true) == nil, "réglages : les boutons du téléphone") photo("reglages_tactile")
F.touche("ButtonB") F.avancer(0.3)
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
