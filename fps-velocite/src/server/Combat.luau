--!strict
-- 💥 LE COMBAT (côté serveur, anti-triche)
-- Le joueur vise et tire sur son écran, puis envoie ses tirs au serveur. Le serveur vérifie
-- tout (cadence, munitions, position, murs entre les deux) avant d'appliquer les dégâts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Config = require(ReplicatedStorage.Shared.Config)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Style = require(ReplicatedStorage.Shared.Style)

-- Un combattant est un joueur ou un bot (voir shared/Combattants).
type Combattant = Combattants.Combattant

type EtatJoueur = {
	arme: string,
	munitions: { [string]: number },
	dernierTir: number,
	prets: { [string]: number }, -- quand chaque arme pourra retirer : chacune a sa propre cadence
	debutRecharge: number,
	changeA: number, -- quand il a pris l'arme qu'il tient
	visuelA: number, -- quand on lui a mis cette arme dans la main
	jetonRecharge: number,
	enRecharge: boolean,
}

type Agression = { attaquant: Combattant, arme: string, date: number, tete: boolean }

local Combat = {}
Combat.actif = true -- grande arène : false pendant l'entracte entre deux parties
Combat.duelsActifs = {} :: { [string]: boolean } -- duels où l'on peut se battre en ce moment (voir Duels.luau)

local etats: { [Combattant]: EtatJoueur } = {}
local agressions: { [Combattant]: Agression } = {}
local derniersDegats: { [Combattant]: number } = {}
local contributions: { [Combattant]: { [Combattant]: number } } = {}

local function maintenant(): number
	return os.clock()
end

-- N'envoie qu'aux vrais joueurs (un bot n'a pas d'écran)
local function envoyer(remote: RemoteEvent, c: Combattant, ...: any)
	if c:IsA("Player") then
		remote:FireClient(c, ...)
	end
end

