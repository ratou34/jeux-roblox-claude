-- 🌌 Le ciel des arènes de duel : nuages du thème, aurores, projecteurs… et rien du tout sur téléphone ni sous la qualité Haute.
--   [TACTILE=1 ECRAN=667x375] lune run tests/ciel.luau build/Hookshot.rbxlx [arènes séparées par des virgules ou -] [pieces.json ou -] [fichier.json : la vue 3D]
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local F = require("./faux_roblox").creer(process.args[1])
if process.args[3] and process.args[3] ~= "-" then F.pieces = serde.decode("json", fs.readFile(process.args[3])) end
local photo, ecrire = require("./photo")(F, process.args[4] or "-")
local V3, CF = require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
-- (le faux Roblox n'a pas de terrain : sans lui, aucun nuage ne serait essayé)
do local w = F.service("Workspace") local faux = w:FindFirstChild("Terrain") if faux and faux.ClassName ~= "Terrain" then faux.Name = "FauxTerrain" end if not w:FindFirstChildOfClass("Terrain") then F.nouveau("Terrain", w) end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local tactile = process.env.TACTILE == "1"
local Reglages = F.requerirClient(F.client.Reglages)
if not tactile then Reglages.changer(Reglages.cleQualite, "Haute") end
local terrain = WS:FindFirstChildOfClass("Terrain")
local function nuages() local l = {} for _, c in terrain:GetChildren() do if c:IsA("Clouds") and c.Enabled then table.insert(l, c) end end return l end
local function faisceaux() local d, l = WS:FindFirstChild("Ciel"), {} for _, b in (if d then d:GetDescendants() else {}) do if b:IsA("Beam") then table.insert(l, b) end end return l end
local function etat() local l = {} for _, c in terrain:GetChildren() do if c:IsA("Clouds") then table.insert(l, `{c.Name} {c.Cover} {c.Density} {c.Color}`) end end return table.concat(l, "|") end
local avant = etat()
local ATTENDU = { Ruelle = { 13, 1 }, Terrasse = { 24, 1 }, Fournaise = { 36, 1 }, Sas = { 55, 0 }, Sanctuaire = { 24, 1 }, Crevasse = { 0, 1 }, Fonderie = { 36, 1 }, Arche = { 0, 1 } }
local PASSANTS = { Ruelle = true, Terrasse = true, Fournaise = false, Sas = true, Sanctuaire = true, Crevasse = true, Fonderie = false, Arche = true }
local arenes = if process.args[2] and process.args[2] ~= "-" then process.args[2]:split(",") else { "Ruelle", "Terrasse", "Fournaise", "Sas", "Sanctuaire", "Crevasse" }
for i, arene in arenes do
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(7)
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "?")
	if not c then verifier(false, arene .. " : pas de duel") continue end
	local n, nu = #faisceaux(), #nuages()
	if tactile then verifier(n == 0 and nu == 0, `{arene}, téléphone : rien dans le ciel`) else
		verifier(n == ATTENDU[arene][1] and nu == ATTENDU[arene][2], `{arene} : {n} faisceaux, {nu} nuages`)
		-- jamais de quoi cacher un adversaire : ce qui passe entre les murs est presque transparent
		local demi, pire = 60, 0
		local centre = c:GetAttribute("Centre")
		for _, b in faisceaux() do
			local p = b.Attachment0.WorldPosition - centre
			if math.abs(p.X) < demi and math.abs(p.Z) < demi and p.Y < 60 then for _, k in b.Transparency.Keypoints do pire = math.max(pire, 1 - k.Value) end end
		end
		verifier(pire <= 0.1, string.format("%s : dans l'arène, %.0f %% d'opacité au plus", arene, pire * 100))
		local a = {} for _, b in faisceaux() do table.insert(a, tostring(b.Transparency.Keypoints[2].Value) .. tostring(b.Attachment1.Position)) end F.avancer(1)
		local bouge = 0 for k, b in faisceaux() do if a[k] ~= tostring(b.Transparency.Keypoints[2].Value) .. tostring(b.Attachment1.Position) then bouge += 1 end end
		if n > 0 then verifier(bouge >= n - 1, `{arene} : ça bouge ({bouge} sur {n})`) end
		-- ce qui passe : haut, en mouvement, l'avant devant
		local function passants() local d, l = WS:FindFirstChild("Passants"), {} for _, x in (if d then d:GetChildren() else {}) do if x.Name == "Passant" then table.insert(l, x) end end return l end
		local l = passants()
		verifier((#l > 0) == (PASSANTS[arene] and (F.pieces ~= nil or arene ~= "Ruelle")), `{arene} : {#l} morceaux d'engins ou d'oiseaux`)
		if #l > 0 then
			local bas, de = math.huge, {}
			for k, x in l do bas = math.min(bas, x.Position.Y - x.Size.Magnitude / 2 - centre.Y) de[k] = x.Position end
			F.avancer(0.2)
			local lent, sens = 0, 1
			for k, x in l do
				local v = (x.Position - de[k]) * V3.new(1, 0, 1)
				if v.Magnitude < 0.8 then lent += 1 end
				if k == 1 then sens = v.Unit:Dot(x.CFrame.LookVector) end
			end
			verifier(bas > 60 and lent == 0, string.format("%s : le plus bas est à %.0f studs, tout avance", arene, bas))
			if arene ~= "Terrasse" then verifier(sens > 0.95, string.format("%s : l'avant devant (%.2f)", arene, sens)) end -- (le ballon du dirigeable est fait de cylindres couchés)
		end
		if arene == "Ruelle" then
			local vue = false for _ = 1, 170 do F.avancer(0.1) for _, b in faisceaux() do if b.Width0 < 1 and b.Enabled then vue = true end end end
			verifier(vue, "une étoile filante passe")
		end
	end
	if process.args[4] then
		local cam, ou = WS.CurrentCamera, J.Character.Head.Position
		cam.CFrame = CF.new(ou) * (cam.CFrame - cam.CFrame.Position) * CF.Angles(math.rad(24), 0, 0) photo(arene)
	end
	if i == 1 and not tactile then
		Reglages.changer(Reglages.cleQualite, "Moyenne") F.avancer(1.5) verifier(#faisceaux() == 0 and #nuages() == 0, "en Moyenne : plus rien")
		Reglages.changer(Reglages.cleQualite, "Haute") F.avancer(1.5) verifier(#faisceaux() == ATTENDU[arene][1], "de retour en Haute : le ciel revient")
	end
	F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
	verifier(#faisceaux() == 0 and etat() == avant, `{arene}, duel fini : le ciel de la grande carte est rendu comme avant`)
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
