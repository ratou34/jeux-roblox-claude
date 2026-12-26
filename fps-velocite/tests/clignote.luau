-- 💡 Les néons qui clignotent : seulement ceux qu'on a sous les yeux ; aucun sur téléphone
--   [TACTILE=1 ECRAN=667x375] lune run tests/clignote.luau build/Hookshot.rbxlx
local process, roblox = require("@lune/process"), require("@lune/roblox")
local V = roblox.Vector3
local F = require("./faux_roblox").creer(process.args[1])
local tactile, rate = process.env.TACTILE == "1", 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local R = F.requerirClient(F.client.Reglages)
if not tactile then R.changer(R.cleQualite, "Haute") end
F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1", "Ruelle") F.avancer(12)
local WS, CS = F.service("Workspace"), F.service("CollectionService")
local function neon(loin)
	local p = F.nouveau("Part") p.Transparency = 0.1 p.Position = WS.CurrentCamera.CFrame.Position + V.new(loin, 0, 0) p.Parent = WS
	p:SetAttribute("Periode", 1) p:SetAttribute("Faible", 0.8) CS:AddTag(p, "Decor_Clignote")
	return p
end
local pres, loin = neon(20), neon(600)
local vus, vusLoin, bas, haut = {}, {}, 1, 0
for _ = 1, 40 do
	F.avancer(0.05) vus[pres.Transparency] = true vusLoin[loin.Transparency] = true
	bas, haut = math.min(bas, pres.Transparency), math.max(haut, pres.Transparency)
end
local function combien(x) local n = 0 for _ in x do n += 1 end return n end
verifier((combien(vus) > 10 and haut > 0.7 and bas < 0.2) == not tactile, `celui d'à côté clignote : {if tactile then "non" else "oui"} ({combien(vus)} valeurs)`)
verifier(combien(vusLoin) == 1 and math.abs(loin.Transparency - 0.1) < 0.001, "celui d'une autre arène reste allumé, sans rien coûter")
if not tactile then
	R.changer(R.cleQualite, "Basse") F.avancer(2)
	verifier(math.abs(pres.Transparency - 0.1) < 0.001, "en qualité Basse, il reste allumé")
end
-- la carte n'est relue que si elle change
do
	local duels, lectures = WS.Duels, 0
	F.surParcours = function(o) if o == duels then lectures += 1 end end
	F.avancer(14)
	verifier(lectures == 0, `rien n'a changé : la carte n'est pas relue ({lectures})`)
	local p = F.nouveau("Part") p.CanCollide = false p.Parent = duels:GetChildren()[1]
	F.avancer(5)
	verifier(lectures == 1, `un objet arrive : relue une fois ({lectures})`)
	F.surParcours = nil
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