-- N'envoie qu'à ceux qui ont ce monde sous les yeux (sa partie, son duel, celui qu'il regarde) : les autres n'ont rien à voir
local function diffuser(remote: RemoteEvent, source: Combattant, ...: any)
	local monde = Combattants.monde(source)
	for _, joueur in Players:GetPlayers() do
		if Combattants.vu(joueur) == monde then
			remote:FireClient(joueur, ...)
		end
	end
end
Combat.diffuser = diffuser

-- Peut-il tirer et être blessé maintenant ?
function Combat.enCours(c: Combattant): boolean
	local monde = Combattants.monde(c)
	if monde == "" then
		return Combat.actif
	end
	return monde == "Entrainement" or Combat.duelsActifs[monde] == true
end

local function vivant(perso: Model?): (Humanoid?, BasePart?)
	if not perso then
		return nil, nil
	end
	local hum = perso:FindFirstChildOfClass("Humanoid")
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and racine and hum.Health > 0 then
		return hum, racine
	end
	return nil, nil
end

local function nouvelEtat(): EtatJoueur
	local munitions = {}
	for nom, arme in Armes.liste do
		munitions[nom] = arme.chargeur
	end
	return { arme = Armes.PAR_DEFAUT, munitions = munitions, dernierTir = 0, prets = {}, debutRecharge = 0, changeA = 0, visuelA = 0, jetonRecharge = 0, enRecharge = false }
end

local paramsDecor = RaycastParams.new()
paramsDecor.FilterType = Enum.RaycastFilterType.Include

local function majFiltreDecor()
	paramsDecor.FilterDescendantsInstances = Lieux.solides()
end

-- Retrouve le personnage (et son humanoïde) auquel appartient une pièce touchée.
local function personnageDe(part: Instance): (Model?, Humanoid?)
	local courant: Instance? = part.Parent
	while courant and courant ~= workspace do
		local hum = courant:FindFirstChildOfClass("Humanoid")
		if hum then
			return courant :: Model, hum
		end
		courant = courant.Parent
	end
	return nil, nil
end

--------------------------------------------------------------------------------
-- Dégâts
--------------------------------------------------------------------------------

-- Dernier joueur qui a blessé « victime » (pour compter les éliminations, même dans le vide).
function Combat.dernierAttaquant(victime: Combattant, delaiMax: number): (Combattant?, string?, boolean)
	local a = agressions[victime]
	if a and maintenant() - a.date <= delaiMax and a.attaquant.Parent then
		return a.attaquant, a.arme, a.tete
	end
	return nil, nil, false
end

-- Ceux qui ont vraiment abîmé la victime pendant cette vie (puis on oublie : elle va réapparaître).
function Combat.participants(victime: Combattant): { [Combattant]: number }
	local liste = contributions[victime] or {}
	contributions[victime] = nil
	return liste
end

function Combat.dernierDegat(joueur: Combattant): number
	return derniersDegats[joueur] or 0
end

-- Quand un adversaire l'a touché pour la dernière fois (se blesser soi-même avec une explosion ne compte pas)
function Combat.derniereAttaque(joueur: Combattant): number
	local a = agressions[joueur]
	return if a then a.date else 0
end

function Combat.infliger(victime: Combattant, degats: number, attaquant: Combattant?, nomArme: string, source: Vector3?, tete: boolean?)
	if not Combat.enCours(victime) then
		return
	end
	-- au centre d'entraînement, personne ne peut se blesser ; et on ne se blesse pas d'un monde à l'autre
	local monde = Combattants.monde(victime)
	if monde == "Entrainement" or (attaquant and Combattants.monde(attaquant) ~= monde) then
		return
	end
	if attaquant and attaquant ~= victime and Combattants.allies(attaquant, victime) then
		return
	end
	local perso = Combattants.personnage(victime)
	local hum = vivant(perso)
	if not hum or not perso or perso:FindFirstChildOfClass("ForceField") then
		return
	end
	if attaquant and attaquant ~= victime then
		agressions[victime] = { attaquant = attaquant, arme = nomArme, date = maintenant(), tete = tete == true }
	end
	derniersDegats[victime] = maintenant()
	if attaquant and Combattants.estBot(attaquant) then
		degats *= if nomArme == "Aiguille" and not attaquant:GetAttribute("ArmeImposee") then Config.BOTS.SNIPER_DEGATS else ((attaquant:GetAttribute("Force") :: number?) or Config.BOTS.DEGATS)
		if monde == "" or attaquant:GetAttribute("Menage") then -- grande arène, 2V2 : les bots ménagent celui qui découvre le jeu
			degats *= 1 - Config.BOTS.MENAGE_DEBUTANT * ((victime:GetAttribute("Debutant") :: number?) or 0)
		end
	end
	-- la règle de la Folie du jour
	local folie = if attaquant and attaquant ~= victime then Folies.de(victime) else nil
	if folie then
		degats *= if folie.tetes then (if tete then Folies.TETE else Folies.CORPS) else 1
		degats = if folie.fragile then math.max(degats, hum.MaxHealth) else degats
	end
	if attaquant and attaquant ~= victime then
		-- pour le tableau des scores : dégâts infligés, et qui a aidé à éliminer qui
		local reels = math.min(degats, hum.Health)
		attaquant:SetAttribute("Degats", ((attaquant:GetAttribute("Degats") :: number?) or 0) + reels)
		local liste = contributions[victime] or {}
		contributions[victime] = liste
		liste[attaquant] = (liste[attaquant] or 0) + reels
		local sien = if folie and folie.vol then vivant(Combattants.personnage(attaquant)) else nil
		if folie and folie.vol and sien then
			sien.Health = math.min(sien.MaxHealth, sien.Health + reels * folie.vol)
		end
	end
	hum:TakeDamage(degats)
	if source then
		envoyer(Remotes.Degats, victime, source, degats)
	end
end

--------------------------------------------------------------------------------
-- Arme visible dans la main (vue par les autres joueurs)
--------------------------------------------------------------------------------

local function equiperVisuel(joueur: Combattant, nom: string)
	local perso = Combattants.personnage(joueur)
	if not vivant(perso) or not perso then
		return
	end
	local ancien = perso:FindFirstChild("ArmeVisible")
	if ancien then
		ancien:Destroy()
	end
	local skin = joueur:GetAttribute("Skin_" .. nom)
	local modele = Assembleur.construire(nom, {
		ancre = false,
		collisions = false,
		skin = if typeof(skin) == "string" then skin else nil,
	})
	local outil = Instance.new("Tool")
	outil.Name = "ArmeVisible"
	outil.CanBeDropped = false
	outil.ManualActivationOnly = true
	outil.RequiresHandle = true
	outil:SetAttribute("Arme", nom)
	outil:SetAttribute("Skin", Assembleur.skinValide(skin))
	-- La « poignée » de l'outil est la racine du modèle : elle est à la main droite dans Blender.
	local racine = modele.PrimaryPart :: BasePart
	racine.Name = "Handle"
	for _, enfant in modele:GetChildren() do
		enfant.Parent = outil
	end
	modele:Destroy()
	outil.Grip = CFrame.new(0, 0, 0.15)
	outil.Parent = perso
	perso:SetAttribute("Arme", nom)
end

--------------------------------------------------------------------------------
-- Tirs à balles (vérifiés)
--------------------------------------------------------------------------------

-- Un vrai point ou une vraie direction. Un tricheur peut envoyer « NaN » (pas un nombre) : toutes les
-- comparaisons avec NaN sont fausses, il passerait donc à travers tous les contrôles.
local function vecteur(v: any): boolean
	return typeof(v) == "Vector3" and (v :: Vector3).Magnitude < 1e5
end

-- De combien une position annoncée peut s'écarter de celle que connaît le serveur, à cause du délai d'internet.
-- La vitesse vient de l'ordinateur du joueur : sans plafond, un tricheur en annoncerait une énorme pour tirer
-- de n'importe où.
local function retard(racine: BasePart?): number
	local v = if racine then racine.AssemblyLinearVelocity.Magnitude else 0
	return if v < Config.MOUVEMENT.VITESSE_MAX then v * 0.16 else Config.MOUVEMENT.VITESSE_MAX * 0.16
end

-- Où chacun est passé pendant la dernière demi-seconde. Un joueur voit les autres avec un peu de retard :
-- quand il tire juste, il touche la cible là où elle était, pas là où elle est (elle a pu dasher entre-temps).
local PASSAGES = 40 -- positions gardées par personnage
local PASSE_MAX = 0.45 -- secondes de retard acceptées
type Passage = { suivant: number, positions: { Vector3 }, dates: { number } }
local passages: { [Combattant]: Passage } = {}

local function noterPassages()
	local t = maintenant()
	for c in etats do
		local _, racine = vivant(Combattants.personnage(c))
		if racine then
			local p = passages[c]
			if not p then
				p = { suivant = 1, positions = {}, dates = {} }
				passages[c] = p
			end
			p.positions[p.suivant], p.dates[p.suivant] = racine.Position, t
			p.suivant = p.suivant % PASSAGES + 1
		end
	end
end

-- Est-il passé à moins de `rayon` de ce point, il y a un instant ?
local function estPasse(c: Combattant?, point: Vector3, rayon: number): boolean
	local p = if c then passages[c] else nil
	if p then
		local t = maintenant()
		for i, position in p.positions do
			if t - p.dates[i] <= PASSE_MAX and (position - point).Magnitude <= rayon then
				return true
			end
		end
	end
	return false
end

local function validerImpact(tireur: Combattant, origine: Vector3, impact: any, arme: Armes.Arme): (Model?, Humanoid?, BasePart?, Vector3?)
	local RIEN = nil :: any
	if typeof(impact) ~= "table" then
		return RIEN
	end
	local dir, cible, pos = impact.d, impact.p, impact.x
	if not vecteur(dir) or typeof(cible) ~= "Instance" or not vecteur(pos) then
		return RIEN
	end
	if not cible:IsA("BasePart") or dir.Magnitude < 0.5 then
		return RIEN
	end
	local perso, hum = personnageDe(cible)
	if not perso or not hum or hum.Health <= 0 or perso == Combattants.personnage(tireur) then
		return RIEN
	end
	local distance = (pos - origine).Magnitude
	if distance > arme.portee + 5 or distance < 0.05 then
		return RIEN
	end
	-- La direction envoyée doit bien pointer vers la position touchée.
	if dir.Unit:Dot((pos - origine).Unit) < 0.97 then
		return RIEN
	end
	-- La position touchée doit être proche de la pièce (on tolère la latence).
	local racineCible = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	local proche = cible.Size.Magnitude / 2 + 5
	if (pos - cible.Position).Magnitude > proche + retard(racineCible) then
		local decalage = if racineCible then cible.Position - racineCible.Position else Vector3.zero
		if not estPasse(Combattants.duPersonnage(perso), pos - decalage, proche) then
			return RIEN
		end
	end
	-- Pas de mur entre le tireur et la cible.
	local versCible = pos - origine
	local mur = workspace:Raycast(origine, versCible.Unit * math.max(0, versCible.Magnitude - 1), paramsDecor)
	if mur then
		return RIEN
	end
	return perso, hum, cible, pos
end

local function estTete(perso: Model, cible: BasePart): boolean
	if cible.Name == "Head" then
		return true
	end
	local tete = perso:FindFirstChild("Head") :: BasePart?
	return cible.Parent ~= nil and cible.Parent:IsA("Accessory") and tete ~= nil and cible.Position.Y > tete.Position.Y - 0.3
end

-- La visée de chacun : tirs partis, tirs qui ont touché un adversaire, dont dans la tête.
-- (une seule fois par tir, même au fusil à pompe ; gardé ici, sans rien envoyer aux joueurs)
export type Visee = { tirs: number, touches: number, tetes: number }
local visees: { [Combattant]: Visee } = {}

function Combat.visee(c: Combattant): Visee
	local v = visees[c]
	if not v then
		v = { tirs = 0, touches = 0, tetes = 0 }
		visees[c] = v
	end
	return v
end

function Combat.remettreVisee(c: Combattant)
	visees[c] = nil
end

local function tirerBalles(tireur: Combattant, arme: Armes.Arme, origine: Vector3, impacts: any)
	if typeof(impacts) ~= "table" then
		return
	end
	local total: { [Combattant]: { degats: number, tete: boolean } } = {}
	local fins: { Vector3 } = {}
	local compte = 0
	for _, impact in impacts do
		compte += 1
		if compte > arme.plombs then
			break
		end
		if typeof(impact) == "table" and vecteur(impact.d) and impact.d.Magnitude > 0.5 then
			local fin = if vecteur(impact.x) then impact.x else origine + impact.d.Unit * arme.portee
			table.insert(fins, fin)
		end
		local perso, _hum, cible, pos = validerImpact(tireur, origine, impact, arme)
		if perso and cible and pos then
			local victime = Combattants.duPersonnage(perso)
			if victime and Combattants.monde(victime) == Combattants.monde(tireur) and not Combattants.allies(victime, tireur) then
				local tete = estTete(perso, cible)
				local degats = arme.degats * Armes.chute(arme, (pos - origine).Magnitude) * (if tete then arme.multTete else 1)
				local cumul: { degats: number, tete: boolean } = total[victime] or { degats = 0, tete = false }
				cumul.degats += degats
				cumul.tete = cumul.tete or tete
				total[victime] = cumul
			end
		end
	end
	local visee = Combat.visee(tireur)
	visee.tirs += 1
	local touche, dansLaTete = false, false
	for victime, cumul in total do
		touche, dansLaTete = true, dansLaTete or cumul.tete
		Combat.infliger(victime, cumul.degats, tireur, arme.nom, origine, cumul.tete)
		local humVictime = vivant(Combattants.personnage(victime))
		envoyer(Remotes.Touche, tireur, math.floor(cumul.degats + 0.5), cumul.tete, humVictime == nil)
	end
	visee.touches += if touche then 1 else 0
	visee.tetes += if dansLaTete then 1 else 0
	diffuser(Remotes.EffetTir, tireur, tireur, arme.nom, origine, fins)
end

--------------------------------------------------------------------------------
-- Roquettes (simulées par le serveur)
--------------------------------------------------------------------------------

local function exploser(tireur: Combattant, arme: Armes.Arme, centre: Vector3, skin: string)
	local rayon = arme.rayonExplosion or 12
	diffuser(Remotes.Explosion, tireur, centre, rayon, skin)
	majFiltreDecor()
	local visee = Combat.visee(tireur)
	local compte = false
	for _, joueur in Combattants.autour(tireur) do
		local persoTouche = Combattants.personnage(joueur)
		local hum, racine = vivant(persoTouche)
		if hum and racine then
			local vers = racine.Position - centre
			local distance = math.max(0, vers.Magnitude - 1.5)
			if distance < rayon then
				local mur = workspace:Raycast(centre, vers, paramsDecor)
				if not mur then
					local force = 1 - distance / rayon
					local degats = arme.degats * (0.25 + 0.75 * force)
					if joueur == tireur then
						degats *= arme.degatsSoi or 0.3
					end
					local touche = Combat.enCours(joueur) and not Combattants.allies(joueur, tireur) and not (persoTouche :: Model):FindFirstChildOfClass("ForceField")
					if degats > 0 then
						Combat.infliger(joueur, degats, tireur, arme.nom, centre)
					end
					if touche and joueur ~= tireur then
						if not compte then
							compte = true
							visee.touches += 1
						end
						envoyer(Remotes.Touche, tireur, math.floor(degats + 0.5), false, hum.Health <= 0)
					end
					-- Le souffle : appliqué par le joueur lui-même (c'est lui qui contrôle son personnage).
					local direction = (vers + Vector3.new(0, 2, 0))
					direction = if direction.Magnitude > 0.01 then direction.Unit else Vector3.yAxis
					local souffle = direction * (arme.souffle or 80) * (0.45 + 0.55 * force)
					if joueur:IsA("Player") then
						Remotes.Souffle:FireClient(joueur, souffle)
					else
						racine.AssemblyLinearVelocity += souffle
					end
				end
			end
		end
	end
end

local function tirerRoquette(tireur: Combattant, arme: Armes.Arme, origine: Vector3, direction: any)
	if not vecteur(direction) or direction.Magnitude < 0.5 then
		return
	end
	direction = direction.Unit
	Combat.visee(tireur).tirs += 1
	local effets = workspace:FindFirstChild("Effets") or workspace
	local skin = Assembleur.skinValide(tireur:GetAttribute("Skin_" .. arme.nom))
	local modele = Assembleur.construire("Roquette", { ancre = true, collisions = false })
	modele:SetAttribute("Skin", skin) -- les effets de la roquette et de l'explosion suivent le skin
	diffuser(Remotes.EffetTir, tireur, tireur, arme.nom, origine, {})
	local racine = modele.PrimaryPart :: BasePart
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0.15, 0, 0.7)
	a0.Parent = racine
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-0.15, 0, 0.7)
	a1.Parent = racine
	local trainee = Instance.new("Trail")
	trainee.Attachment0 = a0
	trainee.Attachment1 = a1
	trainee.Lifetime = 0.35
	trainee.LightEmission = 1
	trainee.Color = ColorSequence.new(arme.couleur)
	trainee.Transparency = NumberSequence.new(0.1, 1)
	trainee.WidthScale = NumberSequence.new(1, 0)
	trainee.Parent = racine
	local lumiere = Instance.new("PointLight")
	lumiere.Color = arme.couleur
	lumiere.Range = 12
	lumiere.Brightness = 3
	lumiere.Parent = racine

	local pos = origine + direction * 2
	modele:PivotTo(CFrame.lookAt(pos, pos + direction))
	modele.Parent = effets

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: { Instance } = { effets }
	local persoTireur = Combattants.personnage(tireur)
	if persoTireur then
		table.insert(exclus, persoTireur)
	end
	params.FilterDescendantsInstances = exclus
	local vitesse = arme.vitesseRoquette or 120
	local depart = maintenant()
	local connexion: RBXScriptConnection
	connexion = RunService.Heartbeat:Connect(function(dt)
		local pas = direction * vitesse * dt
		local resultat = workspace:Raycast(pos, pas, params)
		if resultat then
			connexion:Disconnect()
			modele:Destroy()
			exploser(tireur, arme, resultat.Position + resultat.Normal * 0.6, skin)
		elseif maintenant() - depart > 6 then
			connexion:Disconnect()
			modele:Destroy()
		else
			pos += pas
			modele:PivotTo(CFrame.lookAt(pos, pos + direction))
		end
	end)
