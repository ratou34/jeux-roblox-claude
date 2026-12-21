--!strict
-- 🔫 LES ARMES (côté joueur)
--   Clic gauche  tirer          Clic droit  viser / lunette
--   1 2 3 4      changer d'arme Molette     arme suivante / précédente
--   R            recharger
--
-- L'arme et les bras visibles à l'écran sont les modèles Blender (vue à la première personne).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Effets = require(script.Parent.EffetsVisuels)
local Etat = require(script.Parent.Etat)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Position de l'arme par rapport à la caméra (réglée avec des rendus Blender de la vue FPS)
local POSITION_HANCHE = CFrame.new(0.7, -1.0, -1.7) * CFrame.Angles(math.rad(4), math.rad(3), 0)
local DISTANCE_VISEUR = 1.15 -- en visant, le viseur de l'arme est à cette distance de l'œil

type Vue = {
	modele: Model,
	arme: Model,
	brasDroit: Model,
	brasGauche: Model,
	mainGauche: Vector3,
	bouche: Vector3,
	visee: CFrame,
}

local vue: Vue? = nil
local armeActuelle = Armes.PAR_DEFAUT
local pretA = 0
local tirEnfonce = false
local tirDemande = false
local jetonRecharge = 0
local perso: Model? = nil

-- animation de l'arme
local reculAngle = 0
local reculRecul = 0
local balancement = Vector2.zero
local tempsPas = 0
local progressionVisee = 0
local apparition = 0

for nom, arme in Armes.liste do
	Etat.munitions[nom] = arme.chargeur
end

local function arme(): Armes.Arme
	return Armes.liste[armeActuelle]
end

local function vivant(): boolean
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

--------------------------------------------------------------------------------
-- Vue à la première personne
--------------------------------------------------------------------------------

local function construireVue(nom: string)
	if vue then
		vue.modele:Destroy()
		vue = nil
	end
	local modele = Instance.new("Model")
	modele.Name = "VueArme"
	local a = Assembleur.construire(nom, { ancre = true, collisions = false })
	local bd = Assembleur.construire("BrasDroit", { ancre = true, collisions = false })
	local bg = Assembleur.construire("BrasGauche", { ancre = true, collisions = false })
	for _, m in { a, bd, bg } do
		for _, part in m:GetDescendants() do
			if part:IsA("BasePart") then
				part.CastShadow = false
				part.CanQuery = false
				part.CanCollide = false
			end
		end
		m.Parent = modele
	end
	modele.Parent = camera
	local viseur = Assembleur.point(nom, "Viseur") or Vector3.new(0, 0.6, -0.3)
	vue = {
		modele = modele,
		arme = a,
		brasDroit = bd,
		brasGauche = bg,
		mainGauche = Assembleur.point(nom, "MainGauche") or Vector3.new(0, 0, -1.2),
		bouche = Assembleur.point(nom, "Bouche") or Vector3.new(0, 0.3, -2.4),
		visee = CFrame.new(0, -viseur.Y, -DISTANCE_VISEUR - viseur.Z),
	}
	apparition = 1
end

local function positionBouche(): Vector3
	local v = vue
	if v then
		return (v.arme:GetPivot() * CFrame.new(v.bouche)).Position
	end
	return camera.CFrame.Position + camera.CFrame.LookVector * 2
end

--------------------------------------------------------------------------------
-- Rechargement et changement d'arme
--------------------------------------------------------------------------------

local function recharger()
	local a = arme()
	if Etat.enRecharge or Etat.munitions[a.nom] >= a.chargeur or not vivant() then
		return
	end
	Etat.enRecharge = true
	Etat.debutRecharge = os.clock()
	Etat.finRecharge = os.clock() + a.rechargement
	jetonRecharge += 1
	local jeton = jetonRecharge
	Remotes.Recharger:FireServer()
	task.delay(a.rechargement, function()
		if jeton == jetonRecharge then
			Etat.munitions[a.nom] = a.chargeur
			Etat.enRecharge = false
		end
	end)
end

local function changerArme(nom: string, force: boolean?)
	if not Armes.liste[nom] or (nom == armeActuelle and not force) then
		return
	end
	armeActuelle = nom
	Etat.arme = nom
	Etat.enRecharge = false
	jetonRecharge += 1
	pretA = os.clock() + 0.3
	construireVue(nom)
	Remotes.ChangerArme:FireServer(nom)
end

local function armeVoisine(sens: number)
	local index = table.find(Armes.ORDRE, armeActuelle) or 1
	index = (index - 1 + sens) % #Armes.ORDRE + 1
	changerArme(Armes.ORDRE[index])
end

--------------------------------------------------------------------------------
-- Tir
--------------------------------------------------------------------------------

