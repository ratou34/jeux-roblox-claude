--!strict
-- 🎯 LE STAND DE TIR : trois cibles à la fois pendant 45 secondes, une balle par cible.
-- Les cibles n'existent que sur l'écran du joueur ; le serveur (server/Entrainement.luau) vérifie la durée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Client = script.Parent
local Eclairage = require(Client.Eclairage)
local Entrees = require(Client.Entrees)
local Etat = require(Client.Etat)
local ProfilLocal = require(Client.ProfilLocal)
local UI = require(Client.UI)

local joueur = Players.LocalPlayer
local STAND = Parcours.STAND
local CENTRE = Enum.TextXAlignment.Center
local DROITE = Enum.TextXAlignment.Right
local ENSEMBLE = 3 -- cibles en même temps

-- Du début à la fin : le rayon des cibles, de combien elles bougent (studs) et à quelle vitesse
local PHASES = {
	{ jusqua = 1 / 3, rayon = 3, course = 0, vitesse = 0, nom = "Cibles immobiles" },
	{ jusqua = 2 / 3, rayon = 2.7, course = 7, vitesse = 1.3, nom = "Elles bougent" },
	{ jusqua = 1, rayon = 2.1, course = 10, vitesse = 1.8, nom = "Plus petites, plus rapides" },
}
local ORANGE, BLANC, JAUNE = Color3.fromRGB(255, 130, 45), Color3.fromRGB(235, 242, 255), Color3.fromRGB(255, 205, 60)

--------------------------------------------------------------------------------
-- L'affichage
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("StandHookshot", 3)
gui.Enabled = false

local haut = UI.panneau({ Size = UDim2.fromOffset(460, 118), Position = UDim2.new(0.5, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.15 }, racine)
local nomTexte = UI.texte({ Size = UDim2.fromOffset(280, 22), Position = UDim2.fromOffset(20, 12), TextSize = 19, TextColor3 = UI.GRIS }, haut)
local precisionTexte = UI.texte({ Size = UDim2.fromOffset(180, 22), Position = UDim2.new(1, -20, 0, 12), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = DROITE }, haut)
local scoreTexte = UI.texte({ Size = UDim2.fromOffset(200, 54), Position = UDim2.fromOffset(20, 34), Text = "0", Font = UI.TITRE, TextSize = 58 }, haut)
local tempsTexte = UI.texte({ Size = UDim2.fromOffset(200, 54), Position = UDim2.new(1, -20, 0, 34), AnchorPoint = Vector2.new(1, 0), Font = UI.TITRE, TextSize = 46, TextXAlignment = DROITE }, haut)
local buts = UI.boite({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 92) }, haut)
for i, nom in Parcours.MEDAILLES do
	UI.texte({ Size = UDim2.fromScale(1 / 3, 1), Position = UDim2.fromScale((i - 1) / 3, 0), Text = `{nom}  {STAND.scores[i]}`, TextSize = 17, TextColor3 = Parcours.COULEURS[i] }, buts)
end
local consigne = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 154), TextSize = 26, TextXAlignment = CENTRE }, racine))

local bilan = UI.panneau({ Size = UDim2.fromOffset(520, 222), Position = UDim2.fromOffset(40, 200), BackgroundTransparency = 0.08, Visible = false }, racine)
local bilanTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 20), TextSize = 25, TextXAlignment = CENTRE }, bilan)
local bilanScore = UI.texte({ Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 52), Font = UI.TITRE, TextSize = 76, TextXAlignment = CENTRE }, bilan)
local bilanDetail = UI.riche({ Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 134), TextSize = 21, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE }, bilan)
local bilanSuite = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 178), TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, bilan)
local detail = ""

local boutonQuitter = UI.bouton("RETOUR À L'ARÈNE", UDim2.fromOffset(250, 48), UDim2.fromOffset(40, 90), racine, { taille = 18, clic = function()
	Remotes.Entrainement:FireServer("quitter")
end })
local rappel = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 24), Position = UDim2.fromOffset(40, 90), TextSize = 18, Font = UI.TEXTE }, racine))
local function placerAides()
	boutonQuitter.objet.Visible = Entrees.genre() == "Tactile"
	rappel.Visible = Entrees.genre() ~= "Tactile"
	rappel.Text = if Entrees.genre() == "Manette" then "Croix bas : recommencer.  Start : menu et retour à l'arène." else "T : recommencer.  M : menu et retour à l'arène."
end
Entrees.surChangement(placerAides)
placerAides()

--------------------------------------------------------------------------------
-- Les cibles
--------------------------------------------------------------------------------

