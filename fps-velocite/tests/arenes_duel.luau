-- ⚔️ Vérifie chaque arène de duel : symétrie, départs sûrs et cachés l'un de l'autre, soins, trampolines
-- dégagés, et de la place pour les bots.
--   lune run tests/arenes_duel.luau build/Hookshot.rbxlx [dossier où écrire les arènes en JSON, ou -] [arène ou -] [decors]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Sim = require("./simulateur")
local place = Sim.place(process.args[1])
local ctx = Sim.serveur(place)
local V = roblox.Vector3.new
local ws = place:GetService("Workspace")
local serveur = place:GetService("ServerScriptService").Serveur
local Chantier = ctx.charger(serveur.ChantierDuel)
local Arenes = ctx.charger(place:GetService("ReplicatedStorage").Shared.ArenesDuel)
local avecDecors = process.args[4] == "decors"
if avecDecors then Sim.decors(place, ctx) end
local erreurs = 0
for n, id in Arenes.ORDRE do
	if process.args[3] and process.args[3] ~= "-" and process.args[3] ~= id then continue end
	local a = Chantier.construire(id, n, ws)
	local parts, solides = {}, {}
	for _, d in a.dossier:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			if d.CanCollide then table.insert(solides, d) end
		end
	end
	local monde = Sim.monde(solides)
	local c = a.centre
	local soucis = {}
	local function sol(p, long) return monde:rayon(p, V(0, -long, 0)) end
	-- départs : du sol dessous, rien au-dessus, rien autour, et personne ne se voit
	for cote = 1, 2 do
		for i, cf in a.departs[cote] do
			local p = cf.Position
			local t = sol(p + V(0, 1, 0), 9)
			if not t or p.Y - t.Position.Y > 5 or p.Y - t.Position.Y < 2.4 then table.insert(soucis, `départ {cote}.{i} mal posé ({p})`) end
			if monde:rayon(p, V(0, 6, 0)) then table.insert(soucis, `départ {cote}.{i} sous un plafond`) end
			for k = 0, 7 do
				local an = k / 8 * 2 * math.pi
				if monde:rayon(p, V(math.cos(an), 0, math.sin(an)) * 2.4) then table.insert(soucis, `départ {cote}.{i} dans un mur`) break end
			end
			if math.abs(p.X - c.X) > a.demi.X - 3 or math.abs(p.Z - c.Z) > a.demi.Y - 3 then table.insert(soucis, `départ {cote}.{i} trop près du bord`) end
		end
	end
	for i, x in a.departs[1] do for j, y in a.departs[2] do
		if not monde:rayon(x.Position + V(0, 1.5, 0), y.Position - x.Position) then table.insert(soucis, `les départs 1.{i} et 2.{j} se voient`) end
	end end
	-- symétrie : chaque pièce solide a sa jumelle, tournée d'un demi-tour
	local function cle(x, y, z, s) return string.format("%d %d %d %d", math.floor(x * 2 + 0.5), math.floor(y * 2 + 0.5), math.floor(z * 2 + 0.5), math.floor((s.X + s.Y + s.Z) * 2 + 0.5)) end
	local vues = {}
	for _, d in solides do
		local p = d.CFrame.Position - c
		vues[cle(p.X, p.Y, p.Z, d.Size)] = true
	end
	local seules = 0
	for _, d in solides do
		local p = d.CFrame.Position - c
		local trouve = false
		for dx = -0.5, 0.5, 0.5 do for dy = -0.5, 0.5, 0.5 do for dz = -0.5, 0.5, 0.5 do trouve = trouve or vues[cle(-p.X + dx, p.Y + dy, -p.Z + dz, d.Size)] or false end end end
		if not trouve then seules += 1 if seules < 4 then table.insert(soucis, `pas symétrique : {d.Name} {d.Size} en {p}`) end end
	end
	for _, s in a.soins do
		local p = s:GetPivot().Position
		if not sol(p + V(0, 0.5, 0), 8) then table.insert(soucis, `soin sans sol ({p - c})`) end
		if monde:rayon(p, V(0, 4, 0)) then table.insert(soucis, `soin sous un plafond ({p - c})`) end
	end
	-- trampolines : on simule le vol, il doit finir plus haut qu'il n'a commencé
	local nbT, nbG = 0, 0
	for _, t in ctx.tags("Trampoline") do
		if t:IsDescendantOf(a.dossier) then
			nbT += 1
			local cf = t:GetPivot()
			local p, v = cf.Position + V(0, 3, 0), V(0, t:GetAttribute("Saut"), 0) + cf.LookVector * t:GetAttribute("Poussee")
			local arrivee
			for _ = 1, 400 do
				local pas = v * (1 / 120)
				local touche = monde:rayon(p, pas + (if v.Y < 0 then V(0, -3, 0) else V(0, 1, 0)))
				if touche then
					if touche.Normal.Y > 0.7 then arrivee = touche.Position break
					elseif touche.Normal.Y < -0.5 then table.insert(soucis, `trampoline sous un plafond ({cf.Position - c})`) break end
					v = V(0, v.Y, 0) pas = v * (1 / 120)
				end
				p += pas v -= V(0, 196.2 / 120, 0)
			end
			if not arrivee or arrivee.Y < cf.Position.Y + 5 then table.insert(soucis, `le trampoline en {cf.Position - c} ne monte nulle part ({if arrivee then arrivee - c else "?"})`) end
		end
	end
	for _, g in ctx.tags("PointGrappin") do
		if g:IsDescendantOf(a.dossier) then
			nbG += 1
			local p = g:GetPivot().Position
			if monde:rayon(p + V(0, -3, 0), V(0, -4, 0)) then table.insert(soucis, `grappin collé au décor ({p - c})`) end
		end
	end
	local lum = 0
	for _, d in a.dossier:GetDescendants() do if d:IsA("Light") then lum += 1 end end
	print(`{id}: {#parts} pièces ({#solides} solides), {lum} lumières, {nbT} trampolines, {nbG} grappins`)
	for _, s in soucis do print("   ⚠️ " .. s) end
	erreurs += #soucis
	if process.args[2] and process.args[2] ~= "-" then
		local sortie = {}
		for _, p in parts do
			if p.Transparency < 0.98 then
				local k = { (p.CFrame - c):GetComponents() }
				table.insert(sortie, { n = p.Name, t = if p.ClassName == "MeshPart" then "M" elseif p.ClassName == "WedgePart" then "W" elseif p.ClassName == "Part" then p.Shape.Name else "B", s = { p.Size.X, p.Size.Y, p.Size.Z }, c = k, r = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, a = p.Transparency, k = p.CanCollide })
			end
		end
		local lumieres = {}
		for _, d in a.dossier:GetDescendants() do
			if d:IsA("Light") then
				local q = d.Parent
				local pos = (if q:IsA("Attachment") then (q.Parent.CFrame * roblox.CFrame.new(q.Position)).Position else q.CFrame.Position) - c
				table.insert(lumieres, { p = { pos.X, pos.Y, pos.Z }, c = { d.Color.R, d.Color.G, d.Color.B }, r = d.Range, f = d.Brightness })
			end
		end
		fs.writeFile(process.args[2] .. (if avecDecors then "/decor_" else "/carte_") .. id .. ".json", serde.encode("json", if avecDecors then { parts = sortie, lumieres = lumieres } else sortie))
	end
end
print(if erreurs == 0 then "OK" else `{erreurs} soucis`)
if erreurs > 0 then process.exit(1) end
