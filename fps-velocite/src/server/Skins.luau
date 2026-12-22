--!strict
-- 🎨 LES SKINS D'ARMES
-- Le joueur choisit un skin dans le menu SKINS → le serveur vérifie et le note dans un attribut
-- du joueur (« Skin_Pulsar » = « Demon »…). Tout le monde voit alors l'arme avec ce skin.
-- Les choix sont gardés d'une partie à l'autre (DataStore, si le jeu est publié).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Remotes = require(ReplicatedStorage.Shared.Reseau)

local Skins = {}

local magasin: DataStore? = nil
do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore("VelociteSkins")
	end)
	if ok then
		magasin = resultat
	end
end

local derniers: { [Player]: number } = {}
local aSauver: { [Player]: boolean } = {}

local function choix(joueur: Player): { [string]: string }
	local t: { [string]: string } = {}
	for _, nom in Armes.ORDRE do
		local v = joueur:GetAttribute("Skin_" .. nom)
		if typeof(v) == "string" then
			t[nom] = v
		end
	end
	return t
end

local function sauver(joueur: Player)
	local m = magasin
	if not m or not aSauver[joueur] then
		return
	end
	aSauver[joueur] = nil
	local donnees = choix(joueur)
	pcall(function()
		m:SetAsync("j" .. joueur.UserId, donnees)
	end)
end

local function charger(joueur: Player)
	for _, nom in Armes.ORDRE do
		if joueur:GetAttribute("Skin_" .. nom) == nil then
			joueur:SetAttribute("Skin_" .. nom, Assembleur.skinValide(nil))
		end
	end
	local m = magasin
	if not m then
		return
	end
	local ok, donnees = pcall(function()
		return m:GetAsync("j" .. joueur.UserId)
	end)
	if ok and typeof(donnees) == "table" then
		for _, nom in Armes.ORDRE do
			local v = (donnees :: any)[nom]
			if v ~= nil then
				joueur:SetAttribute("Skin_" .. nom, Assembleur.skinValide(v))
			end
		end
	end
end

function Skins.demarrer(rafraichir: (Player, string) -> ())
	Remotes.ChoisirSkin.OnServerEvent:Connect(function(joueur: Player, nomArme: any, idSkin: any)
		if typeof(nomArme) ~= "string" or not Armes.liste[nomArme] then
			return
		end
		local maintenant = os.clock()
		if derniers[joueur] and maintenant - derniers[joueur] < 0.15 then
			return
		end
		derniers[joueur] = maintenant
		local id = Assembleur.skinValide(idSkin)
		if joueur:GetAttribute("Skin_" .. nomArme) == id then
			return
		end
		joueur:SetAttribute("Skin_" .. nomArme, id)
		aSauver[joueur] = true
		rafraichir(joueur, nomArme)
		task.delay(8, sauver, joueur)
	end)
	Players.PlayerAdded:Connect(charger)
	for _, j in Players:GetPlayers() do
		task.spawn(charger, j)
	end
	Players.PlayerRemoving:Connect(function(joueur)
		sauver(joueur)
		derniers[joueur] = nil
		aSauver[joueur] = nil
	end)
	game:BindToClose(function()
		for _, j in Players:GetPlayers() do
			sauver(j)
		end
	end)
end

return Skins
