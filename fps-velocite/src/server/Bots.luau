--!strict
-- 🤖 LES BOTS : ils complètent la partie quand il n'y a pas assez de joueurs.
-- Ils se déplacent comme un joueur : élan, glissades, doubles sauts, courses sur les murs, grappin, et des
-- pas de côté en combat (leurs chemins : NavBots). Ils choisissent leur arme selon la distance et visent…
-- plus ou moins bien. Tout passe par le même combat que les joueurs.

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
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Armures = require(script.Parent.Armures)
local Combat = require(script.Parent.Combat)
local Nav = require(script.Parent.NavBots)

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
	debut: Debut?, -- face à un joueur qui découvre le jeu : plus lent, et il lui laisse le temps
	reseau: Nav.Reseau?, -- en duel : les chemins de son arène (sinon : ceux de la grande arène)
	cible: Instance?,
	vueDepuis: number, -- date où la cible est devenue visible
	visible: boolean,
	reaction: number,
	-- où il va
	route: { Nav.Etape }?,
	etape: number,
	routeLe: number, -- quand il a choisi cette route, et vers où
	routeVers: Vector3,
	urgent: boolean, -- un soin, le noyau, un abri : il ne s'arrête pas pour se battre
	replaceJusqua: number, -- il change de position en plein combat
	prochainReplacement: number,
	prochainRaccourci: number,
	graine: number, -- ses habitudes : chacun a ses chemins préférés
	-- comment il bouge
	elanSol: Vector3, -- sa vitesse au sol (elle garde l'élan, comme celle des joueurs)
	danse: Vector3, -- en combat : la direction de son pas de côté
	pasJusqua: number,
	vol: Nav.Vol?,
	corde: boolean,
	prochaineGlisse: number,
	prochaineFigure: number,
	enLAirDepuis: number,
	hanches: number?,
	detour: Vector3?, -- il contourne un coin de mur, jusqu'à quand
	detourJusqua: number,
	etapeVue: Nav.Etape?, -- l'étape en cours, et quand il devrait l'avoir atteinte
	etapeLimite: number,
	rates: number, -- étapes ratées d'affilée
	aRefaire: boolean, -- une figure l'a emmené ailleurs : il refait son chemin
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
	partiLe: number, -- en duel : le signal de départ de la manche
}

local cerveaux: { [Instance]: Cerveau } = {}
local grandeArene: Nav.Reseau? = nil
local DEPART = 6 -- en duel : au début d'une manche, pendant ce temps, il va droit chercher l'adversaire au lieu de traîner chez lui
local PAS_MAX = 84 -- quand il se déplace sans but précis, il va au plus à cette distance
local alea = Random.new()
local numero = 0 -- chaque bot a son propre nom d'objet, même si deux duels ont chacun leur « Nova »
local surMort: (Instance) -> () = function() end

local decor = Nav.decor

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

-- Les chemins se calculent en quelques secondes, petit à petit ; en attendant, les bots courent au plus simple.
local function calculerReseau(points: { Vector3 }, pas: number): Nav.Reseau
	local reseau = Nav.creer(points, pas)
	task.spawn(Nav.relier, reseau, workspace.Gravity, function()
		task.wait()
	end)
	return reseau
end

function Bots.preparerCarte(apparitions: { CFrame }, vide: number)
	if grandeArene then
		grandeArene.annule = true
	end
	local points: { Vector3 } = {}
	local arene = workspace:FindFirstChild("Arene")
	Nav.actualiser()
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
	local pas = if rayon > 170 then 13 else 11
	releverPoints(points, Vector3.zero, Vector2.new(rayon, rayon), pas, haut, vide, function(x: number, z: number)
		return x * x + z * z < (rayon + 6) ^ 2 and dedans(x, z)
	end)
	grandeArene = calculerReseau(points, pas)
end

-- Une arène de duel : `demi` = demi-largeur et demi-longueur autour du centre
function Bots.releverArene(centre: Vector3, demi: Vector2, haut: number, vide: number): Nav.Reseau
	local liste: { Vector3 } = {}
	Nav.actualiser()
	releverPoints(liste, centre, demi, 7, haut, vide, nil)
	return calculerReseau(liste, 7)
end

-- Un endroit où l'on tient debout, à moins de `rayon` studs du centre de la carte
function Bots.endroit(rayon: number): Vector3
	local points = if grandeArene then grandeArene.points else {}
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
	return if grandeArene then #grandeArene.points else 0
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
	Glisse = "rbxassetid://2506281703",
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

local function fabriquerCorps(couleur: Color3, facon: string?, nom: string): Model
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
	Armures.poser(m, couleur, facon, nom) -- (casque, plastron… à sa couleur)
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
	local perso = fabriquerCorps(bot:GetAttribute("Couleur") :: Color3, bot:GetAttribute("Style") :: string?, bot.Name)
	if cerveaux[bot] ~= c or not bot.Parent then
		perso:Destroy() -- retiré pendant la fabrication
		return
	end
	perso.Name = Combattants.nom(bot)
	perso:SetAttribute("Bot", bot.Name)
	local hum = perso:FindFirstChildOfClass("Humanoid") :: Humanoid
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayName = Combattants.nom(bot)
	local vie = if c.debut then c.debut.vie else Config.PARTIE.VIE_MAX
	hum.MaxHealth = vie
	hum.Health = vie
	hum.WalkSpeed = B.VITESSE[1]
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
	c.vol, c.corde = nil, false
	c.route, c.urgent = nil, false
	c.elanSol, c.danse = Vector3.zero, Vector3.zero
	c.replaceJusqua, c.enLAirDepuis = 0, 0
	c.hanches = if hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight else nil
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

