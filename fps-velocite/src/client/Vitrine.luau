--!strict
-- 💎 LA VITRINE : une vraie petite scène 3D, loin au-dessus de la carte, où l'on admire les armes
-- (avec leur aura), les effets d'élimination, les traînées, les cordes, et où s'ouvrent les coffres.
-- L'interface (arsenal, boutique, coffres) est dessinée par-dessus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Auras = require(script.Parent.Auras)
local Coffres3D = require(script.Parent.Coffres3D)
local Eclairage = require(script.Parent.Eclairage)
local EffetsSkins = require(script.Parent.EffetsSkins)
local EffetsVisuels = require(script.Parent.EffetsVisuels)
local Eliminations = require(script.Parent.Eliminations)
local Reglages = require(script.Parent.Reglages)
local Tenue = require(script.Parent.Tenue)
local VilleAccueil = require(script.Parent.VilleAccueil)

local Vitrine = {}

local ORIGINE = Vector3.new(0, 1600, 0)
local HAUT_ARME = ORIGINE + Vector3.new(0, 4.2, 0)
local rgb = Color3.fromRGB
local M = Enum.Material
local o = EffetsSkins.outils
local camera = workspace.CurrentCamera

Vitrine.active = false

--------------------------------------------------------------------------------
-- Le décor (construit la première fois qu'on en a besoin)
--------------------------------------------------------------------------------

local scene: Model? = nil
local neons: { BasePart } = {}
local lampes: { Light } = {}
local poussiere: ParticleEmitter? = nil
local mur: { BasePart } = {} -- le fond du studio
local MUR = rgb(62, 65, 72)
local couleurMur: Color3? = nil -- celle qu'il a déjà
local couleurVoulue, couleurActuelle = rgb(0, 200, 255), rgb(0, 200, 255)

local function part(parent: Instance, forme: Enum.PartType, taille: Vector3, cf: CFrame, couleur: Color3, materiau: Enum.Material, transparence: number?): Part
	local p = Instance.new("Part")
	p.Shape = forme
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau
	p.Transparency = transparence or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local COUCHE = CFrame.Angles(0, 0, math.rad(90)) -- un cylindre posé à plat

local function construire()
	if scene then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Vitrine"
	scene = m
	local C = CFrame.new(ORIGINE)
	local noir, gris = rgb(26, 28, 31), rgb(44, 47, 52)
	local B, Cy = Enum.PartType.Block, Enum.PartType.Cylinder
	-- la pièce : une boîte noire, pour ne voir ni le ciel ni la carte
	for _, f in {
		{ Vector3.new(130, 2, 130), Vector3.new(0, -4, 0) },
		{ Vector3.new(130, 2, 130), Vector3.new(0, 46, 0) },
		{ Vector3.new(130, 52, 2), Vector3.new(0, 21, -64) },
		{ Vector3.new(130, 52, 2), Vector3.new(0, 21, 64) },
		{ Vector3.new(2, 52, 130), Vector3.new(-64, 21, 0) },
		{ Vector3.new(2, 52, 130), Vector3.new(64, 21, 0) },
	} do
		part(m, B, f[1], C + f[2], rgb(5, 6, 10), M.SmoothPlastic)
	end
	-- le plateau : un disque sobre, avec un fin anneau de la couleur de la rareté
	part(m, Cy, Vector3.new(0.5, 30, 30), (C + Vector3.new(0, -0.25, 0)) * COUCHE, noir, M.SmoothPlastic).Reflectance = 0.06
	part(m, Cy, Vector3.new(0.6, 12, 12), (C + Vector3.new(0, 0.3, 0)) * COUCHE, gris, M.SmoothPlastic)
	table.insert(neons, part(m, Cy, Vector3.new(0.06, 12.1, 12.1), (C + Vector3.new(0, 0.24, 0)) * COUCHE, couleurActuelle, M.Neon))
	-- le fond de studio : un grand mur courbe et mat, éclairé par derrière l'objet
	for k = -8, 8 do
		table.insert(mur, part(m, B, Vector3.new(6.2, 40, 0.8), C * CFrame.Angles(0, math.rad(k * 12.5), 0) * CFrame.new(0, 16, -27), MUR, M.SmoothPlastic))
	end
	-- lumières : une principale, deux de contour et un projecteur au-dessus
	local function lampe(position: Vector3, couleur: Color3, force: number, portee: number, teintee: boolean)
		local support = part(m, B, Vector3.one * 0.2, C + position, noir, M.SmoothPlastic, 1)
		local l = Instance.new("PointLight")
		l.Color = couleur
		l.Brightness = force
		l.Range = portee
		l.Shadows = false
		l.Parent = support
		if teintee then
			table.insert(lampes, l)
		end
	end
	-- devant : du blanc, pour qu'on voie les vraies couleurs de l'arme ; derrière : la couleur de la rareté
	lampe(Vector3.new(4, 9, 9), rgb(255, 246, 234), 2.1, 26, false)
	lampe(Vector3.new(-6, 6, 8), rgb(214, 224, 255), 1.3, 24, false)
	lampe(Vector3.new(1, 1.5, 9), rgb(255, 255, 255), 0.5, 18, false)
	lampe(Vector3.new(-6, 6, -5), couleurActuelle, 1, 14, true)
	lampe(Vector3.new(6, 5, -5), couleurActuelle, 1, 14, true)
	for _, x in { -13, 0, 13 } do -- le fond : clair au milieu, plus sombre vers les bords
		lampe(Vector3.new(x, 7, -17), rgb(226, 232, 244), if x == 0 then 0.8 else 0.4, 26, false)
	end
	local plafond = part(m, B, Vector3.new(3, 0.4, 3), C + Vector3.new(0, 18, 1), noir, M.Metal)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 46
	spot.Range = 30
	spot.Brightness = 1.8
	spot.Color = rgb(255, 250, 240)
	spot.Shadows = true
	spot.Parent = plafond
	-- poussière dans la lumière
	local boite = part(m, B, Vector3.new(16, 9, 12), C + Vector3.new(0, 5, 0), noir, M.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Size = NumberSequence.new(0.07)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(4, 7)
	e.Speed = NumberRange.new(0.1, 0.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 14
	e.LightEmission = 1
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Parent = boite
	poussiere = e
end

function Vitrine.couleur(c: Color3)
	couleurVoulue = c
end

--------------------------------------------------------------------------------
-- Ce qui est exposé
--------------------------------------------------------------------------------

type Exposition = { maj: (t: number, dt: number) -> (), detruire: () -> (), essayer: (() -> ())? }
local expo: Exposition? = nil
local numeroExpo = 0 -- change à chaque nouvel objet
local distanceVoulue, distance = 7, 7
local viseeVoulue, visee = HAUT_ARME, HAUT_ARME
local lacet, tangage = 0, 0 -- rotation donnée à la souris
local elanLacet = 0
local zoom = 1

-- L'accueil a une ville derrière lui, à la place du mur du studio (pas sur téléphone ni en qualité Basse)
local ville: VilleAccueil.Ville? = nil
local villeVisible = false
local villeVoulue = false
local prochainEssai = 0 -- (ses modèles arrivent parfois après le menu)
local flou: DepthOfFieldEffect? = nil
local function montrerVille(oui: boolean)
	villeVoulue = oui
	oui = oui and scene ~= nil and Reglages.niveau() <= 1 and not Reglages.telephone()
	if oui and not ville then
		ville = VilleAccueil.creer(ORIGINE)
	end
	local v = ville
	oui = oui and v ~= nil
	if oui == villeVisible then
		return
	end
	villeVisible = oui
	if v then
		v.dossier.Parent = if oui then scene else nil
	end
	for _, p in mur do
		p.Transparency = if oui then 1 else 0
	end
	if not flou then -- (l'arrière-plan flou, comme sur une photo : le personnage ressort)
		local f = Instance.new("DepthOfFieldEffect")
		f.Name = "FlouVitrine"
		f.FocusDistance, f.InFocusRadius = 12.5, 7
		f.NearIntensity, f.FarIntensity = 0, 0.45
		f.Parent = camera
		flou = f
	end
	(flou :: DepthOfFieldEffect).Enabled = oui
end

local function remplacer(nouvelle: Exposition?, dist: number, cible: Vector3, accueil: boolean?)
	montrerVille(accueil == true)
	if expo then
		expo.detruire()
	end
	expo = nouvelle
	numeroExpo += 1
	distanceVoulue, viseeVoulue = dist, cible
end

function Vitrine.vider()
	remplacer(nil, 9, HAUT_ARME)
end

-- Une arme et son aura
function Vitrine.arme(nomArme: string, skin: string, arrivee: number?, accueil: boolean?)
	construire()
	local modele = Assembleur.construire(nomArme, { ancre = true, collisions = false, skin = skin })
	modele.Parent = scene
	local racine = modele.PrimaryPart :: BasePart
	local boite = Auras.mesurer(modele, modele:GetPivot())
	local pieces: { BasePart } = {}
	for _, p in modele:GetDescendants() do
		if p:IsA("MeshPart") then
			table.insert(pieces, p)
		end
	end
	local aura: Auras.Aura? = nil
	if Reglages.valeurs.auras and Auras.existe(skin) then
		aura = Auras.creer(skin, boite, { reduit = Reglages.reduits(), pieces = pieces, racine = modele:GetPivot() })
	end
	local bouche = Assembleur.point(nomArme, "Bouche") or Vector3.new(0, 0.3, -2.4)
	local debut = os.clock() - (if arrivee then 0 else 10)
	local dernierTir = -10
	local fort = EffetsSkins.force(nomArme)
	Vitrine.couleur((EffetsSkins.couleurs(skin)))
	remplacer({
		maj = function(t: number)
			local q = o.sortie(math.clamp((t - debut) / (arrivee or 1), 0, 1))
			local cf = CFrame.new(HAUT_ARME + Vector3.new(0, math.sin(t * 1.3) * 0.12 - (1 - q) * 2.6, 0))
				* CFrame.Angles(tangage, 0, 0)
				* CFrame.Angles(0, math.rad(90) + lacet + math.sin(t * 0.45) * 0.38 + (1 - q) * 7, 0)
				* CFrame.Angles(math.rad(4), 0, 0)
				* EffetsSkins.mouvement(skin, t - dernierTir, fort, 1)
				* CFrame.new(-boite.centre)
			modele:PivotTo(cf)
			if aura then
				aura:maj(racine.CFrame, q)
			end
		end,
		detruire = function()
			if aura then
				aura:detruire()
			end
			modele:Destroy()
		end,
		essayer = function()
			dernierTir = os.clock()
			EffetsSkins.tir(skin, nomArme, function()
				return if racine.Parent then racine.CFrame * CFrame.new(bouche) else nil
			end, "vitrine", 1)
			if aura then
				aura:tir()
			end
			Sons.jouer(string.lower(nomArme) .. "_tir", { vitesse = EffetsSkins.hauteurSon(skin), groupe = "Interface" })
			-- la balle finit dans le mur du fond ou sur le côté
			local depart = (racine.CFrame * CFrame.new(bouche)).Position
			local fin = depart + racine.CFrame.LookVector * 9
			EffetsSkins.balle(skin, nomArme, depart, fin)
			EffetsSkins.impact(skin, nomArme, fin, -racine.CFrame.LookVector)
		end,
	}, if nomArme == "Comete" or nomArme == "Aiguille" then 8 else 7, HAUT_ARME, accueil)
end

--------------------------------------------------------------------------------
-- L'accueil : le joueur lui-même, avec ses habits, l'arme et son aura en main
--------------------------------------------------------------------------------

local REPOS, TIENT = "rbxassetid://507766388", "rbxassetid://507768375" -- les poses normales de Roblox (R15) : debout, un outil en main
local PRISE = CFrame.new(0, 0, 0.15):Inverse() -- comme en jeu (server/Combat.luau)
local avatar: Model? = nil
local avatarDemande = false
local quandAvatar: (() -> ())? = nil

-- Son avatar est téléchargé une seule fois ; s'il ne vient pas, l'accueil montre l'arme seule
local function demanderAvatar()
	if avatarDemande then
		return
	end
	avatarDemande = true
	task.spawn(function()
		local ok, m: any = pcall(function(): any
			local P = Players :: any
			local desc = P:GetHumanoidDescriptionFromUserId(Players.LocalPlayer.UserId)
			return P:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not m then
			return
		end
		local modele = m :: Model
		local racine = modele:FindFirstChild("HumanoidRootPart")
		local hum = modele:FindFirstChildOfClass("Humanoid")
		if not racine or not racine:IsA("BasePart") or not hum or not modele:FindFirstChild("Head") or not modele:FindFirstChild("RightHand") then
			modele:Destroy()
			return
		end
		modele.Name = "Avatar"
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.EvaluateStateMachine = false
		for _, d in modele:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			end
		end
		racine.Anchored = true
		avatar = modele
		if quandAvatar then
			quandAvatar()
		end
	end)
end

function Vitrine.combattant(nomArme: string, skin: string, arrivee: number?)
	local m = avatar
	if not m then
		Vitrine.arme(nomArme, skin, arrivee, true)
		local numero = numeroExpo
		quandAvatar = function() -- le voilà : il prend l'arme, si on la regarde encore
			if numero == numeroExpo and Vitrine.active then
				Vitrine.combattant(nomArme, skin, 0.45)
			end
		end
		demanderAvatar()
		return
	end
	construire()
	remplacer(nil, 12.3, viseeVoulue, true) -- (l'avatar est peut-être déjà exposé : on le reprend)
	m.Parent = scene
	local corps, hum = m:FindFirstChild("HumanoidRootPart") :: BasePart, m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local tete, main = m:FindFirstChild("Head") :: BasePart, m:FindFirstChild("RightHand") :: BasePart
	local attache = main:FindFirstChild("RightGripAttachment")
	local prise = (if attache and attache:IsA("Attachment") then attache.CFrame else CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)) * PRISE
	local pieds = ORIGINE + Vector3.new(1.3, 0.6 + hum.HipHeight + corps.Size.Y / 2, 0)
	m:PivotTo(CFrame.new(pieds) * CFrame.Angles(0, math.pi - 0.46, 0)) -- (tout le corps, tout de suite)
	local pistes: { AnimationTrack } = {}
	pcall(function()
		local animateur = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animateur.Parent = hum
		for _, id in { REPOS, TIENT } do
			local a = Instance.new("Animation")
			a.AnimationId = id
			local piste = (animateur :: Animator):LoadAnimation(a)
			piste.Looped = true
			piste.Priority = if id == TIENT then Enum.AnimationPriority.Action else Enum.AnimationPriority.Idle
			piste:Play(0)
			table.insert(pistes, piste)
		end
	end)

	-- l'arme est soudée à la main : elle suit tous ses mouvements
	local modele = Assembleur.construire(nomArme, { ancre = false, collisions = false, skin = skin })
	local racine = modele.PrimaryPart :: BasePart
	local boite = Auras.mesurer(modele, modele:GetPivot())
	modele:PivotTo(main.CFrame * prise)
	modele.Parent = scene
	local soudure = Instance.new("Weld")
	soudure.Part0, soudure.Part1, soudure.C0 = main, racine, prise
	soudure.Parent = racine
	-- à deux mains, en travers de la poitrine (juste après l'animation de Roblox)
	local tenue = Tenue.creer(m, nomArme, prise, Assembleur.point(nomArme, "MainGauche") or Vector3.new(0, 0, -1.3), true)
	local tenir: RBXScriptConnection? = nil
	if tenue then
		tenir = RunService.PreSimulation:Connect(function()
			Tenue.appliquer(tenue)
		end)
	end
	local pieces: { BasePart } = {}
	for _, p in modele:GetDescendants() do
		if p:IsA("MeshPart") then
			table.insert(pieces, p)
		end
	end
	local aura: Auras.Aura? = nil
	if Reglages.valeurs.auras and Auras.existe(skin) then
		aura = Auras.creer(skin, boite, { reduit = Reglages.reduits(), pieces = pieces, racine = modele:GetPivot() })
	end
	Vitrine.couleur((EffetsSkins.couleurs(skin)))
	local debut = os.clock()
	local haut = tete.Position.Y + tete.Size.Y / 2
	remplacer({
		maj = function(t: number)
			local q = o.sortie(math.clamp((t - debut) / (arrivee or 0.01), 0, 1))
			corps.CFrame = CFrame.new(pieds) * CFrame.Angles(0, math.pi - 0.46 + lacet + math.sin(t * 0.4) * 0.1 + (1 - q) * 1.2, 0)
			if aura then
				aura:maj(racine.CFrame, q)
			end
		end,
		detruire = function()
			if aura then
				aura:detruire()
			end
			modele:Destroy()
			for _, piste in pistes do
				piste:Stop(0)
			end
			if tenir and tenue then
				tenir:Disconnect()
				Tenue.lacher(tenue)
			end
			m.Parent = nil
		end,
	}, 12.3, Vector3.new(ORIGINE.X, haut - 2.05, ORIGINE.Z), true)
end

--------------------------------------------------------------------------------
-- Le mannequin (pour les éliminations et les traînées)
--------------------------------------------------------------------------------

type Membre = { part: Part, base: CFrame, sorte: string }

local function mannequin(): (Model, { Membre }, Part)
	local m = Instance.new("Model")
	m.Name = "Mannequin"
	local membres: { Membre } = {}
	local corps, armure = rgb(196, 202, 214), rgb(40, 46, 62)
	local function ajout(taille: Vector3, cf: CFrame, couleur: Color3, sorte: string, materiau: Enum.Material?, forme: Enum.PartType?)
		local p = part(m, forme or Enum.PartType.Block, taille, cf, couleur, materiau or M.SmoothPlastic)
		table.insert(membres, { part = p, base = cf, sorte = sorte })
		return p
	end
	local racine = part(m, Enum.PartType.Block, Vector3.new(2, 2, 1), CFrame.identity, corps, M.SmoothPlastic, 1)
	racine.Name = "HumanoidRootPart"
	ajout(Vector3.new(1.05, 1.15, 1.05), CFrame.new(0, 1.65, 0), corps, "Tete")
	ajout(Vector3.new(0.9, 0.3, 0.2), CFrame.new(0, 1.72, -0.5), rgb(255, 80, 90), "Tete", M.Neon)
	ajout(Vector3.new(1.8, 1.3, 0.95), CFrame.new(0, 0.4, 0), corps, "Torse")
	ajout(Vector3.new(1.5, 0.8, 1.1), CFrame.new(0, 0.55, 0), armure, "Torse", M.Metal)
	ajout(Vector3.new(1.6, 0.6, 0.9), CFrame.new(0, -0.55, 0), armure, "Torse", M.Metal)
	for _, c in { -1, 1 } do
		local bras, jambe = if c < 0 then "BrasG" else "BrasD", if c < 0 then "JambeG" else "JambeD"
		ajout(Vector3.new(0.7, 1.9, 0.75), CFrame.new(c * 1.28, 0.1, 0), corps, bras)
		ajout(Vector3.new(0.85, 0.5, 0.95), CFrame.new(c * 1.32, 0.85, 0), armure, bras, M.Metal)
		ajout(Vector3.new(0.8, 2.1, 0.85), CFrame.new(c * 0.46, -1.95, 0), corps, jambe)
		ajout(Vector3.new(0.88, 0.5, 1.05), CFrame.new(c * 0.46, -2.75, -0.08), armure, jambe, M.Metal)
	end
	m.PrimaryPart = racine
	m.Parent = scene
	return m, membres, racine
end

local function poserMannequin(membres: { Membre }, racine: Part, cf: CFrame, phase: number, course: number)
	racine.CFrame = cf
	for _, x in membres do
		local cadre = cf
		if x.sorte == "BrasG" or x.sorte == "JambeD" then
			local haut = if x.sorte == "BrasG" then CFrame.new(-1.28, 0.9, 0) else CFrame.new(0.46, -0.9, 0)
			cadre = cf * haut * CFrame.Angles(math.sin(phase) * course, 0, 0) * haut:Inverse()
		elseif x.sorte == "BrasD" or x.sorte == "JambeG" then
			local haut = if x.sorte == "BrasD" then CFrame.new(1.28, 0.9, 0) else CFrame.new(-0.46, -0.9, 0)
			cadre = cf * haut * CFrame.Angles(-math.sin(phase) * course, 0, 0) * haut:Inverse()
		end
		x.part.CFrame = cadre * x.base
	end
end

local PIEDS = ORIGINE + Vector3.new(0, 0.8 + 3, 0)

function Vitrine.elimination(cle: string)
	construire()
	local def = Economie.cosmetique("elim", cle)
	Vitrine.couleur(if def then def.couleur else rgb(0, 200, 255))
	local m: Model? = nil
	local prochain = os.clock() + 1.1
	local revient = 0
	local membres: { Membre } = {}
	local racine: Part? = nil
	local function nouveau(t: number)
		if m then
			m:Destroy()
		end
		m, membres, racine = mannequin()
		revient = t
		prochain = t + 1.6
	end
	nouveau(os.clock())
	local joue = false
	remplacer({
		maj = function(t: number)
			local r = racine
			if not joue and r then
				local q = o.sortie(math.clamp((t - revient) / 0.35, 0, 1))
				poserMannequin(membres, r, CFrame.new(PIEDS + Vector3.new(0, (1 - q) * 5, 0)) * CFrame.Angles(0, math.pi + lacet + math.sin(t * 0.6) * 0.3, 0), t * 2, 0.06)
				if t >= prochain and m then
					joue = true
					prochain = t + 3
					Eliminations.jouer(cle, nil, m, r.Position)
					Sons.jouer("elimination", { groupe = "Interface", volume = 0.6 })
				end
			elseif joue and t >= prochain then
				joue = false
				nouveau(t)
			end
		end,
		detruire = function()
			if m then
				m:Destroy()
			end
		end,
		essayer = function()
			prochain = 0
		end,
	}, 13, PIEDS + Vector3.new(0, 0.6, 0))
end

function Vitrine.trainee(cle: string)
	construire()
	local def = Economie.cosmetique("trainee", cle)
	Vitrine.couleur(if def then def.couleur else rgb(0, 200, 255))
	local m, membres, racine = mannequin()
	local effet = EffetsVisuels.trainee(cle, racine)
	if effet then
		effet:regler(1)
	end
	remplacer({
		maj = function(t: number)
			local ang = -t * 3.4 + lacet
			local bas = PIEDS + Vector3.new(0, -0.8, 0)
			local p = bas + Vector3.new(math.cos(ang) * 6.4, 0, math.sin(ang) * 5)
			local q = bas + Vector3.new(math.cos(ang - 0.05) * 6.4, 0, math.sin(ang - 0.05) * 5)
			poserMannequin(membres, racine, CFrame.lookAt(p, q) * CFrame.Angles(math.rad(-14), 0, math.rad(-12)), t * 17, 0.95)
		end,
		detruire = function()
			if effet then
				effet:detruire()
			end
			m:Destroy()
		end,
	}, 17, PIEDS)
end

function Vitrine.corde(cle: string)
	construire()
	local def = Economie.cosmetique("corde", cle)
	Vitrine.couleur(if def then def.couleur else rgb(255, 214, 70))
	local m = Instance.new("Model")
	m.Name = "Corde"
	m.Parent = scene
	local lanceur = part(m, Enum.PartType.Block, Vector3.new(1.1, 0.5, 0.5), CFrame.identity, rgb(50, 56, 74), M.Metal)
	local canon = part(m, Enum.PartType.Cylinder, Vector3.new(0.5, 0.36, 0.36), CFrame.identity, rgb(255, 214, 70), M.Neon)
	local crochet = part(m, Enum.PartType.Block, Vector3.one * 0.85, CFrame.identity, rgb(255, 214, 70), M.Neon, 0.1)
	local socle = part(m, Enum.PartType.Block, Vector3.new(0.4, 1.7, 1.7), CFrame.identity, rgb(40, 44, 60), M.Metal)
	local depart, bout = Instance.new("Attachment"), Instance.new("Attachment")
	depart.Position = Vector3.new(0.5, 0, 0)
	depart.Parent = canon
	bout.Parent = crochet
	local corde = EffetsVisuels.corde(cle, depart, bout)
	local lance = os.clock()
	remplacer({
		maj = function(t: number)
			local centre = CFrame.new(HAUT_ARME) * CFrame.Angles(0, lacet + math.sin(t * 0.5) * 0.25, 0)
			local q = o.sortie(math.clamp((t - lance) / 0.35, 0, 1))
			lanceur.CFrame = centre * CFrame.new(-3.6, -0.7 + math.sin(t * 1.4) * 0.1, 0) * CFrame.Angles(0, 0, 0.2)
			canon.CFrame = lanceur.CFrame * CFrame.new(0.75, 0, 0)
			socle.CFrame = centre * CFrame.new(3.75, 0.8, 0)
			crochet.CFrame = canon.CFrame:Lerp(centre * CFrame.new(3.4, 0.8, 0), q) * CFrame.Angles(t, t * 0.7, 0)
			corde.mou = (1 - q) * 2.5 + 0.12 + 0.12 * math.sin(t * 2.2)
			if t - lance > 4 then
				lance = t
				Sons.jouer("grappin_tir", { groupe = "Interface", volume = 0.5 })
			end
		end,
		detruire = function()
			corde:detruire()
			m:Destroy()
		end,
		essayer = function()
			lance = os.clock()
			Sons.jouer("grappin_tir", { groupe = "Interface" })
		end,
	}, 10.5, HAUT_ARME)
end

-- N'importe quel objet de la boutique
function Vitrine.objet(objet: Economie.Objet, arrivee: number?)
	if objet.type == "skin" and objet.arme then
		Vitrine.arme(objet.arme, objet.cle, arrivee)
	elseif objet.type == "elim" then
		Vitrine.elimination(objet.cle)
	elseif objet.type == "trainee" then
		Vitrine.trainee(objet.cle)
	else
		Vitrine.corde(objet.cle)
	end
end

function Vitrine.essayer()
	if expo and expo.essayer then
		expo.essayer()
	end
end

--------------------------------------------------------------------------------
-- Les coffres
--------------------------------------------------------------------------------

local SOL_COFFRE = ORIGINE + Vector3.new(0, 0.82, 0)
local VISEE_COFFRE = ORIGINE + Vector3.new(0, 2.7, 0)

function Vitrine.coffre(id: string)
	construire()
	local def = Economie.coffre(id)
	local coffre = Coffres3D.creer(id)
	coffre.modele.Parent = scene
	Vitrine.couleur(if def then def.couleur else rgb(0, 200, 255))
	local debut = os.clock()
	remplacer({
		maj = function(t: number)
			local q = math.clamp((t - debut) / 0.4, 0, 1)
			local haut = (1 - q * q) * 4
			local pese = if q >= 1 then math.exp(-7 * (t - debut - 0.4)) * math.sin((t - debut - 0.4) * 30) * 0.08 else 0
			coffre:poser(CFrame.new(SOL_COFFRE + Vector3.new(0, haut + pese, 0)) * CFrame.Angles(0, lacet + math.sin(t * 0.6) * 0.32, 0), 0)
			coffre:allumer(Color3.new(1, 1, 1), 0.25 + 0.25 * math.sin(t * 2.5))
		end,
		detruire = function()
			coffre.modele:Destroy()
		end,
	}, 11.5, VISEE_COFFRE - Vector3.new(0, 1.1, 0))
end

local ouverture = 0 -- numéro de l'ouverture en cours
local presser = false

-- Accélère l'ouverture en cours
function Vitrine.passer()
	presser = true
end

-- L'animation complète. `fin` est appelé quand l'objet est révélé.
function Vitrine.ouvrirCoffre(id: string, objet: Economie.Objet, fin: () -> ())
	construire()
	ouverture += 1
	presser = false
	local rarete = Economie.rarete(objet.rarete)
	local coffre = Coffres3D.creer(id)
	coffre.modele.Parent = scene
	local charge = 1.15 + 0.32 * rarete.ordre -- plus c'est rare, plus le suspense dure
	local CHUTE = 0.35
	local OUVRE = CHUTE + charge
	local FIN = OUVRE + 1.15
	local debut = os.clock()
	local avance, avant = 0, debut
	local pose, eclate, etape = false, false, 0
	local capsule: { Part } = {}
	local lueur = part(scene :: Model, Enum.PartType.Cylinder, Vector3.new(16, 0.2, 0.2), CFrame.new(SOL_COFFRE + Vector3.new(0, 9, 0)) * COUCHE, rarete.couleur, M.Neon, 1)
	local lampe = Instance.new("PointLight")
	lampe.Range = 22
	lampe.Brightness = 0
	lampe.Parent = lueur
	local jeton = ouverture
	local termine = false
	local haut = CFrame.lookAt(SOL_COFFRE, SOL_COFFRE + Vector3.yAxis, Vector3.xAxis)

	-- la couleur monte de rareté en rareté jusqu'à la vraie
	local function couleurCharge(p: number): (Color3, number)
		local n = math.clamp(math.floor(p * rarete.ordre * 1.12) + 1, 1, rarete.ordre)
		return Economie.rarete(Economie.ORDRE_RARETES[n]).couleur, n
	end

	Vitrine.couleur(Economie.rarete("Commun").couleur)
	lacet = 0
	remplacer({
		maj = function(t: number)
			avance += (t - avant) * (if presser and avance < OUVRE then 5 else 1)
			avant = t
			local s = avance
			local tremble, ouvert, enfonce = 0, 0, 0
			if s < CHUTE then
				local q = s / CHUTE
				enfonce = 7 * (1 - q * q)
			else
				if not pose then
					pose = true
					Sons.jouer("frappe_sol", { groupe = "Interface", volume = 0.8 })
					o.anneau(o.fixe(haut), rgb(220, 230, 255), 1.4, 6, 0.18, 0.4, 20)
				end
				local p = math.clamp((s - CHUTE) / charge, 0, 1)
				local couleur, n = couleurCharge(p)
				if s < OUVRE then
					tremble = p * p
					if n ~= etape then
						etape = n
						Sons.jouer("compte", { groupe = "Interface", vitesse = 0.8 + 0.16 * n })
						o.anneau(o.fixe(haut), couleur, 1.8, 3.2 + n * 0.5, 0.12, 0.45, 20)
						o.emettre("lumiere", haut, 8 + n * 3, true)
						Vitrine.couleur(couleur)
					end
					coffre:allumer(couleur, 0.4 + 0.6 * math.abs(math.sin(s * (6 + 14 * p))))
					lampe.Color, lampe.Brightness = couleur, p * 3
				else
					local q = math.clamp((s - OUVRE) / 0.4, 0, 1)
					ouvert = 1 + 2.2 * (q - 1) ^ 3 + 1.2 * (q - 1) ^ 2 -- dépasse un peu puis revient
					if not eclate then
						eclate = true
						coffre:allumer(rarete.couleur, 1)
						Sons.jouer("explosion", { groupe = "Interface", vitesse = 1.25, volume = 0.45 })
						Sons.jouer(if rarete.ordre >= 4 then "partie_fin" else "serie", { groupe = "Interface" })
						local milieu = SOL_COFFRE + Vector3.new(0, 1.6, 0)
						o.coeur(o.fixe(CFrame.new(milieu)), rgb(255, 255, 255), 5, 0.2, 0.1)
						for k = 0, math.min(rarete.ordre, 4) do
							o.anneau(o.fixe(haut), rarete.couleur, 1.5, 6 + k * 2.2, 0.2, 0.5 + k * 0.12, 24)
						end
						o.eclats(CFrame.lookAt(milieu, milieu + Vector3.yAxis, Vector3.xAxis), { rarete.couleur, rgb(255, 255, 255), objet.couleur }, 14 + rarete.ordre * 8, 0.3, 16, 1.2, 1)
						o.emettre("paillettes", haut + Vector3.new(0, 1.5, 0), 15 + rarete.ordre * 10, true)
						if rarete.ordre >= 4 then
							o.etoile(o.fixe(CFrame.lookAt(HAUT_ARME - Vector3.new(0, 0, 2), camera.CFrame.Position)), rarete.couleur, 5, 14, 0.9, 1.1, 0.4)
							o.emettre("etoiles", haut + Vector3.new(0, 3, 0), 40, true)
						end
						-- une capsule de lumière monte du coffre
						table.insert(capsule, part(scene :: Model, Enum.PartType.Ball, Vector3.one, CFrame.new(milieu), objet.couleur, M.Neon))
						table.insert(capsule, part(scene :: Model, Enum.PartType.Ball, Vector3.one, CFrame.new(milieu), rarete.couleur, M.ForceField, 0.2))
					end
					local r = math.clamp((s - OUVRE) / 0.9, 0, 1)
					lueur.Color = rarete.couleur
					lueur.Transparency = 0.45 + 0.5 * r
					lueur.Size = Vector3.new(16, 2.6 * (1 - 0.6 * r), 2.6 * (1 - 0.6 * r))
					lampe.Color, lampe.Brightness = rarete.couleur, 3.5 * (1 - r * 0.6)
					enfonce = -4.2 * math.clamp((s - OUVRE - 0.55) / 0.6, 0, 1) ^ 2
					for i, c in capsule do
						c.CFrame = CFrame.new(SOL_COFFRE + Vector3.new(0, 1.2, 0)):Lerp(CFrame.new(HAUT_ARME), o.sortie(r))
						c.Size = Vector3.one * (0.4 + r * 0.9) * (if i == 1 then 0.62 else 1 + 0.12 * math.sin(s * 20))
					end
				end
			end
			local secoue = CFrame.new(math.sin(s * 71) * 0.07 * tremble, math.abs(math.sin(s * 37)) * 0.12 * tremble, 0) * CFrame.Angles(math.sin(s * 53) * 0.05 * tremble, math.sin(s * 47) * 0.05 * tremble, math.sin(s * 61) * 0.06 * tremble)
			coffre:poser(CFrame.new(SOL_COFFRE + Vector3.new(0, enfonce, 0)) * secoue, ouvert)
			distanceVoulue = 10.8 - tremble * 2.2 + (if s > OUVRE then 0.6 else 0)
			if s >= FIN and not termine then
				termine = true
				task.defer(function()
					if ouverture ~= jeton or not Vitrine.active then
						return
					end
					Vitrine.objet(objet, 0.8)
					o.coeur(o.fixe(CFrame.new(HAUT_ARME)), objet.couleur, 3, 0.25, 0.2)
					o.anneau(o.fixe(CFrame.new(HAUT_ARME)), rarete.couleur, 1, 7, 0.2, 0.5, 24)
					Vitrine.couleur(rarete.couleur)
					fin()
				end)
			end
		end,
		detruire = function()
			coffre.modele:Destroy()
			lueur:Destroy()
			for _, c in capsule do
				c:Destroy()
			end
		end,
	}, 9.5, VISEE_COFFRE)
end

--------------------------------------------------------------------------------
-- La caméra, la souris et la mise à jour
--------------------------------------------------------------------------------

function Vitrine.ouvrir()
	if Vitrine.active then
		return
	end
	construire()
	Vitrine.active = true
	Eclairage.studio(true)
	if scene then
		scene.Parent = workspace
	end
	lacet, tangage, elanLacet, zoom = 0, 0, 0, 1
	distance, visee = distanceVoulue * Vitrine.recul + 3, viseeVoulue
end

function Vitrine.fermer()
	if not Vitrine.active then
		return
	end
	Vitrine.active = false
	Eclairage.studio(false)
	ouverture += 1
	remplacer(nil, 9, HAUT_ARME)
	if scene then
		scene.Parent = nil
	end
	local perso = Players.LocalPlayer.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	camera.CameraType = Enum.CameraType.Custom
	if h then
		camera.CameraSubject = h
	end
end

local tire: Vector2? = nil
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if Vitrine.active and not pris and (e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch) then
		tire = Vector2.new(e.Position.X, e.Position.Y)
	end
end)
UserInputService.InputChanged:Connect(function(e: InputObject, pris: boolean)
	if not Vitrine.active then
		return
	end
	local avant = tire
	if avant and (e.UserInputType == Enum.UserInputType.MouseMovement or e.UserInputType == Enum.UserInputType.Touch) then
		local ici = Vector2.new(e.Position.X, e.Position.Y)
		local d = ici - avant
		tire = ici
		lacet += d.X * 0.008
		elanLacet = d.X * 0.008 * 30
		tangage = math.clamp(tangage + d.Y * 0.005, -0.9, 0.9)
	elseif e.UserInputType == Enum.UserInputType.MouseWheel and not pris then
		zoom = math.clamp(zoom - e.Position.Z * 0.08, 0.55, 1.5)
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
		tire = nil
	end
end)

-- L'interface décale l'objet quand des panneaux cachent un côté de l'écran (-1 à 1)
Vitrine.decalage = 0
local decalage = 0
-- … et le remonte quand un panneau cache le bas (0 : au milieu ; remis à 0 à chaque page)
Vitrine.hauteur = 0
local hauteur = 0
Vitrine.recul = 1 -- plus de 1 : la caméra se met plus loin (1 à chaque page)

RunService:BindToRenderStep("HookshotVitrine", Enum.RenderPriority.Camera.Value + 3, function(dt: number)
	if not Vitrine.active then
		return
	end
	local t = os.clock()
	if not tire then
		lacet += elanLacet * dt
		elanLacet *= math.exp(-3 * dt)
		tangage *= math.exp(-1.2 * dt)
	end
	-- couleurs de la pièce
	couleurActuelle = couleurActuelle:Lerp(couleurVoulue, 1 - math.exp(-5 * dt))
	for _, n in neons do
		n.Color = couleurActuelle
	end
	for _, l in lampes do
		l.Color = couleurActuelle
	end
	-- le fond prend sa teinte derrière l'objet, de moins en moins vers les bords
	local deja = couleurMur
	if not villeVisible and (not deja or math.abs(deja.R - couleurActuelle.R) + math.abs(deja.G - couleurActuelle.G) + math.abs(deja.B - couleurActuelle.B) > 0.01) then
		couleurMur = couleurActuelle
		for i, p in mur do
			local loin = math.abs(i - 9) / 5
			p.Color = MUR:Lerp(couleurActuelle, 0.42 * math.max(0, 1 - loin) ^ 1.3)
		end
	end
	if poussiere then
		poussiere.Color = ColorSequence.new(couleurActuelle)
	end
	if expo then
		expo.maj(t, dt)
	end
	if ville and villeVisible then
		ville.maj(t)
	elseif villeVoulue and not ville and t > prochainEssai then
		prochainEssai = t + 1
		montrerVille(true)
	end
	-- caméra
	local k = 1 - math.exp(-6 * dt)
	distance += (distanceVoulue * zoom * Vitrine.recul - distance) * k
	visee = visee:Lerp(viseeVoulue, k)
	decalage += (Vitrine.decalage - decalage) * k
	hauteur += (Vitrine.hauteur - hauteur) * k
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 42
	local cote = decalage * distance * 0.4
	local oeil = visee + Vector3.new(math.sin(t * 0.25) * 0.25, 0.9 + distance * 0.06 + math.sin(t * 0.33) * 0.12, distance)
	camera.CFrame = CFrame.lookAt(oeil, visee) * CFrame.new(cote, -hauteur * distance, 0)
end)

return Vitrine
