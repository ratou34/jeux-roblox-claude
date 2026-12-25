--!strict
-- 💌 INVITER DES AMIS RAPPORTE : quand un nouveau joueur arrive grâce à une invitation et finit son premier duel, il reçoit un
-- cadeau, et celui qui l'a invité aussi (Economie.FILLEUL et PARRAIN). Le parrain n'est pas forcément là : son cadeau
-- l'attend dans une petite boîte aux lettres sauvegardée, ouverte à sa prochaine visite.
-- Ce fichier s'occupe aussi des liens de partage qui contiennent un code cadeau (Codes.luau).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)
local Codes = require(script.Parent.Codes)
local Mesures = require(script.Parent.Mesures)
local Profil = require(script.Parent.Profil)

local Parrains = {}

local boites: DataStore? = nil
pcall(function()
	boites = DataStoreService:GetDataStore("HookshotParrains1")
end)

-- Ouvre la boîte aux lettres d'un parrain : combien de ses invités ont joué depuis la dernière fois ?
local function relever(joueur: Player)
	local b, cle = boites, "parrain_" .. joueur.UserId
	if not b or not Profil.sauvable(joueur) then
		return
	end
	local ok, attente = pcall(function(): any
		return b:GetAsync(cle)
	end)
	if not ok or typeof(attente) ~= "number" or attente < 1 then
		return
	end
	local recus = 0
	ok = pcall(function()
		b:UpdateAsync(cle, function(n: any)
			recus = if typeof(n) == "number" then n else 0
			return 0
		end)
	end)
	local d = Profil.donnees(joueur)
	if not ok or not d or recus < 1 then
		return
	end
	local avant = d.stats.filleuls or 0
	d.stats.filleuls = avant + recus
	local payes = math.min(recus, Economie.PARRAIN.maximum - avant) -- (un maximum : personne ne s'invite lui-même cent fois)
	if payes < 1 then
		return
	end
	d.coffres[Economie.PARRAIN.coffre] = (d.coffres[Economie.PARRAIN.coffre] or 0) + payes
	Profil.gagner(joueur, Economie.PARRAIN.eclats * payes, "Ami invité", 0)
	Profil.notifier(joueur, "parrain", "", Economie.PARRAIN.eclats * payes)
	Profil.envoyer(joueur)
end

-- Le nouveau a fini son premier duel : son cadeau, et une lettre pour son parrain
function Parrains.premierDuel(joueur: Player)
	local d = Profil.donnees(joueur)
	local parrain = if d then d.stats.parrain or 0 else 0
	if not d or parrain <= 0 then
		return
	end
	d.stats.parrain = -parrain -- (d'abord : une seule fois)
	Profil.gagner(joueur, Economie.FILLEUL.eclats, "Cadeau d'invitation", 0)
	Mesures.compter(joueur, "Invité : premier duel", 1)
	task.spawn(function()
		local b = boites
		if not b then
			return
		end
		for essai = 1, 3 do
			local ok = pcall(function()
				b:UpdateAsync("parrain_" .. parrain, function(n: any)
					return (if typeof(n) == "number" then n else 0) + 1
				end)
			end)
			if ok then
				local la = Players:GetPlayerByUserId(parrain)
				if la then
					relever(la)
				end
				return
			end
			task.wait(3 * essai)
		end
	end)
end

local function surJoueur(joueur: Player)
	local fin = os.clock() + 60
	while joueur.Parent and not Profil.donnees(joueur) and os.clock() < fin do
		task.wait(0.5)
	end
	local d = Profil.donnees(joueur)
	if not d then
		return
	end
	local ok, arrivee = pcall(function(): any
		return joueur:GetJoinData()
	end)
	if ok and typeof(arrivee) == "table" then
		-- seulement un tout nouveau joueur : on n'invite pas quelqu'un qui connaît déjà le jeu
		local parrain = arrivee.ReferredByPlayerId
		local nouveau = d.stats.premier_jour == Economie.jour(os.time()) and (d.stats.duels or 0) == 0
		if nouveau and not d.stats.parrain and typeof(parrain) == "number" and parrain > 0 and parrain ~= joueur.UserId then
			d.stats.parrain = parrain
			Mesures.compter(joueur, "Invité : arrive", 1)
		end
		if typeof(arrivee.LaunchData) == "string" and arrivee.LaunchData ~= "" then
			Codes.duLien(joueur, arrivee.LaunchData)
		end
	end
	relever(joueur)
end

function Parrains.demarrer()
	Players.PlayerAdded:Connect(surJoueur)
	for _, j in Players:GetPlayers() do
		task.spawn(surJoueur, j)
	end
end

return Parrains
