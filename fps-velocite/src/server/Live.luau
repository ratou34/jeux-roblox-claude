--!strict
-- 🔴 LE MODE LIVE : le créateur du jeu l'allume lui-même (menu, onglet JOUEURS) quand il est en direct.
-- Tant qu'il est allumé, les joueurs des autres serveurs voient une carte pour venir sur le sien, s'il reste de la place.
-- Éteint au départ, et dès qu'il quitte le jeu : personne d'autre ne peut l'allumer.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Remotes = require(ReplicatedStorage.Shared.Reseau)

local Live = {}

type Fiche = { serveur: string, nom: string, places: number }

local ECRIRE = 15 -- secondes entre deux nouvelles du serveur du créateur
local LIRE = 25 -- et entre deux regards des autres serveurs
local DUREE = 50 -- une fiche oubliée (serveur planté) disparaît toute seule
local CLE = "createur"

local ICI = game.JobId
local possible = not RunService:IsStudio() and typeof(ICI) == "string" and ICI ~= "" and game.PrivateServerId == ""
local createur: Player? = nil -- celui qui est en live ici
local ailleurs: Fiche? = nil
local dernier: { [Player]: number } = {}

local function liste(): any
	return MemoryStoreService:GetSortedMap("Live")
end

-- Ce que les écrans de ce serveur doivent savoir
local function montrer(fiche: Fiche?)
	ailleurs = fiche
	ReplicatedStorage:SetAttribute("LivePlaces", if fiche then fiche.places else nil)
	ReplicatedStorage:SetAttribute("LiveNom", if fiche then fiche.nom else nil)
end

local function publier()
	local qui = createur
	if not qui then
		return
	end
	local fiche: Fiche = { serveur = ICI, nom = qui.DisplayName, places = math.max(0, Players.MaxPlayers - #Players:GetPlayers()) }
	pcall(function()
		liste():UpdateAsync(CLE, function(): (any, any)
			return fiche, 0
		end, DUREE)
	end)
	if createur == nil then -- éteint pendant l'envoi
		pcall(function()
			liste():RemoveAsync(CLE)
		end)
	end
end

local function lire()
	local fiche: any = nil
	local ok = pcall(function()
		local premiere = liste():GetRangeAsync(Enum.SortDirection.Ascending, 1)[1]
		fiche = if premiere then premiere.value else nil
	end)
	local bonne = ok and typeof(fiche) == "table" and typeof(fiche.serveur) == "string" and fiche.serveur ~= ICI and typeof(fiche.nom) == "string"
	montrer(if bonne and not createur then { serveur = fiche.serveur, nom = fiche.nom, places = tonumber(fiche.places) or 0 } else nil)
end

local function regler(joueur: Player, oui: boolean)
	if oui then
		createur = joueur
		joueur:SetAttribute("Live", true)
		ReplicatedStorage:SetAttribute("ServeurLive", true) -- (Rencontres.luau : on ne l'emmène pas loin de ses invités)
		montrer(nil)
		publier()
	elseif createur == joueur then
		createur = nil
		joueur:SetAttribute("Live", nil)
		ReplicatedStorage:SetAttribute("ServeurLive", nil)
		pcall(function()
			liste():RemoveAsync(CLE)
		end)
	end
end

local function rejoindre(joueur: Player)
	local fiche = ailleurs
	if not fiche then
		Remotes.Live:FireClient(joueur, "fini")
		return
	elseif fiche.places <= 0 then
		Remotes.Live:FireClient(joueur, "plein")
		return
	end
	fiche.places -= 1 -- (en attendant de ses nouvelles)
	ReplicatedStorage:SetAttribute("LivePlaces", fiche.places)
	Remotes.Live:FireClient(joueur, "depart", fiche.nom)
	joueur:SetAttribute("VaAuLive", true)
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = fiche.serveur
	options:SetTeleportData({ live = true })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { joueur }, options)
	end)
	if not ok then
		warn(`[Hookshot] Départ vers le live raté : {err}`)
		joueur:SetAttribute("VaAuLive", nil)
		Remotes.Live:FireClient(joueur, "rate")
	end
end

function Live.demarrer()
	Remotes.Live.OnServerEvent:Connect(function(joueur: Player, quoi: any, oui: any)
		if os.clock() - (dernier[joueur] or -10) < 1.5 then
			return
		end
		dernier[joueur] = os.clock()
		if quoi == "mode" and joueur:GetAttribute("Createur") == true then
			if possible then
				regler(joueur, oui == true)
			else
				Remotes.Live:FireClient(joueur, "impossible")
			end
		elseif quoi == "rejoindre" and possible and not joueur:GetAttribute("Duel") and not joueur:GetAttribute("VaAuLive") then
			rejoindre(joueur)
		end
	end)
	Players.PlayerRemoving:Connect(function(joueur: Player)
		dernier[joueur] = nil
		regler(joueur, false)
	end)
	if not possible then
		return
	end
	TeleportService.TeleportInitFailed:Connect(function(joueur: any)
		if joueur:GetAttribute("VaAuLive") then
			joueur:SetAttribute("VaAuLive", nil)
			Remotes.Live:FireClient(joueur, "rate")
		end
	end)
	task.spawn(function()
		task.wait(2)
		while true do
			if createur then
				publier()
				task.wait(ECRIRE)
			else
				lire()
				task.wait(LIRE)
			end
		end
	end)
	game:BindToClose(function()
		if createur then
			pcall(function()
				liste():RemoveAsync(CLE)
			end)
		end
	end)
end

return Live
