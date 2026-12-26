--!strict
-- 🎯 L'AFFICHAGE EN JEU : viseur, vie, munitions, vitesse, dash, grappin, chrono et score,
-- fil des éliminations, dégâts, séries, gains, tableau des scores (Tab) et aide (H).
-- L'écran de fin de partie est dans Bilan.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Style = require(ReplicatedStorage.Shared.Style)
local CartesUI = require(script.Parent.CartesUI)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local Scores = require(script.Parent.Scores)
local Icones = require(script.Parent.Icones)
local Nouveautes = require(script.Parent.Nouveautes)
local UI = require(script.Parent.UI)
local Vibrations = require(script.Parent.Vibrations)
local Viseur = require(script.Parent.Viseur)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui, racine = UI.ecran("HUDHookshot", 1)

local MILIEU = Vector2.new(0.5, 0.5)
local CENTRE = UDim2.fromScale(0.5, 0.5)
local NOIR = Color3.new(0, 0, 0)
local AUCUN = Enum.TextXAlignment.Center

-- On cache les éléments Roblox remplacés par les nôtres (sac à dos, vie, liste des joueurs).
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			for _, genre in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
				StarterGui:SetCoreGuiEnabled(genre, false)
			end
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

local NOMS_ARMES: { [string]: string } = { Vide = "s'est éliminé" }
for nom, a in Armes.liste do
	NOMS_ARMES[nom] = a.affichage
end

--------------------------------------------------------------------------------
-- Effets d'écran (derrière tout le reste)
--------------------------------------------------------------------------------

-- Lignes de vitesse sur les bords
type Ligne = { cadre: Frame, angle: number, phase: number }
local lignesVitesse: { Ligne } = {}
for i = 1, 32 do
	local angle = (i / 32) * math.pi * 2 + math.random() * 0.15
	local c = UI.cadre({ Size = UDim2.fromOffset(2, 70 + math.random(0, 110)), AnchorPoint = MILIEU, Rotation = math.deg(angle) + 90, BackgroundColor3 = UI.BLANC, BackgroundTransparency = 1 }, racine)
	table.insert(lignesVitesse, { cadre = c, angle = angle, phase = math.random() })
end

-- Voiles sur les bords : rouges quand on est touché, verts quand on est soigné
type Voile = { bords: { Frame }, force: number }
local function voile(couleur: Color3): Voile
	local v: Voile = { bords = {}, force = 0 }
	for _, d in {
		{ UDim2.new(1, 0, 0.2, 0), UDim2.fromScale(0, 0), 90 },
		{ UDim2.new(1, 0, 0.2, 0), UDim2.fromScale(0, 0.8), 270 },
		{ UDim2.new(0.13, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
		{ UDim2.new(0.13, 0, 1, 0), UDim2.fromScale(0.87, 0), 180 },
	} :: { { any } } do
		local b = UI.cadre({ Size = d[1], Position = d[2], BackgroundColor3 = couleur, BackgroundTransparency = 1 }, racine)
		UI.fondu(b, 0, 1, d[3])
		table.insert(v.bords, b)
	end
	return v
end
local voileDegats = voile(UI.ROUGE)
local voileSoin = voile(UI.VERT)

local couleursEcran = Instance.new("ColorCorrectionEffect")
couleursEcran.Name = "CouleursJoueur"
couleursEcran.Parent = camera

--------------------------------------------------------------------------------
-- Lunette de l'Aiguille
--------------------------------------------------------------------------------

local lunette = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, racine)
do
	local R = if UI.telephone() then 330 else 390 -- rayon du rond
	-- autour du rond, un voile léger : on garde un œil sur ce qui se passe à côté.
	-- Il est fait de bandes qui suivent le cercle, sans jamais se chevaucher (sinon on verrait des traits).
	local VOILE = 0.62
	for _, d in {
		{ UDim2.new(0.5, -R, 1, 0), UDim2.fromScale(0, 0) },
		{ UDim2.new(0.5, -R, 1, 0), UDim2.new(0.5, R, 0, 0) },
	} do
		UI.cadre({ Size = d[1], Position = d[2], BackgroundColor3 = NOIR, BackgroundTransparency = VOILE }, lunette)
	end
	local N = 48
	for i = 0, N - 1 do
		local x0, x1 = math.round(-R * math.cos(i / N * math.pi)), math.round(-R * math.cos((i + 1) / N * math.pi))
		local h = math.round(R * math.sin((i + 0.5) / N * math.pi))
		for _, bas in { false, true } do
			UI.cadre({
				Size = UDim2.new(0, x1 - x0, 0.5, -h),
				Position = UDim2.new(0.5, x0, if bas then 0.5 else 0, if bas then h else 0),
				BackgroundColor3 = NOIR,
				BackgroundTransparency = VOILE,
			}, lunette)
		end
	end
	-- la monture : un anneau fin, qui cache aussi les petites marches des bandes
	local anneau = UI.boite({ Size = UDim2.fromOffset(R * 2 - 14, R * 2 - 14), Position = CENTRE, AnchorPoint = MILIEU }, lunette)
	UI.arrondi(anneau, R)
	UI.contour(anneau, NOIR, 0, 22)
	for k = 1, 2 do
		local bord = UI.boite({ Size = UDim2.fromOffset(R * 2 - 14 - k * 8, R * 2 - 14 - k * 8), Position = CENTRE, AnchorPoint = MILIEU }, lunette)
		UI.arrondi(bord, R)
		UI.contour(bord, NOIR, 0.35 + k * 0.2, 4)
	end
	-- réticule : traits fins au centre, épais vers les bords, graduations sous le centre
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local horizontal = d[1] ~= 0
		UI.cadre({ Size = if horizontal then UDim2.fromOffset(R - 8, 1) else UDim2.fromOffset(1, R - 8), Position = UDim2.new(0.5, d[1] * (R / 2 + 4), 0.5, d[2] * (R / 2 + 4)), AnchorPoint = MILIEU, BackgroundColor3 = NOIR }, lunette)
		UI.cadre({ Size = if horizontal then UDim2.fromOffset(R - 190, 4) else UDim2.fromOffset(4, R - 190), Position = UDim2.new(0.5, d[1] * (R / 2 + 95), 0.5, d[2] * (R / 2 + 95)), AnchorPoint = MILIEU, BackgroundColor3 = NOIR }, lunette)
	end
	for k = 1, 4 do
		UI.cadre({ Size = UDim2.fromOffset(26 - k * 4, 1), Position = UDim2.new(0.5, 0, 0.5, k * 38), AnchorPoint = MILIEU, BackgroundColor3 = NOIR }, lunette)
	end
	UI.arrondi(UI.cadre({ Size = UDim2.fromOffset(4, 4), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.ROUGE }, lunette), 2)
end
local lunetteDistance = UI.ombre(UI.texte({ Size = UDim2.fromOffset(120, 24), Position = UDim2.new(0.5, 210, 0.5, 12), TextSize = 20 }, lunette))

--------------------------------------------------------------------------------
-- Autour du viseur
--------------------------------------------------------------------------------

local mire = Viseur.creer(racine)
-- quand on vise, il ne reste qu'un point : rien ne cache la cible
local pointVisee = UI.cadre({ Size = UDim2.fromOffset(6, 6), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.BLANC, Visible = false }, racine)
UI.arrondi(pointVisee, 20)
UI.contour(pointVisee, NOIR, 0.4, 1)
local function majStyleViseur()
	pointVisee.BackgroundColor3 = Viseur.VALEURS[Reglages.valeurs.couleurViseur] or UI.BLANC
	local taille = Reglages.valeurs.tailleViseur
	pointVisee.Size = UDim2.fromOffset(6 * taille, 6 * taille)
	mire:style(Reglages.valeurs.viseur, Reglages.valeurs.couleurViseur, taille)
end
Reglages.surChangement(majStyleViseur)
majStyleViseur()

-- Marqueur de touche
local marqueur = UI.boite({ Size = UDim2.fromOffset(0, 0), Position = CENTRE }, racine)
local branchesMarqueur: { Frame } = {}
for i = 1, 4 do
	branchesMarqueur[i] = UI.cadre({ AnchorPoint = MILIEU, Size = UDim2.fromOffset(12, 2), Rotation = 45 + 90 * (i - 1), BackgroundColor3 = UI.BLANC, BackgroundTransparency = 1 }, marqueur)
end
local toucheA, toucheForte = -10, false

-- Dégâts infligés : les coups rapprochés s'additionnent
local degatsTexte = UI.texte({ Size = UDim2.fromOffset(160, 34), Position = UDim2.new(0.5, 34, 0.5, -52), TextSize = 28, TextTransparency = 1, TextStrokeTransparency = 1 }, racine)
local cumulDegats, cumulA = 0, -10

-- Grappin : losange sur le point jaune accroché, petit trait sous le viseur si une surface est à portée
local losange = UI.boite({ Size = UDim2.fromOffset(24, 24), AnchorPoint = MILIEU, Rotation = 45, Visible = false }, racine)
UI.contour(losange, UI.JAUNE, 0, 3)
local coeurLosange = UI.cadre({ Size = UDim2.fromOffset(7, 7), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.JAUNE }, losange)
UI.arrondi(coeurLosange, 1)
-- Au doigt, sur le bord d'un toit : une flèche vers le haut. Un appui sur GRAPPIN, et on est debout dessus.
local toit = UI.cadre({ Size = UDim2.fromOffset(66, 66), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.35, Visible = false }, racine)
UI.arrondi(toit, 33)
UI.contour(toit, UI.JAUNE, 0, 5)
for _, b in { { -1, 25 }, { 1, 25 }, { -1, 40 }, { 1, 40 } } do
	local barre = UI.cadre({ Size = UDim2.fromOffset(22, 7), Position = UDim2.fromOffset(33 + b[1] * 7, b[2]), AnchorPoint = MILIEU, Rotation = b[1] * 42, BackgroundColor3 = UI.JAUNE }, toit)
	UI.arrondi(barre, 3)
end
local portee = UI.cadre({ Size = UDim2.fromOffset(14, 3), Position = UDim2.new(0.5, 0, 0.5, 28), AnchorPoint = MILIEU, BackgroundColor3 = UI.JAUNE, Visible = false }, racine)
UI.arrondi(portee, 2)

-- Barre de rechargement sous le viseur
local recharge = UI.jauge(UDim2.fromOffset(120, 5), UDim2.new(0.5, -60, 0.5, 44), racine, UI.BLANC)
recharge.fond.Visible = false

-- D'où viennent les coups : des arcs rouges autour du viseur
type Arc = { source: Vector3, fin: number, cadre: Frame, force: number }
local arcs: { Arc } = {}

--------------------------------------------------------------------------------
-- En bas à gauche : la vie
--------------------------------------------------------------------------------

local blocVie = UI.boite({ Size = UDim2.fromOffset(340, 84), Position = UDim2.new(0, 40, 1, -36), AnchorPoint = Vector2.new(0, 1) }, racine)
Icones.creer(blocVie, "vie", 30, UI.BLANC, { Position = UDim2.fromOffset(0, 22) })
local vieChiffre = UI.ombre(UI.texte({ Size = UDim2.fromOffset(130, 60), Position = UDim2.fromOffset(40, 0), Text = "100", Font = UI.TITRE, TextSize = 66 }, blocVie))
local vieAide = UI.ombre(UI.texte({ Size = UDim2.fromOffset(210, 22), Position = UDim2.fromOffset(166, 34), TextSize = 17, Font = UI.TEXTE }, blocVie))
local vieFond = UI.cadre({ Size = UDim2.fromOffset(340, 10), Position = UDim2.fromOffset(0, 70), BackgroundColor3 = NOIR, BackgroundTransparency = 0.45 }, blocVie)
local viePerte = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.ROUGE }, vieFond)
local viePleine = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.BLANC }, vieFond)
local vieFantome = 100 -- la partie rouge qui descend doucement après un coup
local vieAvant = 100

