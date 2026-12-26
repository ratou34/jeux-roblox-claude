-- 🧍 L'accueil : le personnage du joueur tient son arme ; s'il ne se charge pas, l'arme seule.
--   [TACTILE=1 ECRAN=667x375] lune run tests/avatar.luau build/Hookshot.rbxlx [fichier.json : pour tests/rendu_scene.py]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
-- un corps R15 en blocs, le bras droit levé comme avec un outil en main ; ses morceaux suivent la racine
local demandes, corps = 0, nil
local jaune, bleu, vert = C3.fromRGB(245, 205, 48), C3.fromRGB(13, 105, 172), C3.fromRGB(75, 151, 75)
local places = {}
F.avatar = function()
	demandes += 1
	corps = F.nouveau("Model")
	local function part(nom, t, cf, c) local x = F.nouveau("Part", corps) x.Name = nom x.Size = t x.CFrame = cf x.Color = c places[x] = cf return x end
	part("HumanoidRootPart", V(2, 2, 1), CF.new(), bleu).Transparency = 1
	part("Head", V(1.2, 1.2, 1.2), CF.new(0, 1.6, 0), jaune) part("UpperTorso", V(2, 1.6, 1), CF.new(0, 0.2, 0), bleu) part("LowerTorso", V(2, 0.4, 1), CF.new(0, -0.8, 0), bleu)
	part("LeftUpperArm", V(1, 2, 1), CF.new(-1.5, 0, 0), jaune) part("RightUpperArm", V(1, 1, 1.4), CF.new(1.5, 0.5, -0.3), jaune)
	part("RightHand", V(1, 0.3, 1), CF.new(1.5, 0.5, -1.1) * CF.Angles(math.rad(90), 0, 0), jaune)
	part("LeftUpperLeg", V(1, 2, 1), CF.new(-0.5, -2, 0), vert) part("RightUpperLeg", V(1, 2, 1), CF.new(0.5, -2, 0), vert)
	F.nouveau("Humanoid", corps).HipHeight = 2
	return corps
end
if process.env.SANSAVATAR then F.avatar = nil end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
F.joueur:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer("VOIR LE MENU") F.avancer(1.5)
local WS = F.service("Workspace")
local arme
local function suivre() for p, cf in places do if p.Name ~= "HumanoidRootPart" then p.CFrame = corps.HumanoidRootPart.CFrame * cf end end local w = arme().PrimaryPart:FindFirstChildOfClass("Weld") arme():PivotTo(w.Part0.CFrame * w.C0) F.avancer(0.03) end
function arme() for _, m in WS.Vitrine:GetChildren() do if m.ClassName == "Model" and m.PrimaryPart and m.Name ~= "Avatar" then return m end end return nil end
if F.avatar then
	for _ = 1, 4 do suivre() end
	local a = WS.Vitrine:FindFirstChild("Avatar")
	verifier(a ~= nil and demandes == 1, `son personnage est sur le socle ({demandes} demande)`)
	local main = a.RightHand
	local soudure = arme().PrimaryPart:FindFirstChildOfClass("Weld")
	verifier(soudure and soudure.Part0 == main and not arme().PrimaryPart.Anchored and (arme().PrimaryPart.Position - main.Position).Magnitude < 1, "l'arme est dans sa main") photo("accueil")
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
ecrire()
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
