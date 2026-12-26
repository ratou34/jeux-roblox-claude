--!strict
-- 👁️ RIEN DANS LES YEUX
-- Les murs sont des formes simples et invisibles, habillées de modèles 3D qui dépassent parfois un peu. Collé au mur, l'œil
-- entrait dans le modèle et ne voyait plus rien. Ici, la caméra s'écarte juste assez (le corps, lui, ne bouge pas), et un
-- petit objet dont on ne peut pas sortir (enseigne, antenne, cristal…) devient transparent le temps de passer.
-- Où chaque modèle dépasse : Reliefs.luau (calculé par blender/reliefs.py).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Decors3D = require(ReplicatedStorage.Shared.Decors3D)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Reliefs = require(script.Parent.Reliefs)

local Degager = {}

local RAYON = 0.42 -- studs autour de l'œil : ce qui doit être libre là où la caméra s'écarte…
local CONTACT = 0.22 -- … et ce qui suffit pour qu'elle s'écarte
local ECART_MAX = 1.8 -- studs : la caméra ne s'éloigne jamais plus du corps
local PAS = 0.3
local CASE = 12 -- studs : les modèles sont rangés par cases, on ne regarde que celle où l'on est
local MARGE = 2.6
local PETIT = 16 -- studs : au-delà, un modèle ne devient jamais transparent (on verrait à travers les murs)
local PAR_IMAGE = 150 -- modèles rangés à chaque image : pas d'à-coup quand une carte arrive
local TRANSPARENT = 0.88

type Boite = { number } -- x, y, z du petit coin, puis du grand, en studs, dans le repère du modèle
type Fiche = { part: BasePart, cf: CFrame, demi: Vector3, boites: { Boite }, petit: boolean, modele: string, voile: number }

local cases: { [number]: { Fiche } } = {}
local fiches: { [Instance]: Fiche } = {}
local file: { Instance } = {}
local voilees: { [Fiche]: boolean } = {}

local function cle(i: number, j: number): number
	return (i + 4096) * 8192 + j + 4096
end

-- Les modèles qui bougent, et les objets qui servent à jouer, ne comptent pas
local IGNORES = { Soin = true, PointGrappin = true, Trampoline = true }
local fixes: { [Instance]: boolean } = {}
setmetatable(fixes :: any, { __mode = "k" })
local function fixe(i: Instance?): boolean
	if not i or i == workspace then
		return true
	end
	local connu = fixes[i]
	if connu == nil then
		connu = true
		for _, t in CollectionService:GetTags(i) do
			if IGNORES[t] or string.sub(t, 1, 6) == "Decor_" then
				connu = false
			end
		end
		connu = connu and fixe(i.Parent)
		fixes[i] = connu
	end
	return connu
end

