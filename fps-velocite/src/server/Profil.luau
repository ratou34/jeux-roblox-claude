--!strict
-- 👤 LE PROFIL DE CHAQUE JOUEUR : Éclats, niveau, objets possédés, coffres, équipement, statistiques.
-- Le serveur décide de tout (achats, tirages des coffres, gains) ; le joueur ne fait que demander.
-- Sauvegardé dans un DataStore quand le jeu est publié ; sinon le profil dure le temps de la session.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Titres = require(ReplicatedStorage.Shared.Titres)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Saisons = require(ReplicatedStorage.Shared.Saisons)

local Mesures = require(script.Parent.Mesures)
local Rappels = require(script.Parent.Rappels)

local Profil = {}

export type Donnees = {
	version: number,
	eclats: number,
	xp: number,
	objets: { [string]: boolean },
	coffres: { [string]: number },
	equipe: { [string]: string }, -- arme → skin, et elim / trainee / corde → cosmétique
	stats: { [string]: number },
	garantie: { [string]: number }, -- coffres ouverts sans Légendaire
	cadeauJour: number, -- dernier jour où le cadeau a été pris
	cadeauSerie: number,
	-- 🔨 ce que la forge prépare (vide : rien). objet ; pret : quand (os.time) ; ou but, jours, dernier : les jours joués
	commande: { [string]: any },
	defisJour: number,
	defis: { [string]: number }, -- avancement des mesures du jour
	defisPris: { [string]: boolean },
	reglages: { [string]: any },
	historique: { Economie.DuelJoue }, -- les derniers duels, le plus récent en premier
	bonusStudio: boolean?,
	-- achats en Robux (server/Ventes.luau)
	recus: { string }, -- les derniers reçus livrés : jamais deux fois le même
	voulus: { [string]: string }, -- rareté → l'objet choisi, en attendant le reçu
	bons: { [string]: number }, -- rareté → objets payés qui restent à choisir
}

local NOM_MAGASIN = "VelociteProfils1"
local magasin: DataStore? = nil
local ancienMagasin: DataStore? = nil
pcall(function()
	magasin = DataStoreService:GetDataStore(NOM_MAGASIN)
	ancienMagasin = DataStoreService:GetDataStore("VelociteSkins")
end)

local profils: { [Player]: Donnees } = {}
local modifies: { [Player]: boolean } = {}
local sauvegardable: { [Player]: boolean } = {} -- faux si le chargement a échoué : on n'écrase rien
local derniersAppels: { [Player]: number } = {}
local enSauvegarde: { [Player]: boolean } = {}
local finsSaison: { [Player]: Saisons.Fin } = {} -- pas sauvegardé : juste de quoi l'annoncer

-- Un profil n'est ouvert que par un serveur à la fois : sinon, en changeant vite de serveur, l'ancien
-- pouvait écraser les gains du nouveau. Chaque sauvegarde note qui tient le profil et quand ; le serveur
-- le rend quand le joueur part. Un serveur qui a planté est oublié au bout de VERROU_PERIME secondes.
local SERVEUR = HttpService:GenerateGUID(false)
local SAUVEGARDE_TOUTES_LES = 120
local VERROU_PERIME = 300
local rafraichirArme: (Player, string) -> () = function() end

local function neuf(): Donnees
	return {
		version = 1,
		eclats = Config.ECONOMIE.DEPART,
		xp = 0,
		objets = {},
		coffres = { Arene = 1 },
		equipe = {},
		stats = {},
		garantie = {},
		cadeauJour = 0,
		cadeauSerie = 0,
		commande = {},
		defisJour = 0,
		defis = {},
		defisPris = {},
		reglages = {},
		historique = {},
		recus = {},
		voulus = {},
		bons = {},
	}
end

local function jour(): number
	return Economie.jour(os.time())
end

--------------------------------------------------------------------------------
-- 🔑 Le propriétaire du jeu a tout : skins, effets, cordes, traînées, titres
--------------------------------------------------------------------------------
-- Ça ne s'écrit jamais dans ses objets sauvegardés : ce qu'il a vraiment gagné reste à part, et ses trophées et son
-- niveau ne bougent pas.