type Cible = { modele: Model, disques: { BasePart }, base: Vector3, rayon: number, course: number, vitesse: number, decalage: number, ne: number, depart: boolean }
local cibles: { Cible } = {}
local dossier: Folder? = nil
local origine = Vector3.zero -- là où apparaît le joueur
local alea = Random.new()
local ici = false -- est-on au stand ?
local enCours = false
local debut, score, tirs, dernierTir = 0, 0, 0, 0

local function enlever(c: Cible)
	local i = table.find(cibles, c)
	if i then
		table.remove(cibles, i)
	end
	c.modele:Destroy()
end

local function vider()
	for _, c in table.clone(cibles) do
		enlever(c)
	end
end

local function placerCible(c: Cible, t: number)
	local grandit = math.clamp((t - c.ne) / 0.12, 0.05, 1)
	local p = c.base + Vector3.new(math.sin((t - c.ne) * c.vitesse + c.decalage) * c.course, 0, 0)
	for i, d in c.disques do
		local r = c.rayon * (4 - i) / 3 * grandit
		d.Size = Vector3.new(0.3 + i * 0.15, r * 2, r * 2)
		d.CFrame = CFrame.new(p) * CFrame.Angles(0, math.pi / 2, 0)
	end
end

local function creerCible(base: Vector3, rayon: number, course: number, vitesse: number, depart: boolean)
	local modele = Instance.new("Model")
	modele.Name = "CibleStand"
	local disques: { BasePart } = {}
	for i = 1, 3 do
		local d = Instance.new("Part")
		d.Shape = Enum.PartType.Cylinder
		d.Material = Enum.Material.Neon
		d.Color = if i == 2 then BLANC elseif depart then JAUNE else ORANGE
		d.Anchored = true
		d.CanCollide = false
		d.CanTouch = false
		d.CastShadow = false
		d.Parent = modele
		disques[i] = d
	end
	local c: Cible = { modele = modele, disques = disques, base = base, rayon = rayon, course = course, vitesse = vitesse, decalage = alea:NextNumber(0, 6.28), ne = os.clock(), depart = depart }
	placerCible(c, c.ne)
	modele.Parent = dossier
	table.insert(cibles, c)
end

local function phase(): (number, { [string]: any })
	local part = (os.clock() - debut) / STAND.duree
	for i, p in PHASES do
		if part < p.jusqua then
			return i, p
		end
	end
	return #PHASES, PHASES[#PHASES]
end

local function nouvelleCible()
	local _, p = phase()
	local place = origine
	for _ = 1, 20 do -- pas collée à une autre
		place = origine + Vector3.new(alea:NextNumber(-38, 38), alea:NextNumber(1, 26), alea:NextNumber(-84, -52))
		local libre = true
		for _, c in cibles do
			local e = c.base - place
			libre = libre and Vector2.new(e.X, e.Y).Magnitude > 14
		end
		if libre then
			break
		end
	end
	creerCible(place, p.rayon, p.course, p.vitesse, false)
end

--------------------------------------------------------------------------------
-- Le déroulement
--------------------------------------------------------------------------------

local function record(): number
	return ProfilLocal.donnees.stats.score_Stand or 0
end

local function precision(): number
	return if tirs > 0 then math.min(100, math.floor(score / tirs * 100 + 0.5)) else 100
end

local function ecrire()
	scoreTexte.Text = tostring(score)
	precisionTexte.Text = if tirs > 0 then `Précision {precision()} %` else ""
	nomTexte.Text = STAND.nom .. (if record() > 0 then `   record {record()}` else "")
end

local function preparer()
	enCours, score, tirs = false, 0, 0
	vider()
	creerCible(origine + Vector3.new(0, 6, -55), 4, 0, 0, true)
	tempsTexte.Text = `{STAND.duree} s`
	tempsTexte.TextColor3 = UI.BLANC
	consigne.Text = "Tire sur la cible jaune pour commencer"
	ecrire()
end

local function commencer()
	debut, enCours, score, tirs = os.clock(), true, 0, 0
	bilan.Visible = false
	Remotes.Entrainement:FireServer("debut")
	Sons.jouer("partie_debut", { groupe = "Interface", volume = 0.7 })
	for _ = 1, ENSEMBLE do
		nouvelleCible()
	end
	ecrire()
end