end

--------------------------------------------------------------------------------
-- Réception des demandes des joueurs
--------------------------------------------------------------------------------

-- Sur une connexion irrégulière (wifi, 4G), les messages arrivent parfois en retard puis collés les uns aux
-- autres : un tir peut arriver jusqu'à ce nombre de secondes en avance. L'avance ne se cumule pas : sur la durée,
-- personne ne tire plus vite que la cadence de son arme.
local TOLERANCE_RESEAU = 0.2

local function surTir(joueur: Player, nomArme: any, origine: any, donnees: any)
	local etat = etats[joueur]
	if not etat or not Combat.enCours(joueur) or typeof(nomArme) ~= "string" or not vecteur(origine) then
		return
	end
	local arme = Armes.liste[nomArme]
	if not arme or nomArme ~= etat.arme then
		return
	end
	local perso = joueur.Character
	local hum, racine = vivant(perso)
	if not hum or not racine or not perso then
		return
	end
	-- Cadence de cette arme, et le temps de la sortir
	local t = maintenant()
	local pret = etat.prets[nomArme] or 0
	if t < pret - TOLERANCE_RESEAU or t - etat.changeA < Armes.SORTIE - TOLERANCE_RESEAU then
		return
	end
	if etat.enRecharge then
		if t - etat.debutRecharge < arme.rechargement - TOLERANCE_RESEAU then
			return
		end
		-- chez lui le rechargement est fini : c'est sa demande de recharger qui est arrivée en retard
		etat.enRecharge = false
		etat.jetonRecharge += 1
		etat.munitions[nomArme] = arme.chargeur
	end
	if etat.munitions[nomArme] <= 0 then
		Remotes.Munitions:FireClient(joueur, nomArme, 0)
		return
	end
	-- Le tir doit partir de la tête du joueur (marge selon sa vitesse ; au début d'un dash, le serveur le voit encore derrière)
	local tete = perso:FindFirstChild("Head") :: BasePart?
	local reference = if tete then tete.Position else racine.Position
	if (origine - reference).Magnitude > 12 + retard(racine) then
		return
	end
	etat.dernierTir = t
	etat.prets[nomArme] = math.max(pret, t) + 0.97 / arme.cadence
	etat.munitions[nomArme] -= 1
	-- Une forcefield de réapparition disparaît dès qu'on tire.
	local bouclier = perso:FindFirstChildOfClass("ForceField")
	if bouclier then
		bouclier:Destroy()
	end
	majFiltreDecor()
	if arme.type == "Roquette" then
		tirerRoquette(joueur, arme, origine, donnees)
	else
		tirerBalles(joueur, arme, origine, donnees)
	end
end

local function surChangement(joueur: Combattant, nomArme: any)
	local etat = etats[joueur]
	if not etat or typeof(nomArme) ~= "string" or not Armes.liste[nomArme] then
		return
	end
	local imposee = joueur:GetAttribute("ArmeImposee") -- duel à arme imposée (posé par Duels.luau)
	if imposee and nomArme ~= imposee then
		return
	end
	local t = maintenant()
	etat.arme, etat.changeA = nomArme, t
	etat.enRecharge = false
	etat.jetonRecharge += 1
	-- l'arme dans la main : au plus dix fois par seconde (la construire coûte cher, un tricheur en demanderait des centaines)
	local attente = etat.visuelA + 0.1 - t
	if attente <= 0 then
		etat.visuelA = t
		equiperVisuel(joueur, nomArme)
	elseif attente <= 0.1 then
		etat.visuelA = t + attente + 0.1 -- (déjà prévu : les demandes suivantes attendent celle-ci)
		task.delay(attente, function()
			if etats[joueur] == etat then
				etat.visuelA = maintenant()
				equiperVisuel(joueur, etat.arme)
			end
		end)
	end
end

local function surRecharge(joueur: Combattant)
	local etat = etats[joueur]
	if not etat or etat.enRecharge then
		return
	end
	local nom = etat.arme
	local arme = Armes.liste[nom]
	if etat.munitions[nom] >= arme.chargeur then
		return
	end
	etat.enRecharge = true
	etat.debutRecharge = maintenant()
	etat.jetonRecharge += 1
	local jeton = etat.jetonRecharge
	task.delay(arme.rechargement * 0.95, function()
		if etats[joueur] == etat and etat.jetonRecharge == jeton then
			etat.enRecharge = false
			etat.munitions[nom] = arme.chargeur
			envoyer(Remotes.Munitions, joueur, nom, arme.chargeur)
		end
	end)
end

-- Remet les munitions à zéro et redonne l'arme choisie (à chaque apparition).
-- Un bot tire : le serveur lance lui-même les rayons, puis tout suit le chemin normal.
-- Renvoie faux si l'arme n'est pas prête (cadence, chargeur vide : il recharge tout seul).
function Combat.tirBot(bot: Combattant, origine: Vector3, direction: Vector3, alea: Random): boolean
	local etat = etats[bot]
	local perso = Combattants.personnage(bot)
	if not etat or not perso or not Combat.enCours(bot) or etat.enRecharge then
		return false
	end
	local arme = Armes.liste[etat.arme]
	local t = maintenant()
	if t - etat.dernierTir < 1.12 / arme.cadence then
		return false
	end
	if etat.munitions[etat.arme] <= 0 then
		surRecharge(bot)
		return false
	end
	etat.dernierTir = t
	etat.munitions[etat.arme] -= 1
	majFiltreDecor()
	if arme.type == "Roquette" then
		tirerRoquette(bot, arme, origine, direction)
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { perso, workspace:FindFirstChild("Effets") or perso }
	local impacts = {}
	local repere = CFrame.lookAt(Vector3.zero, direction)
	local ouverture = math.rad(if arme.plombs > 1 then 4.5 else 0.2)
	for _ = 1, arme.plombs do
		local a, r = alea:NextNumber(0, 2 * math.pi), ouverture * math.sqrt(alea:NextNumber())
		local d = (repere * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)).LookVector
		local touche = workspace:Raycast(origine, d * arme.portee, params)
		table.insert(impacts, { d = d, p = if touche then touche.Instance else nil, x = if touche then touche.Position else nil })
	end
	tirerBalles(bot, arme, origine, impacts)
	return true
