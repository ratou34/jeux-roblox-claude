--!strict
-- 💥 LES EFFETS D'ÉLIMINATION
-- Quand quelqu'un est éliminé, son corps disparaît selon l'effet équipé par son adversaire
-- (cosmétique « elim » de la boutique). Sans cosmétique, c'est une explosion aux couleurs du skin de l'arme.
-- Le corps affiché est une copie locale : les vrais morceaux sont seulement cachés.

local RunService = game:GetService("RunService")

local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)
local Lieux = require(game:GetService("ReplicatedStorage").Shared.Lieux)
local EffetsSkins = require(script.Parent.EffetsSkins)
local Papillon = require(script.Parent.Papillon)
local o = EffetsSkins.outils

local Eliminations = {}

local BLANC = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

type Morceau = { part: BasePart, cf: CFrame, taille: Vector3 }
type Scene = { debut: number, duree: number, morceaux: { Morceau }, pas: (t: number, p: number, m: { Morceau }) -> () }
local scenes: { Scene } = {}

RunService.RenderStepped:Connect(function()
	local maintenant = os.clock()
	for i = #scenes, 1, -1 do
		local s = scenes[i]
		local t = maintenant - s.debut
		if t >= s.duree then
			for _, m in s.morceaux do
				m.part:Destroy()
			end
			table.remove(scenes, i)
		else
			s.pas(t, t / s.duree, s.morceaux)
		end
	end
end)

-- Copie les morceaux visibles du corps, puis cache les vrais.
local function copier(perso: Model, regler: ((BasePart) -> ())?): { Morceau }
	local morceaux: { Morceau } = {}
	local dossier = workspace:FindFirstChild("EffetsLocaux") or workspace
	for _, d in perso:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "HumanoidRootPart" then
			local estArme = d:FindFirstAncestor("ArmeVisible") ~= nil
			if not estArme and #morceaux < 48 then -- (au-delà, on le cache sans le copier)
				local c = d:Clone()
				for _, e in c:GetDescendants() do
					if not (e:IsA("DataModelMesh") or e:IsA("Decal") or e:IsA("SurfaceAppearance")) then
						e:Destroy()
					end
				end
				c.Anchored = true
				c.CanCollide = false
				c.CanQuery = false
				c.CanTouch = false
				c.CastShadow = false
				c.Parent = dossier
				if regler then
					regler(c)
				end
				table.insert(morceaux, { part = c, cf = d.CFrame, taille = d.Size })
			end
			d.Transparency = 1
		end
	end
	return morceaux
end

-- Change toute la matière d'un morceau (glace, or, charbon…)
local function matiere(couleur: Color3, materiau: Enum.Material, transparence: number?): (BasePart) -> ()
	return function(p: BasePart)
		p.Material = materiau
		p.Color = couleur
		p.Transparency = transparence or 0
		p.Reflectance = if materiau == Enum.Material.Glass then 0.15 else 0
		if p:IsA("MeshPart") then
			p.TextureID = ""
		end
		for _, e in p:GetDescendants() do
			if e:IsA("Decal") or e:IsA("SurfaceAppearance") then
				e:Destroy()
			elseif e:IsA("SpecialMesh") then
				e.TextureId = ""
				e.VertexColor = Vector3.new(couleur.R, couleur.G, couleur.B)
			end
		end
	end
end

local function scene(duree: number, morceaux: { Morceau }, pas: (number, number, { Morceau }) -> ())
	table.insert(scenes, { debut = os.clock(), duree = duree, morceaux = morceaux, pas = pas })
end

local function haut(p: Vector3): CFrame
	return CFrame.lookAt(p, p + Vector3.yAxis, Vector3.xAxis)
end

