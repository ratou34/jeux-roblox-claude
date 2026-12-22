-- 🧪 Vérifie chaque carte : apparitions sûres, soins et trampolines bien posés, points pour les bots.
--   lune run tests/cartes.luau build/Velocite.rbxlx [dossier où écrire les cartes en JSON, ou -] [carte ou -] [decors]
--   « decors » : comme si VelociteDecors.glb était importé (les cartes en JSON contiennent alors les modèles 3D)
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./simulateur")
local place = Sim.place(process.args[1])
local contexte = Sim.serveur(place)
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local ws = place:GetService("Workspace")
local Arene = contexte.charger(place:GetService("ServerScriptService").Serveur.Arene)
local erreurs = 0
local avecDecors = process.args[4] == "decors"
if avecDecors then Sim.decors(place, contexte) end
for _, id in Arene.ordre do
	if process.args[3] and process.args[3] ~= "-" and process.args[3] ~= id then continue end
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
	-- gros blocs posés dans le vide : un jour de plus de 0,45 entre leur dessous et le sol (moins, ce sont des pieds)
	for _, d in solides do
		local bas = d.CFrame.Position - Vector3.new(0, d.Size.Y / 2, 0)
		if d.ClassName == "Part" and d.CFrame.UpVector.Y > 0.999 and d.Transparency < 0.5 and d.Size.Y >= 3 and math.min(d.Size.X, d.Size.Z) >= 3 then
			local jour, points = 0, 0
			for _, c in { { 0, 0 }, { 0.45, 0.45 }, { -0.45, 0.45 }, { 0.45, -0.45 }, { -0.45, -0.45 } } do
				local de = bas + d.CFrame.RightVector * (d.Size.X * c[1]) + d.CFrame.LookVector * (d.Size.Z * c[2]) - Vector3.new(0, 0.02, 0)
				local t = sol(de, 4)
				-- posé sur (ou enfoncé dans) un autre bloc : ce n'est pas un trou
				local pose = false
				for _, o in solides do
					if o ~= d then
						local l = o.CFrame:PointToObjectSpace(de - Vector3.new(0, 0.1, 0))
						if math.abs(l.X) <= o.Size.X / 2 and math.abs(l.Y) <= o.Size.Y / 2 and math.abs(l.Z) <= o.Size.Z / 2 then pose = true break end
					end
				end
				if t and not pose and t.Distance > 0.45 then jour = math.max(jour, t.Distance) points += 1 end
			end
			if points >= 3 then table.insert(soucis, `bloc {d.Size} à {string.format("%.1f", jour)} du sol ({d.CFrame.Position})`) end
		end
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
				table.insert(sortie, { n = p.Name, t = if p.ClassName == "MeshPart" then "M" elseif p.ClassName == "WedgePart" then "W" elseif p.ClassName == "Part" then p.Shape.Name else "B", s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c, r = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, a = p.Transparency, k = p.CanCollide })
			end
		end
		local lumieres = {}
		for _, d in arene:GetDescendants() do
			if d:IsA("Light") then
				local q = d.Parent
				local pos = if q:IsA("Attachment") then (q.Parent.CFrame * CFrame.new(q.Position)).Position else q.CFrame.Position
				table.insert(lumieres, { p = { pos.X, pos.Y, pos.Z }, c = { d.Color.R, d.Color.G, d.Color.B }, r = d.Range, f = d.Brightness })
			end
		end
		fs.writeFile(process.args[2] .. (if avecDecors then "/decor_" else "/carte_") .. id .. ".json", serde.encode("json", if avecDecors then { parts = sortie, lumieres = lumieres } else sortie))
	end
end
print(if erreurs == 0 then "OK" else `{erreurs} soucis`)