end

function Combat.changerArme(c: Combattant, nom: string)
	surChangement(c, nom)
end

function Combat.arme(c: Combattant): string
	local etat = etats[c]
	return if etat then etat.arme else Armes.PAR_DEFAUT
end

function Combat.oublier(c: Combattant)
	etats[c] = nil
	agressions[c] = nil
	derniersDegats[c] = nil
	contributions[c] = nil
	visees[c] = nil
	passages[c] = nil
end

-- Est-il en l'air ? (pour les défis)
function Combat.enLAir(c: Combattant): boolean
	local _, racine = vivant(Combattants.personnage(c))
	return racine ~= nil and workspace:Raycast(racine.Position, Vector3.new(0, -5, 0), paramsDecor) == nil
end

local enchainements: { [Combattant]: Style.Chaine } = {}
local dernierMouvement: { [Combattant]: { [string]: number } } = {}

function Combat.preparerPersonnage(joueur: Combattant)
	local ancien = etats[joueur]
	local etat = nouvelEtat()
	if ancien then
		etat.arme = ancien.arme
	end
	local imposee = joueur:GetAttribute("ArmeImposee")
	if typeof(imposee) == "string" and Armes.liste[imposee] then
		etat.arme = imposee
	end
	etats[joueur] = etat
	passages[joueur] = nil -- (une nouvelle vie : son ancien chemin ne compte plus)
	enchainements[joueur] = nil
	agressions[joueur] = nil
	equiperVisuel(joueur, etat.arme)
