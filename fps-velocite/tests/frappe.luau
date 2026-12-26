-- 💥 Plonger et frapper le sol : une onde de choc à ras du sol, chez soi et chez les autres, qui disparaît vite.
--   [TACTILE=1 ECRAN=667x375] lune run tests/frappe.luau build/Hookshot.rbxlx [scène.json pieces.json]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
if process.args[3] then F.pieces = require("@lune/serde").decode("json", require("@lune/fs").readFile(process.args[3])) end
local V = require("@lune/roblox").Vector3.new
local CF = require("@lune/roblox").CFrame
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local R = F.requerirClient(F.client.Reglages) if not process.env.TACTILE then R.changer(R.cleQualite, "Haute") end
local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local Etat = F.requerirClient(F.client.Etat)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sanctuaire")
for _ = 1, 200 do F.avancer(0.1) local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "") if c and c:GetAttribute("Etat") == "EnCours" then break end end
F.avancer(1)
local racine = J.Character.HumanoidRootPart
local pied = racine.Position - V(0, 3, 0)
-- les blocs lumineux autour de quelqu'un, à ras du sol
local function onde(p)
	local n, loin = 0, 0
	for _, x in WS:GetDescendants() do
		if x:IsA("BasePart") and x.Material.Name == "Neon" and x.Transparency < 0.95 and x.Anchored and (x.Color.R > 0.99 and (math.abs(x.Color.G - 236 / 255) < 0.01 or math.abs(x.Color.G - 178 / 255) < 0.01)) then
			local d = x.Position - p
			if math.abs(d.Y) < 2.5 and V(d.X, 0, d.Z).Magnitude < 11 then n += 1 loin = math.max(loin, V(d.X, 0, d.Z).Magnitude) end
		end
	end
	return n, loin
end
verifier(onde(pied) == 0, "rien avant")
Etat.frappes += 1 F.avancer(0.12, 1 / 60)
local n, loin = onde(pied)
verifier(n >= (if process.env.TACTILE then 8 else 30) and loin > 2, string.format("je frappe le sol : l'onde part de mes pieds (%d morceaux, %.1f studs)", n, loin))
if process.args[3] then
	F.cameraLibre = true
	for _, o in J.PlayerGui:GetChildren() do if o:IsA("ScreenGui") then o.Enabled = false end end
	local cam = WS.CurrentCamera
	local function vue(de, vers) local d = (vers - de).Unit cam.CFrame = CF.new(de) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0) * CF.Angles(math.asin(d.Y), 0, 0) end
	vue(pied + V(9, 6, 9), pied) photo("cote") vue(pied + V(0, 4.6, 0), pied + racine.CFrame.LookVector * 12) photo("oeil")
	F.cameraLibre = false
end
F.avancer(1)
verifier(onde(pied) == 0, "elle disparaît vite")
local autre = nil
for _, c in F.requerirServeur(RS.Shared.Combattants).dans(J:GetAttribute("Duel")) do if c ~= J then autre = c end end
local r2 = F.requerirServeur(RS.Shared.Combattants).personnage(autre).HumanoidRootPart
for _ = 1, 100 do if WS:Raycast(r2.Position, V(0, -3.6, 0), { FilterDescendantsInstances = { WS.Duels }, FilterType = "Include" }) then break end F.avancer(0.05, 1 / 60) end -- (on ne frappe le sol qu'en le touchant)
F.signalDe(RS.Remotes.MouvementAutre, "OnClientEvent"):tirer(autre, "frappe") F.avancer(0.1, 1 / 60)
local proche = (r2.Position - WS.CurrentCamera.CFrame.Position).Magnitude < 160
n = onde(r2.Position - V(0, 3, 0))
verifier(not proche or n >= 8, `l'adversaire frappe le sol : je le vois ({n} morceaux)`)
-- les autres moments : le crochet qui mord, le trampoline, la croix de soin
local function lueurs(r, g, b, p, rayon)
	local n = 0
	for _, x in WS:GetDescendants() do
		if x:IsA("BasePart") and x.Anchored and x.Transparency < 0.98 and x.Material.Name == "Neon" and math.abs(x.Color.R - r / 255) < 0.01 and math.abs(x.Color.G - g / 255) < 0.01 and math.abs(x.Color.B - b / 255) < 0.01 and (x.Position - p).Magnitude < rayon then n += 1 end
	end
	return n
end
F.avancer(1)
local ici = racine.Position
Etat.pointAccroche, Etat.normaleAccroche = ici + V(0, 0, 10), V(0, 0, -1) Etat.accroches += 1 F.avancer(0.06, 1 / 60)
n = lueurs(255, 214, 110, ici + V(0, 0, 10), 3)
verifier(if process.env.TACTILE then n == 0 else n >= 8, `le grappin mord : un cercle sur le mur ({n})`)
Etat.pointAccroche, Etat.normaleAccroche = ici + V(0, 14, 0), nil Etat.accroches += 1 F.avancer(0.06, 1 / 60)
Etat.dernierTrampoline = F.horloge F.avancer(0.06, 1 / 60)
n = lueurs(190, 240, 255, racine.Position, 9)
verifier(n >= 10, `le trampoline : un cercle monte avec moi ({n})`)
local croix, d = nil, 1e9
for _, m in F.service("CollectionService"):GetTagged("Soin") do local e = (m:GetPivot().Position - ici).Magnitude if e < d then croix, d = m, e end end
croix:SetAttribute("Disponible", false) F.avancer(0.1, 1 / 60)
n = lueurs(96, 255, 168, croix:GetPivot().Position, 6)
verifier(d > 120 or n >= 10, `une croix de soin est prise : un cercle vert ({n})`)
F.avancer(1) verifier(lueurs(96, 255, 168, croix:GetPivot().Position, 6) == 0 and lueurs(190, 240, 255, racine.Position, 12) == 0, "tout s'efface")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