local function parmi(liste: { Color3 }): Color3
	return liste[math.random(1, #liste)]
end

local EFFETS: { [string]: (perso: Model?, centre: Vector3, pieds: Vector3, couleur: Color3?) -> () } = {}

function EFFETS.Confettis(_perso, centre)
	local C = { rgb(255, 80, 110), rgb(255, 205, 60), rgb(80, 220, 120), rgb(70, 170, 255), rgb(200, 90, 255), BLANC }
	for _ = 1, 60 do
		local d = Vector3.new(o.hasard(-1, 1), o.hasard(0.5, 1.6), o.hasard(-1, 1)).Unit
		local v, phase, tour = d * o.hasard(8, 26), o.hasard(0, 6), o.hasard(5, 14)
		o.ajouter("Bloc", parmi(C), o.hasard(1.2, 2.3), o.fixe(CFrame.new(centre)), function(t: number, p: number): (CFrame, Vector3, number)
			local av = v * (1 - math.exp(-3 * t)) / 3
			return CFrame.new(av + Vector3.new(math.sin(phase + t * 4) * 0.5 * t, -2.2 * t * t, 0)) * CFrame.Angles(phase + tour * t, tour * 0.6 * t, 0), Vector3.new(0.34, 0.03, 0.2), p ^ 6
		end, Enum.Material.SmoothPlastic)
	end
	o.coeur(o.fixe(CFrame.new(centre)), BLANC, 3, 0.15)
end

function EFFETS.Fantome(perso, centre)
	local C = rgb(170, 220, 255)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(C, Enum.Material.ForceField, 0.1)) else {}
	scene(2.2, morceaux, function(t: number, p: number, m: { Morceau })
		local monte = CFrame.new(math.sin(t * 2.6) * 0.7 * p, 7 * p * p + 1.5 * p, math.cos(t * 2.1) * 0.5 * p)
		for _, x in m do
			x.part.CFrame = CFrame.new(centre) * monte * CFrame.Angles(0, t * 0.8, 0) * CFrame.new(-centre) * x.cf
			x.part.Transparency = 0.1 + 0.9 * p ^ 2
		end
	end)
	for k = 0, 2 do
		o.anneau(o.fixe(haut(centre + Vector3.new(0, k - 2, 0))), C, 0.6, 2.4, 0.08, 0.8 + 0.2 * k, 18, 1.5)
	end
	o.emettre("neige", haut(centre), 14, true)
end

function EFFETS.Pixels(perso, centre)
	local P = { rgb(255, 40, 190), rgb(0, 240, 255), BLANC, rgb(130, 40, 255) }
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	local n = 0
	for _, m in morceaux do -- chaque morceau se défait en cubes, du bas vers le haut
		local retard = math.clamp((m.cf.Position.Y - centre.Y + 3) / 6, 0, 1) * 0.55
		for _ = 1, 6 do
			n += 1
			if n > 130 then
				break
			end
			local dep = (m.cf * CFrame.new(o.hasard(-0.5, 0.5) * m.taille.X, o.hasard(-0.5, 0.5) * m.taille.Y, o.hasard(-0.5, 0.5) * m.taille.Z)).Position
			local s, montee = o.hasard(0.16, 0.42), o.hasard(4, 11)
			local cote = Vector3.new(o.hasard(-1.5, 1.5), 0, o.hasard(-1.5, 1.5))
			o.ajouter("Bloc", if math.random() < 0.4 then m.part.Color else parmi(P), retard + o.hasard(0.7, 1.2), o.fixe(CFrame.new(dep)), function(t: number, _: number): (CFrame, Vector3, number)
				local q = math.max(0, t - retard)
				local pas = math.floor(q * 14) / 14
				return CFrame.new(cote * pas + Vector3.new(0, montee * pas * pas, 0)), Vector3.one * s * math.max(0, 1 - q * 0.9), if q <= 0 then 1 else 0
			end)
		end
	end
	scene(0.7, morceaux, function(t: number, _: number, m: { Morceau })
		for _, x in m do
			local retard = math.clamp((x.cf.Position.Y - centre.Y + 3) / 6, 0, 1) * 0.55
			x.part.CFrame = x.cf
			x.part.Transparency = if t > retard then 1 else 0
		end
	end)
	for k = 1, 3 do
		o.anneau(o.fixe(haut(centre + Vector3.new(0, -3, 0))), P[k], 1.6, 1.8, 0.09, 0.5 + 0.15 * k, 4, 6)
	end
end

function EFFETS.Foudre(perso, centre, pieds, couleur)
	local C = couleur or rgb(120, 190, 255)
	local ciel = pieds + Vector3.new(o.hasard(-6, 6), 70, o.hasard(-6, 6))
	for brin = 1, 3 do
		local precedent = ciel
		for k = 1, 12 do
			local q = k / 12
			local e = if k == 12 then 0 else 3.2 * (1 - q * 0.6)
			local point = ciel:Lerp(pieds, q) + Vector3.new(o.hasard(-e, e), 0, o.hasard(-e, e))
			o.rayonDroit(precedent, point, if brin == 1 then BLANC else C, if brin == 1 then 0.55 else 0.2, 0.45)
			precedent = point
		end
	end
	o.flash(centre, C, 45, 12)
	o.anneau(o.fixe(haut(pieds)), C, 0.5, 9, 0.3, 0.45, 20)
	o.emettre("electrique", haut(pieds), 40, true)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(rgb(18, 18, 24), Enum.Material.Slate, 0)) else {}
	scene(1.3, morceaux, function(t: number, p: number, m: { Morceau })
		for i, x in m do -- carbonisé, il tremble puis tombe en cendres
			local q = math.clamp((t - 0.45) / 0.8, 0, 1)
			local tremble = if q <= 0 then 0.05 else 0
			x.part.CFrame = CFrame.new(math.sin(t * 90 + i) * tremble, -3.2 * q * q, math.cos(t * 80 + i) * tremble) * x.cf
			x.part.Size = x.taille * (1 - 0.6 * q)
			x.part.Transparency = p ^ 4
		end
	end)
end

function EFFETS.Glace(perso, centre, pieds)
	local C, C2 = rgb(150, 225, 255), rgb(235, 250, 255)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(C, Enum.Material.Glass, 0.15)) else {}
	for k = 1, 9 do -- piques de glace autour des pieds
		local ang = k / 9 * 2 * math.pi
		local l = o.hasard(1.4, 3)
		o.ajouter("Bloc", if k % 2 == 0 then C else C2, 1.05, o.fixe(CFrame.new(pieds) * CFrame.Angles(0, ang, 0) * CFrame.new(1.3, 0, 0) * CFrame.Angles(0, 0, -0.35)), function(t: number, _: number): (CFrame, Vector3, number)
			local h = l * o.sortie(math.min(1, t / 0.15))
			return CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.pi / 4, 0), Vector3.new(0.35, h, 0.35), 0.15
		end, Enum.Material.Glass)
	end
	o.emettre("neige", haut(centre), 30, true)
	local eclate = false
	scene(1, morceaux, function(t: number, _: number, m: { Morceau })
		for _, x in m do
			x.part.CFrame = x.cf
			x.part.Transparency = if t > 0.92 then 1 else 0.15
		end
		if t > 0.92 and not eclate then
			eclate = true
			o.eclats(haut(centre), { C, C2 }, 34, 0.55, 22, 1.1, 1.4, { materiau = Enum.Material.Glass, gravite = 60 })
			o.coeur(o.fixe(CFrame.new(centre)), C2, 4, 0.14, 0.3)
			o.emettre("neige", haut(centre), 30, true)
		end
	end)
end

function EFFETS.Brasier(perso, centre, pieds)
	local C, C2 = rgb(255, 100, 15), rgb(255, 210, 90)
	local sol = haut(pieds)
	for k = 1, 34 do -- colonne de feu en spirale
		local h = k / 34
		o.ajouter("Boule", if k % 3 == 0 then C2 else C, 1.1, o.fixe(CFrame.new(pieds)), function(_: number, p: number): (CFrame, Vector3, number)
			local s = o.sortie(p)
			return CFrame.Angles(0, k * 0.8 + p * 9, 0) * CFrame.new(1.9 * (1.1 - h * 0.5) * s, 13 * h * s, 0), Vector3.one * (1.3 - h * 0.6) * (1 - p), p ^ 2
		end)
	end
	o.emettre("feu", sol, 40, true)
	o.emettre("etincelles", sol, 30, true)
	o.emettre("fumee_noire", sol, 8, true)
	o.anneau(o.fixe(sol), C, 0.5, 6, 0.3, 0.5, 20)
	o.flash(centre, C, 30, 9)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(rgb(30, 14, 10), Enum.Material.CrackedLava, 0)) else {}
	scene(1.1, morceaux, function(t: number, p: number, m: { Morceau })
		for i, x in m do
			x.part.CFrame = CFrame.new(0, 5 * p * p, 0) * x.cf * CFrame.Angles(t * (i % 3 - 1), t, 0)
			x.part.Size = x.taille * (1 - p)
			x.part.Transparency = p ^ 3
		end
	end)
end

