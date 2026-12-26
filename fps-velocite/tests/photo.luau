-- 📷 Enregistre l'interface et la scène 3D du faux Roblox, pour les dessiner ensuite
-- (interface : tests/ecrans.js ; scène : tests/rendu_scene.py). Partagé par tous les tests.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

return function(F, fichier)
local D = F.donnees
local ecrans = {}
-- enregistre l'interface visible, pour la dessiner avec tests/ecrans.js
local PROPS = { "Size", "Position", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "Visible", "ZIndex", "LayoutOrder", "ClipsDescendants", "Rotation", "Text", "TextColor3", "TextSize", "TextTransparency", "Font", "FontFace", "TextXAlignment", "TextYAlignment", "TextWrapped", "TextTruncate", "RichText", "CornerRadius", "Color", "Thickness", "Transparency", "FillDirection", "Padding", "HorizontalAlignment", "VerticalAlignment", "AutomaticSize", "CellSize", "CellPadding", "PaddingTop", "PaddingLeft", "PaddingRight", "PaddingBottom", "Scale", "Enabled", "DisplayOrder", "CanvasSize", "Image", "ImageRectOffset", "ImageRectSize" }
local function valeur(v)
	local t = typeof(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif t == "UDim" then return { v.Scale, v.Offset }
	elseif t == "Vector2" then return { v.X, v.Y }
	elseif t == "Color3" then return { v.R, v.G, v.B }
	elseif t == "EnumItem" then return v.Name
	elseif t == "Font" then return { string.match(v.Family, "([%w]+)%.json$") or v.Family, v.Weight.Name, v.Style.Name }
	elseif t == "ColorSequence" then local r = {} for _, k in v.Keypoints do table.insert(r, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end return r
	elseif t == "NumberSequence" then local r = {} for _, k in v.Keypoints do table.insert(r, { k.Time, k.Value }) end return r end
	return v
end
local scenes, vignettes = {}, {}
local pieces, vueDe
local function decrire(o)
	local r = { c = D[o].classe, n = D[o].nom, e = {} }
	for _, p in PROPS do
		local ok, v = pcall(function() return o[p] end)
		if ok and v ~= nil and typeof(v) ~= "table" then r[p] = valeur(v) end
	end
	if r.c == "ViewportFrame" then
		for _, m in o:GetDescendants() do if D[m].classe == "Model" and not r.modele then r.modele = D[m].nom r.skin = m:GetAttribute("Skin") end end
		if not r.modele and o.CurrentCamera and o:FindFirstChild("Head", true) then r.modele, r.skin = "Buste", tostring(#o:GetDescendants()) end
		if r.modele and o.CurrentCamera then
			r.image = r.modele .. "_" .. tostring(r.skin)
			vignettes[r.image] = vignettes[r.image] or { cam = vueDe(o.CurrentCamera), parts = pieces(o, function() return true end) }
		end
		return r
	end
	if r.Visible == false or (r.c == "ScreenGui" or r.c == "BillboardGui") and r.Enabled == false then return nil end
	for _, e in D[o].enfants do local x = decrire(e) if x then table.insert(r.e, x) end end
	return r
end
-- la scène 3D devant la caméra, et ce que contient chaque vignette (pour tests/rendu_scene.py)
function pieces(racine, garder)
	local l = {}
	for _, p in racine:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.97 and p.LocalTransparencyModifier < 0.97 and garder(p) then
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			table.insert(l, { t = if p.ClassName == "WedgePart" then "W" elseif p.ClassName == "Part" then p.Shape.Name else "B", s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, r = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, a = p.Transparency, mesh = p:GetAttribute("Mesh"), asset = p:GetAttribute("Asset"), sa = sa and sa.Name })
		elseif p:IsA("PointLight") and p.Enabled and D[p].parent then
			local h = D[p].parent
			local pos = if h:IsA("Attachment") then h.WorldPosition elseif h:IsA("BasePart") then h.Position else nil
			if pos and garder({ Position = pos, Size = roblox.Vector3.new(1, 1, 1) }) then table.insert(l, { t = "L", s = { p.Range, p.Brightness, 0 }, c = { pos.X, pos.Y, pos.Z }, r = { p.Color.R, p.Color.G, p.Color.B } }) end
		end
	end
	for _, b in racine:GetDescendants() do -- les ombres au sol (Beam couché) : quatre coins, d'opaque à transparent
		if b:IsA("Beam") and not b.FaceCamera and b.Attachment0 and garder({ Position = b.Attachment0.WorldPosition, Size = roblox.Vector3.new(1, 1, 1) }) then
			local a, z = b.Attachment0.WorldCFrame, b.Attachment1.WorldCFrame
			local q = {}
			for _, p in { a * roblox.CFrame.new(0, b.Width0 / 2, 0), a * roblox.CFrame.new(0, -b.Width0 / 2, 0), z * roblox.CFrame.new(0, -b.Width1 / 2, 0), z * roblox.CFrame.new(0, b.Width1 / 2, 0) } do table.insert(q, { p.X, p.Y, p.Z }) end
			table.insert(l, { t = "S", s = { 1, 1, 1 }, c = q[1], q = q, r = { 0, 0, 0 }, m = "Beam", a = 0 })
		end
	end
	local cam = F.service("Workspace").CurrentCamera.CFrame.Position
	for _, b in racine:GetDescendants() do -- le ciel (client/Ciel.luau) : des faisceaux tournés vers la caméra, qui brillent
		if b:IsA("Beam") and b.FaceCamera and b.Enabled and b.LightEmission > 0.9 and b.Attachment0 then
			local a, z = b.Attachment0.WorldPosition, b.Attachment1.WorldPosition
			local cote = (z - a):Cross(cam - (a + z) / 2).Unit
			local q, deg = {}, {}
			for _, p in { a + cote * b.Width0 / 2, a - cote * b.Width0 / 2, z - cote * b.Width1 / 2, z + cote * b.Width1 / 2 } do table.insert(q, { p.X, p.Y, p.Z }) end
			for _, k in b.Transparency.Keypoints do table.insert(deg, { k.Time, 1 - k.Value }) end
			local c = b.Color.Keypoints
			table.insert(l, { t = "F", s = { 1, 1, 1 }, c = q[1], q = q, deg = deg, r = { c[1].Value.R, c[1].Value.G, c[1].Value.B }, r2 = { c[#c].Value.R, c[#c].Value.G, c[#c].Value.B }, m = "Beam", a = 0 })
		end
	end
	return l
end
function vueDe(cam) return { cf = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView } end
local function photo(nom)
	if fichier and fichier ~= "-" then
		local ws = F.service("Workspace")
		local cam = ws.CurrentCamera
		local oeil = cam.CFrame.Position
		scenes[nom] = { cam = vueDe(cam), parts = pieces(ws, function(p) return (p.Position - oeil).Magnitude - p.Size.Magnitude / 2 < 420 end) }
		local r = {}
		local gui = F.joueur:FindFirstChildOfClass("PlayerGui") or F.joueur:FindFirstChild("PlayerGui")
		for _, g in (if gui then gui:GetChildren() else {}) do local x = decrire(g) if x then table.insert(r, x) end end
		ecrans[nom] = r
	end
end

local function ecrire()
	if fichier and fichier ~= "-" then fs.writeFile(fichier, serde.encode("json", { ecrans = ecrans, scenes = scenes, vignettes = vignettes })) end
end
return photo, ecrire
end
