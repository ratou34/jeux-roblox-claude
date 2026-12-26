--!strict
-- 🔫 LES ARMES (côté joueur)
--   Clic gauche  tirer          Clic droit  viser / lunette
--   1 2 3 4      changer d'arme Molette     arme suivante / précédente
--   R            recharger (chargeur plein : admirer son arme)
--   V            admirer son arme
--
-- L'arme et les bras visibles à l'écran sont les modèles Blender (vue à la première personne).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Animations = require(script.Parent.AnimationsArmes)
local Auras = require(script.Parent.Auras)
local EffetsSkins = require(script.Parent.EffetsSkins)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local TirAuto = require(script.Parent.TirAuto)
local Vibrations = require(script.Parent.Vibrations)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Position de l'arme par rapport à la caméra (réglée avec des rendus Blender de la vue FPS)
local POSITION_HANCHE = CFrame.new(0.98, -1.12, -1.75) * CFrame.Angles(math.rad(4), math.rad(3), 0)
local DISTANCE_VISEUR = 0.62 -- en visant, le viseur de l'arme est à cette distance de l'œil

-- Un clic fait juste avant la fin de la cadence (ou de la recharge) compte encore pendant ce temps.
-- Au-delà il est oublié : l'arme ne tire JAMAIS toute seule.
local TAMPON_TIR = 0.2

