-- 🏆 CLASSEMENT MONDIAL
-- Un grand panneau en face des terrains affiche les 10 labels qui ont gagné
-- le plus d'argent au total, tous serveurs confondus.
-- (Il ne fonctionne qu'une fois le jeu publié, avec l'accès aux API activé.)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local Donnees = require(script.Parent.Donnees)

local NOM_CLASSEMENT = "ClassementLabels_v2"
-- Un classement Roblox ne garde que des nombres entiers (pas trop grands). On y range donc
-- le logarithme du total gagné, avec beaucoup de précision : l'ordre reste le même, et même
-- les fortunes gigantesques de fin de jeu ne sont jamais coupées.
local PRECISION = 1e12
local function encoder(total: number): number
	return math.floor(math.log10(math.max(total, 1)) * PRECISION)
end
local function decoder(valeur: number): number
	return 10 ^ (valeur / PRECISION)
end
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
	if ok and type(nom) == "string" then
		nomsEnCache[userId] = nom
		return nom
	end
	-- En cas d'erreur passagère, on ne garde pas « ??? » : on réessaiera la prochaine fois.
	return "???"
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
	-- Un cadre lumineux doré autour du panneau, et un trophée au sommet.
	local dore = Color3.fromRGB(255, 200, 40)
	poser(Vector3.new(41, 0.6, 1.2), CFrame.new(position + Vector3.new(0, 29.2, 0)), dore, Enum.Material.Neon)
	poser(Vector3.new(41, 0.6, 1.2), CFrame.new(position + Vector3.new(0, 4.8, 0)), dore, Enum.Material.Neon)
	poser(Vector3.new(0.6, 24.4, 1.2), CFrame.new(position + Vector3.new(-20.2, 17, 0)), dore, Enum.Material.Neon)
	poser(Vector3.new(0.6, 24.4, 1.2), CFrame.new(position + Vector3.new(20.2, 17, 0)), dore, Enum.Material.Neon)
	poser(Vector3.new(3, 1, 3), CFrame.new(position + Vector3.new(0, 30, 0)), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	poser(Vector3.new(0.8, 2, 0.8), CFrame.new(position + Vector3.new(0, 31.5, 0)), dore, Enum.Material.Metal)
	local coupe = poser(Vector3.new(3, 3, 3), CFrame.new(position + Vector3.new(0, 33.8, 0)), dore, Enum.Material.Metal)
	coupe.Shape = Enum.PartType.Ball
	local lumiere = Instance.new("PointLight")
	lumiere.Range = 20
	lumiere.Brightness = 2
	lumiere.Color = dore
	lumiere:AddTag("LumiereNuit")
	lumiere.Parent = coupe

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

-- Enregistre le score d'un joueur. On garde toujours le plus grand des deux :
-- si sa sauvegarde n'a pas pu être chargée (panne de Roblox), il joue avec un profil
-- tout neuf, et son vrai record ne doit pas être écrasé par un petit nombre.
function Classement.enregistrer(player: Player)
	local store = classement
	local profil = Donnees.obtenir(player)
	if not store or not profil or profil.totalGagne < 1 then
		return
	end
	local valeur = encoder(profil.totalGagne)
	pcall(function()
		store:UpdateAsync(tostring(player.UserId), function(ancien)
			if type(ancien) == "number" and ancien >= valeur then
				return nil -- Rien à changer.
			end
			return valeur
		end)
	end)
end

local function enregistrerJoueurs()
	for _, player in Players:GetPlayers() do
		task.spawn(Classement.enregistrer, player)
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
	local COULEURS_PODIUM = { Color3.fromRGB(255, 215, 80), Color3.fromRGB(220, 225, 235), Color3.fromRGB(230, 160, 100) }
	for rang, ligne in lignes do
		local entree = entrees[rang]
		if entree then
			local userId = tonumber(entree.key) or 0
			local medaille = MEDAILLES[rang] or ("#" .. rang)
			ligne.Text = string.format("%s  %s Records — %s", medaille, nomDuJoueur(userId), Format.argent(math.round(decoder(entree.value))))
			-- Or, argent et bronze pour le podium.
			ligne.TextColor3 = COULEURS_PODIUM[rang] or Color3.new(1, 1, 1)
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
