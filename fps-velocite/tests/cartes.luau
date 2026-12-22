-- 🧪 Vérifie chaque carte : apparitions sûres, soins et trampolines bien posés, points pour les bots.
--   lune run tests/cartes.luau build/Velocite.rbxlx [dossier où écrire les cartes en JSON]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./simulateur")
local place = Sim.place(process.args[1])
local contexte = Sim.serveur(place)
local Vector3 = roblox.Vector3
local ws = place:GetService("Workspace")
local Arene = contexte.charger(place:GetService("ServerScriptService").Serveur.Arene)
local erreurs = 0
for _, id in Arene.ordre do
	if process.args[3] and process.args[3] ~= id then continue end
	local infos = Arene.charger(id)
	local arene = ws:FindFirstChild("Arene")
	local parts, solides = {}, {}
	for _, d in arene:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			if d.CanCollide then table.insert(solides, d) end
		end
	end
	local monde = Sim.monde(solides)
	local function sol(p, long) return monde:rayon(p, Vector3.new(0, -long, 0)) end
	local soucis = {}
	for i, cf in infos.apparitions do
		local p = cf.Position
		local t = sol(p + Vector3.new(0, 1, 0), 9)
		if not t then table.insert(soucis, `apparition {i} sans sol ({p})`)
		elseif p.Y - t.Position.Y > 5 or p.Y - t.Position.Y < 2.4 then table.insert(soucis, `apparition {i} à {p.Y - t.Position.Y} du sol ({p})`) end
		if monde:rayon(p, Vector3.new(0, 4, 0)) then table.insert(soucis, `apparition {i} sous un plafond ({p})`) end
		for k = 0, 7 do
			local a = k / 8 * 2 * math.pi
			if monde:rayon(p, Vector3.new(math.cos(a), 0, math.sin(a)) * 2) then table.insert(soucis, `apparition {i} dans un mur ({p})`) break end
		end
		if p.Y < Arene.vide + 4 then table.insert(soucis, `apparition {i} trop basse`) end
	end
	for _, s in infos.soins do
		local p = s:GetPivot().Position
		if not sol(p + Vector3.new(0, 0.5, 0), 8) then table.insert(soucis, `soin sans sol ({p})`) end
	end
	local nbT, nbG = 0, 0
	for _, t in contexte.tags("Trampoline") do
		if t:IsDescendantOf(arene) then
			nbT += 1
			local p = t:GetPivot().Position
			if monde:rayon(p + Vector3.new(0, 3, 0), Vector3.new(0, 14, 0)) then table.insert(soucis, `trampoline sous un plafond ({p})`) end
		end
	end
	for _, g in contexte.tags("PointGrappin") do
		if g:IsDescendantOf(arene) then nbG += 1 end
	end
	local lum, part = 0, 0
	for _, d in arene:GetDescendants() do
		if d:IsA("Light") then lum += 1 elseif d.ClassName == "ParticleEmitter" then part += 1 end
	end
	print(`{id}: {#parts} pièces ({#solides} solides), {lum} lumières, {part} particules, {#infos.apparitions} apparitions, {#infos.soins} soins, {nbT} trampolines, {nbG} grappins`)
	for _, s in soucis do print("   ⚠️ " .. s) end
	erreurs += #soucis
	if process.args[2] and process.args[2] ~= "-" then
		local sortie = {}
		for _, p in parts do
			if p.Transparency < 0.98 then
				local c = { p.CFrame:GetComponents() }
				table.insert(sortie, { t = if p.ClassName == "WedgePart" then "W" elseif p.ClassName == "Part" then string.sub(tostring(p.Shape), 1, 20) else "B", s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c, r = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, a = p.Transparency })
			end
		end
		fs.writeFile(process.args[2] .. "/carte_" .. id .. ".json", serde.encode("json", sortie))
	end
end
print(if erreurs == 0 then "OK" else `{erreurs} soucis`)