local complets: { [Donnees]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function proprietaire(joueur: Player): boolean
	return game.CreatorType == Enum.CreatorType.User and game.CreatorId > 0 and joueur.UserId == game.CreatorId
end

local function tousLesObjets(): { [string]: boolean }
	local tous = {}
	for _, o in Economie.objets() do
		tous[o.id] = true
	end
	return tous
end

local function pourTitres(d: Donnees): { [string]: number }
	if not complets[d] then
		return d.stats
	end
	local copie = table.clone(d.stats)
	copie[Titres.TOUT] = 1
	return copie
end

--------------------------------------------------------------------------------
-- Envoi au joueur
--------------------------------------------------------------------------------

local function publier(joueur: Player)
	local d = profils[joueur]
	if not d then
		return
	end
	local niveau, dans, pour = Economie.niveau(d.xp)
	joueur:SetAttribute("Eclats", d.eclats)
	joueur:SetAttribute("Niveau", niveau)
	joueur:SetAttribute("Saison", d.stats.saison)
	joueur:SetAttribute("SerieDuels", d.stats.serie_duels or 0)
	local debutant = 1 - (d.stats.elims or 0) / Config.BOTS.DEBUTANT_ELIMS -- 1 : il découvre le jeu ; plus rien ensuite
	joueur:SetAttribute("Debutant", if debutant > 0 then debutant else nil)
	joueur:SetAttribute("Trophees", d.stats.trophees or 0)
	local titre = Titres.porte(pourTitres(d), d.equipe.titre)
	joueur:SetAttribute("Titre", if titre then titre.id else nil)
	joueur:SetAttribute("XpDans", dans)
	joueur:SetAttribute("XpPour", pour)
	for _, nom in Armes.ORDRE do
		joueur:SetAttribute("Skin_" .. nom, Assembleur.skinValide(d.equipe[nom]))
	end
	for _, genre in Economie.TYPES_COSMETIQUES do
		joueur:SetAttribute("Cosmetique_" .. genre, d.equipe[genre] or "")
	end
	modifies[joueur] = true
end

-- Où en est la forge, pour son écran (`reste` : secondes, pour ne pas dépendre de l'heure de son appareil)
local function forgePour(d: Donnees): any
	local c = d.commande
	if c.objet then
		return { objet = c.objet, reste = if c.pret then math.max(0, (c.pret :: number) - os.time()) else nil, jours = c.jours, but = c.but }
	end
	return {}
end
local function forgePrete(d: Donnees): boolean
	local c = d.commande
	return c.objet ~= nil and (if c.pret then os.time() >= (c.pret :: number) else (c.jours or 0) >= (c.but or 1))
end

-- Il était déjà venu un autre jour sans prendre son premier cadeau : il a droit à celui du deuxième jour
local function serieCadeau(d: Donnees): number
	return if d.cadeauSerie == 0 and (d.stats.premier_jour or math.huge) < jour() then 1 else d.cadeauSerie
end

local function envoyer(joueur: Player)
	local d = profils[joueur]
	if d then
		publier(joueur)
		Remotes.Profil:FireClient(joueur, {
			objets = if complets[d] then tousLesObjets() else d.objets,
			coffres = d.coffres,
			equipe = d.equipe,
			stats = pourTitres(d),
			garantie = d.garantie,
			cadeauDispo = d.cadeauJour < jour(),
			cadeauSerie = serieCadeau(d),
			commande = forgePour(d),
			defis = if d.defisJour == jour() then d.defis else {},
			defisPris = if d.defisJour == jour() then d.defisPris else {},
			reglages = d.reglages,
			historique = d.historique,
			bons = d.bons,
			sauvegarde = sauvegardable[joueur] == true,
			finSaison = finsSaison[joueur],
		})
	end
end

-- Petit message chez le joueur (« +20 Élimination »…)
local function notifier(joueur: Player, genre: string, texte: string, valeur: number?)
	Remotes.Gain:FireClient(joueur, genre, texte, valeur or 0)
end

--------------------------------------------------------------------------------
-- Chargement et sauvegarde
--------------------------------------------------------------------------------

local function possede(d: Donnees, id: string): boolean
	return d.objets[id] == true or (complets[d] == true and Economie.objet(id) ~= nil)
end

local function completer(brut: any, tout: boolean): Donnees
	local d = neuf()
	if tout then
		complets[d] = true
	end
	if typeof(brut) == "table" then
		for cle, defaut in d :: any do
			local v = brut[cle]
			if v ~= nil and typeof(v) == typeof(defaut) then
				(d :: any)[cle] = v
			end
		end
		d.bonusStudio = brut.bonusStudio
	end
	-- le skin Démoniaque a été refait : ceux qui l'avaient reçoivent Infernal Wrath à la place
	for _, arme in Armes.ORDRE do
		if d.objets[`skin:{arme}:Demon`] then
			d.objets[`skin:{arme}:Infernal`] = true
		end
		if d.equipe[arme] == "Demon" then
			d.equipe[arme] = "Infernal"
		end
	end
	-- on ne garde que ce qui existe encore, et on n'équipe que ce qu'on possède
	for id in d.objets do
		if not Economie.objet(id) then
			d.objets[id] = nil
		end
	end
	if not Economie.objet(d.commande.objet) then
		d.commande = {}
	end
	for emplacement, cle in d.equipe do
		if emplacement == "titre" then
			continue -- (Titres.porte vérifie lui-même qu'il est mérité)
		end
		local id = if Armes.liste[emplacement] then `skin:{emplacement}:{cle}` else `{emplacement}:{cle}`
		if not possede(d, id) then
			d.equipe[emplacement] = nil
		end
	end
	return d
end

-- Une nouvelle saison a commencé : le cadeau de la précédente, puis la moitié des trophées.
-- (statistiques : `saison` la saison en cours, `saison_max` son record de trophées, `saison_duels` ses duels)
local function verifierSaison(joueur: Player, d: Donnees): boolean
	local maintenant = Saisons.numero(os.time())
	local stats = d.stats
	local avant = stats.trophees or 0
	if stats.saison == nil then -- un profil d'avant les saisons : il entre dans celle-ci sans rien perdre
		stats.saison, stats.saison_max, stats.saison_duels = maintenant, avant, 0
		return true
	elseif maintenant <= stats.saison then
		return false
	end
	local meilleur = math.max(stats.saison_max or 0, avant)
	local duels = stats.saison_duels or 0
	local fin: Saisons.Fin = { numero = stats.saison, meilleur = meilleur, avant = avant, apres = Saisons.repart(avant), eclats = 0, objets = {} }
	if duels >= Saisons.DUELS_MINI then
		local cadeau = Saisons.cadeau(meilleur)
		fin.eclats, fin.coffre = cadeau.eclats, cadeau.coffre
		d.eclats += cadeau.eclats
		if cadeau.coffre then
			d.coffres[cadeau.coffre] = (d.coffres[cadeau.coffre] or 0) + 1
		end
		for _, id in Saisons.objets(meilleur, fin.numero) do
			if not possede(d, id) then
				d.objets[id] = true
				table.insert(fin.objets, id)
			end
		end
	end
	stats.saison, stats.trophees, stats.saison_max, stats.saison_duels = maintenant, fin.apres, fin.apres, 0
	if avant > 0 or duels > 0 then -- (rien à raconter à quelqu'un qui n'a jamais fait de duel)
		finsSaison[joueur] = fin
	end
	return true
end

local function charger(joueur: Player)
	local brut: any = nil
	local lu = false
	local m = magasin
	if m then
		for essai = 1, 6 do
			local pris = false -- encore tenu par un autre serveur (qui est sûrement en train de sauver)
			local ok, resultat = pcall(function()
				return m:UpdateAsync("j" .. joueur.UserId, function(garde: any)
					pris = false
					if garde == nil then
						return nil :: any -- nouveau joueur : rien à marquer
					end
					local tenu = garde.serveur
					if tenu and tenu ~= SERVEUR and os.time() - (tonumber(garde.serveurA) or 0) < VERROU_PERIME and essai < 6 then
						pris = true
						return nil :: any
					end
					garde.serveur, garde.serveurA = SERVEUR, os.time()
					return garde
				end)
			end)
			if ok and not pris then
				brut, lu = resultat, true
				break
			end
			if RunService:IsStudio() and not ok then
				break -- jeu pas publié : inutile d'insister
			end
			if not joueur.Parent then
				return
			end
			task.wait(if pris then 2 else essai)
		end
	end
	if not joueur.Parent then
		return
	end
	local d = completer(brut, proprietaire(joueur))
	if lu and brut == nil and ancienMagasin then
		-- les skins choisis avant la boutique restent à leur propriétaire
		local ok, anciens = pcall(function()
			return (ancienMagasin :: DataStore):GetAsync("j" .. joueur.UserId)
		end)
		if ok and typeof(anciens) == "table" then
			for _, nom in Armes.ORDRE do
				local cle = if anciens[nom] == "Demon" then "Infernal" else anciens[nom]
				if Economie.objet(`skin:{nom}:{cle}`) then
					d.objets[`skin:{nom}:{cle}`] = true
					d.equipe[nom] = cle
				end
			end
		end
	end
	if RunService:IsStudio() and not d.bonusStudio then
		-- pour tester la boutique et les coffres dans Studio
		d.bonusStudio = true
		d.eclats += Config.ECONOMIE.BONUS_STUDIO
		for _, c in Economie.coffres() do
			d.coffres[c.id] = (d.coffres[c.id] or 0) + 3
		end
	end
	if lu and brut == nil then
		d.stats.premier_jour = jour()
	end
	local saisonFinie = verifierSaison(joueur, d) and brut ~= nil
	sauvegardable[joueur] = lu
	profils[joueur] = d
	envoyer(joueur)
	modifies[joueur] = saisonFinie
	if lu and brut == nil then
		Mesures.nouveau(joueur)
	elseif lu and d.stats.premier_jour then
		-- la première fois qu'il revient un autre jour : combien de jours après ? (Analyses : « Revient, jours après »)
		local apres = jour() - (d.stats.premier_jour :: number)
		if apres > 0 and not d.stats.revenu then
			d.stats.revenu = apres
			modifies[joueur] = true
			Mesures.compter(joueur, "Revient, jours après", apres)
		end
	end
end

-- Sauve le profil. `rendre` : le joueur s'en va, un autre serveur pourra l'ouvrir ; on insiste plus.
-- Renvoie vrai si le profil est bien écrit.
local function sauver(joueur: Player, rendre: boolean?): boolean
	local d, m = profils[joueur], magasin
	if not d or not m or not sauvegardable[joueur] then
		return false
	end
	-- une sauvegarde est déjà en route : on attend qu'elle finisse pour ne rien croiser
	while enSauvegarde[joueur] do
		task.wait(0.1)
	end
	if not modifies[joueur] and not rendre then
		return sauvegardable[joueur] == true
	end
	enSauvegarde[joueur] = true
	modifies[joueur] = false
	local perdu, ecrit = false, false
	for essai = 1, if rendre then 5 else 1 do
		local ok, err = pcall(function()
			m:UpdateAsync("j" .. joueur.UserId, function(garde: any)
				perdu = typeof(garde) == "table" and garde.serveur ~= nil and garde.serveur ~= SERVEUR
				if perdu then
					return nil :: any -- un autre serveur a repris ce profil : ses données sont plus récentes
				end
				local copie: any = table.clone(d :: any)
				if not rendre then
					copie.serveur, copie.serveurA = SERVEUR, os.time()
				end
				return copie
			end)
		end)
		if ok then
			ecrit = not perdu
			break
		end
		modifies[joueur] = true
		warn(`[Hookshot] Profil de {joueur.Name} pas sauvegardé (essai {essai}) : {err}`)
		if rendre then
			task.wait(essai)
		end
	end
	if perdu then
		sauvegardable[joueur] = false
		warn(`[Hookshot] Profil de {joueur.Name} ouvert sur un autre serveur : celui-ci ne l'écrit plus.`)
	end
	enSauvegarde[joueur] = nil
	return ecrit
end

--------------------------------------------------------------------------------
-- Gains
--------------------------------------------------------------------------------

function Profil.donnees(joueur: Player): Donnees?
	return profils[joueur]
end

-- Ajoute des Éclats et de l'expérience. Renvoie les Éclats vraiment gagnés.
function Profil.gagner(joueur: Player, eclats: number, texte: string, xp: number?): number
	local d = profils[joueur]
	if not d then
		return 0
	end
	eclats = math.floor(eclats + 0.5)
	local avant = Economie.niveau(d.xp)
	d.eclats += eclats
	d.xp += math.floor(xp or eclats)
	if eclats > 0 then
		notifier(joueur, "eclats", texte, eclats)
	end
	local apres = Economie.niveau(d.xp)
	for n = avant + 1, apres do
		d.eclats += Economie.GAINS.NIVEAU
		local cadeau = `+{Economie.GAINS.NIVEAU} {Economie.MONNAIE}`
		if n % Economie.GAINS.COFFRE_TOUS_LES == 0 then
			d.coffres.Forge = (d.coffres.Forge or 0) + 1
			cadeau ..= " et un coffre de la forge !"
		end
		notifier(joueur, "niveau", cadeau, n)
	end
	if apres > avant then
		envoyer(joueur)
	else
		publier(joueur)
	end
	return eclats
end

-- Change une statistique ; si elle vient de débloquer un titre, on l'annonce
local function changer(joueur: Player, d: Donnees, mesure: string, valeur: number)
	local avant = d.stats[mesure] or 0
	d.stats[mesure] = valeur
	modifies[joueur] = true
	local nouveau = false
	for _, t in Titres.liste do
		if t.stat == mesure and avant < t.but and valeur >= t.but then
			nouveau = true
			notifier(joueur, "titre", t.nom)
		end
	end
	if nouveau then
		envoyer(joueur)
	end
end

-- Compte une action (statistiques de toujours et défis du jour).
function Profil.compter(joueur: Player, mesure: string, combien: number?)
	local d = profils[joueur]
	if not d then
		return
	end
	local n = combien or 1
	changer(joueur, d, mesure, (d.stats[mesure] or 0) + n)
	if mesure == "duels" then
		d.stats.saison_duels = (d.stats.saison_duels or 0) + n
	end
	local j = jour()
	if d.defisJour ~= j then
		d.defisJour, d.defis, d.defisPris = j, {}, {}
	end
	d.defis[mesure] = (d.defis[mesure] or 0) + n
	-- la forge avance d'un jour quand il joue vraiment
	local c = d.commande
	if (mesure == "duels" or mesure == "parties") and c.but and c.dernier ~= j and not forgePrete(d) then
		c.jours, c.dernier = (c.jours or 0) + 1, j
		envoyer(joueur)
	end
	for _, defi in Economie.defis(j, d.stats.premier_jour) do
		if defi.mesure == mesure and not d.defisPris[defi.id] and d.defis[mesure] >= defi.but then
			d.defisPris[defi.id] = true
			notifier(joueur, "defi", defi.texte, defi.gain)
			Profil.gagner(joueur, defi.gain, "Défi réussi")
		end
	end
	-- le défi de la semaine
	local semaine = Economie.semaine(j)
	local s, stats = Economie.defiSemaine(semaine), d.stats
	if s.mesure == mesure then
		if stats.semaine ~= semaine then
			stats.semaine, stats.semaine_fait = semaine, 0
		end
		local fait = stats.semaine_fait or 0
		stats.semaine_fait = fait + n
		if fait < s.but and fait + n >= s.but then
			local coffre = Economie.COFFRE_SEMAINE
			d.coffres[coffre] = (d.coffres[coffre] or 0) + 1
			notifier(joueur, "semaine", s.texte)
			envoyer(joueur)
		end
	end
	modifies[joueur] = true
end

function Profil.record(joueur: Player, mesure: string, valeur: number)
	local d = profils[joueur]
	if d and valeur > (d.stats[mesure] or 0) then
		changer(joueur, d, mesure, valeur)
	end
end

-- Écrit une statistique telle quelle (les temps des parcours : le plus petit est le meilleur)
function Profil.fixer(joueur: Player, mesure: string, valeur: number)
	local d = profils[joueur]
	if d then
		d.stats[mesure] = valeur
		if mesure == "trophees" then
			d.stats.saison_max = math.max(d.stats.saison_max or 0, valeur)
		end
		modifies[joueur] = true
	end
end

-- Ajoute un duel à l'historique (on ne garde que les derniers, et jamais le nom des autres joueurs)
function Profil.noterDuel(joueur: Player, duel: Economie.DuelJoue)
	local d = profils[joueur]
	if d then
		table.insert(d.historique, 1, duel)
		while #d.historique > Economie.HISTORIQUE do
			table.remove(d.historique)
		end
		modifies[joueur] = true
	end
end

-- Donne les cadeaux des rangs atteints pour la première fois. Renvoie leurs numéros.
function Profil.recompenserRangs(joueur: Player): { number }
	local d = profils[joueur]
	if not d then
		return {}
	end
	local liste = Rangs.aRecompenser(d.stats.trophees or 0, d.stats.rang_recompense or 1)
	for _, i in liste do
		local rang = Rangs.liste[i]
		local cadeau = rang.cadeau :: Rangs.Cadeau
		d.stats.rang_recompense = i -- (d'abord : jamais deux fois le même)
		if cadeau.coffre then
			d.coffres[cadeau.coffre] = (d.coffres[cadeau.coffre] or 0) + 1
		end
		Profil.gagner(joueur, cadeau.eclats, `Rang {rang.nom}`, 0)
	end
	return liste
end

-- Les cadeaux des trois premiers duels. (statistique « debuts » : combien il en a eu ; pas encore écrite : un par duel déjà
-- joué avant que ces cadeaux existent, on ne revient pas dessus.) Renvoie le numéro du cadeau donné.
function Profil.debuts(joueur: Player): number
	local d = profils[joueur]
	return if d then d.stats.debuts or math.min(d.stats.duels or 0, #Economie.DEBUTS) else #Economie.DEBUTS
end
function Profil.offrirDebut(joueur: Player): number?
	local d = profils[joueur]
	local n = Profil.debuts(joueur) + 1
	local cadeau = Economie.DEBUTS[n]
	if not d or not cadeau then
		return nil
	end
	d.stats.debuts = n -- (d'abord : jamais deux fois le même)
	if cadeau.coffre then
		d.coffres[cadeau.coffre] = (d.coffres[cadeau.coffre] or 0) + 1
	end
	if cadeau.eclats then
		Profil.gagner(joueur, cadeau.eclats, "Cadeau du premier duel", 0)
	end
	return n
end

-- La Coupe est gagnée : des Éclats, et un coffre pour la première du jour. Renvoie les deux.
function Profil.gagnerCoupe(joueur: Player): (number, string?)
	local d = profils[joueur]
	if not d then
		return 0, nil
	end
	local premiere = (d.stats.coupe_jour or 0) < jour()
	local coffre = if premiere then Economie.COUPE.COFFRE else nil
	if coffre then
		d.stats.coupe_jour = jour()
		d.coffres[coffre] = (d.coffres[coffre] or 0) + 1
	end
	local eclats = Profil.gagner(joueur, if premiere then Economie.COUPE.PREMIERE else Economie.COUPE.SUIVANTES, "Coupe gagnée !")
	Profil.compter(joueur, "coupes")
	return eclats, coffre
end

-- La première Folie du jour gagnée, chaque jour, rapporte un bonus (0 : déjà pris)
function Profil.gagnerFolie(joueur: Player): number
	local d = profils[joueur]
	if not d or (d.stats.folie_jour or 0) >= jour() then
		return 0
	end
	d.stats.folie_jour = jour()
	return Profil.gagner(joueur, Economie.FOLIE, "Folie du jour gagnée !")
end

function Profil.envoyer(joueur: Player)
	envoyer(joueur)
end

--------------------------------------------------------------------------------
-- Demandes du joueur
--------------------------------------------------------------------------------

export type Reponse = { ok: boolean, message: string?, objet: string?, doublon: number?, garanti: boolean? }

local function refus(message: string): Reponse
	return { ok = false, message = message }
end

local ACTIONS: { [string]: (Player, Donnees, any, any) -> Reponse } = {}

function ACTIONS.acheterCoffre(joueur, d, id, quantite)
	local c = Economie.coffre(id)
	local n = if typeof(quantite) == "number" and quantite == quantite then math.clamp(math.floor(quantite), 1, 10) else 1
	if not c then
		return refus("Coffre inconnu.")
	elseif c.robux then
		return refus("Ce coffre s'achète en Robux.")
	elseif d.eclats < c.prix * n then
		return refus(`Il te manque {c.prix * n - d.eclats} {Economie.SYMBOLE}.`)
	end
	d.eclats -= c.prix * n
	d.coffres[c.id] = (d.coffres[c.id] or 0) + n
	Mesures.depense(joueur, c.prix * n, d.eclats, `Coffre {c.id}`)
	envoyer(joueur)
	return { ok = true }
end

local alea = Random.new()

function ACTIONS.ouvrir(joueur, d, id)
	local c = Economie.coffre(id)
	if not c or (d.coffres[c.id] or 0) < 1 then
		return refus("Tu n'as pas ce coffre.")
	elseif c.robux and not VentesRobux.hasard(joueur) then
		return refus("Ce coffre n'est pas disponible dans ton pays ou à ton âge.")
	end
	local compte = (d.garantie[c.id] or 0) + 1
	local garanti = Economie.garanti(c, compte - 1)
	local o = Economie.tirer(c, garanti, function()
		return alea:NextNumber()
	end, d.objets)
	if not o then
		return refus("Tu as déjà tout ce qu'il contient : garde-le pour les prochains objets.")
	end
	d.coffres[c.id] -= 1
	d.garantie[c.id] = if Economie.rarete(o.rarete).ordre >= 4 then 0 else compte
	d.stats.coffres = (d.stats.coffres or 0) + 1
	local doublon: number? = nil
	if possede(d, o.id) then
		local rendu = Economie.rarete(o.rarete).doublon
		doublon = rendu
		d.eclats += rendu
	else
		d.objets[o.id] = true
	end
	envoyer(joueur)
	return { ok = true, objet = o.id, doublon = doublon, garanti = garanti }
end

-- emplacement : une arme (« Pulsar ») ou un cosmétique (« elim », « trainee », « corde »)
function ACTIONS.equiper(joueur, d, emplacement, cle)
	if typeof(emplacement) ~= "string" then
		return refus("Emplacement inconnu.")
	end
	local arme = Armes.liste[emplacement] ~= nil
	if not arme and not table.find(Economie.TYPES_COSMETIQUES, emplacement) then
		return refus("Emplacement inconnu.")
	end
	local parDefaut = cle == nil or cle == "" or (arme and cle == Assembleur.skinValide(nil))
	if parDefaut then
		d.equipe[emplacement] = nil
	else
		local id = if arme then `skin:{emplacement}:{cle}` else `{emplacement}:{cle}`
		if not possede(d, id) then
			return refus("Tu ne l'as pas encore.")
		end
		d.equipe[emplacement] = cle
	end
	envoyer(joueur)
	if arme then
		rafraichirArme(joueur, emplacement)
	end
	return { ok = true }
end

-- Le titre affiché sous le nom : un titre mérité, ou "aucun"
function ACTIONS.titre(joueur, d, id)
	local t = Titres.titre(id)
	if t and Titres.gagne(t, pourTitres(d)) then
		d.equipe.titre = t.id
	elseif id == Titres.AUCUN then
		d.equipe.titre = Titres.AUCUN
	else
		return refus("Tu ne l'as pas encore.")
	end
	envoyer(joueur)
	return { ok = true }
end

function ACTIONS.cadeau(joueur, d)
	local j = jour()
	if d.cadeauJour >= j then
		return refus("Reviens demain !")
	end
	d.cadeauSerie = serieCadeau(d) % #Economie.CADEAUX + 1
	d.cadeauJour = j
	local cadeau = Economie.CADEAUX[d.cadeauSerie]
	if cadeau.coffre then
		d.coffres[cadeau.coffre] = (d.coffres[cadeau.coffre] or 0) + 1
	end
	Profil.gagner(joueur, cadeau.eclats, `Cadeau du jour {d.cadeauSerie}`, 0)
	envoyer(joueur)
	return { ok = true }
end

-- 🔨 Il choisit le skin que la forge va préparer
function ACTIONS.forger(joueur, d, id)
	if d.commande.objet then
		return refus("La forge travaille déjà pour toi.")
	end
	local objet: Economie.Objet? = nil
	for _, o in Economie.choixForge(d.stats, if complets[d] then tousLesObjets() else d.objets) do -- (tous ceux qu'elle sait faire ; l'écran en montre trois)
		if o.id == id then
			objet = o
		end
	end
	if not objet then
		return refus("La forge ne peut pas faire ce skin.")
	end
	local etape = Economie.etapeForge(d.stats.forge or 0)
	d.commande = if etape.jours then { objet = objet.id, jours = 0, but = etape.jours, dernier = 0 } else { objet = objet.id, pret = Economie.pretForge(os.time()) }
	Mesures.compter(joueur, "Forge : commande", (d.stats.forge or 0) + 1)
	envoyer(joueur)
	local commande = d.commande
	if commande.pret then
		task.spawn(function()
			local numero = Rappels.programmer(joueur, math.max(commande.pret :: number, os.time() + Config.RAPPELS.DANS))
			if numero and d.commande == commande then
				commande.rappel = numero
				modifies[joueur] = true
			else
				Rappels.annuler(numero)
			end
		end)
	end
	return { ok = true, objet = objet.id }
end

-- … et vient le chercher quand il est prêt : il l'a tout de suite en main
function ACTIONS.prendreForge(joueur, d)
	local objet = Economie.objet(d.commande.objet)
	if not objet or not forgePrete(d) then
		return refus("Pas encore prêt.")
	end
	Rappels.annuler(d.commande.rappel)
	d.commande = {} -- (d'abord : jamais deux fois le même)
	d.stats.forge = (d.stats.forge or 0) + 1
	Mesures.compter(joueur, "Forge : récupéré", d.stats.forge)
	local doublon: number? = nil
	if possede(d, objet.id) then -- (trouvé dans un coffre entre-temps)
		doublon = Economie.rarete(objet.rarete).doublon
		d.eclats += doublon :: number
	else
		d.objets[objet.id] = true
	end
	local arme = objet.arme
	if arme then
		d.equipe[arme] = objet.cle
	end
	envoyer(joueur)
	if arme then
		rafraichirArme(joueur, arme)
	end
	return { ok = true, objet = objet.id, doublon = doublon }
end

local REGLAGES_AUTORISES = { viragesVifs = "boolean", sensibilite = "number", fov = "number", volumeEffets = "number", sprintAuto = "boolean", balancement = "boolean", secousses = "boolean", sensibiliteVisee = "number", viseur = "string", couleurViseur = "string", auras = "boolean", effetsReduits = "boolean", qualiteAuto = "boolean", inclinaison = "boolean", fovVitesse = "boolean", lignesVitesse = "boolean", luminosite = "number", halo = "number", contours = "boolean", couleurContour = "string", tailleViseur = "number", aideAir = "boolean", aideManette = "boolean", vibrations = "boolean", forceAide = "number", qualite = "string", qualiteTactile = "string", sensibiliteTactile = "number", tirAuto = "boolean", vitesseTirAuto = "string", doubleAppui = "boolean", opaciteBoutons = "number", tailleBoutons = "number", placeBoutons = "string", langue = "string" }
-- la place des boutons du téléphone est un texte plus long : « Tir:812,640,100;… »
local LONGUEURS = { placeBoutons = 400 }

function ACTIONS.reglages(joueur, d, valeurs)
	if typeof(valeurs) ~= "table" then
		return refus("")
	end
	for cle: string, genre: string in REGLAGES_AUTORISES :: { [string]: string } do
		local v = valeurs[cle]
		if typeof(v) == genre and (genre ~= "number" or (v == v and math.abs(v) < 1000)) and (genre ~= "string" or #v <= ((LONGUEURS :: any)[cle] or 20)) and (cle ~= "placeBoutons" or not string.find(v, "[^%w:;,]")) then
			d.reglages[cle] = v
		end
	end
	modifies[joueur] = true
	return { ok = true }
end

-- D'autres fichiers ajoutent leurs demandes (server/Ventes.luau)
function Profil.ajouterAction(nom: string, f: (Player, Donnees, any, any) -> Reponse)
	ACTIONS[nom] = f
end

-- Un achat payé doit pouvoir être gardé : sinon on n'ouvre même pas la fenêtre d'achat
function Profil.sauvable(joueur: Player): boolean
	return sauvegardable[joueur] == true or RunService:IsStudio()
end

-- Livre un achat payé, une seule fois, et le sauvegarde tout de suite. Vrai : c'est écrit, Roblox peut l'oublier.
function Profil.livrer(joueur: Player, recu: string, donner: (Donnees) -> ()): boolean
	local d = profils[joueur]
	if not d or not Profil.sauvable(joueur) then
		return false
	end
	if not table.find(d.recus, recu) then
		donner(d)
		table.insert(d.recus, recu)
		while #d.recus > 60 do
			table.remove(d.recus, 1)
		end
		envoyer(joueur)
	end
	if not sauvegardable[joueur] then
		return true -- Studio, jeu pas publié : juste pour essayer
	end
	return sauver(joueur)
end

--------------------------------------------------------------------------------
-- Démarrage
--------------------------------------------------------------------------------

-- Ce qu'il faut faire quand un joueur part, avant que son profil soit sauvegardé
-- (`fermeture` : c'est le serveur qui s'arrête)
local departs: { (Player, boolean) -> () } = {}
local fermeture = false

function Profil.avantDepart(f: (Player, boolean) -> ())
	table.insert(departs, f)
end

function Profil.demarrer(rafraichir: (Player, string) -> ())
	rafraichirArme = rafraichir

	Remotes.Boutique.OnServerInvoke = function(joueur: Player, action: any, a: any, b: any): any
		local d = profils[joueur]
		local f = if typeof(action) == "string" then ACTIONS[action] else nil
		if not d or not f then
			return refus("Ton profil charge encore, réessaie dans un instant.")
		end
		local t = os.clock()
		if action ~= "reglages" and t - (derniersAppels[joueur] or 0) < 0.12 then
			return refus("Doucement !")
		end
		derniersAppels[joueur] = t
		return f(joueur, d, a, b)
	end
	-- ancien message (choix d'un skin), gardé pour les scripts qui l'utilisent encore
	Remotes.ChoisirSkin.OnServerEvent:Connect(function(joueur: Player, nomArme: any, idSkin: any)
		local d = profils[joueur]
		if d then
			ACTIONS.equiper(joueur, d, nomArme, idSkin)
		end
	end)
	-- le joueur demande son profil quand son interface est prête
	Remotes.Profil.OnServerEvent:Connect(function(joueur: Player, quoi: any)
		if quoi == "charge" then -- son écran de chargement vient de partir
			Mesures.charge(joueur)
			return
		end
		envoyer(joueur)
	end)

	local function surJoueur(joueur: Player)
		for _, nom in Armes.ORDRE do
			joueur:SetAttribute("Skin_" .. nom, Assembleur.skinValide(nil))
		end
		charger(joueur)
	end
	Players.PlayerAdded:Connect(surJoueur)
	for _, j in Players:GetPlayers() do
		task.spawn(surJoueur, j)
	end
	Players.PlayerRemoving:Connect(function(joueur)
		for _, f in departs do
			local ok, err = pcall(f :: any, joueur, fermeture)
			if not ok then
				warn(`[Hookshot] Départ de {joueur.Name} : {err}`)
			end
		end
		sauver(joueur, true)
		profils[joueur] = nil
		modifies[joueur] = nil
		sauvegardable[joueur] = nil
		derniersAppels[joueur] = nil
		finsSaison[joueur] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(SAUVEGARDE_TOUTES_LES)
			for _, j in Players:GetPlayers() do
				local d = profils[j]
				-- jamais au milieu d'un duel : ses trophées comptent encore pour la saison où il a commencé
				if d and not j:GetAttribute("Duel") and verifierSaison(j, d) then
					envoyer(j)
				end
				sauver(j)
				task.wait(0.5)
			end
		end
	end)
	game:BindToClose(function()
		fermeture = true
		-- Roblox laisse 30 secondes : on attend que tous les profils soient vraiment écrits
		for _, j in Players:GetPlayers() do
			task.spawn(sauver :: any, j, true)
		end
		local fin = os.clock() + 25
		repeat
			task.wait(0.1)
		until next(enSauvegarde) == nil or os.clock() > fin
	end)
end

return Profil
