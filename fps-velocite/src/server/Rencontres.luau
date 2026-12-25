--!strict
-- 🌍 TROUVER UN ADVERSAIRE SUR TOUS LES SERVEURS
-- Chaque serveur ne voit que ses propres joueurs. Quand l'un d'eux cherche un duel sans trouver personne sur
-- place, son serveur s'inscrit dans une liste partagée (MemoryStore). Règle simple, la même partout :
--   le serveur qui cherche depuis le PLUS LONGTEMPS ne bouge pas ; les joueurs des autres viennent chez lui.
-- Une fois ensemble, la file normale (Duels.luau) les met face à face, comme s'ils avaient toujours été là.
-- Avant de partir, on réserve sa place chez l'hôte ; l'hôte attend alors ses invités avant de prendre des bots.
-- Si quoi que ce soit rate (serveur plein, téléportation refusée…), le joueur retourne simplement dans la file.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Modes = require(ReplicatedStorage.Shared.Modes)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Profil = require(script.Parent.Profil)

local Rencontres = {}

export type Demande = { mode: string, depuis: number, carte: string?, arme: string? }
-- Ce que Duels.luau nous prête
export type File = {
	attente: (string) -> { Player }, -- ceux qui cherchent ce mode ici, le plus ancien en premier
	demande: (Player) -> Demande?,
	partir: (Player) -> (), -- il quitte la file : il est en route
	revenir: (Player, Demande) -> (), -- finalement non : il y retourne, sans perdre son tour
	arriver: (Player, string, any, any) -> (), -- il vient d'un autre serveur pour jouer ce mode
}
type Invite = { n: number, t: number }
type Fiche = { attente: number, libres: number, trophees: number, ferme: boolean?, invites: { [string]: Invite } }
type Etat = { depuis: number, attendus: number, vus: number, occupe: boolean, bots: boolean, prevenus: boolean }

local TOUR = 4 -- secondes entre deux regards à la liste
local LOCAL_DABORD = 1.2 -- on laisse d'abord sa chance à quelqu'un du même serveur
local INSCRIPTION = 20 -- secondes : la fiche d'un serveur qui a planté disparaît toute seule
local RESERVATION = 30 -- secondes pour arriver
local LUES = 10 -- fiches lues à chaque fois (les plus anciennes) ; en lire plus coûterait trop de requêtes

local ICI = game.JobId
local file: File
local etats: { [string]: Etat } = {}
local arrivees: { [string]: number } = {} -- réservation → combien sont déjà là
local evites: { [string]: number } = {} -- serveur → on n'y retourne pas avant cette heure
local enRoute: { [Player]: { demande: Demande, hote: string } } = {}
local panneJusqua = 0

local function maintenant(): number
	return workspace:GetServerTimeNow()
end

-- Seulement sur un vrai serveur public : ni dans Studio, ni sur un serveur privé (on y vient jouer entre amis)
local possible = not RunService:IsStudio() and typeof(ICI) == "string" and ICI ~= "" and game.PrivateServerId == ""

function Rencontres.actif(): boolean
	return possible and os.clock() > panneJusqua
end

local function liste(mode: string): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap("Duels_" .. mode)
end

-- Toutes les requêtes passent par ici : si le service est en panne, on joue sur place pendant une minute
local function essayer(f: () -> ()): boolean
	local ok, err = pcall(f :: any)
	if not ok then
		panneJusqua = os.clock() + 60
		warn(`[Hookshot] Recherche sur les autres serveurs en pause : {err}`)
	end
	return ok
end

-- Les places réservées et pas encore prises
local function reserves(fiche: Fiche): number
	local n, t = 0, maintenant()
	for cle, i in fiche.invites do
		if t - i.t < RESERVATION then
			n += math.max(0, i.n - (arrivees[cle] or 0))
		end
	end
	return n
end

local function besoin(mode: string, fiche: Fiche): number
	return Modes.duel[mode].equipe * 2 - fiche.attente - reserves(fiche)
end