end

-- Le joueur a changé le skin d'une arme : on refait l'arme qu'il tient si c'est elle.
function Combat.rafraichirVisuel(joueur: Combattant, nomArme: string)
	local etat = etats[joueur]
	if etat and etat.arme == nomArme then
		equiperVisuel(joueur, nomArme)
	end
end

-- Les armes détaillées viennent d'arriver : on refait celles que tout le monde tient.
function Combat.rafraichirTout()
	for joueur, etat in etats do
		equiperVisuel(joueur, etat.arme)
	end
end

-- L'enchaînement de chaque joueur (voir shared/Style.luau), et ce qu'on fait de chaque mouvement
-- (statistiques et défis : branché par Partie.luau)
Combat.surMouvement = nil :: ((Player, string, number) -> ())?

-- Aucun mouvement ne peut se refaire plus vite que ça : un message répété ne rapporte rien
local MOUVEMENT_DELAI: { [string]: number } = { dash = 0.13, grappin = 0.4, trampoline = 0.3, escalade = 0.28, glisse = 0.5 }

local function noterMouvement(joueur: Player, nom: string)
	local t = maintenant()
	local derniers = dernierMouvement[joueur]
	if not derniers then
		derniers = {}
		dernierMouvement[joueur] = derniers
	end
	if t - (derniers[nom] or -10) < (MOUVEMENT_DELAI[nom] or 0.25) then
		return
	end
	derniers[nom] = t
	local c = enchainements[joueur]
	if not c then
		c = Style.nouvelle()
		enchainements[joueur] = c
	end
	local avant = Style.nombre(c, t)
	local apres = Style.noter(c, nom, t)
	if Combat.surMouvement then
		Combat.surMouvement(joueur, nom, if apres > avant then apres else 0)
	end
