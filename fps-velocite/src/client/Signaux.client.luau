--!strict
-- 📍 SIGNALER, EN 2V2 : F (ou le stick droit de la manette, ou le bouton du téléphone) montre à son coéquipier
-- l'ennemi qu'on a dans le viseur, ou l'endroit qu'on regarde. Le repère reste quatre secondes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Etat = require(script.Parent.Etat)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local DUREE = 4
local ANGLE = math.rad(6) -- un ennemi aussi près du viseur est celui qu'on veut montrer
local PORTEE = 450
local TAILLE = 46

type Repere = { panneau: BillboardGui, point: Attachment, texte: TextLabel, dessin: Icones.Icone, losange: Frame, position: Vector3, fin: number }
local reperes: { [Player]: Repere } = {} -- un seul par joueur : le nouveau remplace l'ancien

local function possible(): boolean
	local duel = Etat.duel
	return duel ~= nil and duel:GetAttribute("Mode") == "2V2" and duel:GetAttribute("Etat") == "EnCours" and not Etat.menuOuvert
end

local function enlever(j: Player)
	local r = reperes[j]
	if r then
		r.panneau:Destroy()
		r.point:Destroy()
		reperes[j] = nil
	end
end

local function poser(j: Player, position: Vector3, ennemi: boolean)
	enlever(j)
	local couleur = if ennemi then UI.ROUGE else UI.BLEU
	local point = Instance.new("Attachment")
	point.Name = "Repere"
	point.Parent = workspace.Terrain
	point.WorldPosition = position + Vector3.new(0, 2.5, 0)
	local panneau = Instance.new("BillboardGui")
	panneau.Name = "Repere"
	panneau.Adornee = point
	panneau.AlwaysOnTop = true
	panneau.LightInfluence = 0
	panneau.ClipsDescendants = false
	panneau.Size = UDim2.fromOffset(200, 80)
	panneau.Parent = joueur:WaitForChild("PlayerGui")
	local losange = UI.cadre({ Size = UDim2.fromOffset(TAILLE * 0.7, TAILLE * 0.7), Position = UDim2.new(0.5, 0, 0, TAILLE / 2), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundColor3 = couleur, BackgroundTransparency = 0.1 }, panneau)
	UI.arrondi(losange, 4)
	local dessin = Icones.creer(panneau, if ennemi then "tir" else "arsenal", 22, UI.BLANC, { Position = UDim2.new(0.5, 0, 0, TAILLE / 2), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
	local texte = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, TAILLE + 4), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center }, panneau))
	reperes[j] = { panneau = panneau, point = point, texte = texte, dessin = dessin, losange = losange, position = position, fin = os.clock() + DUREE }
end

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Exclude

local function signaler()
	if not possible() then
		return
	end
	local vue = Etat.regard or camera.CFrame
	local corps: { Instance } = {}
	local ennemis: { [Instance]: Model } = {}
	for _, c in Combattants.autour(joueur) do
		local perso = Combattants.personnage(c)
		if perso then
			table.insert(corps, perso)
			local hum = perso:FindFirstChildOfClass("Humanoid")
			if c ~= joueur and not Combattants.allies(joueur, c) and hum and hum.Health > 0 then
				ennemis[c] = perso
			end
		end
	end
	filtre.FilterDescendantsInstances = corps
	-- l'ennemi le plus près du viseur, s'il est visible
	local choisi: Instance?, meilleur = nil, math.huge
	for c, perso in ennemis do
		local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then
			local vers = racine.Position + Vector3.new(0, 1, 0) - vue.Position
			local angle = math.acos(math.clamp(vers.Unit:Dot(vue.LookVector), -1, 1))
			-- de près, un corps occupe bien plus que ANGLE : on compte aussi sa taille
			local ecart = angle / math.max(ANGLE, math.atan2(2.8, vers.Magnitude))
			-- deux ennemis sous le viseur : le plus proche des deux
			local note = (if ecart < 0.6 then 0 else ecart) + vers.Magnitude / PORTEE * 0.5
			if ecart < 1 and note < meilleur and vers.Magnitude < PORTEE and not workspace:Raycast(vue.Position, vers, filtre) then
				choisi, meilleur = c, note
			end
		end
	end
	if choisi then
		Remotes.Signal:FireServer(choisi)
		return
	end
	local sol = workspace:Raycast(vue.Position, vue.LookVector * PORTEE, filtre)
	if sol then
		Remotes.Signal:FireServer(sol.Position)
	end
end

Etat.commandes.Signaler = function(debut: boolean)
	if debut then
		signaler()
	end
end
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if not pris and (e.KeyCode == Enum.KeyCode.F or e.KeyCode == Enum.KeyCode.ButtonR3) then
		signaler()
	end
end)

Remotes.Signal.OnClientEvent:Connect(function(de: any, position: any, ennemi: any)
	if typeof(de) == "Instance" and (de :: Instance):IsA("Player") and typeof(position) == "Vector3" then
		poser(de :: Player, position, ennemi == true)
		Sons.jouer(if ennemi then "serie" else "menu_clic", { groupe = "Interface", volume = 0.7 })
	end
end)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for j, r in reperes do
		local reste = r.fin - t
		if reste <= 0 or not Etat.duel or Etat.fige then
			enlever(j)
			continue
		end
		r.texte.Text = `{math.floor((r.position - camera.CFrame.Position).Magnitude / 3 + 0.5)} m`
		if reste < 0.5 then
			local part = 1 - reste * 2
			r.losange.BackgroundTransparency = part
			r.texte.TextTransparency = part
			r.dessin:transparence(part)
		end
	end
end)
