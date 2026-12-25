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

-- le centre d'entraînement : clair et neutre, quelle que soit la carte de la partie
local ENTRAINEMENT: { [string]: { [string]: any } } = {
	Lighting = {
		Brightness = 2.2, ExposureCompensation = 0.1, Ambient = Color3.fromRGB(112, 120, 138), OutdoorAmbient = Color3.fromRGB(128, 138, 158),
		ColorShift_Top = Color3.new(0, 0, 0), ColorShift_Bottom = Color3.new(0, 0, 0),
	},
	Halo = { Intensity = 0.3, Size = 14, Threshold = 1.8 },
	Couleurs = { Brightness = 0, Contrast = 0.08, Saturation = 0.05, TintColor = Color3.new(1, 1, 1) },
	Brume = { Density = 0.22, Offset = 0.1, Color = Color3.fromRGB(150, 175, 215), Decay = Color3.fromRGB(70, 90, 130), Glare = 0, Haze = 1 },
}

-- QUALITÉ HAUTE : une image plus riche que ce que le serveur demande (matières qui reflètent le ciel, soleil plus franc,
-- ombres plus profondes). L'exposition compense : la carte ne devient pas plus sombre, seulement plus contrastée.
local RICHE: { [string]: { [string]: (any) -> any } } = {
	Lighting = {
		Brightness = function(v) return v * 1.3 end,
		ExposureCompensation = function(v) return v + 0.08 end,
		Ambient = function(v) return v:Lerp(Color3.new(0, 0, 0), 0.12) end,
		OutdoorAmbient = function(v) return v:Lerp(Color3.new(0, 0, 0), 0.08) end,
		EnvironmentDiffuseScale = function() return 0.7 end,
		EnvironmentSpecularScale = function() return 1 end,
	},
	Halo = { Intensity = function(v) return v * 1.5 end, Size = function() return 22 end },
	Couleurs = { Contrast = function(v) return v + 0.06 end, Saturation = function(v) return v + 0.08 end },
	Rayons = { Intensity = function() return 0.08 end },
}

local dansStudio = false
-- la lumière d'une arène de duel : { Lighting = {…}, Couleurs = {…}, Brume = {…}, Ciel = {…} }
local duel: { [string]: { [string]: any } }? = nil
local entrainement = false

local function regler(objet: Instance, nom: string)
	local force = if dansStudio then STUDIO[nom] elseif duel then duel[nom] elseif entrainement then ENTRAINEMENT[nom] else nil
	for attribut, valeur in objet:GetAttributes() do
		local propriete = string.match(attribut, "^Carte_(.+)$")
		if propriete then
			local v: any = valeur
			if force and force[propriete] ~= nil then
				v = force[propriete]
			end
			local riche = if Reglages.niveau() == 0 and not dansStudio and RICHE[nom] then RICHE[nom][propriete] else nil
			if riche then
				v = riche(v)
			end
			if propriete == "ExposureCompensation" then
				v += Reglages.valeurs.luminosite
			elseif nom == "Halo" and propriete == "Intensity" then
				v *= Reglages.valeurs.halo
			end
			-- téléphone et qualité basse : sans halo ni rayons de soleil, qui coûtent cher à un petit appareil
			if propriete == "Intensity" and (nom == "Halo" or nom == "Rayons") and (Reglages.niveau() >= 2 or Reglages.telephone()) then
				v = 0
			end
			(objet :: any)[propriete] = v
		end
	end
end

-- Le calcul de la lumière : le plus beau, ou le plus léger. (Protégé : un vieux Roblox ne connaît pas ces réglages.)
local styleActuel = ""
local function reglerCalcul()
	local style = if Reglages.telephone() or Reglages.niveau() >= 2 then "Soft" else "Realistic"
	if style ~= styleActuel then
		styleActuel = style
		pcall(function()
			local l: any = Lighting
			l.LightingStyle = (Enum :: any).LightingStyle[style]
			l.PrioritizeLightingQuality = style == "Realistic"
		end)
	end
end

local function appliquer()
	reglerCalcul()
	regler(Lighting, "Lighting")
	for _, nom in { "Halo", "Couleurs", "Brume", "Rayons", "Ciel" } do
		local e = Lighting:FindFirstChild(nom)
		if e then
			regler(e, nom)
		end
	end
	-- les nuages de la grande carte n'ont rien à faire au-dessus d'une arène de duel (sauf ceux que Ciel.luau a repeints pour elle)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local nuages = terrain and terrain:FindFirstChildOfClass("Clouds")
	if nuages then
		(nuages :: any).Enabled = (duel == nil or nuages:GetAttribute("Duel") == true) and not Reglages.telephone()
	end
end

-- (Ciel.luau vient de changer les nuages)
function Eclairage.rafraichir()
	appliquer()
end

function Eclairage.studio(oui: boolean)
	if dansStudio ~= oui then
		dansStudio = oui
		appliquer()
	end
end

function Eclairage.entrainement(oui: boolean)
	if entrainement ~= oui then
		entrainement = oui
		appliquer()
	end
end

function Eclairage.duel(config: Instance?)
	duel = nil
	if config then
		local d: { [string]: { [string]: any } } = {}
		for _, groupe in config:GetChildren() do
			d[groupe.Name] = groupe:GetAttributes()
		end
		duel = d
	end
	appliquer()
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
