--!strict
-- 📺 REGARDER LE DUEL D'UN AUTRE, depuis le menu (onglet JOUEURS) : la caméra suit un joueur de derrière, toute seule.
-- Le serveur écrit « Regarde » sur le joueur (server/Duels.luau) : Mondes.client.luau sort alors la bonne arène, et les tirs arrivent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local DuelLocal = require(script.Parent.DuelLocal)
local Eclairage = require(script.Parent.Eclairage)
local Manette = require(script.Parent.Manette)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local CENTRE = Enum.TextXAlignment.Center
local BLEU, ROUGE = Color3.fromRGB(64, 130, 255), Color3.fromRGB(255, 72, 60)

local DISTANCE, HAUTEUR, COTE = 11, 4, 1.6
local APRES_MORT = 1.6 -- secondes avant de passer au survivant

local duel: Configuration? = nil
local voulu: Instance? = nil -- celui qu'on a choisi de suivre
local suivi: Instance? = nil -- celui qu'on voit (l'autre, le temps que le premier revienne)
local mortA = 0
local avant = Vector3.new(0, 0, -1)
local point: Vector3? = nil

--------------------------------------------------------------------------------
-- L'écran : les noms et le score en haut, les boutons en bas
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("RegarderDuel", 12)
gui.Enabled = false
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racine)
local haut = UI.boite({ Size = UDim2.fromOffset(700, 60), Position = UDim2.new(0.5, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0) }, racine)
local camps: { { nom: TextLabel, score: TextLabel } } = {}
for i = 1, 2 do
	local gauche = i == 1
	local fond = UI.cadre({ Size = UDim2.fromOffset(240, 60), Position = UDim2.fromOffset(if gauche then 0 else 460, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1 }, haut)
	UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = if gauche then BLEU else ROUGE }, fond)
	local carre = UI.cadre({ Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(if gauche then 240 else 400, 0), BackgroundColor3 = if gauche then BLEU else ROUGE }, haut)
	camps[i] = {
		nom = UI.texte({ Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(14, 0), TextSize = 21, TextXAlignment = if gauche then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, fond),
		score = UI.texte({ Size = UDim2.fromScale(1, 1), Font = UI.TITRE, TextSize = 44, TextXAlignment = CENTRE }, carre),
	}
end
local milieu = UI.cadre({ Size = UDim2.fromOffset(100, 60), Position = UDim2.fromOffset(300, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1 }, haut)
local chrono = UI.texte({ Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 2), TextSize = 28, TextXAlignment = CENTRE }, milieu)
local manche = UI.texte({ Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 37), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, milieu)
local annonce = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromScale(0, 0.24), Font = UI.TITRE, TextSize = 56, TextXAlignment = CENTRE }, racine))

local bas = UI.boite({ Size = UDim2.fromOffset(812, 96), Position = UDim2.new(0.5, 0, 1, -30), AnchorPoint = Vector2.new(0.5, 1) }, racine)
local nomSuivi = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 28), TextSize = 23, TextXAlignment = CENTRE }, bas))
local changer: UI.Bouton, defier: UI.Bouton
local quitter: UI.Bouton

local function combattants(): { Instance }
	local d = duel
	local liste = if d then Combattants.dans(d.Name) else {}
	table.sort(liste, function(a: Instance, b: Instance)
		local ea, eb = tonumber(a:GetAttribute("Equipe")) or 0, tonumber(b:GetAttribute("Equipe")) or 0
		if ea ~= eb then
			return ea < eb
		end
		return Combattants.nom(a) < Combattants.nom(b)
	end)
	return liste
end

local function vivant(c: Instance?): (Model?, BasePart?)
	local perso = if c then Combattants.personnage(c) else nil
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	local r = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if perso and hum and hum.Health > 0 and r then
		return perso, r
	end
	return nil, nil
end

local function majDefi()
	local v = voulu
	defier.objet.Visible = v ~= nil and v:IsA("Player")
	local fait = v ~= nil and v:IsA("Player") and DuelLocal.defiLance == v
	defier:actif(not fait)
	defier:texte(if fait then "DÉFI EN ATTENTE" else "LE DÉFIER APRÈS")
end