--------------------------------------------------------------------------------
-- En bas à droite : l'arme et ses munitions, la liste des armes au-dessus
--------------------------------------------------------------------------------

local DROITE = Enum.TextXAlignment.Right
local blocArme = UI.boite({ Size = UDim2.fromOffset(340, 250), Position = UDim2.new(1, -40, 1, -36), AnchorPoint = Vector2.new(1, 1) }, racine)
local chargeur = UI.ombre(UI.texte({ Size = UDim2.fromOffset(60, 30), Position = UDim2.new(1, 0, 1, -40), AnchorPoint = Vector2.new(1, 0), TextSize = 28, TextXAlignment = DROITE }, blocArme))
local munitions = UI.ombre(UI.texte({ Size = UDim2.fromOffset(150, 70), Position = UDim2.new(1, -62, 1, -72), AnchorPoint = Vector2.new(1, 0), Font = UI.TITRE, TextSize = 80, TextXAlignment = DROITE }, blocArme))
type Case = { cadre: Frame, icone: Icones.Icone, texte: TextLabel, numero: TextLabel, reste: TextLabel, montre: boolean? }
local cases: { [string]: Case } = {}
for i, nom in Armes.ORDRE do
	local c = UI.cadre({ Size = UDim2.fromOffset(236, 32), Position = UDim2.new(1, 0, 0, 24 + (i - 1) * 35), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = NOIR, BackgroundTransparency = 0.6 }, blocArme)
	local numero = UI.texte({ Size = UDim2.fromOffset(20, 32), Position = UDim2.fromOffset(10, 0), Text = tostring(i), TextSize = 16, Font = UI.TEXTE }, c)
	local icone = Icones.creer(c, nom, 22, UI.BLANC, { Position = UDim2.fromOffset(28, 5) })
	local t = UI.texte({ Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(88, 0), Text = Armes.liste[nom].affichage, TextSize = 19 }, c)
	local reste = UI.texte({ Size = UDim2.new(1, -10, 1, 0), TextSize = 17, Font = UI.TEXTE, TextXAlignment = DROITE }, c)
	cases[nom] = { cadre = c, icone = icone, texte = t, numero = numero, reste = reste, montre = nil }
end

--------------------------------------------------------------------------------
-- En bas au centre : dash, vitesse, grappin
--------------------------------------------------------------------------------

local blocVitesse = UI.boite({ Size = UDim2.fromOffset(420, 76), Position = UDim2.new(0.5, 0, 1, -30), AnchorPoint = Vector2.new(0.5, 1) }, racine)
local modeTexte = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 20), TextSize = 17, TextXAlignment = AUCUN }, blocVitesse))
local vitesseTexte = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 22), Text = "0", Font = UI.TITRE, TextSize = 46, TextXAlignment = AUCUN }, blocVitesse))
local dashs: { UI.Jauge } = {}
for i = 1, Config.MOUVEMENT.DASH_CHARGES do
	dashs[i] = UI.jauge(UDim2.fromOffset(64, 7), UDim2.fromOffset((i - 1) * 68, 60), blocVitesse, UI.BLANC)