function EFFETS.StatueOr(perso, centre, pieds)
	local C, C2 = rgb(255, 190, 50), rgb(255, 240, 170)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(C, Enum.Material.Foil, 0)) else {}
	o.etoile(o.fixe(haut(centre)), C2, 4, 10, 0.5, 1, 0.2)
	o.emettre("paillettes", haut(centre), 40, true)
	o.anneau(o.fixe(haut(pieds)), C, 0.5, 4, 0.15, 0.6, 20)
	local eclate = false
	scene(1.15, morceaux, function(t: number, _: number, m: { Morceau })
		for _, x in m do
			x.part.CFrame = x.cf
			x.part.Transparency = if t > 0.95 then 1 else 0
			x.part.Reflectance = 0.15 + 0.35 * math.abs(math.sin(t * 4))
		end
		if t > 0.95 and not eclate then
			eclate = true
			for _ = 1, 38 do -- une pluie de pièces
				local dep = centre + Vector3.new(o.hasard(-1, 1), o.hasard(-2.5, 2), o.hasard(-1, 1))
				local v = Vector3.new(o.hasard(-9, 9), o.hasard(5, 18), o.hasard(-9, 9))
				local a, b = o.hasard(-12, 12), o.hasard(-12, 12)
				local fond = pieds.Y - dep.Y + 0.1
				o.ajouter("Cylindre", if math.random() < 0.3 then C2 else C, o.hasard(1.1, 1.8), o.fixe(CFrame.new(dep)), function(t2: number, p: number): (CFrame, Vector3, number)
					local y = v.Y * t2 - 30 * t2 * t2
					local auSol = y < fond
					return CFrame.new(v.X * t2, math.max(y, fond), v.Z * t2) * (if auSol then CFrame.Angles(0, 0, math.pi / 2) else CFrame.Angles(a * t2, b * t2, 0)), Vector3.new(0.08, 0.5, 0.5), p ^ 8
				end, Enum.Material.Foil)
			end
			o.emettre("paillettes", haut(centre), 30, true)
		end
	end)
end

function EFFETS.TrouNoir(perso, centre)
	local V = rgb(150, 90, 255)
	o.ajouter("Boule", rgb(6, 2, 14), 1.5, o.fixe(CFrame.new(centre)), function(_: number, p: number): (CFrame, Vector3, number)
		local s = if p < 0.8 then o.sortie(p / 0.8) else 1 - (p - 0.8) / 0.2
		return CFrame.identity, Vector3.one * 3.2 * s, 0
	end, Enum.Material.SmoothPlastic)
	for k = 1, 3 do
		o.anneau(o.fixe(haut(centre) * CFrame.Angles(0.45, 0.25 * k, 0)), if k == 2 then rgb(255, 160, 240) else V, 7 + k, 1.9 + 0.3 * k, 0.14, 1.4, 26, 0, 9 - k * 2)
	end
	for k = 1, 34 do -- la matière tombe dedans
		local d = Vector3.new(o.hasard(-1, 1), o.hasard(-0.6, 0.6), o.hasard(-1, 1)).Unit * o.hasard(5, 10)
		local retard = o.hasard(0, 0.6)
		o.ajouter("Boule", if k % 3 == 0 then BLANC else V, 1.35, o.fixe(CFrame.new(centre)), function(t: number, _: number): (CFrame, Vector3, number)
			local q = math.clamp((t - retard) / 0.7, 0, 1)
			return CFrame.Angles(0, q * q * 6, 0) * CFrame.new(d * (1 - q * q)), Vector3.one * 0.28 * (1 - q * 0.7), if q <= 0 or q >= 1 then 1 else 0
		end)
	end
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	scene(1.1, morceaux, function(_: number, p: number, m: { Morceau })
		local q = p * p
		for i, x in m do
			local rel = x.cf.Position - centre
			local tourne = CFrame.Angles(0, q * 9, q * 3)
			x.part.CFrame = CFrame.new(centre + tourne * (rel * (1 - q))) * x.cf.Rotation * CFrame.Angles(q * (i % 5), q * 6, 0)
			x.part.Size = x.taille * math.max(0.02, 1 - q)
		end
	end)
	task.delay(1.45, function()
		o.coeur(o.fixe(CFrame.new(centre)), BLANC, 5, 0.2, 0.1)
		o.anneau(o.fixe(haut(centre)), V, 1, 10, 0.3, 0.4, 24)
		o.emettre("etoiles", haut(centre), 40, true)
	end)
end

function EFFETS.Rituel(perso, centre, pieds)
	local C, B = rgb(255, 20, 10), rgb(255, 130, 50)
	local sol = haut(pieds + Vector3.new(0, 0.1, 0))
	o.cercleRituel(o.fixe(sol), 5, 2, C, 0.14)
	o.cercleRituel(o.fixe(haut(pieds + Vector3.new(0, 7, 0))), 2.4, 1.6, B, 0.07)
	o.flash(centre, C, 30, 9)
	for k = 0, 4 do -- cinq chaînes de feu le tirent vers le bas
		local ang = math.rad(-90 + 72 * k)
		local coin = pieds + Vector3.new(math.cos(ang) * 4, 0.1, math.sin(ang) * 4)
		for m = 1, 7 do
			o.ajouter("Bloc", if m % 2 == 0 then C else B, 1.5, o.fixe(CFrame.identity), function(t: number, p: number): (CFrame, Vector3, number)
				local cible = centre - Vector3.new(0, 5.5 * math.clamp((t - 0.4) / 1, 0, 1) ^ 2, 0)
				local q = (m - 0.5) / 7
				local ouvre = math.clamp(t / 0.2 - q, 0, 1)
				local x = coin:Lerp(cible, q)
				return CFrame.lookAt(x, cible) * CFrame.Angles(0, 0, (m % 2) * math.pi / 2), Vector3.new(0.3, 0.1, 0.62), 1 - ouvre * (1 - p ^ 4)
			end)
		end
	end
	o.emettre("feu_infernal", sol, 45, true)
	o.emettre("fumee_noire", sol, 16, true)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(rgb(40, 6, 8), Enum.Material.CrackedLava, 0)) else {}
	scene(1.6, morceaux, function(t: number, _: number, m: { Morceau })
		local q = math.clamp((t - 0.4) / 1, 0, 1)
		for _, x in m do
			local cf = CFrame.new(math.sin(t * 60) * 0.05, -7 * q * q, 0) * x.cf
			x.part.CFrame = cf
			-- ce qui passe sous le cercle disparaît
			x.part.Transparency = if cf.Position.Y < pieds.Y - 0.2 then 1 else 0
		end
	end)
end

