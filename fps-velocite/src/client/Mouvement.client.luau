--!strict
-- 🏃 LE MOUVEMENT : le cœur de VÉLOCITÉ
--
--   Maj        sprint
--   Espace     saut, double saut en l'air, saut mural pendant une course sur un mur
--   C / Ctrl   glissade quand on court (accroupi sinon) — on garde l'élan dans les pentes
--   Q          dash (2 charges) — touche « A » sur un clavier AZERTY (Roblox utilise la position physique)
--   E          grappin (encore E ou Espace pour lâcher)
--
-- Principe : au sol, l'humanoïde de Roblox marche normalement, mais sa vitesse suit
-- notre « élan » (qui diminue doucement). Dans les autres états (en l'air, glissade,
-- course murale, dash, grappin), une LinearVelocity prend le contrôle de la vitesse,
-- ce qui permet de garder son élan, d'accélérer en l'air (air strafe) et de ne pas
-- être freiné quand on lâche les touches.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Etat = require(script.Parent.Etat)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local C = Config.MOUVEMENT
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

joueur.CameraMode = Enum.CameraMode.LockFirstPerson

type Mode = "Sol" | "Air" | "Glissade" | "Mur" | "Dash" | "Grappin"

local humanoide: Humanoid? = nil
local racine: BasePart? = nil
local moteur: LinearVelocity? = nil

local mode: Mode = "Sol"
local elan = C.VITESSE_MARCHE
local sprint = false
local accroupi = false
local dernierAtterrissage = 0
local dernierSol = 0
local sautDepuisSol = false
local doubleSautDispo = true
local forcerAirJusqua = 0

-- glissade
local vGlissade = Vector3.zero
local dernierBonusGlissade = -10

-- course murale
local murNormale = Vector3.xAxis
local murDirection = Vector3.zAxis
local murInstance: Instance? = nil
local vitesseMur = 0
local vyMur = 0
local debutMur = 0
local finMur = -10
local dernierMur: Instance? = nil

-- dash
local vDash = Vector3.zero
local finDash = 0
local vitesseAvantDash = 0

-- grappin
local pointGrappin: Vector3? = nil
local debutGrappin = 0
local corde: Beam? = nil
local attacheCorde: Attachment? = nil

local prochainTrampoline = 0

local inclinaison = 0
local baisseCamera = 0

