-- 🎁 Joue toutes les éliminations, traînées et cordes de la boutique : erreurs, pièces perdues, objets jamais rangés.
--   lune run tests/cosmetiques.luau build/Velocite.rbxlx [fichier.json : images clés pour tests/rendu_scene.py]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
local client = F.service("StarterPlayer").StarterPlayerScripts:FindFirstChild("EffetsSkins", true).Parent
local Economie = F.requerirClient(RS.Shared.Economie)
local Elim, Visuels, Skins = F.requerirClient(client.Eliminations), F.requerirClient(client.EffetsVisuels), F.requerirClient(client.EffetsSkins)
local soucis = 0
-- (la fonction lookAt de Lune se trompe de sens : on fait le calcul ici)
local function viser(a, b)
	local z = (a - b).Unit
	local x = V(0, 1, 0):Cross(z).Unit
	local y = z:Cross(x)
	return CF.new(a.X, a.Y, a.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end
local function souci(t) soucis += 1 print("❌ " .. t) end
local O = V(0, 303, 0)
local creer = F.Instance or Instance
local function avancer(d) F.avancer(d, d) Skins.majAnims() end
local cam = WS.CurrentCamera
local sol
local function decor()
	sol = F.nouveau("Part") sol.Name = "Sol" sol.Size = V(40, 1, 40) sol.CFrame = CF.new(0, 299.5, 0) sol.Color = C3.fromRGB(60, 64, 74) sol.Material = roblox.Enum.Material.SmoothPlastic sol.Parent = WS
end
decor()
local function mannequin(cf)
	local m = F.nouveau("Model") m.Name = "Mannequin"
	for _, d in { { "HumanoidRootPart", V(2, 2, 1), V(0, 0, 0), 1 }, { "Head", V(1.1, 1.1, 1.1), V(0, 1.6, 0), 0 }, { "UpperTorso", V(1.9, 1.5, 1), V(0, 0.3, 0), 0 }, { "LowerTorso", V(1.7, 0.6, 0.95), V(0, -0.75, 0), 0 },
		{ "LeftArm", V(0.8, 2, 0.8), V(-1.4, 0, 0), 0 }, { "RightArm", V(0.8, 2, 0.8), V(1.4, 0, 0), 0 }, { "LeftLeg", V(0.85, 2, 0.85), V(-0.5, -2, 0), 0 }, { "RightLeg", V(0.85, 2, 0.85), V(0.5, -2, 0), 0 } } do
		local p = F.nouveau("Part") p.Name = d[1] p.Size = d[2] p.CFrame = cf * CF.new(d[3].X, d[3].Y, d[3].Z) p.Transparency = d[4] p.Anchored = true p.Material = roblox.Enum.Material.SmoothPlastic
		p.Color = if d[1]:find("Torso") then C3.fromRGB(70, 90, 160) elseif d[1] == "Head" then C3.fromRGB(230, 190, 150) else C3.fromRGB(200, 205, 215) p.Parent = m
	end
	m.Parent = WS
	return m
end
local function compter(ou, loin)
	local n, d = 0, WS:FindFirstChild("EffetsLocaux")
	for _, p in (if d then d:GetDescendants() else {}) do
		if p:IsA("BasePart") and p.Position.Y < 5000 and p.Transparency < 1 then
			n += 1
			local e = (p.Position - O).Magnitude
			if e ~= e or e > loin then souci(`{ou} : pièce à {e} studs`) return n end
			if p.Size.X ~= p.Size.X or p.Size.Magnitude > 60 then souci(`{ou} : taille {p.Size}`) return n end
		end
	end
	return n
end
local seul = process.args[3]
for _, o in Economie.objets() do
	if o.type == "skin" or (seul and not seul:find(o.cle, 1, true)) then continue end
	local nom, maxi = `{o.type}:{o.cle}`, 0
	local ok, e = pcall(function()
		if o.type == "elim" then
			cam.CFrame = viser(V(4, 308, 15), V(0, 304.5, 0))
			local m = mannequin(CF.new(O.X, O.Y, O.Z))
			Elim.jouer(o.cle, nil, m, O)
			for k = 1, 60 do
				avancer(0.05) maxi = math.max(maxi, compter(nom, 90))
				if k % 7 == 5 and k < 48 then photo(`{o.cle}_{k // 7}`) end
			end
			m:Destroy() avancer(2)
		elseif o.type == "trainee" then
			cam.CFrame = viser(V(7, 306, 9), V(0, 303, 2))
			local m = mannequin(CF.new(O.X, O.Y, O.Z))
			local t = Visuels.trainee(o.cle, m.HumanoidRootPart)
			if not t then error("rien") end
			for k = 1, 50 do
				for _, p in m:GetChildren() do p.CFrame = CF.new(0, 0, -0.9) * p.CFrame end
				t:regler(if k < 45 then 1 else 0) avancer(1 / 30) maxi = math.max(maxi, compter(nom, 70))
				if k == 40 then local z = m.HumanoidRootPart.Position.Z cam.CFrame = viser(V(4, 306, z + 7), V(0, 303, z + 1)) photo(`{o.cle}_t`) end
			end
			t:detruire() m:Destroy()
		else
			local a, b = F.nouveau("Part"), F.nouveau("Part")
			for i, p in { a, b } do p.Size = V(0.4, 0.4, 0.4) p.Anchored = true p.CFrame = CF.new((i - 1.5) * 9, 303 + i, 0) p.Parent = WS end
			local x, y = F.nouveau("Attachment"), F.nouveau("Attachment") x.Parent = a y.Parent = b
			local c = Visuels.corde(o.cle, x, y) c.mou = 0.4
			for _ = 1, 12 do avancer(1 / 30) maxi = math.max(maxi, compter(nom, 30)) end
			cam.CFrame = viser(V(0, 305.5, 6), V(0, 304.4, 0)) photo(`{o.cle}_c`)
			c:detruire() a:Destroy() b:Destroy()
		end
	end)
	if not ok then souci(`{nom} : {e}`) end
	local reste = compter(nom .. " à la fin", 200)
	if reste > 0 then souci(`{nom} : {reste} pièces jamais rangées`) end
	if maxi > 260 then souci(`{nom} : {maxi} pièces à la fois, c'est trop`) end
	print(`{nom} ({o.rarete}) : {maxi} pièces au plus fort`)
end
for i, e in F.erreurs do if type(i) == "number" then souci(tostring(e)) end end
ecrire()
print(if soucis == 0 then "✅ tous les cosmétiques marchent" else `💥 {soucis} soucis`)
process.exit(if soucis == 0 then 0 else 1)