function EFFETS.Bulle(perso, centre)
	local C, C2 = rgb(150, 225, 255), rgb(255, 190, 240)
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	local function monte(t: number): Vector3
		return Vector3.new(math.sin(t * 2.4) * 0.9, 3.4 * t * t, math.cos(t * 1.9) * 0.7)
	end
	local ECLATE = 1.45
	o.ajouter("Boule", C, ECLATE, o.fixe(CFrame.new(centre)), function(t: number, _: number): (CFrame, Vector3, number)
		local gonfle = o.sortie(math.min(1, t / 0.25))
		local s = 7.2 * gonfle
		return CFrame.new(monte(t)), Vector3.new(s, s, s), 0.72
	end, Enum.Material.Glass)
	for k = 1, 3 do -- des reflets qui tournent sur la bulle
		o.ajouter("Bloc", if k == 2 then C2 else BLANC, ECLATE, o.fixe(CFrame.new(centre)), function(t: number, _: number): (CFrame, Vector3, number)
			local gonfle = o.sortie(math.min(1, t / 0.25))
			return CFrame.new(monte(t)) * CFrame.Angles(0.6 * k, t * 1.3 + k * 2, 0) * CFrame.new(0, 0, -3.55 * gonfle), Vector3.new(1.3 - k * 0.25, 0.14, 0.05), 0.15
		end)
	end
	scene(ECLATE, morceaux, function(t: number, _: number, m: { Morceau })
		local tourne = CFrame.new(centre + monte(t)) * CFrame.Angles(t * 1.6, 0, t * 0.9) * CFrame.new(-centre)
		for _, x in m do
			x.part.CFrame = tourne * x.cf
		end
	end)
	task.delay(ECLATE, function()
		local p = centre + monte(ECLATE)
		o.eclats(haut(p), { C, C2, BLANC }, 26, 0.3, 13, 0.7, 1.6, { gravite = 22 })
		o.anneau(o.fixe(haut(p)), C2, 2.6, 5, 0.12, 0.35, 22)
		o.emettre("bulles", haut(p), 24, true)
	end)
end

function EFFETS.Fusee(perso, centre, pieds)
	local C, C2 = rgb(255, 120, 60), rgb(110, 200, 255)
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	local sol = haut(pieds)
	o.emettre("vapeur", sol, 14, true)
	local DUREE = 1.25
	local function hauteur(t: number): number -- il tremble, puis il part
		local q = math.max(0, t - 0.45)
		return 44 * q * q
	end
	local prochaine = 0
	scene(DUREE, morceaux, function(t: number, _: number, m: { Morceau })
		local tremble = if t < 0.45 then 0.12 else 0.04
		local cf = CFrame.new(math.sin(t * 95) * tremble, hauteur(t), math.cos(t * 83) * tremble)
		for _, x in m do
			x.part.CFrame = cf * x.cf
		end
		if t >= prochaine then -- la flamme et la fumée sous les pieds
			prochaine = t + 0.04
			local p = pieds + Vector3.new(0, hauteur(t), 0)
			o.emettre("feu", CFrame.lookAt(p, p - Vector3.yAxis, Vector3.xAxis), 5, true)
			o.emettre("etincelles", CFrame.lookAt(p, p - Vector3.yAxis, Vector3.xAxis), 4, true)
		end
	end)
	for _, x in { -0.45, 0.45 } do
		o.ajouter("Bloc", C2, DUREE, o.fixe(CFrame.new(pieds)), function(t: number, _: number): (CFrame, Vector3, number)
			local l = (1.4 + 0.5 * math.sin(t * 70)) * math.min(1, t / 0.3) * (if t > 0.45 then 1.7 else 1)
			return CFrame.new(x, hauteur(t) - l / 2, 0) * CFrame.Angles(0, math.pi / 4, 0), Vector3.new(0.4, l, 0.4), 0.1
		end)
	end
	task.delay(DUREE, function() -- le bouquet
		local p = centre + Vector3.new(0, hauteur(DUREE), 0)
		local COULEURS = { C, C2, rgb(255, 215, 80), rgb(120, 255, 150), rgb(255, 110, 200) }
		for anneau = 1, 3 do
			local couleur = COULEURS[anneau]
			for k = 1, 16 do
				local ang = k / 16 * 2 * math.pi
				local d = (CFrame.Angles(anneau * 0.9, anneau * 1.7, 0) * CFrame.Angles(0, ang, 0)).LookVector
				o.ajouter("Bloc", if k % 4 == 0 then BLANC else couleur, 1.1, o.fixe(CFrame.new(p)), function(t: number, q: number): (CFrame, Vector3, number)
					local av = d * (5 + anneau * 3) * o.sortie(q) + Vector3.new(0, -5 * t * t, 0)
					return CFrame.lookAt(av, av + d), Vector3.new(0.18, 0.18, 1.5 * (1 - q)), q ^ 3
				end)
			end
		end
		o.flash(p, C, 40, 9)
		o.coeur(o.fixe(CFrame.new(p)), BLANC, 5, 0.2, 0.1)
		o.emettre("paillettes", haut(p), 40, true)
	end)
end

function EFFETS.Tornade(perso, centre, pieds)
	local C, C2 = rgb(190, 205, 225), rgb(120, 220, 200)
	for k = 1, 46 do -- des filets de vent qui tournent, plus larges en haut
		local h = k / 46
		local vite, phase = 13 - h * 5, k * 2.4
		o.ajouter("Bloc", if k % 4 == 0 then C2 else C, 1.7, o.fixe(CFrame.new(pieds)), function(t: number, p: number): (CFrame, Vector3, number)
			local ouvre = math.min(1, t / 0.25)
			local r = (0.9 + 3.6 * h * h + 0.4 * math.sin(t * 6 + k)) * ouvre
			local balance = math.sin(t * 3) * 1.1 * h
			return CFrame.new(balance, 11 * h, 0) * CFrame.Angles(0, phase - t * vite, 0) * CFrame.new(r, 0, 0),
				Vector3.new(0.1, 0.16 + 0.25 * h, 1.1 + 2.2 * h),
				0.35 + 0.65 * math.max(0, (p - 0.75) / 0.25)
		end, Enum.Material.SmoothPlastic)
	end
	o.emettre("vapeur", haut(pieds), 16, true)
	o.emettre("sable", haut(pieds), 16, true)
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	scene(1.7, morceaux, function(t: number, p: number, m: { Morceau })
		local q = math.clamp((t - 0.15) / 1.4, 0, 1)
		for i, x in m do
			local rel = x.cf.Position - centre
			local tourne = CFrame.Angles(0, -q * q * 22, 0)
			local ecarte = 1 + q * q * 2.4 -- les morceaux s'éloignent en montant
			local pos = centre + tourne * (rel * ecarte + Vector3.new(1.4 * q, 0, 0)) + Vector3.new(0, 10 * q * q, 0)
			x.part.CFrame = CFrame.new(pos) * tourne * x.cf.Rotation * CFrame.Angles(q * (i % 4) * 2, 0, q * (i % 3) * 2)
			x.part.Transparency = math.clamp((p - 0.7) / 0.3, 0, 1)
		end
	end)
end