end
local jaugeGrappin = UI.jauge(UDim2.fromOffset(132, 7), UDim2.fromOffset(288, 60), blocVitesse, UI.BLANC)
local dashTexte = UI.riche({ Size = UDim2.fromOffset(132, 24), Position = UDim2.fromOffset(0, 31), Icone = "dash", TextSize = 20, Ombre = true }, blocVitesse)
local grappinTexte = UI.riche({ Size = UDim2.fromOffset(132, 24), Position = UDim2.fromOffset(288, 31), Icone = "grappin", TextSize = 20, TextXAlignment = DROITE, Ombre = true }, blocVitesse)
local grappinEcrit = ""
local MODES: { [string]: string } = { Glissade = "Glissade", Mur = "Course murale", Dash = "Dash", Grappin = "Grappin", Escalade = "Escalade" }

-- L'enchaînement : le nombre, son palier, et la barre qui se vide avant qu'il se perde
local blocStyle = UI.boite({ Size = UDim2.fromOffset(420, 40), Position = UDim2.new(0.5, 0, 1, -118), AnchorPoint = Vector2.new(0.5, 1), Visible = false }, racine)
local styleTexte = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 30), Font = UI.TITRE, TextSize = 28, TextXAlignment = AUCUN }, blocStyle))
local styleJauge = UI.jauge(UDim2.fromOffset(180, 4), UDim2.new(0.5, -90, 0, 34), blocStyle, UI.JAUNE)
local styleAvant, styleA = 0, -10
local function majStyle(t: number)
	local n = Style.nombre(Etat.enchainement, t)
	blocStyle.Visible = n >= Style.MINIMUM and blocVitesse.Visible
	if n >= Style.MINIMUM then
		if n > styleAvant then
			local palier = Style.palier(n)
			styleTexte.Text = `×{n}  {palier or ""}`
			if palier ~= Style.palier(styleAvant) then
				Sons.jouer("serie", { groupe = "Interface", volume = 0.35, vitesse = 1 + n * 0.03 })
			end
			styleA = t
		end
		-- le texte bat à chaque mouvement ajouté ; la couleur chauffe avec les paliers
		styleTexte.TextSize = 28 + 9 * math.clamp(1 - (t - styleA) / 0.16, 0, 1)
		styleTexte.TextColor3 = UI.BLANC:Lerp(UI.JAUNE, math.clamp((n - 3) / 6, 0, 1)):Lerp(UI.ROUGE, math.clamp((n - 9) / 6, 0, 0.6))
		styleJauge:regler(1 - (t - Etat.enchainement.quand) / Style.FENETRE)
	end
	styleAvant = n
end

--------------------------------------------------------------------------------
-- En haut au centre : mon score, le chrono, le score du premier (ou du second)
--------------------------------------------------------------------------------

local blocHaut = UI.boite({ Size = UDim2.fromOffset(284, 78), Position = UDim2.new(0.5, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0) }, racine)
local fondChrono = UI.cadre({ Size = UDim2.fromOffset(124, 48), Position = UDim2.fromOffset(80, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.12 }, blocHaut)
local chrono = UI.texte({ Size = UDim2.fromScale(1, 1), TextSize = 30, TextXAlignment = AUCUN }, fondChrono)
local objectif = UI.ombre(UI.texte({ Size = UDim2.fromOffset(124, 20), Position = UDim2.fromOffset(80, 50), TextSize = 16, Font = UI.TEXTE, TextXAlignment = AUCUN }, blocHaut))
type Camp = { nom: TextLabel, score: TextLabel }
local function camp(x: number, couleur: Color3): Camp
	local carre = UI.cadre({ Size = UDim2.fromOffset(80, 48), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = couleur }, blocHaut)
	return {
		score = UI.texte({ Size = UDim2.fromScale(1, 1), Font = UI.TITRE, TextSize = 38, TextXAlignment = AUCUN }, carre),
		nom = UI.ombre(UI.texte({ Size = UDim2.fromOffset(100, 20), Position = UDim2.fromOffset(x - 10, 50), TextSize = 16, TextXAlignment = AUCUN, TextTruncate = Enum.TextTruncate.AtEnd }, blocHaut)),
	}
end
local campMoi = camp(0, UI.ACCENT)
local campAutre = camp(204, Color3.fromRGB(196, 48, 38))
-- de chaque côté, les portraits : qui est en vie, qui mène
local barreScores = Scores.barre(racine)

--------------------------------------------------------------------------------
-- En haut à gauche : la mini-carte (le nord est en haut ; les adversaires proches sont en rouge)
--------------------------------------------------------------------------------

local COTE = 208
local PORTEE_RADAR = 150
local blocPlan = UI.cadre({ Size = UDim2.fromOffset(COTE, COTE), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, ClipsDescendants = true }, racine)
-- sous les boutons de Roblox
local function placerPlan()
	local _, bas = UI.boutonsRoblox()
	blocPlan.Position = UDim2.fromOffset(40, math.max(28, bas + 12))
end
placerPlan()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerPlan)
local fondPlan = UI.boite({ Size = UDim2.fromScale(1, 1) }, blocPlan)
local reperes = UI.boite({ Size = UDim2.fromScale(1, 1), ZIndex = 3 }, blocPlan)
local function majPlan()
	UI.vider(fondPlan)
	CartesUI.plan(fondPlan, tostring(ReplicatedStorage:GetAttribute("Carte") or ""), COTE, UI.CLAIR, Color3.fromRGB(148, 152, 160), 0.1)
end
ReplicatedStorage:GetAttributeChangedSignal("Carte"):Connect(majPlan)
majPlan()
local flecheMoi = UI.cadre({ Size = UDim2.fromOffset(3, 16), AnchorPoint = MILIEU, BackgroundColor3 = UI.BLANC }, reperes)
local pointMoi = UI.cadre({ Size = UDim2.fromOffset(9, 9), AnchorPoint = MILIEU, BackgroundColor3 = UI.BLANC }, reperes)
UI.arrondi(pointMoi, 5)
local pointsAdverses: { Frame } = {}
local moiMeme: Instance = joueur

local function surPlan(p: Vector3): UDim2
	local e = COTE / (CartesUI.DEMI * 2)
	return UDim2.fromOffset(math.clamp((p.X + CartesUI.DEMI) * e, 4, COTE - 4), math.clamp((p.Z + CartesUI.DEMI) * e, 4, COTE - 4))
end

local function majRadar(ici: Vector3)
	pointMoi.Position = surPlan(ici)
	local regard = camera.CFrame.LookVector
	local plat = Vector3.new(regard.X, 0, regard.Z)
	if plat.Magnitude > 0.01 then
		plat = plat.Unit
		flecheMoi.Position = pointMoi.Position + UDim2.fromOffset(plat.X * 9, plat.Z * 9)
		flecheMoi.Rotation = math.deg(math.atan2(plat.X, -plat.Z))
	end
	local n = 0
	for _, c in Combattants.tous() do
		local perso = if c ~= moiMeme then Combattants.personnage(c) else nil
		local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		if corps and hum and hum.Health > 0 then
			local p = corps.CFrame.Position
			if (p - ici).Magnitude < PORTEE_RADAR then
				n += 1
				if not pointsAdverses[n] then
					local nouveau = UI.cadre({ Size = UDim2.fromOffset(8, 8), AnchorPoint = MILIEU, BackgroundColor3 = UI.ROUGE }, reperes)
					UI.arrondi(nouveau, 4)
					pointsAdverses[n] = nouveau
				end
				local point = pointsAdverses[n]
				point.Position = surPlan(p)
				point.Visible = true
			end
		end
	end
	for i = n + 1, #pointsAdverses do
		pointsAdverses[i].Visible = false
	end
end

--------------------------------------------------------------------------------
-- Fil des éliminations (en haut à droite)
--------------------------------------------------------------------------------

local fil = UI.boite({ Size = UDim2.fromOffset(460, 220), Position = UDim2.new(1, -40, 0, 104), AnchorPoint = Vector2.new(1, 0) }, racine)
UI.liste(fil, true, 3, Enum.HorizontalAlignment.Right)
local ordreFil = 0

