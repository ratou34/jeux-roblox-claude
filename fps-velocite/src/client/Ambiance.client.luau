--!strict
-- 🌧️ L'AMBIANCE DES ARÈNES (tout se passe sur l'écran du joueur : le serveur n'en sait rien)
--   * les ombres au pied des murs et des caisses : sans elles, tout a l'air posé sur le sol au lieu d'y tenir ;
--   * la pluie, la neige, les braises, le pollen autour de la caméra, et la brume au ras du sol ;
--   * le ciel des arènes de duel (Ciel.luau), ce qui y passe (Passants.luau), et les feux d'artifice du Nouvel An (Feux.luau) ;
--   * la poussière quand on retombe, les étincelles quand on glisse et quand on court sur un mur ;
--   * l'ombre ronde sous les personnages quand les vraies ombres sont éteintes (téléphone, qualité moyenne ou basse).
-- Selon la qualité (Reglages.niveau) : tout en haute, moins en moyenne ; sur un téléphone et en basse, seulement les ronds sous les pieds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Ciel = require(script.Parent.Ciel)
local Feux = require(script.Parent.Feux)
local Passants = require(script.Parent.Passants)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local V = Vector3.new
local rgb = Color3.fromRGB
local POINT = "rbxasset://textures/particles/sparkles_main.dds"
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local LOIN = CFrame.new(0, 9000, 0)

local dossier = Instance.new("Folder")
dossier.Name = "Ambiance"
dossier.Parent = workspace

local function invisible(nom: string, taille: Vector3): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = LOIN
	p.Parent = dossier
	return p
end

--------------------------------------------------------------------------------
-- L'arène où l'on est
--------------------------------------------------------------------------------

local function areneActuelle(): Instance?
	local id = joueur:GetAttribute("Duel") or joueur:GetAttribute("Regarde")
	if id then
		local duels = workspace:FindFirstChild("Duels")
		for _, a in if duels then duels:GetChildren() else {} do
			if a:GetAttribute("Duel") == id then
				return a
			end
		end
		return nil
	end
	return workspace:FindFirstChild("Arene")
end

--------------------------------------------------------------------------------
-- Les ombres au pied des murs : un dégradé noir posé au sol, du mur vers le vide
--------------------------------------------------------------------------------

local OMBRES_MAX = { [0] = 520, 220, 0 }
local MORCEAU = 14 -- studs : un long mur est coupé, pour s'arrêter devant une porte ou une marche
local DEGRADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.35, 0.72), NumberSequenceKeypoint.new(1, 1) })
local NOIR = ColorSequence.new(Color3.new(0, 0, 0))

local supportOmbres: Part? = nil
local tour = 0 -- change quand il faut tout refaire : l'ancienne construction s'arrête

local function ombre(support: Part, pied: Vector3, dehors: Vector3, largeur: number, longueur: number, seul: boolean)
	-- (un Beam s'étale le long de l'axe Y de ses attaches : ici il est donc couché sur le sol)
	local cote = V(-dehors.Z, 0, dehors.X)
	local repere = CFrame.fromMatrix(Vector3.zero, cote:Cross(-dehors), cote, -dehors)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = support, support
	a.CFrame = support.CFrame:ToObjectSpace(repere + pied)
	b.CFrame = support.CFrame:ToObjectSpace(repere + (pied + dehors * longueur))
	local o = Instance.new("Beam")
	o.Attachment0 = a
	o.Attachment1 = b
	o.Width0 = largeur
	o.Width1 = largeur + (if seul then longueur * 0.6 else 0)
	o.Segments = 4
	o.FaceCamera = false
	o.LightEmission = 0
	o.LightInfluence = 1
	o.Color = NOIR
	o.Transparency = DEGRADE
	o.ZOffset = 0.05
	o.Parent = a
end