function EFFETS.Portail(perso, centre, pieds)
	local C, C2 = rgb(255, 140, 40), rgb(60, 150, 255)
	local bas, sommet = pieds + Vector3.new(0, 0.12, 0), pieds + Vector3.new(0, 13, 0)
	local DUREE, TOMBE = 1.9, 13
	for i = 1, 2 do
		local couleur = if i == 1 then C else C2
		local repere = o.fixe(haut(if i == 1 then bas else sommet))
		for k = 1, 22 do -- l'ovale lumineux
			local ang = k / 22 * 2 * math.pi
			o.ajouter("Bloc", if k % 5 == 0 then BLANC else couleur, DUREE, repere, function(t: number, p: number): (CFrame, Vector3, number)
				local ouvre = o.sortie(math.min(1, t / 0.2)) * (1 - math.clamp((p - 0.9) / 0.1, 0, 1))
				local r = 2.5 * ouvre
				return CFrame.Angles(0, 0, ang + t * (if i == 1 then 3 else -3)) * CFrame.new(r, 0, 0), Vector3.new(0.2 + 0.1 * math.sin(t * 20 + k), 0.74 * ouvre, 0.16), 0
			end)
		end
		o.ajouter("Cylindre", couleur:Lerp(Color3.new(0, 0, 0), 0.7), DUREE, repere, function(t: number, p: number): (CFrame, Vector3, number)
			local ouvre = o.sortie(math.min(1, t / 0.2)) * (1 - math.clamp((p - 0.9) / 0.1, 0, 1))
			return CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.05, 4.8 * ouvre, 4.8 * ouvre), 0.15
		end, Enum.Material.SmoothPlastic)
	end
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	scene(DUREE, morceaux, function(t: number, _: number, m: { Morceau })
		local q = math.max(0, t - 0.2)
		local chute = 16 * q * q + 4 * q
		for _, x in m do
			-- chaque morceau qui passe sous le portail du bas ressort par celui du haut
			local y = x.cf.Position.Y - bas.Y - chute
			y = if t > DUREE - 0.25 and y < 0 then y else y % TOMBE
			x.part.CFrame = CFrame.new(x.cf.Position.X, bas.Y + y, x.cf.Position.Z) * x.cf.Rotation
			x.part.Transparency = if t > DUREE - 0.12 then 1 else 0
		end
	end)
	task.delay(DUREE - 0.1, function()
		o.anneau(o.fixe(haut(bas)), C, 2.4, 0.3, 0.2, 0.25, 20)
		o.coeur(o.fixe(CFrame.new(bas)), C, 2.4, 0.2, 0.1)
		o.coeur(o.fixe(CFrame.new(sommet)), C2, 2.4, 0.2, 0.1)
		o.emettre("etincelles", haut(bas), 20, true)
	end)
end

function EFFETS.Serpent(perso, centre, pieds)
	local C, C2 = rgb(60, 255, 190), rgb(255, 225, 120)
	local DUREE = 1.9
	-- le chemin : il sort du sol, s'enroule en montant, puis plonge sur lui
	local function chemin(s: number): Vector3
		local ang = s * 11
		local r = if s < 0.75 then 4.6 - 1.2 * s else (4.6 - 0.9) * (1 - (s - 0.75) / 0.25)
		local y = if s < 0.75 then 10 * s / 0.75 - 1 else 9 - (s - 0.75) / 0.25 * 7
		return pieds + Vector3.new(math.cos(ang) * r, y, math.sin(ang) * r)
	end
	local ANNEAUX = 40
	for k = 0, ANNEAUX - 1 do
		local q = k / ANNEAUX
		local grosseur = if k == 0 then 1.25 elseif k < 4 then 1 else 0.95 * (1 - q) + 0.15
		local function place(p: number): number
			return math.clamp(p * 1.42 - q * 0.42, 0, 1)
		end
		o.ajouter("Bloc", if k % 4 == 0 then C2 else C:Lerp(rgb(20, 120, 140), q), DUREE, o.fixe(CFrame.identity), function(_: number, p: number): (CFrame, Vector3, number)
			local s = place(p)
			local a, b = chemin(s), chemin(math.min(1, s + 0.01))
			local cf = if (b - a).Magnitude > 1e-3 then CFrame.lookAt(a, b) else CFrame.new(a)
			return cf * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(grosseur, grosseur, if k == 0 then 1.9 else 1.1), if s <= 0 or s >= 1 then 1 else 0.05
		end)
		if k > 0 and k % 3 == 0 then -- une crête sur le dos
			o.ajouter("Bloc", BLANC, DUREE, o.fixe(CFrame.identity), function(_: number, p: number): (CFrame, Vector3, number)
				local s = place(p)
				local a, b = chemin(s), chemin(math.min(1, s + 0.01))
				local cf = if (b - a).Magnitude > 1e-3 then CFrame.lookAt(a, b) else CFrame.new(a)
				return cf * CFrame.new(0, grosseur * 0.95, 0.2) * CFrame.Angles(0.7, 0, 0), Vector3.new(0.08, grosseur * 0.9, 0.3), if s <= 0 or s >= 1 then 1 else 0.1
			end)
		end
	end
	for _, c in { -1, 1 } do -- les deux cornes et les yeux
		for piece = 1, 2 do
			o.ajouter("Bloc", if piece == 1 then C2 else BLANC, DUREE, o.fixe(CFrame.identity), function(_: number, p: number): (CFrame, Vector3, number)
				local s = math.clamp(p * 1.42, 0, 1)
				local a, b = chemin(s), chemin(math.min(1, s + 0.01))
				local cf = if (b - a).Magnitude > 1e-3 then CFrame.lookAt(a, b) else CFrame.new(a)
				if piece == 1 then
					return cf * CFrame.new(c * 0.55, 0.95, 0.9) * CFrame.Angles(0.6, 0, -c * 0.3), Vector3.new(0.14, 0.14, 1.7), if s <= 0 or s >= 1 then 1 else 0
				end
				return cf * CFrame.new(c * 0.6, 0.35, -0.6), Vector3.new(0.12, 0.22, 0.4), if s <= 0 or s >= 1 then 1 else 0
			end)
		end
	end
	o.anneau(o.fixe(haut(pieds)), C, 0.6, 6, 0.2, 0.7, 24)
	o.emettre("etoiles", haut(pieds), 20, true)
	local morceaux: { Morceau } = if perso then copier(perso, nil) else {}
	scene(DUREE, morceaux, function(t: number, p: number, m: { Morceau })
		for _, x in m do -- il flotte, prisonnier de la spirale, puis il est avalé
			local avale = math.clamp((p - 0.66) / 0.12, 0, 1)
			x.part.CFrame = CFrame.new(0, 1.2 * math.sin(p * math.pi) + math.sin(t * 5) * 0.08, 0) * x.cf
			x.part.Size = x.taille * math.max(0.02, 1 - avale)
			x.part.Transparency = avale
		end
	end)
	task.delay(DUREE * 0.74, function()
		o.coeur(o.fixe(CFrame.new(centre)), C2, 5, 0.25, 0.1)
		o.etoile(o.fixe(haut(centre)), C, 6, 12, 0.5, 1, 0.16)
		o.emettre("etoiles", haut(centre), 40, true)
		o.flash(centre, C, 36, 9)
	end)