type Vue = {
	modele: Model,
	arme: Model,
	brasDroit: Model,
	brasGauche: Model,
	mainGauche: Vector3,
	bouche: Vector3,
	visee: CFrame,
	skin: string,
	neon: Color3,
	lumieres: { BasePart }, -- les pièces lumineuses, qui vivent et s'embrasent au tir
	mobiles: { [string]: { { part: BasePart, base: CFrame } } }, -- chargeur, pompe, culasse…
	verres: { { part: BasePart, normal: number } }, -- vitres du viseur : elles s'effacent quand on vise
	contour: PointLight?,
	fixes: { BasePart }, -- toutes les autres pièces visibles (pour cacher l'arme dans la lunette)
	aura: Auras.Aura?, -- l'aura du skin
	objet: Model?, -- cartouche, roquette ou cellule tenue par la main gauche pendant la recharge
}

local vue: Vue? = nil
local armeActuelle = Armes.PAR_DEFAUT
local pretA = 0
local dureeImage = 1 / 60 -- le temps de la dernière image (long sur un vieux téléphone)
local tirsDepuis: { [string]: number } = {} -- tirs partis depuis le début du dernier rechargement de chaque arme
local pretes: { [string]: number } = {} -- quand chaque arme pourra retirer (en changer n'y change rien)
local tirEnfonce = false
local tirDemandeA = -10 -- moment du dernier clic : gardé un court instant seulement (voir TAMPON_TIR)
local boutonTir: Enum.UserInputType? = nil -- la souris, pour vérifier qu'elle est vraiment enfoncée
local jetonRecharge = 0
local perso: Model? = nil

-- animation de l'arme
local reculAngle = 0
local reculRecul = 0
local balancement = Vector2.zero
local tempsPas = 0
local progressionVisee = 0
local progressionSprint = 0
local apparition = 0
local tirAnime = -10 -- moment du dernier tir de l'arme en main (pompe, culasse…)
local evenementsFaits = 0 -- sons et effets de la recharge déjà joués
local munitionEnMain = CFrame.identity -- où se trouve la nouvelle munition, dans le repère de l'arme
local vueCachee = false -- l'arme est cachée (lunette)
local outilCache: Instance? = nil -- notre arme « troisième personne » et ses pièces
local piecesOutil: { BasePart } = {}
local prochainRecensement = 0
local suiviOutil: RBXScriptConnection? = nil -- ses pièces arrivent du serveur une par une : chacune est cachée dès son arrivée
local function cacherPiece(o: Instance)
	if o:IsA("BasePart") then
		table.insert(piecesOutil, o)
		o.LocalTransparencyModifier = 1
	end
end
local reculVoulu = Vector2.zero -- le recul de la caméra court après cette valeur, qui revient à zéro
local chaleur = 0 -- dispersion ajoutée par les tirs qui s'enchaînent (degrés)
local tirsDeSuite = 0
local coteTir = 1 -- change à chaque tir, pour que l'arme ne bouge pas toujours pareil

for nom, arme in Armes.liste do
	Etat.munitions[nom] = arme.chargeur
end

local function arme(): Armes.Arme
	return Armes.liste[armeActuelle]
end

local function vivant(): boolean
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

--------------------------------------------------------------------------------
-- Vue à la première personne
--------------------------------------------------------------------------------

-- Ce que la main gauche apporte : une cartouche (Éventail), une roquette (Comète), ou une cellule
-- d'énergie si le fichier d'armes importé n'a pas encore de chargeur séparé.
local function construireMunition(nom: string, neon: Color3, chargeurSepare: boolean): Model?
	if nom == "Comete" then
		return Assembleur.construire("Roquette", { ancre = true, collisions = false })
	elseif nom ~= "Eventail" and chargeurSepare then
		return nil
	end
	local modele = Instance.new("Model")
	modele.Name = "Munition"
	local function morceau(taille: Vector3, cf: CFrame, couleur: Color3, materiau: Enum.Material, rond: boolean): Part
		local p = Instance.new("Part")
		p.Shape = if rond then Enum.PartType.Cylinder else Enum.PartType.Block
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = materiau
		p.Anchored = true
		p.CanTouch = false
		p.Parent = modele
		return p
	end
	if nom == "Eventail" then
		local couche = CFrame.Angles(0, math.pi / 2, 0) -- le cylindre dans le sens du canon
		modele.PrimaryPart = morceau(Vector3.new(0.24, 0.1, 0.1), couche, neon, Enum.Material.Neon, true)
		morceau(Vector3.new(0.07, 0.112, 0.112), CFrame.new(0, 0, 0.12) * couche, Color3.fromRGB(205, 160, 70), Enum.Material.Metal, true)
		morceau(Vector3.new(0.03, 0.108, 0.108), CFrame.new(0, 0, -0.11) * couche, Color3.fromRGB(40, 42, 50), Enum.Material.Metal, true)
	else
		modele.PrimaryPart = morceau(Vector3.new(0.19, 0.42, 0.24), CFrame.identity, Color3.fromRGB(35, 37, 44), Enum.Material.Metal, false)
		morceau(Vector3.new(0.2, 0.28, 0.1), CFrame.identity, neon, Enum.Material.Neon, false)
	end
	return modele
end

local function rangerVue()
	local v = vue
	if v then
		if v.aura then
			v.aura:detruire()
		end
		v.modele:Destroy()
		vue = nil
	end
end

local function construireVue(nom: string)
	rangerVue()
	local modele = Instance.new("Model")
	modele.Name = "VueArme"
	local skin = Assembleur.skinValide(joueur:GetAttribute("Skin_" .. nom))
	local a = Assembleur.construire(nom, { ancre = true, collisions = false, skin = skin })
	local neon = Assembleur.skin(skin).neon
	local lumieres: { BasePart } = {}
	local mobiles: { [string]: { { part: BasePart, base: CFrame } } } = {}
	for _, part in a:GetDescendants() do
		if part:IsA("BasePart") then
			if string.sub(part.Name, 1, 8) == "Lumieres" then
				table.insert(lumieres, part)
			end
			local mobile = part:GetAttribute("Mobile")
			if typeof(mobile) == "string" then
				mobiles[mobile] = mobiles[mobile] or {}
				table.insert(mobiles[mobile], { part = part, base = part.CFrame })
			end
		end
	end
	-- l'aura se mesure avant d'accrocher les bras
	local aura: Auras.Aura? = nil
	if Reglages.valeurs.auras and Auras.existe(skin) then
		local meshes: { BasePart } = {}
		for _, part in a:GetDescendants() do
			if part:IsA("MeshPart") and part.Transparency < 1 and (string.find(part.Name, "^Corps") or string.find(part.Name, "^Orne")) and not part:GetAttribute("Mobile") then
				table.insert(meshes, part)
			end
		end
		aura = Auras.creer(skin, Auras.mesurer(a, a:GetPivot()), { vue = true, reduit = Reglages.reduits(), pieces = meshes, racine = a:GetPivot() })
	end
	local objet = construireMunition(nom, neon, mobiles.Chargeur ~= nil)
	local bd = Assembleur.construire("BrasDroit", { ancre = true, collisions = false })
	local bg = Assembleur.construire("BrasGauche", { ancre = true, collisions = false })
	-- la manche continue hors de l'écran, même quand le bras se tend loin (recharge)
	for cote, bras in { [-1] = bg, [1] = bd } :: { [number]: Model } do
		local axe = Vector3.new(0.3367 * cote, -0.3189, 0.886)
		local milieu = Vector3.new(0.2724 * cote, -0.3096, 0.8379) + axe * 1.6
		local rallonge = Instance.new("Part")
		rallonge.Name = "Rallonge"
		rallonge.Size = Vector3.new(0.355, 0.355, 2)
		rallonge.CFrame = CFrame.lookAt(milieu, milieu + axe)
		rallonge.Color = Color3.fromRGB(44, 52, 70)
		rallonge.Material = Enum.Material.Fabric
		rallonge.Anchored = true
		rallonge.CanTouch = false
		rallonge.Parent = bras
	end
	local modeles = { a, bd, bg }
	if objet then
		table.insert(modeles, objet)
	end
	for _, m in modeles do
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") then
				part.CastShadow = false
				part.CanQuery = false
				part.CanCollide = false
			end
		end
		m.Parent = modele
	end
	-- une petite lumière douce pour bien voir son arme dans les coins sombres
	-- (en qualité Haute, une autre, de la couleur de l'arène, souligne ses bords)
	local belle = Reglages.niveau() == 0
	local contour: PointLight? = nil
	local racineArme = a.PrimaryPart
	if racineArme then
		local attache = Instance.new("Attachment")
		attache.Position = Vector3.new(0.6, 1.2, 0.6)
		attache.Parent = racineArme
		local lumiere = Instance.new("PointLight")
		lumiere.Color = Color3.fromRGB(200, 215, 255)
		lumiere.Range = if belle then 5 else 4
		lumiere.Brightness = if belle then 1.1 else 0.6
		lumiere.Shadows = false
		lumiere.Parent = attache
		if belle then
			local devant = Instance.new("Attachment")
			devant.Position = Vector3.new(-0.9, 0.7, -1.5)
			devant.Parent = racineArme
			local c = Instance.new("PointLight")
			c.Name = "Contour"
			c.Color = Etat.accentArene
			c.Range = 4
			c.Brightness = 1.6
			c.Shadows = false
			c.Parent = devant
			contour = c
		end
	end
	-- (elle n'apparaît à l'écran qu'une fois à sa place : voir « animer »)
	local fixes: { BasePart } = {}
	local verres: { { part: BasePart, normal: number } } = {}
	for _, part in modele:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Racine" and part:GetAttribute("Mobile") == nil then
			table.insert(fixes, part)
			if string.sub(part.Name, 1, 5) == "Verre" then
				table.insert(verres, { part = part, normal = part.Transparency })
			end
		end
	end
	local viseur = Assembleur.point(nom, "Viseur") or Vector3.new(0, 0.6, -0.3)
	vue = {
		modele = modele,
		arme = a,
		brasDroit = bd,
		brasGauche = bg,
		mainGauche = Assembleur.point(nom, "MainGauche") or Vector3.new(0, 0, -1.2),
		bouche = Assembleur.point(nom, "Bouche") or Vector3.new(0, 0.3, -2.4),
		visee = CFrame.new(0, -viseur.Y, -DISTANCE_VISEUR - viseur.Z),
		skin = skin,
		neon = neon,
		lumieres = lumieres,
		mobiles = mobiles,
		fixes = fixes,
		verres = verres,
		contour = contour,
		aura = aura,
		objet = objet,
	}
	apparition = 1
	vueCachee = false
end

-- Repère du bout du canon, qui suit l'arme : les effets de tir restent collés dessus.
local function repereBouche(): CFrame?
	local v = vue
	return if v then v.arme:GetPivot() * CFrame.new(v.bouche) else nil
end

-- Milieu du chargeur (ou de l'entrée des munitions) de chaque arme
local CENTRES_MUNITION: { [string]: CFrame } = {
	Pulsar = CFrame.new(0, -0.2, -0.52),
	Eventail = CFrame.new(0, 0.05, -0.62),
	Comete = CFrame.new(0, 0.506, -2.3),
	Aiguille = CFrame.new(0, -0.06, -0.53),
}

-- Repère de la munition pendant la recharge, tourné vers le haut (pour les effets du skin)
local function repereMunition(): CFrame?
	local v = vue
	return if v then v.arme:GetPivot() * munitionEnMain * CFrame.Angles(math.pi / 2, 0, 0) else nil
end

local function positionBouche(): Vector3
	local v = vue
	if v then
		return (v.arme:GetPivot() * CFrame.new(v.bouche)).Position
	end
	return camera.CFrame.Position + camera.CFrame.LookVector * 2
end

--------------------------------------------------------------------------------
-- Rechargement et changement d'arme
--------------------------------------------------------------------------------

-- Admirer son arme et son skin. Tirer, viser, recharger ou changer d'arme l'arrête aussitôt.
local inspecteA: number? = nil
local inspection = 0 -- 0 à 1 : elle quitte sa place en douceur
local function inspecter()
	if not inspecteA and vue and vivant() and not Etat.enRecharge and not Etat.vise then
		inspecteA = os.clock()
		Sons.jouer("recharge_verrou", { volume = 0.35, vitesse = 1.25 })
	end
end

local function recharger()
	local a = arme()
	if Etat.enRecharge or Etat.munitions[a.nom] >= a.chargeur or not vivant() then
		return
	end
	Etat.enRecharge = true
	tirsDepuis[a.nom] = 0
	Etat.debutRecharge = os.clock()
	Etat.finRecharge = os.clock() + a.rechargement
	jetonRecharge += 1
	local jeton = jetonRecharge
	Remotes.Recharger:FireServer()
	evenementsFaits = 0 -- les sons et effets sont joués pendant l'animation, au bon moment
	task.delay(a.rechargement, function()
		if jeton == jetonRecharge then
			Etat.munitions[a.nom] = a.chargeur
			Etat.enRecharge = false
		end
	end)
end

local function changerArme(nom: string, force: boolean?)
	local imposee = joueur:GetAttribute("ArmeImposee") -- duel à arme imposée
	if typeof(imposee) == "string" and Armes.liste[imposee] then
		nom = imposee
	end
	if not Armes.liste[nom] or (nom == armeActuelle and not force) then
		return
	end
	armeActuelle = nom
	inspecteA, inspection = nil, 0
	Etat.arme = nom
	Etat.enRecharge = false
	tirAnime = -10
	chaleur, tirsDeSuite = 0, 0
	jetonRecharge += 1
	pretA = math.max(os.clock() + Armes.SORTIE, pretes[nom] or 0)
	construireVue(nom)
	if not force then
		Sons.jouer("changer_arme", { variation = 0.05 })
	end
	Remotes.ChangerArme:FireServer(nom)
end

-- Un duel impose une arme : on la prend, et on retrouve la sienne après
local armeAvant: string? = nil
joueur:GetAttributeChangedSignal("ArmeImposee"):Connect(function()
	if joueur:GetAttribute("ArmeImposee") then
		armeAvant = armeAvant or armeActuelle
		changerArme(armeActuelle)
	elseif armeAvant then
		changerArme(armeAvant)
		armeAvant = nil
	end
end)

-- Skin changé dans le menu : on refait l'arme en main
joueur.AttributeChanged:Connect(function(attribut)
	if attribut == "Skin_" .. armeActuelle and vue then
		construireVue(armeActuelle)
	end
end)

-- Les armes détaillées et les skins arrivent parfois après le joueur (chargés par leur ID) : on refait l'arme en main
ReplicatedStorage:GetAttributeChangedSignal("PiecesArmes"):Connect(function()
	task.wait(1)
	if vue then
		construireVue(armeActuelle)
	end
end)

-- Réglage des auras changé : pareil
local auraAvant = { Reglages.valeurs.auras, Reglages.reduits() }
Reglages.surChangement(function()
	local v = Reglages.valeurs
	if auraAvant[1] ~= v.auras or auraAvant[2] ~= Reglages.reduits() then
		auraAvant = { v.auras, Reglages.reduits() }
		if vue then
			construireVue(armeActuelle)
		end
	end
end)

local function armeVoisine(sens: number)
	local index = table.find(Armes.ORDRE, armeActuelle) or 1
	index = (index - 1 + sens) % #Armes.ORDRE + 1
	changerArme(Armes.ORDRE[index])
end

--------------------------------------------------------------------------------
-- Tir
--------------------------------------------------------------------------------

local function disperser(direction: Vector3, degres: number): Vector3
	if degres <= 0 then
		return direction
	end
	local cf = CFrame.lookAt(Vector3.zero, direction)
	local angle = math.random() * math.pi * 2
	local ecart = math.sqrt(math.random()) * math.rad(degres)
	return (cf * CFrame.Angles(math.sin(angle) * ecart, math.cos(angle) * ecart, 0)).LookVector
end

local paramsTir = RaycastParams.new()
paramsTir.FilterType = Enum.RaycastFilterType.Exclude
local paramsMurs = RaycastParams.new()
paramsMurs.FilterType = Enum.RaycastFilterType.Include

-- La précision du moment : elle s'ouvre en arrosant, et se referme dès qu'on lâche ou qu'on vise.
local function dispersionActuelle(a: Armes.Arme): number
	local hanche = math.min(a.dispersion + chaleur, a.dispersionMax)
	return hanche * (1 + (a.dispersionVisee - 1) * math.clamp(progressionVisee * 1.15, 0, 1))
end

local function enLair(): boolean
	return Etat.mode ~= "Sol" and Etat.mode ~= "Glissade"
end

-- Un nouveau joueur est plus aidé, seulement contre des bots : dans ses premiers duels (« Aide », écrit par le serveur)
-- et dans la grande arène ou en 2V2 jusqu'à ses premières éliminations (« Debutant », de 1 à 0).
local function aideDebutant(): number
	local duel = Etat.duel
	if duel and (duel:GetAttribute("Mode") ~= "2V2" or duel:GetAttribute("ContreJoueurs") or duel:GetAttribute("Coupe")) then
		return tonumber(duel:GetAttribute("Aide")) or 1
	end
	return 1 + (tonumber(joueur:GetAttribute("Debutant")) or 0)
end

-- La balle passe à côté, mais tout près d'un ennemi visible ? Elle le touche.
-- (à 100 studs/s, sans ça, un écran en retard d'une image suffit pour rater)
-- (avec le tir automatique, au doigt : tout ce qui a déclenché le tir touche, mais jamais dans la tête par hasard)
local function rattraper(a: Armes.Arme, origine: Vector3, direction: Vector3): (BasePart?, Vector3?)
	if a.plombs == 1 and TirAuto.actif() then
		local corps, point = TirAuto.chercher(a, origine, direction)
		if corps and point then
			return (corps:FindFirstChild("UpperTorso") or corps:FindFirstChild("Torso") or corps:FindFirstChild("HumanoidRootPart")) :: BasePart, point
		end
	end
	local aide = a.aide
	if aide <= 0 then
		return nil, nil
	end
	local debutant = aideDebutant()
	local meilleurePart: BasePart?, meilleurPoint: Vector3?, meilleur = nil, nil, 1
	for _, autre in Combattants.autour(joueur) do
		local corps = Combattants.personnage(autre)
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		if autre ~= joueur and corps and h and r and h.Health > 0 and not Combattants.allies(joueur, autre) then
			for _, hauteur in { 0.6, 1.5, -0.6, -1.8 } do
				local point = r.Position + Vector3.new(0, hauteur, 0)
				local vers = point - origine
				local loin = vers:Dot(direction)
				if loin > 2 and loin < a.portee then
					local ecart = (vers - direction * loin).Magnitude
					local permis = 1 + math.min(aide + loin * math.tan(math.rad(a.aideAngle)), aide * 2.2) * (if Combattants.estBot(autre) then debutant else 1) * (if enLair() then Config.MOUVEMENT.VISEE_AIR_BALLES else 1)
					if ecart / permis < meilleur and not workspace:Raycast(origine, vers, paramsMurs) then
						meilleur = ecart / permis
						meilleurePart = (corps:FindFirstChild("UpperTorso") or corps:FindFirstChild("Torso") or r) :: BasePart
						meilleurPoint = point
					end
				end
			end
		end
	end
	return meilleurePart, meilleurPoint
end

local function tirer()
	local a = arme()
	local t = os.clock()
	Etat.dernierTir = t
	tirAnime = t
	local coup = EffetsSkins.force(a.nom)
	Vibrations.choc(if a.cadence < 3 then 0.4 * coup else 0, 0.28 * coup, if a.cadence < 3 then 0.12 else 0.05)
	-- le petit retard dû à l'image en cours est rattrapé : même cadence à 15, 60 ou 240 images par seconde
	pretA = (if t - pretA < math.max(0.04, dureeImage * 1.2) then math.max(pretA, t - math.max(0.5 / a.cadence, dureeImage)) else t) + 1 / a.cadence
	pretes[a.nom] = pretA
	Etat.munitions[a.nom] -= 1
	tirsDepuis[a.nom] = (tirsDepuis[a.nom] or 0) + 1

	local viseeReelle = Etat.regard or camera.CFrame
	local origine = viseeReelle.Position
	local regard = viseeReelle.LookVector
	local bouche = positionBouche()
	local skin = if vue then vue.skin else "Standard"
	local lunette = a.nom == "Aiguille" and progressionVisee > 0.85
	local exclus: { Instance } = { camera }
	if perso then
		table.insert(exclus, perso)
	end
	for _, nom in { "Effets", "EffetsLocaux" } do
		local dossier = workspace:FindFirstChild(nom)
		if dossier then
			table.insert(exclus, dossier)
		end
	end
	paramsTir.FilterDescendantsInstances = exclus
	paramsMurs.FilterDescendantsInstances = Lieux.solides()

	if a.type == "Roquette" then
		Remotes.Tirer:FireServer(a.nom, origine, TirAuto.viserRoquette(a, origine, regard))
	else
		local dispersion = dispersionActuelle(a)
		local impacts = {}
		local cfRegard = CFrame.lookAt(Vector3.zero, regard)
		for i = 1, a.plombs do
			local direction
			if a.plombs > 1 then
				-- motif fixe pour le fusil : un plomb au centre, les autres en cercle (prévisible)
				if i == 1 then
					direction = regard
				else
					local angle = (i - 2) / (a.plombs - 1) * math.pi * 2 + math.random() * 0.25
					local ecart = math.rad(dispersion) * (0.7 + math.random() * 0.3)
					direction = (cfRegard * CFrame.Angles(math.sin(angle) * ecart, math.cos(angle) * ecart, 0)).LookVector
				end
			else
				direction = disperser(regard, dispersion)
			end
			local resultat = workspace:Raycast(origine, direction * a.portee, paramsTir)
			local modeleTouche = resultat and resultat.Instance:FindFirstAncestorWhichIsA("Model")
			local direct = modeleTouche ~= nil and modeleTouche:FindFirstChildOfClass("Humanoid") ~= nil
			local impact: { [string]: any } = { d = direction }
			local fin = origine + direction * a.portee
			local part: BasePart?, point: Vector3? = nil, nil
			if not direct then
				part, point = rattraper(a, origine, direction)
			end
			if part and point then
				impact.d = (point - origine).Unit
				impact.p, impact.x = part, point
				fin = point
				EffetsSkins.impact(skin, a.nom, point, -impact.d, true)
			elseif resultat then
				impact.p = resultat.Instance
				impact.x = resultat.Position
				for _, f in Etat.surImpact do
					f(resultat.Instance) -- les cibles de l'entraînement
				end
				fin = resultat.Position
				EffetsSkins.impact(skin, a.nom, resultat.Position, resultat.Normal, direct or a.plombs > 1 and i > 3)
			end
			table.insert(impacts, impact)
			-- dans la lunette, la balle part d'un peu plus bas pour ne pas boucher la vue
			local depart = if lunette then origine + camera.CFrame.UpVector * -0.6 + regard * 3 else bouche
			EffetsSkins.balle(skin, a.nom, depart, fin, a.plombs > 1)
		end
		Remotes.Tirer:FireServer(a.nom, origine, impacts)
	end

	coteTir = -coteTir
	if vue and vue.aura then
		vue.aura:tir()
	end
	if not lunette then
		-- en visant, l'éclair est plus petit pour bien voir sa cible
		EffetsSkins.tir(skin, a.nom, repereBouche, "moi", 1 - 0.5 * progressionVisee)
	end
	Sons.jouer(string.lower(a.nom) .. "_tir", { vitesse = EffetsSkins.hauteurSon(skin), variation = 0.05 })
	-- la pompe ou le verrou, juste après le tir
	local mecanique = Animations.SONS_TIR[a.nom]
	if mecanique and Etat.munitions[a.nom] > 0 then
		task.delay(mecanique.retard, function()
			if armeActuelle == a.nom and tirAnime == t then
				Sons.jouer(mecanique.son, { variation = 0.04, volume = 0.8 })
			end
		end)
	end
	-- recul : la caméra monte un peu, avec un léger balancement régulier, puis revient d'elle-même
	tirsDeSuite += 1
	local force = (1 - 0.35 * progressionVisee) * (if enLair() then Config.MOUVEMENT.VISEE_AIR_RECUL else 1)
	reculVoulu = Vector2.new(
		math.min(a.reculMax, reculVoulu.X + a.recul * force),
		math.clamp(reculVoulu.Y + math.sin(tirsDeSuite * 0.75) * a.reculCote * force, -a.reculMax * 0.4, a.reculMax * 0.4)
	)
	chaleur = math.min(a.dispersionMax, chaleur + a.gonflement)
	-- l'arme à l'écran recule vers l'épaule, sans monter devant la cible
	reculAngle += math.min(3.5, 0.5 + a.recul * 1.6) * (1 - 0.8 * progressionVisee)
	reculRecul += 0.07 + a.recul * 0.07

	if Etat.munitions[a.nom] <= 0 then
		task.delay(0.15, recharger)
	end
end

local function relacherTir()
	tirEnfonce = false
	tirDemandeA = -10
end

local function boucleTir(dt: number)
	dureeImage = math.min(dt, 0.1)
	-- le relâchement du clic peut se perdre (fenêtre quittée, menu ouvert…) : on vérifie la vraie souris
	if tirEnfonce and boutonTir == Enum.UserInputType.MouseButton1 and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		tirEnfonce = false
	end
	if Etat.menuOuvert or Etat.fige or not vivant() or not vue then
		relacherTir()
		return
	end
	local a = arme()
	local t = os.clock()
	local clic = t - tirDemandeA <= TAMPON_TIR
	-- (la lunette : il faut viser, comme pour un vrai tir)
	local auto = TirAuto.tire(a, Etat.regard or camera.CFrame, t, a.nom ~= "Aiguille" or (Etat.vise and progressionVisee > 0.6))
	-- bouton maintenu : seules les armes automatiques continuent
	if (clic or (tirEnfonce and a.auto) or auto) and t >= pretA and not Etat.enRecharge then
		tirDemandeA = -10
		if Etat.munitions[a.nom] > 0 then
			tirer()
		else
			if clic then
				Sons.jouer("vide")
			end
			recharger()
		end
	elseif not Etat.enRecharge and TirAuto.recharge(a, Etat.munitions[a.nom], t) then
		recharger()
	end
end

--------------------------------------------------------------------------------
-- Animation de l'arme à l'écran
--------------------------------------------------------------------------------

local poseInspection = CFrame.identity
local function animer(dt: number)
	local v = vue
	if not v then
		return
	end
	-- dans les menus, l'arme en main n'a rien à faire à l'écran
	if Etat.pageOuverte or Etat.bilanOuvert or Etat.ralenti or Etat.survol then
		if v.modele.Parent then
			v.modele.Parent = nil
			if v.aura then
				v.aura:maj(CFrame.new(0, 9000, 0), 0)
			end
		end
		return
	elseif not v.modele.Parent then
		v.modele.Parent = camera
	end
	if v.contour and v.contour.Color ~= Etat.accentArene then
		v.contour.Color = Etat.accentArene
	end
	local a = arme()
	local lissage = 1 - math.exp(-12 * dt)

	-- visée
	local veutViser = Etat.vise and not Etat.enRecharge and vivant()
	progressionVisee += ((if veutViser then 1 else 0) - progressionVisee) * (1 - math.exp(-dt * 2.6 / a.tempsVisee))

	-- recul de la caméra et précision : tout revient au calme en quelques dixièmes de seconde
	reculVoulu *= math.exp(-a.reculRetour * dt)
	Etat.recul += (reculVoulu - Etat.recul) * (1 - math.exp(-38 * dt))
	if os.clock() - Etat.dernierTir > 1.6 / a.cadence then
		chaleur *= math.exp(-14 * dt)
		tirsDeSuite = 0
	end
	Etat.dispersion = dispersionActuelle(a)
	Etat.zoomFov = if veutViser then a.zoomFov else nil
	local sensibilite = Reglages.valeurs.sensibilite
	UserInputService.MouseDeltaSensitivity = sensibilite * (if veutViser then math.tan(math.rad(a.zoomFov / 2)) / math.tan(math.rad(Reglages.valeurs.fov / 2)) * Reglages.valeurs.sensibiliteVisee else 1) * Etat.freinVisee

	-- il admire son arme
	local t = os.clock()
	local admire = inspecteA
	if admire and (t - admire > Animations.INSPECTION or tirEnfonce or veutViser or Etat.enRecharge or Etat.dernierTir > admire) then
		inspecteA, admire = nil, nil
	end
	inspection += ((if admire then 1 else 0) - inspection) * (1 - math.exp(-20 * dt))

	-- en sprint, l'arme se baisse (elle revient instantanément dès qu'on tire ou qu'on vise)
	local sprinte = Etat.enSprint and not admire and not veutViser and not tirEnfonce and t - Etat.dernierTir > 0.35 and not Etat.enRecharge
	progressionSprint += ((if sprinte then 1 else 0) - progressionSprint) * (1 - math.exp(-(if sprinte then 8 else 22) * dt))

	-- balancement selon les mouvements de la souris
	local delta = UserInputService:GetMouseDelta()
	balancement += (Vector2.new(-delta.X, -delta.Y) * (0.0025 / 60 / math.max(dt, 1 / 1000)) - balancement) * lissage
	balancement = Vector2.new(math.clamp(balancement.X, -0.12, 0.12), math.clamp(balancement.Y, -0.12, 0.12))

	-- pas de course
	local bobX, bobY = 0, 0
	if Etat.mode == "Sol" and Etat.vitesse > 2 then
		tempsPas += dt * (6 + Etat.vitesse * 0.22)
		local force = math.min(Etat.vitesse / 30, 1.2) * (1 - progressionVisee * 0.85)
		bobX = math.sin(tempsPas) * 0.035 * force
		bobY = -math.abs(math.cos(tempsPas)) * 0.045 * force
	end

	-- recul
	reculAngle *= math.exp(-17 * dt)
	reculRecul *= math.exp(-17 * dt)

	-- postures (glissade, course murale, rechargement, sortie de l'arme)
	local roulis = 0
	if Etat.mode == "Glissade" then
		roulis = 0.35
	elseif Etat.mode == "Mur" then
		roulis = -Etat.coteMur * 0.25
	end
	-- recharge et mécanique : poses calculées par AnimationsArmes
	local repos = CFrame.new(v.mainGauche)
	local pose: Animations.Pose
	local figure = CFrame.identity
	if Etat.enRecharge then
		local p = math.clamp((t - Etat.debutRecharge) / math.max(0.01, Etat.finRecharge - Etat.debutRecharge), 0, 1)
		pose = Animations.recharge(a.nom, p, repos)
		figure = Animations.figure(v.skin, p, v.bouche.Y)
		local liste = Animations.evenements(a.nom)
		while evenementsFaits < #liste and p >= liste[evenementsFaits + 1].p do
			evenementsFaits += 1
			local e = liste[evenementsFaits]
			if e.son then
				Sons.jouer(e.son, { variation = 0.03 })
			end
			if e.choc then
				Etat.secousse += Vector2.new(-0.5 * e.choc, (math.random() - 0.5) * 0.4 * e.choc)
			end
			if e.effet then
				EffetsSkins.recharge(v.skin, repereMunition, e.effet)
			end
		end
	else
		pose = Animations.tir(a.nom, t - tirAnime, repos, Etat.munitions[a.nom] <= 0)
	end
	munitionEnMain = pose.objet or ((pose.pieces.Chargeur or CFrame.identity) * CENTRES_MUNITION[a.nom])
	apparition = math.max(0, apparition - dt * 4)

	-- l'arme « tombe » un peu à l'atterrissage
	local depuisAtterrissage = t - Etat.dernierAtterrissage
	local chocAtterrissage = if depuisAtterrissage < 0.35
		then math.sin(depuisAtterrissage / 0.35 * math.pi) * (0.25 + Etat.forceAtterrissage)
		else 0
	-- en l'air, l'arme flotte légèrement vers le haut
	local flottement = if Etat.mode == "Air" or Etat.mode == "Mur" then math.clamp(-Etat.vitesseVerticale / 300, -0.08, 0.12) else 0

	-- en visant, l'arme ne bouge presque plus : son viseur reste exactement là où partent les balles
	local libre = 1 - 0.95 * progressionVisee
	local base = POSITION_HANCHE:Lerp(v.visee, progressionVisee)
	local sprintCf = CFrame.new(0.12 * progressionSprint, -0.22 * progressionSprint, 0.08 * progressionSprint)
		* CFrame.Angles(-0.3 * progressionSprint, 0.55 * progressionSprint, 0.25 * progressionSprint)
	local cf = camera.CFrame
		* base
		* sprintCf
		* CFrame.new(bobX, bobY - apparition * 0.6 + (flottement - chocAtterrissage * 0.18) * libre, reculRecul)
		* CFrame.Angles(
			balancement.Y * libre + math.rad(reculAngle) - apparition * 0.8 - chocAtterrissage * 0.12 * libre,
			balancement.X * libre,
			roulis * libre
		)
		-- le mouvement propre au skin, plus discret en visant
		* CFrame.identity:Lerp(EffetsSkins.mouvement(v.skin, t - Etat.dernierTir, EffetsSkins.force(a.nom), coteTir), 0.55 - 0.45 * progressionVisee)
	local lueur = EffetsSkins.lumieres(v.skin, v.neon, t, t - Etat.dernierTir)
	for _, part in v.lumieres do
		part.Color = lueur
	end

	-- En visant, les vitres du viseur deviennent totalement transparentes : on voit la cible à travers.
	for _, vitre in v.verres do
		vitre.part.Transparency = vitre.normal + (1 - vitre.normal) * math.clamp(progressionVisee * 1.6, 0, 1)
	end

	-- Avec la lunette de l'Aiguille, on cache l'arme quand on vise.
	local cacher = a.nom == "Aiguille" and progressionVisee > 0.85
	if cacher ~= vueCachee then
		vueCachee = cacher
		for _, part in v.fixes do
			part.LocalTransparencyModifier = if cacher then 1 else 0
		end
	end

	if inspection > 0.01 then
		if admire then
			poseInspection = Animations.inspection((t - admire) / Animations.INSPECTION)
		end
		cf *= CFrame.identity:Lerp(poseInspection, inspection)
	end
	cf *= pose.arme
	local cfArme = cf * figure
	v.arme:PivotTo(cfArme)
	v.brasDroit:PivotTo(cf * pose.droite)
	v.brasGauche:PivotTo(cf * pose.gauche)
	for nom, liste in v.mobiles do
		local decalage = pose.pieces[nom] or CFrame.identity
		local cachee = cacher or pose.caches[nom] == true
		for _, m in liste do
			m.part.CFrame = cfArme * decalage * m.base
			local voulue = if cachee then 1 else 0
			if m.part.LocalTransparencyModifier ~= voulue then
				m.part.LocalTransparencyModifier = voulue
			end
		end
	end
	local objet = v.objet
	if objet then
		-- sans chargeur séparé, la cellule n'apparaît que quand la main la tient
		local tenue = pose.objet
		if not tenue and Etat.enRecharge and pose.pieces.Chargeur and pose.pieces.Chargeur.Position.Magnitude > 0.02 then
			tenue = pose.pieces.Chargeur * CENTRES_MUNITION[a.nom]
		end
		objet:PivotTo(if tenue then cfArme * tenue else cf * CFrame.new(0, -40, 0))
	end

	-- l'aura suit l'arme ; elle s'efface en visant pour laisser voir la cible
	if v.aura then
		v.aura:maj(cfArme, if cacher then 0 else (0.55 + 0.45 * inspection) * math.clamp(1 - progressionVisee * 1.3, 0, 1) * (1 - apparition))
	end

	-- On cache notre propre arme « troisième personne » (vue seulement par les autres).
	-- Le moteur remet la transparence à zéro à chaque image à la première personne : on la garde cachée.
	local outil = perso and perso:FindFirstChild("ArmeVisible")
	if outil ~= outilCache or t > prochainRecensement then
		if outil ~= outilCache and suiviOutil then
			suiviOutil:Disconnect()
			suiviOutil = nil
		end
		outilCache = outil
		prochainRecensement = t + 1
		table.clear(piecesOutil)
		if outil then
			suiviOutil = suiviOutil or outil.DescendantAdded:Connect(cacherPiece)
			for _, part in outil:GetDescendants() do
				cacherPiece(part)
			end
		end
	end
	for _, part in piecesOutil do
		part.LocalTransparencyModifier = 1
	end
end

--------------------------------------------------------------------------------
-- Touches
--------------------------------------------------------------------------------

local TOUCHES_ARMES = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
}

-- RECHARGER avec un chargeur plein : rien à remplir, on admire son arme
local function rechargerOuAdmirer()
	local a = arme()
	if Etat.munitions[a.nom] >= a.chargeur then
		inspecter()
	else
		recharger()
	end
end

-- les boutons tactiles (Tactile.client.luau)
Etat.commandes.HookshotTir = function(debut: boolean)
	tirEnfonce = debut and not Etat.menuOuvert
	if tirEnfonce then
		tirDemandeA = os.clock()
		boutonTir = Enum.UserInputType.Touch
	end
end
Etat.commandes.HookshotVisee = function(debut: boolean)
	Etat.vise = debut and not Etat.menuOuvert
end
Etat.commandes.HookshotRecharge = function(debut: boolean)
	if debut and not Etat.menuOuvert then
		rechargerOuAdmirer()
	end
end
Etat.commandes.HookshotInspecte = function(debut: boolean)
	if debut and not Etat.menuOuvert then
		inspecter()
	end
end
for i, nom in Armes.ORDRE do
	Etat.commandes["Arme" .. i] = function(debut: boolean)
		if debut and not Etat.menuOuvert and Etat.arme ~= nom then
			Etat.vise = false
			changerArme(nom)
		end
	end
end
Etat.commandes.ArmeSuivante = function(debut: boolean)
	if debut and not Etat.menuOuvert then
		Etat.vise = false
		armeVoisine(1)
	end
end

local function action(nom: string, etatEntree: Enum.UserInputState, entree: InputObject): Enum.ContextActionResult
	if Etat.menuOuvert then
		relacherTir()
		Etat.vise = false
		return Enum.ContextActionResult.Pass
	end
	local debut = etatEntree == Enum.UserInputState.Begin
	local fin = etatEntree == Enum.UserInputState.End or etatEntree == Enum.UserInputState.Cancel
	if nom == "HookshotTir" then
		if debut then
			tirEnfonce = true
			tirDemandeA = os.clock()
			boutonTir = entree.UserInputType
		elseif fin then
			tirEnfonce = false
		end
	elseif nom == "HookshotVisee" then
		Etat.vise = debut or (not fin and Etat.vise)
	elseif nom == "HookshotRecharge" then
		if debut then
			rechargerOuAdmirer()
		end
	elseif nom == "HookshotInspecte" then
		if debut then
			inspecter()
		end
	elseif nom == "HookshotArme" then
		if debut then
			local index = TOUCHES_ARMES[entree.KeyCode]
			if index then
				changerArme(Armes.ORDRE[index])
			elseif entree.KeyCode == Enum.KeyCode.ButtonR1 then
				armeVoisine(1)
			elseif entree.KeyCode == Enum.KeyCode.ButtonL1 then
				armeVoisine(-1)
			end
		end
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("HookshotTir", action, false, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
ContextActionService:BindAction("HookshotVisee", action, false, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2)
ContextActionService:BindAction("HookshotRecharge", action, false, Enum.KeyCode.R, Enum.KeyCode.DPadLeft)
ContextActionService:BindAction("HookshotInspecte", action, false, Enum.KeyCode.V, Enum.KeyCode.DPadRight)
ContextActionService:BindAction(
	"HookshotArme",
	action,
	false,
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL1
)

UserInputService.InputChanged:Connect(function(entree, traite)
	if not traite and not Etat.menuOuvert and entree.UserInputType == Enum.UserInputType.MouseWheel then
		armeVoisine(if entree.Position.Z > 0 then -1 else 1)
	end
end)

-- Fenêtre quittée (Alt+Tab, notification…) : plus rien n'est enfoncé
UserInputService.WindowFocusReleased:Connect(function()
	relacherTir()
	Etat.vise = false
end)

-- Correction des munitions par le serveur (il a toujours le dernier mot).
Remotes.Munitions.OnClientEvent:Connect(function(nom: string, quantite: number)
	local a = Armes.liste[nom]
	if a then
		-- « chargeur plein » met un moment à arriver : les balles déjà tirées depuis ne reviennent pas
		Etat.munitions[nom] = if quantite >= a.chargeur then math.max(0, quantite - (tirsDepuis[nom] or 0)) else quantite
	end
end)

--------------------------------------------------------------------------------
-- Personnage
--------------------------------------------------------------------------------

local function surPersonnage(p: Model)
	perso = p
	for nom, a in Armes.liste do
		Etat.munitions[nom] = a.chargeur
		tirsDepuis[nom] = 0
	end
	relacherTir()
	Etat.vise = false
	p:WaitForChild("HumanoidRootPart")
	changerArme(armeActuelle, true)
	local h = p:WaitForChild("Humanoid") :: Humanoid
	h.Died:Once(function()
		rangerVue()
		Etat.zoomFov = nil
		Etat.enRecharge = false
		UserInputService.MouseDeltaSensitivity = Reglages.valeurs.sensibilite
	end)
end

joueur.CharacterAdded:Connect(surPersonnage)
if joueur.Character then
	task.spawn(surPersonnage, joueur.Character)
end

RunService.Heartbeat:Connect(boucleTir)
RunService:BindToRenderStep("HookshotArme", Enum.RenderPriority.Camera.Value + 2, animer)
