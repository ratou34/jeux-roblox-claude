--!strict
-- 💡 L'ÉCLAIRAGE VU PAR LE JOUEUR
-- Le serveur règle la lumière de chaque carte et note les valeurs en attributs (« Carte_… »).
-- Ici on y ajoute les réglages du joueur (luminosité, halo), et on met un éclairage neutre dans le
-- studio du menu : la lumière de la carte n'y entre pas.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reglages = require(script.Parent.Reglages)

local Eclairage = {}

local gris = Color3.fromRGB(118, 121, 128)
local STUDIO: { [string]: { [string]: any } } = {
	Lighting = {
		Brightness = 0, ExposureCompensation = 0, Ambient = gris, OutdoorAmbient = gris,
		ColorShift_Top = Color3.new(0, 0, 0), ColorShift_Bottom = Color3.new(0, 0, 0),
		EnvironmentDiffuseScale = 0.1, EnvironmentSpecularScale = 0.35,
	},
	Halo = { Intensity = 0.12, Size = 12, Threshold = 2 },
	Couleurs = { Brightness = 0, Contrast = 0.08, Saturation = 0.05, TintColor = Color3.new(1, 1, 1) },
	Brume = { Density = 0, Glare = 0, Haze = 0 },
	Rayons = { Intensity = 0 },
}

local dansStudio = false

local function regler(objet: Instance, nom: string)
	local studio = STUDIO[nom]
	for attribut, valeur in objet:GetAttributes() do
		local propriete = string.match(attribut, "^Carte_(.+)$")
		if propriete then
			local v: any = valeur
			if dansStudio and studio and studio[propriete] ~= nil then
				v = studio[propriete]
			end
			if propriete == "ExposureCompensation" then
				v += Reglages.valeurs.luminosite
			elseif nom == "Halo" and propriete == "Intensity" then
				v *= Reglages.valeurs.halo
			end
			(objet :: any)[propriete] = v
		end
	end
end

local function appliquer()
	regler(Lighting, "Lighting")
	for nom in STUDIO do
		local e = Lighting:FindFirstChild(nom)
		if e then
			regler(e, nom)
		end
	end
end

function Eclairage.studio(oui: boolean)
	if dansStudio ~= oui then
		dansStudio = oui
		appliquer()
	end
end

Reglages.surChangement(appliquer)
-- nouvelle carte : le serveur vient de changer la lumière
ReplicatedStorage:GetAttributeChangedSignal("Carte"):Connect(function()
	appliquer()
	task.delay(0.5, appliquer)
end)
Lighting.ChildAdded:Connect(function()
	task.defer(appliquer)
end)
appliquer()

return Eclairage
