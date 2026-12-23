-- 🚁 Le survol de la présentation : la caméra voit l'arène de haut, puis revient dans les yeux du joueur sans
-- avoir touché à sa visée. Dans les huit arènes.   lune run tests/survol.luau build/Hookshot.rbxlx [fichier.json | -]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, if process.args[2] ~= "-" then process.args[2] else nil)
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.cameraLibre = true
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, WS, J = F.service("ReplicatedStorage"), F.service("Workspace"), F.joueur
local cam = WS.CurrentCamera
local Etat, Reglages = F.requerirClient(F.client.Etat), F.requerirClient(F.client.Reglages)
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function etat() local c = config() return c and c:GetAttribute("Etat") end
local function lancer(carte)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", carte)
	local t = F.horloge while etat() ~= "Depart" and F.horloge - t < 8 do F.avancer(0.05, 0.05) end
end
local function finir() F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(7) end
local function hauteur() return cam.CFrame.Position.Y - J.Character.Head.Position.Y end
local function angle(a, b) return math.deg(math.acos(math.clamp(a:Dot(b), -1, 1))) end
for _, carte in F.requerirServeur(RS.Shared.ArenesDuel).ORDRE do
	lancer(carte) F.avancer(1, 1 / 30) photo("survol_" .. carte)
	local haut, voulu = hauteur(), Etat.regard.LookVector
	local vol = Etat.survol
	local vers = (config():GetAttribute("Centre") - cam.CFrame.Position).Unit
	-- la caméra ne traverse aucun mur : rien entre les yeux du joueur et elle
	local libre = not F.murs(J.Character.Head.Position, cam.CFrame.Position - J.Character.Head.Position)
	verifier(vol and haut > 7 and libre and angle(vers, cam.CFrame.LookVector) < 25, string.format("%s : à %.0f studs de haut, l'arène dans le champ", carte, haut))
	if carte == "Ruelle" then verifier(not J.PlayerGui.HUDHookshot.Enabled, "rien d'autre à l'écran pendant la présentation") end
	local saut, avant = 0, cam.CFrame
	local t = F.horloge
	while etat() == "Depart" and F.horloge - t < 8 do
		F.avancer(1 / 30, 1 / 30)
		saut = math.max(saut, (cam.CFrame.Position - avant.Position).Magnitude) avant = cam.CFrame
	end
	F.avancer(0.1, 1 / 30)
	verifier(not Etat.survol and J.PlayerGui.HUDHookshot.Enabled and math.abs(hauteur()) < 1.5 and angle(voulu, Etat.regard.LookVector) < 0.5 and angle(voulu, cam.CFrame.LookVector) < 4, string.format("%s : retour dans les yeux, visée intacte, sans à-coup (%.1f studs par image)", carte, saut))
	verifier(saut < 3.5, "pas de saut d'image")
	finir()
end
for _, cle in Reglages.CONFORT do Reglages.valeurs[cle] = false end
lancer("Ruelle") F.avancer(1) verifier(not Etat.survol and math.abs(hauteur()) < 1.5, "mode confort : pas de survol")
if ecrire then ecrire() end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
