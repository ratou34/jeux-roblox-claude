-- 🏋️ Le centre d'entraînement dans une vraie session : menu, chrono, portes, chute, médaille, retour à l'arène.
--   lune run tests/entrainement.luau build/Hookshot.rbxlx [fichier.json des écrans]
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
local T0 = os.clock()
local Profil, Combat, Combattants = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
local Parcours = F.requerirServeur(RS.Shared.Parcours)
local function stat(n) return Profil.donnees(J).stats[n] end
local function racine() return J.Character.HumanoidRootPart end
local function portes(id)
	local l = {}
	for _, m in ws.Entrainement:GetChildren() do if m.Name == "Porte" and m:GetAttribute("Parcours") == id then l[m:GetAttribute("Numero")] = m:GetPivot().Position end end
	return l
end
-- déplace le joueur en ligne droite, à `vitesse` studs/s
local function aller(b, vitesse)
	local a = racine().Position
	local n = math.max(1, math.ceil((b - a).Magnitude / vitesse * 30))
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		J.Character:PivotTo(CF.new(p.X, p.Y, p.Z)) racine().AssemblyLinearVelocity = V(0, 0, 0) F.avancer(1 / 30)
	end
end

F.cliquer("AUTRES MODES") verifier(vu("TUTORIEL"), "un nouveau joueur se voit proposer le tutoriel") photo("accueil")
F.cliquer("TUTORIEL") F.avancer(0.6)
verifier(vu("PREMIERS PAS") and vu("LA FAILLE") and vu("VERTIGE") and vu("à prendre"), "la page des parcours") photo("page")
verifier(ws:FindFirstChild("Entrainement") == nil, "rien n'est construit tant que personne n'y va")
local nova = F.ajouterJoueur("Nova") F.dire(nova, RS.Remotes.Rejoindre) F.avancer(1) -- quelqu'un joue dans la grande arène
F.cliquer("COMMENCER") F.avancer(2)
local Etat = F.requerirClient(F.client.Etat)
verifier(Etat.entrainement == "Decouverte" and not Etat.menuOuvert, "le parcours commence")
local P = portes("Decouverte")
verifier((racine().Position - P[1]).Magnitude < 40, `le joueur est au départ ({math.floor((racine().Position - P[1]).Magnitude)} studs de la première porte)`)
verifier(ws.Gravity == Parcours.GRAVITE, "gravité normale")
verifier(vu("Cours vers l'anneau"), "la première leçon est affichée") photo("depart")
verifier(#Combattants.bots() >= 1, "la partie continue sans lui, avec des bots")
-- personne ne peut le blesser, et il ne marque pas de points
local perso = J.Character local b = perso:FindFirstChildOfClass("ForceField") if b then b:Destroy() end
Combat.infliger(J, 50, Combattants.bots()[1], "Pulsar") verifier(perso.Humanoid.Health == 100, "invulnérable")

-- une course : 45 studs/s, avec une chute à la troisième porte
local eclats = J:GetAttribute("Eclats")
for i = 1, 3 do aller(P[i], 45) end
verifier(vu("Porte 3 / 10"), "les portes sont comptées") photo("course")
J.Character:PivotTo(CF.new(P[3].X, P[3].Y - 100, P[3].Z - 20)) F.avancer(0.2)
verifier((racine().Position - P[3]).Magnitude < 12, "une chute ramène à la dernière porte")
aller(P[5], 45) verifier(vu("Porte 3 / 10") or vu("Porte 4 / 10") or vu("Porte 5 / 10"), "suite")
for i = 4, 9 do aller(P[i], 45) end
verifier(vu("Porte 9 / 10") and vu("cibles pour ouvrir"), "la leçon des cibles") photo("cibles")
aller(P[10], 45) F.avancer(0.3)
verifier(vu("Porte 9 / 10") and vu("Encore 3 cibles"), "l'arrivée reste fermée sans les cibles")
for _, m in ws.Entrainement:GetChildren() do if m.Name == "Cible" then for _, p in m:GetChildren() do if p.Name ~= "Racine" then for _, f in Etat.surImpact do f(p) end break end end end end
aller(P[9], 45) aller(P[10], 45) F.avancer(1.6)
photo("arrivee")
local t = stat("temps_Decouverte")
verifier(t ~= nil and t > 5000 and t < 60000, `temps gardé : {t and Parcours.format(t / 1000)}`)
verifier((stat("medaille_Decouverte") or 0) >= 1 and J:GetAttribute("Eclats") > eclats, `médaille {stat("medaille_Decouverte")}, +{J:GetAttribute("Eclats") - eclats} éclats`)
verifier(vu("+") and RS:GetAttribute("RecordNom_Decouverte") ~= nil, "le gain et le record du serveur sont affichés")

-- on recommence, plus vite : la médaille ne se paie pas deux fois
local medaille = stat("medaille_Decouverte") eclats = J:GetAttribute("Eclats")
F.touche("T") F.avancer(0.3)
verifier(vu("0:00,00") and (racine().Position - P[1]).Magnitude < 20, "T recommence au départ")
aller(P[1], 60) F.avancer(0.1) for i = 2, 9 do aller(P[i], 70) end
verifier(ws:FindFirstChild("Fantome") ~= nil, "le fantôme de la meilleure course court avec nous") photo("fantome")
for _, m in ws.Entrainement:GetChildren() do if m.Name == "Cible" then for _, p in m:GetChildren() do if p.Name ~= "Racine" then for _, f in Etat.surImpact do f(p) end break end end end end
aller(P[10], 45) F.touche("T") F.avancer(1.5) -- on repart aussitôt : le temps doit compter
verifier(stat("temps_Decouverte") < t, `nouveau record : {Parcours.format(stat("temps_Decouverte") / 1000)}`)
if stat("medaille_Decouverte") == medaille then verifier(J:GetAttribute("Eclats") == eclats, "la même médaille n'est pas payée deux fois") end
-- triche : annoncer un temps sans courir
local avant = stat("temps_Decouverte")
RS.Remotes.Entrainement:FireServer("fini", 1) F.avancer(1.5)
verifier(stat("temps_Decouverte") == avant, "un temps inventé est refusé")

-- un autre parcours, puis retour
F.touche("Semicolon") F.avancer(0.6) verifier(vu("QUITTER"), "le menu propose de quitter") photo("menu")
F.cliquer("QUITTER") F.avancer(3)
verifier(Etat.entrainement == nil and racine().Position.X < 1000, "retour dans l'arène")
verifier(vu("Premier à"), "le score de la partie revient")
F.touche("Semicolon") F.avancer(0.6) F.cliquer("AUTRES MODES") F.cliquer("ENTRAÎNEMENT") F.avancer(0.6) photo("page2")
F.cliquer("COMMENCER", 3) F.avancer(2)
verifier(Etat.entrainement == "Vertige", "départ de Vertige") photo("vertige")
for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