changer = UI.bouton("CHANGER DE JOUEUR", UDim2.fromOffset(264, 56), UDim2.fromOffset(0, 40), bas, { plein = true, couleur = UI.CLAIR, taille = 19, icone = "profil", clic = function()
	local liste = combattants()
	local i = table.find(liste, voulu :: any) or 0
	voulu = liste[i % math.max(1, #liste) + 1]
	suivi, mortA = nil, 0
	majDefi()
end })
defier = UI.bouton("LE DÉFIER APRÈS", UDim2.fromOffset(264, 56), UDim2.fromOffset(274, 40), bas, { plein = true, taille = 19, clic = function()
	local v = voulu
	if v and v:IsA("Player") then
		DuelLocal.defiLance = v
		DuelLocal.defier(v, "1V1")
		majDefi()
	end
end })
quitter = UI.bouton("RETOUR AU MENU", UDim2.fromOffset(264, 56), UDim2.fromOffset(548, 40), bas, { taille = 19, clic = function()
	DuelLocal.regarder(nil)
end })

--------------------------------------------------------------------------------
-- La caméra
--------------------------------------------------------------------------------

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude

-- Qui montrer : celui qu'on a choisi ; s'il est éliminé, un survivant, jusqu'à la manche suivante
local function choisir(t: number)
	if voulu and vivant(voulu) then
		suivi, mortA = voulu, 0
		return
	end
	if suivi and vivant(suivi) then
		return
	end
	mortA = if mortA == 0 then t else mortA
	if t - mortA > APRES_MORT then
		for _, c in combattants() do
			if vivant(c) then
				suivi = c
				return
			end
		end
	end
end

RunService:BindToRenderStep("HookshotRegarder", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
	if not duel then
		return
	end
	choisir(os.clock())
	UserInputService.MouseIconEnabled = true
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 72
	local perso, r = vivant(suivi)
	if perso and r then
		local plat = r.CFrame.LookVector * Vector3.new(1, 0, 1)
		if plat.Magnitude > 0.05 then
			local d = avant:Lerp(plat.Unit, 1 - math.exp(-5 * dt)) -- (il se retourne : la caméra tourne derrière lui sans à-coup)
			avant = if d.Magnitude > 0.05 then d.Unit else plat.Unit
		end
		local ici = r.CFrame.Position + Vector3.new(0, 1.6, 0)
		local p = point
		-- (il réapparaît, ou on change de joueur : on saute d'un coup au lieu de traverser l'arène)
		point = if p and (p - ici).Magnitude < 60 then p:Lerp(ici, 1 - math.exp(-16 * dt)) else ici
	end
	local p = point
	if not p then -- personne n'est encore apparu : l'arène, de haut
		local centre = (duel :: Configuration):GetAttribute("Centre")
		if typeof(centre) == "Vector3" then
			camera.CFrame = CFrame.lookAt(centre + Vector3.new(70, 60, 70), centre)
		end
		return
	end
	local cote = avant:Cross(Vector3.yAxis)
	local bras = avant * -DISTANCE + Vector3.new(0, HAUTEUR, 0) + cote * COTE
	local filtre: { Instance } = {}
	for _, c in combattants() do
		local corps = Combattants.personnage(c)
		if corps then
			table.insert(filtre, corps)
		end
	end
	rayon.FilterDescendantsInstances = filtre
	local mur = workspace:Raycast(p, bras, rayon)
	if mur then
		bras = bras.Unit * math.max(1.5, mur.Distance - 0.6)
	end
	camera.CFrame = CFrame.lookAt(p + bras, p + avant * 14 + Vector3.new(0, 0.5, 0))
end)

--------------------------------------------------------------------------------
-- Commencer, finir
--------------------------------------------------------------------------------

local function equipe(n: number): string
	local noms: { string } = {}
	for _, c in combattants() do
		if c:GetAttribute("Equipe") == n then
			table.insert(noms, Combattants.nom(c))
		end
	end
	return table.concat(noms, " + ")
end

local function changerDuel()
	local id = joueur:GetAttribute("Regarde")
	local dossier = ReplicatedStorage:FindFirstChild("Duels")
	local config = if typeof(id) == "string" and dossier then dossier:FindFirstChild(id) else nil
	if config and config:IsA("Configuration") then
		if config == duel then
			return
		end
		duel, suivi, point, mortA = config, nil, nil, 0
		local cible = DuelLocal.regarde
		voulu = if cible and cible:GetAttribute("Duel") == id then cible else combattants()[1]
		Eclairage.duel(config)
		majDefi()
		gui.Enabled = true
	elseif duel then
		duel, voulu, suivi, point = nil, nil, nil, nil
		DuelLocal.regarde = nil
		gui.Enabled = false
		if not DuelLocal.enDuel() then
			Eclairage.duel(nil)
		end
	end
end
joueur:GetAttributeChangedSignal("Regarde"):Connect(changerDuel)
joueur:GetAttributeChangedSignal("Duel"):Connect(function()
	if DuelLocal.enDuel() then
		DuelLocal.defiLance = nil
	end
end)
Remotes.Duel.OnClientEvent:Connect(function(quoi: any)
	if quoi == "message" and duel then
		task.defer(majDefi)
	end
end)

local prochain = 0
RunService.RenderStepped:Connect(function()
	local d = duel
	local t = os.clock()
	if not d or t < prochain then
		return
	end
	prochain = t + 0.1
	local etat = d:GetAttribute("Etat")
	for i, c in camps do
		c.nom.Text = equipe(i)
		c.score.Text = tostring(d:GetAttribute("Score" .. i) or 0)
	end
	local reste = math.max(0, (tonumber(d:GetAttribute("FinPhase")) or 0) - workspace:GetServerTimeNow())
	local subite = d:GetAttribute("MortSubite") == true
	chrono.Text = if etat == "EnCours" then (if subite then "0:00" else UI.duree(reste)) else "–:––"
	chrono.TextColor3 = if etat == "EnCours" and (subite or reste < 10) then UI.ROUGE else UI.BLANC
	manche.Text = `Manche {math.max(1, tonumber(d:GetAttribute("Manche")) or 1)}`
	local gagnant = tonumber(d:GetAttribute("Gagnant")) or 0
	annonce.Text = if etat == "Fin" and gagnant > 0 then UI.majuscules(`{equipe(gagnant)} gagne le duel`) elseif etat == "FinManche" and gagnant > 0 then UI.majuscules(`Manche pour {equipe(gagnant)}`) elseif etat == "EnCours" and subite then "MORT SUBITE" else ""
	annonce.TextColor3 = if gagnant == 1 and etat ~= "EnCours" then BLEU:Lerp(UI.BLANC, 0.35) elseif gagnant == 2 and etat ~= "EnCours" then ROUGE:Lerp(UI.BLANC, 0.35) else UI.BLANC
	local s = suivi or voulu
	nomSuivi.Text = if s then `Tu regardes {Combattants.nom(s)}` else ""
end)

Manette.ecran(12, function()
	return duel ~= nil
end, function()
	return racine
end, function()
	return changer.objet
end)
UserInputService.InputBegan:Connect(function(e: InputObject)
	if duel and (e.KeyCode == Enum.KeyCode.ButtonB or e.KeyCode == Enum.KeyCode.M) then
		DuelLocal.regarder(nil)
	end
end)
quitter:actif(true)
changerDuel()
