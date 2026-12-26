--!strict
-- ⚔️ LES DUELS : 1V1 et 2V2, dans de petites arènes à part.
-- Plusieurs duels tournent en même temps, chacun dans sa propre copie d'une arène, loin de la grande.
-- Un duel = une suite de manches : tout le monde réapparaît, 3 secondes figé, puis on se bat jusqu'à
-- ce qu'une équipe n'ait plus personne. La première équipe au nombre de manches demandé gagne.
-- L'état d'un duel est écrit dans ReplicatedStorage.Duels.<nom> : l'écran des joueurs le lit là.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Bots = require(script.Parent.Bots)
local NavBots = require(script.Parent.NavBots)
local Chantier = require(script.Parent.ChantierDuel)
local Combat = require(script.Parent.Combat)
local Mesures = require(script.Parent.Mesures)
local Parrains = require(script.Parent.Parrains)
local Profil = require(script.Parent.Profil)
local Rencontres = require(script.Parent.Rencontres)

local D = Config.DUEL
local P = Config.PARTIE

local Duels = {}

type Combattant = Combattants.Combattant
type Membre = { c: Combattant, equipe: number, humain: boolean, manches: number, eclats: number }
type Duel = {
	id: string,
	place: number,
	mode: Modes.ModeDuel,
	carte: string,
	arme: string?, -- tout le monde joue avec celle-là (nil : toutes les armes)
	surprise: { string }?, -- arme surprise : une différente à chaque manche (celles qui restent à tirer)
	config: Configuration,
	arene: Chantier.Arene,
	reseau: NavBots.Reseau, -- où les bots peuvent aller, et comment passer de l'un à l'autre
	membres: { Membre },
	partis: { { [string]: any } }, -- ceux qui ont quitté avant la fin
	score: { number },
	manche: number,
	placement: { [Instance]: CFrame }, -- où chacun apparaît pour cette manche
	niveauBots: number,
	debut: Bots.Debut?, -- un nouveau joueur contre un bot : un duel plus court et plus facile
	marche: number?, -- … et sa marche dans l'escalier (Config.DUEL.DEBUTS)
	bouge: boolean?, -- … a-t-il fait plus de quelques pas ? (Mesures)
	pouce: number, -- contre des bots, après plusieurs défaites de suite : de combien de crans ils baissent (0 = normal)
	contreBots: { boolean }, -- pour chaque équipe : ses adversaires sont-ils tous des bots ?
	fige: boolean,
	manches: number, -- à gagner
	coupe: number?, -- le tour de la Coupe (1 : quart de finale)
	folie: Folies.Folie?, -- la Folie du jour
	folies: { string }, -- pour le Chaos : les règles qui restent à tirer
}

-- Donnés par Partie.luau
export type Partie = {
	apparaitre: (Player) -> (), -- fait (ré)apparaître un joueur
	entrer: (Player) -> (), -- il quitte la grande arène ou le menu
	sortir: (Player) -> (), -- il retourne au menu
	auMenu: (Player) -> boolean,
	recompenser: (Player, number, string) -> number,
}
local partie: Partie

local duels: { [string]: Duel } = {}
local places: { [number]: boolean } = {}
local compteur = 0
local dossierEtats: Folder
local dossierArenes: Folder

--------------------------------------------------------------------------------
-- Qui est où
--------------------------------------------------------------------------------

function Duels.de(c: Combattant): Duel?
	local id = c:GetAttribute("Duel")
	return if typeof(id) == "string" then duels[id] else nil
end

function Duels.actif(c: Combattant): boolean
	return Duels.de(c) ~= nil
end

-- Où le combattant doit apparaître (nil s'il n'est pas en duel)
function Duels.depart(c: Combattant): CFrame?
	local d = Duels.de(c)
	return if d then d.placement[c] else nil
end

-- Pendant le compte à rebours, on reste sur place
function Duels.fige(c: Combattant): boolean
	local d = Duels.de(c)
	return d ~= nil and d.fige
end

function Duels.soins(c: Combattant): { Model }
	local d = Duels.de(c)
	return if d then d.arene.soins else {}
end

function Duels.vide(c: Combattant): number
	local d = Duels.de(c)
	return if d then d.arene.vide else P.HAUTEUR_VIDE
end

function Duels.nombre(): number
	local n = 0
	for _ in duels do
		n += 1
	end
	return n
end

local function membre(d: Duel, c: Combattant): Membre?
	for _, m in d.membres do
		if m.c == c then
			return m
		end
	end
	return nil
end

local function enVie(c: Combattant): Humanoid?
	local perso = Combattants.personnage(c)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return if hum and hum.Health > 0 and (perso :: Model).Parent then hum else nil
end

local function vivants(d: Duel, equipe: number): number
	local n = 0
	for _, m in d.membres do
		if m.equipe == equipe and enVie(m.c) then
			n += 1
		end
	end
	return n
end

local function humains(d: Duel, equipe: number?): { Player }
	local liste: { Player } = {}
	for _, m in d.membres do
		if m.humain and m.c.Parent and (not equipe or m.equipe == equipe) then
			table.insert(liste, m.c :: Player)
		end
	end
	return liste
end

local function trophees(c: Combattant): number
	return (c:GetAttribute("Trophees") :: number?) or 0
end

--------------------------------------------------------------------------------
-- Une manche
--------------------------------------------------------------------------------

local function phase(d: Duel, etat: string, duree: number)
	d.config:SetAttribute("FinPhase", workspace:GetServerTimeNow() + duree)
	d.config:SetAttribute("Etat", etat)
end

local function ancrer(d: Duel, oui: boolean)
	d.fige = oui
	for _, m in d.membres do
		local perso = Combattants.personnage(m.c)
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then
			racine.Anchored = oui
			if not oui then
				-- tout de suite le bon propriétaire : sinon Roblox peut mettre un instant à rendre le personnage au joueur
				pcall(function()
					(racine :: any):SetNetworkOwner(if m.humain then m.c else nil)
				end)
				if not m.humain then
					Bots.partir(m.c)
				end
			end
		end
	end
end