local function trophees(joueurs: { Player }): number
	local total = 0
	for _, j in joueurs do
		total += tonumber(j:GetAttribute("Trophees")) or 0
	end
	return total / math.max(1, #joueurs)
end

-- UpdateAsync, avec sa clé de tri (les types de Roblox ne la connaissent pas encore)
local function modifier(mode: string, cle: string, f: (any, any) -> (any, any))
	local l: any = liste(mode)
	l:UpdateAsync(cle, f, INSCRIPTION)
end

-- Écrit (ou rafraîchit) la fiche de ce serveur, et y lit les réservations faites par les autres
local function inscrire(mode: string, etat: Etat, joueurs: { Player }): boolean
	local moyenne = trophees(joueurs)
	return essayer(function()
		modifier(mode, ICI, function(garde: any): (any, any)
			local fiche: Fiche = if typeof(garde) == "table" then garde else { attente = 0, libres = 0, trophees = 0, invites = {} }
			for cle, i in fiche.invites do
				if maintenant() - i.t >= RESERVATION or i.n <= (arrivees[cle] or 0) then
					fiche.invites[cle] = nil
				end
			end
			fiche.attente, fiche.trophees, fiche.ferme = #joueurs, moyenne, nil
			etat.attendus = reserves(fiche)
			fiche.libres = Players.MaxPlayers - #Players:GetPlayers() - etat.attendus
			return fiche, etat.depuis
		end)
	end)
end

local function desinscrire(mode: string)
	essayer(function()
		liste(mode):RemoveAsync(ICI)
	end)
end

-- « Plus personne ne vient ici » : vrai si aucun invité n'est déjà en route
local function fermer(mode: string, etat: Etat): boolean
	local ferme = false
	local ok = essayer(function()
		modifier(mode, ICI, function(garde: any): (any, any)
			ferme = false
			local fiche: Fiche = if typeof(garde) == "table" then garde else { attente = 0, libres = 0, trophees = 0, invites = {} }
			etat.attendus = reserves(fiche)
			if etat.attendus > 0 then
				return nil, nil
			end
			fiche.ferme = true
			ferme = true
			return fiche, etat.depuis
		end)
	end)
	return ferme or not ok
end

-- "arrivee" : l'adversaire vient ici ; "depart" : on part chez lui ; "" : la recherche continue
local function dire(joueurs: { Player }, quoi: string)
	for _, j in joueurs do
		Remotes.Duel:FireClient(j, "voyage", quoi)
	end
end

-- Il est resté ici : il retrouve sa place dans la file
local function rater(joueur: Player)
	local r = enRoute[joueur]
	if r then
		enRoute[joueur] = nil
		evites[r.hote] = os.clock() + 60
		if joueur.Parent then
			file.revenir(joueur, r.demande)
			dire({ joueur }, "")
		end
	end
end

local function voyager(mode: string, hote: string, joueurs: { Player }, reservation: string)
	dire(joueurs, "depart")
	local premiere: Demande? = nil
	for _, j in joueurs do
		local d = file.demande(j)
		if d then
			premiere = premiere or d
			enRoute[j] = { demande = table.clone(d), hote = hote }
			file.partir(j)
		end
	end
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = hote
	options:SetTeleportData({ duel = mode, reservation = reservation, carte = if premiere then premiere.carte else nil, arme = if premiere then premiere.arme else nil })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, joueurs, options)
	end)
	if not ok then
		warn(`[Hookshot] Téléportation ratée : {err}`)
		for _, j in joueurs do
			rater(j)
		end
		return
	end
	-- encore là longtemps après : ça n'a pas marché
	task.delay(RESERVATION - 5, function()
		for _, j in joueurs do
			rater(j)
		end
	end)
end

