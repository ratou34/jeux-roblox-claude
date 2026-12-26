-- 🤖 L'armure des bots : quatre modèles, bien accrochés, sans changer la zone à toucher.
--   lune run tests/armures.luau build/Hookshot.rbxlx [fichier.json : la vue 3D pour tests/rendu_scene.py]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local F = require("./faux_roblox").creer(process.args[1])
local photo, ecrire = require("./photo")(F, process.args[2])
local WS, serveur = F.service("Workspace"), F.service("ServerScriptService").Serveur
local Armures = F.requerirServeur(serveur.Armures)
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
-- un corps R15 en blocs, aux mesures standard (le faux Roblox n'a pas d'avatars)
local function corps(cf, ech)
	local m = F.nouveau("Model")
	local function part(nom, t, p) local x = F.nouveau("Part") x.Name = nom x.Size = t * ech x.CFrame = cf * CF.new(p * ech) x.Anchored = true x.Color = if nom:find("Torso") or nom:find("Leg") then C3.fromRGB(44, 48, 60) else C3.fromRGB(70, 76, 92) x.Material = roblox.Enum.Material.SmoothPlastic x.Parent = m return x end
	part("Head", V(1.2, 1.2, 1.2), V(0, 1.4, 0)) part("UpperTorso", V(2, 1.6, 1), V(0, 0, 0)) part("LowerTorso", V(2, 0.4, 1), V(0, -1, 0))
	for c, s in { Right = 1, Left = -1 } do
		part(c .. "UpperArm", V(1, 1.17, 1), V(1.5 * s, 0.2, 0)) part(c .. "LowerArm", V(1, 1.05, 1), V(1.5 * s, -0.7, 0)) part(c .. "Hand", V(1, 0.3, 1), V(1.5 * s, -1.35, 0))
		part(c .. "UpperLeg", V(1, 1.22, 1), V(0.5 * s, -1.6, 0)) part(c .. "LowerLeg", V(1, 1.19, 1), V(0.5 * s, -2.6, 0)) part(c .. "Foot", V(1, 0.3, 1), V(0.5 * s, -3.3, 0))
	end
	m.Parent = WS
	return m
end
local couleurs = { C3.fromRGB(255, 70, 60), C3.fromRGB(60, 220, 160), C3.fromRGB(80, 160, 255), C3.fromRGB(255, 180, 40) }
for i, modele in Armures.MODELES do
	for dos = 0, 1 do
		local m = corps(CF.new((i - 2.5) * 5.4, 300 + dos * -8.4, 0) * CF.Angles(0, math.rad(if dos == 1 then 205 else 22), 0), V(1, 1, 1))
		local avant = #m:GetChildren()
		Armures.poser(m, couleurs[i], modele, "Test")
		local n, mal, loin, bas = 0, 0, 0, 0
		for _, p in m:GetChildren() do
			if p.Name == "Armure" then
				n += 1
				local w = p:FindFirstChildOfClass("WeldConstraint")
				if p.CanCollide or p.CanQuery or p.CanTouch or not p.Massless or not w or not w.Part0 then mal += 1 end
				if w and (p.Position - w.Part0.Position).Magnitude > 1.8 then loin += 1 end
			end
		end
		if dos == 0 then verifier(n >= 26 and n <= 36 and mal == 0 and loin == 0, `{modele} : {n} pièces, accrochées, ignorées par les balles`) end
	end
end
-- un corps plus petit : l'armure suit
do
	local m = corps(CF.new(60, 300, 0), V(0.7, 0.8, 0.7)) Armures.poser(m, couleurs[1], "fonceur", "x")
	local larg = 0 for _, p in m:GetChildren() do if p.Name == "Armure" then larg = math.max(larg, math.abs(p.Position.X - 60) + p.Size.X / 2) end end
	verifier(larg < 1.7, string.format("corps plus petit : l'armure rétrécit (%.2f de large)", larg))
	-- sans façon de jouer, le modèle vient du nom : toujours le même
	local a, b = corps(CF.new(80, 300, 0), V(1, 1, 1)), corps(CF.new(90, 300, 0), V(1, 1, 1)) Armures.poser(a, couleurs[1], nil, "Nova") Armures.poser(b, couleurs[1], nil, "Nova")
	verifier(#a:GetChildren() == #b:GetChildren(), "un même nom garde son armure")
end
WS.CurrentCamera.CFrame = CF.new(0, 295.6, -24) * CF.Angles(0, math.pi, 0) WS.CurrentCamera.FieldOfView = 42
photo("armures") ecrire()
-- en vrai : un duel, le corps de secours, une élimination qui cache tout
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Sas")
local buste, propre = nil, true
for _ = 1, 160 do
	F.avancer(0.1)
	for _, v in J.PlayerGui:GetDescendants() do if not buste and v.ClassName == "ViewportFrame" and v:FindFirstChild("Head", true) and v:FindFirstChild("Armure", true) then buste = v end end
	if buste then break end
end
if buste then for _, d in buste:GetDescendants() do if d.ClassName == "WeldConstraint" or d.ClassName == "Motor6D" or d:IsA("BasePart") and not d.Anchored then propre = false end end end
verifier(buste ~= nil and propre and buste:FindFirstChild("Armure", true) ~= nil, "la présentation du duel montre son buste en 3D")
F.avancer(12)
local Combattants, Combat = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Combat)
local bot for _, b in Combattants.bots() do if b:GetAttribute("Duel") == J:GetAttribute("Duel") then bot = b end end
local perso = bot and Combattants.personnage(bot)
local n = 0 for _, p in (if perso then perso:GetChildren() else {}) do if p.Name == "Armure" then n += 1 end end
verifier(n >= 12, `en duel, avec le corps de secours : {n} pièces`)
-- dans la Fournaise, tout est orange : jamais un bot orange ou rouge
do
	local pres, vues = 0, {}
	local accent = F.requerirServeur(RS.Shared.ArenesDuel).liste.Fournaise.accent
	for _ = 1, 6 do
		F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9) F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Fournaise") F.avancer(5)
		for _, b in Combattants.bots() do
			if b:GetAttribute("Duel") and b:GetAttribute("Duel") == J:GetAttribute("Duel") then
				local h, g = b:GetAttribute("Couleur"):ToHSV(), accent:ToHSV() local e = math.abs(h - g)
				if math.min(e, 1 - e) < 0.16 then pres += 1 end table.insert(vues, string.format("%.2f", h))
			end
		end
	end
	verifier(#vues >= 5 and pres == 0, `Fournaise : {#vues} bots, aucun de la couleur du décor ({table.concat(vues, " ")})`)
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