local function largeur(t: string, taille: number): number
	return (utf8.len(t) or #t) * taille * 0.52 + 6
end

local function ajouterAuFil(info: any, moi: boolean)
	ordreFil += 1
	local arme = NOMS_ARMES[info.arme] or tostring(info.arme)
	local silhouette = Armes.liste[tostring(info.arme)] ~= nil
	local t1, t2 = tostring(info.nomTueur or ""), tostring(info.nomVictime or "")
	local seul = info.nomTueur == nil or info.tueur == info.victime
	if seul then
		t1 = ""
	end
	local l1, lA, l2 = if seul then 0 else largeur(t1, 19), (if silhouette then 48 else largeur(arme, 16)) + (if info.tete then 22 else 0), largeur(t2, 19)
	local fond = if not moi then NOIR elseif info.tueur == joueur then UI.ACCENT else Color3.fromRGB(196, 48, 38)
	local ligne = UI.cadre({ Size = UDim2.fromOffset(l1 + lA + l2 + 44, 32), LayoutOrder = -ordreFil, BackgroundColor3 = fond, BackgroundTransparency = if moi then 0.1 else 0.5 }, fil)
	UI.texte({ Size = UDim2.new(0, l1, 1, 0), Position = UDim2.fromOffset(12, 0), Text = t1, TextSize = 19 }, ligne)
	if silhouette then
		Icones.creer(ligne, tostring(info.arme), 20, UI.BLANC, { Position = UDim2.fromOffset(l1 + 22, 6) })
	else
		UI.texte({ Size = UDim2.new(0, lA, 1, 0), Position = UDim2.fromOffset(l1 + 22, 0), Text = arme, TextSize = 16, Font = UI.TEXTE, TextColor3 = if moi then UI.BLANC else UI.GRIS }, ligne)
	end
	if info.tete then -- une petite cible : tir dans la tête
		Icones.creer(ligne, "tete", 18, UI.JAUNE, { Position = UDim2.fromOffset(l1 + lA + 6, 7) })
	end
	UI.texte({ Size = UDim2.new(0, l2, 1, 0), Position = UDim2.fromOffset(l1 + lA + 32, 0), Text = t2, TextSize = 19 }, ligne)
	-- au doigt, les boutons sont juste en dessous : trois lignes au plus
	if Entrees.genre() == "Tactile" then
		for _, l in fil:GetChildren() do
			if l:IsA("Frame") and l.LayoutOrder > -ordreFil + 2 then
				l:Destroy()
			end
		end
	end
	task.delay(6, function()
		if ligne.Parent then
			ligne:Destroy()
		end
	end)
end

--------------------------------------------------------------------------------
-- Messages au centre
--------------------------------------------------------------------------------

-- un voile derrière, qui s'efface sur les côtés : on lit aussi sur un mur clair ou un ciel de jour
local voileMessage = UI.cadre({ Name = "VoileMessage", Size = UDim2.fromOffset(900, 64), Position = UDim2.new(0.5, 0, 0.27, -34), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 1 }, racine)
UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, voileMessage)
local message = UI.texte({ Size = UDim2.fromOffset(1200, 60), Position = UDim2.fromScale(0.5, 0.27), AnchorPoint = MILIEU, Font = UI.TITRE, TextSize = 54, TextXAlignment = AUCUN, TextTransparency = 1 }, racine)
local sousMessage = UI.texte({ Size = UDim2.fromOffset(820, 48), Position = UDim2.new(0.5, 0, 0.27, 50), AnchorPoint = MILIEU, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = 22, Font = UI.TEXTE, TextXAlignment = AUCUN, TextTransparency = 1 }, racine)
local jetonMessage = 0

local function annoncer(titre: string, sous: string?, couleur: Color3?, duree: number?)
	jetonMessage += 1
	local jeton = jetonMessage
	local c = couleur or UI.BLANC
	message.Text, message.TextColor3, message.TextTransparency, message.TextSize = titre, c, 0, 62
	sousMessage.Text, sousMessage.TextTransparency = sous or "", 0
	UI.anim(message, 0.18, { TextSize = 54 })
	local long = utf8.len(sousMessage.Text) or 0
	voileMessage.Size = UDim2.fromOffset(900, if long == 0 then 68 elseif long <= 70 then 98 else 122)
	UI.anim(voileMessage, 0.15, { BackgroundTransparency = 0.45 })
	task.delay(duree or 2.5, function()
		if jeton == jetonMessage then
			UI.anim(message, 0.35, { TextTransparency = 1 })
			UI.anim(sousMessage, 0.35, { TextTransparency = 1 })
			UI.anim(voileMessage, 0.35, { BackgroundTransparency = 1 })
		end
	end)
end

Etat.annoncer = annoncer