-- Face à un nouveau joueur : à distance moyenne, presque toujours au sol, sans esquive, et il ne s'enfuit pas
local STYLE_DEBUT: StylesBots.Style = { id = "debut", nom = "", conseil = "", distance = 26, peur = 0, courir = 0.95, sauts = 0.25, esquive = 0, patience = 1.5, eventail = 0, comete = 0 }

local function skinAuHasard(): string
	-- les bots montrent les beaux skins : autant en profiter
	return Armes3D.skins[alea:NextInteger(1, #Armes3D.skins)].id
end

-- `duel` : son duel, son équipe, son niveau et les endroits de son arène (sinon : la grande arène)
-- debut : contre un joueur qui découvre le jeu (Config.DUEL.DEBUTS) ; pouce : contre un joueur qui vient de perdre plusieurs fois (0 = normal)
export type Debut = { manches: number, presentation: number, degats: number, reaction: number, pause: number, allure: number, vie: number, aide: number }
export type PourDuel = { id: string, equipe: number, niveau: number, reseau: Nav.Reseau, trophees: number, debut: Debut?, pouce: number? }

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
		if duel.debut then
			style = STYLE_DEBUT -- (il n'est pas annoncé)
		else
			bot:SetAttribute("Style", (style :: StylesBots.Style).id)
		end
		if alea:NextNumber() < 0.7 then -- un titre ordinaire : les rares se méritent
			bot:SetAttribute("Titre", Titres.liste[alea:NextInteger(1, 10)].id)
		end
		bot:SetAttribute("Force", (Config.DUEL.FORCE_BOTS[1] + (Config.DUEL.FORCE_BOTS[2] - Config.DUEL.FORCE_BOTS[1]) * duel.niveau) * (1 - (duel.pouce or 0) * Config.DUEL.COUP_DE_POUCE.degats))
		if duel.debut then
			bot:SetAttribute("Force", duel.debut.degats)
		end
	end
	for _, arme in Armes.ORDRE do
		bot:SetAttribute("Skin_" .. arme, skinAuHasard())
	end
	local function courants(genre: string) -- (jamais ceux des saisons : il faut les avoir gagnés)
		local liste = {}
		for _, c in Economie.cosmetiques(genre) do
			if Economie.ordinaire(c) then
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
		niveau = if duel then duel.niveau else alea:NextNumber(), style = style, debut = if duel then duel.debut else nil, reseau = if duel then duel.reseau else nil, signale = nil, signaleJusqua = 0, partiLe = -100, cible = nil, vueDepuis = 0, visible = false, reaction = 0.5,
		route = nil, etape = 1, routeLe = 0, routeVers = Vector3.zero, urgent = false, replaceJusqua = 0, prochainReplacement = 0, prochainRaccourci = 0, graine = alea:NextNumber(0, 100),
		elanSol = Vector3.zero, danse = Vector3.zero, pasJusqua = 0, vol = nil, corde = false, prochaineGlisse = 0, prochaineFigure = 0, enLAirDepuis = 0, hanches = nil, detour = nil, detourJusqua = 0, aRefaire = false, etapeVue = nil, etapeLimite = 0, rates = 0,
		rafaleJusqua = 0, pauseJusqua = 0, changementArme = 0, prochainePensee = 0, esquive = 1, immobile = 0, dernierePos = Vector3.zero,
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
		c.reaction = B.REACTION[2] + (B.REACTION[1] - B.REACTION[2]) * c.niveau + alea:NextNumber(-0.08, 0.15) + (if c.debut then c.debut.reaction else 0)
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

--------------------------------------------------------------------------------
-- Se déplacer
--------------------------------------------------------------------------------

local function aPlat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function reseauDe(c: Cerveau): Nav.Reseau?
	return c.reseau or grandeArene
end

-- La gravité que subit ce bot (la Folie du jour peut l'alléger)
local function gravite(c: Cerveau): number
	local folie = Folies.de(c.bot)
	return workspace.Gravity * (if folie then folie.gravite or 1 else 1)
end

-- Touche-t-il le sol ? Un personnage qu'on vient de libérer (départ d'une manche) peut mettre un moment à le dire :
-- pendant ce temps, on regarde nous-mêmes sous ses pieds, sinon il resterait planté à attendre.
local function poseAuSol(c: Cerveau): boolean
	local hum, racine = c.hum :: Humanoid, c.racine :: BasePart
	if hum.FloorMaterial ~= Enum.Material.Air then
		return true
	elseif os.clock() - c.partiLe > 3 or c.vol or math.abs(racine.AssemblyLinearVelocity.Y) > 12 then
		return false
	end
	local jambes = if hum.RigType == Enum.HumanoidRigType.R6 then 2 else hum.HipHeight
	return workspace:Raycast(racine.Position, Vector3.new(0, -(jambes + racine.Size.Y / 2 + 1.2), 0), decor) ~= nil
end

-- Le signal de départ d'une manche : il est libre, et il part tout de suite chercher l'adversaire
function Bots.partir(bot: Instance)
	local c = cerveaux[bot]
	if not c or not c.hum then
		return
	end
	local t = os.clock()
	c.partiLe, c.prochainePensee = t, 0
	c.enLAirDepuis, c.immobile, c.etapeVue = 0, 0, nil
	c.vuLe = t
	c.hum:ChangeState(Enum.HumanoidStateType.Running)
end

-- Sa vitesse de course : les meilleurs courent presque aussi vite qu'un joueur
local function vitesseDe(c: Cerveau): number
	return (B.VITESSE[1] + (B.VITESSE[2] - B.VITESSE[1]) * c.niveau) * (if c.debut then c.debut.allure else 1)
end

local function lacherCorde(c: Cerveau)
	if c.corde then
		c.corde = false
		versTousLesEcrans(Remotes.GrappinAutre, c.bot, nil)
	end
end

-- Un nouveau morceau de vol commence : les joueurs le voient et l'entendent
local function annoncerSegment(c: Cerveau, s: Nav.Segment)
	lacherCorde(c)
	if s.genre == "grappin" then
		-- accroché à un vrai point : en hauteur s'il y en a un par là, sinon là où il va retomber
		local arrivee = s.depart + s.vitesse * s.duree - Vector3.new(0, s.g * s.duree * s.duree / 2, 0)
		local vers = arrivee - s.depart
		local avant = if aPlat(vers).Magnitude > 1 then aPlat(vers).Unit else Vector3.xAxis
		local cote = Vector3.new(-avant.Z, 0, avant.X)
		local milieu = s.depart + vers * 0.7
		for _, but in { milieu + Vector3.new(0, 38, 0), milieu + cote * 16 + Vector3.new(0, 24, 0), milieu - cote * 16 + Vector3.new(0, 24, 0), arrivee + avant * 25 + Vector3.new(0, 16, 0), arrivee - Vector3.new(0, 4, 0) } do
			local touche = workspace:Raycast(s.depart, but - s.depart, decor)
			if touche and (touche.Position - s.depart).Magnitude > 12 then
				c.corde = true
				versTousLesEcrans(Remotes.GrappinAutre, c.bot, touche.Position)
				return
			end
		end
		versTousLesEcrans(Remotes.MouvementAutre, c.bot, "dash")
	elseif s.genre ~= "saut" then
		versTousLesEcrans(Remotes.MouvementAutre, c.bot, s.genre) -- double_saut, mur, saut_mural
	end
end

local function decoller(c: Cerveau, vol: Nav.Vol)
	c.vol = vol
	vol.debut = os.clock()
	c.elan, c.glisseJusqua = nil, 0
	annoncerSegment(c, vol.segments[1])
	if c.hum then
		c.hum:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function oublierRoute(c: Cerveau)
	c.route, c.urgent, c.replaceJusqua = nil, false, 0
end

-- L'étape suivante se fait en volant : on décolle si on est au bon endroit
local function essayerDecollage(c: Cerveau)
	local e = c.route and c.route[c.etape]
	if not e or not e.vol or c.vol then
		return
	end
	local ici = (c.racine :: BasePart).Position
	local reste = aPlat(e.depart - ici).Magnitude
	if reste > 7 then
		return
	end
	local vol = Nav.voler(ici, e.p, gravite(c))
	if vol then
		decoller(c, vol)
	elseif reste < 2 then
		-- impossible d'ici : ce passage coûtera plus cher la prochaine fois
		if e.lien then
			e.lien.cout += 3
		end
		oublierRoute(c)
	end
end

local calculs = 2 -- chemins qu'on peut encore calculer pendant cette image (tous les bots ensemble)

-- Prend la route vers `but` (`exact` : jusqu'au point précis, et pas seulement à côté)
local function aller(c: Cerveau, but: Vector3, exact: boolean?): boolean
	local ici = (c.racine :: BasePart).Position
	local route: { Nav.Etape }? = nil
	if aPlat(but - ici).Magnitude < 45 and Nav.courir(ici, but) then
		route = { { p = but, vol = false, depart = ici } :: Nav.Etape }
	else
		local reseau = reseauDe(c)
		if reseau and reseau.pret then
			if calculs <= 0 then
				return false -- (à la prochaine pensée)
			end
			calculs -= 1
			-- un acrobate prend les airs dès qu'il peut, un tireur préfère courir
			local trouvee = Nav.route(reseau, ici, but, 0.35 + (if c.style then c.style.courir else 0.8) * 1.5, c.graine)
			if trouvee and exact then
				table.insert(trouvee, { p = but, vol = false, depart = trouvee[#trouvee].p } :: Nav.Etape)
			end
			route = trouvee
		end
		if not route and not (reseau and reseau.pret) then
			return false -- (les chemins sont encore en calcul : il court au plus simple)
		elseif not route then
			local vol = if aPlat(but - ici).Magnitude < 70 then Nav.voler(ici, but, gravite(c)) else nil
			if vol then
				c.route = nil
				decoller(c, vol)
				return true
			end
			return false
		end
	end
	c.route, c.etape, c.routeLe, c.routeVers = route, 1, os.clock(), but
	c.prochainRaccourci = 0
	return true
end

-- En duel, il reste moins de 30 secondes à la manche (ou c'est déjà la mort subite) : plus question de fuir
local function finProche(bot: Instance): boolean
	local dossier = ReplicatedStorage:FindFirstChild("Duels")
	local duel = dossier and dossier:FindFirstChild(tostring(bot:GetAttribute("Duel")))
	local fin = duel and duel:GetAttribute("FinPhase")
	return typeof(fin) == "number" and fin - workspace:GetServerTimeNow() < 30
end

-- La distance où il aime se battre
local function distanceIdeale(c: Cerveau): number
	local arme = Combat.arme(c.bot)
	local ideale = if arme == "Eventail" then 14 elseif arme == "Aiguille" then 75 else 38
	if c.bot:GetAttribute("Duel") then
		ideale = if c.style then c.style.distance else math.min(ideale, 26) -- (les arènes sont petites)
		-- on ne tourne pas en rond : plus on perd l'ennemi de vue longtemps, plus on va le chercher
		local perdu = os.clock() - c.vuLe
		if perdu > 3 then
			ideale = math.max(6, ideale - (perdu - 3) * 8)
		end
	elseif Bots.porteur and c.cible == Bots.porteur() then
		ideale = math.min(ideale, 22)
	end
	return ideale
end

-- Pas de chemin connu : il va simplement quelque part par là, en courant ou d'un bond, et réfléchira de là-bas
local function sEchapper(c: Cerveau, reseau: Nav.Reseau)
	local ici = (c.racine :: BasePart).Position
	local proches = Nav.autour(reseau, ici, 40)
	for essai = 1, math.min(12, #proches) do
		local p = reseau.points[proches[alea:NextInteger(1, #proches)]]
		if aPlat(p - ici).Magnitude > 9 then
			if essai <= 8 then
				if Nav.courir(ici, p) then
					c.route, c.etape, c.routeLe, c.routeVers, c.urgent = { { p = p, vol = false, depart = ici } :: Nav.Etape }, 1, os.clock(), p, true
					return
				end
				continue
			end
			local vol = Nav.voler(ici, p, gravite(c))
			if vol then
				decoller(c, vol)
				return
			end
		end
	end
end

local function choisirRoute(c: Cerveau)
	local ici = (c.racine :: BasePart).Position
	local persoCible = Combattants.personnage(c.cible)
	local racineCible = persoCible and persoCible:FindFirstChild("HumanoidRootPart") :: BasePart?
	local reseau = reseauDe(c)
	local ideale = distanceIdeale(c)
	-- mode Surtension : aller vers le noyau, ou s'enfuir avec
	local consigne: string?, but: Vector3? = nil, nil
	if Bots.consigne and not c.bot:GetAttribute("Duel") then
		consigne, but = Bots.consigne(c.bot)
	end
	if consigne == "prendre" and but and c.niveau > 0.25 then
		if aller(c, but, true) then
			c.urgent = true
			return
		end
	else
		but = nil
	end
	-- blessé : un soin, sinon loin de l'ennemi et hors de sa vue
	local perdu = os.clock() - c.vuLe
	local enDuel = c.bot:GetAttribute("Duel") ~= nil
	local blesse = (c.hum :: Humanoid).Health < (if c.style then c.style.peur else B.PEUR)
	if blesse then
		if enDuel and (perdu > 5 or finProche(c.bot)) then
			blesse = false -- (deux blessés qui se fuient, ça ne finit jamais)
		else
			ideale = 85
		end
		local soinProche: Vector3?, distance = nil, 75
		for _, soin in CollectionService:GetTagged("Soin") do
			if soin:IsA("Model") and soin:GetAttribute("Disponible") then
				local p = soin:GetPivot().Position
				if (p - ici).Magnitude < distance then
					soinProche, distance = p, (p - ici).Magnitude
				end
			end
		end
		if soinProche and aller(c, soinProche, true) then
			c.urgent = true
			return
		end
	end
	if not reseau then
		return
	end
	-- l'ennemi s'est caché : on va le chercher, si possible là où on le verra sans lui foncer dessus
	local patience = (if enDuel then (if c.style then c.style.patience else 2) else 0.5) + (1 - c.niveau) * 2
	if racineCible and not c.visible and not blesse and consigne ~= "fuir" and (perdu > patience or (os.clock() - c.partiLe < DEPART and not c.debut)) then
		local la = racineCible.Position
		local dest, meilleur = la, math.huge
		local autour = Nav.autour(reseau, la, math.clamp(ideale, 16, 45))
		for _ = 1, math.min(7, #autour) do
			local p = reseau.points[autour[alea:NextInteger(1, #autour)]]
			local score = (p - ici).Magnitude + alea:NextNumber(0, 30)
			if score < meilleur and (p - la).Magnitude > 9 and not workspace:Raycast(la, p - la, decor) then
				dest, meilleur = p, score
			end
		end
		if perdu > patience + 6 then
			dest = la
		end
		if not aller(c, dest) and calculs > 0 then
			sEchapper(c, reseau)
		end
		return
	end
	-- sinon : un bon endroit dans le coin
	local meilleur: Vector3?, meilleurScore = nil, math.huge
	local proches = Nav.autour(reseau, ici, PAS_MAX)
	for _ = 1, math.min(14, #proches) do
		local p = reseau.points[proches[alea:NextInteger(1, #proches)]]
		local d = (p - ici).Magnitude
		local score = alea:NextNumber(0, if c.style then 16 else 30) + d * 0.1
		if d < 10 then
			continue
		elseif but then
			score += (p - but).Magnitude * 0.7
		elseif consigne == "fuir" then
			score -= d * 0.9 -- loin, donc vite
		end
		if racineCible and not but then
			score += math.abs((p - racineCible.Position).Magnitude - ideale) * (if c.style then 1.1 else 0.6)
			local cache = workspace:Raycast(racineCible.Position, p - racineCible.Position, decor) ~= nil
			if blesse and not cache then
				score += 60 -- à découvert
			elseif not blesse and cache then
				score += if enDuel then 30 else 14 -- on garde l'ennemi en vue
			end
		end
		if score < meilleurScore then
			meilleur, meilleurScore = p, score
		end
	end
	if meilleur and aller(c, meilleur) then
		c.urgent = blesse or consigne == "fuir"
	elseif calculs > 0 then
		sEchapper(c, reseau)
	end
end

-- En combat : des pas de côté, à la bonne distance, sans foncer dans un mur ni tomber d'un toit
local function choisirPas(c: Cerveau, position: Vector3)
	local ici = (c.racine :: BasePart).Position
	local vers = aPlat(position - ici)
	if vers.Magnitude < 1 then
		vers = Vector3.xAxis
	end
	local avant = vers.Unit
	local cote = Vector3.new(-avant.Z, 0, avant.X) * c.esquive
	local radial = math.clamp((vers.Magnitude - distanceIdeale(c)) / 14, -1, 1)
	-- les alliés et les autres trop proches : on s'écarte, pour ne pas se battre en tas
	local ecart = Vector3.zero
	for _, autre in cerveaux do
		if autre ~= c and autre.racine and autre.bot:GetAttribute("Duel") == c.bot:GetAttribute("Duel") then
			local e = aPlat(ici - autre.racine.Position)
			if e.Magnitude > 0.1 and e.Magnitude < 8 then
				ecart += e.Unit * (1 - e.Magnitude / 8)
			end
		end
	end
	local voulu = cote * (1.15 - math.abs(radial) * 0.6) + avant * radial + ecart
	if voulu.Magnitude < 0.05 then
		voulu = cote
	end
	voulu = voulu.Unit
	-- la direction libre la plus proche de celle qu'on veut
	for _, angle in { 0, 0.6, -0.6, 1.2, -1.2, 2.2, -2.2, math.pi } do
		local d = CFrame.Angles(0, angle, 0):VectorToWorldSpace(voulu)
		if Nav.libre(ici, d, 6.5) then
			if math.abs(angle) > 1.5 then
				c.esquive = -c.esquive -- un mur ou le vide : il repart de l'autre côté
			end
			-- un joueur qui perd a des adversaires moins remuants
			local vivacite = (0.8 + 0.2 * c.niveau) * (1 - math.max(0, adaptation(c.cible) - 1) * 0.3)
			c.danse = d * vivacite
			return
		end
	end
	c.danse = Vector3.zero
	c.prochainReplacement = 0 -- coincé sur un petit rebord : il va se battre ailleurs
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
	local t = os.clock()
	local ici = racine.Position
	if c.vol then
		c.dernierePos, c.immobile = ici, 0
		return
	end
	local auSol = poseAuSol(c)
	if auSol then
		c.enLAirDepuis = 0
	elseif c.enLAirDepuis == 0 then
		c.enLAirDepuis = t
	end

	-- coincé ? il saute, puis change d'idée
	if c.elanSol.Magnitude > 8 and (ici - c.dernierePos).Magnitude < 1 then
		c.immobile += 1
		local bloquee = c.route and c.route[c.etape]
		if c.immobile == 1 and bloquee then
			-- sûrement un coin de mur : un pas de côté suffit
			local dir = aPlat((if bloquee.vol then bloquee.depart else bloquee.p) - ici)
			if dir.Magnitude > 1 then
				for _, angle in { 0.9 * c.esquive, -0.9 * c.esquive, 1.6 * c.esquive, -1.6 * c.esquive } do
					local d = CFrame.Angles(0, angle, 0):VectorToWorldSpace(dir.Unit)
					if Nav.libre(ici, d, 4) then
						c.detour, c.detourJusqua = d, t + 0.28
						break
					end
				end
			end
		elseif c.immobile == 2 and bloquee and not Nav.courir(ici, if bloquee.vol then bloquee.depart else bloquee.p) then
			-- un coin de mur : il refait son chemin d'ici
			local urgent = c.urgent
			if aller(c, c.routeVers) then
				c.urgent = urgent
			end
		elseif c.immobile == 3 then
			hum.Jump = true
		elseif c.immobile >= 6 then
			c.immobile = 0
			local e = c.route and c.route[c.etape]
			if e and e.lien then
				e.lien.cout += 3
			end
			oublierRoute(c)
			c.esquive, c.elanSol = -c.esquive, Vector3.zero
			local reseau = reseauDe(c)
			if reseau and auSol then
				sEchapper(c, reseau)
			end
		end
	else
		c.immobile = 0
	end
	c.dernierePos = ici

	-- il tombe (une explosion, un rebord) : il se rattrape en l'air, comme un joueur
	if c.enLAirDepuis > 0 and t - c.enLAirDepuis > 0.45 and racine.AssemblyLinearVelocity.Y < -20 then
		c.enLAirDepuis = t
		local reseau = reseauDe(c)
		if reseau and alea:NextNumber() < 0.3 + 0.7 * c.niveau then
			local proches = Nav.autour(reseau, ici, 32)
			for _ = 1, math.min(5, #proches) do
				local p = reseau.points[proches[alea:NextInteger(1, #proches)]]
				local vol = if p.Y > ici.Y - 6 then Nav.voler(ici, p, gravite(c)) else nil
				if vol then
					oublierRoute(c)
					decoller(c, vol)
					return
				end
			end
		end
	end

	-- où aller ? en combat il danse autour de l'ennemi, et change de position de temps en temps
	local position = if racineCible then racineCible.Position else nil
	-- il tourne autour d'un point sans l'atteindre (un coin de mur) : ce passage coûtera plus cher, il en prend un autre
	local enCours = c.route and c.route[c.etape]
	if enCours ~= c.etapeVue then
		c.etapeVue = enCours
		c.etapeLimite = if enCours then t + 1.8 + aPlat((if enCours.vol then enCours.depart else enCours.p) - ici).Magnitude / 18 else math.huge
	elseif enCours and t > c.etapeLimite and auSol then
		c.etapeVue = nil
		c.rates += 1
		if enCours.lien then
			enCours.lien.cout += 4
		end
		local urgent = c.urgent
		if c.rates % 2 == 1 and aller(c, c.routeVers) then
			c.urgent = urgent
		else
			oublierRoute(c)
			local reseau = reseauDe(c)
			if reseau then
				sEchapper(c, reseau)
			end
		end
	end

	-- il est tombé juste en dessous du point à rejoindre : il cherche comment y remonter
	local prochaine = c.route and c.route[c.etape]
	if prochaine and auSol then
		local ecart = (if prochaine.vol then prochaine.depart else prochaine.p) - ici
		if aPlat(ecart).Magnitude < 5 and math.abs(ecart.Y) > 6 then
			local dejaEssaye = #(c.route :: { Nav.Etape }) == 1
			c.aRefaire = not dejaEssaye
			if dejaEssaye and not aller(c, c.routeVers) then
				oublierRoute(c)
			end
		end
	end
	if c.aRefaire and auSol then
		c.aRefaire = false
		local urgent = c.urgent
		if c.route and aller(c, c.routeVers) then
			c.urgent = urgent
		end
	end
	local enCombat = c.visible and position ~= nil and not c.urgent
	if auSol then
		local blesse = hum.Health < (if c.style then c.style.peur else B.PEUR)
		if not c.route then
			if not enCombat or blesse then
				choisirRoute(c)
			elseif t > c.prochainReplacement then
				c.prochainReplacement = t + (if c.style then alea:NextNumber(1.6, 3.8) else alea:NextNumber(2.5, 5)) / math.max(0.6, if c.style then c.style.sauts else 1)
				choisirRoute(c)
				c.replaceJusqua = t + 2.2
			end
		elseif not c.urgent and position and not c.visible and t - c.routeLe > 1.5 and (position - c.routeVers).Magnitude > 55 then
			choisirRoute(c) -- l'ennemi a filé ailleurs
		elseif t - c.routeLe > 14 then
			oublierRoute(c)
		elseif enCombat and t > c.replaceJusqua then
			oublierRoute(c) -- il vient de tomber sur quelqu'un : il se bat
		end
	end
	if c.vol then
		return
	end

	-- couper au plus court : inutile de passer par chaque point du chemin
	local route = c.route
	if route and auSol and t > c.prochainRaccourci then
		c.prochainRaccourci = t + 0.4
		for _, k in { math.min(#route, c.etape + 4), math.min(#route, c.etape + 2) } do
			if k > c.etape and Nav.courir(ici, route[k].p) then
				c.etape = k
				break
			end
		end
	end

	-- une belle figure quand il a de la place : un mur, un double saut, une glissade
	local e = route and route[c.etape]
	if e and not e.vol and auSol and t > c.prochaineFigure then
		c.prochaineFigure = t + 0.7
		local distance = aPlat(e.p - ici).Magnitude
		local sauts = if c.style then c.style.sauts else 1
		-- un long trajet : un coup de grappin par-dessus plusieurs étapes
		if route and not c.visible and #route > c.etape + 2 and alea:NextNumber() < 0.28 * sauts * (0.5 + c.niveau) then
			for k = math.min(#route, c.etape + 6), c.etape + 2, -2 do
				local d = aPlat(route[k].p - ici).Magnitude
				local vol = if d > 38 and d < 80 then Nav.grappin(ici, route[k].p, gravite(c)) else nil
				if vol then
					c.etape, c.prochaineFigure = k, t + alea:NextNumber(2, 4)
					decoller(c, vol)
					return
				end
			end
		end
		if distance > 20 and alea:NextNumber() < 0.35 + 0.5 * c.niveau then
			local vol = Nav.mur(ici, e.p, gravite(c))
			if not vol and distance < 44 and alea:NextNumber() < 0.22 * sauts * (0.5 + c.niveau) then
				vol = Nav.sauter(ici, e.p, gravite(c))
			end
			if not vol then
				vol = Nav.longer(ici, aPlat(e.p - ici).Unit, gravite(c))
				c.aRefaire = vol ~= nil
			end
			if vol then
				c.prochaineFigure = t + alea:NextNumber(2, 4.5) / math.max(0.7, sauts)
				decoller(c, vol)
				return
			end
		end
		if distance > 30 and t > c.prochainElan and not c.visible and alea:NextNumber() < 0.25 + 0.3 * c.niveau then
			c.elan, c.elanJusqua, c.prochainElan = aPlat(e.p - ici).Unit, t + 0.13, t + alea:NextNumber(4, 7)
			versTousLesEcrans(Remotes.MouvementAutre, c.bot, "dash")
		end
	end

	-- touché : les bons bots s'écartent d'un dash (seulement s'il y a du sol de ce côté)
	if t >= c.prochainElan and t - Combat.dernierDegat(c.bot) < 0.25 and position and auSol then
		c.prochainElan = t + 1
		if alea:NextNumber() < B.ESQUIVE * (0.3 + 0.7 * c.niveau) * (if c.style then c.style.esquive else 1) then
			local vers = aPlat(position - ici)
			if vers.Magnitude > 1 then
				for _, sens in { c.esquive, -c.esquive } do
					local d = Vector3.new(-vers.Z, 0, vers.X).Unit * sens
					if Nav.libre(ici, d, 13) then
						c.esquive = sens
						c.elan, c.elanJusqua, c.prochainElan = d, t + 0.14, t + 3.5
						versTousLesEcrans(Remotes.MouvementAutre, c.bot, "dash")
						break
					end
				end
			end
		end
	end

	if enCombat and not c.route and position then
		if t > c.pasJusqua then
			c.esquive = -c.esquive
			c.pasJusqua = t + alea:NextNumber(0.45, 1.3) * (1.25 - 0.4 * c.niveau)
			local sauts = if c.style then c.style.sauts else 1
			if auSol and alea:NextNumber() < 0.28 * sauts then
				hum.Jump = true
			end
			-- de temps en temps il passe au-dessus ou sur le côté, en volant
			local reseau = reseauDe(c)
			if auSol and reseau and alea:NextNumber() < 0.09 * sauts * (0.5 + c.niveau) then
				local proches = Nav.autour(reseau, ici, 34)
				local ideale = distanceIdeale(c)
				for _ = 1, math.min(6, #proches) do
					local p = reseau.points[proches[alea:NextInteger(1, #proches)]]
					if aPlat(p - ici).Magnitude > 12 and math.abs((p - position).Magnitude - ideale) < 16 and not workspace:Raycast(position, p - position, decor) then
						local vol = Nav.sauter(ici, p, gravite(c)) or Nav.mur(ici, p, gravite(c))
						if vol then
							decoller(c, vol)
							return
						end
					end
				end
			end
		end
		choisirPas(c, position)
	else
		c.danse = Vector3.zero
	end
end

-- Tourne une vitesse vers une direction (radians au plus)
local function tournerVers(v: Vector3, dir: Vector3, angle: number): Vector3
	local ecart = math.atan2(v.Z * dir.X - v.X * dir.Z, v.X * dir.X + v.Z * dir.Z)
	local tourne: Vector3 = CFrame.Angles(0, math.clamp(ecart, -angle, angle), 0):VectorToWorldSpace(v)
	return tourne
end

-- Le même élan que celui des joueurs : on accélère vite, on tourne sans tout perdre, on ralentit doucement
local function pousserElan(v: Vector3, voulue: Vector3, dt: number, enLAir: boolean): Vector3
	local M = Config.MOUVEMENT
	local vitesse, cible = v.Magnitude, voulue.Magnitude
	if vitesse > cible + 1 and cible > 1 and v:Dot(voulue) > 0 then
		local perte = if enLAir then 4 else M.PERTE_ELAN_SOL
		return tournerVers(v, voulue.Unit, (if enLAir then M.CONTROLE_AIR else M.TOURNER_SOL) * dt).Unit * math.max(cible, vitesse - perte * dt)
	end
	local reste = voulue - v
	local pas = (if enLAir then M.ACCEL_AIR elseif cible < 1 then M.FREIN_SOL else M.ACCEL_SOL) * dt
	return if reste.Magnitude <= pas then voulue else v + reste.Unit * pas
end

-- L'étape est atteinte : la suivante, sans s'arrêter
local function avancerRoute(c: Cerveau)
	local route = c.route
	if not route then
		return
	end
	c.etape += 1
	if c.etape > #route then
		oublierRoute(c)
		c.prochainePensee = 0 -- il choisit tout de suite la suite : pas de temps mort
	else
		c.prochainRaccourci = 0
		essayerDecollage(c)
	end
end

local function agir(c: Cerveau, dt: number)
	local hum, racine, tete = c.hum :: Humanoid, c.racine :: BasePart, c.tete :: BasePart
	local t = os.clock()
	local enLAir = not poseAuSol(c)
	local vol = c.vol
	if vol then
		local s, voulue, vitesse, nouveau = Nav.suivre(vol, t)
		local ecart = voulue - racine.Position
		if not s then
			-- atterri : il garde son élan si la suite est devant lui, et enchaîne
			c.vol = nil
			lacherCorde(c)
			local route = c.route
			local e = route and route[c.etape]
			if e and aPlat(e.p - racine.Position).Magnitude < 6 then
				avancerRoute(c)
			elseif e and e.vol then
				c.etape = math.max(1, c.etape)
			end
			if not c.vol then
				local suite = c.route and c.route[c.etape]
				local plat = aPlat(vitesse)
				local devant = suite ~= nil and plat.Magnitude > 1 and aPlat(suite.p - racine.Position):Dot(plat) > 0.4 * plat.Magnitude * aPlat(suite.p - racine.Position).Magnitude
				c.elanSol = plat * math.min(1, (if devant then 44 else 14) / math.max(1, plat.Magnitude))
				racine.AssemblyLinearVelocity = Vector3.new(c.elanSol.X, -8, c.elanSol.Z)
				c.dernierePos, c.immobile = racine.Position, 0
			end
		elseif ecart.Magnitude > 9 then
			-- il a cogné quelque chose, ou une explosion l'a poussé
			c.vol = nil
			lacherCorde(c)
			c.elanSol = aPlat(vitesse) * 0.4
			c.enLAirDepuis = t - 0.3
		else
			racine.AssemblyLinearVelocity = vitesse + ecart * 7
			if nouveau then
				annoncerSegment(c, s)
			elseif c.corde and t - vol.debut > s.duree * 0.55 then
				lacherCorde(c)
			end
		end
	end

	-- Au sol : suivre la route, ou les pas de côté du combat
	local voulue = Vector3.zero
	if not c.vol then
		local allureMax = vitesseDe(c)
		local e = c.route and c.route[c.etape]
		if e then
			local but = if e.vol then e.depart else e.p
			local vers = aPlat(but - racine.Position)
			-- (plus il va vite, plus il prend le virage tôt)
			if vers.Magnitude < 2 + c.elanSol.Magnitude * 0.05 and math.abs(but.Y - racine.Position.Y) < 6 then
				if e.vol then
					if not enLAir then
						essayerDecollage(c)
					end
				else
					avancerRoute(c)
				end
			end
			if c.detour and t < c.detourJusqua then
				voulue = c.detour * allureMax
			elseif vers.Magnitude > 0.5 then
				voulue = vers.Unit * allureMax
			end
			-- une ligne droite : il glisse, puis repart d'un saut sans perdre son élan
			local cible = c.visible and not c.urgent
			if not c.vol and not enLAir and vers.Magnitude > 17 and t > c.prochaineGlisse and c.elanSol.Magnitude > allureMax * 0.9 then
				c.prochaineGlisse = t + alea:NextNumber(1.4, 3.6) * (1.3 - 0.5 * c.niveau) * (if cible then 1.6 else 1)
				c.glisseJusqua = t + 0.65
				c.elanSol = c.elanSol.Unit * math.min(B.VITESSE_GLISSE, c.elanSol.Magnitude + Config.MOUVEMENT.GLISSADE_BONUS)
				versTousLesEcrans(Remotes.MouvementAutre, c.bot, "glisse")
			end
		else
			voulue = c.danse * allureMax
		end
	end
	if c.vol then
		c.elanSol = Vector3.zero
	else
		local glisse = t < c.glisseJusqua
		if glisse and t + dt >= c.glisseJusqua and alea:NextNumber() < 0.35 + 0.35 * c.niveau then
			hum.Jump = true
		end
		c.elanSol = pousserElan(c.elanSol, if glisse and c.elanSol.Magnitude > 1 and voulue.Magnitude < 1 then c.elanSol else voulue, if glisse then dt * 0.35 else dt, enLAir)
	end
	local allure = c.elanSol
	-- (arrondi : la vitesse est envoyée à tous les joueurs à chaque changement)
	local marche = math.max(2, math.round(allure.Magnitude / 2) * 2)
	if hum.WalkSpeed ~= marche then
		hum.WalkSpeed = marche
	end
	hum:Move(if allure.Magnitude > 0.5 then allure.Unit else Vector3.zero, false)
	if c.hanches then
		local h = c.hanches - (if t < c.glisseJusqua and not enLAir then 1 else 0)
		if hum.HipHeight ~= h then
			hum.HipHeight = h
		end
	end
	local elan = c.elan
	if elan then
		if t >= c.elanJusqua or c.vol then
			c.elan = nil
			if not c.vol then
				c.elanSol = elan * Config.MOUVEMENT.DASH_SORTIE * 0.85
			end
		else
			racine.AssemblyLinearVelocity = Vector3.new(elan.X * 78, racine.AssemblyLinearVelocity.Y, elan.Z * 78)
		end
	end

	-- Regarder et tirer
	local regard = if allure.Magnitude > 3 then allure elseif c.vol then aPlat(racine.AssemblyLinearVelocity) else nil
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
				c.pauseJusqua = t + alea:NextNumber(0.3, 0.9) * (1.4 - c.niveau * 0.7) * (if c.debut then c.debut.pause else 1)
				c.rafaleJusqua = 0
			end
		end
	end
	if c.orientation and regard and regard.Magnitude > 0.1 then
		-- (penché contre le mur quand il court dessus)
		local segment = c.vol and c.vol.segments[c.vol.i]
		c.orientation.CFrame = CFrame.lookAt(Vector3.zero, regard) * CFrame.Angles(0, 0, if segment then segment.cote * 0.26 else 0)
	end

	local segment = c.vol and c.vol.segments[c.vol.i]
	if segment and segment.genre == "mur" then
		jouer(c, "Course")
	elseif c.vol then
		jouer(c, if racine.AssemblyLinearVelocity.Y > 0 then "Saut" else "Chute")
	elseif enLAir then
		jouer(c, "Chute")
	elseif t < c.glisseJusqua then
		jouer(c, "Glisse")
	else
		jouer(c, if allure.Magnitude > 2 then "Course" else "Repos")
	end
	-- les jambes vont à la vitesse des pieds, et à l'envers quand il recule
	local course = c.pistes.Course
	if course and c.pisteActive == "Course" then
		local recule = regard ~= nil and allure.Magnitude > 2 and allure:Dot(regard) < -0.3 * allure.Magnitude * regard.Magnitude
		course:AdjustSpeed(math.clamp(allure.Magnitude / 22, 0.7, 1.8) * (if recule then -1 else 1))
	end
end

-- `mort` est appelé quand un bot est éliminé.
function Bots.demarrer(mort: (Instance) -> ())
	surMort = mort
	RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock()
		calculs = 2
		for _, c in cerveaux do
			-- (figé pendant le compte à rebours d'un duel)
			if c.hum and c.racine and c.racine.Parent and not c.racine.Anchored and c.hum.Health > 0 then
				if t >= c.prochainePensee then
					c.prochainePensee = t + alea:NextNumber(0.13, 0.2)
					penser(c)
				end
				agir(c, math.min(dt, 0.1))
			end
		end
	end)
end

return Bots
