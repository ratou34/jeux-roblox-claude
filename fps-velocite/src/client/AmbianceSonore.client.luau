--!strict
-- 🌆 LE FOND SONORE DES ARÈNES : la rue, la ville au loin, le vent, la jungle, la lave, la station.
-- Pas de musique : un bruit de fond très bas, plus faible que les pas, pour ne jamais couvrir un adversaire.
-- Rien dans le menu, ni sur téléphone (2 Mo à charger, pour des graves que son haut-parleur ne rend pas).
-- Suit le volume des effets.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local joueur = Players.LocalPlayer

local FONDS: { [string]: { son: string } } = {
	Neon = { son = "ambiance_ville" },
	Toits = { son = "ambiance_toits" },
	Temple = { son = "ambiance_jungle" },
	Glacier = { son = "ambiance_glace" },
	Forge = { son = "ambiance_lave" },
	Orbite = { son = "ambiance_station" },
}
local FONDU = 1.6 -- secondes

type Fond = { boucle: Sons.Boucle, volume: number }
local fonds: { [string]: Fond } = {}

local function themeActuel(): string?
	local regarde = joueur:GetAttribute("Regarde")
	if (Etat.menuOuvert and not regarde) or joueur:GetAttribute("Entrainement") or Sons.etat() ~= "ok" or Reglages.telephone() then
		return nil
	end
	local config: Instance? = Etat.duel
	local duels = ReplicatedStorage:FindFirstChild("Duels")
	if not config and typeof(regarde) == "string" and duels then
		config = duels:FindFirstChild(regarde)
	end
	if config then
		local arene = ArenesDuel.liste[tostring(config:GetAttribute("Carte"))]
		return if arene then arene.theme else nil
	end
	return if joueur.Character then tostring(ReplicatedStorage:GetAttribute("Carte") or "") else nil
end

-- L'eau des cascades : un son posé dans le bassin, qu'on n'entend que de près
local EAU_LOIN = 60
local eaux: { [Instance]: Sons.Boucle } = {}
local function majEaux(actif: boolean)
	for bassin, b in eaux do
		if not actif or not bassin:IsDescendantOf(workspace) then
			b:arreter()
			eaux[bassin] = nil
		end
	end
	if actif then
		for _, bassin in CollectionService:GetTagged("SonEau") do
			local pres = bassin:IsA("BasePart") and bassin:IsDescendantOf(workspace) and (bassin.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < EAU_LOIN
			if pres and not eaux[bassin] then
				eaux[bassin] = Sons.boucle("ambiance_eau", bassin, { portee = EAU_LOIN })
			end
			local b = eaux[bassin]
			if b then
				b:volume(if pres then 1 else 0)
			end
		end
	end
end

local theme: string? = nil
local prochain = 0
RunService.Heartbeat:Connect(function(dt: number)
	local t = os.clock()
	if t >= prochain then
		prochain = t + 0.4
		theme = themeActuel()
		majEaux(theme == "Temple")
		if theme and FONDS[theme] and not fonds[theme] then
			fonds[theme] = { boucle = Sons.boucle(FONDS[theme].son), volume = 0 }
		end
	end
	for nom, f in fonds do
		local but = if nom == theme then 1 else 0
		if f.volume ~= but then
			local pas = dt / FONDU
			f.volume = if but > f.volume then math.min(but, f.volume + pas) else math.max(but, f.volume - pas)
			f.boucle:volume(f.volume)
			if f.volume == 0 then
				f.boucle:arreter()
				fonds[nom] = nil
			end
		end
	end
end)
