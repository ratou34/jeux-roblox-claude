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
	stats: { auditions: number, fusions: number, clics: number },
	objectifsReclames: { [string]: boolean },
}

local Donnees = {}

local profils: { [Player]: Profil } = {}
-- Si le chargement a échoué, on ne sauvegarde pas : on écraserait la vraie progression.
local chargementRate: { [Player]: boolean } = {}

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
		stats = { auditions = 0, fusions = 0, clics = 0 },
		objectifsReclames = {},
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
	if type(sauvegarde.stats) == "table" then
		profil.stats.auditions = tonumber(sauvegarde.stats.auditions) or 0
		profil.stats.fusions = tonumber(sauvegarde.stats.fusions) or 0
		profil.stats.clics = tonumber(sauvegarde.stats.clics) or 0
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
	return profil
end

function Donnees.charger(player: Player): Profil
	local profil = nouveauProfil()
	local store = magasin
	if store then
		local ok, sauvegarde = avecReessais(function()
			return store:GetAsync(cle(player))
		end)
		if ok then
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

function Donnees.sauvegarder(player: Player)
	local profil = profils[player]
	local store = magasin
	if not store or not profil or chargementRate[player] then
		return
	end
	-- On sauvegarde une copie pour ne pas être gêné si le profil change pendant l'envoi.
	local copie = {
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
	}
	avecReessais(function()
		store:SetAsync(cle(player), copie, { player.UserId })
	end)
end

function Donnees.liberer(player: Player)
	Donnees.sauvegarder(player)
	profils[player] = nil
	chargementRate[player] = nil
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
			Donnees.sauvegarder(player)
			enCours -= 1
		end)
	end
	local debut = os.clock()
	while enCours > 0 and os.clock() - debut < 25 do
		task.wait()
	end
end)

return Donnees