local function lire(nom: string): { number }?
	local r = Reliefs[nom]
	if not r then
		return nil
	end
	local n = { string.byte(r, 1, #r) }
	for i, v in n do
		n[i] = (if v == 126 then 92 else v) - 35
	end
	return n
end

local lus: { [string]: { number } } = {}
local function boites(p: BasePart): { Boite }?
	local t = p.Size
	if p:IsA("MeshPart") then
		local n = lus[p.Name] or lire(p.Name)
		if not n then
			return nil
		end
		lus[p.Name] = n
		-- (certains imports font demi-tour au modèle : voir server/Decors.luau)
		local carte = (Decors3D :: any)[string.match(p.Name, "^D_(.-)_") or ""]
		local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
		local sens = if carte and reserve and reserve:GetAttribute("Inverse_" .. carte.carte) then -1 else 1
		local px, py, pz = t.X / n[1], t.Y / n[2], t.Z / n[3]
		local liste: { Boite } = {}
		for i = 4, #n, 6 do
			local x0, x1 = (n[i] * px - t.X / 2) * sens, (n[i + 3] * px - t.X / 2) * sens
			local z0, z1 = (n[i + 2] * pz - t.Z / 2) * sens, (n[i + 5] * pz - t.Z / 2) * sens
			table.insert(liste, { math.min(x0, x1), n[i + 1] * py - t.Y / 2, math.min(z0, z1), math.max(x0, x1), n[i + 4] * py - t.Y / 2, math.max(z0, z1) })
		end
		return liste
	elseif p:IsA("Part") and p.Transparency < 0.2 and p.Material ~= Enum.Material.Glass and p.Material ~= Enum.Material.ForceField then
		local grand = math.max(t.X, t.Y, t.Z)
		if grand < 1 or grand > 60 then
			return nil
		end
		local k = if p.Shape == Enum.PartType.Block then 0.5 else 0.4 -- (une forme ronde ne remplit pas ses coins)
		return { { -t.X * k, -t.Y * k, -t.Z * k, t.X * k, t.Y * k, t.Z * k } }
	end
	return nil
end

local function ranger(p: Instance)
	if fiches[p] or not p:IsA("BasePart") or p.CanCollide or p.Transparency >= 0.7 or not p.Anchored or not fixe(p.Parent) or not fixe(p) then
		return
	end
	local b = boites(p)
	if not b or not b[1] then
		return
	end
	local cf, demi = p.CFrame, p.Size / 2
	local f: Fiche = { part = p, cf = cf, demi = demi, boites = b, petit = math.max(p.Size.X, p.Size.Y, p.Size.Z) <= PETIT, modele = string.match(p.Name, "^D_(.-)_") or "", voile = 0 }
	fiches[p] = f
	local x, y, z = cf.RightVector, cf.UpVector, cf.LookVector
	local bx = math.abs(x.X) * demi.X + math.abs(y.X) * demi.Y + math.abs(z.X) * demi.Z + MARGE
	local bz = math.abs(x.Z) * demi.X + math.abs(y.Z) * demi.Y + math.abs(z.Z) * demi.Z + MARGE
	for i = math.floor((cf.X - bx) / CASE), math.floor((cf.X + bx) / CASE) do
		for j = math.floor((cf.Z - bz) / CASE), math.floor((cf.Z + bz) / CASE) do
			local c = cle(i, j)
			local l = cases[c]
			if l then
				table.insert(l, f)
			else
				cases[c] = { f }
			end
		end
	end
end

-- Une arène vient de disparaître : on oublie ses modèles
local menage = false
local function nettoyer()
	if menage then
		return
	end
	menage = true
	task.delay(2, function()
		menage = false
		for p, f in fiches do
			if not p.Parent then
				fiches[p] = nil
				voilees[f] = nil
			end
		end
		for c, l in cases do
			for i = #l, 1, -1 do
				if not fiches[l[i].part] then
					table.remove(l, i)
				end
			end
			if not l[1] then
				cases[c] = nil
			end
		end
	end)
end

local suivis: { [Instance]: boolean } = {}
setmetatable(suivis :: any, { __mode = "k" })
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
local function suivre()
	local lieux = Lieux.solides()
	filtre.FilterDescendantsInstances = lieux
	for _, l in lieux do
		if not suivis[l] then
			suivis[l] = true
			l.DescendantAdded:Connect(function(d: Instance)
				table.insert(file, d)
			end)
			l.ChildRemoved:Connect(nettoyer)
			for _, d in l:GetDescendants() do
				table.insert(file, d)
			end
		end
	end
end
suivre()
workspace.ChildAdded:Connect(function(enfant: Instance)
	if enfant.Name == "Arene" or enfant.Name == "Duels" or enfant.Name == "Entrainement" then
		task.defer(suivre)
	end
end)
workspace.ChildRemoved:Connect(function(enfant: Instance)
	if suivis[enfant] then
		nettoyer()
	end
end)
RunService.Heartbeat:Connect(function()
	for _ = 1, math.min(PAR_IMAGE, #file) do
		local d = table.remove(file) :: Instance
		if d.Parent then
			ranger(d)
		end
	end
end)

-- Les morceaux de modèles tout près de l'œil
type Proche = { f: Fiche, p: Vector3, b: Boite }
local function autour(oeil: Vector3): { Proche }
	local l: { Proche } = {}
	local ici = cases[cle(math.floor(oeil.X / CASE), math.floor(oeil.Z / CASE))]
	if not ici then
		return l
	end
	for _, f in ici do
		local p = f.cf:PointToObjectSpace(oeil)
		local d = f.demi
		if math.abs(p.X) < d.X + MARGE and math.abs(p.Y) < d.Y + RAYON and math.abs(p.Z) < d.Z + MARGE and f.part:IsDescendantOf(workspace) then
			for _, b in f.boites do
				if p.X > b[1] - MARGE and p.X < b[4] + MARGE and p.Y > b[2] - MARGE and p.Y < b[5] + MARGE and p.Z > b[3] - MARGE and p.Z < b[6] + MARGE then
					table.insert(l, { f = f, p = p, b = b })
				end
			end
		end
	end
	return l
end

local function dedans(x: Proche, vers: Vector3, r: number): boolean
	local p, b = x.p + x.f.cf:VectorToObjectSpace(vers), x.b
	return p.X > b[1] - r and p.X < b[4] + r and p.Y > b[2] - r and p.Y < b[5] + r and p.Z > b[3] - r and p.Z < b[6] + r
end

local VERS: { Vector3 } = {}
for k = 0, 11 do
	table.insert(VERS, Vector3.new(math.cos(k * math.pi / 6), 0, math.sin(k * math.pi / 6)))
end

local ecart = Vector3.zero -- de combien la caméra est écartée, en ce moment

local function voiler(proches: { Proche }, dt: number)
	local touches: { [string]: boolean } = {}
	for _, x in proches do
		if x.f.petit and dedans(x, Vector3.zero, CONTACT) then
			voilees[x.f] = true
			touches[x.f.modele] = true
			touches[x.f.part.Name] = true
		end
	end
	-- (un modèle est fait de plusieurs morceaux : ils s'effacent ensemble)
	if next(touches) then
		for _, x in proches do
			if x.f.petit and x.f.modele ~= "" and touches[x.f.modele] then
				voilees[x.f] = true
			end
		end
	end
	for f in voilees do
		local cible = if touches[if f.modele ~= "" then f.modele else f.part.Name] then TRANSPARENT else 0
		f.voile += (cible - f.voile) * (1 - math.exp(-16 * dt))
		if cible == 0 and f.voile < 0.02 then
			f.voile = 0
			voilees[f] = nil
		end
		f.part.LocalTransparencyModifier = f.voile
	end
end

-- L'œil est à `oeil` : de combien faut-il écarter la caméra pour qu'il n'y ait rien devant ?
function Degager.ecart(oeil: Vector3, dt: number): Vector3
	local proches = autour(oeil)
	local pris = false
	for _, x in proches do
		if dedans(x, Vector3.zero, if ecart == Vector3.zero then CONTACT else RAYON) then
			pris = true
			break
		end
	end
	local cible = Vector3.zero
	local coince = false
	if pris then
		local mieux = math.huge
		local avant = if ecart.Magnitude > 0.05 then ecart.Unit else Vector3.zero
		for _, d in VERS do
			for q = 1, math.floor(ECART_MAX / PAS) do
				local v = d * (q * PAS)
				local note = q * PAS - 0.35 * d:Dot(avant) -- (on garde le même côté : la vue ne saute pas)
				if note >= mieux then
					break
				end
				local libre = true
				for _, x in proches do
					if dedans(x, v, RAYON) then
						libre = false
						break
					end
				end
				if libre then
					if not workspace:Raycast(oeil, d * (q * PAS + RAYON), filtre) then
						cible, mieux = v, note
					end
					break
				end
			end
		end
		coince = mieux == math.huge
	end
	ecart += (cible - ecart) * (1 - math.exp(-18 * dt))
	if ecart.Magnitude < 0.01 and cible == Vector3.zero then
		ecart = Vector3.zero
	end
	voiler(if coince then proches else {}, dt)
	return ecart
end

return Degager
