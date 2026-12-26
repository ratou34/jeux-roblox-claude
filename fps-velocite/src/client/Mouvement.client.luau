--!strict
-- 🏃 LE MOUVEMENT : le cœur de HOOKSHOT
--
--   ZQSD / WASD  se déplacer (sprint automatique en avançant, Maj pour forcer le sprint)
--   Espace       saut · double saut en l'air · saut mural · lâcher le grappin avec un bond
--                (garder Espace enfoncé = sauts enchaînés à chaque atterrissage)
--   C / Ctrl     glissade en courant · en l'air : frappe au sol (on plonge puis on glisse)
--   Q            dash (2 charges) — touche « A » sur un clavier AZERTY
--   E            grappin (les points jaunes proches du viseur sont accrochés tout seuls)
--   Automatique  course sur les murs (longer un mur en l'air), escalade des rebords
--
-- Principe : une seule vitesse horizontale « vh » est gardée d'un état à l'autre (sol, air,
-- glissade, mur, dash, grappin, escalade) : on ne perd jamais son élan en changeant d'état.
-- Une LinearVelocity impose cette vitesse au personnage ; l'humanoïde de Roblox s'occupe
-- seulement de la verticale (gravité, marches, pentes) et des animations.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Style = require(ReplicatedStorage.Shared.Style)
local EffetsVisuels = require(script.Parent.EffetsVisuels)
local Degager = require(script.Parent.Degager)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local Vibrations = require(script.Parent.Vibrations)
local ViseeAir = require(script.Parent.ViseeAir)

local C = Config.MOUVEMENT
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

joueur.CameraMode = Enum.CameraMode.LockFirstPerson

type Mode = "Sol" | "Air" | "Glissade" | "Mur" | "Dash" | "Grappin" | "Escalade"

local Y = Vector3.yAxis

--------------------------------------------------------------------------------
-- Lecture des touches de déplacement (module de contrôle de Roblox)
--------------------------------------------------------------------------------

local controles: any = nil
task.spawn(function()
	local ok, module = pcall(function()
		local scripts = joueur:WaitForChild("PlayerScripts")
		local pm = scripts:WaitForChild("PlayerModule", 15)
		return if pm then (require :: any)(pm) else nil
	end)
	if ok and module then
		controles = (module :: any):GetControls()
	end
end)

--------------------------------------------------------------------------------
-- État du mouvement
--------------------------------------------------------------------------------

-- (doigt) un toit où se poser : son bord, vers où l'on va en montant dessus, et où l'on est debout
type Rebord = { bord: Vector3, dedans: Vector3, debout: Vector3, point: Vector3 }

local humanoide: Humanoid? = nil
local racine: BasePart? = nil
local moteur: LinearVelocity? = nil

local mode: Mode = "Sol"
local vh = Vector3.zero -- LA vitesse horizontale, gardée entre tous les états
local commande = Vector3.zero -- vitesse 3D imposée dans les états « vecteur » (mur, dash…)
local planaire = true -- true : on n'impose que l'horizontale

local tSol = 0 -- dernière fois au sol
local tAtterrissage = -10
local tNotreSaut = -10
local sautUtilise = false
local doubleSautDispo = true
local forcerAirJusqua = 0
local sautDemandeA = -10
local tempsPlane = 0 -- temps déjà passé à planer en visant, depuis le dernier appui
local sautAuSolJusqua = 0 -- un saut attend l'atterrissage tout proche
local sautMaintenu = false
local sprintTouche = false
local accroupi = false
local vyPrecedent = 0
local tempsBloque = 0

-- glissade / frappe au sol
local dernierBonusGlissade = -10
local plongeon = false
local appuiGlisse = -10 -- (doigt) quand on a touché GLISSE…
local glisseSeule = false -- … d'un petit appui : la glissade continue sans garder le doigt dessus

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
local dashDirection = Vector3.zAxis
local finDash = 0
local vitesseAvantDash = 0

-- grappin
local pointGrappin: Vector3? = nil
local rebordGrappin: Rebord? = nil -- (doigt) le toit où ce grappin nous pose
local normaleGrappin: Vector3? = nil -- la surface accrochée (nil pour un point jaune, dans le vide)
local grappinUtilise = false -- lancé depuis la dernière fois au sol : la recharge attend le sol
local debutGrappin = 0
local cordeArrivee = 0
local cordeTendue = false
local corde: EffetsVisuels.Corde? = nil
local bout: Attachment? = nil

-- escalade
local escDebut = 0
local escCible = Vector3.zero
local escDirection = Vector3.zAxis
local escSortie = 0
local grimpe = false -- (doigt) on monte un grand mur en courant dessus
local grimpeCible = 0 -- la hauteur de son bord
local grimpeEcart = 0 -- à quelle distance du mur on monte (0 : collé), pour passer devant un toit qui dépasse
local grimpeAppui = -10 -- depuis quand on pousse contre un mur, au sol
local grimpeAppuiVu = -10
local prochaineGrimpe = 0

local prochainTrampoline = 0

-- caméra
local inclinaison = 0
local baisseCamera = 0
local ressortY, ressortV = 0, 0 -- petit « amorti » de la caméra à l'atterrissage
local phaseBalancement = 0
local fovActuel = C.FOV_BASE
local prochaineCible = 0

-- sons en boucle
type Boucle = Sons.Boucle
local boucles: { [string]: Boucle } = {}
local distancePas = 0

--------------------------------------------------------------------------------
-- Outils
--------------------------------------------------------------------------------

local function horizontal(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function unitaire(v: Vector3, defaut: Vector3): Vector3
	return if v.Magnitude > 1e-3 then v.Unit else defaut
end

local function regardPlat(): Vector3
	local cf = camera.CFrame
	local r = horizontal(cf.LookVector)
	if r.Magnitude < 0.05 then
		r = horizontal(cf.UpVector) -- on regarde droit vers le bas / le haut
	end
	return unitaire(r, Vector3.new(0, 0, -1))
end

local function approcher(v: Vector3, cible: Vector3, pas: number): Vector3
	local d = cible - v
	if d.Magnitude <= pas then
		return cible
	end
	return v + d.Unit * pas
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
	local tourne: Vector3 = CFrame.fromAxisAngle(Y, pas * signe):VectorToWorldSpace(v)
	return tourne
end

local function limiter(v: Vector3, max: number): Vector3
	return if v.Magnitude > max then v.Unit * max else v
end

local paramsDecor = RaycastParams.new()
paramsDecor.FilterType = Enum.RaycastFilterType.Include

local function majFiltre()
	paramsDecor.FilterDescendantsInstances = Lieux.solides()
end
-- une carte (ou le centre d'entraînement) vient d'arriver : on court sur ses murs, pas sur les anciens
workspace.ChildAdded:Connect(function(enfant: Instance)
	if enfant.Name == "Arene" or enfant.Name == "Duels" or enfant.Name == "Entrainement" then
		majFiltre()
	end
end)

local function rayon(origine: Vector3, direction: Vector3): RaycastResult?
	return workspace:Raycast(origine, direction, paramsDecor)
end

local function signaler(nom: string)
	Style.noter(Etat.enchainement, nom, os.clock())
	Remotes.Mouvement:FireServer(nom)
	if Etat.gesteFait then
		Etat.gesteFait(nom)
	end
end

local function secouer(force: number)
	if Reglages.valeurs.secousses then
		Etat.secousse += Vector2.new(-force, (math.random() - 0.5) * force * 0.6)
	end
end

-- Au doigt, on a plus de marge (Config.MOUVEMENT.DOIGT_…)
local function auDoigt(): boolean
	return Entrees.genre() == "Tactile"
end
local function marge(duree: number): number
	return if auDoigt() then duree * C.DOIGT_TOLERANCE else duree
end

-- Direction voulue par le joueur, dans le monde, longueur de 0 à 1.
local function entreeMouvement(): Vector3
	if Etat.menuOuvert or Etat.fige then
		return Vector3.zero
	end
	if controles then
		local ok, mv = pcall(function()
			return controles:GetMoveVector()
		end)
		if ok and typeof(mv) == "Vector3" then
			local avant = regardPlat()
			local droite = Vector3.new(-avant.Z, 0, avant.X)
			local w = droite * mv.X - avant * mv.Z
			if auDoigt() then
				w /= C.DOIGT_PLEIN -- (peu de pouces poussent un joystick jusqu'au bord)
			end
			return if w.Magnitude > 1 then w.Unit else w
		end
	end
	local h = humanoide
	return if h then horizontal(h.MoveDirection) else Vector3.zero
end

--------------------------------------------------------------------------------
-- Grappin
--------------------------------------------------------------------------------

local function retirerCorde()
	if corde then
		corde:detruire()
		corde = nil
	end
	if bout then
		bout:Destroy()
		bout = nil
	end
end

-- Déjà accroché : la cible n'est intéressante que si l'on vise vraiment ailleurs.
local function ailleurs(p: Vector3): boolean
	local actuel = pointGrappin
	if not actuel then
		return true
	end
	local o = camera.CFrame.Position
	local a, b = p - o, actuel - o
	if a.Magnitude < 1 or b.Magnitude < 1 then
		return false
	end
	return (p - actuel).Magnitude > 10 and a.Unit:Dot(b.Unit) < math.cos(math.rad(C.GRAPPIN_ANGLE_RELANCE))
end

-- Le point que le grappin accrocherait maintenant (assistance vers les points jaunes).
-- Au doigt : si le viseur est sur le sol ou dans le vide, on prend le mur le plus proche du viseur, plutôt en hauteur.
-- Renvoie : position, trouvé par l'aide ou non, normale de la surface.
type Essai = { cote: number, haut: number, angle: number }
local AUTOUR: { Essai } = {}
for _, haut in { 0, 7, 14, 22, 30 } do
	for _, cote in { 0, 8, -8, 17, -17 } do
		if haut > 0 or cote ~= 0 then
			table.insert(AUTOUR, { cote = math.rad(cote), haut = math.rad(haut), angle = math.sqrt(cote ^ 2 + (haut * 0.7) ^ 2) })
		end
	end
end
table.sort(AUTOUR, function(a: Essai, b: Essai)
	return a.angle < b.angle
end)
local function chercherCibleGrappin(): (Vector3?, boolean, Vector3?)
	local cf = camera.CFrame
	local origine, regard = cf.Position, cf.LookVector
	local meilleur: Vector3? = nil
	local meilleurAngle = math.rad(if auDoigt() then C.DOIGT_GRAPPIN else C.GRAPPIN_ASSISTANCE)
	for _, m in CollectionService:GetTagged("PointGrappin") do
		if m:IsA("Model") then
			local p = m:GetPivot().Position
			local vers = p - origine
			local d = vers.Magnitude
			if d > 6 and d < C.GRAPPIN_PORTEE and ailleurs(p) then
				local angle = math.acos(math.clamp(vers.Unit:Dot(regard), -1, 1))
				if angle < meilleurAngle then
					local res = rayon(origine, vers - vers.Unit * 1.5)
					if not res or res.Instance:IsDescendantOf(m) then
						meilleur, meilleurAngle = p, angle
					end
				end
			end
		end
	end
	if meilleur then
		return meilleur, true, nil
	end
	local res = rayon(origine, regard * C.GRAPPIN_PORTEE)
	-- (déjà accroché, on ne cherche pas autour : viser le même endroit doit lâcher)
	if auDoigt() and not pointGrappin and (not res or res.Normal.Y > 0.7) then
		local lacet, tangage = math.atan2(-regard.X, -regard.Z), math.asin(math.clamp(regard.Y, -1, 1))
		for _, e in AUTOUR do
			local vers: Vector3 = (CFrame.Angles(0, lacet + e.cote, 0) * CFrame.Angles(math.min(tangage + e.haut, 1.4), 0, 0)).LookVector
			local autre = rayon(origine, vers * C.GRAPPIN_PORTEE)
			if autre and autre.Normal.Y < 0.5 and autre.Distance > 12 and autre.Position.Y > origine.Y then
				return autre.Position, true, autre.Normal
			end
		end
	end
	-- au doigt, on regarde devant soi : on accroche ce mur plus haut, pour s'envoler au lieu de raser le sol
	if auDoigt() and not pointGrappin and res and res.Normal.Y < 0.5 and res.Distance > 12 and regard.Y < 0.2 then
		for _, h in C.DOIGT_GRAPPIN_HAUT do
			local vers = res.Position + Y * h - res.Normal * 0.5 - origine
			local plusHaut = rayon(origine, vers * 1.05)
			if plusHaut and plusHaut.Normal.Y < 0.5 and math.abs(plusHaut.Distance - vers.Magnitude) < 3 then
				return plusHaut.Position, true, plusHaut.Normal
			end
		end
	end
	if res and res.Distance > 6 and ailleurs(res.Position) then
		return res.Position, false, res.Normal
	end
	return nil, false, nil
end

-- AU DOIGT, LE GRAPPIN MALIN : on n'a pas à lever les yeux. Il cherche tout seul, devant nous, le bord d'un toit
-- (ou de la plateforme d'en face) qu'on peut atteindre, et il nous pose debout dessus.
local REGARDS: { { number } } = {} -- { de côté, vers le haut }, en radians
for _, haut in { -12, -3, 6, 17, 30, 44 } do
	for _, cote in { 0, 9, -9, 18, -18, C.REBORD_COTE, -C.REBORD_COTE } do
		table.insert(REGARDS, { math.rad(cote), math.rad(haut) })
	end
end
local SONDES = { 8, 18, 30, 46 } -- studs au-dessus du point touché : de là, on cherche le dessus du mur

-- Derrière les murs invisibles qui bordent la carte ? On ne pourrait pas s'y poser.
local function horsLimites(p: Vector3): boolean
	for _, m in CollectionService:GetTagged("Limite") do
		if m:IsA("BasePart") then
			local l, taille = m.CFrame:PointToObjectSpace(p), m.Size / 2
			if math.abs(l.X) < taille.X + 1.2 and math.abs(l.Y) < taille.Y + 1.2 and math.abs(l.Z) < taille.Z + 1.2 then
				return true
			end
		end
	end
	return false
end

-- Peut-on se tenir debout juste derrière ce bord, et y aller en ligne droite ?
local function rebordPossible(mur: Vector3, normale: Vector3, sonde: number): Rebord?
	local r = racine
	if not r then
		return nil
	end
	local dedans = -normale
	local dessus = rayon(Vector3.new(mur.X, mur.Y + sonde, mur.Z) + dedans * 2.2, Y * -(sonde + 1))
	if not dessus or dessus.Normal.Y < 0.85 then
		return nil
	end
	local pieds = r.Position.Y - 3
	local haut = dessus.Position.Y
	local bord = Vector3.new(mur.X, haut, mur.Z)
	local plat = horizontal(bord - r.Position)
	if haut < pieds + C.REBORD_HAUT then
		-- pas plus haut que nous : seulement par-dessus un vide (la plateforme d'en face)
		if haut < pieds - 5 or plat.Magnitude < 16 or rayon(r.Position + plat / 2, Y * -11) then
			return nil
		end
	end
	-- une petite barrière au bord ? on passe par-dessus
	local lever: number? = nil
	for _, h in { 0, 2, 4 } do
		local libre = true
		for _, corps in { 0.5, 1.6, 3.4 } do -- (les pieds, le ventre, la tête)
			libre = libre and not rayon(bord + normale * 2 + Y * (h + corps), dedans * 4.4)
		end
		if libre then
			lever = h
			break
		end
	end
	if not lever then
		return nil
	end
	local point = bord + normale * 1.6 + Y * (4.2 + lever)
	local vers = point - r.Position
	if plat.Magnitude < 4 or vers.Magnitude > C.GRAPPIN_PORTEE or vers.Magnitude < 9 then
		return nil
	end
	local debout = dessus.Position + Y * (3.1 + lever)
	local ressort = dessus.Instance:FindFirstAncestorWhichIsA("Model")
	if ressort and CollectionService:HasTag(ressort, "Trampoline") then
		return nil -- (on n'y resterait pas debout)
	end
	-- la place d'être debout (au bord et un pas plus loin), et rien sur le chemin : ni aux pieds, ni à la tête
	if
		rayon(dessus.Position + Y * 0.3, Y * (5.5 + lever))
		or rayon(point, debout + Y * 1.1 - point)
		or rayon(r.Position, vers)
		or rayon(r.Position + Y * 1.8, vers)
		or rayon(r.Position - Y * 1.6, vers)
		or horsLimites(debout)
	then
		return nil
	end
	return { bord = bord, dedans = dedans, debout = debout, point = point }
end

local dernierRebord: Rebord? = nil -- celui qu'on montre : on le garde tant qu'un autre n'est pas nettement mieux
local PARTS = 6 -- on ne regarde qu'un sixième des directions à la fois : léger, même sur un petit téléphone
local part = 0
local function chercherRebord(tout: boolean): Rebord?
	local r = racine
	if not r then
		return nil
	end
	local origine, regard = camera.CFrame.Position, camera.CFrame.LookVector
	local lacet, tangage = math.atan2(-regard.X, -regard.Z), math.asin(math.clamp(regard.Y, -1, 1))
	-- plus c'est petit, mieux c'est : près du regard, pas trop loin
	local function note(b: Rebord): number
		local v = b.bord - origine
		local plat = horizontal(v)
		local cote = math.abs((math.atan2(-v.X, -v.Z) - lacet + math.pi) % (2 * math.pi) - math.pi)
		local haut = math.atan2(v.Y, math.max(plat.Magnitude, 1)) - tangage
		-- (on regarde devant soi : un toit au-dessus du regard, c'est normal ; en dessous, beaucoup moins)
		return math.deg(cote) + (if haut > 0 then math.deg(haut) * 0.3 else -math.deg(haut) * 1.2) + plat.Magnitude * 0.16
	end
	local meilleur: Rebord? = nil
	local mieux = 75
	local avant = dernierRebord
	if avant then
		-- toujours là ?
		local encore = rebordPossible(avant.bord - Y * 0.5, -avant.dedans, 3)
		if encore and (encore.bord - avant.bord).Magnitude < 1 then
			local n = note(encore) - 7
			local v = horizontal(encore.bord - origine)
			if n < mieux and v.Magnitude > 1 and v.Unit:Dot(regardPlat()) > math.cos(math.rad(C.REBORD_COTE + 6)) then
				meilleur, mieux = encore, n
			end
		end
	end
	if tout and meilleur then
		return meilleur -- (on lance vers le toit montré à l'écran, pas vers un autre)
	end
	part = (part + 1) % PARTS
	local base = math.clamp(tangage, -0.3, 0.75)
	for i, e in REGARDS do
		if not tout and i % PARTS ~= part then
			continue
		end
		local vers = (CFrame.Angles(0, lacet + e[1], 0) * CFrame.Angles(math.min(base + e[2], 1.35), 0, 0)).LookVector
		local mur = rayon(origine, vers * 130)
		if mur and math.abs(mur.Normal.Y) < 0.35 then
			local normale = unitaire(horizontal(mur.Normal), -regard)
			-- (de face plutôt que de travers : on se pose bien droit)
			if horizontal(vers).Unit:Dot(-normale) > 0.3 then
				for _, sonde in SONDES do
					local b = rebordPossible(mur.Position, normale, sonde)
					if b then
						local n = note(b)
						if n < mieux then
							meilleur, mieux = b, n
						end
						break
					end
				end
			end
		end
	end
	dernierRebord = meilleur
	return meilleur
end

-- Ce que le grappin fera si on le lance maintenant : le toit d'abord, au doigt ; sinon la surface visée.
local function choisirGrappin(tout: boolean): (Vector3?, boolean, Vector3?, Rebord?)
	if auDoigt() and not pointGrappin then
		local b = chercherRebord(tout)
		if b then
			return b.point, true, nil, b
		end
	end
	local point, assistee, normale = chercherCibleGrappin()
	return point, assistee, normale, nil
end

local function grappinPret(t: number): boolean
	return t >= Etat.grappinPretA
end

-- `arrive` : on a atteint le point (sinon on lâche en route)
local function lacherGrappin(avecSaut: boolean, arrive: boolean?)
	if not pointGrappin then
		return
	end
	local rebord = rebordGrappin
	pointGrappin, rebordGrappin = nil, nil
	retirerCorde()
	Remotes.Grappin:FireServer(nil)
	local t = os.clock()
	local r = racine
	if r then
		local v = r.AssemblyLinearVelocity
		if arrive and rebord then
			-- le grappin malin : on finit debout sur le toit (comme une escalade de rebord), sans repartir plus loin
			escDebut, escDirection, escCible = t, rebord.dedans, rebord.debout
			escSortie = 10
			grimpe = false
			vh = Vector3.zero
			doubleSautDispo = true
			mode = "Escalade"
			Sons.jouer("escalade", { variation = 0.06 })
			return
		end
		if arrive then
			-- l'élan qui allait dans le mur repart le long de la surface, avec un peu de hauteur :
			-- on passe par-dessus le rebord, ou on enchaîne en course murale
			local n = normaleGrappin
			if n and math.abs(n.Y) < 0.6 then
				local vitesse = horizontal(v).Magnitude
				local long = horizontal(v) - horizontal(n).Unit * horizontal(v):Dot(horizontal(n).Unit)
				if long.Magnitude > 4 then
					v = Vector3.new(0, v.Y, 0) + long.Unit * vitesse * 0.8
				end
			end
			v = Vector3.new(v.X, math.max(v.Y * 0.6, C.GRAPPIN_ARRIVEE_HAUT), v.Z)
			r.AssemblyLinearVelocity = v
			forcerAirJusqua = t + 0.1
		end
		if avecSaut then
			v = Vector3.new(v.X, math.max(v.Y, 0) + C.GRAPPIN_BONUS_SAUT, v.Z)
			r.AssemblyLinearVelocity = v
			forcerAirJusqua = t + 0.12
			Sons.jouer("double_saut", { variation = 0.05 })
		end
		vh = limiter(horizontal(v), C.VITESSE_MAX)
	end
	doubleSautDispo = true
	mode = "Air"
end

local function lancerGrappin()
	local r = racine
	if not r or (mode == "Escalade" and not grimpe) then
		return
	end
	local t = os.clock()
	if not grappinPret(t) then
		Sons.jouer("vide", { groupe = "Interface" })
		return
	end
	local point, _, normale, rebord = choisirGrappin(true)
	if pointGrappin and not point then
		lacherGrappin(false) -- on revise le même endroit : on lâche
		return
	end
	if not point then
		Sons.jouer("vide", { groupe = "Interface" })
		return
	end
	if mode == "Mur" then
		mode = "Air"
		Etat.coteMur = 0
	elseif mode == "Dash" or mode == "Escalade" then
		mode = "Air"
		grimpe = false
	end
	pointGrappin = point
	normaleGrappin = normale
	rebordGrappin = rebord
	grappinUtilise = true
	debutGrappin = t
	cordeArrivee = t + (point - r.Position).Magnitude / C.GRAPPIN_VITESSE_CORDE
	cordeTendue = false
	doubleSautDispo = true
	plongeon = false
	mode = "Grappin"
	Sons.jouer("grappin_tir", { variation = 0.04 })

	-- La corde part de la main et file vers le point (les autres la voient grâce au serveur)
	retirerCorde()
	local main = r:FindFirstChild("AttacheCorde")
	local a0 = if main and main:IsA("Attachment") then main else nil
	local a1 = Instance.new("Attachment")
	a1.Name = "BoutGrappin"
	a1.WorldPosition = if a0 then a0.WorldPosition else r.Position
	a1.Parent = workspace.Terrain
	bout = a1
	if a0 then
		corde = EffetsVisuels.corde(joueur:GetAttribute("Cosmetique_corde"), a0, a1)
	end
	Style.noter(Etat.enchainement, "grappin", os.clock())
	Remotes.Grappin:FireServer(if rebord then rebord.bord else point)
	if Etat.gesteFait then
		Etat.gesteFait("grappin")
	end
end

--------------------------------------------------------------------------------
-- Glissade et frappe au sol
--------------------------------------------------------------------------------

local function entrerGlissade(avecBonus: boolean)
	local t = os.clock()
	local vitesse = vh.Magnitude
	local direction = unitaire(vh, regardPlat())
	if avecBonus and t - dernierBonusGlissade > C.GLISSADE_RECHARGE_BONUS then
		vitesse += C.GLISSADE_BONUS
		dernierBonusGlissade = t
	end
	vh = direction * math.min(vitesse, C.VITESSE_MAX)
	mode = "Glissade"
	signaler("glisse")
end

local function majGlissade(dt: number, souhait: Vector3, auSol: boolean)
	local r = racine
	if not r then
		return
	end
	if not auSol then
		mode = "Air"
		return
	end
	tSol = os.clock()
	local sol = rayon(r.Position, Vector3.new(0, -5, 0))
	local acceleration = Vector3.zero
	local plat = true
	if sol then
		local g = Vector3.new(0, -workspace.Gravity, 0)
		local tangente = g - sol.Normal * g:Dot(sol.Normal)
		acceleration = horizontal(tangente) * C.GLISSADE_PENTE
		plat = sol.Normal.Y > 0.985
	end
	local vitesse = vh.Magnitude
	local direction = unitaire(vh, regardPlat())
	if acceleration:Dot(direction) <= 1 then
		vitesse = math.max(0, vitesse - C.GLISSADE_FROTTEMENT * dt) -- frottement (pas en descente)
	end
	vh = direction * vitesse + acceleration * dt
	if souhait.Magnitude > 0.1 and souhait.Unit:Dot(direction) > -0.3 then
		vh = tournerVers(vh, souhait, C.GLISSADE_PILOTAGE * dt)
	end
	vh = limiter(vh, C.VITESSE_MAX)
	if not accroupi then
		mode = "Sol"
		tAtterrissage = os.clock() -- on garde son élan un instant en se relevant
	elseif vh.Magnitude < C.GLISSADE_FIN and plat then
		mode = "Sol" -- on continue accroupi
	end
end

local function tenterPlongeon(): boolean
	local r = racine
	if not r or mode ~= "Air" or plongeon then
		return false
	end
	if rayon(r.Position, Vector3.new(0, -(3 + C.FRAPPE_HAUTEUR_MIN), 0)) then
		return false -- trop près du sol : on glissera simplement à l'atterrissage
	end
	plongeon = true
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, -C.FRAPPE_VITESSE, v.Z)
	vh *= 0.9
	Sons.jouer("chute_rapide", { variation = 0.05 })
	return true
end

--------------------------------------------------------------------------------
-- Course murale
--------------------------------------------------------------------------------

local function quitterMur(pousser: boolean)
	finMur = os.clock()
	dernierMur = murInstance
	Etat.coteMur = 0
	vh = murDirection * vitesseMur + (if pousser then murNormale * 9 else Vector3.zero)
	vh = limiter(vh, C.VITESSE_MAX)
	local r = racine
	if r then
		r.AssemblyLinearVelocity = Vector3.new(vh.X, vyMur, vh.Z)
	end
	mode = "Air"
end

local function tenterMur(souhait: Vector3): boolean
	local r = racine
	if not r or accroupi or plongeon or vh.Magnitude < C.MUR_VITESSE_MIN * 0.65 then
		return false
	end
	if rayon(r.Position, Vector3.new(0, -5.5, 0)) then
		return false -- trop près du sol
	end
	local t = os.clock()
	local direction = vh.Unit
	local droite = Vector3.new(-direction.Z, 0, direction.X)
	-- (au doigt, le mur attire d'un peu plus loin et d'un peu plus de travers)
	local distance = C.MUR_DISTANCE + (if auDoigt() then C.DOIGT_MUR else 0)
	local travers = if auDoigt() then 0.25 else 0.4
	for _, cote in { droite, -droite } do
		for _, essai in { cote, (cote + direction * 0.9).Unit, (cote - direction * 0.5).Unit } do
			local res = rayon(r.Position, essai * distance)
			if res and math.abs(res.Normal.Y) < 0.3 then
				local normale = unitaire(horizontal(res.Normal), -cote)
				local long = normale:Cross(Y)
				if long:Dot(vh) < 0 then
					long = -long
				end
				local alignement = long:Dot(direction)
				local memeMur = res.Instance == dernierMur and t - finMur < C.MUR_DELAI_MEME_MUR
				-- le mur doit être assez haut (pas une barrière) et on doit le longer
				local assezHaut = rayon(r.Position + Y * 2, -normale * (distance + 1)) ~= nil
				if alignement > travers and not memeMur and assezHaut and souhait:Dot(normale) < 0.6 then
					local v = r.AssemblyLinearVelocity
					murNormale, murDirection, murInstance = normale, long, res.Instance
					vitesseMur = math.max(vh.Magnitude * (0.6 + 0.4 * alignement), C.MUR_VITESSE_MIN)
					vyMur = math.clamp(v.Y * 0.35 + 7, 3, 16)
					debutMur = t
					doubleSautDispo = true
					sautUtilise = true
					mode = "Mur"
					signaler("mur")
					return true
				end
			end
		end
	end
	return false
end

local function sautMural()
	local r = racine
	if not r then
		return
	end
	local t = os.clock()
	local horizontalSaut = murDirection * (vitesseMur + C.MUR_SAUT_BONUS) + murNormale * C.MUR_SAUT_ECART
	local regard = regardPlat()
	if regard:Dot(murNormale) > 0.05 then
		-- on regarde loin du mur : on saute plutôt là où l'on regarde
		horizontalSaut = horizontalSaut:Lerp(regard * horizontalSaut.Magnitude, 0.55)
	end
	quitterMur(false)
	vh = limiter(horizontalSaut, C.VITESSE_MAX)
	r.AssemblyLinearVelocity = Vector3.new(vh.X, C.MUR_SAUT_HAUT, vh.Z)
	forcerAirJusqua = t + 0.1
	doubleSautDispo = true
	sautUtilise = true
	Etat.dernierSautMural = t
	Sons.jouer("saut_mural", { variation = 0.06 })
	signaler("saut_mural")
end

local function majMur(dt: number, souhait: Vector3, auSol: boolean)
	local r = racine
	if not r then
		return
	end
	local t = os.clock()
	-- tout droit vers le mur, sinon un peu devant (angle de mur)
	local distance = C.MUR_DISTANCE + (if auDoigt() then C.DOIGT_MUR else 0)
	local res = rayon(r.Position, -murNormale * (distance + 1.2))
		or rayon(r.Position, (-murNormale + murDirection * 0.8).Unit * (distance + 1.6))
	local duree = t - debutMur
	local sEloigne = souhait:Dot(murNormale) > (if auDoigt() then 0.8 else 0.6)
	if not res then
		quitterMur(false)
		return
	end
	if auSol or math.abs(res.Normal.Y) > 0.3 or duree > C.MUR_DUREE_MAX or accroupi or sEloigne then
		quitterMur(sEloigne or accroupi)
		return
	end
	-- on suit la forme du mur
	local normale = unitaire(horizontal(res.Normal), murNormale)
	local long = normale:Cross(Y)
	if long:Dot(murDirection) < 0 then
		long = -long
	end
	murNormale, murDirection, murInstance = normale, long, res.Instance
	-- avancer accélère jusqu'à la vitesse de course murale, reculer freine
	local avance = souhait:Dot(murDirection)
	if avance > 0.3 and vitesseMur < C.MUR_VITESSE_CIBLE then
		vitesseMur = math.min(C.MUR_VITESSE_CIBLE, vitesseMur + 30 * dt)
	elseif avance < -0.5 then
		vitesseMur -= 45 * dt
		if vitesseMur < C.MUR_VITESSE_MIN * 0.6 then
			quitterMur(true)
			return
		end
	else
		vitesseMur = math.max(C.MUR_VITESSE_MIN, vitesseMur - 3 * dt)
	end
	vitesseMur = math.min(vitesseMur, C.VITESSE_MAX)
	-- la gravité revient petit à petit : on décrit une jolie courbe le long du mur
	vyMur -= workspace.Gravity * C.MUR_GRAVITE * (1 + duree * 1.3) * dt
	commande = murDirection * vitesseMur + Y * vyMur - murNormale * 4
	-- mur à droite de la caméra => elle penche vers la gauche
	local droiteCamera = horizontal(camera.CFrame.RightVector)
	Etat.coteMur = if murNormale:Dot(droiteCamera) < 0 then 1 else -1
end

--------------------------------------------------------------------------------
-- Escalade automatique des rebords
--------------------------------------------------------------------------------

local function tenterEscalade(souhait: Vector3): boolean
	local r = racine
	if not r or souhait.Magnitude < 0.3 or plongeon then
		return false
	end
	local direction = souhait.Unit
	local pieds = r.Position.Y - 3
	local resMur = rayon(r.Position - Y * 1.2, direction * 2.8)
	if not resMur or math.abs(resMur.Normal.Y) > 0.3 then
		return false
	end
	local normale = unitaire(horizontal(resMur.Normal), -direction)
	if direction:Dot(-normale) < (if auDoigt() then 0.35 else 0.5) then
		return false
	end
	-- le mur ne doit pas continuer au-dessus de la hauteur maximale
	local haut = pieds + C.ESCALADE_HAUTEUR_MAX + 0.6
	if rayon(Vector3.new(r.Position.X, haut, r.Position.Z), -normale * 3.4) then
		return false
	end
	local origine = Vector3.new(resMur.Position.X, haut, resMur.Position.Z) - normale * 1.4
	local resHaut = rayon(origine, -Y * (C.ESCALADE_HAUTEUR_MAX + 0.6))
	if not resHaut or resHaut.Normal.Y < 0.7 then
		return false
	end
	local dessus = resHaut.Position.Y
	if dessus < pieds + 1.5 then
		return false -- une petite marche : l'humanoïde la monte tout seul
	end
	if rayon(resHaut.Position + Y * 0.3, Y * 5.5) then
		return false -- pas la place de se tenir debout
	end
	escDebut = os.clock()
	escDirection = -normale
	escCible = resHaut.Position + Y * 3.2 - normale * 0.8
	escSortie = math.max(vh.Magnitude * 0.85, C.VITESSE_SPRINT * 0.8)
	mode = "Escalade"
	grimpe = false
	plongeon = false
	Sons.jouer("escalade", { variation = 0.06 })
	signaler("escalade")
	return true
end

-- AU DOIGT : on court tout droit dans un grand mur, joystick vers l'avant, et on le monte jusqu'en haut.
-- (Seulement s'il y a un dessus où se poser. De travers, c'est la course murale, comme avant.)
local function pousseDevant(souhait: Vector3): boolean
	return souhait.Magnitude > 0.8 and souhait.Unit:Dot(regardPlat()) > 0.75
end

local function tenterGrimpe(souhait: Vector3): boolean
	local r = racine
	local t = os.clock()
	if not r or not auDoigt() or t < prochaineGrimpe or plongeon or accroupi or not pousseDevant(souhait) then
		return false
	end
	local direction = souhait.Unit
	local mur = rayon(r.Position, direction * 3)
	if not mur or math.abs(mur.Normal.Y) > 0.2 then
		return false
	end
	local normale = unitaire(horizontal(mur.Normal), -direction)
	if direction:Dot(-normale) < 0.8 then
		return false
	end
	prochaineGrimpe = t + 0.25 -- (si ce mur ne va pas, on ne recommence pas à chaque image)
	-- jusqu'où monte-t-il ?
	local bas = mur.Position
	local bord: number? = nil
	for h = 3, C.GRIMPE_MAX, 3 do
		if not rayon(Vector3.new(r.Position.X, bas.Y + h, r.Position.Z), -normale * 4.6) then
			local dessus = rayon(Vector3.new(bas.X, bas.Y + h, bas.Z) - normale * 1.4, Y * -3.4)
			if not dessus or dessus.Normal.Y < 0.7 or rayon(dessus.Position + Y * 0.3, Y * 5.5) or horsLimites(dessus.Position + Y * 3.2) then
				return false
			end
			bord = dessus.Position.Y
			break
		end
	end
	if not bord then
		return false
	end
	-- rien au-dessus de la tête avant d'arriver en haut : si le toit dépasse, on monte un peu plus loin du mur
	local contre = (r.Position - bas):Dot(normale)
	local ecart: number? = nil
	for _, plus in { 0, 1.2, 2.4 } do
		if not rayon(r.Position + normale * plus, Y * (bord + 5 - r.Position.Y)) then
			ecart = if plus == 0 then 0 else contre + plus + 0.4
			break
		end
	end
	if not ecart then
		return false
	end
	grimpeEcart = ecart
	escDebut, escDirection = t, -normale
	grimpe, grimpeCible = true, bord
	mode = "Escalade"
	doubleSautDispo = true
	Sons.jouer("escalade", { variation = 0.06 })
	signaler("escalade")
	return true
end

-- Au sol, on ne grimpe que si l'on pousse vraiment contre le mur, un petit instant
local function grimperDuSol(souhait: Vector3): boolean
	local r = racine
	if not r or not auDoigt() or accroupi or not pousseDevant(souhait) then
		return false
	end
	local t = os.clock()
	local contre = false
	for _, haut in { -1.2, 0 } do -- (un socle en pente au pied du mur ne compte pas)
		local mur = rayon(r.Position + Y * haut, souhait.Unit * 3)
		if mur and math.abs(mur.Normal.Y) < 0.2 and souhait.Unit:Dot(-mur.Normal) > 0.8 then
			contre = true
			break
		end
	end
	if not contre then
		return false
	end
	if t - grimpeAppuiVu > 0.1 then
		grimpeAppui = t
	end
	grimpeAppuiVu = t
	return t - grimpeAppui >= C.GRIMPE_APPUI and (tenterEscalade(souhait) or tenterGrimpe(souhait))
end

-- On lâche le mur : le joystick ne pousse plus vers lui, le mur s'arrête, ou on saute
local function lacherMur()
	local r = racine
	grimpe = false
	mode = "Air"
	vh = Vector3.zero
	prochaineGrimpe = os.clock() + 0.25
	if r then
		r.AssemblyLinearVelocity = Vector3.new(0, 4, 0)
	end
end

local function majGrimpe(souhait: Vector3)
	local r = racine
	if not r then
		return
	end
	if tenterEscalade(escDirection) then
		escSortie = C.VITESSE_SPRINT * 0.5 -- le bord est là : on passe dessus
		return
	end
	local loin = escDirection * (4.6 + grimpeEcart)
	local mur = rayon(r.Position - Y * 1.2, loin) or rayon(r.Position + Y * 0.8, loin)
	if
		souhait.Magnitude < 0.3
		or souhait.Unit:Dot(escDirection) < 0.3
		or r.Position.Y > grimpeCible + 4
		or os.clock() - escDebut > C.GRIMPE_MAX / C.GRIMPE_VITESSE + 0.5
		or not mur
	then
		lacherMur()
		return
	end
	local colle = if grimpeEcart > 0 and mur then math.clamp((mur.Distance - grimpeEcart) * 8, -14, 4) else 4
	commande = Y * C.GRIMPE_VITESSE + escDirection * colle
end

local function majEscalade()
	local r = racine
	if not r then
		return
	end
	local t = os.clock()
	local ecoule = t - escDebut
	local pos = r.Position
	local versCible = escCible - pos
	local fini = (pos.Y >= escCible.Y - 0.4 and horizontal(versCible).Magnitude < 1) or ecoule > C.ESCALADE_DUREE * 2
	if fini then
		vh = escDirection * escSortie
		r.AssemblyLinearVelocity = Vector3.new(vh.X, 2, vh.Z)
		mode = "Air"
		doubleSautDispo = true
		return
	end
	if pos.Y < escCible.Y - 0.4 then
		-- d'abord on monte (en se collant au mur), puis on passe par-dessus
		local reste = math.max(C.ESCALADE_DUREE * 0.65 - ecoule, 0.06)
		commande = Vector3.new(0, (escCible.Y - pos.Y) / reste, 0) + escDirection * 3
	else
		commande = horizontal(versCible) * 10 + escDirection * 6
	end
	commande = limiter(commande, 75)
end

--------------------------------------------------------------------------------
-- Dash
--------------------------------------------------------------------------------

local function rechargeDash(): number
	local folie = Folies.de(joueur)
	Etat.rechargeDash = C.DASH_RECHARGE * (if folie then folie.dash or 1 else 1)
	return Etat.rechargeDash
end

local function tenterDash(souhait: Vector3)
	local r = racine
	if not r or Etat.chargesDash < 1 or mode == "Dash" or (mode == "Escalade" and not grimpe) or Etat.menuOuvert then
		return
	end
	grimpe = false
	if mode == "Mur" then
		quitterMur(false)
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	dashDirection = if souhait.Magnitude > 0.1 then souhait.Unit else regardPlat()
	vitesseAvantDash = vh.Magnitude
	local t = os.clock()
	if Etat.chargesDash >= Etat.chargesDashMax then
		Etat.prochaineChargeDash = t + rechargeDash()
	end
	Etat.chargesDash -= 1
	Etat.dernierDash = t
	Vibrations.choc(0, 0.35, 0.09)
	finDash = t + C.DASH_DUREE
	plongeon = false
	mode = "Dash"
	Sons.jouer("dash", { variation = 0.05 })
	signaler("dash")
end

local function finirDash(auSol: boolean)
	local r = racine
	if not r then
		return
	end
	vh = dashDirection * math.min(math.max(vitesseAvantDash, C.DASH_SORTIE), C.VITESSE_MAX)
	r.AssemblyLinearVelocity = Vector3.new(vh.X, 0, vh.Z)
	if auSol then
		tAtterrissage = os.clock()
		mode = "Sol"
	else
		mode = "Air"
	end
end

--------------------------------------------------------------------------------
-- Sauts
--------------------------------------------------------------------------------

local function sautSol()
	local r, h = racine, humanoide
	if not r or not h then
		return
	end
	local t = os.clock()
	tNotreSaut = t
	sautUtilise = true
	forcerAirJusqua = t + 0.12
	local v = r.AssemblyLinearVelocity
	local folie = Folies.de(joueur)
	local vy = math.sqrt(2 * workspace.Gravity * C.HAUTEUR_SAUT * (if folie then folie.saut or 1 else 1))
	h:ChangeState(Enum.HumanoidStateType.Jumping)
	r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0) * 0.5 + vy, v.Z)
	mode = "Air"
	Sons.jouer("saut", { variation = 0.08, volume = 0.8 })
end

local function doubleSaut(souhait: Vector3)
	local r = racine
	if not r then
		return
	end
	doubleSautDispo = false
	if souhait.Magnitude > 0.1 then
		-- le double saut réoriente tout l'élan dans la direction voulue
		vh = souhait.Unit * math.max(vh.Magnitude, C.VITESSE_SPRINT * souhait.Magnitude)
	end
	r.AssemblyLinearVelocity = Vector3.new(vh.X, C.DOUBLE_SAUT_VITESSE, vh.Z)
	forcerAirJusqua = os.clock() + 0.08
	plongeon = false
	mode = "Air"
	Sons.jouer("double_saut", { variation = 0.05 })
	signaler("double_saut")
end

-- Va-t-on toucher le sol dans un instant ? Alors le saut attend l'atterrissage au lieu de gâcher
-- le double saut (on ne se décide qu'une fois : sinon on changerait d'avis en cours de chute).
local sautExamine = -10 -- la demande de saut déjà examinée
local function presqueAuSol(): boolean
	local r = racine
	local t = os.clock()
	if t < sautAuSolJusqua then
		return true
	end
	-- (une demande n'est examinée qu'une fois, quelle que soit la durée d'une image)
	if not r or plongeon or sautExamine == sautDemandeA then
		return false
	end
	sautExamine = sautDemandeA
	local vy = r.AssemblyLinearVelocity.Y
	if vy > -8 then
		return false
	end
	local d = marge(C.TAMPON_SAUT)
	local chute = -vy * d + workspace.Gravity * d * d / 2
	if rayon(r.Position, Vector3.new(0, -(3.05 + chute), 0)) then
		sautAuSolJusqua = t + d + 0.06
		return true
	end
	return false
end

-- Essaie de sauter maintenant. Renvoie false si ce n'est pas possible (le saut reste
-- alors « en attente » un court instant : tampon de saut).
local function sauter(souhait: Vector3, auSol: boolean): boolean
	local h = humanoide
	if not h or h.Health <= 0 then
		return false
	end
	local t = os.clock()
	if mode == "Mur" then
		sautMural()
	elseif mode == "Grappin" then
		lacherGrappin(true)
	elseif mode == "Escalade" then
		if not grimpe then
			return false
		end
		-- on se repousse du mur, comme après une course murale
		grimpe = false
		murNormale, murDirection = -escDirection, escDirection:Cross(Y)
		vitesseMur, vyMur = -C.MUR_SAUT_BONUS, 0
		sautMural()
		prochaineGrimpe = t + 0.4
	elseif mode == "Dash" then
		finirDash(auSol)
		if auSol then
			sautSol()
		elseif doubleSautDispo then
			doubleSaut(souhait)
		end
	elseif mode == "Sol" or mode == "Glissade" then
		sautSol()
	elseif mode == "Air" then
		if not sautUtilise and t - tSol < marge(C.TEMPS_COYOTE) then
			sautSol() -- saut « coyote » : on vient juste de quitter un rebord
		elseif t - finMur < marge(C.TEMPS_COYOTE_MUR) and t - Etat.dernierSautMural > 0.3 then
			sautMural() -- on vient juste de quitter un mur : ça compte encore
		elseif presqueAuSol() then
			return false -- on touche le sol dans un instant : le saut part à l'atterrissage
		elseif doubleSautDispo then
			doubleSaut(souhait)
		else
			return false
		end
	end
	return true
end

-- Sur mobile, le bouton de saut de Roblox fait sauter l'humanoïde directement.
local function surSautNatif()
	local t = os.clock()
	if t - tNotreSaut < 0.2 then
		return
	end
	tNotreSaut = t
	sautUtilise = true
	forcerAirJusqua = t + 0.12
	mode = "Air"
	Sons.jouer("saut", { variation = 0.08, volume = 0.8 })
end

--------------------------------------------------------------------------------
-- Trampolines et souffle des explosions
--------------------------------------------------------------------------------

local function pulserLumieres(modele: Instance)
	for _, l in modele:GetDescendants() do
		if l:IsA("Light") then
			local base = (l:GetAttribute("LuminositeBase") :: number?) or l.Brightness
			l.Brightness = base * 4
			TweenService:Create(l, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Brightness = base }):Play()
		end
	end
end

local function verifierTrampoline()
	local r = racine
	local t = os.clock()
	if not r or t < prochainTrampoline or rebordGrappin then -- (le grappin malin nous emmène déjà quelque part)
		return
	end
	local res = rayon(r.Position, Vector3.new(0, -4.6, 0))
	if not res then
		return
	end
	local modele = res.Instance:FindFirstAncestorWhichIsA("Model")
	if not modele or not CollectionService:HasTag(modele, "Trampoline") then
		return
	end
	-- (moins de gravité : on part moins vite, pour retomber au même endroit)
	local folie = Folies.de(joueur)
	local allure = if folie then math.sqrt(folie.gravite or 1) else 1
	local saut = ((modele:GetAttribute("Saut") or 100) :: number) * allure
	local poussee = ((modele:GetAttribute("Poussee") or 0) :: number) * allure
	local direction = unitaire(horizontal(modele:GetPivot().LookVector), Vector3.zero)
	if mode == "Mur" then
		quitterMur(false)
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	vh = limiter(vh * 0.55 + direction * poussee, C.VITESSE_MAX)
	r.AssemblyLinearVelocity = Vector3.new(vh.X, saut, vh.Z)
	mode = "Air"
	plongeon = false
	forcerAirJusqua = t + 0.25
	prochainTrampoline = t + 0.5
	doubleSautDispo = true
	sautUtilise = true
	Etat.dernierTrampoline = t
	Sons.jouer("trampoline", { variation = 0.04 })
	signaler("trampoline")
	pulserLumieres(modele)
end

-- Éliminer quelqu'un en plein enchaînement rend une charge de dash : on repart aussitôt
Remotes.Elimination.OnClientEvent:Connect(function(info: any)
	if typeof(info) == "table" and info.tueur == joueur and info.victime ~= joueur and Style.nombre(Etat.enchainement, os.clock()) >= Style.MINIMUM and Etat.chargesDash < Etat.chargesDashMax then
		Etat.chargesDash += 1
		Etat.dashOffert = os.clock()
	end
end)

Remotes.Souffle.OnClientEvent:Connect(function(impulsion: Vector3)
	local r = racine
	if not r or typeof(impulsion) ~= "Vector3" then
		return
	end
	if mode == "Mur" then
		quitterMur(false)
	elseif mode == "Grappin" then
		lacherGrappin(false)
	end
	local v = r.AssemblyLinearVelocity
	local nv = v + impulsion
	if impulsion.Y > 0 then
		nv = Vector3.new(nv.X, math.max(v.Y, 0) + impulsion.Y, nv.Z)
	end
	r.AssemblyLinearVelocity = nv
	vh = limiter(vh + horizontal(impulsion), C.VITESSE_MAX)
	mode = "Air"
	plongeon = false
	forcerAirJusqua = os.clock() + 0.15
	sautUtilise = true
	secouer(3)
end)

--------------------------------------------------------------------------------
-- Sol et air
--------------------------------------------------------------------------------

local function vitesseCourse(souhait: Vector3): number
	if accroupi then
		return C.VITESSE_ACCROUPI
	end
	local avance = if souhait.Magnitude > 0.1 then souhait.Unit:Dot(regardPlat()) else 0
	local sprint = sprintTouche or (Reglages.valeurs.sprintAuto and avance > (if auDoigt() then C.DOIGT_SPRINT else 0.5))
	return if sprint then C.VITESSE_SPRINT else C.VITESSE_MARCHE
end

local function majSol(dt: number, souhait: Vector3)
	local t = os.clock()
	local base = vitesseCourse(souhait)
	local vitesse = vh.Magnitude
	local grace = t - tAtterrissage <= C.DELAI_BHOP
	if vitesse > base + 0.5 then
		-- plus vite que la course (bunny hop, glissade, dash…) : on garde l'élan et on peut tourner
		if souhait.Magnitude > 0.1 then
			if vh.Unit:Dot(souhait.Unit) < -0.3 then
				vitesse = math.max(base, vitesse - C.FREIN_SOL * dt) -- on tire en arrière : on freine
			elseif not grace then
				vitesse = math.max(base, vitesse - C.PERTE_ELAN_SOL * dt)
			end
			vh = tournerVers(vh, souhait, C.TOURNER_SOL * dt).Unit * vitesse
		elseif not grace then
			vh = vh.Unit * math.max(0, vitesse - C.FREIN_SOL * 0.5 * dt)
		end
	else
		local cible = souhait * base
		vh = approcher(vh, cible, (if souhait.Magnitude > 0.1 then C.ACCEL_SOL else C.FREIN_SOL) * dt)
	end
	Etat.enSprint = base == C.VITESSE_SPRINT and vh.Magnitude > C.VITESSE_MARCHE
end

local function majAir(dt: number, souhait: Vector3)
	local vitesse = vh.Magnitude
	if souhait.Magnitude > 0.1 then
		local direction = souhait.Unit
		if vitesse < C.VITESSE_AIR_CIBLE then
			vh = approcher(vh, direction * C.VITESSE_AIR_CIBLE * souhait.Magnitude, C.ACCEL_AIR * dt)
		elseif vh.Unit:Dot(direction) < -0.5 then
			vh = vh.Unit * math.max(C.VITESSE_AIR_CIBLE, vitesse - C.FREIN_AIR * dt) -- frein en l'air
		else
			vh = tournerVers(vh, direction, C.CONTROLE_AIR * dt)
		end
	else
		vh *= 1 - C.FROTTEMENT_AIR * dt
	end
	vh = limiter(vh, C.VITESSE_MAX)

	-- viser en l'air : on plane un court instant, le temps d'ajuster son tir
	local r = racine
	if r and Etat.zoomFov and not plongeon and tempsPlane < C.PLANE_DUREE then
		local v = r.AssemblyLinearVelocity
		if v.Y < 12 then
			tempsPlane += dt
			local vy = v.Y + workspace.Gravity * (1 - C.PLANE_GRAVITE) * dt
			if vy < -C.PLANE_CHUTE_MAX then
				vy += (-C.PLANE_CHUTE_MAX - vy) * (1 - math.exp(-7 * dt))
			end
			r.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
		end
	end
end

local function atterrir()
	local t = os.clock()
	local impact = math.max(0, -vyPrecedent)
	tAtterrissage = t
	tSol = t
	sautUtilise = false
	doubleSautDispo = true
	dernierMur = nil
	finMur = -10
	mode = "Sol"
	Etat.dernierAtterrissage = t
	Etat.forceAtterrissage = math.clamp((impact - 25) / 100, 0, 1)
	ressortV -= math.clamp(impact / 9, 0, 13)
	if plongeon then
		plongeon = false
		Sons.jouer("frappe_sol", { variation = 0.05 })
		signaler("frappe")
		Etat.frappes += 1
		secouer(4)
		if accroupi then
			-- la vitesse de la chute est rendue en glissade
			local direction = unitaire(vh, regardPlat())
			vh = direction * math.min(vh.Magnitude + impact * C.FRAPPE_GLISSADE, C.VITESSE_MAX)
			entrerGlissade(false)
			return
		end
	elseif impact > 30 then
		Sons.jouer("atterrissage", { volume = math.clamp(impact / 110, 0.3, 1), variation = 0.08 })
	end
	if accroupi and vh.Magnitude >= C.GLISSADE_VITESSE_MIN then
		entrerGlissade(true)
	end
	if sautMaintenu and not Etat.menuOuvert then
		sautDemandeA = t -- garder Espace enfoncé : on rebondit tout de suite
	end
end

-- Au lieu de pousser dans un mur (et d'y rester collé), on glisse le long.
local function longerMurs(v: Vector3, r: BasePart, dt: number): Vector3
	if v.Magnitude < 1 then
		return v
	end
	local distance = 1.5 + v.Magnitude * dt * 1.5
	for _, hauteur in { -1.5, 0.6 } do
		local direction = unitaire(v, Vector3.zAxis)
		local res = rayon(r.Position + Y * hauteur, direction * distance)
		if res and math.abs(res.Normal.Y) < 0.7 then
			local n = unitaire(horizontal(res.Normal), -direction)
			local d = v:Dot(n)
			if d < 0 then
				v -= n * d
			end
		end
	end
	return v
end

--------------------------------------------------------------------------------
-- Grappin (traction)
--------------------------------------------------------------------------------

local function majGrappin(dt: number, souhait: Vector3)
	local r = racine
	local point = pointGrappin
	if not r or not point then
		mode = "Air"
		return
	end
	local t = os.clock()
	if t < cordeArrivee then
		majAir(dt, souhait) -- la corde est encore en vol
		return
	end
	local vers = point - r.Position
	local v = r.AssemblyLinearVelocity
	-- arrivé (ou on passerait le point pendant cette image)
	if vers.Magnitude < 6 + math.max(0, v:Dot(vers.Unit)) * dt then
		lacherGrappin(false, true)
		return
	elseif t - cordeArrivee > C.GRAPPIN_DUREE_MAX then
		lacherGrappin(false)
		return
	end
	if not cordeTendue then
		-- la corde vient d'accrocher : on part tout de suite, sans temps mort
		cordeTendue = true
		Etat.pointAccroche, Etat.normaleAccroche = if rebordGrappin then rebordGrappin.bord else point, normaleGrappin
		Etat.accroches += 1
		local vers1 = vers.Unit
		v += vers1 * math.max(0, C.GRAPPIN_DEPART - v:Dot(vers1))
	end
	v += vers.Unit * C.GRAPPIN_ACCEL * dt
	if rebordGrappin then
		-- droit au bord du toit : on efface peu à peu ce qui part de côté (sans accélérer)
		local u = vers.Unit
		local long = u * v:Dot(u)
		v = long + (v - long) * math.exp(-7 * dt)
	else
		v += souhait * 50 * dt
	end
	v += Vector3.new(0, -workspace.Gravity * 0.3 * dt, 0)
	commande = limiter(v, C.GRAPPIN_VITESSE_MAX)
end

--------------------------------------------------------------------------------
-- Sons du mouvement
--------------------------------------------------------------------------------

local function creerBoucles()
	for _, b in boucles do
		b:arreter()
	end
	boucles = {
		glissade = Sons.boucle("glissade"),
		mur = Sons.boucle("course_murale"),
		traction = Sons.boucle("grappin_traction"),
		vent = Sons.boucle("vent"),
	}
end

local function majSons(dt: number)
	local r = racine
	if not r then
		return
	end
	local vitesse = r.AssemblyLinearVelocity.Magnitude
	local lissage = 1 - math.exp(-12 * dt)
	local function regler(nom: string, cible: number, vitesseLecture: number?)
		local b = boucles[nom]
		if not b or not b.son then
			return
		end
		local base = (b.son:GetAttribute("VolumeBase") :: number?) or 0.5
		local actuel = if base > 0 then b.son.Volume / base else 0
		b:volume(actuel + (cible - actuel) * lissage)
		if vitesseLecture then
			b:vitesse(vitesseLecture)
		end
	end
	regler("glissade", if mode == "Glissade" then math.clamp(vh.Magnitude / 40, 0.3, 1) else 0, 0.85 + vh.Magnitude / 250)
	regler("mur", if mode == "Mur" then 1 else 0, vitesseMur / 36)
	regler("traction", if mode == "Grappin" and os.clock() >= cordeArrivee then 1 else 0)
	local vent = math.clamp((vitesse - 38) / 75, 0, 1)
	regler("vent", vent, 0.8 + vent * 0.5)

	-- bruits de pas : un pas toutes les quelques studs parcourues au sol
	local vitesseSol = vh.Magnitude
	if mode == "Sol" and vitesseSol > 4 then
		distancePas += vitesseSol * dt
		local foulee = if vitesseSol > C.VITESSE_MARCHE + 2 then 8.5 else 7
		if distancePas >= foulee then
			distancePas -= foulee
			local volume = math.clamp(vitesseSol / C.VITESSE_SPRINT, 0.45, 1.1) * (if accroupi then 0.45 else 1)
			Sons.jouer("pas", { variation = 0.07, volume = volume })
		end
	else
		distancePas = 5 -- le premier pas vient vite après une réception
	end
end

-- Les sons de pas et de saut par défaut de Roblox sont remplacés par les nôtres.
local SONS_PAR_DEFAUT = { Jumping = true, Landing = true, FreeFalling = true, Running = true }
local function gererSonsParDefaut(r: BasePart)
	if Sons.etat() ~= "ok" then
		return
	end
	local function regler(s: Instance)
		if s:IsA("Sound") and SONS_PAR_DEFAUT[s.Name] then
			s.Volume = 0
			s:GetPropertyChangedSignal("Volume"):Connect(function()
				if s.Volume > 0 then
					s.Volume = 0
				end
			end)
		end
	end
	for _, s in r:GetChildren() do
		regler(s)
	end
	r.ChildAdded:Connect(regler)
end

--------------------------------------------------------------------------------
-- Boucle principale (avant chaque pas de la physique)
--------------------------------------------------------------------------------

local function etape(dt: number)
	local h, r, m = humanoide, racine, moteur
	if not h or not r or not m or h.Health <= 0 then
		return
	end
	local t = os.clock()
	local auSol = h.FloorMaterial ~= Enum.Material.Air and t >= forcerAirJusqua
	local va = r.AssemblyLinearVelocity
	local souhait = entreeMouvement()

	-- (doigt) la glissade lancée d'un petit appui est finie : on se relève tout seul
	if glisseSeule and (not accroupi or (mode ~= "Glissade" and mode ~= "Air") or (mode == "Air" and not plongeon and t - appuiGlisse > 0.6)) then
		glisseSeule, accroupi = false, false
	end

	-- recharge des dashs
	if Etat.chargesDash < Etat.chargesDashMax and t >= Etat.prochaineChargeDash then
		Etat.chargesDash += 1
		Etat.prochaineChargeDash = t + rechargeDash()
		Sons.jouer("menu_survol", { groupe = "Interface", volume = 0.6, vitesse = 0.8 })
	end

	-- le grappin se recharge à partir du moment où l'on touche le sol (en l'air, il est illimité)
	if grappinUtilise and auSol and mode ~= "Grappin" then
		grappinUtilise = false
		Etat.grappinPretA = t + C.GRAPPIN_RECHARGE
	end

	verifierTrampoline()

	-- saut demandé (ou en attente : tampon de saut)
	if (t - sautDemandeA <= marge(C.TAMPON_SAUT) or t < sautAuSolJusqua) and sauter(souhait, auSol) then
		sautDemandeA = -10
		sautAuSolJusqua = 0
		auSol = false
	end

	if mode == "Sol" then
		if auSol and grimperDuSol(souhait) then
			tSol = t
		elseif auSol then
			tSol = t
			majSol(dt, souhait)
		else
			mode = "Air"
			Etat.enSprint = false
		end
	elseif mode == "Air" then
		if auSol then
			atterrir()
			if (mode :: Mode) == "Sol" then
				majSol(dt, souhait)
			end
		else
			majAir(dt, souhait)
			if not tenterEscalade(souhait) and not tenterGrimpe(souhait) then
				tenterMur(souhait)
			end
		end
	elseif mode == "Glissade" then
		majGlissade(dt, souhait, auSol)
	elseif mode == "Mur" then
		majMur(dt, souhait, auSol)
	elseif mode == "Dash" then
		if t >= finDash then
			finirDash(auSol)
		else
			commande = longerMurs(dashDirection * C.DASH_VITESSE, r, dt)
		end
	elseif mode == "Grappin" then
		majGrappin(dt, souhait)
	elseif mode == "Escalade" then
		if grimpe then
			majGrimpe(souhait)
		else
			majEscalade()
		end
	end

	-- Applique la vitesse voulue
	planaire = not (mode == "Mur" or mode == "Dash" or mode == "Escalade" or (mode == "Grappin" and t >= cordeArrivee))
	if planaire then
		vh = longerMurs(vh, r, dt)
		-- vraiment bloqué (coin, autre joueur…) : on se cale sur la vitesse réelle
		local reelle = horizontal(va)
		if vh.Magnitude > 10 and reelle:Dot(vh.Unit) < vh.Magnitude * 0.4 then
			tempsBloque += dt
			if tempsBloque > 0.12 then
				vh = reelle
			end
		else
			tempsBloque = 0
		end
		m.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		m.PlaneVelocity = Vector2.new(vh.X, vh.Z)
	else
		tempsBloque = 0
		m.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		m.VectorVelocity = commande
	end
	m.MaxForce = math.max(r.AssemblyMass, 1) * 6000
	m.Enabled = true

	-- L'humanoïde « marche » dans la même direction, à la même vitesse : pas de conflit,
	-- et les animations suivent.
	if controles then
		local cibleH = if planaire then vh else horizontal(commande)
		if cibleH.Magnitude > 0.5 then
			h.WalkSpeed = cibleH.Magnitude
			h:Move(cibleH.Unit, false)
		else
			h.WalkSpeed = C.VITESSE_MARCHE
			h:Move(Vector3.zero, false)
		end
	else
		h.WalkSpeed = math.max(vh.Magnitude, C.VITESSE_MARCHE)
	end

	if mode ~= "Sol" then
		Etat.enSprint = false
	end
	if mode ~= "Air" and mode ~= "Dash" then
		tempsPlane = 0
	end
	Etat.mode = mode
	vyPrecedent = va.Y
	Etat.vitesse = horizontal(va).Magnitude
	Etat.vitesseVerticale = va.Y
	majSons(dt)
end

--------------------------------------------------------------------------------
-- Caméra : champ de vision selon la vitesse, inclinaisons, amorti, balancement
--------------------------------------------------------------------------------

local cameraVraie: CFrame? = nil
local cameraRendue: CFrame? = nil -- ce qu'on vient de rendre à la caméra de Roblox (la différence : le stick ou le doigt)
local tourneAvant = 0 -- de combien la vue a tourné à la dernière image (radians)

local function lacetTangage(l: Vector3): (number, number)
	return math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
end

-- À la souris, Roblox règle la sensibilité tout seul (Armes.client.luau). Au stick et au doigt, non : on refait
-- donc le mouvement de la vue, plus doux quand on vise et tout près d'un adversaire.
-- Un geste vif du doigt tourne plus loin qu'un geste lent : on se retourne d'un coup de pouce, et on vise finement.
-- Jamais en visant, ni quand un adversaire est dans le viseur.
local vitesseDoigt = { 0, 0 } -- pixels par seconde, lissée : le doigt sur l'écran, le doigt sur un bouton
local function virage(doigt: number, pixels: number, dt: number): number
	vitesseDoigt[doigt] += (pixels / math.max(dt, 1e-3) - vitesseDoigt[doigt]) * 0.5
	if not Reglages.valeurs.viragesVifs or Etat.zoomFov or Etat.freinVisee < 0.97 or not auDoigt() then
		return 1
	end
	local v = C.DOIGT_VIRAGE
	return 1 + math.clamp((vitesseDoigt[doigt] - v[1]) / (v[2] - v[1]), 0, 1) * (v[3] - 1)
end

local function adoucir(vraie: CFrame, rendue: CFrame, duree: number): CFrame
	local l0, t0 = lacetTangage(rendue.LookVector)
	local l1, t1 = lacetTangage(vraie.LookVector)
	local dl, dt = (l1 - l0 + math.pi) % (2 * math.pi) - math.pi, t1 - t0
	tourneAvant = math.abs(dl) + math.abs(dt)
	local vif = virage(1, math.deg(tourneAvant), duree) -- (Roblox : 1° par pixel)
	if tourneAvant < 1e-5 or Entrees.genre() == "Clavier" then
		return vraie
	end
	local reglages = Reglages.valeurs
	local zoom = if Etat.zoomFov then math.tan(math.rad(camera.FieldOfView / 2)) / math.tan(math.rad(reglages.fov / 2)) * reglages.sensibiliteVisee else 1
	-- (Roblox tourne la vue de 1° par pixel de doigt : trop vif pour viser, on en garde une partie)
	local k = (if Entrees.genre() == "Tactile" then reglages.sensibiliteTactile * C.VISEE_DOIGT else reglages.sensibilite) * zoom * Etat.freinVisee * vif
	return CFrame.new(vraie.Position) * CFrame.Angles(0, l0 + dl * k, 0) * CFrame.Angles(math.clamp(t0 + dt * k, -1.38, 1.38), 0, 0)
end

-- Juste avant la caméra de Roblox : on lui rend la vraie visée, sans recul ni tremblement.
local function rendreVisee(dt: number)
	local vraie = cameraVraie
	if vraie and not Etat.menuOuvert and camera.CameraType ~= Enum.CameraType.Scriptable then
		local r = racine
		local tourne = Etat.tourner
		tourne *= virage(2, math.deg(tourne.Magnitude) / (C.VISEE_DOIGT * Reglages.valeurs.sensibiliteTactile), dt)
		if tourne ~= Vector2.zero then -- le doigt posé sur un bouton (TIR, SAUT…) tourne aussi la vue
			local l = vraie.LookVector
			vraie = CFrame.new(vraie.Position)
				* CFrame.Angles(0, math.atan2(-l.X, -l.Z) + tourne.X * Etat.freinVisee, 0)
				* CFrame.Angles(math.clamp(math.asin(math.clamp(l.Y, -1, 1)) + tourne.Y * Etat.freinVisee, -1.38, 1.38), 0, 0)
		end
		local actif = Etat.vitesse > 4 or tourneAvant > 1e-3 or tourne ~= Vector2.zero
		local rendue = if r then ViseeAir.corriger(vraie, r.Position + Vector3.new(0, 1.5, 0), dt, actif) else vraie
		camera.CFrame = rendue
		cameraRendue = rendue
	end
	cameraVraie = nil
	Etat.tourner = Vector2.zero
end

local function majCamera(dt: number)
	local h, r = humanoide, racine
	if Etat.menuOuvert or not h or not r then
		return
	end
	local t = os.clock()
	local lissage = 1 - math.exp(-10 * dt)
	local reglages = Reglages.valeurs

	-- champ de vision
	local bonus = math.clamp((Etat.vitesse - C.VITESSE_SPRINT) / (C.VITESSE_MAX * 0.6), 0, 1) * C.FOV_BONUS_MAX
	if t - Etat.dernierDash < 0.2 then
		bonus += 7
	end
	if not reglages.fovVitesse then
		bonus = 0
	end
	local cibleFov = Etat.zoomFov or (reglages.fov + bonus)
	fovActuel += (cibleFov - fovActuel) * (if Etat.zoomFov then 1 - math.exp(-18 * dt) else lissage)
	camera.FieldOfView = fovActuel

	-- inclinaisons : course murale, glissade, déplacement latéral
	local droite = horizontal(camera.CFrame.RightVector)
	local lateral = if planaire and mode ~= "Glissade" then math.clamp(vh:Dot(droite) / 30, -1, 1) else 0
	local cibleInclinaison = if mode == "Mur"
		then Etat.coteMur * C.INCLINAISON_MUR
		elseif mode == "Glissade" then 4
		else -lateral * C.INCLINAISON_STRAFE * (if Etat.zoomFov and mode ~= "Sol" then 0 else 1)
	if not reglages.inclinaison then
		cibleInclinaison = 0
	end
	inclinaison += (cibleInclinaison - inclinaison) * (1 - math.exp(-8 * dt))

	-- La caméra de Roblox repart de l'image précédente : tout ce qu'on lui ajoute s'accumulerait et
	-- déplacerait la visée pour de bon. On garde donc la vraie visée de côté (voir rendreVisee).
	local rendue = cameraRendue
	cameraRendue = nil
	local vraie = if rendue then adoucir(camera.CFrame, rendue, dt) else camera.CFrame
	cameraVraie = vraie
	local vise = Etat.zoomFov ~= nil
	local recul = Etat.recul
	local regard = vraie * CFrame.Angles(math.rad(recul.X), math.rad(recul.Y), 0)
	Etat.regard = regard
	-- tremblements (explosions, dégâts, frappe au sol) : seulement pour l'œil, et presque rien en visant
	local secousse = Etat.secousse
	Etat.secousse = secousse * math.exp(-16 * dt)
	if not reglages.secousses then
		secousse = Vector2.zero
	end
	local part = if vise then 0.25 else 1
	local sx, sy = math.clamp(secousse.X * part, -3, 3), math.clamp(secousse.Y * part, -3, 3)
	camera.CFrame = regard * CFrame.Angles(math.rad(sx), math.rad(sy), math.rad(inclinaison * (if vise then 0.25 else 1)))

	-- hauteur : glissade, accroupi, amorti d'atterrissage, balancement
	local cibleBaisse = if mode == "Glissade" or (accroupi and mode == "Sol") then C.BAISSE_CAMERA_GLISSADE else 0
	baisseCamera += (cibleBaisse - baisseCamera) * (1 - math.exp(-14 * dt))
	ressortV += (-ressortY * 160 - ressortV * 16) * dt
	ressortY += ressortV * dt
	local bx, by = 0, 0
	if reglages.balancement and mode == "Sol" and vh.Magnitude > 4 then
		phaseBalancement += dt * (6 + vh.Magnitude * 0.22)
		local force = math.clamp(vh.Magnitude / C.VITESSE_SPRINT, 0, 1) * (if Etat.zoomFov then 0.15 else 1)
		bx = math.sin(phaseBalancement) * 0.06 * force
		by = math.abs(math.cos(phaseBalancement)) * 0.1 * force
	end
	local decale = Vector3.new(bx, -baisseCamera + math.clamp(ressortY * 0.45, -1.2, 0.6) - by, 0)
	-- collé à un mur : la caméra s'écarte du décor qui dépasse
	local ecart = Degager.ecart(r.Position + Y * (1.5 + decale.Y), dt)
	h.CameraOffset = decale + r.CFrame:VectorToObjectSpace(ecart)

	-- point visé par le grappin (pour l'interface)
	if grappinPret(t) then
		if t >= prochaineCible then -- (au doigt, l'aide regarde tout autour du viseur : vingt fois par seconde suffisent)
			prochaineCible = if auDoigt() then t + 0.05 else t
			local cible, assistee, _, rebord = choisirGrappin(false)
			Etat.cibleGrappin = if rebord then rebord.bord else cible
			Etat.cibleGrappinToit = rebord ~= nil
			Etat.cibleGrappinAssistee = assistee
		end
	else
		Etat.cibleGrappin = nil
		Etat.cibleGrappinToit = false
		Etat.cibleGrappinAssistee = false
	end

	-- la corde file vers sa cible
	local b, point = bout, pointGrappin
	if b and point then
		local a0 = r:FindFirstChild("AttacheCorde") :: Attachment?
		local depart = if a0 then a0.WorldPosition else r.Position
		local duree = math.max(cordeArrivee - debutGrappin, 1e-3)
		local avance = math.clamp((t - debutGrappin) / duree, 0, 1)
		b.WorldPosition = depart:Lerp(point, avance)
		local c = corde
		if c then
			c.mou = (1 - avance) * 2.5
		end
	end
end

--------------------------------------------------------------------------------
-- Touches
--------------------------------------------------------------------------------

local function agir(nom: string, debut: boolean, fin: boolean): Enum.ContextActionResult
	if Etat.menuOuvert then
		sautMaintenu, accroupi, sprintTouche = false, false, false
		return Enum.ContextActionResult.Pass
	end
	if Etat.fige and nom ~= "HookshotSprint" :: string then
		-- avant le départ d'une manche : seul un saut gardé enfoncé compte, il part au signal
		sautMaintenu = debut and nom == "HookshotSaut"
		return Enum.ContextActionResult.Sink
	end
	if nom == "HookshotSaut" then
		if debut then
			sautMaintenu = true
			sautDemandeA = os.clock()
			if glisseSeule then
				glisseSeule, accroupi = false, false -- (on se relève pour sauter)
			end
		elseif fin then
			sautMaintenu = false
		end
	elseif nom == "HookshotSprint" then
		sprintTouche = debut or (not fin and sprintTouche)
	elseif nom == "HookshotGlisser" then
		if debut then
			accroupi = true
			if mode == "Sol" and vh.Magnitude >= C.GLISSADE_VITESSE_MIN then
				entrerGlissade(true)
			elseif mode == "Air" then
				tenterPlongeon()
			end
		elseif fin then
			accroupi = false
		end
	elseif nom == "HookshotDash" then
		if debut then
			tenterDash(entreeMouvement())
		end
	elseif nom == "HookshotGrappin" then
		if debut then
			lancerGrappin()
		end
	end
	return Enum.ContextActionResult.Sink
end
local function action(nom: string, etatEntree: Enum.UserInputState, _entree: InputObject): Enum.ContextActionResult
	return agir(nom, etatEntree == Enum.UserInputState.Begin, etatEntree == Enum.UserInputState.End or etatEntree == Enum.UserInputState.Cancel)
end
Etat.replacer = function(cf: CFrame)
	local r = racine
	local perso = joueur.Character
	if not r or not perso then
		return
	end
	if pointGrappin then
		lacherGrappin(false)
	end
	vh = Vector3.zero
	plongeon = false
	mode = "Air"
	Etat.mode, Etat.coteMur, Etat.grappinPretA = "Air", 0, 0
	Etat.chargesDash = Etat.chargesDashMax
	doubleSautDispo = true
	perso:PivotTo(cf)
	r.AssemblyLinearVelocity = Vector3.zero
	-- on regarde vers la suite
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + cf.LookVector)
	cameraVraie = nil
end
for _, nom in { "HookshotSaut", "HookshotDash", "HookshotGrappin" } do
	Etat.commandes[nom] = function(debut: boolean)
		agir(nom, debut, not debut)
	end
end

-- GLISSE au doigt : un petit appui fait toute la glissade (le pouce repart aussitôt viser ou sauter) ;
-- garder le doigt dessus marche comme au clavier. En pleine glissade, un nouvel appui la relance.
Etat.commandes.HookshotGlisser = function(debut: boolean)
	local t = os.clock()
	if debut then
		local relance = glisseSeule and mode == "Glissade"
		glisseSeule, appuiGlisse = false, t
		if relance then
			entrerGlissade(true)
		else
			agir("HookshotGlisser", true, false)
		end
	elseif accroupi and t - appuiGlisse < C.DOIGT_APPUI and (mode == "Glissade" or mode == "Air") then
		glisseSeule = true
	else
		agir("HookshotGlisser", false, true)
	end
end

local PRIORITE = Enum.ContextActionPriority.High.Value
ContextActionService:BindActionAtPriority("HookshotSaut", action, false, PRIORITE, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
ContextActionService:BindActionAtPriority("HookshotSprint", action, false, PRIORITE, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:BindActionAtPriority("HookshotGlisser", action, false, PRIORITE, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
ContextActionService:BindActionAtPriority("HookshotDash", action, false, PRIORITE, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)
ContextActionService:BindActionAtPriority("HookshotGrappin", action, false, PRIORITE, Enum.KeyCode.E, Enum.KeyCode.ButtonY)

-- Secours : le bouton de saut de Roblox, si le nôtre (Tactile.client.luau) n'est pas là (le saut au sol est natif)
local dernierJumpRequest = 0
UserInputService.JumpRequest:Connect(function()
	if Etat.boutonSaut or not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled or Etat.menuOuvert or Etat.fige then
		return
	end
	local t = os.clock()
	if t - dernierJumpRequest > 0.25 and mode ~= "Sol" and mode ~= "Glissade" then
		dernierJumpRequest = t
		sautDemandeA = t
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
	grappinUtilise = false
	h.UseJumpPower = false
	h.JumpHeight = C.HAUTEUR_SAUT
	h.WalkSpeed = C.VITESSE_MARCHE
	h.AutoRotate = true
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)

	-- pas de frottement contre les murs : on glisse dessus au lieu d'y rester accroché
	local sansFrottement = PhysicalProperties.new(0.7, 0, 0, 100, 1)
	local function lisser(d: Instance)
		if d:IsA("BasePart") then
			d.CustomPhysicalProperties = sansFrottement
		end
	end
	for _, d in perso:GetDescendants() do
		lisser(d)
	end
	perso.DescendantAdded:Connect(lisser)

	local attache = Instance.new("Attachment")
	attache.Name = "AttacheMouvement"
	attache.Parent = r
	local attacheCorde = Instance.new("Attachment")
	attacheCorde.Name = "AttacheCorde"
	attacheCorde.Position = Vector3.new(-0.8, 0.6, -0.6)
	attacheCorde.Parent = r

	local lv = Instance.new("LinearVelocity")
	lv.Name = "MoteurMouvement"
	lv.Attachment0 = attache
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	lv.MaxForce = math.max(r.AssemblyMass, 1) * 6000
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PlaneVelocity = Vector2.zero
	lv.Enabled = true
	lv.Parent = r

	humanoide, racine, moteur = h, r, lv
	mode = "Sol"
	vh = Vector3.zero
	commande = Vector3.zero
	plongeon = false
	Etat.mode = "Sol"
	Etat.chargesDash = C.DASH_CHARGES
	Etat.chargesDashMax = C.DASH_CHARGES
	Etat.grappinPretA = 0
	Etat.coteMur = 0
	doubleSautDispo = true
	sautUtilise = false
	fovActuel = Reglages.valeurs.fov
	majFiltre()
	creerBoucles()
	gererSonsParDefaut(r)

	h.StateChanged:Connect(function(_, nouveau)
		if nouveau == Enum.HumanoidStateType.Jumping then
			surSautNatif()
		end
	end)

	h.Died:Once(function()
		retirerCorde()
		if pointGrappin then
			pointGrappin = nil
			Remotes.Grappin:FireServer(nil)
		end
		lv.Enabled = false
		for _, b in boucles do
			b:arreter()
		end
		boucles = {}
		humanoide, racine, moteur = nil, nil, nil
	end)
end

-- Au début d'une manche, la caméra de Roblox repart penchée vers le sol, et de travers si le corps arrive avant sa place.
-- Dès que le serveur l'a posé (il le tient immobile pendant le compte à rebours), on regarde droit devant, une seule fois.
local function regarderDevant(perso: Model)
	local r = perso:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local limite = os.clock() + 3
	-- (le menu ou le ralenti de fin peuvent tenir encore la caméra : elle ne se remet à zéro qu'une fois rendue)
	while r and (not r.Anchored or camera.CameraType == Enum.CameraType.Scriptable) and os.clock() < limite and perso.Parent do
		task.wait()
	end
	task.wait(0.05) -- (une image ou deux : la caméra de Roblox a fait sa remise à zéro)
	if not r or not r.Anchored or joueur.Character ~= perso or not joueur:GetAttribute("Duel") or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local devant = r.CFrame.LookVector
	local plat = Vector3.new(devant.X, 0, devant.Z)
	if plat.Magnitude > 0.05 then
		local p = camera.CFrame.Position
		camera.CFrame = CFrame.lookAt(p, p + plat)
		cameraVraie, cameraRendue = nil, nil
	end
end

joueur.CharacterAdded:Connect(surPersonnage)
joueur.CharacterAdded:Connect(regarderDevant)
if joueur.Character then
	task.spawn(surPersonnage, joueur.Character)
end

RunService.PreSimulation:Connect(etape)
RunService:BindToRenderStep("HookshotVraieVisee", Enum.RenderPriority.Camera.Value - 1, rendreVisee)
RunService:BindToRenderStep("HookshotCamera", Enum.RenderPriority.Camera.Value + 1, majCamera)