local function poserOmbres(arene: Instance, max: number)
	tour += 1
	local moi = tour
	if supportOmbres then
		supportOmbres:Destroy()
		supportOmbres = nil
	end
	if max == 0 then
		return
	end
	local support = invisible("Ombres", Vector3.one)
	supportOmbres = support
	local filtre = RaycastParams.new()
	filtre.FilterType = Enum.RaycastFilterType.Include
	filtre.FilterDescendantsInstances = { arene }
	local nb, rayons = 0, 0
	local function sol(p: Vector3): Vector3?
		rayons += 1
		if rayons % 60 == 0 then
			task.wait() -- jamais d'à-coup, même sur une grande carte
		end
		local r = workspace:Raycast(p, V(0, -6, 0), filtre)
		return if r and r.Normal.Y > 0.98 then r.Position else nil
	end
	local blocs: { Part } = {}
	for _, d in arene:GetDescendants() do
		if d:IsA("Part") and d.CanCollide and d.CanQuery and d.Shape == Enum.PartType.Block then
			local t = d.Size
			if t.Y >= 3 and math.max(t.X, t.Z) >= 3 and d.CFrame.UpVector.Y > 0.999 then
				table.insert(blocs, d)
			end
		end
	end
	if blocs[1] then
		support.CFrame = CFrame.new(blocs[1].Position)
	end
	for _, p in blocs do
		local cf, t = p.CFrame, p.Size
		for i = 0, 3 do
			local surX = i < 2
			local sens = if i % 2 == 0 then 1 else -1
			local dehors = (if surX then cf.RightVector else cf.LookVector) * sens
			local leLong = if surX then cf.LookVector else cf.RightVector
			local epais, large = if surX then t.X else t.Z, if surX then t.Z else t.X
			if large < 2 then
				continue
			end
			local n = math.max(1, math.round(large / MORCEAU))
			local l = large / n
			for k = 1, n do
				local face = cf.Position + dehors * (epais / 2) + leLong * ((k - 0.5) * l - large / 2) - V(0, t.Y / 2 - 2.5, 0)
				local pres = sol(face + dehors * 0.4)
				if moi ~= tour or not support.Parent then
					return
				end
				-- le sol doit être au pied du bloc, et plat jusqu'au bout de l'ombre
				if pres and math.abs(pres.Y - (face.Y - 2.5)) < 1.6 then
					local bout = sol(V(face.X, face.Y, face.Z) + dehors * 3.4)
					local plat = bout ~= nil and math.abs(bout.Y - pres.Y) < 0.2
					ombre(support, V(face.X, pres.Y + 0.09, face.Z), dehors, l, if plat then 3.6 else 1.2, n == 1)
					nb += 1
					if nb >= max then
						return
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Le temps qu'il fait : les particules suivent la caméra, on en voit donc partout avec très peu
--------------------------------------------------------------------------------

type Temps = { rate: number, haut: number, reglages: { [string]: any }, couvert: boolean?, brume: Color3? }

local function chute(couleur: Color3, vitesse: number, taille: number, transparence: number, etire: number, lueur: number): { [string]: any }
	return {
		Texture = POINT, Lifetime = NumberRange.new(34 / vitesse), Speed = NumberRange.new(vitesse * 0.9, vitesse * 1.1),
		EmissionDirection = Enum.NormalId.Bottom, Size = NumberSequence.new(taille), Transparency = NumberSequence.new(transparence),
		Color = ColorSequence.new(couleur), LightEmission = lueur, Squash = NumberSequence.new(etire),
		Orientation = if etire > 0 then Enum.ParticleOrientation.VelocityParallel else Enum.ParticleOrientation.FacingCamera,
	}
end
local function flotte(couleur: Color3, taille: number, vitesse: number, lueur: number): { [string]: any }
	return {
		Texture = POINT, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(vitesse * 0.4, vitesse), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new(taille), Color = ColorSequence.new(couleur), LightEmission = lueur,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 1) }),
	}
