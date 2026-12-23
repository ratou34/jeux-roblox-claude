--!strict
-- 🤖 LES BOTS : ils complètent la partie quand il n'y a pas assez de joueurs.
-- Ils courent, bondissent de toit en toit (avec leur grappin), choisissent leur arme selon la
-- distance et visent… plus ou moins bien. Tout passe par le même combat que les joueurs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Economie = require(ReplicatedStorage.Shared.Economie)
local StylesBots = require(ReplicatedStorage.Shared.StylesBots)
local Titres = require(ReplicatedStorage.Shared.Titres)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Combat = require(script.Parent.Combat)

local B = Config.BOTS

local Bots = {}

-- Donnés par le mode Surtension : ce qu'un bot doit faire (« prendre », « chasser », « fuir ») et où
Bots.consigne = nil :: ((bot: Instance) -> (string?, Vector3?))?
Bots.porteur = nil :: (() -> Instance?)?

local NOMS = { "Nova", "Zéphyr", "Kobalt", "Ryx", "Mistral", "Echo", "Vulkan", "Orion", "Pixel", "Saphir", "Turbo", "Lynx" }
local COULEURS = {
	Color3.fromRGB(0, 220, 255), Color3.fromRGB(255, 60, 170), Color3.fromRGB(255, 180, 40), Color3.fromRGB(120, 90, 255),
	Color3.fromRGB(60, 240, 140), Color3.fromRGB(255, 90, 50),
}

type Bond = { depart: Vector3, vitesse: Vector3, debut: number, duree: number, corde: boolean }
type Cerveau = {
	bot: Instance,
	perso: Model?,
	hum: Humanoid?,
	racine: BasePart?,
	tete: BasePart?,
	orientation: AlignOrientation?,
	pistes: { [string]: AnimationTrack },
	pisteActive: string,
	niveau: number, -- 0 (débutant) à 1 (très bon)
	style: StylesBots.Style?, -- en duel : sa façon de jouer
	points: { Vector3 }, -- les endroits où il peut aller
	chemins: { { number } }?, -- en duel : de chaque endroit, ceux qu'on atteint directement
	cible: Instance?,
	vueDepuis: number, -- date où la cible est devenue visible
	visible: boolean,
	reaction: number,
	objectif: Vector3?,
	objectifJusqua: number,
	bond: Bond?,
	rafaleJusqua: number,
	pauseJusqua: number,
	changementArme: number,
	prochainePensee: number,
	esquive: number,
	immobile: number,
	dernierePos: Vector3,
	elan: Vector3?, -- dash d'esquive en cours
	elanJusqua: number,
	prochainElan: number,
	glisseJusqua: number,
	vuLe: number, -- la dernière fois que la cible était en vue
	signale: Instance?, -- l'ennemi que son coéquipier lui a montré, et jusqu'à quand il y pense
	signaleJusqua: number,
}

local cerveaux: { [Instance]: Cerveau } = {}
local points: { Vector3 } = {} -- la grande arène
local PAS_MAX = 84 -- un déplacement (course ou bond) fait au plus cette distance
local alea = Random.new()
local numero = 0 -- chaque bot a son propre nom d'objet, même si deux duels ont chacun leur « Nova »
local surMort: (Instance) -> () = function() end

local decor = RaycastParams.new()
decor.FilterType = Enum.RaycastFilterType.Include

--------------------------------------------------------------------------------
-- La carte : où peut-on se tenir debout ?
--------------------------------------------------------------------------------

-- Relève les endroits où l'on tient debout, sur une grille autour de `centre`.
local function releverPoints(liste: { Vector3 }, centre: Vector3, demi: Vector2, pas: number, haut: number, vide: number, garder: ((number, number) -> boolean)?)
	for dx = -demi.X, demi.X, pas do
		for dz = -demi.Y, demi.Y, pas do
			if not garder or garder(dx, dz) then
				local x, z = centre.X + dx, centre.Z + dz
				local y = haut
				for _ = 1, 4 do
					local touche = workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, vide - y, 0), decor)
					if not touche or touche.Position.Y < vide + 6 then
						break
					end
					local p = touche.Position + Vector3.new(0, 3, 0)
					if touche.Normal.Y > 0.9 and not workspace:Raycast(p, Vector3.new(0, 5, 0), decor) then
						-- assez de place autour des pieds : on évite les rebords très fins
						local appuis = 0
						for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
							if workspace:Raycast(p + d * 2.2, Vector3.new(0, -4.5, 0), decor) then
								appuis += 1
							end
						end
						if appuis >= 3 then
							table.insert(liste, p)
						end
					end
					y = touche.Position.Y - 5
				end
			end
		end
	end
end

function Bots.preparerCarte(apparitions: { CFrame }, vide: number)
	table.clear(points)
	local arene = workspace:FindFirstChild("Arene")
	decor.FilterDescendantsInstances = Lieux.solides()
	local rayon, haut = 40, 0
	for _, cf in apparitions do
		rayon = math.max(rayon, Vector3.new(cf.X, 0, cf.Z).Magnitude)
		haut = math.max(haut, cf.Y)
		table.insert(points, cf.Position)
	end
	haut += 34
	-- on reste à l'intérieur des murs invisibles qui bordent la carte
	local bords: { CFrame } = {}
	if arene then
		for _, mur in arene:GetChildren() do
			if mur.Name == "Limite" and mur:IsA("BasePart") then
				table.insert(bords, mur.CFrame)
			end
		end
	end
	local function dedans(x: number, z: number): boolean
		for _, cf in bords do
			local dehors = Vector3.new(cf.X, 0, cf.Z)
			if Vector3.new(x, 0, z):Dot(dehors.Unit) > dehors.Magnitude - 9 then
				return false
			end
		end
		return true
	end
	releverPoints(points, Vector3.zero, Vector2.new(rayon, rayon), if rayon > 170 then 13 else 11, haut, vide, function(x: number, z: number)
		return x * x + z * z < (rayon + 6) ^ 2 and dedans(x, z)
	end)
