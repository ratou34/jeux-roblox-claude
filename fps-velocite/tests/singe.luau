-- 🐒 LE SINGE : il clique partout, appuie sur tout et envoie n'importe quoi au serveur. Aucune erreur permise,
-- et à la fin le jeu doit encore marcher normalement.
--   lune run tests/singe.luau build/Velocite.rbxlx [graine] [actions]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local Vector3 = require("@lune/roblox").Vector3
local graine, actions = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 700
math.randomseed(graine)
local alea = {
	NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end,
	NextInteger = function(_, a, b) return math.random(a, b) end,
}
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
Profil.gagner(J, 30000, "test") Profil.fixer(J, "trophees", 400) Profil.envoyer(J)
local journal, vues, rate = {}, 0, 0
local function noter(quoi) table.insert(journal, string.format("%.1f %s", F.horloge, quoi)) if #journal > 14 then table.remove(journal, 1) end end
local function controler()
	local n = 0
	for i, e in F.erreurs do
		if type(i) == "number" then
			n += 1
			if n > vues then
				rate += 1
				if rate <= 6 then print("  💥 " .. e) print("     avant : " .. table.concat(journal, " | ")) end
			end
		end
	end
	vues = n
	local perso = J.Character
	local r, h = perso and perso:FindFirstChild("HumanoidRootPart"), perso and perso:FindFirstChildOfClass("Humanoid")
	if r and r.Position ~= r.Position then rate += 1 print("  ❌ position impossible après " .. table.concat(journal, " | ")) process.exit(1) end
	if h and (h.Health ~= h.Health or h.Health > h.MaxHealth + 0.01) then rate += 1 print(`  ❌ vie impossible ({h.Health}) après ` .. table.concat(journal, " | ")) process.exit(1) end
end
local function un(liste) return liste[alea:NextInteger(1, #liste)] end
local function nImporteQuoi()
	return un({ 0, -1, 3, 1e18, 0 / 0, 1 / 0, "", "1V1", "2V2", "Folie", "Pulsar", "Surprise", "Sas", string.rep("x", 300), true, false, {}, { { d = 1 } }, { d = Vector3.new(0 / 0, 0, 0), x = 4 }, Vector3.new(0, 1, 0), Vector3.new(0 / 0, 0, 0), J, RS, "nil" })
end
local function argument() local v = nImporteQuoi() return if v == "nil" then nil else v end
local ACTIONS = { "VelociteDash", "VelociteGlisser", "VelociteGrappin", "VelociteRecharge", "VelociteSaut", "VelociteSprint", "VelociteTir", "VelociteVisee" }
local TOUCHES = { "One", "Two", "Three", "Four", "Tab", "M", "F", "B", "N", "P", "H", "C", "E", "K", "R", "Q", "T", "Y", "Escape", "Space", "ButtonA", "ButtonB", "ButtonY", "ButtonX", "ButtonStart", "ButtonSelect", "ButtonL1", "ButtonR1", "DPadUp", "DPadDown", "DPadLeft", "DPadRight", "W", "S" }
local remotes, demandes = {}, {}
for _, r in RS.Remotes:GetChildren() do table.insert(if r.ClassName == "RemoteFunction" then demandes else remotes, r) end
table.sort(remotes, function(a, b) return a.Name < b.Name end)
local clics = {}
for _ = 1, actions do
	local x = alea:NextNumber()
	if x < 0.45 then
		local b = F.boutons()
		if #b > 0 then
			local choisi = un(b)
			local ou = choisi.Text
			if ou == "" and choisi.Parent then for _, d in choisi.Parent:GetDescendants() do if d.ClassName == "TextLabel" and d.Text ~= "" then ou = d.Text break end end end
			clics[ou] = true noter("clic " .. ou) F.appuyer(choisi)
		end
	elseif x < 0.7 then
		local a = un(ACTIONS) noter(a) F.action(a, true) F.avancer(alea:NextNumber(0.02, 0.4)) F.action(a, false)
	elseif x < 0.85 then
		local t = un(TOUCHES) noter("touche " .. t) F.touche(t) F.avancer(alea:NextNumber(0.02, 0.2)) F.touche(t, true)
	elseif x < 0.93 then
		local r = un(remotes) noter("message " .. r.Name) F.dire(J, r, argument(), argument(), argument(), argument())
	elseif x < 0.96 and #demandes > 0 then
		noter("demande") F.demander(un(demandes), un({ "acheter", "acheterCoffre", "ouvrir", "equiper", "titre", "cadeau", "reglages", "robux", "bon", "coffreRobux", "inconnue" }), argument(), argument())
	elseif x < 0.97 then
		noter("mort") local h = J.Character and J.Character:FindFirstChildOfClass("Humanoid") if h then h.Health = 0 end
	elseif x < 0.98 then
		noter("attente") F.avancer(alea:NextNumber(3, 12))
	elseif x < 0.995 and J:GetAttribute("Duel") then -- (sinon il passe tout son temps en duel, sans voir les menus)
		noter("quitter") F.dire(J, RS.Remotes.Duel, "quitter")
	end
	F.avancer(alea:NextNumber(0.05, 0.8)) controler()
end
local nb, noms = 0, {} for n in clics do nb += 1 table.insert(noms, n) end
-- et maintenant, un duel normal
noter("duel final")
if J:GetAttribute("Duel") then F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(4) end
F.dire(J, RS.Remotes.Duel, "annuler") F.avancer(9)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 20 do F.avancer(0.2) end
local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "")
t = F.horloge while c and c:GetAttribute("Etat") ~= "EnCours" and F.horloge - t < 20 do F.avancer(0.2) end
local h = J.Character and J.Character:FindFirstChildOfClass("Humanoid")
if not c or c:GetAttribute("Etat") ~= "EnCours" or not h or h.Health <= 0 then rate += 1 print("  ❌ le jeu ne marche plus après : " .. table.concat(journal, " | ")) end
controler()
if process.args[4] then print(table.concat(noms, " / ")) end
print(`  {actions} actions, {nb} boutons différents (graine {graine})`)
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