end

-- (« couvert » : elle s'arrête quand il y a un toit au-dessus de la caméra)
local TEMPS: { [string]: Temps } = {
	Ruelle = { rate = 260, haut = 22, couvert = true, reglages = chute(rgb(176, 186, 255), 62, 0.3, 0.62, 2.6, 0.5), brume = rgb(150, 110, 210) },
	Terrasse = { rate = 26, haut = 0, reglages = flotte(rgb(255, 206, 150), 0.14, 1.6, 0.8) },
	Fournaise = { rate = 46, haut = -8, reglages = {
		Texture = POINT, Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(30, 30), Acceleration = V(1.5, 0.6, 0),
		Size = NumberSequence.new(0.26, 0), Color = ColorSequence.new(rgb(255, 196, 90), rgb(255, 50, 0)), LightEmission = 1, Transparency = NumberSequence.new(0, 0.7),
	}, brume = rgb(120, 70, 54) },
	Sas = { rate = 10, haut = 0, reglages = flotte(rgb(200, 220, 255), 0.09, 0.6, 0.5) },
	Sanctuaire = { rate = 34, haut = 0, reglages = flotte(rgb(236, 255, 170), 0.16, 1.4, 0.9), brume = rgb(196, 214, 190) },
	Crevasse = { rate = 90, haut = 20, couvert = true, reglages = chute(rgb(255, 255, 255), 7, 0.26, 0.2, 0, 0.3), brume = rgb(214, 230, 246) },
	Anneau = { rate = 10, haut = 0, reglages = flotte(rgb(206, 180, 255), 0.09, 0.6, 0.6) },
	Atrium = { rate = 22, haut = 0, reglages = flotte(rgb(255, 214, 150), 0.12, 0.9, 0.8) },
	Rebond = { rate = 26, haut = 0, reglages = flotte(rgb(255, 170, 214), 0.14, 1.6, 0.8) },
	Dedale = { rate = 30, haut = 0, reglages = flotte(rgb(255, 230, 160), 0.15, 1.2, 0.9), brume = rgb(206, 198, 160) },
	Fonderie = { rate = 40, haut = -8, reglages = {
		Texture = POINT, Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(30, 30), Acceleration = V(1.5, 0.6, 0),
		Size = NumberSequence.new(0.24, 0), Color = ColorSequence.new(rgb(255, 220, 120), rgb(255, 90, 0)), LightEmission = 1, Transparency = NumberSequence.new(0, 0.7),
	}, brume = rgb(130, 84, 60) },
	Arche = { rate = 80, haut = 20, couvert = true, reglages = chute(rgb(255, 255, 255), 6, 0.26, 0.2, 0, 0.3), brume = rgb(214, 230, 246) },
}
local PART = { [0] = 1, 0.4, 0 } -- selon la qualité

local zone = invisible("Temps", V(64, 1, 64))
local jet = Instance.new("ParticleEmitter")
jet.Enabled = false
jet.Parent = zone
local ras = invisible("Brume", V(80, 1, 80))
local brume = Instance.new("ParticleEmitter")
for cle, v in {
	Texture = FUMEE, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(80, 80), Size = NumberSequence.new(7, 12),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6), LightInfluence = 1, LightEmission = 0,
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.93), NumberSequenceKeypoint.new(1, 1) }),
} :: { [string]: any } do
	(brume :: any)[cle] = v
end
brume.Enabled = false
brume.Parent = ras

local temps: Temps? = nil
local solArene = 0

local function centreDe(arene: Instance): Vector3?
	local duels = ReplicatedStorage:FindFirstChild("Duels")
	local config = duels and duels:FindFirstChild(tostring(arene:GetAttribute("Duel")))
	local centre = config and config:GetAttribute("Centre")
	return if typeof(centre) == "Vector3" then centre else nil
end