end

function EFFETS.Horloge(perso, centre, pieds)
	local C, C2 = rgb(255, 205, 110), rgb(120, 235, 255)
	local DUREE = 2.3
	local sol = o.fixe(haut(pieds + Vector3.new(0, 0.12, 0)))
	local function ferme(p: number): number
		return o.sortie(math.min(1, p / 0.1)) * (1 - math.clamp((p - 0.88) / 0.12, 0, 1))
	end
	for _, cercle in { { 5.4, 30, 0.16 }, { 4.1, 24, 0.09 } } do
		for k = 1, cercle[2] do
			local ang = k / cercle[2] * 2 * math.pi
			o.ajouter("Bloc", C, DUREE, sol, function(_: number, p: number): (CFrame, Vector3, number)
				local r = cercle[1] * ferme(p)
				return CFrame.Angles(0, 0, ang) * CFrame.new(r, 0, 0), Vector3.new(cercle[3], 2 * r * math.tan(math.pi / cercle[2]) * 1.05, cercle[3]), 0.05
			end)
		end
	end
	for k = 1, 12 do -- les heures : plus longues à 3, 6, 9 et 12
		local ang = k / 12 * 2 * math.pi
		local longue = k % 3 == 0
		o.ajouter("Bloc", if longue then BLANC else C, DUREE, sol, function(_: number, p: number): (CFrame, Vector3, number)
			return CFrame.Angles(0, 0, ang) * CFrame.new(4.75 * ferme(p), 0, 0), Vector3.new(if longue then 0.95 else 0.5, if longue then 0.22 else 0.12, 0.1), 0
		end)
	end
	-- les aiguilles s'emballent, puis s'arrêtent net sur minuit
	for _, a in { { 3.9, 0.16, 26 }, { 2.6, 0.26, 7 } } do
		o.ajouter("Bloc", C2, DUREE, sol, function(_: number, p: number): (CFrame, Vector3, number)
			local q = math.min(1, p / 0.62)
			local ang = math.pi / 2 + a[3] * (1 - q) ^ 2
			local l = a[1] * ferme(p)
			return CFrame.Angles(0, 0, ang) * CFrame.new(l / 2, 0, -0.08), Vector3.new(l, a[2], 0.1), 0
		end)
	end
	-- des engrenages de lumière montent autour de lui
	for e = 1, 3 do
		local rayon = 1.5 - e * 0.25
		for k = 1, 8 do
			local ang = k / 8 * 2 * math.pi
			o.ajouter("Bloc", if e == 2 then C2 else C, DUREE, o.fixe(CFrame.new(pieds)), function(t: number, p: number): (CFrame, Vector3, number)
				local place2 = CFrame.Angles(0, e * 2.1 + t * 0.7, 0) * CFrame.new(3.3, 1.2 + e * 1.5 + math.sin(t * 2 + e), 0)
				local arret = math.min(t, DUREE * 0.62)
				return place2 * CFrame.Angles(0, 0, 0) * CFrame.Angles(0, 0, ang + arret * (if e == 2 then -4 else 4)) * CFrame.new(rayon * 0.5, 0, 0), Vector3.new(rayon * 0.42, 0.2, 0.14), 0.1 + 0.9 * (1 - ferme(p))
			end)
		end
	end
	o.flash(centre, C, 30, 7)
	local morceaux: { Morceau } = if perso then copier(perso, matiere(rgb(214, 186, 128), Enum.Material.Sand, 0)) else {}
	local sonne = false
	scene(DUREE, morceaux, function(t: number, p: number, m: { Morceau })
		if p > 0.62 and not sonne then -- minuit : il tombe en poussière
			sonne = true
			o.anneau(o.fixe(haut(pieds + Vector3.new(0, 0.3, 0))), C2, 0.6, 9, 0.24, 0.5, 26)
			o.etoile(o.fixe(haut(centre)), C2, 5, 12, 0.4, 0.4, 0.14)
			o.emettre("sable", haut(centre), 34, true)
			o.emettre("lumiere", haut(centre), 24, true)
			o.flash(centre, C2, 34, 9)
		end
		for i, x in m do
			local monte = 1.1 * o.sortie(math.min(1, p / 0.4))
			-- la tête part la première, les pieds en dernier
			local retard = math.clamp((centre.Y + 2 - x.cf.Position.Y) / 6, 0, 1) * 0.16
			local q = math.clamp((p - 0.62 - retard) / 0.18, 0, 1)
			local tic = math.floor(t * 8) / 8 -- il bouge par à-coups, comme une trotteuse
			x.part.CFrame = CFrame.new(q * (i % 3 - 1) * 1.2, monte - 2.5 * q * q, q * (i % 2 - 0.5) * 1.4) * CFrame.new(centre) * CFrame.Angles(0, if sonne then 0 else math.sin(tic * 3) * 0.12, 0) * CFrame.new(-centre) * x.cf
			x.part.Size = x.taille * (1 - 0.75 * q)
			x.part.Transparency = q
		end
	end)
end