end

function Combat.enchainement(joueur: Combattant): number
	local c = enchainements[joueur]
	return if c then Style.nombre(c, maintenant()) else 0
end

function Combat.demarrer()
	majFiltreDecor()
	RunService.Heartbeat:Connect(noterPassages)
	Remotes.Tirer.OnServerEvent:Connect(surTir)
	Remotes.ChangerArme.OnServerEvent:Connect(surChangement)
	Remotes.Recharger.OnServerEvent:Connect(surRecharge)

	-- Le grappin des autres joueurs est affiché par chaque client.
	local function autres(joueur: Player, remote: RemoteEvent, quoi: any)
		for _, autre in Combattants.autour(joueur) do
			if autre ~= joueur then
				envoyer(remote, autre, joueur, quoi)
			end
		end
	end
	Remotes.Grappin.OnServerEvent:Connect(function(joueur: Player, point: any)
		if point ~= nil and not vecteur(point) then
			return
		end
		if point ~= nil and vivant(Combattants.personnage(joueur)) then
			noterMouvement(joueur, "grappin")
		end
		autres(joueur, Remotes.GrappinAutre, point)
	end)

	-- Les sauts, dashs, glissades… des autres joueurs : chacun les entend chez lui.
	local MOUVEMENTS_AUTORISES = {
		double_saut = true,
		saut_mural = true,
		dash = true,
		glisse = true,
		mur = true,
		frappe = true,
		trampoline = true,
		escalade = true,
	}
	local jetons: { [Player]: number } = {}
	local derniereMaj: { [Player]: number } = {}
	Remotes.Mouvement.OnServerEvent:Connect(function(joueur: Player, nom: any)
		if typeof(nom) ~= "string" or not MOUVEMENTS_AUTORISES[nom] then
			return
		end
		-- au plus ~8 messages par seconde et par joueur
		local t = maintenant()
		local j = math.min(8, (jetons[joueur] or 8) + (t - (derniereMaj[joueur] or t)) * 8)
		derniereMaj[joueur] = t
		if j < 1 then
			jetons[joueur] = j
			return
		end
		jetons[joueur] = j - 1
		if not vivant(Combattants.personnage(joueur)) then
			return
		end
		noterMouvement(joueur, nom)
		autres(joueur, Remotes.MouvementAutre, nom)
	end)

	Players.PlayerRemoving:Connect(function(joueur)
		jetons[joueur] = nil
		derniereMaj[joueur] = nil
		enchainements[joueur] = nil
		dernierMouvement[joueur] = nil
		Combat.oublier(joueur)
	end)
end

return Combat
