-- 🎮 Les menus à la manette : toujours un bouton choisi, jamais un bouton caché derrière un autre écran.
--   lune run tests/manette_menus.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local F = require("./faux_roblox").creer(process.args[1])
local uis = F.donnees[F.service("UserInputService")].extra
uis.GamepadEnabled, uis.KeyboardEnabled = true, false
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, Gui = F.service("ReplicatedStorage"), F.joueur, F.service("GuiService")
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Combat = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Combat)
local Etat = F.requerirClient(F.client.Etat)
local function choisi() local o = Gui.SelectedObject return if o then o else nil end
local function ecran(o) while o and not o:IsA("ScreenGui") do o = o.Parent end return o and o.Name end
local function mot(o) if o.Text ~= "" then return o.Text end for _, ici in { o, o.Parent } do for _, d in ici:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then return d.Text end end end return "?" end
local function visible(o) while o and not o:IsA("ScreenGui") do if not o.Visible then return false end o = o.Parent end return o ~= nil and o.Enabled end
local function dit() local o = choisi() return if o then `{ecran(o)} : {mot(o)}` else "rien" end
local function attendre(f, duree) local t = F.horloge while not f() and F.horloge - t < duree do F.avancer(0.1) end return f() end
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end

verifier(choisi() ~= nil and ecran(choisi()) == "MenuHookshot" and visible(choisi()), "au menu, un bouton est choisi (" .. dit() .. ")")
for _ = 1, 6 do
	F.touche("ButtonR1") F.avancer(0.1) F.touche("ButtonR1", true) F.avancer(1)
	verifier(choisi() ~= nil and ecran(choisi()) == "MenuHookshot" and visible(choisi()), "page suivante avec RB : " .. dit())
end

F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
attendre(function() local c = config() return c ~= nil and c:GetAttribute("Etat") == "EnCours" end, 30) F.avancer(0.5)
verifier(choisi() == nil, "en duel, aucun bouton choisi : les touches servent à jouer")
local function gagner()
	local fini = false
	for _ = 1, 9 do
		attendre(function() local c = config() fini = c == nil or c:GetAttribute("Etat") == "Fin" or Etat.resultatOuvert return fini or c:GetAttribute("Etat") == "EnCours" end, 14) if fini then break end F.avancer(0.2)
		for _, b in Combattants.bots() do if b:GetAttribute("Duel") == J:GetAttribute("Duel") then Combat.infliger(b, 5000, J, "Pulsar", nil, true) end end
		F.avancer(0.4)
	end
end
gagner()
-- pendant tout ce temps, jamais un bouton du menu caché derrière l'écran de fin
local cache, tot = false, false
local t = F.horloge local arrive = nil
while F.horloge - t < 30 and not (arrive and F.horloge - arrive > 3) do
	F.avancer(0.05)
	local fin = J.PlayerGui.ResultatDuel.Enabled
	if fin and not arrive then arrive = F.horloge end
	local o = choisi()
	if fin and F.horloge - arrive > 0.12 and o and ecran(o) ~= "ResultatDuel" then cache = true end
	if fin and F.horloge - arrive > 0.12 and F.horloge - arrive < 0.4 and o then tot = true end
end
verifier(arrive ~= nil, "l'écran de fin s'affiche")
verifier(not cache, "jamais un bouton caché derrière")
verifier(not tot, "rien n'est choisi tout de suite : un saut en trop ne valide rien")
verifier(choisi() ~= nil and ecran(choisi()) == "ResultatDuel" and string.find(mot(choisi()), "DUEL SUIVANT") ~= nil, "puis DUEL SUIVANT (REJOUER, après ses premiers duels) est choisi (" .. dit() .. ")")
local page = Etat.pageOuverte
F.touche("ButtonR1") F.avancer(0.1) F.touche("ButtonR1", true) F.avancer(0.5)
verifier(Etat.pageOuverte == page and ecran(choisi()) == "ResultatDuel", "RB ne change pas la page cachée derrière")
F.cliquer("MENU") F.avancer(1.5)
verifier(choisi() ~= nil and ecran(choisi()) == "MenuHookshot" and visible(choisi()), "retour au menu : un bouton est choisi (" .. dit() .. ")")

uis.GamepadEnabled, uis.KeyboardEnabled = false, true
F.donnees[F.service("UserInputService")].signaux.LastInputTypeChanged:tirer(require("@lune/roblox").Enum.UserInputType.MouseButton1) F.avancer(0.5)
verifier(choisi() == nil, "à la souris, plus de cadre autour des boutons")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end

-- pendant le chargement : seulement PASSER, jamais le menu caché derrière
F = require("./faux_roblox").creer(process.args[1])
F.chargement, F.delaiChargement = true, 1
uis = F.donnees[F.service("UserInputService")].extra
uis.GamepadEnabled, uis.KeyboardEnabled = true, false
F.demarrerServeur() F.connecter()
J, Gui = F.joueur, F.service("GuiService")
local derriere, passer, debut, branche = false, false, F.horloge, false
while J.PlayerGui:FindFirstChild("Chargement") and F.horloge - debut < 100 do
	F.avancer(1 / 60, 1 / 60)
	if not branche and J:GetAttribute("InterfacePrete") then
		-- (Roblox lit les boutons de la manette juste après Heartbeat : c'est là qu'il faut regarder)
		branche = true
		F.service("RunService").Heartbeat:Connect(function()
			local o = choisi()
			if o and ecran(o) ~= "Chargement" and J.PlayerGui:FindFirstChild("Chargement") then derriere = true end
		end)
	end
	local o = choisi()
	if o and J.PlayerGui:FindFirstChild("Chargement") then if ecran(o) == "Chargement" then passer = true else derriere = true end end
	if F.horloge - debut > 16 and passer then F.appuyer(choisi() or J.PlayerGui.Chargement) break end
end
verifier(passer and not derriere, "pendant le chargement, seulement le bouton PASSER")
F.avancer(3)
verifier(J.PlayerGui:FindFirstChild("Chargement") == nil and choisi() ~= nil and ecran(choisi()) == "MenuHookshot", "puis un bouton du menu (" .. dit() .. ")")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