-- « ÉLIMINÉ Nova » sous le viseur
local confirmation = UI.texte({ Size = UDim2.fromOffset(700, 30), Position = UDim2.new(0.5, 0, 0.5, 128), AnchorPoint = MILIEU, TextSize = 27, TextXAlignment = AUCUN, TextTransparency = 1, RichText = true }, racine)
local jetonConfirmation = 0
local function confirmer(nom: string, tete: boolean, vol: number)
	jetonConfirmation += 1
	local jeton = jetonConfirmation
	nom = string.gsub(string.gsub(string.gsub(nom, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	confirmation.Text = `<font color="#EE483C">{if tete then "TIR EN TÊTE" else "ÉLIMINÉ"}</font>  {nom}` .. (if vol > 0 then `  <font color="#5CC484">+{vol} vie</font>` else "")
	confirmation.TextTransparency, confirmation.TextSize = 0, 33
	UI.anim(confirmation, 0.15, { TextSize = 27 })
	task.delay(1.8, function()
		if jeton == jetonConfirmation then
			UI.anim(confirmation, 0.3, { TextTransparency = 1 })
		end
	end)
end

-- Gains : petites lignes à droite du viseur
local gains = UI.boite({ Size = UDim2.fromOffset(320, 130), Position = UDim2.new(0.5, 130, 0.5, 44) }, racine)
UI.liste(gains, true, 3)
local ordreGain = 0
local NOUVELLES: { [string]: { icone: string, titre: string, couleur: Color3 } } = {
	niveau = { icone = "record", titre = "", couleur = UI.JAUNE },
	defi = { icone = "coche", titre = "DÉFI RÉUSSI", couleur = UI.VERT },
	semaine = { icone = "coffres", titre = "DÉFI DE LA SEMAINE", couleur = UI.JAUNE },
	titre = { icone = "medaille", titre = "NOUVEAU TITRE", couleur = UI.JAUNE },
	achat = { icone = "boutique", titre = "MERCI !", couleur = UI.VERT },
	pass = { icone = "medaille", titre = "PASS DE SAISON", couleur = UI.JAUNE },
	pass_fini = { icone = "medaille", titre = "NOUVEAU PASS DE SAISON", couleur = UI.JAUNE },
	parrain = { icone = "profil", titre = "TON AMI A JOUÉ !", couleur = UI.JAUNE },
	cadeau = { icone = "cadeau", titre = "CADEAU", couleur = UI.JAUNE },
}
Remotes.Gain.OnClientEvent:Connect(function(genre: any, t: any, valeur: any)
	local n = NOUVELLES[genre]
	if n then
		local titre = if genre == "niveau" then `NIVEAU {valeur}` else n.titre
		local texte = if genre == "defi" then `{t}   +{valeur} {Economie.MONNAIE}` elseif genre == "semaine" then "Un coffre de la forge t'attend !" elseif genre == "titre" then `« {t} » : à choisir dans ton profil`
			elseif genre == "pass" then `Niveau {valeur} : ta récompense t'attend dans le menu`
			elseif genre == "pass_fini" then `L'ancien est fini : {valeur} récompenses t'ont été données`
			elseif genre == "parrain" then `+{valeur} {Economie.MONNAIE} et un coffre pour toi`
			else tostring(t)
		if gui.Enabled and not Etat.duel then
			annoncer(titre, texte, n.couleur, 3)
			Sons.jouer(if genre == "niveau" then "partie_fin" else "serie", { groupe = "Interface", volume = 0.7 })
		else
			Nouveautes.dire(n.icone, titre, texte, n.couleur) -- menu, ou duel : dit sur l'écran de fin
		end
		return
	end
	ordreGain += 1
	local l = UI.boite({ Size = UDim2.fromOffset(320, 22), LayoutOrder = ordreGain }, gains)
	local a = UI.riche({ Size = UDim2.fromOffset(80, 24), Text = `+{valeur} {Economie.SYMBOLE}`, TextSize = 20, TextColor3 = UI.JAUNE, Ombre = true }, l)
	local b = UI.texte({ Size = UDim2.fromOffset(230, 22), Position = UDim2.fromOffset(84, 0), Text = tostring(t), TextSize = 18, Font = UI.TEXTE }, l)
	task.delay(1.9, function()
		a:transparence(1, 0.35)
		UI.anim(b, 0.35, { TextTransparency = 1 })
		task.wait(0.4)
		l:Destroy()
	end)
end)

-- Grand compte à rebours
local compteGrand = UI.ombre(UI.texte({ Size = UDim2.fromOffset(700, 200), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = MILIEU, Font = UI.TITRE, TextSize = 150, TextXAlignment = AUCUN, TextTransparency = 1 }, racine))
local function grand(t: string, couleur: Color3)
	compteGrand.Text, compteGrand.TextColor3, compteGrand.TextTransparency, compteGrand.TextSize = t, couleur, 0, 170
	UI.anim(compteGrand, 0.85, { TextSize = 90, TextTransparency = 1 })
end
Etat.compter = grand

--------------------------------------------------------------------------------
-- Écran de mort
--------------------------------------------------------------------------------

local ecranMort = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, racine)
local bandeauMort = UI.cadre({ Size = UDim2.new(1, 0, 0, 190), Position = UDim2.fromScale(0, 0.62), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1 }, ecranMort)
local mortTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 20), TextSize = 20, TextColor3 = UI.ROUGE, TextXAlignment = AUCUN }, bandeauMort)
local mortNom = UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 44), Font = UI.TITRE, TextSize = 62, TextXAlignment = AUCUN }, bandeauMort)
local mortArme = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 106), Font = UI.TEXTE, TextSize = 20, TextXAlignment = AUCUN }, bandeauMort)
local mortReste = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 158), TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, bandeauMort)
local mortVie = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 131), TextSize = 20, TextXAlignment = AUCUN }, bandeauMort)
local mortJauge = UI.jauge(UDim2.new(1, 0, 0, 5), UDim2.new(0, 0, 1, -5), bandeauMort, UI.BLANC)
local mortA = -100

--------------------------------------------------------------------------------
-- Tableau des scores (Tab)
--------------------------------------------------------------------------------

local tableau = Scores.tableau(racine)
local function remplirTableau()
	local duel = Etat.duel
	if duel then
		tableau:maj(Combattants.classement(duel.Name), UI.duree((tonumber(duel:GetAttribute("FinPhase")) or 0) - workspace:GetServerTimeNow()), duel)
	else
		tableau:maj(Combattants.classement(), chrono.Text)
	end
end

--------------------------------------------------------------------------------
-- Aide des touches (H)
--------------------------------------------------------------------------------