function EFFETS.Sacre(perso, centre, pieds)
	local OR, CLAIR, MARBRE = rgb(255, 200, 70), rgb(255, 244, 200), rgb(238, 236, 228)
	local DUREE, BRISE = 1.9, 1.35
	local morceaux: { Morceau } = if perso then copier(perso, matiere(MARBRE, Enum.Material.Marble, 0)) else {}
	-- deux branches de laurier poussent autour de lui, tournées vers celui qui regarde
	local camera = workspace.CurrentCamera
	local vers = if camera then (camera.CFrame.Position - centre) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local face = CFrame.lookAt(centre, centre + (if vers.Magnitude > 0.1 then vers else Vector3.zAxis))
	for _, cote in { -1, 1 } do
		for k = 0, 21 do
			local noeud, dehors = k // 2, if k % 2 == 0 then 1 else -1
			local ang = math.rad(-90 + cote * (10 + noeud * 14.5))
			local eclat = Vector3.new(math.cos(ang), math.sin(ang), 0) * o.hasard(4, 9)
			local base = CFrame.new(math.cos(ang) * 3.5, math.sin(ang) * 3.5 + 0.2, 0.4) * CFrame.Angles(0, 0, ang + (if cote > 0 then 0 else math.pi)) * CFrame.Angles(0, 0, -cote * dehors * 0.6)
			o.ajouter("Bloc", if dehors > 0 then OR else CLAIR, DUREE, o.fixe(face), function(t: number, _: number): (CFrame, Vector3, number)
				local pousse = o.sortie(math.clamp((t - 0.1 - noeud * 0.05) / 0.25, 0, 1))
				local vole = math.max(0, t - BRISE)
				return CFrame.new(eclat * vole + Vector3.new(0, -7 * vole * vole, 0)) * base * CFrame.Angles(0, vole * 9, 0) * CFrame.new(0, 0.6 * pousse, 0), Vector3.new(0.5, 1.4, 0.12) * pousse, if pousse <= 0 then 1 else math.clamp(vole / (DUREE - BRISE), 0, 1)
			end)
		end
	end
	-- la couronne descend et se pose sur sa tête
	local tete = centre + Vector3.new(0, 2.35, 0)
	for k = 1, 10 do
		local ang = k / 10 * 2 * math.pi
		local pointe = k % 2 == 0
		o.ajouter("Bloc", if pointe then CLAIR else OR, DUREE, o.fixe(CFrame.new(tete)), function(t: number, _: number): (CFrame, Vector3, number)
			local q = o.sortie(math.clamp((t - 0.35) / 0.4, 0, 1))
			local vole = math.max(0, t - BRISE)
			return CFrame.new(0, 4 * (1 - q) + 5 * vole, 0) * CFrame.Angles(0, ang + (1 - q) * 4 + vole * 5, 0) * CFrame.new(0, if pointe then 0.18 else 0, 0.8), Vector3.new(0.54, if pointe then 0.85 else 0.42, 0.12), if t < 0.3 then 1 else math.clamp(vole / (DUREE - BRISE), 0, 1)
		end)
	end
	o.anneau(o.fixe(haut(pieds + Vector3.new(0, 0.1, 0))), OR, 0.6, 4.2, 0.16, 0.6, 24)
	o.flash(centre, OR, 26, 6)
	local brise = false
	scene(DUREE, morceaux, function(t: number, _: number, m: { Morceau })
		if t > BRISE and not brise then
			brise = true
			o.etoile(o.fixe(face), CLAIR, 5, 12, 0.4, 0.4, 0.16)
			o.anneau(o.fixe(haut(pieds + Vector3.new(0, 0.3, 0))), CLAIR, 0.8, 8, 0.2, 0.45, 26)
			o.emettre("paillettes", haut(centre), 40, true)
			o.flash(centre, CLAIR, 34, 8)
		end
		local q = math.max(0, t - BRISE)
		for i, x in m do
			local dehors = (x.cf.Position - centre) * Vector3.new(1, 0.4, 1) * 6
			local y = math.max(pieds.Y + 0.3 - x.cf.Position.Y, dehors.Y * q + 5 * q - 34 * q * q)
			x.part.CFrame = CFrame.new(dehors.X * q, y, dehors.Z * q) * x.cf * CFrame.Angles(q * (i % 5 - 2) * 3, 0, q * (i % 3 - 1) * 4)
			x.part.Transparency = math.clamp((q - 0.25) / 0.3, 0, 1)
		end
	end)
end

function EFFETS.Eclipse(perso, centre, pieds)
	local OR, CLAIR, NUIT = rgb(255, 160, 50), rgb(255, 236, 196), rgb(6, 6, 14)
	local DUREE, ALIGNE, FIN = 2, 0.8, 1.55 -- la lune est devant le soleil, puis tout s'éteint
	local morceaux: { Morceau } = if perso then copier(perso, matiere(NUIT, Enum.Material.SmoothPlastic, 0)) else {}
	-- le soleil est derrière lui, vu par celui qui regarde
	local camera = workspace.CurrentCamera
	local vers = if camera then (camera.CFrame.Position - centre) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local face = CFrame.lookAt(centre + Vector3.new(0, 1.2, 0), centre + Vector3.new(0, 1.2, 0) + (if vers.Magnitude > 0.1 then vers else Vector3.zAxis))
	local ciel = o.fixe(face)
	local function eteint(t: number): number
		return math.clamp((t - FIN) / 0.25, 0, 1)
	end
	o.ajouter("Boule", OR, DUREE, ciel, function(t: number, _: number): (CFrame, Vector3, number)
		local s = 4.6 * o.sortie(math.min(1, t / 0.35)) * (1 - eteint(t))
		return CFrame.new(0, 0, 4.4), Vector3.one * s, 0.05
	end)
	o.ajouter("Boule", NUIT, DUREE, ciel, function(t: number, _: number): (CFrame, Vector3, number)
		local q = o.sortie(math.clamp((t - 0.15) / (ALIGNE - 0.15), 0, 1))
		local s = 4.7 * (1 - eteint(t) ^ 2)
		return CFrame.new(7 * (1 - q), 1.4 * (1 - q), 1.5), Vector3.one * s, if t < 0.15 then 1 else 0.6 * (1 - q)
	end)
	-- la couronne : des rayons inégaux qui ondulent autour du disque noir
	for k = 1, 30 do
		local ang = k / 30 * 2 * math.pi
		local long = if k % 5 == 0 then 3.4 elseif k % 2 == 0 then 1.9 else 1.1
		o.ajouter("Bloc", if k % 2 == 0 then CLAIR else OR, DUREE, ciel, function(t: number, _: number): (CFrame, Vector3, number)
			local q = o.sortie(math.clamp((t - ALIGNE + 0.1) / 0.25, 0, 1)) * (1 - eteint(t))
			local l = long * q * (1 + 0.25 * math.sin(t * 9 + k * 1.7))
			return CFrame.Angles(0, 0, ang + t * 0.15) * CFrame.new(0, 2.35 + l / 2, 2), Vector3.new(0.22, math.max(l, 0.05), 0.1), if q <= 0 then 1 else 0.1
		end)
	end
	o.anneau(o.fixe(haut(pieds + Vector3.new(0, 0.1, 0))), OR, 0.6, 5, 0.16, 0.6, 24)
	o.flash(centre, OR, 26, 6)
	local aligne, fini = false, false
	scene(DUREE, morceaux, function(t: number, _: number, m: { Morceau })
		if t > ALIGNE and not aligne then
			aligne = true
			o.flash(centre, CLAIR, 30, 5)
		end
		if t > FIN and not fini then -- le dernier rayon, comme un diamant
			fini = true
			o.etoile(o.fixe(face * CFrame.new(-1.6, 1.7, 0)), CLAIR, 4, 13, 0.4, 0.35, 0.16)
			o.emettre("lumiere", haut(centre + Vector3.new(0, 1.2, 0)), 24, true)
			o.flash(centre, CLAIR, 36, 9)
		end
		-- il flotte, puis la lune l'aspire
		local monte = 1.2 * o.sortie(math.min(1, t / 0.5))
		local q = math.clamp((t - ALIGNE) / 0.5, 0, 1) ^ 2
		local lune = (face * CFrame.new(0, 0, 1.5)).Position
		for i, x in m do
			local ici = CFrame.new(0, monte, 0) * x.cf
			x.part.CFrame = CFrame.new(ici.Position:Lerp(lune, q)) * CFrame.Angles(0, q * (i % 3 - 1) * 2, q * (i % 5 - 2)) * ici.Rotation
			x.part.Size = x.taille * (1 - 0.92 * q)
			x.part.Transparency = if q >= 1 then 1 else 0
		end
	end)
