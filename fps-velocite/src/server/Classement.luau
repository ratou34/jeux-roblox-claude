--!strict
-- 🌍 LE CLASSEMENT MONDIAL DES DUELS : les 15 joueurs qui ont le plus de trophées, cette saison.
-- Il est à part du profil des joueurs : il ne garde que « joueur → trophées ». Sans DataStore (jeu pas publié),
-- il montre les joueurs du serveur. Dans Studio on ne fait que lire, pour ne pas y mettre des essais.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Saisons = require(ReplicatedStorage.Shared.Saisons)
local Profil = require(script.Parent.Profil)

local Classement = {}

local PLACES = 15
local ECRITURE = 60 -- secondes entre deux envois
local LECTURE = 120 -- secondes entre deux lectures

export type Ligne = { id: number, nom: string, trophees: number }

local magasin: OrderedDataStore? = nil
local saison = 0
local aEcrire: { [number]: number } = {} -- joueur → trophées, à envoyer
local noms: { [number]: string } = {}
local mondial: { Ligne } = {}

-- (0 si son profil n'est pas encore passé à cette saison)
local function trophees(joueur: Player): number
	return if joueur:GetAttribute("Saison") == saison then (joueur:GetAttribute("Trophees") :: number?) or 0 else 0
end

-- Chaque saison a son classement : quand elle change, on repart d'un classement vide
local function ouvrir()
	local n = Saisons.numero(os.time())
	if n == saison then
		return
	end
	saison = n
	table.clear(aEcrire)
	table.clear(mondial)
	pcall(function()
		magasin = DataStoreService:GetOrderedDataStore(if n == 1 then "VelociteTrophees" else `VelociteTrophees{n}`)
	end)
end

local function envoyer(id: number)
	local m, valeur = magasin, aEcrire[id]
	if not m or not valeur then
		return
	end
	aEcrire[id] = nil
	local ok = pcall(function()
		m:SetAsync("j" .. id, valeur)
	end)
	if not ok and aEcrire[id] == nil then
		aEcrire[id] = valeur -- on réessaiera au prochain tour
	end
end

local function nomDe(id: number): string
	local joueur = Players:GetPlayerByUserId(id)
	if joueur then
		noms[id] = joueur.DisplayName
	elseif not noms[id] then
		local ok, nom = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "Joueur"
		end
		noms[id] = nom
	end
	return noms[id]
end

local function lire()
	local m = magasin
	if not m then
		return
	end
	local ok, page = pcall(function(): any
		return m:GetSortedAsync(false, PLACES):GetCurrentPage()
	end)
	if not ok or typeof(page) ~= "table" then
		return -- (on garde l'ancien)
	end
	local lignes: { Ligne } = {}
	for _, e in page do
		local id = tonumber(string.sub(tostring(e.key), 2))
		if id and typeof(e.value) == "number" then
			table.insert(lignes, { id = id, nom = nomDe(id), trophees = e.value })
		end
	end
	mondial = lignes
end

-- Le classement lu, avec les trophées du moment pour les joueurs présents
local function publier()
	local lignes: { Ligne } = {}
	local vus: { [number]: boolean } = {}
	for _, joueur in Players:GetPlayers() do
		if trophees(joueur) > 0 then
			vus[joueur.UserId] = true
			table.insert(lignes, { id = joueur.UserId, nom = joueur.DisplayName, trophees = trophees(joueur) })
		end
	end
	for _, l in mondial do
		if not vus[l.id] then
			table.insert(lignes, l)
		end
	end
	table.sort(lignes, function(a: Ligne, b: Ligne): boolean
		return if a.trophees ~= b.trophees then a.trophees > b.trophees else a.id < b.id
	end)
	for i = #lignes, PLACES + 1, -1 do
		lignes[i] = nil
	end
	ReplicatedStorage:SetAttribute("ClassementMondial", magasin ~= nil)
	ReplicatedStorage:SetAttribute("Classement", HttpService:JSONEncode(lignes))
end

function Classement.demarrer()
	ouvrir()
	local ecrire = not RunService:IsStudio()
	local function suivre(joueur: Player)
		local function noter()
			if ecrire and joueur.UserId > 0 and trophees(joueur) > 0 then
				aEcrire[joueur.UserId] = trophees(joueur)
			end
			publier()
		end
		joueur:GetAttributeChangedSignal("Trophees"):Connect(noter)
		if joueur:GetAttribute("Trophees") then
			noter() -- son profil est déjà là
		end
	end
	Players.PlayerAdded:Connect(suivre)
	for _, joueur in Players:GetPlayers() do
		suivre(joueur)
	end
	Profil.avantDepart(function(joueur: Player)
		-- (partir en plein duel vient de lui retirer des trophées : on lit son profil, pas l'attribut)
		local d = Profil.donnees(joueur)
		if ecrire and joueur.UserId > 0 and d and trophees(joueur) > 0 then
			aEcrire[joueur.UserId] = d.stats.trophees or 0
		end
		task.spawn(envoyer, joueur.UserId)
		task.defer(publier)
	end)
	publier()
	task.spawn(function()
		local prochaineLecture = 0
		while true do
			if saison ~= Saisons.numero(os.time()) then
				ouvrir()
				prochaineLecture = 0
			end
			for id in table.clone(aEcrire) do
				envoyer(id)
			end
			if os.clock() >= prochaineLecture then
				prochaineLecture = os.clock() + LECTURE
				lire()
				publier()
			end
			task.wait(ECRITURE)
		end
	end)
end

return Classement