local function disperser(direction: Vector3, degres: number): Vector3
	if degres <= 0 then
		return direction
	end
	local cf = CFrame.lookAt(Vector3.zero, direction)
	local angle = math.random() * math.pi * 2
	local ecart = math.sqrt(math.random()) * math.rad(degres)
	return (cf * CFrame.Angles(math.sin(angle) * ecart, math.cos(angle) * ecart, 0)).LookVector
end

local paramsTir = RaycastParams.new()
paramsTir.FilterType = Enum.RaycastFilterType.Exclude

local function tirer()
	local a = arme()
	local t = os.clock()
	Etat.dernierTir = t
	pretA = t + 1 / a.cadence
	Etat.munitions[a.nom] -= 1

	local origine = camera.CFrame.Position
	local regard = camera.CFrame.LookVector
	local bouche = positionBouche()
	local exclus: { Instance } = { camera }
	if perso then
		table.insert(exclus, perso)
	end
	for _, nom in { "Effets", "EffetsLocaux" } do
		local dossier = workspace:FindFirstChild(nom)
		if dossier then
			table.insert(exclus, dossier)
		end
	end
	paramsTir.FilterDescendantsInstances = exclus

	if a.type == "Roquette" then
		Remotes.Tirer:FireServer(a.nom, origine, regard)
	else
		local dispersion = a.dispersion * (if Etat.vise then 0.45 else 1)
		local impacts = {}
		for _ = 1, a.plombs do
			local direction = disperser(regard, dispersion)
			local resultat = workspace:Raycast(origine, direction * a.portee, paramsTir)
			local impact: { [string]: any } = { d = direction }
			local fin = origine + direction * a.portee
			if resultat then
				impact.p = resultat.Instance
				impact.x = resultat.Position
				fin = resultat.Position
				local touchePerso = resultat.Instance.Parent and resultat.Instance.Parent:FindFirstChildOfClass("Humanoid")
				Effets.impact(resultat.Position, resultat.Normal, if touchePerso then Color3.fromRGB(255, 70, 70) else a.couleur)
			end
			table.insert(impacts, impact)
			Effets.traceur(bouche, fin, a.couleur, if a.nom == "Aiguille" then 0.18 else 0.07)
		end
		Remotes.Tirer:FireServer(a.nom, origine, impacts)
	end

	Effets.eclair(bouche, a.couleur)
	reculAngle += a.recul
	reculRecul += 0.06 + a.recul * 0.025
	Etat.secousse += Vector2.new(a.recul * 0.35, (math.random() - 0.5) * a.recul * 0.25)

	if Etat.munitions[a.nom] <= 0 then
		task.delay(0.15, recharger)
	end
end

local function boucleTir()
	if not vivant() or not vue then
		return
	end
	local a = arme()
	if (tirEnfonce or tirDemande) and os.clock() >= pretA and not Etat.enRecharge then
		if Etat.munitions[a.nom] > 0 then
			tirer()
		else
			recharger()
		end
		tirDemande = false
	end
end

--------------------------------------------------------------------------------
-- Animation de l'arme à l'écran
--------------------------------------------------------------------------------

