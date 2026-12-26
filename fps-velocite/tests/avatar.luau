-- 🧍 L'accueil : le personnage du joueur tient son arme ; s'il ne se charge pas, l'arme seule.
--   [TACTILE=1 ECRAN=667x375] lune run tests/avatar.luau build/Hookshot.rbxlx [fichier.json : pour tests/rendu_scene.py]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
-- un corps R15 en blocs, avec ses articulations
local corpsR15 = require("./corps_r15")(F)
local demandes, corps, c15 = 0, nil, nil
F.avatar = function()
	demandes += 1
	c15 = corpsR15.creer("Motor6D", 1)
	corps = c15.perso
	return corps
end
if process.env.SANSAVATAR then F.avatar = nil end
F.magasin, F.studio = {}, false
if process.args[3] then F.pieces = require("@lune/serde").decode("json", require("@lune/fs").readFile(process.args[3])) end
F.demarrerServeur() F.connecter() F.avancer(3)
F.joueur:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer("VOIR LE MENU") F.avancer(1.5)
local WS = F.service("Workspace")
local arme
local function suivre() if c15 then c15.suivre() end local w = arme().PrimaryPart:FindFirstChildOfClass("Weld") if w then arme():PivotTo(w.Part0.CFrame * w.C0) end F.avancer(0.03) end
function arme() for _, m in WS.Vitrine:GetChildren() do if m.ClassName == "Model" and m.PrimaryPart and m.Name ~= "Avatar" then return m end end return nil end
if F.avatar then
	for _ = 1, 4 do suivre() end
	local a = WS.Vitrine:FindFirstChild("Avatar")
	verifier(a ~= nil and demandes == 1, `son personnage est sur le socle ({demandes} demande)`)
	local main = a.RightHand
	local soudure = arme().PrimaryPart:FindFirstChildOfClass("Weld")
	verifier(soudure and soudure.Part0 == main and not arme().PrimaryPart.Anchored and (arme().PrimaryPart.Position - main.Position).Magnitude < 1, "l'arme est dans sa main")
	verifier((a.LeftHand.Position - arme().PrimaryPart.Position).Magnitude < 1.6 and math.abs(arme():GetPivot().LookVector:Dot(a.HumanoidRootPart.CFrame.RightVector)) > 0.8, "il la tient à deux mains, de côté : on la voit en entier") photo("accueil")
	verifier(a.HumanoidRootPart.Anchored and not a.Head.CanQuery, "immobile, sans gêner les clics")
	F.onglet("Arsenal") F.avancer(0.5)
	verifier(WS.Vitrine:FindFirstChild("Avatar") == nil and arme() ~= nil, "à l'arsenal : l'arme seule")
	F.onglet("Accueil") F.avancer(0.5)
	verifier(WS.Vitrine:FindFirstChild("Avatar") ~= nil and demandes == 1, "de retour à l'accueil : il revient, sans le retélécharger")
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1") F.avancer(12)
	verifier(WS:FindFirstChild("Vitrine") == nil and corps.Parent == nil, "en duel : tout est rangé")
else
	verifier(WS.Vitrine:FindFirstChild("Avatar") == nil and arme() ~= nil, "pas d'avatar : l'arme seule, comme avant")
end
-- la ville derrière lui : à l'accueil seulement, sur ordinateur, si ses modèles sont là
if F.avatar then
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "quitter") F.avancer(4)
	local R = F.requerirClient(F.client.Reglages)
	if not process.env.TACTILE then R.changer(R.cleQualite, "Haute") end
	F.onglet("Arsenal") F.avancer(1.5) F.onglet("Accueil") F.avancer(2.5)
	local function ville() return WS:FindFirstChild("Vitrine") and WS.Vitrine:FindFirstChild("Ville") end
	local la = ville() ~= nil
	verifier(la == (F.pieces ~= nil and not process.env.TACTILE), `à l'accueil, la ville est derrière lui ({if la then #ville():GetChildren() .. " pièces" else "non"})`)
	if la then
		local avant = {}
		for _, p in ville():GetChildren() do avant[p] = p.Position end
		F.avancer(0.5)
		local bouge, solides = 0, 0
		for p, o in avant do if (p.Position - o).Magnitude > 0.05 then bouge += 1 end if p.CanCollide or p.CanQuery then solides += 1 end end
		verifier(bouge >= 12 and solides == 0, `ses voitures volent ({bouge} pièces), rien n'est solide`)
		F.onglet("Arsenal") F.avancer(0.5)
		verifier(ville() == nil, "à l'arsenal : le studio neutre")
	end
end
ecrire()
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
