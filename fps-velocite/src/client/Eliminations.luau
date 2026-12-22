--!strict
-- 💥 LES EFFETS D'ÉLIMINATION
-- Quand quelqu'un est éliminé, son corps disparaît selon l'effet équipé par son adversaire
-- (cosmétique « elim » de la boutique). Sans cosmétique, c'est une explosion aux couleurs du skin de l'arme.
-- Le corps affiché est une copie locale : les vrais morceaux sont seulement cachés.

local RunService = game:GetService("RunService")

local Lieux = require(game:GetService("ReplicatedStorage").Shared.Lieux)
local EffetsSkins = require(script.Parent.EffetsSkins)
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
		if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "HumanoidRootPart" and #morceaux < 40 then
			local estArme = d:FindFirstAncestor("ArmeVisible") ~= nil
			if not estArme then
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

local EFFETS: { [string]: (perso: Model?, centre: Vector3, pieds: Vector3) -> () } = {}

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

function EFFETS.Foudre(perso, centre, pieds)
	local C = rgb(120, 190, 255)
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

-- Affiche l'effet. `perso` peut manquer (déjà supprimé) : on joue quand même les lumières.
function Eliminations.jouer(effet: any, skin: string?, perso: Model?, position: Vector3)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	local centre = if racine then racine.Position else position
	local parametres = RaycastParams.new()
	parametres.FilterType = Enum.RaycastFilterType.Include
	parametres.FilterDescendantsInstances = Lieux.solides()
	local sol = workspace:Raycast(centre, Vector3.new(0, -6, 0), parametres)
	local pieds = if sol then sol.Position else centre - Vector3.new(0, 3, 0)
	local f = if typeof(effet) == "string" then EFFETS[effet] else nil
	if f then
		f(perso, centre, pieds)
		return
	end
	EffetsSkins.eliminer(skin, centre)
end

return Eliminations
