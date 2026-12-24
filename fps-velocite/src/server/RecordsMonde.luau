--!strict
-- 🌍 LES RECORDS DU MONDE des parcours et du stand de tir : le meilleur joueur de chacun, tous serveurs confondus.
-- On ne garde que « joueur → son meilleur résultat », à part de son profil. Sans DataStore (jeu pas publié), l'écran montre
-- le record du serveur. Dans Studio on ne fait que lire, pour ne pas y mettre des essais.
-- Les attributs RecordTemps_<id> et RecordNom_<id> de ReplicatedStorage portent le meilleur connu.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Parcours = require(ReplicatedStorage.Shared.Parcours)

local RecordsMonde = {}

local LECTURE = 180 -- secondes entre deux lectures

local magasins: { [string]: OrderedDataStore } = {}
local lus: { [string]: boolean } = {} -- ceux que Roblox nous a donnés au moins une fois
local envoyes: { [Player]: { [string]: number } } = {}

-- au stand on compte des cibles (le plus possible) ; ailleurs des millièmes de seconde (le moins possible)
local function croissant(id: string): boolean
	return id ~= Parcours.STAND.id
end

local function mieux(id: string, a: number, b: number): boolean
	return if croissant(id) then a < b else a > b
end

-- Un résultat (secondes ou cibles) : est-ce le meilleur connu ? Si oui, il s'affiche partout
function RecordsMonde.proposer(id: string, valeur: number, nom: string): boolean
	local meilleur = ReplicatedStorage:GetAttribute("RecordTemps_" .. id)
	if valeur <= 0 or (typeof(meilleur) == "number" and not mieux(id, valeur, meilleur)) then
		return false
	end
	ReplicatedStorage:SetAttribute("RecordNom_" .. id, nom)
	ReplicatedStorage:SetAttribute("RecordTemps_" .. id, valeur)
	return true
end

-- Connaît-on le record du monde de ce parcours ? (sinon on ne crie pas victoire)
function RecordsMonde.connu(id: string): boolean
	return lus[id] == true
end

-- Le meilleur résultat d'un joueur, en entier (millièmes ou cibles), pour les autres serveurs
function RecordsMonde.envoyer(joueur: Player, id: string, entier: number)
	local m = magasins[id]
	local deja = envoyes[joueur] or {}
	envoyes[joueur] = deja
	if not m or RunService:IsStudio() or joueur.UserId <= 0 or entier <= 0 or deja[id] == entier then
		return
	end
	deja[id] = entier
	task.spawn(function()
		local ok = pcall(function()
			m:UpdateAsync("j" .. joueur.UserId, function(garde: any)
				-- (rien à écrire si son ancien résultat est meilleur)
				return if typeof(garde) == "number" and not mieux(id, entier, garde) then nil :: any else entier
			end)
		end)
		if not ok and envoyes[joueur] then
			envoyes[joueur][id] = nil -- à la prochaine arrivée
		end
	end)
end

local function lire(id: string, m: OrderedDataStore)
	local ok, page = pcall(function(): any
		return m:GetSortedAsync(croissant(id), 1):GetCurrentPage()
	end)
	local premier = if ok and typeof(page) == "table" then page[1] else nil
	if not ok or (premier and typeof(premier.value) ~= "number") then
		return
	end
	if premier then
		local qui = tonumber(string.sub(tostring(premier.key), 2))
		local nomOk, nom = pcall(function()
			return Players:GetNameFromUserIdAsync(qui :: number)
		end)
		RecordsMonde.proposer(id, if croissant(id) then premier.value / 1000 else premier.value, if nomOk then nom else "Joueur")
	end
	lus[id] = true
	ReplicatedStorage:SetAttribute("RecordsMonde", true)
end

function RecordsMonde.demarrer()
	local ids = { Parcours.STAND.id }
	for _, d in Parcours.liste do
		table.insert(ids, d.id)
	end
	for _, id in ids do
		pcall(function()
			magasins[id] = DataStoreService:GetOrderedDataStore("HookshotRecords_" .. id)
		end)
	end
	Players.PlayerRemoving:Connect(function(joueur: Player)
		envoyes[joueur] = nil
	end)
	task.spawn(function()
		while next(magasins) do
			for id, m in magasins do
				lire(id, m)
				task.wait(1)
			end
			task.wait(LECTURE)
		end
	end)
end

return RecordsMonde