local function animer(dt: number)
	local v = vue
	if not v then
		return
	end
	local a = arme()
	local lissage = 1 - math.exp(-12 * dt)

	-- visée
	local veutViser = Etat.vise and not Etat.enRecharge and vivant()
	progressionVisee += ((if veutViser then 1 else 0) - progressionVisee) * (1 - math.exp(-16 * dt))
	Etat.zoomFov = if veutViser then a.zoomFov else nil
	UserInputService.MouseDeltaSensitivity = if veutViser then math.clamp(a.zoomFov / 80, 0.3, 1) else 1

	-- balancement selon les mouvements de la souris
	local delta = UserInputService:GetMouseDelta()
	balancement += (Vector2.new(-delta.X, -delta.Y) * 0.0025 - balancement) * lissage
	balancement = Vector2.new(math.clamp(balancement.X, -0.12, 0.12), math.clamp(balancement.Y, -0.12, 0.12))

	-- pas de course
	local bobX, bobY = 0, 0
	if Etat.mode == "Sol" and Etat.vitesse > 2 then
		tempsPas += dt * (6 + Etat.vitesse * 0.22)
		local force = math.min(Etat.vitesse / 30, 1.2) * (1 - progressionVisee * 0.85)
		bobX = math.sin(tempsPas) * 0.035 * force
		bobY = -math.abs(math.cos(tempsPas)) * 0.045 * force
	end

	-- recul
	reculAngle *= math.exp(-14 * dt)
	reculRecul *= math.exp(-16 * dt)

	-- postures (glissade, course murale, rechargement, sortie de l'arme)
	local roulis = 0
	if Etat.mode == "Glissade" then
		roulis = 0.35
	elseif Etat.mode == "Mur" then
		roulis = -Etat.coteMur * 0.25
	end
	local baisse = 0
	if Etat.enRecharge then
		local p = math.clamp((os.clock() - Etat.debutRecharge) / math.max(0.01, Etat.finRecharge - Etat.debutRecharge), 0, 1)
		baisse = math.sin(p * math.pi)
	end
	apparition = math.max(0, apparition - dt * 4)

	local base = POSITION_HANCHE:Lerp(v.visee, progressionVisee)
	local cf = camera.CFrame
		* base
		* CFrame.new(bobX, bobY - baisse * 0.35 - apparition * 0.6, reculRecul)
		* CFrame.Angles(balancement.Y + math.rad(reculAngle) - baisse * 0.6 - apparition * 0.8, balancement.X, roulis + baisse * 0.5)

	-- Avec la lunette de l'Aiguille, on cache l'arme quand on vise.
	local cacher = a.nom == "Aiguille" and progressionVisee > 0.85
	for _, part in v.modele:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Racine" then
			part.LocalTransparencyModifier = if cacher then 1 else 0
		end
	end

	v.arme:PivotTo(cf)
	v.brasDroit:PivotTo(cf)
	v.brasGauche:PivotTo(cf * CFrame.new(v.mainGauche))

	-- On cache notre propre arme « troisième personne » (vue seulement par les autres).
	local outil = perso and perso:FindFirstChild("ArmeVisible")
	if outil then
		for _, part in outil:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 1
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Touches
--------------------------------------------------------------------------------

local TOUCHES_ARMES = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
}

local function action(nom: string, etatEntree: Enum.UserInputState, entree: InputObject): Enum.ContextActionResult
	local debut = etatEntree == Enum.UserInputState.Begin
	local fin = etatEntree == Enum.UserInputState.End or etatEntree == Enum.UserInputState.Cancel
	if nom == "VelociteTir" then
		if debut then
			tirEnfonce = true
			tirDemande = true
		elseif fin then
			tirEnfonce = false
		end
	elseif nom == "VelociteVisee" then
		Etat.vise = debut or (not fin and Etat.vise)
	elseif nom == "VelociteRecharge" then
		if debut then
			recharger()
		end
	elseif nom == "VelociteArme" then
		if debut then
			local index = TOUCHES_ARMES[entree.KeyCode]
			if index then
				changerArme(Armes.ORDRE[index])
			elseif entree.KeyCode == Enum.KeyCode.ButtonR1 then
				armeVoisine(1)
			elseif entree.KeyCode == Enum.KeyCode.ButtonL1 then
				armeVoisine(-1)
			end
		end
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("VelociteTir", action, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
ContextActionService:BindAction("VelociteVisee", action, false, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2)
ContextActionService:BindAction("VelociteRecharge", action, true, Enum.KeyCode.R, Enum.KeyCode.DPadLeft)
ContextActionService:BindAction(
	"VelociteArme",
	action,
	false,
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL1
)
ContextActionService:SetTitle("VelociteTir", "Tir")
ContextActionService:SetTitle("VelociteRecharge", "R")

UserInputService.InputChanged:Connect(function(entree, traite)
	if not traite and entree.UserInputType == Enum.UserInputType.MouseWheel then
		armeVoisine(if entree.Position.Z > 0 then -1 else 1)
	end
end)

-- Correction des munitions par le serveur (il a toujours le dernier mot).
Remotes.Munitions.OnClientEvent:Connect(function(nom: string, quantite: number)
	if Armes.liste[nom] then
		Etat.munitions[nom] = quantite
	end
end)

--------------------------------------------------------------------------------
-- Personnage
--------------------------------------------------------------------------------

local function surPersonnage(p: Model)
	perso = p
	for nom, a in Armes.liste do
		Etat.munitions[nom] = a.chargeur
	end
	tirEnfonce = false
	Etat.vise = false
	p:WaitForChild("HumanoidRootPart")
	changerArme(armeActuelle, true)
	local h = p:WaitForChild("Humanoid") :: Humanoid
	h.Died:Once(function()
		if vue then
			vue.modele:Destroy()
			vue = nil
		end
		Etat.zoomFov = nil
		Etat.enRecharge = false
		UserInputService.MouseDeltaSensitivity = 1
	end)
end

joueur.CharacterAdded:Connect(surPersonnage)
if joueur.Character then
	task.spawn(surPersonnage, joueur.Character)
end

RunService.Heartbeat:Connect(boucleTir)
RunService:BindToRenderStep("VelociteArme", Enum.RenderPriority.Camera.Value + 2, animer)
