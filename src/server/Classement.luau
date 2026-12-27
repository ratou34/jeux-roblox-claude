-- 🏆 CLASSEMENT MONDIAL
-- Un grand panneau en face des terrains affiche les 10 labels qui ont gagné
-- le plus d'argent au total, tous serveurs confondus.
-- (Il ne fonctionne qu'une fois le jeu publié, avec l'accès aux API activé.)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local Donnees = require(script.Parent.Donnees)

local NOM_CLASSEMENT = "ClassementLabels_v1"
local NOMBRE_DE_LIGNES = 10
local INTERVALLE_SECONDES = 120

local Classement = {}

local succes, resultat = pcall(function()
	return DataStoreService:GetOrderedDataStore(NOM_CLASSEMENT)
end)
local classement: OrderedDataStore? = if succes then resultat else nil

local nomsEnCache: { [number]: string } = {}

local function nomDuJoueur(userId: number): string
	if nomsEnCache[userId] then
		return nomsEnCache[userId]
	end
	local ok, nom = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local texte = if ok and type(nom) == "string" then nom else "???"
	nomsEnCache[userId] = texte
	return texte
end

local function creerPanneau(): { TextLabel }
	local dossier = Instance.new("Folder")
	dossier.Name = "Classement"
	dossier.Parent = workspace

	local function poser(taille: Vector3, cframe: CFrame, couleur: Color3, matiere: Enum.Material): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.Size = taille
		part.CFrame = cframe
		part.Color = couleur
		part.Material = matiere
		part.Parent = dossier
		return part
	end

	local position = Vector3.new(0, 0, 115)
	poser(Vector3.new(2, 30, 2), CFrame.new(position + Vector3.new(-21, 15, 0)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	poser(Vector3.new(2, 30, 2), CFrame.new(position + Vector3.new(21, 15, 0)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	local panneau = poser(Vector3.new(40, 24, 1), CFrame.new(position + Vector3.new(0, 17, 0)), Color3.fromRGB(28, 18, 48), Enum.Material.SmoothPlastic)

	-- Le panneau regarde vers les terrains (vers -Z) : on écrit sur sa face avant.
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 25
	surface.LightInfluence = 0
	surface.Parent = panneau

	local liste = Instance.new("UIListLayout")
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Padding = UDim.new(0, 4)
	liste.Parent = surface
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 12)
	marge.PaddingLeft = UDim.new(0, 20)
	marge.PaddingRight = UDim.new(0, 20)
	marge.Parent = surface

	local function ligne(texte: string, ordre: number, hauteur: number, couleur: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, hauteur, 0)
		label.BackgroundTransparency = 1
		label.Text = texte
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = couleur
		label.TextXAlignment = if ordre == 0 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		label.LayoutOrder = ordre
		label.Parent = surface
		return label
	end

	ligne("🏆 LES PLUS GROS LABELS", 0, 0.12, Color3.fromRGB(255, 200, 40))
	local lignes = {}
	for rang = 1, NOMBRE_DE_LIGNES do
		table.insert(lignes, ligne("", rang, 0.075, Color3.new(1, 1, 1)))
	end
	lignes[1].Text = "Chargement…"
	return lignes
end

local function enregistrerJoueurs()
	local store = classement
	if not store then
		return
	end
	for _, player in Players:GetPlayers() do
		local profil = Donnees.obtenir(player)
		if profil and profil.totalGagne >= 1 then
			local valeur = math.floor(math.min(profil.totalGagne, 2 ^ 52))
			pcall(function()
				store:SetAsync(tostring(player.UserId), valeur)
			end)
		end
	end
end

local function afficher(lignes: { TextLabel })
	local store = classement
	if not store then
		lignes[1].Text = "Classement disponible une fois le jeu publié."
		return
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, NOMBRE_DE_LIGNES)
	end)
	if not ok or not pages then
		lignes[1].Text = "Classement indisponible pour le moment."
		return
	end
	local entrees = pages:GetCurrentPage()
	local MEDAILLES = { "🥇", "🥈", "🥉" }
	for rang, ligne in lignes do
		local entree = entrees[rang]
		if entree then
			local userId = tonumber(entree.key) or 0
			local medaille = MEDAILLES[rang] or ("#" .. rang)
			ligne.Text = string.format("%s  %s Records — %s", medaille, nomDuJoueur(userId), Format.argent(entree.value))
		else
			ligne.Text = if rang == 1 then "Aucun label pour l'instant !" else ""
		end
	end
end

function Classement.demarrer()
	local lignes = creerPanneau()
	task.spawn(function()
		task.wait(10)
		while true do
			enregistrerJoueurs()
			afficher(lignes)
			task.wait(INTERVALLE_SECONDES)
		end
	end)
end

return Classement
