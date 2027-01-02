-- 🔎 Admirer son arme : V, ou RECHARGER avec un chargeur plein. Jamais au détriment du combat.
--   lune run tests/admirer.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(3) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
local J, Etat = F.joueur, F.requerirClient(F.client.Etat)
J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 1e6, 1e6
local camera = F.service("Workspace").CurrentCamera
local C = Etat.commandes
local function arme() -- (le modèle de l'arme, pas les bras)
	local vue = camera:FindFirstChild("VueArme")
	for _, m in vue and vue:GetChildren() or {} do if m.ClassName == "Model" and m.Name ~= "Munition" and not string.find(m.Name, "Bras") then return m end end
	return nil
end
local function place() return camera.CFrame:ToObjectSpace(arme():GetPivot()) end
local function tournee() local v = place().LookVector return math.abs(v.X) end -- 0 : elle vise droit devant
F.avancer(1)
verifier(arme() ~= nil and tournee() < 0.35, "au repos, elle vise devant")
C.HookshotInspecte(true) F.avancer(0.9)
verifier(tournee() > 0.6, string.format("V : on voit son côté (%.2f)", tournee()))
F.avancer(3.2)
verifier(tournee() < 0.35, "puis elle revient toute seule")
-- recharger, chargeur plein : pareil, sans rien demander au serveur
C.HookshotRecharge(true) F.avancer(0.9)
verifier(tournee() > 0.6 and not Etat.enRecharge, "RECHARGER, chargeur plein : on l'admire")
-- tirer l'arrête tout de suite, et le tir part
local avant, balles = Etat.dernierTir, Etat.munitions[Etat.arme]
C.HookshotTir(true) F.avancer(0.1) C.HookshotTir(false)
verifier(Etat.dernierTir ~= avant and Etat.munitions[Etat.arme] < balles, "tirer : le tir part aussitôt")
F.avancer(0.25)
verifier(tournee() < 0.35, string.format("et l'arme est déjà revenue (%.2f)", tournee()))
-- chargeur entamé : une vraie recharge
F.avancer(0.5) C.HookshotRecharge(true) F.avancer(0.2)
verifier(Etat.enRecharge, "chargeur entamé : RECHARGER recharge")
C.HookshotInspecte(true) F.avancer(0.2)
verifier(Etat.enRecharge, "pas d'inspection pendant la recharge") F.avancer(4)
-- viser, changer d'arme
C.HookshotInspecte(true) F.avancer(0.6) C.HookshotVisee(true) F.avancer(0.4)
verifier(tournee() < 0.2, "viser l'arrête") C.HookshotVisee(false) F.avancer(0.4)
C.HookshotInspecte(true) F.avancer(0.6) C.ArmeSuivante(true) F.avancer(0.5)
verifier(tournee() < 0.35, "changer d'arme aussi")
-- l'équipement des bras : les lumières à la couleur du skin ; seulement la manche au téléphone et en basse qualité
do
	local R = F.requerirClient(F.client.Reglages)
	local function bras() local n, neons = 0, 0 for _, p in camera.VueArme:GetDescendants() do if p.Name == "Equipement" then n += 1 end if p:IsA("BasePart") and p.Material.Name == "Neon" and string.find(p.Parent.Name, "Bras") then neons += 1 end end return n, neons end
	R.changer(R.cleQualite, "Haute") C.ArmeSuivante(true) F.avancer(0.5)
	local n, neons = bras() verifier(n >= 20 and neons >= 8, `bras : {n} pièces d'équipement, {neons} lumières`)
	R.changer(R.cleQualite, "Basse") C.ArmeSuivante(true) F.avancer(0.5)
	n, neons = bras() verifier(n == 0 and neons == 2, `en Basse : {n} pièce, {neons} lumières`)
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
