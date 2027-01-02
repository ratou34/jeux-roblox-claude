-- 🌀 Les enchaînements de mouvements : compteur, récompenses, défis, triche impossible.
--   lune run tests/enchainement.luau build/Hookshot.rbxlx [fichier.json des écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(7)
local RS = F.service("ReplicatedStorage")
local serveur = F.service("ServerScriptService").Serveur
local Combat, Profil, Combattants = F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Profil), F.requerirServeur(RS.Shared.Combattants)
local Economie, Style = F.requerirServeur(RS.Shared.Economie), F.requerirServeur(RS.Shared.Style)
local J, R = F.joueur, RS.Remotes
-- (les bots se battent autour : le joueur doit rester en vie pendant tout le test)
do local h = J.Character.Humanoid if h.Health <= 0 then F.avancer(6) h = J.Character.Humanoid end h.MaxHealth = 1e6 h.Health = 1e6 end
local function stat(nom) return Profil.donnees(J).stats[nom] or 0 end

-- les règles
local c = Style.nouvelle()
for i, nom in { "dash", "glisse", "mur", "saut_mural", "saut_mural" } do Style.noter(c, nom, i) end
verifier(c.nombre == 4, "répéter le même mouvement ne fait pas monter")
verifier(Style.nombre(c, 5 + Style.FENETRE + 0.1) == 0, "l'enchaînement se perd quand on s'arrête")
Style.noter(c, "dash", 20) verifier(c.nombre == 1, "et repart de 1")
for j = 1, 40 do
	local d, m = Economie.defis(j), 0
	for _, x in d do for _, nom in { "elims_style", "saut_mural", "grappin", "glisse", "trampoline", "enchainements", "parcours" } do if x.mesure == nom then m += 1 end end end
	assert(m == 1 and #d == 3, "un défi de mouvement par jour")
end
verifier(true, "chaque jour a exactement un défi de mouvement")

-- un vrai enchaînement, envoyé par le joueur
for _, nom in { "dash", "glisse", "double_saut", "mur", "saut_mural", "dash", "mur" } do R.Mouvement:FireServer(nom) F.avancer(0.3) end
verifier(Combat.enchainement(J) == 7, `le serveur compte pareil : ×{Combat.enchainement(J)}`)
verifier(stat("saut_mural") == 1 and stat("dash") == 2 and stat("enchainements") == 1, "statistiques et défis avancent")
-- triche : cent messages d'un coup
local avant = stat("saut_mural")
for _ = 1, 100 do R.Mouvement:FireServer("saut_mural") end F.avancer(0.1)
verifier(stat("saut_mural") - avant <= 1, "répéter le message ne rapporte rien")

-- l'affichage, et une élimination en plein enchaînement
local Etat = F.requerirClient(F.client.Etat)
for _, a in { "HookshotDash", "HookshotSaut", "HookshotDash" } do F.action(a, true) F.avancer(0.35) F.action(a, false) end
local t = F.horloge
local StyleJ = F.requerirClient(RS.Shared.Style)
for _, nom in { "glisse", "mur", "saut_mural", "dash" } do StyleJ.noter(Etat.enchainement, nom, t) R.Mouvement:FireServer(nom) end
F.avancer(0.3)
local vu = table.concat(F.textes(), "|")
verifier(vu:find("×", 1, true) ~= nil, "le compteur est affiché") photo("enchainement")
-- un bot en vie (il a pu se faire éliminer entre-temps)
local cible, perso = nil, nil
for _, b in Combattants.bots() do
	local p = Combattants.personnage(b)
	if p and p.Humanoid.Health > 0 then cible, perso = b, p break end
end
local bouclier = perso:FindFirstChildOfClass("ForceField") if bouclier then bouclier:Destroy() end
local charges, eclats, style = Etat.chargesDash, J:GetAttribute("Eclats"), Combat.enchainement(J)
Combat.infliger(cible, 500, J, "Pulsar", nil, false) F.avancer(0.2)
verifier(Etat.chargesDash == charges + 1, `une charge de dash rendue ({charges} -> {Etat.chargesDash})`)
verifier(J:GetAttribute("Eclats") - eclats >= math.floor((Economie.GAINS.ELIMINATION + Style.bonus(style)) * Economie.GAINS.BOT), `bonus de style (×{style}) : +{J:GetAttribute("Eclats") - eclats} éclats`)
verifier(stat("elims_style") == 1, "comptée comme élimination en enchaînement")
F.avancer(4) verifier(Combat.enchainement(J) == 0 and table.concat(F.textes(), "|"):find("×", 1, true) == nil, "le compteur disparaît ensuite")
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
