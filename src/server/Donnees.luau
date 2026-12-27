-- 💾 SAUVEGARDE DES JOUEURS
-- Charge la progression quand un joueur arrive, et la sauvegarde
-- quand il part, toutes les 2 minutes, et quand le serveur s'éteint.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type ArtistePossede = { uid: string, id: string, dore: boolean? }

export type Profil = {
	argent: number,
	totalGagne: number,
	batiments: { [string]: boolean },
	artistes: { ArtistePossede },
	equipes: { string }, -- Liste des `uid` des artistes équipés.
	prochainUid: number,
	finBoost: number, -- os.time() de fin du boost x2 (0 = pas de boost).
	rebirths: number,
	decouverts: { [string]: boolean }, -- Artistes déjà obtenus au moins une fois (pour l'index).
	codesUtilises: { [string]: boolean },
	dernierJour: number, -- Jour de la dernière récompense quotidienne.
	serieJours: number, -- Nombre de jours de connexion d'affilée.
	derniereConnexion: number, -- os.time() de la dernière sauvegarde (pour les gains hors ligne).
	stats: { auditions: number, fusions: number, clics: number, ventes: number, tempsDeJeu: number, concerts: number, recordFrenesie: number },
	objectifsReclames: { [string]: boolean },
	versionVue: string, -- Dernière version dont le joueur a vu les nouveautés.
	venteAuto: number, -- 0 = non, 1 = vend les Communs, 2 = Communs et Peu communs.
	optionsCoupees: { [string]: boolean }, -- Options de la fenêtre ⚙️ que le joueur a mises sur NON.
	prochaineRoue: number, -- os.time() à partir duquel la roue de la chance est de nouveau gratuite.
	toursRoue: number, -- Tours de roue achetés et pas encore utilisés.
	-- Quêtes du jour : le jour (os.time() // 86400), les compteurs et les quêtes réclamées.
	quotidien: { jour: number, compteurs: { [string]: number }, reclamees: { [string]: boolean } },
	-- Numéros des derniers achats Robux déjà donnés (pour ne jamais donner deux fois).
	achatsTraites: { string },
}

local Donnees = {}

local profils: { [Player]: Profil } = {}
-- Si le chargement a échoué, on ne sauvegarde pas : on écraserait la vraie progression.
local chargementRate: { [Player]: boolean } = {}
-- Joueurs en train de partir : la sauvegarde automatique ne doit plus remettre de verrou.
local partants: { [Player]: boolean } = {}

local succes, resultat = pcall(function()
	return DataStoreService:GetDataStore(Config.NOM_SAUVEGARDE)
end)
local magasin: DataStore? = if succes then resultat else nil

if not magasin then
	warn(
		"[Sauvegarde] Désactivée : publie le jeu, puis active « Enable Studio Access to API Services »"
			.. " dans Game Settings > Security pour tester la sauvegarde dans Studio."
	)
end

-- 🔒 VERROU DE SESSION
-- Quand un joueur change de serveur très vite, l'ancien serveur pourrait sauvegarder
-- APRÈS que le nouveau a chargé : la progression récente serait écrasée.
-- Pour l'éviter, chaque sauvegarde note quel serveur « possède » le joueur.
-- Un serveur n'écrit jamais par-dessus le verrou d'un autre serveur.
local DUREE_VERROU = 360 -- Un verrou plus vieux que ça vient d'un serveur planté : on l'ignore.
local ATTENTES_MAX = 5 -- Nombre de fois qu'on attend 5 s qu'un autre serveur libère le joueur.

local function verrouEtranger(donnees: any): boolean
	if type(donnees) ~= "table" or type(donnees.verrou) ~= "table" then
		return false
	end
	local verrou = donnees.verrou
	return verrou.serveur ~= game.JobId and type(verrou.temps) == "number" and os.time() - verrou.temps < DUREE_VERROU
end

local function cle(player: Player): string
	return "joueur_" .. player.UserId
end

local function nouveauProfil(): Profil
	return {
		argent = Config.ARGENT_DE_DEPART,
		totalGagne = 0,
		batiments = {},
		artistes = {},
		equipes = {},
		prochainUid = 1,
		finBoost = 0,
		rebirths = 0,
		decouverts = {},
		codesUtilises = {},
		dernierJour = 0,
		serieJours = 0,
		derniereConnexion = 0,
		stats = { auditions = 0, fusions = 0, clics = 0, ventes = 0, tempsDeJeu = 0, concerts = 0, recordFrenesie = 0 },
		objectifsReclames = {},
		quotidien = { jour = 0, compteurs = {}, reclamees = {} },
		venteAuto = 0,
		optionsCoupees = {},
		prochaineRoue = 0,
		toursRoue = 0,
		versionVue = "",
		achatsTraites = {},
	}
end

-- Recopie une table de type { [string] = true } en ignorant les valeurs invalides.
local function lireEnsemble(source: any): { [string]: boolean }
	local ensemble = {}
	if type(source) == "table" then
		for cle, valeur in source do
			if type(cle) == "string" and valeur == true then
				ensemble[cle] = true
			end
		end
	end
	return ensemble
end

-- Essaie jusqu'à 3 fois, car les serveurs de Roblox échouent parfois.
local function avecReessais(fonction: () -> any): (boolean, any)
	for tentative = 1, 3 do
		local ok, valeur = pcall(fonction)
		if ok then
			return true, valeur
		end
		warn("[Sauvegarde] Tentative " .. tentative .. " échouée : " .. tostring(valeur))
		if tentative < 3 then
			task.wait(tentative * 2)
		end
	end
	return false, nil
end

-- Recopie les données sauvegardées dans un profil neuf, en ignorant tout ce qui est invalide.
local function lireSauvegarde(sauvegarde: any): Profil
	local profil = nouveauProfil()
	if type(sauvegarde) ~= "table" then
		return profil
	end
	profil.argent = tonumber(sauvegarde.argent) or profil.argent
	profil.totalGagne = tonumber(sauvegarde.totalGagne) or 0
	profil.prochainUid = tonumber(sauvegarde.prochainUid) or 1
	profil.finBoost = tonumber(sauvegarde.finBoost) or 0
	profil.rebirths = tonumber(sauvegarde.rebirths) or 0
	profil.dernierJour = tonumber(sauvegarde.dernierJour) or 0
	profil.serieJours = tonumber(sauvegarde.serieJours) or 0
	profil.derniereConnexion = tonumber(sauvegarde.derniereConnexion) or 0
	profil.batiments = lireEnsemble(sauvegarde.batiments)
	profil.decouverts = lireEnsemble(sauvegarde.decouverts)
	profil.codesUtilises = lireEnsemble(sauvegarde.codesUtilises)
	profil.objectifsReclames = lireEnsemble(sauvegarde.objectifsReclames)
	profil.versionVue = if type(sauvegarde.versionVue) == "string" then sauvegarde.versionVue else ""
	profil.venteAuto = math.clamp(math.floor(tonumber(sauvegarde.venteAuto) or 0), 0, 2)
	profil.optionsCoupees = lireEnsemble(sauvegarde.optionsCoupees)
	profil.prochaineRoue = tonumber(sauvegarde.prochaineRoue) or 0
	profil.toursRoue = math.max(0, math.floor(tonumber(sauvegarde.toursRoue) or 0))
	if type(sauvegarde.quotidien) == "table" then
		profil.quotidien.jour = tonumber(sauvegarde.quotidien.jour) or 0
		profil.quotidien.reclamees = lireEnsemble(sauvegarde.quotidien.reclamees)
		if type(sauvegarde.quotidien.compteurs) == "table" then
			for nom, valeur in sauvegarde.quotidien.compteurs do
				if type(nom) == "string" and type(valeur) == "number" then
					profil.quotidien.compteurs[nom] = valeur
				end
			end
		end
	end
	if type(sauvegarde.stats) == "table" then
		profil.stats.auditions = tonumber(sauvegarde.stats.auditions) or 0
		profil.stats.fusions = tonumber(sauvegarde.stats.fusions) or 0
		profil.stats.clics = tonumber(sauvegarde.stats.clics) or 0
		profil.stats.ventes = tonumber(sauvegarde.stats.ventes) or 0
		profil.stats.tempsDeJeu = tonumber(sauvegarde.stats.tempsDeJeu) or 0
		profil.stats.concerts = tonumber(sauvegarde.stats.concerts) or 0
		profil.stats.recordFrenesie = tonumber(sauvegarde.stats.recordFrenesie) or 0
	end
	if type(sauvegarde.artistes) == "table" then
		for _, artiste in sauvegarde.artistes do
			if type(artiste) == "table" and type(artiste.uid) == "string" and type(artiste.id) == "string" then
				table.insert(profil.artistes, { uid = artiste.uid, id = artiste.id, dore = if artiste.dore == true then true else nil })
				-- Les anciens artistes comptent aussi dans l'index.
				profil.decouverts[artiste.id] = true
			end
		end
	end
	if type(sauvegarde.equipes) == "table" then
		for _, uid in sauvegarde.equipes do
			if type(uid) == "string" then
				table.insert(profil.equipes, uid)
			end
		end
	end
	if type(sauvegarde.achatsTraites) == "table" then
		for _, numero in sauvegarde.achatsTraites do
			if type(numero) == "string" then
				table.insert(profil.achatsTraites, numero)
			end
		end
	end
	return profil
end

function Donnees.charger(player: Player): Profil
	local profil = nouveauProfil()
	local store = magasin
	if store then
		local ok, sauvegarde = false, nil
		local occupe = false
		for attente = 0, ATTENTES_MAX do
			ok, sauvegarde = avecReessais(function()
				return store:UpdateAsync(cle(player), function(ancien)
					occupe = false
					-- Un autre serveur sauvegarde encore ce joueur : on attend un peu
					-- (sauf à la dernière tentative, où on prend sa place).
					if attente < ATTENTES_MAX and verrouEtranger(ancien) then
						occupe = true
						return nil
					end
					local donnees = if type(ancien) == "table" then ancien else {}
					donnees.verrou = { serveur = game.JobId, temps = os.time() }
					return donnees, { player.UserId }
				end)
			end)
			if not ok or not occupe or not player.Parent then
				break
			end
			task.wait(5)
		end
		if ok and occupe then
			-- Le joueur est parti avant qu'on ait pu lire ses données : on ne touche à rien.
			chargementRate[player] = true
		elseif ok then
			profil = lireSauvegarde(sauvegarde)
		else
			chargementRate[player] = true
			warn("[Sauvegarde] Impossible de charger " .. player.Name .. " : sa progression ne sera pas sauvegardée.")
		end
	end
	profils[player] = profil
	return profil
end

function Donnees.obtenir(player: Player): Profil?
	return profils[player]
end

-- Vrai si la progression de ce joueur est chargée et sera bien sauvegardée.
function Donnees.peutSauvegarder(player: Player): boolean
	return profils[player] ~= nil and not chargementRate[player]
end

-- `liberer` = true quand le joueur part : on retire le verrou pour le prochain serveur.
-- Renvoie `true` si la sauvegarde a bien été écrite (ou s'il n'y a pas de sauvegarde,
-- par exemple dans Studio avant la publication).
function Donnees.sauvegarder(player: Player, liberer: boolean?): boolean
	local profil = profils[player]
	local store = magasin
	if not profil or chargementRate[player] or (partants[player] and not liberer) then
		return false
	end
	if not store then
		return true
	end
	-- On sauvegarde une copie pour ne pas être gêné si le profil change pendant l'envoi.
	local copie: { [string]: any } = {
		argent = profil.argent,
		totalGagne = profil.totalGagne,
		batiments = table.clone(profil.batiments),
		artistes = table.clone(profil.artistes),
		equipes = table.clone(profil.equipes),
		prochainUid = profil.prochainUid,
		finBoost = profil.finBoost,
		rebirths = profil.rebirths,
		decouverts = table.clone(profil.decouverts),
		codesUtilises = table.clone(profil.codesUtilises),
		dernierJour = profil.dernierJour,
		serieJours = profil.serieJours,
		derniereConnexion = os.time(),
		stats = table.clone(profil.stats),
		objectifsReclames = table.clone(profil.objectifsReclames),
		venteAuto = profil.venteAuto,
		optionsCoupees = table.clone(profil.optionsCoupees),
		prochaineRoue = profil.prochaineRoue,
		toursRoue = profil.toursRoue,
		versionVue = profil.versionVue,
		quotidien = {
			jour = profil.quotidien.jour,
			compteurs = table.clone(profil.quotidien.compteurs),
			reclamees = table.clone(profil.quotidien.reclamees),
		},
		achatsTraites = table.clone(profil.achatsTraites),
	}
	copie.verrou = if liberer then nil else { serveur = game.JobId, temps = os.time() }
	local ecrit = false
	local ok = avecReessais(function()
		store:UpdateAsync(cle(player), function(ancien)
			ecrit = false
			if verrouEtranger(ancien) then
				-- Un autre serveur a repris ce joueur : ses données sont plus récentes.
				return nil
			end
			-- Une sauvegarde automatique en retard (par exemple après une nouvelle tentative)
			-- ne doit pas remettre de verrou une fois que le joueur est parti.
			if not liberer and (partants[player] or profils[player] ~= profil) then
				return nil
			end
			ecrit = true
			return copie, { player.UserId }
		end)
	end)
	return ok and ecrit
end

function Donnees.liberer(player: Player)
	partants[player] = true
	Donnees.sauvegarder(player, true)
	profils[player] = nil
	chargementRate[player] = nil
	partants[player] = nil
end

-- Sauvegarde automatique toutes les 2 minutes.
task.spawn(function()
	while true do
		task.wait(120)
		for player in profils do
			task.spawn(Donnees.sauvegarder, player)
		end
	end
end)

-- Quand le serveur s'éteint, on sauvegarde tout le monde avant de partir.
game:BindToClose(function()
	local enCours = 0
	for player in profils do
		enCours += 1
		task.spawn(function()
			Donnees.sauvegarder(player, true)
			enCours -= 1
		end)
	end
	local debut = os.clock()
	while enCours > 0 and os.clock() - debut < 25 do
		task.wait()
	end
end)

return Donnees
