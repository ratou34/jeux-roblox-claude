-- 👉 LA FLÈCHE GUIDE
-- Un rayon lumineux relie le joueur au bouton du prochain bâtiment
-- quand il a assez d'argent pour l'acheter. Très utile pour les nouveaux joueurs !

local Players = game:GetService("Players")

local joueur = Players.LocalPlayer

local DISTANCE_MINIMUM = 10 -- Plus près que ça, on cache le rayon.

-- Le rayon est accroché au joueur et au bouton. Quand l'un des deux disparaît
-- (réapparition, bouton acheté), le rayon est détruit avec lui : on le recrée.
local depart: Attachment? = nil
local arrivee: Attachment? = nil
local rayon: Beam? = nil

local function supprimerRayon()
	for _, objet in { rayon, depart, arrivee } :: { Instance? } do
		if objet then
			objet:Destroy()
		end
	end
	rayon, depart, arrivee = nil, nil, nil
end

local function creerRayon(racine: BasePart, bouton: BasePart)
	supprimerRayon()
	local nouveauDepart = Instance.new("Attachment")
	nouveauDepart.Name = "DepartGuide"
	nouveauDepart.Parent = racine
	local nouvelleArrivee = Instance.new("Attachment")
	nouvelleArrivee.Name = "ArriveeGuide"
	nouvelleArrivee.Parent = bouton

	local nouveauRayon = Instance.new("Beam")
	nouveauRayon.Name = "RayonGuide"
	nouveauRayon.Attachment0 = nouveauDepart
	nouveauRayon.Attachment1 = nouvelleArrivee
	nouveauRayon.Color = ColorSequence.new(Color3.fromRGB(120, 255, 140), Color3.fromRGB(255, 255, 255))
	nouveauRayon.Transparency = NumberSequence.new(0.2, 0.6)
	nouveauRayon.Width0 = 0.6
	nouveauRayon.Width1 = 1.4
	nouveauRayon.LightEmission = 1
	nouveauRayon.FaceCamera = true
	nouveauRayon.CurveSize0 = 6
	nouveauRayon.CurveSize1 = -2
	nouveauRayon.Segments = 20
	nouveauRayon.Parent = racine

	depart, arrivee, rayon = nouveauDepart, nouvelleArrivee, nouveauRayon
end

-- Cherche le bouton du prochain bâtiment sur le terrain du joueur.
local function trouverBouton(): BasePart?
	local index = joueur:GetAttribute("Terrain")
	if type(index) ~= "number" then
		return nil
	end
	local terrain = workspace:FindFirstChild("Terrain" .. index)
	local boutons = terrain and terrain:FindFirstChild("Boutons")
	if not boutons then
		return nil
	end
	for _, enfant in boutons:GetChildren() do
		if enfant:IsA("BasePart") and string.sub(enfant.Name, 1, 7) == "Bouton_" then
			return enfant
		end
	end
	return nil
end

while true do
	task.wait(0.25)
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
	local bouton = trouverBouton()
	local argent = joueur:GetAttribute("Argent")
	local prix = bouton and bouton:GetAttribute("Prix")

	if
		joueur:GetAttribute("OptionGuide") ~= false
		and racine
		and racine:IsA("BasePart")
		and bouton
		and type(argent) == "number"
		and type(prix) == "number"
		and argent >= prix
		and (racine.Position - bouton.Position).Magnitude > DISTANCE_MINIMUM
	then
		if not rayon or not depart or not arrivee or depart.Parent ~= racine or arrivee.Parent ~= bouton then
			creerRayon(racine, bouton)
		end
		if arrivee then
			-- Le bouton est un cylindre couché : on place l'arrivée en coordonnées du monde.
			arrivee.WorldPosition = bouton.Position + Vector3.new(0, 2, 0)
		end
	elseif rayon then
		supprimerRayon()
	end
end