end

function EFFETS.Envol(perso, centre, pieds)
	local C, C2, SOMBRE = rgb(190, 90, 255), rgb(100, 240, 255), rgb(34, 14, 60)
	local DUREE, PART = 2.3, 0.85 -- les ailes s'ouvrent, puis tout s'envole
	local morceaux: { Morceau } = if perso then copier(perso, matiere(rgb(62, 26, 104), Enum.Material.SmoothPlastic, 0)) else {}
	local camera = workspace.CurrentCamera
	local vers = if camera then (camera.CFrame.Position - centre) * Vector3.new(1, 0, 1) else Vector3.zAxis
	local face = CFrame.lookAt(centre, centre + (if vers.Magnitude > 0.1 then vers else Vector3.zAxis))
	-- les grandes ailes, dans son dos
	for _, cote in { -1, 1 } do
		for i, x in Papillon.LAMES do
			for bout = 0, 1 do
				o.ajouter("Bloc", if bout == 1 then SOMBRE else C:Lerp(C2, x.teinte), PART + 0.3, o.fixe(face * CFrame.new(0, 0.6, 0.9)), function(t: number, _: number): (CFrame, Vector3, number)
					local q = o.sortie(math.clamp((t - 0.05 * (i % 5)) / 0.35, 0, 1))
					local part = math.clamp((t - PART) / 0.3, 0, 1)
					local l = x.long * 1.35 * q
					local bat = (0.35 + 0.35 * math.sin(t * 11)) * q
					return CFrame.new(0, 1.1 * o.sortie(math.min(1, t / 0.6)) + part * 2, 0)
						* CFrame.Angles(0, cote * bat, 0)
						* CFrame.Angles(0, 0, cote * math.rad(x.angle))
						* CFrame.new(cote * l * (if bout == 1 then 0.92 else 0.42), 0, 0),
						Vector3.new(math.max(0.05, l * (if bout == 1 then 0.16 else 0.84)), math.max(0.05, l * Papillon.LARGE), 0.06),
						if q <= 0 then 1 else math.max(0.08, part)
				end, if bout == 1 then Enum.Material.SmoothPlastic else nil)
			end
		end
	end
	-- la nuée : chacun part d'un endroit du corps et monte en tournant
	for i = 1, 18 do
		local ang, tour = i * 2.4, o.hasard(1.4, 2.6) * (if i % 2 == 0 then 1 else -1)
		local depart = Vector3.new(o.hasard(-0.9, 0.9), o.hasard(-2, 2.4), o.hasard(-0.5, 0.5))
		local loin, monte, retard, s = o.hasard(2.5, 6), o.hasard(3, 8), PART + o.hasard(0, 0.2), o.hasard(0.5, 0.95)
		for _, cote in { -1, 1 } do
			o.ajouter("Bloc", if i % 2 == 0 then C else C2, DUREE, o.fixe(CFrame.new(centre)), function(t: number, _: number): (CFrame, Vector3, number)
				local q = math.clamp((t - retard) / (DUREE - retard), 0, 1)
				local a = ang + tour * q * 2.2
				local r = loin * o.sortie(q)
				local ici = depart + Vector3.new(math.cos(a) * r, 1.1 + monte * q + math.sin(t * 7 + i) * 0.25, math.sin(a) * r)
				local taille = s * math.min(1, q * 8)
				return CFrame.new(ici) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0.5, 0, 0)
					* CFrame.Angles(0, 0, cote * (0.3 + 0.85 * math.sin(t * 19 + i * 1.3)))
					* CFrame.new(cote * taille * 0.42, 0, 0) * CFrame.Angles(0, cote * 0.6, 0), Vector3.new(math.max(0.05, taille), 0.04, math.max(0.05, taille * 0.62)), if q <= 0 then 1 else math.clamp((q - 0.75) / 0.25, 0, 1)
			end)
		end
	end
	o.anneau(o.fixe(haut(pieds + Vector3.new(0, 0.1, 0))), C, 0.6, 4.6, 0.16, 0.6, 24)
	o.flash(centre, C, 26, 6)
	local parti = false
	scene(PART + 0.35, morceaux, function(t: number, _: number, m: { Morceau })
		if t > PART and not parti then
			parti = true
			o.etoile(o.fixe(face), C2, 5, 9, 0.4, 0.35, 0.14)
			o.emettre("lumiere", haut(centre + Vector3.new(0, 1, 0)), 26, true)
			o.flash(centre, C2, 34, 8)
		end
		local monte = 1.1 * o.sortie(math.min(1, t / 0.6))
		local q = math.clamp((t - PART) / 0.3, 0, 1)
		for i, x in m do
			x.part.CFrame = CFrame.new(0, monte + q * (1 + i % 3), 0) * x.cf * CFrame.Angles(0, q * (i % 3 - 1) * 3, q * (i % 5 - 2))
			x.part.Size = x.taille * (1 - 0.9 * q)
			x.part.Transparency = q
		end
	end)
end

-- Affiche l'effet. `perso` peut manquer (déjà supprimé) : on joue quand même les lumières.
function Eliminations.jouer(effet: any, skin: string?, perso: Model?, position: Vector3)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	local centre = if racine then racine.Position else position
	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Include
	parametres.FilterDescendantsInstances = Lieux.solides()
	local sol = workspace:Raycast(centre, Vector3.new(0, -6, 0), parametres)
	local pieds = if sol then sol.Position else centre - Vector3.new(0, 3, 0)
	local def = Economie.cosmetique("elim", effet)
	local f = if typeof(effet) == "string" then EFFETS[if def then def.modele or effet else effet] else nil
	if f then
		f(perso, centre, pieds, if def and def.modele then def.couleur else nil)
		return
	end
	EffetsSkins.eliminer(skin, centre)
end

return Eliminations
