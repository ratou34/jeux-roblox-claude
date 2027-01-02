-- 🎯 Le stand de tir : on y entre, on tire vraiment sur les cibles, 45 secondes, score, médaille, triche refusée.
--   lune run tests/stand.luau build/Hookshot.rbxlx [fichier.json des écrans | -]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, if process.args[2] ~= "-" then process.args[2] else nil)
local V, CF = roblox.Vector3.new, roblox.CFrame
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, ws = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
local Parcours, Etat = F.requerirServeur(RS.Shared.Parcours), F.requerirClient(F.client.Etat)
local function stat(n) return Profil.donnees(J).stats[n] or 0 end
F.cliquer("AUTRES MODES") F.cliquer("TUTORIEL") F.avancer(0.6)
verifier(vu("STAND DE TIR") and vu("45 cibles"), "le stand est sur la page d'entraînement") photo("page")
F.cliquer("COMMENCER", 4) F.avancer(2.5)
local function cibles() local d = ws:FindFirstChild("StandDeTir") return if d then d:GetChildren() else {} end
verifier(Etat.entrainement == "Stand" and #cibles() == 1, "on y est, la cible de départ attend")
verifier((J.Character.HumanoidRootPart.Position - Parcours.STAND_ICI).Magnitude < 8, "à la bonne place")
verifier(vu("Tire sur la cible jaune"), "la consigne s'affiche") photo("depart")
-- Le simulateur ne voit que les murs fixes : un rayon qui ne touche rien = rien ne cache la cible.
-- On annonce ensuite l'impact comme le fait Armes.client.luau.
local function tirer(m)
	-- le vrai tir part au serveur (il compte les balles) ; chargeur vide : on recharge, comme un joueur
	if Etat.munitions[Etat.arme] <= 0 then F.action("HookshotRecharge", true) F.avancer(3) end
	F.souris = true F.action("HookshotTir", true) F.avancer(0.05) F.action("HookshotTir", false) F.souris = false F.avancer(0.05)
	if not m.Parent or #m:GetChildren() == 0 then return nil end -- (ce tir-là l'a touchée)
	local oeil = ws.CurrentCamera.CFrame.Position
	local vers = m:GetChildren()[1].CFrame.Position - oeil
	local r = ws:Raycast(oeil, vers * 1.1, { FilterType = "Exclude", FilterDescendantsInstances = { J.Character } })
	if not r then local p = m:GetChildren()[1] for _, f in Etat.surImpact do f(p) end end
	return r
end
local r = tirer(cibles()[1]) verifier(r == nil, "rien ne cache la cible de départ")
F.avancer(0.2) verifier(#cibles() == 3, "trois cibles apparaissent") photo("tir")
local eclats, faites, cachees = J:GetAttribute("Eclats"), 0, 0
local x0 = nil
while #cibles() == 3 and faites < 60 do
	local bouge = cibles()[1]:GetChildren()[1].CFrame.Position
	F.avancer(1.1) -- (+ le tir et une recharge)
	if faites == 15 then photo("milieu") x0 = (cibles()[1]:GetChildren()[1].CFrame.Position - bouge).Magnitude end
	if #cibles() ~= 3 then break end
	local r2 = tirer(cibles()[1]) faites += 1
	if r2 then cachees += 1 end
end
F.avancer(0.5) photo("bilan")
verifier(cachees == 0, `toutes les cibles sont visibles depuis la place ({cachees} cachées sur {faites})`)
verifier(#cibles() == 1, "à la fin, la cible de départ revient")
local tirs = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat).visee(J).tirs verifier(tirs >= faites, `le serveur a bien reçu les tirs ({tirs} pour {faites})`)
local s = stat("score_Stand") verifier(s >= 30 and s <= 36, `score gardé : {s}`)
verifier(vu("Médaille argent") and stat("medaille_Stand") == 2, "médaille d'argent") verifier(J:GetAttribute("Eclats") >= eclats + 400, "argent et bronze payés")
verifier(RS:GetAttribute("RecordTemps_Stand") == s, "record du serveur")
F.dire(J, RS.Remotes.Entrainement, "fini", 200) F.avancer(0.2) verifier(stat("score_Stand") == s, "un score sans série est refusé")
F.dire(J, RS.Remotes.Entrainement, "debut") F.avancer(2) F.dire(J, RS.Remotes.Entrainement, "fini", 100) F.avancer(0.2) verifier(stat("score_Stand") == s, "une série trop courte est refusée")
F.dire(J, RS.Remotes.Entrainement, "debut") F.avancer(45.5) F.dire(J, RS.Remotes.Entrainement, "fini", 90) F.avancer(0.2) verifier(stat("score_Stand") == s, "un gros score sans tirer est refusé")
F.touche("T") F.avancer(0.2) verifier(#cibles() == 1 and not vu("Médaille"), "T recommence")
J.Character:PivotTo(CF.new(Parcours.STAND_ICI - V(0, 60, 0))) F.avancer(0.3)
verifier((J.Character.HumanoidRootPart.Position - Parcours.STAND_ICI).Magnitude < 8, "tombé : on est ramené")
-- du stand à un parcours, et retour
F.dire(J, RS.Remotes.Entrainement, "entrer", "Faille") F.avancer(2.5)
verifier(Etat.entrainement == "Faille" and ws:FindFirstChild("StandDeTir") == nil and vu("LA FAILLE") and not vu("STAND DE TIR"), "du stand à un parcours")
F.dire(J, RS.Remotes.Entrainement, "entrer", "Stand") F.avancer(2.5)
verifier(Etat.entrainement == "Stand" and #cibles() == 1 and not vu("LA FAILLE") and ws.Gravity == Parcours.GRAVITE, "et du parcours au stand")
F.dire(J, RS.Remotes.Entrainement, "quitter") F.avancer(2)
verifier(Etat.entrainement == nil and ws:FindFirstChild("StandDeTir") == nil and ws.Gravity == RS:GetAttribute("Gravite"), "retour à l'arène")
for i, x in F.erreurs do if type(i) == "number" then rate += 1 print("  💥 " .. x) end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