-- Cherche un serveur qui attend depuis plus longtemps que nous, avec assez de place et de besoin
local function chercher(mode: string, etat: Etat, joueurs: { Player })
	if ReplicatedStorage:GetAttribute("ServeurLive") then
		return -- le créateur est en live ici : les autres viennent, lui ne part pas
	end
	local n = #joueurs
	local fiches: { { key: string, value: Fiche, sortKey: number } } = {}
	if not essayer(function()
		fiches = liste(mode):GetRangeAsync(Enum.SortDirection.Ascending, LUES) :: any
	end) then
		return
	end
	local moyenne = trophees(joueurs)
	local hote: string? = nil
	local ecart = math.huge
	for _, f in fiches do
		local avant = f.sortKey < etat.depuis or (f.sortKey == etat.depuis and f.key < ICI)
		if f.key ~= ICI and avant and not f.value.ferme and f.value.libres >= n and besoin(mode, f.value) >= n and os.clock() > (evites[f.key] or 0) then
			local e = math.abs(f.value.trophees - moyenne) -- le plus proche de notre niveau
			if e < ecart then
				hote, ecart = f.key, e
			end
		end
	end
	if not hote or not fermer(mode, etat) then
		return -- (ou quelqu'un vient de réserver chez nous : on reste)
	end
	local ou = hote :: string
	local reservation = HttpService:GenerateGUID(false)
	local pris = false
	if not essayer(function()
		modifier(mode, ou, function(garde: any, tri: any): (any, any)
			pris = false
			if typeof(garde) ~= "table" or garde.ferme or garde.libres < n or besoin(mode, garde) < n then
				return nil, nil
			end
			garde.invites[reservation] = { n = n, t = maintenant() }
			garde.libres -= n
			pris = true
			return garde, tri
		end)
	end) or not pris then
		return -- trop tard : au prochain tour, notre fiche se rouvre
	end
	desinscrire(mode)
	-- entre-temps, l'un d'eux a pu annuler ou trouver un duel ici
	local prets: { Player } = {}
	for _, j in joueurs do
		if file.demande(j) and j.Parent then
			table.insert(prets, j)
		end
	end
	if #prets > 0 then
		voyager(mode, ou, prets, reservation)
	end
end

local function regarder(mode: string)
	local joueurs = file.attente(mode)
	local etat = etats[mode]
	if #joueurs == 0 then
		if etat and not etat.occupe then
			etats[mode] = nil
			desinscrire(mode)
		end
		return
	end
	local demande = file.demande(joueurs[1]) :: Demande
	if os.clock() - demande.depuis < LOCAL_DABORD then
		return
	end
	if not etat then
		etat = { depuis = maintenant() - (os.clock() - demande.depuis), attendus = 0, vus = 0, occupe = false, bots = false, prevenus = false }
		etats[mode] = etat
	end
	if etat.occupe or etat.bots then
		return
	end
	etat.occupe = true
	if inscrire(mode, etat, joueurs) then
		if etat.attendus > 0 then
			if not etat.prevenus then
				etat.prevenus = true
				dire(joueurs, "arrivee")
			end
		else
			etat.prevenus = false
			chercher(mode, etat, file.attente(mode))
		end
	end
	etat.occupe = false
end

-- Le délai est passé : peut-on prendre des bots ? Pas si quelqu'un est déjà en route vers nous.
-- (la réponse demande un aller-retour : on repose la question un peu plus tard)
function Rencontres.pretPourBots(mode: string): boolean
	local etat = etats[mode]
	if not Rencontres.actif() or not etat then
		return true
	elseif etat.bots then
		etats[mode] = nil
		task.spawn(desinscrire, mode)
		return true
	elseif not etat.occupe and etat.attendus == 0 then
		etat.occupe = true
		task.spawn(function()
			etat.bots = fermer(mode, etat)
			etat.occupe = false
		end)
	end
	return false
end

-- Un joueur arrive d'un autre serveur pour un duel : dès que son écran est prêt, il entre dans la file
local function accueillir(joueur: Player, pret: { [Player]: boolean })
	local ok, donnees = pcall(function(): any
		return joueur:GetJoinData()
	end)
	local v = if ok and typeof(donnees) == "table" then donnees.TeleportData else nil
	if typeof(v) ~= "table" or typeof(v.duel) ~= "string" or not Modes.duel[v.duel] or donnees.SourcePlaceId ~= game.PlaceId then
		return
	end
	local fin = os.clock() + RESERVATION - 8
	while joueur.Parent and not (pret[joueur] and Profil.donnees(joueur)) and os.clock() < fin do
		task.wait(0.2)
	end
	if joueur.Parent and Profil.donnees(joueur) then
		file.arriver(joueur, v.duel, v.carte, v.arme)
		if typeof(v.reservation) == "string" and #v.reservation < 60 then
			arrivees[v.reservation] = (arrivees[v.reservation] or 0) + 1
			task.delay(RESERVATION * 3, function()
				arrivees[v.reservation] = nil
			end)
		end
	end
end

function Rencontres.enRoute(joueur: Player): boolean
	return enRoute[joueur] ~= nil
end

function Rencontres.demarrer(f: File)
	file = f
	if not possible then
		return
	end
	local pret: { [Player]: boolean } = {} -- son interface a demandé le profil : elle est chargée
	Remotes.Profil.OnServerEvent:Connect(function(joueur: Player)
		pret[joueur] = true
	end)
	Players.PlayerAdded:Connect(function(joueur: Player)
		accueillir(joueur, pret)
	end)
	for _, j in Players:GetPlayers() do
		task.spawn(accueillir, j, pret)
	end
	Players.PlayerRemoving:Connect(function(joueur: Player)
		pret[joueur] = nil
		enRoute[joueur] = nil
	end)
	TeleportService.TeleportInitFailed:Connect(function(joueur: any)
		rater(joueur)
	end)
	for i, mode in Modes.FILES do
		task.spawn(function()
			task.wait(i * TOUR / #Modes.FILES) -- pas toutes les listes au même instant
			while true do
				if Rencontres.actif() then
					local ok, err = pcall(regarder :: any, mode)
					if not ok then
						warn(`[Hookshot] Recherche de duel : {err}`)
						etats[mode] = nil
					end
				end
				task.wait(TOUR)
			end
		end)
	end
	game:BindToClose(function()
		for mode in etats do
			task.spawn(desinscrire, mode)
		end
	end)
end

return Rencontres
