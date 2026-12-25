--!strict
-- 🧭 OÙ EST MON ADVERSAIRE ? Un débutant le perd de vue et tourne en rond. Dans ses premiers duels contre un bot
-- (attribut « Debut » du duel, écrit par le serveur), dès qu'il ne le voit plus :
--   • hors de l'écran : une flèche autour du viseur montre de quel côté tourner, avec la distance ;
--   • devant lui, mais derrière un mur : un petit losange, à sa place.
-- Rien quand il le voit, rien contre de vrais joueurs, et plus rien une fois les premiers duels passés.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Etat = require(script.Parent.Etat)
local UI = require(script.Parent.UI)

local joueur: Instance = Players.LocalPlayer
local camera = workspace.CurrentCamera
local MILIEU, CENTRE = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center

local ATTENTE = 0.6 -- secondes sans le voir avant d'aider
local RAYON = 205 -- la flèche tourne à cette distance du viseur (au-delà des arcs de dégâts)
local BORD = 0.06 -- trop près du bord de l'écran, c'est comme s'il n'y était pas

local gui, racine = UI.ecran("Boussole", 3)
gui.Enabled = false

-- la flèche : deux traits nets qui se rejoignent, et une ombre dessous pour la lire sur tous les décors
local fleche = UI.boite({ Size = UDim2.fromOffset(60, 60), AnchorPoint = MILIEU }, racine)
local traits: { Frame } = {}
for _, couche in { { 2, UI.FOND }, { 0, UI.BLANC } } :: { { any } } do
	for _, cote in { -1, 1 } do
		local trait = UI.cadre({ Size = UDim2.fromOffset(34 + couche[1] * 2, 7 + couche[1] * 2), Position = UDim2.new(0.5, cote * 12, 0.5, 0), AnchorPoint = MILIEU, Rotation = cote * 40, BackgroundColor3 = couche[2] }, fleche)
		if couche[1] == 0 then
			table.insert(traits, trait)
		end
	end
end
local losange = UI.cadre({ Size = UDim2.fromOffset(13, 13), AnchorPoint = MILIEU, Rotation = 45, BackgroundColor3 = UI.BLANC }, racine)
UI.contour(losange, UI.FOND, 0.2, 2)
local distance = UI.ombre(UI.texte({ Size = UDim2.fromOffset(180, 24), AnchorPoint = MILIEU, TextSize = 20, TextXAlignment = CENTRE }, racine))

local murs = RaycastParams.new()
murs.FilterType = Enum.RaycastFilterType.Include

-- Le bot d'en face, encore debout
local function adversaire(): BasePart?
	for _, c in Combattants.autour(joueur) do
		if c ~= joueur and not Combattants.allies(joueur, c) then
			local corps = Combattants.personnage(c)
			local h = corps and corps:FindFirstChildOfClass("Humanoid")
			local r = corps and corps:FindFirstChild("HumanoidRootPart")
			if h and h.Health > 0 and r and r:IsA("BasePart") then
				return r
			end
		end
	end
	return nil
end

local vuA, prochain, angle = 0, 0, 0
local aLecran, cache = false, false
RunService.RenderStepped:Connect(function(dt: number)
	local duel = Etat.duel
	local corps = (joueur :: Player).Character
	local h = corps and corps:FindFirstChildOfClass("Humanoid")
	local actif = duel ~= nil and duel:GetAttribute("Debut") ~= nil and duel:GetAttribute("Etat") == "EnCours" and not Etat.menuOuvert and not Etat.hudCache and h ~= nil and h.Health > 0
	local cible = if actif then adversaire() else nil
	local t = os.clock()
	if not duel or not cible then
		vuA = t
		gui.Enabled = false
		return
	end
	local vers = camera.CFrame:PointToObjectSpace(cible.Position)
	-- est-il à l'écran, et sans mur entre nous ? (dix fois par seconde suffisent)
	local taille = camera.ViewportSize
	local haut = math.tan(math.rad(camera.FieldOfView / 2))
	local large = haut * taille.X / math.max(1, taille.Y)
	local x, y = 0, 0
	if vers.Z < -1 then
		x, y = vers.X / -vers.Z / large, vers.Y / -vers.Z / haut
	end
	if t >= prochain then
		prochain = t + 0.1
		aLecran = vers.Z < -1 and math.abs(x) < 1 - BORD and math.abs(y) < 1 - BORD
		murs.FilterDescendantsInstances = Lieux.solides()
		local oeil = camera.CFrame.Position
		cache = workspace:Raycast(oeil, cible.Position - oeil, murs) ~= nil and workspace:Raycast(oeil, cible.Position + Vector3.new(0, 1.8, 0) - oeil, murs) ~= nil
		if aLecran and not cache then
			vuA = t
		end
	end
	local depuis = t - vuA
	gui.Enabled = depuis > ATTENTE
	if depuis <= ATTENTE then
		return
	end
	local arene = ArenesDuel.liste[tostring(duel:GetAttribute("Carte"))]
	local couleur = if arene then arene.contour else UI.ROUGE
	local visible = math.clamp((depuis - ATTENTE) / 0.25, 0, 1) -- elle arrive en douceur
	fleche.Visible, losange.Visible = not aLecran, aLecran
	distance.Text = `{math.floor(vers.Magnitude / 3 + 0.5)} m`
	distance.TextTransparency = 1 - visible
	if aLecran then
		local ou = UDim2.fromScale(0.5 + x / 2, 0.5 - y / 2)
		losange.Position = ou
		losange.BackgroundColor3 = couleur
		losange.BackgroundTransparency = 1 - 0.85 * visible
		distance.Position = ou + UDim2.fromOffset(0, 24)
	else
		-- le côté où tourner : devant = en haut, à droite = à droite, derrière = en bas
		local voulu = math.atan2(vers.X, -vers.Z)
		if vers.Z < -1 and math.abs(x) < 1 - BORD then
			voulu = if y > 0 then 0 else math.pi -- en face, mais plus haut ou plus bas que l'écran
		end
		local ecart = (voulu - angle + math.pi) % (2 * math.pi) - math.pi
		angle = (angle + ecart * (if visible < 0.1 then 1 else math.min(1, dt * 18)) + math.pi) % (2 * math.pi) - math.pi
		local rayon = RAYON + 7 * math.sin(t * 6)
		fleche.Position = UDim2.new(0.5, math.sin(angle) * rayon, 0.5, -math.cos(angle) * rayon)
		fleche.Rotation = math.deg(angle)
		for _, trait in traits do
			trait.BackgroundColor3 = couleur
			trait.BackgroundTransparency = 1 - visible
		end
		distance.Position = UDim2.new(0.5, math.sin(angle) * (rayon - 42), 0.5, -math.cos(angle) * (rayon - 42))
	end
end)