local function changerTemps(arene: Instance?, niveau: number)
	local carte = if arene and arene.Name ~= "Arene" then arene:GetAttribute("Carte") else nil
	local part = PART[niveau]
	temps = if typeof(carte) == "string" and part > 0 and not Reglages.telephone() then TEMPS[carte] else nil
	jet:Clear()
	brume:Clear()
	local t = temps
	if not t then
		jet.Enabled = false
		brume.Enabled = false
		return
	end
	-- (d'une arène à l'autre, on remet d'abord ce que toutes ne règlent pas)
	jet.SpreadAngle = Vector2.zero
	jet.Acceleration = Vector3.zero
	jet.Squash = NumberSequence.new(0)
	jet.Orientation = Enum.ParticleOrientation.FacingCamera
	jet.EmissionDirection = Enum.NormalId.Top
	for cle, v in t.reglages do
		(jet :: any)[cle] = v
	end
	jet.Rate = t.rate * part
	jet.Enabled = true
	zone.Size = V(64, if t.haut == 0 then 24 else 1, 64)
	brume.Enabled = t.brume ~= nil and niveau == 0
	brume.Rate = 7
	if t.brume then
		brume.Color = ColorSequence.new(t.brume)
	end
	local centre = centreDe(arene :: Instance)
	solArene = if centre then centre.Y else 0
end

--------------------------------------------------------------------------------
-- Sous les personnages : l'ombre ronde, et la poussière quand on retombe
--------------------------------------------------------------------------------

type Pieds = { rond: Part?, coeur: Part?, chute: number, frotte: Part?, etincelles: ParticleEmitter? }
local pieds: { [Model]: Pieds } = {}
local rayonPieds = RaycastParams.new()
rayonPieds.FilterType = Enum.RaycastFilterType.Include

local function disque(rayon: number): Part
	local p = invisible("OmbreRonde", V(0.04, rayon * 2, rayon * 2))
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(0, 0, 0)
	return p
end

local pose = invisible("Poussiere", V(2.4, 0.2, 2.4))
local poussiere = Instance.new("ParticleEmitter")
for cle, v in {
	Texture = FUMEE, Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(85, 85), Drag = 5,
	Size = NumberSequence.new(0.7, 2.6), Rotation = NumberRange.new(0, 360), LightInfluence = 1, LightEmission = 0,
	Color = ColorSequence.new(rgb(206, 202, 196)), Transparency = NumberSequence.new(0.72, 1),
} :: { [string]: any } do
	(poussiere :: any)[cle] = v
end
poussiere.Enabled = false
poussiere.Parent = pose

local function enlever(perso: Model, p: Pieds)
	if p.rond then
		p.rond:Destroy()
	end
	if p.coeur then
		p.coeur:Destroy()
	end
	if p.frotte then
		p.frotte:Destroy()
	end
	pieds[perso] = nil
end

-- Ce qui frotte fait des étincelles : le sol en glissade, le mur en courant dessus. Elles partent vers l'arrière.
local VITE = 36 -- studs par seconde : au sol, plus vite que la course, il glisse
local PORTEE_MUR = 3.4
local function majFrottement(perso: Model, p: Pieds, racine: BasePart, permis: boolean)
	local v = racine.AssemblyLinearVelocity
	local plat = V(v.X, 0, v.Z)
	local moi = perso == joueur.Character
	local contact: Vector3? = nil
	local hors = Vector3.yAxis -- la direction qui s'éloigne de ce qui frotte
	if permis and plat.Magnitude > 20 then
		local sens = plat.Unit
		if (moi and Etat.mode == "Glissade") or (not moi and plat.Magnitude > VITE and math.abs(v.Y) < 8) then
			local sol = workspace:Raycast(racine.Position, V(0, -4.2, 0), rayonPieds)
			if sol then
				-- (les nôtres sont un peu devant : à la première personne, sinon, on ne les verrait jamais)
				contact, hors = sol.Position + sens * (if moi then 3.5 else -0.5), sol.Normal
			end
		elseif (moi and Etat.mode == "Mur") or (not moi and math.abs(v.Y) < 14) then
			local cote = sens:Cross(Vector3.yAxis)
			local libre = moi or workspace:Raycast(racine.Position, V(0, -5, 0), rayonPieds) == nil
			local cotes: { Vector3 } = if libre then { cote, -cote } else {}
			for _, c in cotes do
				local mur = workspace:Raycast(racine.Position, c * PORTEE_MUR, rayonPieds)
				if mur and math.abs(mur.Normal.Y) < 0.3 then
					contact, hors = mur.Position + V(0, -1.8, 0) + sens * (if moi then 4 else 0), mur.Normal
					break
				end
			end
		end
		if contact then
			local support = p.frotte
			if not support then
				local neuf = invisible("Frottement", V(0.3, 0.3, 0.3))
				local e = Instance.new("ParticleEmitter")
				for cle, valeur in {
					Texture = POINT, Lifetime = NumberRange.new(0.15, 0.38), Speed = NumberRange.new(10, 26), SpreadAngle = Vector2.new(22, 22), Drag = 2,
					Acceleration = V(0, -45, 0), Size = NumberSequence.new(0.22, 0), LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Front,
					Color = ColorSequence.new(rgb(255, 244, 214), rgb(255, 140, 40)), Transparency = NumberSequence.new(0, 0.6), Enabled = false,
				} :: { [string]: any } do
					(e :: any)[cle] = valeur
				end
				e.Parent = neuf
				p.frotte, p.etincelles = neuf, e
				support = neuf
			end
			local place = (contact :: Vector3) + hors * 0.15
			local vers = -sens + hors * 0.55
			;(support :: Part).CFrame = CFrame.lookAt(place, place + vers, if math.abs(vers.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
		end
	end
	local e = p.etincelles
	if e then
		local allume = contact ~= nil
		if allume then
			e.Rate = math.clamp(plat.Magnitude * 0.9, 24, 60)
		end
		if e.Enabled ~= allume then
			e.Enabled = allume
		end
	end
end

local function majPieds(niveau: number, oeil: Vector3)
	local ronds = niveau > 0 -- (en haute, les personnages ont une vraie ombre)
	local frottements = niveau < 2 and not Reglages.telephone()
	local vus: { [Model]: boolean } = {}
	for _, c in Combattants.dans(Combattants.vu(joueur)) do
		local perso = Combattants.personnage(c)
		local r = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not perso or not r or (r.Position - oeil).Magnitude > 160 then
			continue
		end
		vus[perso] = true
		local p = pieds[perso]
		if not p then
			local neuf: Pieds = { rond = nil, coeur = nil, chute = 0, frotte = nil, etincelles = nil }
			pieds[perso] = neuf
			p = neuf
		end
		local vy = r.AssemblyLinearVelocity.Y
		local sol = if ronds or vy < -20 or p.chute < -20 then workspace:Raycast(r.Position, V(0, -40, 0), rayonPieds) else nil
		local hauteur = if sol then r.Position.Y - sol.Position.Y else 100
		-- il retombe : un nuage, plus gros s'il tombait vite
		if p.chute < -34 and vy > -12 and hauteur < 4.5 and sol and niveau < 2 then
			pose.CFrame = CFrame.new(sol.Position + V(0, 0.2, 0))
			poussiere:Emit(math.clamp(math.floor(-p.chute / 9), 4, if niveau == 0 then 14 else 6))
		end
		p.chute = vy
		majFrottement(perso, p, r, frottements and (r.Position - oeil).Magnitude < 90)
		if not ronds then
			if p.rond then
				(p.rond :: Part):Destroy();
				(p.coeur :: Part):Destroy()
				p.rond, p.coeur = nil, nil
			end
			continue
		end
		if not p.rond then
			p.rond, p.coeur = disque(1.7), disque(1.1)
		end
		local rond, coeur = p.rond :: Part, p.coeur :: Part
		if sol and hauteur < 40 and sol.Normal.Y > 0.3 then
			local n = sol.Normal
			local cf = CFrame.lookAt(sol.Position + n * 0.05, sol.Position + n, if math.abs(n.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
			local pres = 1 - math.clamp((hauteur - 3) / 30, 0, 1) -- plus il est haut, plus elle est légère
			rond.CFrame = cf
			coeur.CFrame = cf + n * 0.03
			rond.Transparency = 1 - 0.24 * pres
			coeur.Transparency = 1 - 0.3 * pres
		else
			rond.CFrame, coeur.CFrame = LOIN, LOIN
		end
	end
	for perso, p in pieds do
		if not vus[perso] then
			enlever(perso, p)
		end
	end
end

--------------------------------------------------------------------------------

local derniere: Instance? = nil
local dernierNiveau = -1
local prochainTour, prochainToit = 0, 0
local feux: Feux.Ciel? = nil -- (au Nouvel An)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local niveau = Reglages.niveau()
	local oeil = camera.CFrame.Position
	if t >= prochainTour then
		prochainTour = t + 0.5
		local arene = areneActuelle()
		if arene ~= derniere or niveau ~= dernierNiveau then
			derniere, dernierNiveau = arene, niveau
			rayonPieds.FilterDescendantsInstances = if arene then { arene } else {}
			changerTemps(arene, niveau)
			local duel = if arene then ArenesDuel.liste[tostring(arene:GetAttribute("Carte"))] else nil
			Etat.accentArene = if duel then duel.accent else rgb(150, 190, 255)
			local fiche = if arene and arene.Name ~= "Arene" and niveau == 0 then ArenesDuel.liste[tostring(arene:GetAttribute("Carte"))] else nil
			Ciel.changer(if fiche then fiche.theme else nil, if arene and fiche then centreDe(arene) else nil)
			-- (les grandes cartes ont déjà leurs voitures, leurs navettes et leurs dirigeables)
			Passants.changer(if fiche and not Reglages.telephone() then fiche.theme else nil, if arene and fiche then centreDe(arene) else nil)
			if feux then
				feux.detruire()
				feux = nil
			end
			local milieu = if arene and fiche and not Reglages.telephone() and Feux.saison(os.time()) then centreDe(arene) else nil
			if milieu then
				feux = Feux.arene(milieu)
			end
			if arene then
				local a = arene
				task.spawn(function()
					poserOmbres(a, if Reglages.telephone() then 0 else OMBRES_MAX[niveau])
				end)
			else
				tour += 1
				if supportOmbres then
					supportOmbres:Destroy()
					supportOmbres = nil
				end
			end
		end
	end
	Ciel.avancer(t)
	if feux then
		feux.avancer(t)
	end
	if not Etat.menuOuvert or joueur:GetAttribute("Regarde") then
		Passants.avancer(t)
	end
	local ciel = temps
	if ciel then
		-- un peu devant la caméra : c'est là qu'on regarde
		local devant = camera.CFrame.LookVector * V(1, 0, 1)
		local ici = oeil + (if devant.Magnitude > 0.1 then devant.Unit * 18 else Vector3.zero)
		zone.CFrame = CFrame.new(ici + V(0, ciel.haut, 0))
		ras.CFrame = CFrame.new(ici.X, solArene + 1.5, ici.Z)
		if ciel.couvert and t >= prochainToit then
			prochainToit = t + 0.25
			jet.Enabled = workspace:Raycast(oeil, V(0, 45, 0), rayonPieds) == nil
		end
	end
	if not Etat.menuOuvert or joueur:GetAttribute("Regarde") then
		majPieds(niveau, oeil)
	else
		for perso, p in pieds do
			enlever(perso, p)
		end
	end
end)