-- Sa marche dans l'escalier des premiers duels (Config.DUEL.DEBUTS), ou nil s'il a déjà l'habitude.
-- (statistique « marche » ; pas encore écrite : un nouveau, ou quelqu'un d'avant l'escalier qui avait fini ses trois premiers duels)
local function marcheDe(joueur: Player): number?
	local p = Profil.donnees(joueur)
	if not p then
		return nil
	end
	local duels = p.stats.duels or 0
	local marche = p.stats.marche or (if duels < 3 then duels + 1 else math.huge)
	return if D.DEBUTS[marche] and duels < D.DEBUT_DUELS then marche else nil
end

-- Ce duel de débutant est fini : on monte ou on descend d'une marche
local function changerMarche(d: Duel, joueur: Player, victoire: boolean)
	if d.marche then
		Profil.fixer(joueur, "marche", math.max(1, d.marche + (if victoire then 1 else -1)))
	end
end

-- Combien de duels il vient de perdre d'affilée contre des bots
local function defaitesDeSuite(j: Player): number
	local p = Profil.donnees(j)
	local n = 0
	for _, joue in (if p then p.historique else {}) :: { any } do
		if joue.victoire or not joue.bots then
			break
		end
		n += 1
	end
	return n
end

-- L'armure d'un bot ne doit pas se fondre dans le décor : trop proche de la couleur de l'arène, elle prend celle du contour
local function couleurLisible(couleur: Color3, arene: string): Color3
	local a = ArenesDuel.liste[arene]
	if not a then
		return couleur
	end
	local h1, h2 = couleur:ToHSV(), a.accent:ToHSV()
	local ecart = math.abs(h1 - h2)
	return if math.min(ecart, 1 - ecart) < 0.17 then a.contour else couleur
end

-- Un coéquipier est parti : un bot prend sa place (seulement s'il reste quelqu'un dans l'équipe)
local function completer(d: Duel)
	for equipe = 1, 2 do
		local n = 0
		for _, m in d.membres do
			n += if m.equipe == equipe then 1 else 0
		end
		for _ = n + 1, d.mode.equipe do
			local pouce = if equipe == 2 then d.pouce else 0
			local niveau = math.clamp(d.niveauBots - pouce * D.COUP_DE_POUCE.niveau + (if d.coupe or d.debut then 0 else (math.random() - 0.5) * 0.25), 0.05, 1)
			local bot = Bots.ajouter({ id = d.id, equipe = equipe, niveau = niveau, debut = if equipe == 2 then d.debut else nil, pouce = pouce, reseau = d.reseau, trophees = math.floor(niveau * 1100) })
			bot:SetAttribute("ArmeImposee", d.arme)
			local couleur = bot:GetAttribute("Couleur")
			if typeof(couleur) == "Color3" then
				bot:SetAttribute("Couleur", couleurLisible(couleur, d.carte))
			end
			bot:SetAttribute("Menage", if d.mode.id == "2V2" and d.contreBots[1] and not d.coupe then true else nil)
			if d.coupe == #Modes.COUPE.TOURS and equipe == 2 then
				bot:SetAttribute("Titre", "champion") -- en finale : le tenant du titre
			end
			table.insert(d.membres, { c = bot, equipe = equipe, humain = false, manches = 0, eclats = 0 })
		end
	end
end

-- Arme surprise : la même pour tous, tirée au sort à chaque manche. Les quatre passent avant qu'une revienne.
local function tirerSurprise(d: Duel)
	local reste = d.surprise
	if not reste then
		return
	end
	if #reste == 0 then
		for _, nom in Armes.ORDRE do
			if nom ~= d.arme then -- jamais deux fois de suite la même
				table.insert(reste, nom)
			end
		end
	end
	d.arme = table.remove(reste, math.random(#reste)) :: string
	d.config:SetAttribute("Arme", d.arme)
	for _, m in d.membres do
		m.c:SetAttribute("ArmeImposee", d.arme)
	end
end

-- La Folie du jour : la règle de cette manche, écrite sur chaque combattant. Le Chaos en tire une autre à chaque fois.
local function poserFolie(d: Duel)
	local folie = d.folie
	if not folie then
		return
	end
	if folie.melange then
		if #d.folies == 0 then
			for id, f in Folies.liste do
				if not f.melange then
					table.insert(d.folies, id)
				end
			end
		end
		folie = Folies.liste[table.remove(d.folies, math.random(#d.folies)) :: string]
	end
	d.arme = folie.arme
	d.config:SetAttribute("Arme", folie.arme)
	d.config:SetAttribute("Folie", folie.id)
	for _, m in d.membres do
		m.c:SetAttribute("ArmeImposee", folie.arme)
		m.c:SetAttribute("Folie", folie.id)
	end
end

-- Ce qui a été choisi dans le menu, pour la revanche et l'historique
local function armeChoisie(d: Duel): string?
	return if d.folie then nil elseif d.surprise then "Surprise" else d.arme
end

local function placer(d: Duel)
	-- on change de côté à chaque manche
	for equipe = 1, 2 do
		local cote = (equipe + d.manche) % 2 + 1
		local i = 0
		for _, m in d.membres do
			if m.equipe == equipe then
				i += 1
				local departs = d.arene.departs[cote]
				d.placement[m.c] = departs[(i - 1) % #departs + 1]
			end
		end
	end
end

local function fairePlace(d: Duel)
	for _, s in d.arene.soins do
		s:SetAttribute("Disponible", true)
	end
	for _, m in d.membres do
		if m.humain then
			task.spawn(partie.apparaitre, m.c :: Player)
		else
			task.spawn(function()
				Bots.apparaitre(m.c, d.placement[m.c])
				-- lui aussi attend la fin du compte à rebours
				local perso = Combattants.personnage(m.c)
				local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
				if racine and d.fige then
					racine.Anchored = true
				end
			end)
		end
	end
end

local function abandon(d: Duel): number?
	-- une équipe qui avait des joueurs et n'en a plus a perdu
	for equipe = 1, 2 do
		if d.contreBots[3 - equipe] == false and #humains(d, equipe) == 0 then
			return 3 - equipe
		end
	end
	return nil
end

-- Attend `duree` secondes, sauf si une équipe abandonne
local function attendre(d: Duel, duree: number)
	local fin = os.clock() + duree
	while os.clock() < fin and not abandon(d) do
		task.wait(0.1)
	end
end

-- Joue une manche ; renvoie l'équipe qui la gagne (nil : égalité, on la rejoue)
-- La place d'un joueur au sol, sans la hauteur
local function ouEst(j: Player): Vector3?
	local racine = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if racine then racine.Position * Vector3.new(1, 0, 1) else nil
end

local function mesurerPremier(d: Duel, joueur: Player)
	if d.debut then
		local v = Combat.visee(joueur)
		Mesures.premierDuel(joueur, d.bouge == true, v.tirs > 0, v.touches > 0)
	end
end

local function jouerManche(d: Duel, compte: number): number?
	completer(d)
	if d.debut then
		-- il perd ? le bot tape encore moins fort
		for _, m in d.membres do
			if not m.humain and m.equipe == 2 then
				m.c:SetAttribute("Force", d.debut.degats * D.DEBUT_RETARD ^ math.max(0, d.score[2] - d.score[1]))
			end
		end
	end
	tirerSurprise(d)
	poserFolie(d)
	placer(d)
	d.fige = true
	fairePlace(d)
	d.config:SetAttribute("MortSubite", false)
	d.config:SetAttribute("Parfaite", false)
	d.config:SetAttribute("Manche", d.manche)
	phase(d, "Depart", compte)
	attendre(d, compte)
	if abandon(d) then
		ancrer(d, false)
		return nil -- l'adversaire est parti avant le signal : la manche n'a pas lieu
	end
	-- un joueur dont le personnage charge encore : on lui laisse un peu de temps
	local limite = os.clock() + 5
	while os.clock() < limite and not abandon(d) do
		local tous = true
		for _, m in d.membres do
			tous = tous and enVie(m.c) ~= nil
		end
		if tous then
			break
		end
		task.wait(0.1)
	end
	ancrer(d, false)
	Combat.duelsActifs[d.id] = true
	phase(d, "EnCours", d.mode.duree)
	for _, j in humains(d) do
		Mesures.manche(j)
	end
	local fin = os.clock() + d.mode.duree
	local debut = os.clock()
	local seul = if d.debut then humains(d)[1] else nil
	local depart = if seul then ouEst(seul) else nil
	local avant = debut
	local gagnant: number? = nil
	while true do
		task.wait(0.05)
		local t = os.clock()
		local pas = t - avant
		avant = t
		gagnant = abandon(d)
		if gagnant then
			break
		end
		if seul and depart and not d.bouge then
			local ou = ouEst(seul)
			d.bouge = ou ~= nil and (ou - depart).Magnitude > 6
		end
		if t > fin then
			-- ☠️ mort subite : la vie de tout le monde fond, de plus en plus vite
			if not d.config:GetAttribute("MortSubite") then
				d.config:SetAttribute("MortSubite", true)
			end
			local perte = D.MORT_SUBITE[1] + (D.MORT_SUBITE[2] - D.MORT_SUBITE[1]) * math.clamp((t - fin) / 10, 0, 1)
			for _, m in d.membres do
				local hum = enVie(m.c)
				if hum then
					hum.Health = math.max(0, hum.Health - perte * pas)
				end
			end
		end
		local a, b = vivants(d, 1), vivants(d, 2)
		if a == 0 or b == 0 then
			gagnant = if a > 0 then 1 elseif b > 0 then 2 else nil
			-- manche parfaite : toute l'équipe est debout, et l'adversaire n'a touché personne
			local parfaite = gagnant ~= nil and t <= fin
			for _, m in d.membres do
				if m.equipe == gagnant and (not enVie(m.c) or Combat.derniereAttaque(m.c) >= debut) then
					parfaite = false
				end
			end
			d.config:SetAttribute("Parfaite", parfaite)
			break
		end
	end
	Combat.duelsActifs[d.id] = nil
	return gagnant
end

--------------------------------------------------------------------------------
-- Tout le duel
--------------------------------------------------------------------------------

local function recompenser(d: Duel, m: Membre, eclats: number, texte: string)
	if m.humain and m.c.Parent then
		local part = if d.contreBots[m.equipe] then Economie.GAINS.DUEL_BOTS else 1
		m.eclats += partie.recompenser(m.c :: Player, eclats * part, texte)
	end
end

-- Partie.luau vient de payer une élimination : on l'ajoute au total du duel
function Duels.noterGain(joueur: Player, eclats: number)
	local d = Duels.de(joueur)
	local m = d and membre(d, joueur)
	if m then
		m.eclats += eclats
	end
end

--------------------------------------------------------------------------------
-- La revanche : les mêmes équipes, si tous les joueurs du duel disent oui
--------------------------------------------------------------------------------

type Revanche = { mode: string, arme: string?, equipes: { { Player } }, joueurs: { Player }, oui: { [Player]: boolean }, limite: number }
local revanches: { [Player]: Revanche } = {}

local function proposerRevanche(d: Duel): boolean
	local equipes: { { Player } } = { {}, {} }
	local joueurs: { Player } = {}
	for _, m in d.membres do
		if m.humain and m.c.Parent then
			table.insert(equipes[m.equipe], m.c :: Player)
			table.insert(joueurs, m.c :: Player)
		end
	end
	if #equipes[1] == 0 or #equipes[2] == 0 then
		return false -- (contre des bots, REJOUER suffit)
	end
	local r: Revanche = { mode = d.mode.id, arme = armeChoisie(d), equipes = equipes, joueurs = joueurs, oui = {}, limite = os.clock() + D.REVANCHE }
	for _, j in joueurs do
		revanches[j] = r
	end
	return true
end

-- `raison` : ce qu'on dit aux autres (rien : on ne les prévient pas)
local function annulerRevanche(joueur: Player, raison: string?)
	local r = revanches[joueur]
	if not r then
		return
	end
	for _, j in r.joueurs do
		if revanches[j] == r then
			revanches[j] = nil
			if raison and j ~= joueur and j.Parent then
				Remotes.Duel:FireClient(j, "revanche", nil, raison)
			end
		end
	end
end

local function vouloirRevanche(joueur: Player)
	local r = revanches[joueur]
	if not r then
		Remotes.Duel:FireClient(joueur, "revanche", nil, "La revanche n'est plus possible.")
	elseif not r.oui[joueur] then
		r.oui[joueur] = true
		for _, j in r.joueurs do
			if j ~= joueur then
				Remotes.Duel:FireClient(j, "revanche", joueur)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Les phrases de l'écran de fin (« Bien joué ! ») : le client n'envoie qu'un numéro
--------------------------------------------------------------------------------

type Salon = { lignes: { [Player]: number }, bots: { number }, fin: number } -- qui est sur quelle ligne du tableau
local salons: { [Player]: Salon } = {}
local dernierePhrase: { [Player]: number } = {}

local function dire(joueur: Player, numero: any)
	local salon = salons[joueur]
	local t = os.clock()
	if not salon or t > salon.fin or typeof(numero) ~= "number" or not Modes.PHRASES[numero] or t - (dernierePhrase[joueur] or -10) < 1.5 then
		return
	end
	dernierePhrase[joueur] = t
	for j in salon.lignes do
		if salons[j] == salon then -- (encore devant l'écran de fin)
			Remotes.Duel:FireClient(j, "phrase", salon.lignes[joueur], numero)
		end
	end
	for _, ligne in table.clone(salon.bots) do -- les bots répondent, une seule fois
		task.delay(1 + math.random() * 1.5, function()
			if salons[joueur] == salon then
				Remotes.Duel:FireClient(joueur, "phrase", ligne, math.random(#Modes.PHRASES))
			end
		end)
	end
	table.clear(salon.bots)
end

--------------------------------------------------------------------------------
-- La Coupe : trois duels à la suite contre des bots (voir Modes.COUPE)
--------------------------------------------------------------------------------

type Coupe = { mode: string, tour: number, arenes: { string } } -- le prochain tour à jouer, et les arènes pas encore vues
local coupes: { [Player]: Coupe } = {}

-- L'accueil affiche « continuer » grâce à cet attribut
local function noterCoupe(joueur: Player, coupe: Coupe?)
	coupes[joueur] = coupe :: any
	joueur:SetAttribute("CoupeMode", if coupe then coupe.mode else nil)
	joueur:SetAttribute("Coupe", if coupe then coupe.tour else nil)
end

-- Un tour vient de finir : au suivant, ou la récompense
local function suiteCoupe(joueur: Player, tour: number, victoire: boolean): { [string]: any }
	local coupe = coupes[joueur]
	if victoire then
		Profil.compter(joueur, "tours_coupe")
	end
	if victoire and tour < #Modes.COUPE.TOURS and coupe then
		coupe.tour = tour + 1
		noterCoupe(joueur, coupe)
		return { tour = tour, suivant = tour + 1 }
	end
	noterCoupe(joueur, nil)
	if victoire and tour == #Modes.COUPE.TOURS then
		local eclats, coffre = Profil.gagnerCoupe(joueur)
		return { tour = tour, gagnee = true, eclats = eclats, coffre = coffre }
	end
	return { tour = tour }
end

-- Ce qu'un participant a fait, pour l'écran de fin
local function ligneDe(m: Membre, gain: number): { [string]: any }
	local c = m.c
	return {
		ref = c, nom = Combattants.nom(c), equipe = m.equipe, bot = not m.humain,
		elims = Combattants.score(c, "Élims"), morts = Combattants.score(c, "Morts"),
		degats = math.floor(((c:GetAttribute("Degats") :: number?) or 0) + 0.5), trophees = trophees(c) + gain,
	}
end

local function noterDuel(d: Duel, m: Membre, victoire: boolean, variation: number)
	Profil.noterDuel(m.c :: Player, {
		mode = d.mode.id, carte = d.carte, arme = armeChoisie(d), victoire = victoire,
		pour = d.score[m.equipe], contre = d.score[3 - m.equipe], trophees = variation,
		date = os.time(), bots = d.contreBots[m.equipe],
	})
end

local function resultat(d: Duel, gagnant: number, parAbandon: boolean)
	local lignes = {}
	local somme, nombre = { 0, 0 }, { 0, 0 }
	for _, m in d.membres do
		somme[m.equipe] += trophees(m.c)
		nombre[m.equipe] += 1
	end
	local variations: { [Membre]: number } = {}
	for _, m in d.membres do
		if m.humain and m.c.Parent then
			local autre = 3 - m.equipe
			local ecart = somme[autre] / math.max(1, nombre[autre]) - trophees(m.c)
			variations[m] = if d.mode.amical then 0 else Rangs.variation(trophees(m.c), m.equipe == gagnant, ecart, d.contreBots[m.equipe])
		end
	end
	for _, m in d.membres do
		table.insert(lignes, ligneDe(m, variations[m] or 0))
	end
	for _, l in d.partis do
		table.insert(lignes, l)
	end
	local revanche = proposerRevanche(d)
	local salon: Salon = { lignes = {}, bots = {}, fin = os.clock() + 90 }
	for i, m in d.membres do -- (les lignes sont dans l'ordre des membres)
		if m.humain and m.c.Parent then
			salon.lignes[m.c :: Player] = i
			salons[m.c :: Player] = salon
		elseif not m.humain then
			table.insert(salon.bots, i)
		end
	end
	for _, m in d.membres do
		local joueur = m.c
		if not (m.humain and joueur:IsA("Player") and joueur.Parent) then
			continue
		end
		local victoire = m.equipe == gagnant
		local passAvant = Profil.pointsPass(joueur)
		recompenser(d, m, if victoire then Economie.GAINS.DUEL_VICTOIRE else Economie.GAINS.DUEL_DEFAITE, if victoire then "Duel gagné !" else "Duel terminé")
		changerMarche(d, joueur, victoire)
		-- (la Coupe a ses propres cadeaux : celui-là attend le prochain duel)
		local cadeauDebut = nil
		if d.coupe then
			Profil.fixer(joueur, "debuts", Profil.debuts(joueur))
		else
			cadeauDebut = Profil.offrirDebut(joueur)
		end
		Profil.compter(joueur, "duels")
		Profil.duelPass(joueur, victoire)
		mesurerPremier(d, joueur)
		Parrains.premierDuel(joueur)
		Mesures.duelFini(joueur, d.mode.id, victoire)
		local stats = (Profil.donnees(joueur) or { stats = {} } :: any).stats
		local serieAvant: number = stats.serie_duels or 0
		if victoire then
			Profil.compter(joueur, "duels_gagnes")
			Profil.compter(joueur, "gagnes_" .. d.mode.id)
			if not d.mode.amical then
				Profil.fixer(joueur, "serie_duels", serieAvant + 1)
				Profil.record(joueur, "meilleure_serie_duels", serieAvant + 1)
			end
		elseif not d.mode.amical then
			Profil.fixer(joueur, "serie_duels", 0)
		end
		local avant = trophees(joueur)
		local apres = avant + variations[m]
		Profil.fixer(joueur, "trophees", apres)
		Profil.record(joueur, "record_trophees", apres)
		noterDuel(d, m, victoire, variations[m])
		-- sa visée pendant ce duel, et sa moyenne d'avant (dès qu'il a tiré assez pour qu'elle veuille dire quelque chose)
		local visee = Combat.visee(joueur)
		local tirsAvant, touchesAvant = stats.duel_tirs or 0, stats.duel_touches or 0
		if visee.tirs > 0 then
			Profil.compter(joueur, "duel_tirs", visee.tirs)
			Profil.compter(joueur, "duel_touches", visee.touches)
		end
		-- il a battu le créateur du jeu : un titre, et tout le serveur l'apprend (la première fois). Si le créateur est parti, ça ne compte pas.
		if victoire and not parAbandon then
			for _, autre in d.membres do
				if autre.equipe ~= m.equipe and autre.humain and autre.c:GetAttribute("Createur") == true then
					if (stats.bat_createur or 0) == 0 then
						Remotes.Live:FireAllClients("battu", joueur.DisplayName, (autre.c :: Player).DisplayName)
					end
					Profil.compter(joueur, "bat_createur")
				end
			end
		end
		local folie = if d.folie then { id = d.folie.id, eclats = if victoire then Profil.gagnerFolie(joueur) else 0 } else nil
		local coupe = if d.coupe then suiteCoupe(joueur, d.coupe, victoire) else nil
		local tour = if victoire then Profil.gagnerArene(joueur, d.carte) else nil
		local nouveauxRangs = Profil.recompenserRangs(joueur)
		Profil.envoyer(joueur)
		Remotes.Duel:FireClient(joueur, "resultat", {
			victoire = victoire,
			abandon = parAbandon,
			mode = d.mode.id,
			carte = d.carte,
			pour = d.score[m.equipe],
			contre = d.score[3 - m.equipe],
			equipe = m.equipe,
			eclats = m.eclats,
			avant = avant,
			apres = apres,
			visee = { tirs = visee.tirs, touches = visee.touches, tetes = visee.tetes, moyenne = if tirsAvant >= 40 then touchesAvant / tirsAvant else nil },
			serie = if victoire and not d.mode.amical then serieAvant + 1 else serieAvant, -- (perdu : la série qui vient de s'arrêter)
			serieRecord = stats.meilleure_serie_duels or 0,
			lignes = lignes,
			revanche = revanche,
			rangs = nouveauxRangs,
			coupe = coupe,
			folie = folie,
			tour = tour, -- première victoire dans cette arène
			plusFacile = not victoire and (d.marche or 1) > 1, -- perdu dans l'escalier : le prochain bot descend d'une marche
			pass = { avant = passAvant, apres = Profil.pointsPass(joueur) }, -- le pass de saison
			bouge = d.bouge, -- (premiers duels) il a couru : il est bien là
			debut = cadeauDebut, -- ses trois premiers duels : le cadeau qu'il vient de recevoir (Economie.DEBUTS)
		})
	end
end

local function demonter(d: Duel)
	Combat.duelsActifs[d.id] = nil
	for _, m in table.clone(d.membres) do
		if m.humain then
			if m.c.Parent then
				m.c:SetAttribute("Duel", nil)
				m.c:SetAttribute("Folie", nil)
				m.c:SetAttribute("ArmeImposee", nil)
				m.c:SetAttribute("Equipe", nil)
				partie.sortir(m.c :: Player)
			end
		else
			Bots.retirer(m.c)
		end
	end
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Regarde") == d.id then
			j:SetAttribute("Regarde", nil)
		end
	end
	d.reseau.annule = true
	duels[d.id] = nil
	places[d.place] = nil
	d.arene.dossier:Destroy()
	d.config:Destroy()
end

local function jouer(d: Duel)
	local but = d.manches
	local gagnant: number? = nil
	local parAbandon = false
	local compte = if d.debut then d.debut.presentation else D.PRESENTATION
	while true do
		-- (l'adversaire est parti entre deux manches : on ne prépare pas la suivante pour rien)
		local equipe = if abandon(d) then nil else jouerManche(d, compte)
		compte = D.COMPTE_A_REBOURS
		if #humains(d) == 0 then
			return -- plus personne : inutile de continuer
		end
		if abandon(d) then
			gagnant, parAbandon = abandon(d), true
			break
		end
		if equipe then
			d.score[equipe] += 1
			d.config:SetAttribute("Score" .. equipe, d.score[equipe])
			for _, m in d.membres do
				if m.equipe == equipe and m.humain and m.c.Parent then
					m.manches += 1
					Profil.compter(m.c :: Player, "manches")
					recompenser(d, m, Economie.GAINS.DUEL_MANCHE, "Manche gagnée")
					if d.config:GetAttribute("Parfaite") then
						Profil.compter(m.c :: Player, "manches_parfaites")
						recompenser(d, m, Economie.GAINS.DUEL_PARFAITE, "Manche parfaite")
					end
				end
			end
		end
		d.config:SetAttribute("Gagnant", equipe or 0)
		if equipe and d.score[equipe] >= but then
			gagnant = equipe
			break
		end
		phase(d, "FinManche", D.ENTRE_MANCHES)
		attendre(d, D.ENTRE_MANCHES)
		d.manche += 1
	end
	d.config:SetAttribute("Gagnant", gagnant)
	phase(d, "Fin", D.FIN)
	resultat(d, gagnant :: number, parAbandon)
	-- (tant qu'il reste quelqu'un : ceux qui ont fini de regarder sont déjà partis, voir « quitterFin »)
	local fin = os.clock() + D.FIN
	while os.clock() < fin and #humains(d) > 0 do
		task.wait(0.1)
	end
end

-- Les dernières arènes de chacun, la plus récente devant : « au hasard » ne les redonne pas tout de suite
local MEMOIRE_ARENES = 5
local dernieres: { [Player]: { string } } = {}

local function noterArene(joueur: Player, carte: string)
	local l: { string } = { carte }
	for _, avant in dernieres[joueur] or {} :: { string } do
		if avant ~= carte and #l < MEMOIRE_ARENES then
			table.insert(l, avant)
		end
	end
	dernieres[joueur] = l
end

local function sansLesDernieres(cartes: { string }, equipes: { { Player } }): { string }
	local vues: { [string]: boolean } = {}
	for _, equipe in equipes do
		for _, j in equipe do
			for _, carte in dernieres[j] or {} :: { string } do
				vues[carte] = true
			end
		end
	end
	local reste: { string } = {}
	for _, carte in cartes do
		if not vues[carte] then
			table.insert(reste, carte)
		end
	end
	return if #reste > 0 then reste else cartes
end

local function choisirCarte(voeux: { string }, equipes: { { Player } }): string
	-- au hasard parmi ce que les joueurs ont demandé ; sinon parmi toutes
	local possibles: { string } = {}
	for _, v in voeux do
		if ArenesDuel.liste[v] then
			table.insert(possibles, v)
		end
	end
	local parmi = if #possibles == 0
		then sansLesDernieres(ArenesDuel.ORDRE, equipes)
		elseif voeux == D.ARENES_PREMIER then sansLesDernieres(possibles, equipes)
		else possibles -- (ce que les joueurs ont choisi eux-mêmes passe avant tout)
	return parmi[math.random(#parmi)]
end

-- Lance un duel entre deux équipes de joueurs (complétées par des bots). `choix` : l'arme imposée à tous, ou "Surprise".
function Duels.lancer(modeId: string, equipes: { { Player } }, voeux: { string }, choix: string?, coupe: number?): boolean
	local folie = if modeId == "Folie" then Folies.duJour(os.time()) else nil
	local surprise = choix == "Surprise" and not folie
	local arme = if folie then folie.arme elseif surprise then nil else choix
	local mode = Modes.duel[modeId]
	local place = 1
	while places[place] do
		place += 1
	end
	if place > D.MAX then
		return false
	end
	places[place] = true
	for _, equipe in equipes do
		for _, j in equipe do
			annulerRevanche(j, `{j.DisplayName} a commencé un autre duel.`)
			salons[j] = nil
			if not coupe then
				noterCoupe(j, nil) -- un autre duel : la Coupe en cours est abandonnée
			end
		end
	end
	-- un nouveau joueur, contre un bot (en 2V2, il a un coéquipier : comme d'habitude)
	local marche = if modeId == "1V1" and not coupe and #(equipes[2] or {}) == 0 and #equipes[1] == 1 then marcheDe(equipes[1][1]) else nil
	local debut: Bots.Debut? = if marche then D.DEBUTS[marche] else nil
	local manches = if coupe then Modes.COUPE.MANCHES elseif debut then debut.manches else mode.manches
	compteur += 1
	local id = `Duel_{compteur}`
	local carte = choisirCarte(voeux, equipes)
	for _, equipe in equipes do
		for _, j in equipe do
			noterArene(j, carte)
		end
	end
	local infos = ArenesDuel.liste[carte]
	local config = Instance.new("Configuration")
	config.Name = id
	config:SetAttribute("Mode", modeId)
	config:SetAttribute("Carte", carte)
	config:SetAttribute("NomCarte", infos.nom)
	config:SetAttribute("Manches", manches)
	config:SetAttribute("Coupe", coupe)
	config:SetAttribute("Debut", marche) -- (l'écran aide un débutant : Boussole, Conseils)
	config:SetAttribute("Aide", if debut then debut.aide else nil)
	config:SetAttribute("Arme", arme)
	config:SetAttribute("Surprise", surprise)
	config:SetAttribute("FolieJour", if folie then folie.id else nil)
	config:SetAttribute("ContreJoueurs", #(equipes[1] or {}) > 0 and #(equipes[2] or {}) > 0)
	config:SetAttribute("Manche", 0)
	config:SetAttribute("Score1", 0)
	config:SetAttribute("Score2", 0)
	config:SetAttribute("Gagnant", 0)
	config:SetAttribute("Etat", "Construction")
	Chantier.ecrireLumiere(carte, config)
	config.Parent = dossierEtats

	local arene = Chantier.construire(carte, place, dossierArenes, id)
	config:SetAttribute("Centre", arene.centre)
	local niveau, nb = 0, 0
	for _, equipe in equipes do
		for _, j in equipe do
			niveau += trophees(j)
			nb += 1
		end
	end
	-- jamais contre de vrais joueurs, ni en Coupe (ses tours ont leur propre difficulté)
	local pouce = 0
	if coupe == nil and #(equipes[2] or {}) == 0 then
		pouce = math.huge
		for _, j in (equipes[1] or {}) :: { Player } do
			pouce = math.min(pouce, defaitesDeSuite(j) - 1) -- (à deux : selon celui qui en a le moins besoin)
		end
		pouce = math.clamp(pouce, 0, D.COUP_DE_POUCE.maximum - 1)
	end
	local reseau = Bots.releverArene(arene.centre, arene.demi, arene.haut, arene.vide)
	local d: Duel = {
		id = id, place = place, mode = mode, carte = carte, arme = arme, surprise = if surprise then table.clone(Armes.ORDRE) else nil, config = config, arene = arene,
		reseau = reseau,
		membres = {}, partis = {}, score = { 0, 0 }, manche = 1, placement = {},
		-- les bots s'adaptent au classement des joueurs
		niveauBots = math.clamp(0.12 + niveau / math.max(1, nb) / 1300 + (if coupe then Modes.COUPE.TOURS[coupe].niveau else 0), 0.1, 1),
		debut = debut, marche = marche, pouce = pouce,
		contreBots = { #(equipes[2] or {}) == 0, #(equipes[1] or {}) == 0 },
		fige = true, manches = manches, coupe = coupe, folie = folie, folies = {},
	}
	duels[id] = d
	for e, equipe in equipes do
		for _, j in equipe do
			table.insert(d.membres, { c = j :: Combattant, equipe = e, humain = true, manches = 0, eclats = 0 })
			for _, nom in { "Élims", "Morts" } do
				local v = Combattants.valeur(j, nom)
				if v then
					v.Value = 0
				end
			end
			for _, nom in { "Assists", "Tetes", "Degats", "Points" } do
				j:SetAttribute(nom, 0)
			end
			Combat.remettreVisee(j)
			j:SetAttribute("Equipe", e)
			j:SetAttribute("ArmeImposee", arme)
			j:SetAttribute("Regarde", nil)
			j:SetAttribute("Duel", id)
			partie.entrer(j)
		end
	end
	task.spawn(function()
		local ok, err = pcall(jouer :: any, d)
		if not ok then
			warn(`[Hookshot] Duel arrêté : {err}`)
		end
		demonter(d)
	end)
	return true
end

--------------------------------------------------------------------------------
-- La file d'attente et les défis entre amis
--------------------------------------------------------------------------------

type Demande = Rencontres.Demande
local file: { [Player]: Demande } = {}
type Invitation = { mode: string, date: number, carte: string?, arme: string? }
local invitations: { [Player]: { [Player]: Invitation } } = {} -- invité → qui l'invite
local INVITATION_DUREE = 20
-- Les défis lancés à quelqu'un d'occupé (en duel, ou qui a déjà une invitation sous les yeux) : ils passent un par un, dans l'ordre
type Defi = { de: Player, mode: string, carte: string?, arme: string? }
local defis: { [Player]: { Defi } } = {}
local affichee: { [Player]: { de: Player, fin: number } } = {} -- l'invitation qu'il a sous les yeux
local libreDepuis: { [Player]: number } = {}
local PAUSE_DEFI = 2 -- il sort d'un duel : on le laisse souffler avant de lui montrer le suivant

local function annuler(joueur: Player)
	if file[joueur] then
		file[joueur] = nil
		Remotes.Duel:FireClient(joueur, "file", nil)
	end
end

local function libre(joueur: Player): boolean
	return joueur.Parent ~= nil and not Duels.actif(joueur) and not Rencontres.enRoute(joueur)
end

local function former(modeId: string, joueurs: { Player }, adversaires: boolean)
	local mode = Modes.duel[modeId]
	local equipes: { { Player } } = { {}, {} }
	local voeux: { string } = {}
	-- `adversaires` : on se bat les uns contre les autres ; sinon tout le monde est du même côté
	table.sort(joueurs, function(a, b)
		return trophees(a) > trophees(b)
	end)
	-- l'arme imposée : seulement si tous les joueurs du groupe ont demandé la même
	local arme: string? = nil
	for i, j in joueurs do
		local demande = file[j]
		local voulue = if demande then demande.arme else nil
		if i == 1 then
			arme = voulue
		elseif voulue ~= arme then
			arme = nil
			break
		end
	end
	for i, j in joueurs do
		-- 1er et 4e contre 2e et 3e : des équipes équilibrées
		local e = if not adversaires then 1 elseif mode.equipe == 1 then i else (if i == 1 or i == 4 then 1 else 2)
		table.insert(equipes[e], j)
		local demande = file[j]
		local v = if demande then demande.carte else nil
		if v then
			table.insert(voeux, v)
		end
		file[j] = nil
	end
	if not Duels.lancer(modeId, equipes, voeux, arme) then
		for _, j in joueurs do
			Remotes.Duel:FireClient(j, "file", nil, "Toutes les arènes de duel sont prises. Réessaie dans un instant.")
		end
	end
end

local function apparier()
	local t = os.clock()
	for _, modeId in Modes.FILES do
		local taille = Modes.duel[modeId].equipe * 2
		local attente: { Player } = {}
		for joueur, demande in file do
			if demande.mode == modeId then
				if libre(joueur) then
					table.insert(attente, joueur)
				else
					file[joueur] = nil
				end
			end
		end
		table.sort(attente, function(a, b)
			return file[a].depuis < file[b].depuis
		end)
		while #attente >= taille do
			local groupe: { Player } = {}
			for _ = 1, taille do
				table.insert(groupe, table.remove(attente, 1) :: Player)
			end
			former(modeId, groupe, true)
		end
		local premier = attente[1]
		if premier then
			local patience = if Rencontres.actif() then D.ATTENTE_MONDE elseif #Players:GetPlayers() == 1 then D.ATTENTE_SEUL else D.ATTENTE_BOTS
			if t - file[premier].depuis > patience and Rencontres.pretPourBots(modeId) then
				-- 2V2 : deux joueurs font équipe contre des bots ; à trois, un bot complète
				former(modeId, attente, #attente > 2)
			end
		end
	end
end

-- Tout le monde a dit oui et l'ancienne arène est rangée : c'est reparti
local function lancerRevanches()
	local vues: { [Revanche]: boolean } = {}
	for joueur, r in table.clone(revanches) do
		if vues[r] then
			continue
		end
		vues[r] = true
		local tous, libres = true, true
		for _, j in r.joueurs do
			tous = tous and r.oui[j] == true
			libres = libres and libre(j)
		end
		if tous and libres then
			for _, j in r.joueurs do
				revanches[j] = nil
				annuler(j)
			end
			if not Duels.lancer(r.mode, r.equipes, {}, r.arme) then
				for _, j in r.joueurs do
					Remotes.Duel:FireClient(j, "revanche", nil, "Toutes les arènes de duel sont prises.")
				end
			end
		elseif os.clock() > r.limite then
			for _, j in r.joueurs do
				Remotes.Duel:FireClient(j, "revanche", nil, "Pas de réponse pour la revanche.")
			end
			annulerRevanche(joueur)
		end
	end
end

local function uneArme(v: any): string?
	return if typeof(v) == "string" and (Armes.liste[v] or v == "Surprise") then v else nil
end

local function chercher(joueur: Player, modeId: any, carte: any?, arme: any?)
	if typeof(modeId) ~= "string" or not Modes.duel[modeId] or not libre(joueur) then
		return
	end
	annulerRevanche(joueur, `{joueur.DisplayName} cherche un autre adversaire.`)
	local voeu = if typeof(carte) == "string" and ArenesDuel.liste[carte] then carte else nil
	-- Un nouveau joueur : tout de suite, contre un bot facile. Attendre, ou tomber sur un inconnu très fort, le ferait fuir.
	if modeId == "1V1" and marcheDe(joueur) then
		annuler(joueur)
		local premier = (Profil.donnees(joueur) :: any).stats.duels or 0
		if Duels.lancer("1V1", { { joueur }, {} }, if voeu then { voeu } elseif premier == 0 then D.ARENES_PREMIER else {}, uneArme(arme)) then
			return
		end
	end
	local deja = file[joueur]
	file[joueur] = { mode = modeId, depuis = if deja and deja.mode == modeId then deja.depuis else os.clock(), carte = voeu, arme = uneArme(arme) }
	Remotes.Duel:FireClient(joueur, "file", modeId)
end

-- Commencer la Coupe, ou jouer le tour suivant. Pas d'attente : l'adversaire est toujours un bot.
local function jouerCoupe(joueur: Player, modeId: any)
	if not libre(joueur) or typeof(modeId) ~= "string" or not Modes.duel[modeId] then
		return
	end
	annuler(joueur)
	local enCours = coupes[joueur]
	local c: Coupe = if enCours and enCours.mode == modeId then enCours else { mode = modeId, tour = 1, arenes = table.clone(ArenesDuel.ORDRE) }
	local arene = table.remove(c.arenes, math.random(#c.arenes)) :: string
	if Duels.lancer(modeId, { { joueur }, {} }, { arene }, nil, c.tour) then
		noterCoupe(joueur, c)
	else
		table.insert(c.arenes, arene)
		Remotes.Duel:FireClient(joueur, "message", "Toutes les arènes de duel sont prises. Réessaie dans un instant.")
	end
end

local function unJoueur(v: any): Player?
	return if typeof(v) == "Instance" and (v :: Instance):IsA("Player") then v :: Player else nil
end

-- L'invitation s'affiche chez lui
local function inviter(cible: Player, defi: Defi)
	local joueur = defi.de
	local recues: { [Player]: Invitation } = invitations[cible] or {}
	invitations[cible] = recues
	local avant = recues[joueur]
	if avant and os.clock() - avant.date < 5 then
		return -- pas plus d'un défi toutes les 5 secondes à la même personne
	end
	recues[joueur] = { mode = defi.mode, date = os.clock(), carte = defi.carte, arme = defi.arme }
	affichee[cible] = { de = joueur, fin = os.clock() + INVITATION_DUREE }
	Remotes.Duel:FireClient(cible, "invitation", joueur, defi.mode, INVITATION_DUREE, defi.arme)
	Remotes.Duel:FireClient(joueur, "message", `Défi envoyé à {cible.DisplayName}.`)
end

-- Il est occupé : ce défi attend son tour (un seul par personne ; le dernier demandé remplace l'autre, sans perdre sa place)
local function attendreSonTour(cible: Player, defi: Defi)
	local liste: { Defi } = defis[cible] or {}
	defis[cible] = liste
	local place = 0
	for i, a in liste do
		if a.de == defi.de then
			liste[i] = defi
			place = i
		end
	end
	if place == 0 then
		table.insert(liste, defi)
		place = #liste
	end
	cible:SetAttribute("Defis", #liste)
	Remotes.Duel:FireClient(defi.de, "message", if place == 1 then `Ton défi partira dès que {cible.DisplayName} sera libre.` else `Ton défi attend : {place - 1} avant toi.`)
end

-- Ceux qui sont libres reçoivent le défi suivant
local function passerDefis()
	local t = os.clock()
	for cible, liste in table.clone(defis) do
		for i = #liste, 1, -1 do
			if not liste[i].de.Parent then
				table.remove(liste, i)
			end
		end
		if not cible.Parent or #liste == 0 then
			defis[cible] = nil
			libreDepuis[cible] = nil
			if cible.Parent then
				cible:SetAttribute("Defis", nil)
			end
			continue
		end
		cible:SetAttribute("Defis", #liste)
		local vue = affichee[cible]
		if not libre(cible) or (vue and t < vue.fin) then
			libreDepuis[cible] = nil
			continue
		end
		libreDepuis[cible] = libreDepuis[cible] or t
		if t - libreDepuis[cible] < PAUSE_DEFI then
			continue
		end
		for i, defi in liste do
			if libre(defi.de) then -- (s'il joue lui-même en attendant, il garde sa place)
				table.remove(liste, i)
				inviter(cible, defi)
				break
			end
		end
	end
end

local function defier(joueur: Player, qui: any, modeId: any, carte: any, arme: any)
	local cible = unJoueur(qui)
	if not cible or cible == joueur or typeof(modeId) ~= "string" or not Modes.duel[modeId] then
		return
	end
	if not libre(joueur) then
		return
	end
	if Rencontres.enRoute(cible) then
		Remotes.Duel:FireClient(joueur, "message", `{cible.DisplayName} est déjà en duel.`)
		return
	end
	local defi: Defi = { de = joueur, mode = modeId, carte = if typeof(carte) == "string" and ArenesDuel.liste[carte] then carte else nil, arme = uneArme(arme) }
	local devant = affichee[cible]
	if Duels.actif(cible) or (devant and devant.de ~= joueur and os.clock() < devant.fin) then
		attendreSonTour(cible, defi)
	else
		inviter(cible, defi)
	end
end

local function repondre(joueur: Player, qui: any, oui: any)
	local de = unJoueur(qui)
	if not de then
		return
	end
	local recues = invitations[joueur]
	local i = if recues then recues[de] else nil
	if not recues or not i or os.clock() - i.date > INVITATION_DUREE + 2 then
		return
	end
	recues[de] = nil
	local vue = affichee[joueur]
	if vue and vue.de == de then
		affichee[joueur] = nil
	end
	if oui ~= true then
		Remotes.Duel:FireClient(de, "message", `{joueur.DisplayName} a refusé le défi.`)
		return
	end
	if not libre(joueur) or not libre(de) then
		Remotes.Duel:FireClient(joueur, "message", "Trop tard : ce défi n'est plus disponible.")
		return
	end
	annuler(joueur)
	annuler(de)
	-- 1V1 : l'un contre l'autre ; 2V2 : dans la même équipe
	local seul = Modes.duel[i.mode].equipe == 1
	if not Duels.lancer(i.mode, if seul then { { de }, { joueur } } else { { de, joueur }, {} }, if i.carte then { i.carte } else {}, i.arme) then
		Remotes.Duel:FireClient(joueur, "message", "Toutes les arènes de duel sont prises.")
	end
end

-- Depuis le menu : regarder le duel de quelqu'un d'autre (nil : on arrête). Son écran a déjà tout : il manquait les tirs et les explosions.
local function regarder(joueur: Player, qui: any)
	local cible = unJoueur(qui)
	local d = if cible and cible ~= joueur then Duels.de(cible) else nil
	if not d or Duels.actif(joueur) or not partie.auMenu(joueur) then
		joueur:SetAttribute("Regarde", nil)
		if cible then
			Remotes.Duel:FireClient(joueur, "message", if d then "Retourne au menu pour regarder un duel." else "Ce duel est fini.")
		end
		return
	end
	joueur:SetAttribute("Regarde", d.id)
end

-- Partir en plein duel (bouton « quitter » ou jeu fermé) : ça compte comme une défaite
local function abandonner(joueur: Player)
	local d = Duels.de(joueur)
	local m = d and membre(d, joueur)
	if not d or not m or d.config:GetAttribute("Etat") == "Fin" then
		return
	end
	local avant = trophees(joueur)
	local variation = if d.mode.amical then 0 else Rangs.variation(avant, false, 0, d.contreBots[m.equipe])
	Profil.fixer(joueur, "trophees", avant + variation)
	noterDuel(d, m, false, variation)
	if not d.mode.amical then
		Profil.fixer(joueur, "serie_duels", 0)
	end
	changerMarche(d, joueur, false)
	Profil.fixer(joueur, "debuts", Profil.debuts(joueur)) -- (le cadeau de ce duel-là l'attend encore)
	Profil.compter(joueur, "duels")
	mesurerPremier(d, joueur)
	Mesures.abandon(joueur)
end

local function partir(joueur: Player)
	annuler(joueur)
	annulerRevanche(joueur, `{joueur.DisplayName} est parti.`)
	invitations[joueur] = nil
	salons[joueur] = nil
	joueur:SetAttribute("Regarde", nil)
	local d = Duels.de(joueur)
	if d then
		for i, m in d.membres do
			if m.c == joueur then
				local l = ligneDe(m, 0)
				l.ref = nil
				table.insert(d.partis, l) -- il reste dans le tableau de fin
				table.remove(d.membres, i)
				break
			end
		end
		d.placement[joueur] = nil
		if d.coupe and d.config:GetAttribute("Etat") ~= "Fin" then
			noterCoupe(joueur, nil) -- partir en plein match, c'est perdre la Coupe
		end
	end
end

-- Le joueur sort de l'arène
local function sortirDe(joueur: Player)
	joueur:SetAttribute("Duel", nil)
	joueur:SetAttribute("Folie", nil)
	joueur:SetAttribute("ArmeImposee", nil)
	joueur:SetAttribute("Equipe", nil)
	partie.sortir(joueur)
end

-- Le duel est fini et le joueur a choisi la suite (menu, autre duel…) : il n'attend pas que l'arène soit rangée
local function quitterFin(joueur: Player)
	local d = Duels.de(joueur)
	if not d or d.config:GetAttribute("Etat") ~= "Fin" then
		return
	end
	for i, m in d.membres do
		if m.c == joueur then
			table.remove(d.membres, i)
			break
		end
	end
	d.placement[joueur] = nil
	sortirDe(joueur)
end

function Duels.demarrer(p: Partie)
	partie = p
	dossierEtats = Instance.new("Folder")
	dossierEtats.Name = "Duels"
	dossierEtats.Parent = ReplicatedStorage
	dossierArenes = Instance.new("Folder")
	dossierArenes.Name = "Duels"
	dossierArenes.Parent = workspace

	Remotes.Duel.OnServerEvent:Connect(function(joueur: Player, quoi: any, a: any, b: any, c: any, e: any)
		if quoi == "chercher" or quoi == "premier" or quoi == "coupe" or quoi == "defier" then
			Mesures.choix(joueur, if quoi == "coupe" then "Coupe" elseif quoi == "defier" then "Défi" elseif quoi == "chercher" and Modes.duel[a] then a else "1V1")
		end
		if quoi == "chercher" then
			chercher(joueur, a, b, c)
		elseif quoi == "premier" then
			chercher(joueur, "1V1")
		elseif quoi == "annuler" then
			annuler(joueur)
		elseif quoi == "coupe" then
			jouerCoupe(joueur, a)
		elseif quoi == "defier" then
			defier(joueur, a, b, c, e)
		elseif quoi == "repondre" then
			repondre(joueur, a, b)
		elseif quoi == "regarder" then
			regarder(joueur, a)
		elseif quoi == "revanche" then
			if a == false then
				annulerRevanche(joueur, `{joueur.DisplayName} ne veut pas de revanche.`)
			else
				vouloirRevanche(joueur)
			end
		elseif quoi == "dire" then
			dire(joueur, a)
		elseif quoi == "quitter" and Duels.actif(joueur) then
			-- abandonner : retour au menu tout de suite, ça compte comme une défaite
			abandonner(joueur)
			partir(joueur)
			sortirDe(joueur)
			Profil.envoyer(joueur)
		elseif quoi == "sortir" then
			quitterFin(joueur)
		elseif quoi == "menu" then
			Mesures.menu(joueur)
		end
	end)
	-- (Profil nous appelle juste avant de sauvegarder : l'ordre des écouteurs de PlayerRemoving n'est pas garanti)
	Profil.avantDepart(function(joueur: Player, fermeture: boolean)
		if not fermeture then -- le serveur s'arrête : le joueur n'y est pour rien
			abandonner(joueur)
		end
		partir(joueur)
		dernierePhrase[joueur], dernieres[joueur] = nil, nil
		coupes[joueur] = nil
		defis[joueur], affichee[joueur], libreDepuis[joueur] = nil, nil, nil
	end)

	Rencontres.demarrer({
		attente = function(modeId: string): { Player }
			local liste: { Player } = {}
			for joueur, demande in file do
				if demande.mode == modeId and libre(joueur) then
					table.insert(liste, joueur)
				end
			end
			table.sort(liste, function(a, b)
				return file[a].depuis < file[b].depuis
			end)
			return liste
		end,
		demande = function(joueur: Player): Demande?
			return file[joueur]
		end,
		partir = function(joueur: Player)
			file[joueur] = nil -- (son écran affiche toujours la recherche)
		end,
		revenir = function(joueur: Player, demande: Demande)
			if libre(joueur) and not file[joueur] then
				file[joueur] = demande
			end
		end,
		arriver = chercher,
	})

	local prochainTri = 0
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		if t >= prochainTri then
			prochainTri = t + 0.5
			apparier()
			lancerRevanches()
			passerDefis()
		end
	end)
end

return Duels