local function horizontal(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function regardPlat(): Vector3
	local r = horizontal(camera.CFrame.LookVector)
	return if r.Magnitude > 0.01 then r.Unit else Vector3.new(0, 0, -1)
end

local paramsDecor = RaycastParams.new()
paramsDecor.FilterType = Enum.RaycastFilterType.Include

local function majFiltre()
	local arene = workspace:FindFirstChild("Arene")
	paramsDecor.FilterDescendantsInstances = if arene then { arene } else {}
end

local function rayon(origine: Vector3, direction: Vector3): RaycastResult?
	return workspace:Raycast(origine, direction, paramsDecor)
end

-- Tourne le vecteur horizontal « v » vers « cible » d'au plus « angleMax » radians.
local function tournerVers(v: Vector3, cible: Vector3, angleMax: number): Vector3
	if v.Magnitude < 0.01 or cible.Magnitude < 0.01 then
		return v
	end
	local a, b = v.Unit, cible.Unit
	local angle = math.acos(math.clamp(a:Dot(b), -1, 1))
	if angle < 1e-4 then
		return v
	end
	local pas = math.min(angle, angleMax)
	local signe = if a:Cross(b).Y > 0 then 1 else -1
	local tourne: Vector3 = CFrame.fromAxisAngle(Vector3.yAxis, pas * signe):VectorToWorldSpace(v)
	return tourne
end

--------------------------------------------------------------------------------
-- Changement d'état : règle la LinearVelocity
--------------------------------------------------------------------------------

local function changerMode(nouveau: Mode)
	mode = nouveau
	Etat.mode = nouveau
	local m = moteur
	if not m then
		return
	end
	if nouveau == "Sol" then
		m.Enabled = false
	elseif nouveau == "Air" or nouveau == "Glissade" then
		m.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		m.Enabled = true
	else
		m.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		m.Enabled = true
	end
end

local function vitessePlane(v: Vector3)
	if moteur then
		moteur.PlaneVelocity = Vector2.new(v.X, v.Z)
	end
end

local function entrerAir(vh: Vector3)
	changerMode("Air")
	vitessePlane(vh)
end

--------------------------------------------------------------------------------
-- Grappin
--------------------------------------------------------------------------------

local function retirerCorde()
	if corde then
		corde:Destroy()
		corde = nil
	end
	if attacheCorde then
		attacheCorde:Destroy()
		attacheCorde = nil
	end
end

local function lacherGrappin(avecSaut: boolean)
	if not pointGrappin then
		return
	end
	pointGrappin = nil
	retirerCorde()
	Remotes.Grappin:FireServer(nil)
	Etat.grappinPretA = os.clock() + C.GRAPPIN_RECHARGE
	local r = racine
	if r then
		local v = r.AssemblyLinearVelocity
		if avecSaut then
			v = Vector3.new(v.X, math.max(v.Y, 0) + C.GRAPPIN_BONUS_SAUT, v.Z)
			r.AssemblyLinearVelocity = v
			forcerAirJusqua = os.clock() + 0.12
		end
		entrerAir(horizontal(v))
	end
end

local function lancerGrappin()
	local r = racine
	if not r then
		return
	end
	if pointGrappin then
		lacherGrappin(false)
		return
	end
	if os.clock() < Etat.grappinPretA then
		return
	end
	majFiltre()
	local resultat = rayon(camera.CFrame.Position, camera.CFrame.LookVector * C.GRAPPIN_PORTEE)
	if not resultat then
		return
	end
	pointGrappin = resultat.Position
	debutGrappin = os.clock()
	doubleSautDispo = true
	changerMode("Grappin")
	if moteur then
		moteur.VectorVelocity = r.AssemblyLinearVelocity
	end
	-- La corde (visible pour nous ; les autres la dessinent grâce au serveur)
	local a0 = r:FindFirstChild("AttacheCorde") :: Attachment?
	local a1 = Instance.new("Attachment")
	a1.WorldPosition = resultat.Position
	a1.Parent = workspace.Terrain
	attacheCorde = a1
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 0.15
	b.Width1 = 0.15
	b.FaceCamera = true
	b.LightEmission = 1
	b.Color = ColorSequence.new(Color3.fromRGB(255, 220, 40))
	b.Segments = 1
	b.Parent = a1
	corde = b
	Remotes.Grappin:FireServer(resultat.Position)
end

--------------------------------------------------------------------------------
-- Glissade
--------------------------------------------------------------------------------

local function tenterGlissade(): boolean
	local r = racine
	if not r or mode ~= "Sol" then
		return false
	end
	local vh = horizontal(r.AssemblyLinearVelocity)
	local vitesse = math.max(vh.Magnitude, if humanoide and humanoide.MoveDirection.Magnitude > 0.1 then elan else 0)
	if vitesse < C.GLISSADE_VITESSE_MIN then
		return false
	end
	local direction = if vh.Magnitude > 1 then vh.Unit else regardPlat()
	local t = os.clock()
	if t - dernierBonusGlissade > C.GLISSADE_RECHARGE_BONUS then
		vitesse += C.GLISSADE_BONUS
		dernierBonusGlissade = t
	end
	vGlissade = direction * math.min(vitesse, C.VITESSE_MAX)
	changerMode("Glissade")
	vitessePlane(vGlissade)
	return true
end

local function finirGlissade(auSol: boolean)
	elan = math.max(elan, vGlissade.Magnitude)
	if auSol then
		dernierAtterrissage = os.clock()
		changerMode("Sol")
	else
		entrerAir(vGlissade)
	end
end

local function majGlissade(dt: number, auSol: boolean)
	local r = racine
	if not r then
		return
	end
	if not auSol then
		finirGlissade(false)
		return
	end
	local sol = rayon(r.Position, Vector3.new(0, -5, 0))
	local acceleration = Vector3.zero
	local plat = true
	if sol then
		local g = Vector3.new(0, -workspace.Gravity, 0)
		local tangente = g - sol.Normal * g:Dot(sol.Normal)
		acceleration = horizontal(tangente) * C.GLISSADE_PENTE
		plat = sol.Normal.Y > 0.985
	end
	local vitesse = vGlissade.Magnitude
	local direction = if vitesse > 0.01 then vGlissade.Unit else regardPlat()
	local descend = acceleration.Magnitude > 1 and acceleration:Dot(direction) > 0
	if not descend then
		vitesse = math.max(0, vitesse - C.GLISSADE_FROTTEMENT * dt)
	end
	vGlissade = direction * vitesse + acceleration * dt
	vGlissade = tournerVers(vGlissade, regardPlat(), C.GLISSADE_PILOTAGE * dt)
	if vGlissade.Magnitude > C.VITESSE_MAX then
		vGlissade = vGlissade.Unit * C.VITESSE_MAX
	end
	-- bloqué par un mur ?
	local reelle = horizontal(r.AssemblyLinearVelocity).Magnitude
	if reelle < vGlissade.Magnitude * 0.3 and vGlissade.Magnitude > 15 then
		vGlissade = vGlissade.Unit * reelle
	end
	vitessePlane(vGlissade)
	if (vGlissade.Magnitude < C.GLISSADE_FIN and plat) or not accroupi then
		finirGlissade(true)
	end
end

--------------------------------------------------------------------------------
-- Course murale
--------------------------------------------------------------------------------

local function chercherMur(r: BasePart): RaycastResult?
	local droite = horizontal(r.CFrame.RightVector)
	if droite.Magnitude < 0.01 then
		return nil
	end
	droite = droite.Unit
	for _, cote in { droite, -droite } do
		local res = rayon(r.Position, cote * C.MUR_DISTANCE)
		if res and math.abs(res.Normal.Y) < 0.25 then
			return res
		end
	end
	return nil
end

local function tenterMur(vh: Vector3, souhait: Vector3)
	local r = racine
	if not r or souhait.Magnitude < 0.1 or vh.Magnitude < C.MUR_VITESSE_MIN * 0.6 then
		return
	end
	-- pas trop près du sol
	if rayon(r.Position, Vector3.new(0, -4.5, 0)) then
		return
	end
	local res = chercherMur(r)
	if not res then
		return
	end
	local t = os.clock()
	if res.Instance == dernierMur and t - finMur < C.MUR_DELAI_MEME_MUR then
		return
	end
	local normale = horizontal(res.Normal).Unit
	local long = normale:Cross(Vector3.yAxis)
	if long:Dot(vh) < 0 then
		long = -long
	end
	if long:Dot(vh) < 8 then
		return -- on fonce droit dans le mur : pas de course murale
	end
	murNormale = normale
	murDirection = long
	murInstance = res.Instance
	vitesseMur = math.max(vh.Magnitude, C.MUR_VITESSE_MIN)
	vyMur = math.clamp(r.AssemblyLinearVelocity.Y * 0.5, 2, 14)
	debutMur = t
	doubleSautDispo = true
	-- mur à droite => la caméra penche à gauche
	Etat.coteMur = if normale:Dot(r.CFrame.RightVector) < 0 then 1 else -1
	changerMode("Mur")
	if moteur then
		moteur.VectorVelocity = murDirection * vitesseMur + Vector3.new(0, vyMur, 0)
	end
end

local function quitterMur()
	finMur = os.clock()
	dernierMur = murInstance
	Etat.coteMur = 0
	local r = racine
	if r then
		local v = murDirection * vitesseMur
		r.AssemblyLinearVelocity = Vector3.new(v.X, vyMur, v.Z)
	end
	entrerAir(murDirection * vitesseMur)
end

local function sautMural()
	local r = racine
	if not r then
		return
	end
	local horizontalSaut = murDirection * vitesseMur + murNormale * C.MUR_SAUT_ECART
	local regard = regardPlat()
	if regard:Dot(murNormale) > 0.2 then
		-- on regarde loin du mur : on saute plutôt là où on regarde
		horizontalSaut = horizontalSaut * 0.5 + regard * horizontalSaut.Magnitude * 0.5
	end
	quitterMur()
	r.AssemblyLinearVelocity = Vector3.new(horizontalSaut.X, C.MUR_SAUT_HAUT, horizontalSaut.Z)
	vitessePlane(horizontalSaut)
	forcerAirJusqua = os.clock() + 0.1
	doubleSautDispo = true
end

local function majMur(dt: number, souhait: Vector3, auSol: boolean)
	local r = racine
	if not r then
		return
	end
	local t = os.clock()
	local res = rayon(r.Position, -murNormale * (C.MUR_DISTANCE + 1))
	if auSol or not res or math.abs(res.Normal.Y) > 0.25 or t - debutMur > C.MUR_DUREE_MAX or souhait.Magnitude < 0.1 then
		quitterMur()
		return
	end
	-- on suit le mur (utile si l'on passe d'un panneau à l'autre)
	local normale = horizontal(res.Normal).Unit
	local long = normale:Cross(Vector3.yAxis)
	if long:Dot(murDirection) < 0 then
		long = -long
	end
	murNormale, murDirection, murInstance = normale, long, res.Instance
	vyMur -= workspace.Gravity * C.MUR_GRAVITE * dt
	vitesseMur = math.max(C.MUR_VITESSE_MIN, vitesseMur - 3 * dt)
	if moteur then
		moteur.VectorVelocity = murDirection * vitesseMur + Vector3.new(0, vyMur, 0) - murNormale * 2
	end
end

--------------------------------------------------------------------------------
-- Dash
--------------------------------------------------------------------------------

local function tenterDash()
	local r, h = racine, humanoide
	if not r or not h or Etat.chargesDash < 1 or mode == "Dash" then
		return
	end
	if mode == "Mur" then
		quitterMur()
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	local souhait = h.MoveDirection
	local direction = if souhait.Magnitude > 0.1 then horizontal(souhait).Unit else regardPlat()
	vitesseAvantDash = horizontal(r.AssemblyLinearVelocity).Magnitude
	vDash = direction * C.DASH_VITESSE
	local t = os.clock()
	if Etat.chargesDash >= Etat.chargesDashMax then
		Etat.prochaineChargeDash = t + C.DASH_RECHARGE
	end
	Etat.chargesDash -= 1
	Etat.dernierDash = t
	finDash = t + C.DASH_DUREE
	changerMode("Dash")
	if moteur then
		moteur.VectorVelocity = vDash
	end
end

local function finirDash(auSol: boolean)
	local r = racine
	if not r then
		return
	end
	local sortie = vDash.Unit * math.max(vitesseAvantDash, C.DASH_SORTIE)
	r.AssemblyLinearVelocity = Vector3.new(sortie.X, 0, sortie.Z)
	elan = math.max(elan, sortie.Magnitude)
	if auSol then
		dernierAtterrissage = os.clock()
		changerMode("Sol")
	else
		entrerAir(sortie)
	end
end

--------------------------------------------------------------------------------
-- Sauts
--------------------------------------------------------------------------------

local function surSaut()
	local r, h = racine, humanoide
	if not r or not h or h.Health <= 0 then
		return
	end
	local t = os.clock()
	if mode == "Mur" then
		sautMural()
	elseif mode == "Grappin" then
		lacherGrappin(true)
	elseif mode == "Glissade" then
		-- saut glissé : l'humanoïde saute tout seul, on garde la vitesse de la glissade
		forcerAirJusqua = t + 0.15
		sautDepuisSol = true
		dernierSol = t
		finirGlissade(false)
	elseif mode == "Sol" then
		sautDepuisSol = true
		dernierSol = t
	elseif mode == "Air" then
		local v = r.AssemblyLinearVelocity
		local vh = horizontal(v)
		if not sautDepuisSol and t - dernierSol < C.TEMPS_COYOTE then
			-- saut « coyote » : on vient juste de quitter un rebord
			sautDepuisSol = true
			r.AssemblyLinearVelocity = Vector3.new(vh.X, math.sqrt(2 * workspace.Gravity * C.HAUTEUR_SAUT), vh.Z)
		elseif doubleSautDispo then
			doubleSautDispo = false
			local souhait = h.MoveDirection
			if souhait.Magnitude > 0.1 then
				-- le double saut réoriente l'élan dans la direction voulue
				vh = horizontal(souhait).Unit * math.max(vh.Magnitude, C.VITESSE_SPRINT)
			end
			r.AssemblyLinearVelocity = Vector3.new(vh.X, C.DOUBLE_SAUT_VITESSE, vh.Z)
			vitessePlane(vh)
			forcerAirJusqua = t + 0.08
		end
	end
end

--------------------------------------------------------------------------------
-- Trampolines et souffle des explosions
--------------------------------------------------------------------------------

local function verifierTrampoline()
	local r = racine
	local t = os.clock()
	if not r or t < prochainTrampoline then
		return
	end
	local res = rayon(r.Position, Vector3.new(0, -4.5, 0))
	if not res then
		return
	end
	local modele = res.Instance:FindFirstAncestorWhichIsA("Model")
	if not modele or not CollectionService:HasTag(modele, "Trampoline") then
		return
	end
	local saut = (modele:GetAttribute("Saut") or 100) :: number
	local poussee = (modele:GetAttribute("Poussee") or 0) :: number
	local direction = horizontal(modele:GetPivot().LookVector)
	direction = if direction.Magnitude > 0.01 then direction.Unit else Vector3.zero
	if mode == "Mur" then
		quitterMur()
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	local vh = horizontal(r.AssemblyLinearVelocity) * 0.5 + direction * poussee
	r.AssemblyLinearVelocity = Vector3.new(vh.X, saut, vh.Z)
	entrerAir(vh)
	forcerAirJusqua = t + 0.25
	prochainTrampoline = t + 0.5
	doubleSautDispo = true
	sautDepuisSol = true
	Etat.dernierTrampoline = t
end

Remotes.Souffle.OnClientEvent:Connect(function(impulsion: Vector3)
	local r = racine
	if not r or typeof(impulsion) ~= "Vector3" then
		return
	end
	if mode == "Mur" then
		quitterMur()
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	local v = r.AssemblyLinearVelocity
	local nv = v + impulsion
	if impulsion.Y > 0 then
		nv = Vector3.new(nv.X, math.max(v.Y, 0) + impulsion.Y, nv.Z)
	end
	r.AssemblyLinearVelocity = nv
	entrerAir(horizontal(nv))
	forcerAirJusqua = os.clock() + 0.15
	sautDepuisSol = true
end)

--------------------------------------------------------------------------------
-- Boucle principale (avant chaque pas de la physique)
--------------------------------------------------------------------------------

local function majSol(dt: number, souhait: Vector3)
	local h = humanoide
	if not h then
		return
	end
	local base = if accroupi then C.VITESSE_ACCROUPI elseif sprint then C.VITESSE_SPRINT else C.VITESSE_MARCHE
	if accroupi or souhait.Magnitude < 0.1 then
		elan = base
	elseif os.clock() - dernierAtterrissage > C.DELAI_BHOP then
		elan = math.max(base, elan - C.PERTE_ELAN_SOL * dt)
	end
	elan = math.min(elan, C.VITESSE_MAX)
	h.WalkSpeed = math.max(base, elan)
end

local function majAir(dt: number, vh: Vector3, souhait: Vector3)
	local vAir = vh
	if souhait.Magnitude > 0.1 then
		local dir = horizontal(souhait).Unit
		local cible = C.VITESSE_AIR_CIBLE
		local actuelle = vAir:Dot(dir)
		local ajout = cible - actuelle
		if ajout > 0 then
			vAir += dir * math.min(C.ACCEL_AIR * cible * dt, ajout)
		end
		if vAir.Magnitude > cible and vAir.Unit:Dot(dir) > -0.3 then
			vAir = tournerVers(vAir, dir, C.CONTROLE_AIR * dt)
		end
	else
		vAir *= (1 - C.FROTTEMENT_AIR * dt)
	end
	if vAir.Magnitude > C.VITESSE_MAX then
		vAir = vAir.Unit * C.VITESSE_MAX
	end
	vitessePlane(vAir)
end

local function atterrir(vh: Vector3)
	elan = math.max(C.VITESSE_MARCHE, math.min(vh.Magnitude, C.VITESSE_MAX))
	dernierAtterrissage = os.clock()
	doubleSautDispo = true
	sautDepuisSol = false
	dernierMur = nil
	changerMode("Sol")
	if accroupi then
		tenterGlissade()
	end
end

local function majGrappin(dt: number, souhait: Vector3)
	local r = racine
	local point = pointGrappin
	if not r or not point then
		return
	end
	local vers = point - r.Position
	if vers.Magnitude < 5 or os.clock() - debutGrappin > C.GRAPPIN_DUREE_MAX then
		lacherGrappin(false)
		return
	end
	local v = r.AssemblyLinearVelocity
	v += vers.Unit * C.GRAPPIN_ACCEL * dt
	v += horizontal(souhait) * 45 * dt
	v += Vector3.new(0, -workspace.Gravity * 0.3 * dt, 0)
	if v.Magnitude > C.GRAPPIN_VITESSE_MAX then
		v = v.Unit * C.GRAPPIN_VITESSE_MAX
	end
	if moteur then
		moteur.VectorVelocity = v
	end
end

local function etape(dt: number)
	local h, r = humanoide, racine
	if not h or not r or h.Health <= 0 then
		return
	end
	local t = os.clock()
	local auSol = h.FloorMaterial ~= Enum.Material.Air and t >= forcerAirJusqua
	local v = r.AssemblyLinearVelocity
	local vh = horizontal(v)
	local souhait = h.MoveDirection
	if moteur then
		-- assez de force pour diriger le personnage, sans le faire traverser les murs
		moteur.MaxForce = math.max(r.AssemblyMass, 1) * 6000
	end

	-- recharge des dashs
	if Etat.chargesDash < Etat.chargesDashMax and t >= Etat.prochaineChargeDash then
		Etat.chargesDash += 1
		Etat.prochaineChargeDash = t + C.DASH_RECHARGE
	end

	verifierTrampoline()

	if mode == "Dash" then
		if t >= finDash then
			finirDash(auSol)
		end
	elseif mode == "Grappin" then
		majGrappin(dt, souhait)
	elseif mode == "Mur" then
		majMur(dt, souhait, auSol)
	elseif mode == "Glissade" then
		majGlissade(dt, auSol)
	elseif auSol then
		if mode ~= "Sol" then
			atterrir(vh)
		end
		if mode == "Sol" then
			dernierSol = t
			majSol(dt, souhait)
		end
	else
		if mode ~= "Air" then
			entrerAir(vh)
		end
		majAir(dt, vh, souhait)
		tenterMur(vh, souhait)
	end

	Etat.vitesse = horizontal(r.AssemblyLinearVelocity).Magnitude
end

--------------------------------------------------------------------------------
-- Caméra : champ de vision selon la vitesse, inclinaison, baisse en glissade
--------------------------------------------------------------------------------

local function majCamera(dt: number)
	local h = humanoide
	local lissage = 1 - math.exp(-10 * dt)
	local t = os.clock()
	local bonus = math.clamp((Etat.vitesse - C.VITESSE_MARCHE) / (C.VITESSE_MAX * 0.55), 0, 1) * C.FOV_BONUS_MAX
	if t - Etat.dernierDash < 0.25 then
		bonus += 8
	end
	local fov = Etat.zoomFov or (C.FOV_BASE + bonus)
	camera.FieldOfView += (fov - camera.FieldOfView) * (if Etat.zoomFov then 1 - math.exp(-18 * dt) else lissage)

	local cibleInclinaison = if mode == "Mur" then Etat.coteMur * C.INCLINAISON_MUR elseif mode == "Glissade" then 3 else 0
	inclinaison += (cibleInclinaison - inclinaison) * lissage
	local secousse = Etat.secousse
	Etat.secousse = secousse * math.exp(-16 * dt)
	camera.CFrame = camera.CFrame
		* CFrame.Angles(math.rad(secousse.X), math.rad(secousse.Y), math.rad(inclinaison))

	local cibleBaisse = if mode == "Glissade" or (accroupi and mode == "Sol") then C.BAISSE_CAMERA_GLISSADE else 0
	baisseCamera += (cibleBaisse - baisseCamera) * (1 - math.exp(-14 * dt))
	if h then
		h.CameraOffset = Vector3.new(0, -baisseCamera, 0)
	end
end

--------------------------------------------------------------------------------
-- Touches
--------------------------------------------------------------------------------

local function action(nom: string, etatEntree: Enum.UserInputState, _entree: InputObject): Enum.ContextActionResult
	local debut = etatEntree == Enum.UserInputState.Begin
	local fin = etatEntree == Enum.UserInputState.End or etatEntree == Enum.UserInputState.Cancel
	if nom == "VelociteSaut" then
		if debut then
			surSaut()
		end
		return Enum.ContextActionResult.Pass -- l'humanoïde doit aussi recevoir le saut
	elseif nom == "VelociteSprint" then
		sprint = debut or (not fin and sprint)
	elseif nom == "VelociteGlisser" then
		if debut then
			accroupi = true
			tenterGlissade()
		elseif fin then
			accroupi = false
		end
	elseif nom == "VelociteDash" then
		if debut then
			tenterDash()
		end
	elseif nom == "VelociteGrappin" then
		if debut then
			lancerGrappin()
		end
	end
	return Enum.ContextActionResult.Sink
end

local PRIORITE = Enum.ContextActionPriority.High.Value
ContextActionService:BindActionAtPriority("VelociteSaut", action, false, PRIORITE, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
ContextActionService:BindActionAtPriority("VelociteSprint", action, false, PRIORITE, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:BindActionAtPriority("VelociteGlisser", action, true, PRIORITE, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
ContextActionService:BindActionAtPriority("VelociteDash", action, true, PRIORITE, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)
ContextActionService:BindActionAtPriority("VelociteGrappin", action, true, PRIORITE, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
ContextActionService:SetTitle("VelociteGlisser", "Glisse")
ContextActionService:SetTitle("VelociteDash", "Dash")
ContextActionService:SetTitle("VelociteGrappin", "Grappin")

-- Sur mobile, le bouton de saut passe par JumpRequest.
local UserInputService = game:GetService("UserInputService")
local dernierJumpRequest = 0
UserInputService.JumpRequest:Connect(function()
	if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then
		return
	end
	local t = os.clock()
	if t - dernierJumpRequest > 0.25 then
		dernierJumpRequest = t
		surSaut()
	end
end)

--------------------------------------------------------------------------------
-- Personnage
--------------------------------------------------------------------------------

local function surPersonnage(perso: Model)
	local h = perso:WaitForChild("Humanoid") :: Humanoid
	local r = perso:WaitForChild("HumanoidRootPart") :: BasePart
	retirerCorde()
	pointGrappin = nil
	h.UseJumpPower = false
	h.JumpHeight = C.HAUTEUR_SAUT
	h.WalkSpeed = C.VITESSE_MARCHE
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)

	local attache = Instance.new("Attachment")
	attache.Name = "AttacheMouvement"
	attache.Parent = r
	local attacheCordeLocale = Instance.new("Attachment")
	attacheCordeLocale.Name = "AttacheCorde"
	attacheCordeLocale.Position = Vector3.new(-0.8, 0.6, -0.6)
	attacheCordeLocale.Parent = r

	local lv = Instance.new("LinearVelocity")
	lv.Name = "MoteurMouvement"
	lv.Attachment0 = attache
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	lv.MaxForce = math.max(r.AssemblyMass, 1) * 6000
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.Enabled = false
	lv.Parent = r

	humanoide, racine, moteur = h, r, lv
	mode = "Sol"
	Etat.mode = "Sol"
	elan = C.VITESSE_MARCHE
	Etat.chargesDash = C.DASH_CHARGES
	Etat.chargesDashMax = C.DASH_CHARGES
	Etat.grappinPretA = 0
	Etat.coteMur = 0
	doubleSautDispo = true
	majFiltre()

	h.Died:Once(function()
		retirerCorde()
		if pointGrappin then
			pointGrappin = nil
			Remotes.Grappin:FireServer(nil)
		end
		lv.Enabled = false
		humanoide, racine, moteur = nil, nil, nil
	end)
end

joueur.CharacterAdded:Connect(surPersonnage)
if joueur.Character then
	task.spawn(surPersonnage, joueur.Character)
end

RunService.PreSimulation:Connect(etape)
RunService:BindToRenderStep("VelociteCamera", Enum.RenderPriority.Camera.Value + 1, majCamera)
