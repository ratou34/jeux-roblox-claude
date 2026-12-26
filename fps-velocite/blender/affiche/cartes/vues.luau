-- suite.rbxlx sortie.json pieces.json Carte duel|grande demi hmax
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
F.pieces = require("@lune/serde").decode("json", require("@lune/fs").readFile(process.args[3]))
local r = require("@lune/roblox") local V, CF = r.Vector3.new, r.CFrame
local photo, ecrire = require("./photo")(F, process.args[2])
F.magasin, F.studio, F.cameraLibre = {}, false, true
local RS = F.service("ReplicatedStorage")
local id, duel, D, H = process.args[4], process.args[5] == "duel", tonumber(process.args[6]), tonumber(process.args[7])
if not duel then F.requerirServeur(RS.Shared.Config).CARTE_DEPART = id end
F.demarrerServeur() F.connecter() F.avancer(3)
local R = F.requerirClient(F.client.Reglages) R.changer(R.cleQualite, "Haute")
local J, WS = F.joueur, F.service("Workspace")
local c = V(0, 0, 0)
if duel then
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", id) F.avancer(9.5)
	c = RS.Duels:FindFirstChild(J:GetAttribute("Duel")):GetAttribute("Centre")
else F.cliquer("GRANDE ARÈNE") F.avancer(14) end
-- personne sur la photo
for _, m in WS:GetDescendants() do if m:IsA("Humanoid") then local p = m.Parent for _, x in p:GetDescendants() do if x:IsA("BasePart") then x.CFrame = CF.new(0, -5000, 0) end if x:IsA("Highlight") then x.Enabled = false end end end end
for _, m in WS.CurrentCamera:GetDescendants() do if m:IsA("BasePart") then m.Transparency = 1 end end
local cam = WS.CurrentCamera
math.randomseed(7) local al = math.random
local liste = {}
local FOV, RATIO = 62, if duel then 1.56 else 1
local th = math.tan(math.rad(FOV / 2))
for _ = 1, if duel then 1400 else 900 do
	local a = al() * math.pi * 2
	local d = D * (0.35 + al() * 0.65)
	local p = c + V(math.cos(a) * d, 4 + al() * (H - 4), math.sin(a) * d)
	local but = c + V((al() - 0.5) * D * 0.5, al() * H * 0.35, (al() - 0.5) * D * 0.5)
	local dir = (but - p).Unit
	if dir.Y > -0.75 then
		local cf = CF.new(p) * CF.Angles(0, math.atan2(-dir.X, -dir.Z), 0) * CF.Angles(math.asin(dir.Y), 0, 0)
		local score, vus, bandes = 0, {}, 0
		for i = -4, 4 do for j = -3, 3 do
			local u = (cf.RightVector * (i / 4.4 * th * RATIO) + cf.UpVector * (j / 3.4 * th) + cf.LookVector).Unit
			local s = WS:Raycast(p, u * 400)
			if not s then score += if j >= 2 then 0.5 else -0.5 else
				local m = (s.Position - p).Magnitude
				if m < D * 0.16 then score -= 4 elseif m < D * 0.3 then score -= 0.3 elseif m < D * 1.9 then score += 1 else score += 0.4 end
				if not vus[s.Instance] then vus[s.Instance] = true score += 0.9 end
			end
		end end
		score -= math.abs(dir.Y + 0.28) * 14
		table.insert(liste, { cf = cf, s = score, p = p, d = dir })
	end
end
table.sort(liste, function(x, y) return x.s > y.s end)
for _, o in J.PlayerGui:GetChildren() do if o:IsA("ScreenGui") then o.Enabled = false end end
local pris = {}
for _, l in liste do
	local ok = true
	for _, q in pris do if (q.p - l.p).Magnitude < D * 0.45 and q.d:Dot(l.d) > 0.7 then ok = false end end
	if ok then table.insert(pris, l) cam.CFrame = l.cf cam.FieldOfView = FOV F.avancer(0.1) cam.CFrame = l.cf cam.FieldOfView = FOV photo("p" .. #pris) print(id, #pris, l.s, l.p - c, l.d) end
	if #pris >= 4 then break end
end
ecrire()