local function terminer()
	enCours = false
	Remotes.Entrainement:FireServer("fini", score)
	local mieux = score > record()
	local m = Parcours.medailleStand(score)
	bilanTitre.Text = if mieux and record() > 0 then "NOUVEAU RECORD !" else STAND.nom
	bilanScore.Text = tostring(score)
	bilanScore.TextColor3 = if m then Parcours.COULEURS[m] else UI.BLANC
	detail = (if m then `Médaille {string.lower(Parcours.MEDAILLES[m])}` else `Encore {STAND.scores[3] - score} pour le bronze`) .. `, précision {precision()} %`
	bilanDetail:texte(detail)
	bilanSuite.Text = "Tire sur la cible jaune pour recommencer"
	Sons.jouer("partie_fin", { groupe = "Interface" })
	local gardes, ratio = score, tirs
	preparer()
	score, tirs = gardes, ratio -- le score reste affiché jusqu'à la prochaine série
	ecrire()
	consigne.Text = ""
	bilan.Visible = true
end

table.insert(Etat.surCible, function(objet: Instance): boolean
	for _, c in cibles do
		if objet.Parent == c.modele then
			return true
		end
	end
	return false
end)
table.insert(Etat.surImpact, function(objet: Instance)
	for _, c in cibles do
		if objet.Parent == c.modele then
			enlever(c)
			if c.depart then
				commencer()
			elseif enCours then
				score += 1
				Sons.jouer("touche_tete", { groupe = "Interface", volume = 0.9, vitesse = 0.95 + 0.1 * (score % 5) })
				nouvelleCible()
				ecrire()
			end
			return
		end
	end
end)

local function changer()
	local oui = joueur:GetAttribute("Entrainement") == STAND.id
	if oui == ici then
		return
	end
	ici = oui
	bilan.Visible = false
	if oui then
		local d = Instance.new("Folder")
		d.Name = "StandDeTir"
		d.Parent = workspace
		dossier = d
		origine = Parcours.STAND_ICI
		Etat.entrainement = STAND.id
		workspace.Gravity = Parcours.GRAVITE
		Eclairage.entrainement(true)
		preparer()
	else
		enCours = false
		vider()
		if dossier then
			dossier:Destroy()
			dossier = nil
		end
		if Etat.entrainement == STAND.id then
			Etat.entrainement = nil
			local g = ReplicatedStorage:GetAttribute("Gravite")
			if not joueur:GetAttribute("Entrainement") then
				workspace.Gravity = if typeof(g) == "number" then g else workspace.Gravity
				Eclairage.entrainement(false)
			end
		end
	end
end
joueur:GetAttributeChangedSignal("Entrainement"):Connect(changer)
changer()

workspace:GetPropertyChangedSignal("Gravity"):Connect(function()
	if ici and workspace.Gravity ~= Parcours.GRAVITE then
		workspace.Gravity = Parcours.GRAVITE
	end
end)

UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if ici and not pris and not Etat.menuOuvert and (e.KeyCode == Enum.KeyCode.T or e.KeyCode == Enum.KeyCode.DPadDown) then
		bilan.Visible = false
		preparer()
		Sons.jouer("menu_clic", { groupe = "Interface" })
	end
end)

Remotes.Entrainement.OnClientEvent:Connect(function(quoi: any, r: any)
	if quoi == "resultat" and typeof(r) == "table" and ici and r.id == STAND.id then
		if typeof(r.gain) == "number" and r.gain > 0 then
			bilanDetail:texte(`{detail}   +{r.gain} {Economie.SYMBOLE}`)
		end
		ecrire()
	end
end)

local phaseMontree = 0
RunService.RenderStepped:Connect(function()
	local visible = ici and not Etat.menuOuvert
	if gui.Enabled ~= visible then
		gui.Enabled = visible
	end
	if not ici then
		return
	end
	local t = os.clock()
	for _, c in cibles do
		placerCible(c, t)
	end
	if Etat.dernierTir ~= dernierTir then
		dernierTir = Etat.dernierTir
		if enCours and dernierTir > debut + 0.02 then -- (la balle du départ ne compte pas)
			tirs += 1
			ecrire()
		end
	end
	if enCours then
		local reste = STAND.duree - (t - debut)
		tempsTexte.Text = `{math.max(0, math.ceil(reste))} s`
		tempsTexte.TextColor3 = if reste < 5 then UI.ROUGE else UI.BLANC
		local i, p = phase()
		if i ~= phaseMontree then
			phaseMontree = i
			consigne.Text = p.nom
			task.delay(2, function()
				if enCours and phaseMontree == i then
					consigne.Text = ""
				end
			end)
		end
		if reste <= 0 then
			phaseMontree = 0
			terminer()
		end
	else
		phaseMontree = 0
	end
end)