end

-- Une arène de duel : `demi` = demi-largeur et demi-longueur autour du centre
function Bots.releverArene(centre: Vector3, demi: Vector2, haut: number, vide: number): { Vector3 }
	local liste: { Vector3 } = {}
	decor.FilterDescendantsInstances = Lieux.solides()
	releverPoints(liste, centre, demi, 7, haut, vide, nil)
	return liste
end

-- Un endroit où l'on tient debout, à moins de `rayon` studs du centre de la carte
function Bots.endroit(rayon: number): Vector3
	for _ = 1, 60 do
		local p = points[alea:NextInteger(1, math.max(1, #points))]
		if p and Vector3.new(p.X, 0, p.Z).Magnitude < rayon then
			return p
		end
	end
	return points[1] or Vector3.new(0, 10, 0)
end

-- Le sol sous un point, à hauteur de personnage (nil s'il n'y en a pas)
function Bots.solSous(p: Vector3): Vector3?
	local touche = workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -200, 0), decor)
	return if touche then touche.Position + Vector3.new(0, 3, 0) else nil
end

function Bots.nombreDePoints(): number
	return #points
end

--------------------------------------------------------------------------------
-- Le corps
--------------------------------------------------------------------------------

local ANIMATIONS = {
	Repos = "rbxassetid://507766388",
	Course = "rbxassetid://507767714",
	Saut = "rbxassetid://507765000",
	Chute = "rbxassetid://507767968",
	Arme = "rbxassetid://507768375",
}

-- Si Roblox ne peut pas fabriquer un avatar (hors ligne), un corps simple en blocs
local function corpsSimple(): Model
	local m = Instance.new("Model")
	local function part(nom: string, taille: Vector3, position: Vector3): Part
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = CFrame.new(position)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local racine = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero)
	racine.Transparency = 1
	racine.CanCollide = false
	local torse = part("Torso", Vector3.new(2, 2, 1), Vector3.zero)
	local membres = {
		{ part("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0)), "Neck", Vector3.new(0, 1, 0) },
		{ part("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 0, 0)), "Left Shoulder", Vector3.new(-1, 0.5, 0) },
		{ part("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 0, 0)), "Right Shoulder", Vector3.new(1, 0.5, 0) },
		{ part("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, -2, 0)), "Left Hip", Vector3.new(-0.5, -1, 0) },
		{ part("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, -2, 0)), "Right Hip", Vector3.new(0.5, -1, 0) },
	} :: { { any } }
	local function moteur(nom: string, a: BasePart, b: BasePart, pivot: Vector3)
		local j = Instance.new("Motor6D")
		j.Name = nom
		j.Part0 = a
		j.Part1 = b
		j.C0 = a.CFrame:Inverse() * CFrame.new(pivot)
		j.C1 = b.CFrame:Inverse() * CFrame.new(pivot)
		j.Parent = a
	end
	moteur("RootJoint", racine, torse, Vector3.zero)
	for _, d in membres do
		moteur(d[2], torse, d[1], d[3])
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.Parent = m
	m.PrimaryPart = racine
	return m
end

local function fabriquerCorps(couleur: Color3): Model
	local desc = Instance.new("HumanoidDescription")
	local sombre = Color3.fromRGB(44, 48, 60)
	desc.HeadColor = Color3.fromRGB(70, 76, 92)
	desc.TorsoColor = sombre
	desc.LeftArmColor = Color3.fromRGB(70, 76, 92)
	desc.RightArmColor = Color3.fromRGB(70, 76, 92)
	desc.LeftLegColor = sombre
	desc.RightLegColor = sombre
	local ok, modele: any = pcall(function()
		return (Players :: any):CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	local m: Model = if ok and modele then modele else corpsSimple()
	if not ok then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				p.Color = sombre
			end
		end
	end
	-- une armure légère à sa couleur : visière, plastron, épaulières
	local function plaque(sur: string, autre: string, taille: Vector3, cf: CFrame, neon: boolean)
		local base = (m:FindFirstChild(sur) or m:FindFirstChild(autre)) :: BasePart?
		if base then
			local p = Instance.new("Part")
			p.Name = "Armure"
			p.Size = taille
			p.CFrame = base.CFrame * cf
			p.Color = if neon then couleur else Color3.fromRGB(26, 28, 36)
			p.Material = if neon then Enum.Material.Neon else Enum.Material.Metal
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = base
			w.Part1 = p
			w.Parent = p
			p.Parent = m
		end
	end
	plaque("Head", "Head", Vector3.new(1.05, 0.32, 0.3), CFrame.new(0, 0.1, -0.52), true)
	plaque("Head", "Head", Vector3.new(1.3, 0.5, 1.3), CFrame.new(0, 0.48, 0), false)
	plaque("UpperTorso", "Torso", Vector3.new(1.7, 1.1, 0.35), CFrame.new(0, 0.1, -0.5), false)
	plaque("UpperTorso", "Torso", Vector3.new(0.9, 0.16, 0.4), CFrame.new(0, 0.25, -0.52), true)
	plaque("UpperTorso", "Torso", Vector3.new(1.2, 1.2, 0.5), CFrame.new(0, 0.1, 0.65), false)
	plaque("UpperTorso", "Torso", Vector3.new(0.2, 1, 0.2), CFrame.new(0, 0.1, 0.92), true)
	plaque("LeftUpperArm", "Left Arm", Vector3.new(1.15, 0.5, 1.15), CFrame.new(-0.05, 0.4, 0), false)
	plaque("RightUpperArm", "Right Arm", Vector3.new(1.15, 0.5, 1.15), CFrame.new(0.05, 0.4, 0), false)
	return m
end

local function jouer(c: Cerveau, nom: string)
	if c.pisteActive == nom then
		return
	end
	local avant = c.pistes[c.pisteActive]
	if avant then
		avant:Stop(0.15)
	end
	c.pisteActive = nom
	local piste = c.pistes[nom]
	if piste then
		piste:Play(0.15)
	end
end

function Bots.apparaitre(bot: Instance, cf: CFrame)
	local c = cerveaux[bot]
	if not c or not bot.Parent then
		return
	end
	if c.perso then
		c.perso:Destroy()
	end
	local perso = fabriquerCorps(bot:GetAttribute("Couleur") :: Color3)
	if cerveaux[bot] ~= c or not bot.Parent then
		perso:Destroy() -- retiré pendant la fabrication
		return
	end
	perso.Name = Combattants.nom(bot)
	perso:SetAttribute("Bot", bot.Name)
	local hum = perso:FindFirstChildOfClass("Humanoid") :: Humanoid
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayName = Combattants.nom(bot)
	hum.MaxHealth = Config.PARTIE.VIE_MAX
	hum.Health = Config.PARTIE.VIE_MAX
	hum.WalkSpeed = B.VITESSE
	hum.UseJumpPower = false
	hum.JumpHeight = Config.MOUVEMENT.HAUTEUR_SAUT
	hum.AutoRotate = false
	perso:PivotTo(cf)
	perso.Parent = workspace
	-- la Folie du jour : ce bot saute plus haut, et tombe plus lentement
	local folie = Folies.de(bot)
	if folie then
		hum.JumpHeight *= folie.saut or 1
	end

	local existante = racine:FindFirstChild("RootAttachment") :: Attachment?
	local attache: Attachment = existante or Instance.new("Attachment")
	if not existante then
		attache.Parent = racine
	end
	local orientation = Instance.new("AlignOrientation")
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attache
	orientation.RigidityEnabled = false
	orientation.Responsiveness = 45
	orientation.MaxTorque = 1e6
	orientation.CFrame = cf.Rotation
	orientation.Parent = racine
	if folie and folie.gravite then
		local portance = Instance.new("VectorForce")
		portance.Attachment0 = attache
		portance.RelativeTo = Enum.ActuatorRelativeTo.World
		portance.ApplyAtCenterOfMass = true
		portance.Force = Vector3.new(0, racine.AssemblyMass * workspace.Gravity * (1 - folie.gravite), 0)
		portance.Parent = racine
	end

	local v = bot:FindFirstChild("Personnage") :: ObjectValue
	v.Value = perso
	c.perso, c.hum, c.racine, c.orientation = perso, hum, racine, orientation
	c.tete = (perso:FindFirstChild("Head") or racine) :: BasePart
	c.cible = nil
	c.bond = nil
	c.objectif = nil
	c.visible = false
	c.immobile, c.dernierePos = 0, cf.Position
	c.elan, c.glisseJusqua = nil, 0
	c.pauseJusqua = os.clock() + 1
	c.pistes, c.pisteActive = {}, ""
	if hum.RigType == Enum.HumanoidRigType.R15 then
		pcall(function()
			local animateur = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animateur.Parent = hum
			for nom: string, id: string in ANIMATIONS :: { [string]: string } do
				local a = Instance.new("Animation")
				a.AnimationId = id
				local piste = (animateur :: Animator):LoadAnimation(a)
				piste.Looped = nom ~= "Saut"
				piste.Priority = if nom == "Arme" then Enum.AnimationPriority.Action elseif nom == "Repos" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
				c.pistes[nom] = piste
			end
			c.pistes.Arme:Play()
		end)
	end
	pcall(function()
		racine:SetNetworkOwner(nil)
	end)
	hum.Died:Once(function()
		if v.Value == perso then
			surMort(bot)
			task.delay(2.5, function()
				if v.Value == perso then
					v.Value = nil
				end
				perso:Destroy()
			end)
		end
	end)
	if not bot:GetAttribute("Duel") then -- en duel, personne ne tire avant la fin du compte à rebours
		local bouclier = Instance.new("ForceField")
		bouclier.Parent = perso
		task.delay(Config.PARTIE.PROTECTION, function()
			bouclier:Destroy()
		end)
	end
	Combat.preparerPersonnage(bot)
end

--------------------------------------------------------------------------------
-- Ajouter et retirer des bots
--------------------------------------------------------------------------------

local function skinAuHasard(): string
	-- les bots montrent les beaux skins : autant en profiter
	return Armes3D.skins[alea:NextInteger(1, #Armes3D.skins)].id
end

-- `duel` : son duel, son équipe, son niveau et les endroits de son arène (sinon : la grande arène)
export type PourDuel = { id: string, equipe: number, niveau: number, points: { Vector3 }, chemins: { { number } }, trophees: number }

function Bots.ajouter(duel: PourDuel?): Instance
	local dossier = Combattants.dossierBots()
	if not dossier then
		local d = Instance.new("Folder")
		d.Name = "Bots"
		d.Parent = ReplicatedStorage
		dossier = d
	end
	local pris: { [string]: boolean } = {}
	for _, b in Combattants.bots() do
		if b:GetAttribute("Duel") == (if duel then duel.id else nil) then
			pris[Combattants.nom(b)] = true
		end
	end
	local nom = "Bot"
	local decalage = alea:NextInteger(0, #NOMS - 1)
	for i = 1, #NOMS do
		local essai = NOMS[(i + decalage) % #NOMS + 1]
		if not pris[essai] then
			nom = essai
			break
		end
	end
	local bot = Instance.new("Configuration")
	numero += 1
	bot.Name = `Bot_{nom}_{numero}`
	bot:SetAttribute("Nom", nom)
	bot:SetAttribute("Couleur", COULEURS[alea:NextInteger(1, #COULEURS)])
	bot:SetAttribute("Niveau", alea:NextInteger(1, 40))
	local style: StylesBots.Style? = nil
	if duel then
		bot:SetAttribute("Duel", duel.id)
		bot:SetAttribute("Equipe", duel.equipe)
		bot:SetAttribute("Trophees", duel.trophees)
		style = StylesBots.liste[alea:NextInteger(1, #StylesBots.liste)]
		bot:SetAttribute("Style", (style :: StylesBots.Style).id)
		if alea:NextNumber() < 0.7 then -- un titre ordinaire : les rares se méritent
			bot:SetAttribute("Titre", Titres.liste[alea:NextInteger(1, 10)].id)
		end
		bot:SetAttribute("Force", Config.DUEL.FORCE_BOTS[1] + (Config.DUEL.FORCE_BOTS[2] - Config.DUEL.FORCE_BOTS[1]) * duel.niveau)
	end
	for _, arme in Armes.ORDRE do
		bot:SetAttribute("Skin_" .. arme, skinAuHasard())
	end
	local function courants(genre: string) -- (jamais ceux des saisons : il faut les avoir gagnés)
		local liste = {}
		for _, c in Economie.cosmetiques(genre) do
			if not c.saison then
				table.insert(liste, c)
			end
		end
		return liste
	end
	local elims = courants("elim")
	bot:SetAttribute("Cosmetique_elim", if #elims > 0 and alea:NextNumber() < 0.6 then elims[alea:NextInteger(1, #elims)].cle else "")
	for _, genre in { "trainee", "corde" } do
		local liste = courants(genre)
		bot:SetAttribute("Cosmetique_" .. genre, if #liste > 0 and alea:NextNumber() < 0.45 then liste[alea:NextInteger(1, #liste)].cle else "")
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, s in { "Élims", "Morts" } do
		local v = Instance.new("IntValue")
		v.Name = s
		v.Parent = stats
	end
	stats.Parent = bot
	local corps = Instance.new("ObjectValue")
	corps.Name = "Personnage"
	corps.Parent = bot
	cerveaux[bot] = {
		bot = bot, perso = nil, hum = nil, racine = nil, tete = nil, orientation = nil, pistes = {}, pisteActive = "",
		niveau = if duel then duel.niveau else alea:NextNumber(), style = style, points = if duel then duel.points else points, signale = nil, signaleJusqua = 0, chemins = if duel then duel.chemins else nil, cible = nil, vueDepuis = 0, visible = false, reaction = 0.5, objectif = nil, objectifJusqua = 0,
		bond = nil, rafaleJusqua = 0, pauseJusqua = 0, changementArme = 0, prochainePensee = 0, esquive = 1, immobile = 0, dernierePos = Vector3.zero,
		elan = nil, elanJusqua = 0, prochainElan = 0, glisseJusqua = 0, vuLe = os.clock(),
	}
	bot.Parent = dossier
	return bot
end

function Bots.retirer(bot: Instance)
	local c = cerveaux[bot]
	cerveaux[bot] = nil
	Combat.oublier(bot)
	if c and c.perso then
		c.perso:Destroy()
	end
	bot:Destroy()
end

--------------------------------------------------------------------------------
-- Réfléchir
--------------------------------------------------------------------------------

local function versTousLesEcrans(remote: RemoteEvent, bot: Instance, quoi: any)
	Combat.diffuser(remote, bot, bot, quoi)
end

local function voit(c: Cerveau, perso: Model): (boolean, Vector3)
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine or not c.tete then
		return false, Vector3.zero
	end
	local vers = racine.Position - c.tete.Position
	if vers.Magnitude > B.PORTEE_VUE then
		return false, racine.Position
	end
	return workspace:Raycast(c.tete.Position, vers, decor) == nil, racine.Position
end

local function vivant(perso: Model?): boolean
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

-- Combien d'autres bots visent déjà cette cible ? (sans ça, tous s'acharnent sur le même joueur)
local function poursuivants(cible: Instance, sauf: Cerveau): number
	local n = 0
	for _, autre in cerveaux do
		if autre ~= sauf and autre.cible == cible and autre.visible then
			n += 1
		end
	end
	return n
end

-- Un joueur qui perd est visé moins bien, un joueur qui domine un peu mieux (1 = normal)
local function adaptation(cible: Instance?): number
	if not cible or Combattants.estBot(cible) then
		return 1
	end
	local ratio = (Combattants.score(cible, "Élims") + 3) / (Combattants.score(cible, "Morts") + 3)
	return math.clamp(1 / ratio, B.ADAPTATION[1], B.ADAPTATION[2])
end

local function choisirCible(c: Cerveau)
	local meilleure: Instance?, meilleurScore, meilleurVu = nil, math.huge, false
	local agresseur = Combat.dernierAttaquant(c.bot, 3)
	local ici = (c.racine :: BasePart).Position
	local porteur = if Bots.porteur then Bots.porteur() else nil
	for _, autre in Combattants.autour(c.bot) do
		local perso = Combattants.personnage(autre)
		if autre ~= c.bot and perso and not Combattants.allies(autre, c.bot) and vivant(perso) and not perso:FindFirstChildOfClass("ForceField") then
			local vu, position = voit(c, perso)
			local score = (position - ici).Magnitude + (if vu then 0 else 110) - (if autre == agresseur then 60 else 0) - (if autre == c.cible then 25 else 0) + math.min(3, poursuivants(autre, c)) * B.MEUTE - (if autre == porteur then 90 else 0) - (if autre == c.signale and os.clock() < c.signaleJusqua then 150 else 0)
			if score < meilleurScore then
				meilleure, meilleurScore, meilleurVu = autre, score, vu
			end
		end
	end
	if meilleure ~= c.cible or (meilleurVu and not c.visible) then
		c.vueDepuis = os.clock()
		c.reaction = B.REACTION[2] + (B.REACTION[1] - B.REACTION[2]) * c.niveau + alea:NextNumber(-0.08, 0.15)
	end
	c.cible, c.visible = meilleure, meilleurVu
	if meilleurVu then
		c.vuLe = os.clock()
	end
end

-- Son coéquipier lui montre un ennemi (2V2)
function Bots.signaler(bot: Instance, cible: Instance)
	local c = cerveaux[bot]
	if c then
		c.signale, c.signaleJusqua = cible, os.clock() + 6
	end
end

-- Peut-on y aller en courant ? (du sol sur tout le chemin, et pas de mur)
local function cheminDirect(a: Vector3, b: Vector3): boolean
	local vers = b - a
	if math.abs(vers.Y) > 14 then
		return false
	end
	if workspace:Raycast(a, vers, decor) then
		return false
	end
	local n = math.ceil(vers.Magnitude / 5)
	for i = 1, n - 1 do
		if not workspace:Raycast(a + vers * (i / n) + Vector3.new(0, 1, 0), Vector3.new(0, -9, 0), decor) then
			return false
		end
	end
	return true
end

-- Peut-on vraiment y aller en marchant ? Un endroit presque au-dessus de nous ne s'atteint que d'un bond
-- (sinon le bot se croit arrivé dès qu'il est dessous, et n'en bouge plus)
local function aPied(a: Vector3, b: Vector3): boolean
	local vers = b - a
	local plat = Vector3.new(vers.X, 0, vers.Z).Magnitude
	return plat > 4 and vers.Y < math.max(2.5, plat * 0.8) and cheminDirect(a, b)
end

-- La part de gravité que subit ce bot (1 : normale)
local function gravite(c: Cerveau): number
	local folie = Folies.de(c.bot)
	return if folie then folie.gravite or 1 else 1
end

-- Un bond en cloche qui arrive pile sur b, sans rien toucher en route
-- (`part` : la part de gravité qui reste, avec la Folie du jour ; on vole alors plus lentement, au même endroit)
local function calculerBond(a: Vector3, b: Vector3, part: number?): Bond?
	local g = workspace.Gravity * (part or 1)
	local lenteur = 1 / math.sqrt(part or 1)
	local d = (b - a).Magnitude
	for _, base in { 0.55 + d / 75, 0.85 + d / 65, 1.3 + d / 60 } do
		local duree = base * lenteur
		local v = (b - a) / duree + Vector3.new(0, g * duree / 2, 0)
		if v.Magnitude < 150 then
			local libre = true
			local avant = a
			for i = 1, 8 do
				local t = duree * i / 8.4
				local p = a + v * t - Vector3.new(0, g * t * t / 2, 0)
				if workspace:Raycast(avant, p - avant, decor) then
					libre = false
					break
				end
				avant = p
			end
			if libre then
				return { depart = a, vitesse = v, debut = os.clock(), duree = duree, corde = d > 34 }
			end
		end
	end
	return nil
end

-- Relie les endroits d'une petite arène entre eux (en courant, ou d'un bond pour monter et descendre)
function Bots.relier(liste: { Vector3 }): { { number } }
	local chemins: { { number } } = {}
	for i, a in liste do
		local voisins: { number } = {}
		for j, b in liste do
			local d = b - a
			local plat = Vector3.new(d.X, 0, d.Z).Magnitude
			if i ~= j and plat < 15 and (cheminDirect(a, b) or (math.abs(d.Y) > 3 and math.abs(d.Y) < 40 and calculerBond(a, b) ~= nil)) then
				table.insert(voisins, j)
			end
		end
		chemins[i] = voisins
	end
	return chemins
end

-- Les endroits à traverser pour aller de `a` à `b` (nil : pas de chemin connu)
local function trouverChemin(c: Cerveau, a: Vector3, b: Vector3): { Vector3 }?
	local chemins = c.chemins
	if not chemins then
		return nil
	end
	local depart, arrivee, da, db = 0, 0, math.huge, math.huge
	for i, p in c.points do
		-- (un endroit à une autre hauteur est « plus loin » qu'il n'y paraît)
		local ea, eb = p - a, p - b
		local la, lb = ea.Magnitude + math.abs(ea.Y) * 2, eb.Magnitude + math.abs(eb.Y) * 2
		if la < da and #chemins[i] > 0 then
			depart, da = i, la
		end
		if lb < db then
			arrivee, db = i, lb
		end
	end
	if depart == 0 or arrivee == 0 then
		return nil
	end
	-- en partant de l'arrivée ou du départ, c'est pareil : on avance en vagues jusqu'à la trouver
	local avant: { [number]: number } = { [depart] = depart }
	local file = { depart }
	local tete = 1
	while file[tete] and not avant[arrivee] do
		local i = file[tete]
		tete += 1
		for _, j in chemins[i] do
			if not avant[j] then
				avant[j] = i
				table.insert(file, j)
			end
		end
	end
	if not avant[arrivee] then
		return nil
	end
	local route: { Vector3 } = {}
	local i = arrivee
	while i ~= depart do
		table.insert(route, 1, c.points[i])
		i = avant[i]
	end
	table.insert(route, 1, c.points[depart])
	return route
end

local function bondir(c: Cerveau, bond: Bond)
	c.bond = bond
	if bond.corde then
		-- le grappin : accroché à un vrai point s'il y en a un par là, sinon juste un grand saut
		local milieu = bond.depart + bond.vitesse * bond.duree * 0.6
		local accroche: Vector3? = nil
		for _, essai in { Vector3.new(0, 40, 0), Vector3.new(14, 26, 0), Vector3.new(-14, 26, 0), Vector3.new(0, 20, 16), Vector3.new(0, 20, -16) } do
			local touche = workspace:Raycast(bond.depart, (milieu + essai) - bond.depart, decor)
			if touche and (touche.Position - bond.depart).Magnitude > 12 then
				accroche = touche.Position
				break
			end
		end
		if accroche then
			versTousLesEcrans(Remotes.GrappinAutre, c.bot, accroche)
		else
			versTousLesEcrans(Remotes.MouvementAutre, c.bot, "dash")
		end
	else
		versTousLesEcrans(Remotes.MouvementAutre, c.bot, "double_saut")
	end
	if c.hum then
		c.hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function finirBond(c: Cerveau)
	if c.bond and c.bond.corde then
		versTousLesEcrans(Remotes.GrappinAutre, c.bot, nil)
	end
	c.bond = nil
end

-- En duel, il reste moins de 30 secondes à la manche (ou c'est déjà la mort subite) : plus question de fuir
local function finProche(bot: Instance): boolean
	local dossier = ReplicatedStorage:FindFirstChild("Duels")
	local duel = dossier and dossier:FindFirstChild(tostring(bot:GetAttribute("Duel")))
	local fin = duel and duel:GetAttribute("FinPhase")
	return typeof(fin) == "number" and fin - workspace:GetServerTimeNow() < 30
end

local function choisirObjectif(c: Cerveau)
	local ici = (c.racine :: BasePart).Position
	local persoCible = Combattants.personnage(c.cible)
	local racineCible = persoCible and persoCible:FindFirstChild("HumanoidRootPart") :: BasePart?
	local ideale = if Combat.arme(c.bot) == "Eventail" then 14 elseif Combat.arme(c.bot) == "Aiguille" then 75 else 38
	local meilleur: Vector3?, meilleurScore = nil, math.huge
	-- mode Surtension : aller vers le noyau, ou s'enfuir avec
	local consigne: string?, but: Vector3? = nil, nil
	if Bots.consigne and not c.bot:GetAttribute("Duel") then
		consigne, but = Bots.consigne(c.bot)
	end
	if consigne == "prendre" and but and c.niveau > 0.25 then
		if (but - ici).Magnitude < PAS_MAX and cheminDirect(ici, but) then
			c.objectif = but
			c.objectifJusqua = os.clock() + (but - ici).Magnitude / B.VITESSE + 1
			return
		end
	elseif consigne == "chasser" and Bots.porteur and c.cible == Bots.porteur() then
		ideale = math.min(ideale, 22)
	else
		but = nil
	end
	-- en duel, on ne tourne pas en rond : plus on perd l'ennemi de vue longtemps, plus on va le chercher
	local perdu = os.clock() - c.vuLe
	local enDuel = c.bot:GetAttribute("Duel") ~= nil
	if enDuel then
		ideale = if c.style then c.style.distance else math.min(ideale, 26) -- (les arènes sont petites)
		if perdu > 3 then
			ideale = math.max(6, ideale - (perdu - 3) * 8)
		end
	end
	-- blessé : un soin tout proche, sinon loin de l'ennemi et hors de sa vue
	local blesse = (c.hum :: Humanoid).Health < (if c.style then c.style.peur else B.PEUR)
	if blesse then
		if enDuel and (perdu > 5 or finProche(c.bot)) then
			blesse = false -- (deux blessés qui se fuient, ça ne finit jamais)
		else
			ideale = 85
		end
		for _, soin in CollectionService:GetTagged("Soin") do
			if soin:IsA("Model") and soin:GetAttribute("Disponible") then
				local p = soin:GetPivot().Position
				if (p - ici).Magnitude < 60 and cheminDirect(ici, p) then
					c.objectif = p
					c.objectifJusqua = os.clock() + (p - ici).Magnitude / B.VITESSE + 1
					return
				end
			end
		end
	end
	-- l'ennemi se cache depuis un moment : on va le chercher, par le vrai chemin
	if enDuel and not blesse and racineCible and perdu > (if c.style then c.style.patience else 2) + (1 - c.niveau) * 2 then
		local route = trouverChemin(c, ici, racineCible.Position)
		if route then
			-- le point le plus loin sur la route où l'on peut courir tout droit
			for k = math.min(#route, 6), 1, -1 do
				local p = route[k]
				if aPied(ici, p) then
					c.objectif = p
					c.objectifJusqua = os.clock() + (p - ici).Magnitude / B.VITESSE + 0.6
					return
				end
			end
			for k = math.min(#route, 3), 1, -1 do
				local bond = if (route[k] - ici).Magnitude > 4 then calculerBond(ici, route[k], gravite(c)) else nil
				if bond then
					c.objectif = nil
					bondir(c, bond)
					return
				end
			end
		end
	end
	-- le plus souvent, ils courent : un bot qui vole tout le temps est impossible à viser
	local enCourant = alea:NextNumber() < (if c.style then c.style.courir else 0.7)
	-- les cartes sont grandes : on tire au sort seulement parmi les endroits du coin
	local proches: { Vector3 } = {}
	for _, p in c.points do
		local d = (p - ici).Magnitude
		if d > 10 and d < PAS_MAX then
			table.insert(proches, p)
		end
	end
	for _ = 1, math.min(16, #proches) do
		local p = proches[alea:NextInteger(1, #proches)]
		local score = alea:NextNumber(0, if c.style then 16 else 34) + (p - ici).Magnitude * 0.1
		if but then
			score += (p - but).Magnitude * 0.7
		elseif consigne == "fuir" then
			score -= (p - ici).Magnitude * 0.9 -- loin, donc vite
		end
		if racineCible and not but then
			score += math.abs((p - racineCible.Position).Magnitude - ideale) * (if c.style then 1.1 else 0.6)
			if blesse and not workspace:Raycast(racineCible.Position, p - racineCible.Position, decor) then
				score += 60 -- à découvert
			elseif enDuel and not blesse and workspace:Raycast(racineCible.Position, p - racineCible.Position, decor) then
				score += 30 -- on garde l'ennemi en vue
			end
		end
		if score < meilleurScore and (not enCourant or cheminDirect(ici, p)) then
			meilleur, meilleurScore = p, score
		end
	end
	if not meilleur then
		return
	end
	if cheminDirect(ici, meilleur) then
		c.objectif = meilleur
		c.objectifJusqua = os.clock() + (meilleur - ici).Magnitude / B.VITESSE + 1
		-- personne en vue et de la place devant : il glisse, comme un joueur
		if (not c.visible or consigne == "fuir") and (meilleur - ici).Magnitude > 26 and alea:NextNumber() < 0.6 then
			c.glisseJusqua = os.clock() + 0.7
			versTousLesEcrans(Remotes.MouvementAutre, c.bot, "glisse")
		end
	else
		local bond = calculerBond(ici, meilleur, gravite(c))
		if bond then
			c.objectif = nil
			bondir(c, bond)
		end
	end
end

local function choisirArme(c: Cerveau, distance: number)
	local t = os.clock()
	if t < c.changementArme then
		return
	end
	c.changementArme = t + alea:NextNumber(4, 8)
	if c.bot:GetAttribute("ArmeImposee") then
		return -- (il l'a en main depuis son apparition)
	end
	local snipers = 0
	for _, bot in Combattants.autour(c.bot) do
		if bot ~= c.bot and Combattants.estBot(bot) and Combat.arme(bot) == "Aiguille" then
			snipers += 1
		end
	end
	local sniper = distance > 95 and snipers < B.SNIPER_MAX and alea:NextNumber() < B.SNIPER_CHANCE
	local pres, chance = 20, 0.16
	if c.style then
		pres, chance = c.style.eventail, c.style.comete
	end
	local voulue = if distance < pres then "Eventail" elseif sniper then "Aiguille" elseif distance < 85 and alea:NextNumber() < chance then "Comete" else "Pulsar"
	if voulue ~= Combat.arme(c.bot) then
		Combat.changerArme(c.bot, voulue)
	end
end

local function penser(c: Cerveau)
	local hum, racine = c.hum :: Humanoid, c.racine :: BasePart
	choisirCible(c)
	local persoCible = Combattants.personnage(c.cible)
	local racineCible = persoCible and persoCible:FindFirstChild("HumanoidRootPart") :: BasePart?
	if racineCible then
		choisirArme(c, (racineCible.Position - racine.Position).Magnitude)
	end
	if c.bond then
		return
	end
	-- coincé ? on change d'idée
	if (racine.Position - c.dernierePos).Magnitude < 1.2 then
		c.immobile += 1
	else
		c.immobile = 0
	end
	c.dernierePos = racine.Position
	if c.immobile >= 6 then
		c.immobile = 0
		c.objectif = nil
		hum.Jump = true
	end
	local objectif = c.objectif
	if not objectif or os.clock() > c.objectifJusqua or Vector3.new(objectif.X - racine.Position.X, 0, objectif.Z - racine.Position.Z).Magnitude < 4 then
		if hum.FloorMaterial ~= Enum.Material.Air then
			c.objectif = nil
			choisirObjectif(c)
		end
	end
	-- touché : les bons bots s'écartent d'un dash (seulement s'il y a du sol de ce côté)
	local t = os.clock()
	if t >= c.prochainElan and t - Combat.dernierDegat(c.bot) < 0.25 and racineCible and hum.FloorMaterial ~= Enum.Material.Air then
		c.prochainElan = t + 1
		if alea:NextNumber() < B.ESQUIVE * (0.3 + 0.7 * c.niveau) * (if c.style then c.style.esquive else 1) then
			local vers = racineCible.Position - racine.Position
			local cote = Vector3.new(-vers.Z, 0, vers.X)
			if cote.Magnitude > 1 then
				for _, sens in { c.esquive, -c.esquive } do
					local d = cote.Unit * sens
					if cheminDirect(racine.Position, racine.Position + d * 14) then
						c.elan, c.elanJusqua, c.prochainElan = d, t + 0.16, t + 3.5
						versTousLesEcrans(Remotes.MouvementAutre, c.bot, "dash")
						break
					end
				end
			end
		end
	end
	if c.visible and alea:NextNumber() < 0.12 * math.max(1, if c.style then c.style.sauts * 0.7 else 1) then
		c.esquive = -c.esquive
		if alea:NextNumber() < 0.5 * (if c.style then c.style.sauts else 1) and hum.FloorMaterial ~= Enum.Material.Air then
			hum.Jump = true
		end
	end
end

local function agir(c: Cerveau)
	local hum, racine, tete = c.hum :: Humanoid, c.racine :: BasePart, c.tete :: BasePart
	local t = os.clock()
	local bond = c.bond
	if bond then
		local ecoule = t - bond.debut
		local g = workspace.Gravity * gravite(c)
		if ecoule >= bond.duree then
			racine.AssemblyLinearVelocity = Vector3.new(bond.vitesse.X * 0.35, -8, bond.vitesse.Z * 0.35)
			finirBond(c)
		else
			local voulue = bond.depart + bond.vitesse * ecoule - Vector3.new(0, g * ecoule * ecoule / 2, 0)
			local ecart = voulue - racine.Position
			if ecart.Magnitude > 9 then
				finirBond(c) -- on a cogné quelque chose (ou une explosion nous a poussés)
			else
				racine.AssemblyLinearVelocity = bond.vitesse - Vector3.new(0, g * ecoule, 0) + ecart * 7
				if bond.corde and ecoule > bond.duree * 0.55 then
					bond.corde = false
					versTousLesEcrans(Remotes.GrappinAutre, c.bot, nil)
				end
			end
		end
	end

	-- Marcher : vers l'objectif, avec des pas de côté quand on voit l'ennemi
	local direction = Vector3.zero
	if not c.bond and c.objectif then
		local vers = c.objectif - racine.Position
		vers = Vector3.new(vers.X, 0, vers.Z)
		if vers.Magnitude > 1 then
			direction = vers.Unit
		end
	end
	hum.WalkSpeed = if t < c.glisseJusqua then B.VITESSE_GLISSE else B.VITESSE
	hum:Move(direction, false)
	local elan = c.elan
	if elan then
		if t >= c.elanJusqua or c.bond then
			c.elan = nil
		else
			racine.AssemblyLinearVelocity = Vector3.new(elan.X * 72, racine.AssemblyLinearVelocity.Y, elan.Z * 72)
		end
	end

	-- Regarder et tirer
	local regard = if direction.Magnitude > 0.1 then direction else nil
	local persoCible = Combattants.personnage(c.cible)
	local racineCible = persoCible and persoCible:FindFirstChild("HumanoidRootPart") :: BasePart?
	if c.visible and racineCible and persoCible and vivant(persoCible) then
		local arme = Armes.liste[Combat.arme(c.bot)]
		local distance = (racineCible.Position - tete.Position).Magnitude
		local vise = racineCible.Position + Vector3.new(0, if c.niveau > 0.7 and arme.type ~= "Roquette" then 1 else 0.2, 0)
		local folie = Folies.de(c.bot)
		local but = persoCible:FindFirstChild("Head") :: BasePart?
		if folie and folie.tetes and but then
			vise = but.Position
		end
		if arme.type == "Roquette" then -- on vise les pieds, un peu en avance
			vise += racineCible.AssemblyLinearVelocity * math.min(0.8, distance / (arme.vitesseRoquette or 120)) - Vector3.new(0, 1.6, 0)
		end
		local vers = vise - tete.Position
		regard = Vector3.new(vers.X, 0, vers.Z)
		local auSniper = arme.nom == "Aiguille"
		if t - c.vueDepuis > c.reaction + (if auSniper then B.SNIPER_REACTION else 0) and t > c.pauseJusqua then
			if t > c.rafaleJusqua then
				c.rafaleJusqua = t + alea:NextNumber(0.35, 0.9)
			end
			local rapidite = racineCible.AssemblyLinearVelocity.Magnitude
			local erreur = math.rad((B.PRECISION[2] + (B.PRECISION[1] - B.PRECISION[2]) * c.niveau) * (1 + rapidite / 55) * (if auSniper then B.SNIPER_ERREUR else 1) * adaptation(c.cible))
			local a = alea:NextNumber(0, 2 * math.pi)
			local r = erreur * math.sqrt(alea:NextNumber())
			local dir = (CFrame.lookAt(Vector3.zero, vers) * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)).LookVector
			local parti = Combat.tirBot(c.bot, tete.Position, dir, alea)
			if auSniper and parti then
				c.pauseJusqua = t + alea:NextNumber(B.SNIPER_PAUSE[1], B.SNIPER_PAUSE[2])
			elseif t + 0.03 > c.rafaleJusqua then
				c.pauseJusqua = t + alea:NextNumber(0.3, 0.9) * (1.4 - c.niveau * 0.7)
				c.rafaleJusqua = 0
			end
		end
	end
	if c.orientation and regard and regard.Magnitude > 0.1 then
		c.orientation.CFrame = CFrame.lookAt(Vector3.zero, regard)
	end

	if c.bond then
		jouer(c, if racine.AssemblyLinearVelocity.Y > 0 then "Saut" else "Chute")
	elseif hum.FloorMaterial == Enum.Material.Air then
		jouer(c, "Chute")
	else
		jouer(c, if direction.Magnitude > 0.1 then "Course" else "Repos")
	end
end

-- `mort` est appelé quand un bot est éliminé.
function Bots.demarrer(mort: (Instance) -> ())
	surMort = mort
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, c in cerveaux do
			-- (figé pendant le compte à rebours d'un duel)
			if c.hum and c.racine and c.racine.Parent and not c.racine.Anchored and c.hum.Health > 0 then
				if t >= c.prochainePensee then
					c.prochainePensee = t + alea:NextNumber(0.13, 0.2)
					penser(c)
				end
				agir(c)
			end
		end
	end)
end

return Bots