local aide = UI.panneau({ Size = UDim2.fromOffset(372, 462), Position = UDim2.fromOffset(40, 252), BackgroundTransparency = 0.12, Visible = false }, racine)
UI.section("Comment jouer", UDim2.fromOffset(20, 16), aide)
local lignesAide = UI.boite({ Size = UDim2.fromScale(1, 1) }, aide)
local aideCourte = false -- premiers duels : l'essentiel seulement (H : tout)
local function ecrireAide()
	UI.vider(lignesAide)
	local E = Entrees.touche
	local lignes: { { string } } = {
		{ E("courir"), "courir", "courir" },
		{ E("saut"), "saut, double saut", "saut" },
		{ `{E("saut")} tenu`, "sauts enchaînés" },
		{ "Longer un mur", "course murale" },
		{ `{E("saut")} au mur`, "saut mural" },
		{ E("glisser"), "glisser, plonger", "glisser" },
		{ E("dash"), "dash", "dash" },
		{ E("grappin"), "grappin (illimité en l'air)", "grappin" },
		{ E("viser"), "viser (en l'air, on plane)", "viser" },
		{ E("armes"), "changer d'arme", "armes" },
		{ E("recharger"), "recharger", "recharger" },
		{ E("scores"), "scores", "scores" },
		{ E("menu"), "menu, arsenal, boutique", "menu" },
	}
	if Entrees.genre() == "Tactile" then
		table.insert(lignes, 10, { "AUTO", "l'arme tire toute seule", "tirer" })
	end
	if aideCourte then
		lignes = {
			{ E("courir"), "courir", "courir" },
			{ E("tirer"), "tirer", "tirer" },
			{ E("saut"), "saut, double saut", "saut" },
			{ E("glisser"), "glisser, plonger", "glisser" },
			{ E("grappin"), "grappin", "grappin" },
		}
		if Entrees.genre() == "Clavier" then
			table.insert(lignes, { "H", "toutes les touches" })
		end
	end
	-- au doigt, l'aide s'arrête au-dessus de la vie
	local pas = if Entrees.genre() == "Tactile" then 23 else 30
	aide.Size = UDim2.fromOffset(372, 72 + #lignes * pas)
	for i, l in lignes do
		local y = 54 + (i - 1) * pas
		local ligne = UI.riche({ Size = UDim2.fromOffset(126, 26), Position = UDim2.fromOffset(20, y), Text = l[1], TextSize = 18 }, lignesAide)
		ligne:icone(if l[3] then Entrees.icone(l[3]) else nil)
		UI.texte({ Size = UDim2.fromOffset(212, 26), Position = UDim2.fromOffset(150, y), Text = l[2], TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS }, lignesAide)
	end
end
ecrireAide()

-- Au doigt, les coins du bas sont pris par les pouces et les boutons : la vie et les munitions se posent
-- au-dessus des cases des armes, en bas au centre. Le dash et le grappin se lisent sur leurs boutons.
local function placerSelonEntree()
	local tactile = Entrees.genre() == "Tactile"
	local bas = -(Etat.hautArmes / UI.facteur() + 14)
	local milieu = Etat.milieuArmes / UI.facteur()
	blocVie.Position = if tactile then UDim2.new(0.5, milieu + 24, 1, bas) else UDim2.new(0, 40, 1, -36)
	blocVie.AnchorPoint = if tactile then Vector2.new(1, 1) else Vector2.new(0, 1)
	blocArme.Position = if tactile then UDim2.new(0.5, milieu + 220, 1, bas + 6) else UDim2.new(1, -40, 1, -36)
	-- (téléphone peu large : à droite, les gains passeraient sous le bouton VISER)
	gains.Position = UDim2.new(0.5, if tactile and UI.etroit() then -430 else 130, 0.5, 44)
	blocStyle.Position = UDim2.new(0.5, 0, 1, if tactile then bas - 100 else -118)
	fil.Position = if tactile then UDim2.new(1, -40, 0, math.max(150, (if UI.telephone() then 60 else 103) / UI.facteur() + 14)) else UDim2.new(1, -40, 0, 104)
	for _, x in { vitesseTexte, modeTexte, dashTexte.cadre, grappinTexte.cadre, dashs[1].fond, dashs[2].fond, jaugeGrappin.fond } :: { GuiObject } do
		x.Visible = not tactile
	end
	-- duel à arme imposée : une seule ligne, juste au-dessus des munitions
	local imposee = joueur:GetAttribute("ArmeImposee")
	for i, nom in Armes.ORDRE do
		local c = cases[nom]
		c.cadre.Visible = not tactile and (imposee == nil or imposee == nom)
		c.cadre.Position = UDim2.new(1, 0, 0, 24 + ((if imposee then #Armes.ORDRE else i) - 1) * 35)
	end
	dashTexte:texte(if tactile then "Dash" else Entrees.touche("dash"))
	ecrireAide()
end
Entrees.surChangement(placerSelonEntree)
Etat.surPlaceTactile = placerSelonEntree
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerSelonEntree)
joueur:GetAttributeChangedSignal("ArmeImposee"):Connect(placerSelonEntree)
placerSelonEntree()
local jetonAide = 0
local function montrerAide(duree: number?, courte: boolean?)
	jetonAide += 1
	aideCourte = courte == true
	ecrireAide()
	local jeton = jetonAide
	aide.Position = if Entrees.genre() == "Tactile" then blocPlan.Position + UDim2.fromOffset(COTE + 12, 0) else blocPlan.Position + UDim2.fromOffset(0, COTE + 12)
	aide.Visible = true
	if duree then
		task.delay(duree, function()
			if jeton == jetonAide then
				aide.Visible = false
			end
		end)
	end
end

local function montrerScores(oui: boolean)
	tableau.cadre.Visible = oui and gui.Enabled
	if tableau.cadre.Visible then
		remplirTableau()
	end
end
Etat.commandes.Scores = montrerScores

UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if e.KeyCode == Enum.KeyCode.Tab or e.KeyCode == Enum.KeyCode.ButtonSelect then
		montrerScores(true)
	elseif e.KeyCode == Enum.KeyCode.H and not pris and gui.Enabled then
		if aide.Visible and not aideCourte then
			aide.Visible = false
		else
			montrerAide(nil)
		end
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	if e.KeyCode == Enum.KeyCode.Tab or e.KeyCode == Enum.KeyCode.ButtonSelect then
		montrerScores(false)
	end
end)

--------------------------------------------------------------------------------
-- Événements du serveur
--------------------------------------------------------------------------------

Remotes.Touche.OnClientEvent:Connect(function(degats: number, tete: boolean, elimine: boolean)
	local couleur = if elimine then UI.ROUGE elseif tete then UI.JAUNE else UI.BLANC
	for _, b in branchesMarqueur do
		b.BackgroundColor3 = couleur
	end
	local t = os.clock()
	toucheA, toucheForte = t, elimine
	if elimine then
		Vibrations.choc(0.55, 0.9, 0.2)
	end
	Sons.jouer(if elimine then "elimination" elseif tete then "touche_tete" else "touche", { groupe = "Interface", variation = if elimine then 0 else 0.05 })
	cumulDegats = if t - cumulA < 0.9 then cumulDegats + degats else degats
	cumulA = t
	degatsTexte.Text = tostring(math.floor(cumulDegats + 0.5))
	degatsTexte.TextColor3 = couleur
	degatsTexte.TextTransparency, degatsTexte.TextSize = 0, 34
	UI.anim(degatsTexte, 0.12, { TextSize = 28 })
end)

Remotes.Degats.OnClientEvent:Connect(function(source: Vector3, degats: number)
	local intensite = math.clamp(degats / 60, 0.25, 0.8)
	Sons.jouer("degats", { variation = 0.08, volume = math.clamp(degats / 40, 0.5, 1) })
	if Reglages.valeurs.secousses then
		Etat.secousse += Vector2.new(intensite * 0.7, (math.random() - 0.5) * intensite * 1.2)
	end
	Vibrations.choc(intensite, intensite * 0.6, 0.16)
	voileDegats.force = math.min(1, voileDegats.force + intensite)
	for _, a in arcs do -- le même tireur : on ravive son arc
		if (a.source - source).Magnitude < 12 then
			a.source, a.fin, a.force = source, os.clock() + 1.3, math.min(1, a.force + intensite)
			return
		end
	end
	local c = UI.boite({ Size = UDim2.fromOffset(0, 0), Position = CENTRE }, racine)
	for k = -3, 3 do -- un arc fait de petits morceaux
		local ang = math.rad(k * 6)
		local m = UI.cadre({ Size = UDim2.fromOffset(17, 9 - math.abs(k) * 1.6), Position = UDim2.fromOffset(math.sin(ang) * 150, -math.cos(ang) * 150), AnchorPoint = MILIEU, Rotation = k * 6, BackgroundColor3 = UI.ROUGE }, c)
		UI.arrondi(m, 3)
	end
	table.insert(arcs, { source = source, fin = os.clock() + 1.3, cadre = c, force = intensite })
end)

-- Séries : plusieurs éliminations rapprochées, ou sans mourir
local MULTIPLES = { [2] = "DOUBLE ÉLIMINATION", [3] = "TRIPLE ÉLIMINATION", [4] = "QUADRUPLE ÉLIMINATION" }
local SERIES = { [3] = "SÉRIE DE 3", [5] = "INARRÊTABLE", [8] = "LÉGENDAIRE", [12] = "DIVIN" }
local rapprochees, derniereElim = 0, -10

Remotes.Elimination.OnClientEvent:Connect(function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local jeSuisTueur = info.tueur == joueur and info.victime ~= joueur
	local jeSuisVictime = info.victime == joueur
	ajouterAuFil(info, jeSuisTueur or jeSuisVictime)
	local serie = if typeof(info.serie) == "number" then info.serie else 0
	if jeSuisTueur then
		local t = os.clock()
		rapprochees = if t - derniereElim < 4 then rapprochees + 1 else 1
		derniereElim = t
		confirmer(tostring(info.nomVictime), info.tete == true, tonumber(info.vol) or 0)
		local multiple = MULTIPLES[math.min(rapprochees, 4)]
		if multiple or SERIES[serie] then
			annoncer(multiple or SERIES[serie], if multiple then SERIES[serie] else "sans mourir", UI.JAUNE, 1.8)
			Sons.jouer("serie", { groupe = "Interface", vitesse = 1 + 0.08 * math.min(rapprochees, 4) })
		end
	elseif jeSuisVictime then
		rapprochees = 0
		mortA = os.clock()
		if info.tueur and info.tueur ~= joueur then
			mortTitre.Text = "ÉLIMINÉ PAR"
			mortNom.Text = tostring(info.nomTueur)
			local skin = Assembleur.skin(info.skin)
			mortArme.Text = `{NOMS_ARMES[info.arme] or ""}  –  {skin.nom}` .. (if info.tete then ", dans la tête" else "")
			mortArme.TextColor3 = skin.couleurRarete:Lerp(UI.BLANC, 0.4)
			local reste = tonumber(info.reste) or 0
			mortVie.Text = if reste > 0 then `Vie restante : {reste}` else "Vous tombez en même temps"
			mortVie.TextColor3 = if reste > 0 and reste <= 30 then UI.JAUNE else UI.BLANC -- (tout près !)
		else
			mortTitre.Text = "ÉLIMINÉ"
			mortNom.Text = "Par toi-même"
			mortArme.Text = ""
			mortVie.Text = ""
		end
	elseif info.nomTueur and serie >= 5 and SERIES[serie] then
		annoncer(SERIES[serie], `{info.nomTueur} enchaîne {serie} éliminations`, UI.BLANC, 1.8)
	end
end)

-- un duel commence ou finit : les éliminations d'avant ne concernent plus cet endroit
joueur:GetAttributeChangedSignal("Duel"):Connect(function()
	for _, ligne in fil:GetChildren() do
		if ligne:IsA("GuiObject") then
			ligne:Destroy()
		end
	end
end)

--------------------------------------------------------------------------------
-- Mise à jour à chaque image
--------------------------------------------------------------------------------

local etatPrecedent = ""
local dernierCompte = -1
local prochainLent = 0
local prochainPlan = 0
local premiereFois = true
local modeAnnonce = ""
local lignesVisibles = false
local ecartMire = 0

local function majScore()
	local but = Modes.actuel().but
	objectif.Text = `Premier à {but}`
	local classement = Combattants.classement()
	barreScores:maj(classement)
	local rang = table.find(classement, joueur :: Instance) or 1
	local rival = if rang == 1 then classement[2] else classement[1]
	local moi = Combattants.points(joueur)
	campMoi.nom.Text = `Toi ({rang}{if rang == 1 then "er" else "e"})`
	campMoi.score.Text = tostring(moi)
	campAutre.nom.Text = if rival then Combattants.nom(rival) else ""
	campAutre.score.Text = if rival then tostring(Combattants.points(rival)) else ""
end

local prochaineCase, derniereCase = 0, ""
local function majArme(t: number)
	local arme = Armes.liste[Etat.arme]
	if not arme then
		return
	end
	local reste = Etat.munitions[arme.nom] or 0
	munitions.Text = tostring(reste)
	munitions.TextColor3 = if reste == 0 then UI.ROUGE elseif reste <= arme.chargeur * 0.25 then UI.JAUNE else UI.BLANC
	chargeur.Text = `/{arme.chargeur}`
	recharge.fond.Visible = Etat.enRecharge and gui.Enabled
	if Etat.enRecharge then
		recharge:regler((t - Etat.debutRecharge) / math.max(0.05, Etat.finRecharge - Etat.debutRecharge))
	end
	if t < prochaineCase and arme.nom == derniereCase then
		return
	end
	prochaineCase, derniereCase = t + 0.2, arme.nom
	for nom, c in cases do
		local actif = nom == arme.nom
		c.cadre.BackgroundColor3 = if actif then UI.BLANC else NOIR
		c.cadre.BackgroundTransparency = if actif then 0.05 else 0.6
		local encre = if actif then UI.FOND else UI.BLANC
		if c.montre ~= actif then
			c.montre = actif
			c.texte.TextColor3, c.numero.TextColor3, c.reste.TextColor3 = encre, encre, encre
			c.icone:couleur(encre)
		end
		c.reste.Text = tostring(Etat.munitions[nom] or 0)
	end
end

local function majMouvement(t: number)
	local v = Etat.vitesse
	vitesseTexte.Text = tostring(math.floor(v + 0.5))
	vitesseTexte.TextColor3 = UI.BLANC:Lerp(UI.JAUNE, math.clamp((v - 45) / 45, 0, 1))
	modeTexte.Text = MODES[Etat.mode] or ""
	for i, d in dashs do
		if i <= Etat.chargesDash then
			d:regler(1)
			d.barre.BackgroundTransparency = 0
			-- charge rendue par une élimination stylée : elle brille un instant
			d.barre.BackgroundColor3 = UI.JAUNE:Lerp(UI.BLANC, if i == Etat.chargesDash then math.clamp((t - Etat.dashOffert) / 0.8, 0, 1) else 1)
		elseif i == Etat.chargesDash + 1 then
			d:regler(1 - (Etat.prochaineChargeDash - t) / Etat.rechargeDash)
			d.barre.BackgroundTransparency = 0.5
		else
			d:regler(0)
		end
	end
	local attente = Etat.grappinPretA - t
	jaugeGrappin:regler(if attente > 0 then 1 - attente / Config.MOUVEMENT.GRAPPIN_RECHARGE else 1)
	jaugeGrappin.barre.BackgroundTransparency = if attente > 0 then 0.5 else 0
	local ecrit = (if Entrees.genre() == "Tactile" then "Grappin" else Entrees.touche("grappin")) .. (if attente <= 0 and Etat.mode ~= "Sol" and Etat.mode ~= "Glissade" then "  ∞" else "")
	if ecrit ~= grappinEcrit then
		grappinEcrit = ecrit
		grappinTexte:texte(ecrit)
	end
end

local function majVie(dt: number, vie: number, max: number)
	vieChiffre.Text = tostring(math.ceil(vie))
	local faible = vie / max < 0.35
	vieChiffre.TextColor3 = if faible then UI.ROUGE else UI.BLANC
	if vie > vieAvant + 8 and vieAvant > 0 then
		voileSoin.force = 0.7
	end
	vieAvant = vie
	vieFantome = if vie >= vieFantome then vie else math.max(vie, vieFantome - dt * 70)
	viePleine.Size = UDim2.fromScale(math.clamp(vie / max, 0, 1), 1)
	viePleine.BackgroundColor3 = if faible then UI.ROUGE else UI.BLANC
	viePerte.Size = UDim2.fromScale(math.clamp(vieFantome / max, 0, 1), 1)
	viePerte.BackgroundTransparency = if faible then 0.5 else 0
	vieAide.Text = if vie >= max or vie <= 0 then "" elseif faible then "Cherche une croix de soin" else "Mets-toi à couvert"
end

local function majVoile(v: Voile, dt: number, minimum: number)
	v.force = math.max(minimum, v.force - dt * 1.5)
	for _, b in v.bords do
		b.BackgroundTransparency = 1 - v.force * 0.8
	end
end

local function majPartie()
	local etat = tostring(ReplicatedStorage:GetAttribute("EtatPartie") or "EnCours")
	local reste = (tonumber(ReplicatedStorage:GetAttribute("FinPhase")) or 0) - workspace:GetServerTimeNow()
	chrono.Text = UI.duree(reste)
	chrono.TextColor3 = if etat == "EnCours" and reste < 30 then UI.ROUGE else UI.BLANC
	local visible = gui.Enabled and Etat.entrainement == nil and Etat.duel == nil
	if etat == "Depart" then
		local n = math.ceil(reste)
		if n ~= dernierCompte and n >= 1 and n <= 3 and visible then
			grand(tostring(n), UI.BLANC)
			Sons.jouer("compte", { groupe = "Interface" })
		end
		dernierCompte = n
		if etatPrecedent ~= "Depart" and visible then
			annoncer(UI.majuscules(tostring(ReplicatedStorage:GetAttribute("NomCarte") or "PRÉPARE-TOI")), `{Modes.actuel().nom} : {Modes.actuel().regle}`, UI.BLANC, 3)
		end
	elseif etat == "EnCours" and etatPrecedent == "Depart" and visible then
		grand("GO !", UI.BLANC)
		Sons.jouer("partie_debut", { groupe = "Interface" })
	elseif etat == "Fin" and etatPrecedent ~= "Fin" and etatPrecedent ~= "" and not Etat.menuPrincipal and Etat.duel == nil then
		Sons.jouer("partie_fin", { groupe = "Interface" })
	end
	etatPrecedent = etat
end

RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	local visible = not Etat.menuPrincipal and not Etat.pageOuverte and not Etat.bilanOuvert and not Etat.resultatOuvert and not Etat.hudCache
	if gui.Enabled ~= visible then
		gui.Enabled = visible
		tableau.cadre.Visible = false
		if visible and premiereFois and Etat.entrainement == nil then
			premiereFois = false
			-- (au doigt, jamais : les boutons sont déjà à l'écran, et la liste en cachait la moitié)
			if Entrees.genre() ~= "Tactile" then
				montrerAide(if Etat.duel then 9 else 14, Etat.duel ~= nil and Etat.duel:GetAttribute("Debut") ~= nil)
			end
			if Etat.duel then
				modeAnnonce = "" -- la présentation du duel est dans Duel.client.luau
			elseif Sons.etat() == "ok" or Sons.etat() == "chargement" then
				annoncer("BIENVENUE DANS L'ARÈNE", if Modes.actuel().id == "Melee" then "Cours, glisse, saute sur les murs… et ne t'arrête jamais." else Modes.actuel().regle, UI.BLANC, 3)
			else
				annoncer("PAS DE SON", Sons.explication(), UI.JAUNE, 7)
			end
			modeAnnonce = if Etat.duel then "" else Modes.actuel().id
		elseif visible and Etat.entrainement == nil and Etat.duel == nil and modeAnnonce ~= Modes.actuel().id then
			modeAnnonce = Modes.actuel().id -- on a changé de mode dans le menu
			annoncer(Modes.actuel().nom, Modes.actuel().regle, UI.BLANC, 3)
		end
	end
	majPartie()
	-- à l'entraînement, le score et la carte de la partie ne servent à rien
	-- en duel, le score des manches a son propre affichage (Duel.client.luau)
	local duel = Etat.duel
	local arene = Etat.entrainement == nil and duel == nil
	blocHaut.Visible, blocPlan.Visible, fil.Visible = arene, arene, Etat.entrainement == nil
	barreScores:montrer(arene)

	local perso = joueur.Character
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	local vie = if hum then math.max(0, hum.Health) else 0
	local max = if hum then math.max(1, hum.MaxHealth) else 100
	local vivant = vie > 0
	local ratioVie = if vivant then vie / max else 1
	local faible = if ratioVie < 0.35 then 1 - ratioVie / 0.35 else 0
	local forceVitesse = if Reglages.valeurs.lignesVitesse then math.clamp((Etat.vitesse - 55) / 55, 0, 1) else 0
	couleursEcran.Saturation = if visible then -0.55 * faible + forceVitesse * 0.12 - (if vivant then 0 else 0.7) else 0
	couleursEcran.TintColor = Color3.new(1, 1 - faible * 0.15, 1 - faible * 0.15)
	if not visible then
		return
	end

	majVie(dt, vie, max)
	majArme(t)
	majMouvement(t)
	majStyle(t)
	if t >= prochainLent then
		prochainLent = t + 0.25
		majScore()
		if tableau.cadre.Visible then
			remplirTableau()
		end
	end

	-- mini-carte, dix fois par seconde
	local corps = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if t >= prochainPlan and corps then
		prochainPlan = t + 0.1
		majRadar(corps.CFrame.Position)
	end

	-- viseur
	-- (il montre la vraie précision : les balles tombent toujours à l'intérieur des branches)
	local ecart = math.tan(math.rad(Etat.dispersion)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2 / UI.facteur()
	ecartMire += (ecart - ecartMire) * (1 - math.exp(-24 * dt))
	mire:maj(2 + ecartMire)
	local avecLunette = Etat.zoomFov ~= nil and Etat.arme == "Aiguille" and vivant
	lunette.Visible = avecLunette
	mire.cadre.Visible = vivant and not Etat.vise
	pointVisee.Visible = vivant and Etat.vise and not avecLunette
	if avecLunette then
		local r = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 1000)
		lunetteDistance.Text = if r then `{math.floor(r.Distance)} studs` else ""
	end

	-- marqueur de touche : il s'ouvre puis se referme
	local age = t - toucheA
	local dureeMarqueur = if toucheForte then 0.45 else 0.2
	local q = math.clamp(age / dureeMarqueur, 0, 1)
	for i, b in branchesMarqueur do
		local ang = math.rad(45 + 90 * (i - 1))
		local d = (if toucheForte then 19 else 14) + 7 * (1 - q) ^ 2
		b.Position = UDim2.fromOffset(math.cos(ang) * d, math.sin(ang) * d)
		b.BackgroundTransparency = q ^ 3
	end
	if t - cumulA > 0.7 then
		degatsTexte.TextTransparency = math.min(1, degatsTexte.TextTransparency + dt * 4)
	end

	-- grappin
	local cible = Etat.cibleGrappin
	if cible and Etat.cibleGrappinAssistee then
		local pos, devant = camera:WorldToViewportPoint(cible)
		local s = UI.facteur()
		losange.Visible = devant and not Etat.cibleGrappinToit
		toit.Visible = devant and Etat.cibleGrappinToit and vivant and not Etat.zoomFov
		toit.Position = UDim2.fromOffset(pos.X / s, pos.Y / s - 8 + math.sin(t * 5) * 3)
		losange.Position = UDim2.fromOffset(pos.X / s, pos.Y / s)
		losange.Rotation = 45 + math.sin(t * 5) * 10
		portee.Visible = false
	else
		losange.Visible = false
		toit.Visible = false
		portee.Visible = cible ~= nil and not avecLunette and vivant
	end

	-- lignes de vitesse et voiles
	if forceVitesse > 0 or lignesVisibles then
		for _, l in lignesVitesse do
			l.phase = (l.phase + dt * (1.2 + forceVitesse * 3)) % 1
			local r = 0.36 + l.phase * 0.18
			l.cadre.Position = UDim2.fromScale(0.5 + math.cos(l.angle) * r, 0.5 + math.sin(l.angle) * r)
			l.cadre.BackgroundTransparency = 1 - forceVitesse * 0.45 * (1 - l.phase)
		end
		lignesVisibles = forceVitesse > 0
	end
	majVoile(voileDegats, dt, faible * (0.35 + 0.12 * math.sin(t * 6)))
	majVoile(voileSoin, dt, 0)

	-- arcs de dégâts
	local racinePerso = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	for i = #arcs, 1, -1 do
		local a = arcs[i]
		if t > a.fin or not racinePerso then
			a.cadre:Destroy()
			table.remove(arcs, i)
		else
			local vers = camera.CFrame:VectorToObjectSpace(a.source - racinePerso.Position)
			a.cadre.Rotation = math.deg(math.atan2(vers.X, -vers.Z))
			local transparence = 1 - math.clamp((a.fin - t) / 0.6, 0, 1) * (0.45 + 0.5 * a.force)
			for _, m in a.cadre:GetChildren() do
				(m :: Frame).BackgroundTransparency = transparence
			end
		end
	end

	-- mort
	local depuis = t - mortA
	-- en duel on ne revient qu'à la manche suivante : le bandeau s'efface pour laisser voir la suite
	local mort = not vivant and depuis < (if duel then 2.4 else Config.PARTIE.DELAI_REAPPARITION + 1.5)
	local jouable = if duel then vivant else not mort
	ecranMort.Visible = mort
	if mort and aide.Visible then
		aide.Visible = false -- le bandeau passe au même endroit
	end
	confirmation.Visible = not mort
	gains.Visible = not mort and Etat.entrainement == nil
	blocVitesse.Visible = jouable
	blocVie.Visible = jouable
	blocArme.Visible = jouable
	if mort and duel then
		mortJauge:regler(depuis / 2.4)
		mortReste.Text = if duel:GetAttribute("Etat") == "EnCours" then "Ton coéquipier se bat encore" else "La manche est finie"
	elseif mort then
		local reste = math.max(0, Config.PARTIE.DELAI_REAPPARITION - depuis)
		mortJauge:regler(depuis / Config.PARTIE.DELAI_REAPPARITION)
		mortReste.Text = if reste > 0 then `Retour dans l'arène dans {math.ceil(reste)} s` else "Retour dans l'arène…"
	end
end)
