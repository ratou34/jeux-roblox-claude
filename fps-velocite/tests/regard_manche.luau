-- 👁️ Au début de chaque manche, on regarde droit devant, vers l'adversaire (la caméra de Roblox repart penchée, ou de travers)
--   [TACTILE=1 ECRAN=667x375] lune run tests/regard_manche.luau build/Hookshot.rbxlx [carte]
local process, roblox = require("@lune/process"), require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.cameraLibre, F.magasin, F.studio = true, {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local cam = WS.CurrentCamera
-- comme la vraie : à chaque nouveau corps, elle repart n'importe où, penchée de 15° vers le sol
-- (à la 2e manche, un ralenti tient encore la caméra une demi-seconde)
local corps, Type, rendre = 0, roblox.Enum.CameraType, nil
F.service("RunService").PreSimulation:Connect(function()
	if rendre and F.horloge > rendre then
		rendre = nil
		cam.CameraType = Type.Custom
		cam.CFrame = CF.new(cam.CFrame.Position) * CF.Angles(0, 2, 0) * CF.Angles(math.rad(-15), 0, 0)
	end
end)
J.CharacterAdded:Connect(function()
	corps += 1
	if corps == 2 then
		cam.CameraType = Type.Scriptable
		rendre = F.horloge + 0.5
	end
	cam.CFrame = CF.new(cam.CFrame.Position) * CF.Angles(0, 2, 0) * CF.Angles(math.rad(-15), 0, 0)
end)
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", process.args[2] or "Terrasse")
local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local function attendre(voulu, oui) for _ = 1, 3000 do local c = config() if c and (c:GetAttribute("Etat") == voulu) == oui then return true end F.avancer(0.1) end return false end
for n = 1, 2 do
	if not attendre("Depart", true) then verifier(false, "la manche " .. n .. " commence") break end
	attendre("Depart", false)
	local r, c = J.Character.HumanoidRootPart, config()
	local vers = c:GetAttribute("Centre") - r.Position
	vers = V.new(vers.X, 0, vers.Z).Unit
	local l = cam.CFrame.LookVector
	verifier(l:Dot(vers) > 0.9, string.format("manche %d : on regarde vers l'arène (%.2f)", n, l:Dot(vers)))
	verifier(math.abs(l.Y) < 0.05, string.format("manche %d : et droit devant (%.2f)", n, l.Y))
end
-- ensuite, la vue est à lui : rien ne la ramène
local avant = cam.CFrame.LookVector
F.souris2 = { 0.03, 0 } F.avancer(0.5) F.souris2 = { 0, 0 } F.avancer(0.5)
verifier(rendre == nil and corps >= 2 and cam.CFrame.LookVector:Dot(avant) < 0.98, "après, sa souris fait ce qu'elle veut")
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
