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
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)
local Viseur = require(script.Parent.Viseur)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local gui, racine = UI.ecran("HUDVelocite", 1)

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

local NOMS_ARMES: { [string]: string } = { Vide = "LE VIDE" }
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
	local R = 360 -- rayon du rond
	for _, d in {
		{ UDim2.new(0.5, -R, 1, 0), UDim2.fromScale(0, 0) },
		{ UDim2.new(0.5, -R, 1, 0), UDim2.new(0.5, R, 0, 0) },
		{ UDim2.new(0, R * 2, 0.5, -R), UDim2.new(0.5, -R, 0, 0) },
		{ UDim2.new(0, R * 2, 0.5, -R), UDim2.new(0.5, -R, 0.5, R) },
	} do
		UI.cadre({ Size = d[1], Position = d[2], BackgroundColor3 = NOIR, BackgroundTransparency = 0.08 }, lunette)
	end
	-- un anneau très épais cache les coins entre le rond et le carré
	local anneau = UI.boite({ Size = UDim2.fromOffset(R * 2, R * 2), Position = CENTRE, AnchorPoint = MILIEU }, lunette)
	UI.arrondi(anneau, R)
	UI.contour(anneau, NOIR, 0.08, 150)
	local fin = UI.boite({ Size = UDim2.fromOffset(R * 2 - 16, R * 2 - 16), Position = CENTRE, AnchorPoint = MILIEU }, lunette)
	UI.arrondi(fin, R)
	UI.contour(fin, UI.VERT, 0.7, 1.5)
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local horizontal = d[1] ~= 0
		UI.cadre({ Size = if horizontal then UDim2.fromOffset(R - 60, 1.5) else UDim2.fromOffset(1.5, R - 60), Position = UDim2.new(0.5, d[1] * (R / 2 + 16), 0.5, d[2] * (R / 2 + 16)), AnchorPoint = MILIEU, BackgroundColor3 = UI.VERT, BackgroundTransparency = 0.15 }, lunette)
		UI.cadre({ Size = if horizontal then UDim2.fromOffset(150, 5) else UDim2.fromOffset(5, 150), Position = UDim2.new(0.5, d[1] * (R - 82), 0.5, d[2] * (R - 82)), AnchorPoint = MILIEU, BackgroundColor3 = NOIR }, lunette)
		for k = 1, 4 do
			UI.cadre({ Size = if horizontal then UDim2.fromOffset(1.5, 10) else UDim2.fromOffset(10, 1.5), Position = UDim2.new(0.5, d[1] * k * 42, 0.5, d[2] * k * 42), AnchorPoint = MILIEU, BackgroundColor3 = UI.VERT, BackgroundTransparency = 0.3 }, lunette)
		end
	end
	local p = UI.cadre({ Size = UDim2.fromOffset(5, 5), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.ROUGE }, lunette)
	UI.arrondi(p, 3)
end
local lunetteDistance = UI.texte({ Size = UDim2.fromOffset(120, 20), Position = UDim2.new(0.5, 22, 0.5, 18), TextSize = 14, TextColor3 = UI.VERT }, lunette)

--------------------------------------------------------------------------------
-- Autour du viseur
--------------------------------------------------------------------------------

local mire = Viseur.creer(racine)
local function majStyleViseur()
	mire:style(Reglages.valeurs.viseur, Reglages.valeurs.couleurViseur)
end
Reglages.surChangement(majStyleViseur)
majStyleViseur()

-- Marqueur de touche
local marqueur = UI.boite({ Size = UDim2.fromOffset(0, 0), Position = CENTRE }, racine)
local branchesMarqueur: { Frame } = {}
for i = 1, 4 do
	branchesMarqueur[i] = UI.cadre({ AnchorPoint = MILIEU, Size = UDim2.fromOffset(13, 3), Rotation = 45 + 90 * (i - 1), BackgroundColor3 = UI.BLANC, BackgroundTransparency = 1 }, marqueur)
end
local toucheA, toucheForte = -10, false

-- Dégâts infligés : les coups rapprochés s'additionnent
local degatsTexte = UI.texte({ Size = UDim2.fromOffset(160, 34), Position = UDim2.new(0.5, 34, 0.5, -52), TextSize = 26, TextTransparency = 1, TextStrokeTransparency = 1 }, racine)
local cumulDegats, cumulA = 0, -10

-- Grappin : losange sur le point jaune accroché, petit trait sous le viseur si une surface est à portée
local losange = UI.boite({ Size = UDim2.fromOffset(24, 24), AnchorPoint = MILIEU, Rotation = 45, Visible = false }, racine)
UI.contour(losange, UI.JAUNE, 0, 3)
local coeurLosange = UI.cadre({ Size = UDim2.fromOffset(7, 7), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.JAUNE }, losange)
UI.arrondi(coeurLosange, 1)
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

local SEGMENTS = 10
local blocVie = UI.panneau({ Size = UDim2.fromOffset(372, 92), Position = UDim2.new(0, 32, 1, -32), AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 0.35 }, racine)
local vieTrait = UI.cadre({ Size = UDim2.new(0, 5, 1, -24), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = UI.CYAN }, blocVie)
UI.arrondi(vieTrait, 3)
local vieChiffre = UI.texte({ Size = UDim2.fromOffset(110, 50), Position = UDim2.fromOffset(28, 10), Text = "100", Font = UI.TITRE, TextSize = 40 }, blocVie)
UI.texte({ Size = UDim2.fromOffset(60, 14), Position = UDim2.fromOffset(30, 62), Text = "VIE", TextSize = 12, TextColor3 = UI.GRIS }, blocVie)
local vieAide = UI.texte({ Size = UDim2.fromOffset(212, 14), Position = UDim2.fromOffset(146, 62), TextSize = 12, Font = UI.TEXTE, TextColor3 = UI.GRIS }, blocVie)
type Segment = { plein: Frame, perte: Frame }
local segments: { Segment } = {}
for i = 1, SEGMENTS do
	local s = UI.cadre({ Size = UDim2.fromOffset(18, 24), Position = UDim2.fromOffset(146 + (i - 1) * 21, 26), BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, blocVie)
	UI.arrondi(s, 3)
	local perte = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.ROUGE }, s)
	local plein = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.CYAN }, s)
	segments[i] = { plein = plein, perte = perte }
end
local vieFantome = 100 -- la partie rouge qui descend doucement après un coup
local vieAvant = 100

--------------------------------------------------------------------------------
-- En bas à droite : l'arme
--------------------------------------------------------------------------------

local blocArme = UI.panneau({ Size = UDim2.fromOffset(372, 126), Position = UDim2.new(1, -32, 1, -32), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 0.35 }, racine)
local armeTrait = UI.cadre({ Size = UDim2.new(0, 5, 1, -24), Position = UDim2.new(1, -17, 0, 12), BackgroundColor3 = UI.CYAN }, blocArme)
UI.arrondi(armeTrait, 3)
local nomArme = UI.texte({ Size = UDim2.fromOffset(200, 20), Position = UDim2.fromOffset(18, 14), Font = UI.TITRE, TextSize = 15 }, blocArme)
local nomSkin = UI.texte({ Size = UDim2.fromOffset(200, 16), Position = UDim2.fromOffset(18, 36), Font = UI.TEXTE, TextSize = 13 }, blocArme)
local munitions = UI.texte({ Size = UDim2.fromOffset(120, 46), Position = UDim2.new(1, -78, 0, 10), AnchorPoint = Vector2.new(1, 0), Font = UI.TITRE, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Right }, blocArme)
local chargeur = UI.texte({ Size = UDim2.fromOffset(50, 20), Position = UDim2.new(1, -24, 0, 30), AnchorPoint = Vector2.new(1, 0), TextSize = 16, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Left }, blocArme)
type Case = { cadre: Frame, texte: TextLabel, trait: Frame, reste: TextLabel }
local cases: { [string]: Case } = {}
for i, nom in Armes.ORDRE do
	local a = Armes.liste[nom]
	local c = UI.cadre({ Size = UDim2.fromOffset(78, 46), Position = UDim2.fromOffset(16 + (i - 1) * 83, 68), BackgroundColor3 = UI.CLAIR }, blocArme)
	UI.arrondi(c, 6)
	UI.texte({ Size = UDim2.fromOffset(16, 14), Position = UDim2.fromOffset(7, 5), Text = tostring(i), TextSize = 11, TextColor3 = UI.GRIS }, c)
	local reste = UI.texte({ Size = UDim2.fromOffset(40, 14), Position = UDim2.new(1, -7, 0, 5), AnchorPoint = Vector2.new(1, 0), TextSize = 11, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, c)
	local t = UI.texte({ Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 21), Text = a.affichage, TextSize = 12, TextXAlignment = AUCUN }, c)
	local trait = UI.cadre({ Size = UDim2.new(1, -16, 0, 3), Position = UDim2.new(0, 8, 1, -6), BackgroundColor3 = a.couleur }, c)
	cases[nom] = { cadre = c, texte = t, trait = trait, reste = reste }
end

--------------------------------------------------------------------------------
-- En bas au centre : vitesse, dash, grappin
--------------------------------------------------------------------------------

local blocVitesse = UI.boite({ Size = UDim2.fromOffset(360, 108), Position = UDim2.new(0.5, 0, 1, -28), AnchorPoint = Vector2.new(0.5, 1) }, racine)
local modeTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 16), TextSize = 13, TextColor3 = UI.CYAN, TextXAlignment = AUCUN }, blocVitesse)
local vitesseTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 16), Text = "0", Font = UI.TITRE, TextSize = 36, TextXAlignment = AUCUN }, blocVitesse)
local jaugeVitesse = UI.jauge(UDim2.fromOffset(200, 4), UDim2.fromOffset(80, 64), blocVitesse, UI.CYAN)
jaugeVitesse.fond.BackgroundTransparency = 0.4
UI.degrade(jaugeVitesse.barre, Color3.new(1, 1, 1), Color3.fromRGB(255, 120, 200), 0)
local dashs: { UI.Jauge } = {}
for i = 1, Config.MOUVEMENT.DASH_CHARGES do
	dashs[i] = UI.jauge(UDim2.fromOffset(56, 8), UDim2.fromOffset(44 + (i - 1) * 62, 78), blocVitesse, UI.CYAN)
end
local jaugeGrappin = UI.jauge(UDim2.fromOffset(118, 8), UDim2.fromOffset(198, 78), blocVitesse, UI.JAUNE)
UI.texte({ Size = UDim2.fromOffset(118, 14), Position = UDim2.fromOffset(44, 91), Text = `{UI.touche(Enum.KeyCode.Q)}   DASH`, TextSize = 11, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, blocVitesse)
local grappinTexte = UI.texte({ Size = UDim2.fromOffset(118, 14), Position = UDim2.fromOffset(198, 91), TextSize = 11, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, blocVitesse)
local MODES: { [string]: string } = { Glissade = "GLISSADE", Mur = "COURSE MURALE", Dash = "DASH", Grappin = "GRAPPIN", Escalade = "ESCALADE" }

--------------------------------------------------------------------------------
-- En haut au centre : chrono et score
--------------------------------------------------------------------------------

local blocHaut = UI.panneau({ Size = UDim2.fromOffset(520, 70), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.35 }, racine)
local chrono = UI.texte({ Size = UDim2.fromOffset(120, 34), Position = UDim2.new(0.5, -60, 0, 8), Font = UI.TITRE, TextSize = 26, TextXAlignment = AUCUN }, blocHaut)
local objectif = UI.texte({ Size = UDim2.fromOffset(140, 14), Position = UDim2.new(0.5, -70, 0, 46), TextSize = 11, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, blocHaut)
type Camp = { nom: TextLabel, score: TextLabel, jauge: UI.Jauge }
local function camp(xNom: number, xScore: number, couleur: Color3, droite: boolean): Camp
	local sens = if droite then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	return {
		nom = UI.texte({ Size = UDim2.fromOffset(124, 18), Position = UDim2.fromOffset(xNom, 12), TextSize = 14, TextXAlignment = sens, TextTruncate = Enum.TextTruncate.AtEnd }, blocHaut),
		score = UI.texte({ Size = UDim2.fromOffset(44, 30), Position = UDim2.fromOffset(xScore, 8), TextSize = 26, TextColor3 = couleur, TextXAlignment = AUCUN }, blocHaut),
		jauge = UI.jauge(UDim2.fromOffset(168, 6), UDim2.fromOffset(if droite then 336 else 16, 48), blocHaut, couleur),
	}
end
local campMoi = camp(16, 144, UI.CYAN, false)
local campAutre = camp(380, 332, UI.ROUGE, true)

--------------------------------------------------------------------------------
-- Fil des éliminations (en haut à droite)
--------------------------------------------------------------------------------

local fil = UI.boite({ Size = UDim2.fromOffset(460, 220), Position = UDim2.new(1, -24, 0, 20), AnchorPoint = Vector2.new(1, 0) }, racine)
UI.liste(fil, true, 5, Enum.HorizontalAlignment.Right)
local ordreFil = 0

local function largeur(t: string, taille: number): number
	return (utf8.len(t) or #t) * taille * 0.62 + 6
end

local function ajouterAuFil(info: any, moi: boolean)
	ordreFil += 1
	local arme = NOMS_ARMES[info.arme] or tostring(info.arme)
	local couleurArme = if info.skin then Assembleur.skin(info.skin).neon else UI.GRIS
	local t1, t2 = tostring(info.nomTueur or ""), tostring(info.nomVictime or "")
	local seul = info.nomTueur == nil or info.tueur == info.victime
	if seul then
		t1 = ""
	end
	local l1, lA, l2 = if seul then 0 else largeur(t1, 15), largeur(arme, 12) + (if info.tete then 24 else 8), largeur(t2, 15)
	local ligne = UI.cadre({ Size = UDim2.fromOffset(l1 + lA + l2 + 40, 30), LayoutOrder = -ordreFil, BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.3 }, fil)
	UI.arrondi(ligne, 6)
	if moi then
		UI.contour(ligne, if info.tueur == joueur then UI.CYAN else UI.ROUGE, 0.1, 2)
	end
	UI.texte({ Size = UDim2.new(0, l1, 1, 0), Position = UDim2.fromOffset(12, 0), Text = t1, TextSize = 15, TextColor3 = if info.tueur == joueur then UI.CYAN else UI.BLANC }, ligne)
	local badge = UI.cadre({ Size = UDim2.fromOffset(lA, 20), Position = UDim2.fromOffset(l1 + 18, 5), BackgroundColor3 = couleurArme, BackgroundTransparency = 0.75 }, ligne)
	UI.arrondi(badge, 4)
	UI.texte({ Size = UDim2.new(1, if info.tete then -20 else 0, 1, 0), Text = arme, TextSize = 12, TextColor3 = couleurArme:Lerp(UI.BLANC, 0.35), TextXAlignment = AUCUN }, badge)
	if info.tete then -- une petite cible : tir dans la tête
		local r = UI.boite({ Size = UDim2.fromOffset(11, 11), Position = UDim2.new(1, -19, 0.5, -5) }, badge)
		UI.arrondi(r, 6)
		UI.contour(r, UI.JAUNE, 0, 2)
		UI.arrondi(UI.cadre({ Size = UDim2.fromOffset(4, 4), Position = CENTRE, AnchorPoint = MILIEU, BackgroundColor3 = UI.JAUNE }, r), 2)
	end
	UI.texte({ Size = UDim2.new(0, l2, 1, 0), Position = UDim2.fromOffset(l1 + lA + 28, 0), Text = t2, TextSize = 15, TextColor3 = if info.victime == joueur then UI.ROUGE else UI.BLANC }, ligne)
	task.delay(6, function()
		if ligne.Parent then
			ligne:Destroy()
		end
	end)
end

--------------------------------------------------------------------------------
-- Messages au centre
--------------------------------------------------------------------------------

local message = UI.texte({ Size = UDim2.fromOffset(1000, 46), Position = UDim2.fromScale(0.5, 0.27), AnchorPoint = MILIEU, Font = UI.TITRE, TextSize = 34, TextXAlignment = AUCUN, TextTransparency = 1 }, racine)
local sousMessage = UI.texte({ Size = UDim2.fromOffset(820, 48), Position = UDim2.new(0.5, 0, 0.27, 50), AnchorPoint = MILIEU, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = 17, Font = UI.TEXTE, TextXAlignment = AUCUN, TextTransparency = 1 }, racine)
local traitMessage = UI.cadre({ Size = UDim2.fromOffset(0, 2), Position = UDim2.new(0.5, 0, 0.27, 24), AnchorPoint = MILIEU }, racine)
UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, traitMessage)
local jetonMessage = 0

local function annoncer(titre: string, sous: string?, couleur: Color3?, duree: number?)
	jetonMessage += 1
	local jeton = jetonMessage
	local c = couleur or UI.BLANC
	message.Text, message.TextColor3, message.TextTransparency, message.TextSize = titre, c, 0, 44
	sousMessage.Text, sousMessage.TextTransparency = sous or "", 0
	traitMessage.BackgroundColor3, traitMessage.BackgroundTransparency, traitMessage.Size = c, 0, UDim2.fromOffset(0, 2)
	UI.anim(message, 0.18, { TextSize = 34 })
	UI.anim(traitMessage, 0.35, { Size = UDim2.fromOffset(620, 2) })
	task.delay(duree or 2.5, function()
		if jeton == jetonMessage then
			UI.anim(message, 0.35, { TextTransparency = 1 })
			UI.anim(sousMessage, 0.35, { TextTransparency = 1 })
			UI.anim(traitMessage, 0.35, { BackgroundTransparency = 1 })
		end
	end)
end

-- « ÉLIMINÉ Nova » sous le viseur
local confirmation = UI.texte({ Size = UDim2.fromOffset(700, 30), Position = UDim2.new(0.5, 0, 0.5, 128), AnchorPoint = MILIEU, TextSize = 22, TextXAlignment = AUCUN, TextTransparency = 1, RichText = true }, racine)
local jetonConfirmation = 0
local function confirmer(nom: string, tete: boolean)
	jetonConfirmation += 1
	local jeton = jetonConfirmation
	nom = string.gsub(string.gsub(string.gsub(nom, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	confirmation.Text = `<font color="#FF485C">{if tete then "TÊTE" else "ÉLIMINÉ"}</font>  {nom}`
	confirmation.TextTransparency, confirmation.TextSize = 0, 28
	UI.anim(confirmation, 0.15, { TextSize = 22 })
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
Remotes.Gain.OnClientEvent:Connect(function(genre: any, t: any, valeur: any)
	if genre == "niveau" then
		annoncer(`NIVEAU {valeur}`, tostring(t), UI.JAUNE, 3)
		Sons.jouer("partie_fin", { groupe = "Interface", volume = 0.7 })
		return
	elseif genre == "defi" then
		annoncer("DÉFI RÉUSSI", `{t}   +{valeur} {Economie.SYMBOLE}`, UI.VERT, 3)
		Sons.jouer("serie", { groupe = "Interface" })
		return
	end
	ordreGain += 1
	local l = UI.boite({ Size = UDim2.fromOffset(320, 22), LayoutOrder = ordreGain }, gains)
	local a = UI.texte({ Size = UDim2.fromOffset(80, 22), Text = `+{valeur} {Economie.SYMBOLE}`, TextSize = 17, TextColor3 = UI.JAUNE }, l)
	local b = UI.texte({ Size = UDim2.fromOffset(230, 22), Position = UDim2.fromOffset(84, 0), Text = tostring(t), TextSize = 14, Font = UI.TEXTE }, l)
	task.delay(1.9, function()
		UI.anim(a, 0.35, { TextTransparency = 1 })
		UI.anim(b, 0.35, { TextTransparency = 1 })
		task.wait(0.4)
		l:Destroy()
	end)
end)

-- Grand compte à rebours
local compteGrand = UI.texte({ Size = UDim2.fromOffset(700, 200), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = MILIEU, Font = UI.TITRE, TextSize = 150, TextXAlignment = AUCUN, TextTransparency = 1 }, racine)
local function grand(t: string, couleur: Color3)
	compteGrand.Text, compteGrand.TextColor3, compteGrand.TextTransparency, compteGrand.TextSize = t, couleur, 0, 170
	UI.anim(compteGrand, 0.85, { TextSize = 90, TextTransparency = 1 })
end

--------------------------------------------------------------------------------
-- Écran de mort
--------------------------------------------------------------------------------

local ecranMort = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, racine)
do
	local fond = UI.cadre({ Size = UDim2.new(1, 0, 0, 230), Position = UDim2.fromScale(0.5, 0.74), AnchorPoint = MILIEU, BackgroundColor3 = NOIR, BackgroundTransparency = 0.2 }, ecranMort)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, fond)
end
local mortTitre = UI.texte({ Size = UDim2.fromOffset(900, 24), Position = UDim2.new(0.5, 0, 0.74, -78), AnchorPoint = MILIEU, TextSize = 16, TextColor3 = UI.ROUGE, TextXAlignment = AUCUN }, ecranMort)
local mortNom = UI.texte({ Size = UDim2.fromOffset(900, 48), Position = UDim2.new(0.5, 0, 0.74, -40), AnchorPoint = MILIEU, Font = UI.TITRE, TextSize = 36, TextXAlignment = AUCUN }, ecranMort)
local mortArme = UI.texte({ Size = UDim2.fromOffset(900, 22), Position = UDim2.new(0.5, 0, 0.74, 2), AnchorPoint = MILIEU, TextSize = 16, TextXAlignment = AUCUN }, ecranMort)
local mortJauge = UI.jauge(UDim2.fromOffset(300, 6), UDim2.new(0.5, -150, 0.74, 34), ecranMort, UI.CYAN)
local mortReste = UI.texte({ Size = UDim2.fromOffset(900, 20), Position = UDim2.new(0.5, 0, 0.74, 58), AnchorPoint = MILIEU, TextSize = 14, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = AUCUN }, ecranMort)
local mortA = -100

--------------------------------------------------------------------------------
-- Tableau des scores (Tab)
--------------------------------------------------------------------------------

local tableau = UI.panneau({ Size = UDim2.fromOffset(860, 560), Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = MILIEU, BackgroundTransparency = 0.08, Visible = false, ZIndex = 8 }, racine, UI.CYAN)
local tableauTitre = UI.texte({ Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(30, 20), Font = UI.TITRE, TextSize = 20 }, tableau)
for _, c in { { "#", 30, 40 }, { "JOUEUR", 84, 300 }, { "NIVEAU", 420, 90 }, { "ÉLIMS", 540, 80 }, { "MORTS", 640, 80 }, { "RATIO", 740, 80 } } :: { { any } } do
	UI.texte({ Size = UDim2.fromOffset(c[3], 18), Position = UDim2.fromOffset(c[2], 64), Text = c[1], TextSize = 13, TextColor3 = UI.GRIS }, tableau)
end
local listeScores = UI.boite({ Size = UDim2.new(1, -40, 1, -106), Position = UDim2.fromOffset(20, 90) }, tableau)
UI.liste(listeScores, true, 5)

local function remplirTableau()
	UI.vider(listeScores)
	tableauTitre.Text = `{UI.majuscules(tostring(ReplicatedStorage:GetAttribute("NomCarte") or "SCORES"))}   ·   PREMIER À {ReplicatedStorage:GetAttribute("ScoreVictoire") or Config.PARTIE.SCORE_VICTOIRE}`
	for i, c in Combattants.classement() do
		if i > 11 then
			break
		end
		local moi = c == joueur
		local elims, morts = Combattants.score(c, "Élims"), Combattants.score(c, "Morts")
		local l = UI.cadre({ Size = UDim2.new(1, 0, 0, 36), LayoutOrder = i, BackgroundColor3 = if moi then UI.CYAN else UI.CLAIR, BackgroundTransparency = if moi then 0.75 else 0.5 }, listeScores)
		UI.arrondi(l, 6)
		local function cellule(t: string, x: number, larg: number, couleur: Color3?)
			UI.texte({ Size = UDim2.new(0, larg, 1, 0), Position = UDim2.fromOffset(x - 20, 0), Text = t, TextSize = 16, TextColor3 = couleur or UI.BLANC, TextTruncate = Enum.TextTruncate.AtEnd }, l)
		end
		cellule(tostring(i), 30, 40, if i == 1 then UI.JAUNE else UI.GRIS)
		cellule(Combattants.nom(c), 84, 250)
		if Combattants.estBot(c) then
			local b = UI.texte({ Size = UDim2.fromOffset(40, 18), Position = UDim2.fromOffset(326, 9), Text = "BOT", TextSize = 11, TextColor3 = UI.GRIS, BackgroundColor3 = UI.PANNEAU, TextXAlignment = AUCUN }, l)
			UI.arrondi(b, 4)
		end
		cellule(tostring(c:GetAttribute("Niveau") or 1), 420, 80, UI.GRIS)
		cellule(tostring(elims), 540, 80)
		cellule(tostring(morts), 640, 80)
		cellule((string.gsub(string.format("%.1f", elims / math.max(1, morts)), "%.", ",")), 740, 80)
	end
end

--------------------------------------------------------------------------------
-- Aide des touches (H)
--------------------------------------------------------------------------------

local aide = UI.panneau({ Size = UDim2.fromOffset(372, 452), Position = UDim2.new(0, 32, 0.46, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 0.2, Visible = false }, racine)
UI.section("COMMENT JOUER", UDim2.fromOffset(18, 16), aide, UI.CYAN)
do
	local K = Enum.KeyCode
	local T = UI.touche
	for i, l in {
		{ T(K.W) .. T(K.A) .. T(K.S) .. T(K.D), "courir" },
		{ "Espace", "saut, double saut" },
		{ "Espace tenu", "sauts enchaînés" },
		{ "Longer un mur", "course murale" },
		{ "Espace au mur", "saut mural" },
		{ `{T(K.C)} / Ctrl`, "glisser, plonger" },
		{ T(K.Q), "dash" },
		{ T(K.E), "grappin (illimité en l'air)" },
		{ "Clic droit", "viser" },
		{ "1 2 3 4", "changer d'arme" },
		{ T(K.R), "recharger" },
		{ "Tab", "scores" },
		{ `M  {T(K.K)}  {T(K.B)}`, "menu, arsenal, boutique" },
	} do
		local y = 48 + (i - 1) * 30
		local t = UI.texte({ Size = UDim2.fromOffset(126, 24), Position = UDim2.fromOffset(18, y), Text = l[1], TextSize = 13, BackgroundColor3 = UI.CLAIR, TextXAlignment = AUCUN }, aide)
		UI.arrondi(t, 5)
		UI.texte({ Size = UDim2.fromOffset(206, 24), Position = UDim2.fromOffset(156, y), Text = l[2], TextSize = 14, Font = UI.TEXTE, TextColor3 = UI.GRIS }, aide)
	end
end
local jetonAide = 0
local function montrerAide(duree: number?)
	jetonAide += 1
	local jeton = jetonAide
	aide.Visible = true
	if duree then
		task.delay(duree, function()
			if jeton == jetonAide then
				aide.Visible = false
			end
		end)
	end
end

UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if e.KeyCode == Enum.KeyCode.Tab and gui.Enabled then
		tableau.Visible = true
		remplirTableau()
	elseif e.KeyCode == Enum.KeyCode.H and not pris and gui.Enabled then
		if aide.Visible then
			aide.Visible = false
		else
			montrerAide(nil)
		end
	end
end)
UserInputService.InputEnded:Connect(function(e: InputObject)
	if e.KeyCode == Enum.KeyCode.Tab then
		tableau.Visible = false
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
	Sons.jouer(if elimine then "elimination" elseif tete then "touche_tete" else "touche", { groupe = "Interface", variation = if elimine then 0 else 0.05 })
	cumulDegats = if t - cumulA < 0.9 then cumulDegats + degats else degats
	cumulA = t
	degatsTexte.Text = tostring(math.floor(cumulDegats + 0.5))
	degatsTexte.TextColor3 = couleur
	degatsTexte.TextTransparency, degatsTexte.TextSize = 0, 32
	UI.anim(degatsTexte, 0.12, { TextSize = 26 })
end)

Remotes.Degats.OnClientEvent:Connect(function(source: Vector3, degats: number)
	local intensite = math.clamp(degats / 60, 0.25, 0.8)
	Sons.jouer("degats", { variation = 0.08, volume = math.clamp(degats / 40, 0.5, 1) })
	if Reglages.valeurs.secousses then
		Etat.secousse += Vector2.new(intensite * 0.7, (math.random() - 0.5) * intensite * 1.2)
	end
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
		confirmer(tostring(info.nomVictime), info.tete == true)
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
			mortArme.Text = `{NOMS_ARMES[info.arme] or ""}  ·  {skin.nom}` .. (if info.tete then "  ·  dans la tête" else "")
			mortArme.TextColor3 = skin.couleurRarete
		else
			mortTitre.Text = "OUPS"
			mortNom.Text = "TU ES TOMBÉ"
			mortArme.Text = ""
		end
	elseif info.nomTueur and serie >= 5 and SERIES[serie] then
		annoncer(SERIES[serie], `{info.nomTueur} enchaîne {serie} éliminations`, UI.MAGENTA, 1.8)
	end
end)

--------------------------------------------------------------------------------
-- Mise à jour à chaque image
--------------------------------------------------------------------------------

local etatPrecedent = ""
local dernierCompte = -1
local prochainLent = 0
local premiereFois = true
local lignesVisibles = false
local ecartMire = 0

local function majScore()
	local but = tonumber(ReplicatedStorage:GetAttribute("ScoreVictoire")) or Config.PARTIE.SCORE_VICTOIRE
	objectif.Text = `PREMIER À {but}`
	local classement = Combattants.classement()
	local rang = table.find(classement, joueur :: Instance) or 1
	local rival = if rang == 1 then classement[2] else classement[1]
	local moi = Combattants.score(joueur, "Élims")
	campMoi.nom.Text = `{rang}{if rang == 1 then "er" else "e"}  ·  TOI`
	campMoi.score.Text = tostring(moi)
	campMoi.jauge:regler(moi / but, 0.2)
	campAutre.nom.Text = if rival then Combattants.nom(rival) else ""
	campAutre.score.Text = if rival then tostring(Combattants.score(rival, "Élims")) else ""
	campAutre.jauge:regler(if rival then Combattants.score(rival, "Élims") / but else 0, 0.2)
end

local prochaineCase, derniereCase = 0, ""
local function majArme(t: number)
	local arme = Armes.liste[Etat.arme]
	if not arme then
		return
	end
	local skin = Assembleur.skin(tostring(joueur:GetAttribute("Skin_" .. arme.nom) or ""))
	nomArme.Text = arme.affichage
	armeTrait.BackgroundColor3 = arme.couleur
	nomSkin.Text = skin.nom
	nomSkin.TextColor3 = skin.couleurRarete
	local reste = Etat.munitions[arme.nom] or 0
	munitions.Text = tostring(reste)
	munitions.TextColor3 = if reste == 0 then UI.ROUGE elseif reste <= arme.chargeur * 0.25 then UI.JAUNE else UI.BLANC
	chargeur.Text = `/ {arme.chargeur}`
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
		c.cadre.BackgroundTransparency = if actif then 0 else 0.55
		c.texte.TextColor3 = if actif then UI.BLANC else UI.GRIS
		c.trait.BackgroundTransparency = if actif then 0 else 0.7
		c.reste.Text = tostring(Etat.munitions[nom] or 0)
	end
end

local function majMouvement(t: number)
	local v = Etat.vitesse
	vitesseTexte.Text = tostring(math.floor(v + 0.5))
	local ratio = math.clamp((v - 20) / 80, 0, 1)
	vitesseTexte.TextColor3 = UI.BLANC:Lerp(UI.CYAN, math.min(1, ratio * 1.6)):Lerp(UI.MAGENTA, math.max(0, ratio * 2 - 1))
	jaugeVitesse:regler(v / 110)
	modeTexte.Text = MODES[Etat.mode] or ""
	for i, d in dashs do
		if i <= Etat.chargesDash then
			d:regler(1)
			d.barre.BackgroundTransparency = 0
		elseif i == Etat.chargesDash + 1 then
			d:regler(1 - (Etat.prochaineChargeDash - t) / Config.MOUVEMENT.DASH_RECHARGE)
			d.barre.BackgroundTransparency = 0.5
		else
			d:regler(0)
		end
	end
	local attente = Etat.grappinPretA - t
	jaugeGrappin:regler(if attente > 0 then 1 - attente / Config.MOUVEMENT.GRAPPIN_RECHARGE else 1)
	jaugeGrappin.barre.BackgroundTransparency = if attente > 0 then 0.5 else 0
	grappinTexte.Text = `{UI.touche(Enum.KeyCode.E)}   GRAPPIN` .. (if attente <= 0 and Etat.mode ~= "Sol" and Etat.mode ~= "Glissade" then "  ∞" else "")
end

local function majVie(dt: number, vie: number, max: number)
	vieChiffre.Text = tostring(math.ceil(vie))
	local faible = vie / max < 0.35
	local couleur = if faible then UI.ROUGE else UI.CYAN
	vieTrait.BackgroundColor3 = couleur
	vieChiffre.TextColor3 = if faible then UI.ROUGE else UI.BLANC
	if vie > vieAvant + 8 and vieAvant > 0 then
		voileSoin.force = 0.7
	end
	vieAvant = vie
	vieFantome = if vie >= vieFantome then vie else math.max(vie, vieFantome - dt * 70)
	for i, s in segments do
		local bas = (i - 1) / SEGMENTS
		s.plein.Size = UDim2.fromScale(math.clamp((vie / max - bas) * SEGMENTS, 0, 1), 1)
		s.plein.BackgroundColor3 = couleur
		s.perte.Size = UDim2.fromScale(math.clamp((vieFantome / max - bas) * SEGMENTS, 0, 1), 1)
	end
	vieAide.Text = if vie >= max or vie <= 0 then "" elseif faible then "Cherche une croix de soin, ou cache-toi" else "La vie revient si tu évites les tirs"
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
	local visible = gui.Enabled
	if etat == "Depart" then
		local n = math.ceil(reste)
		if n ~= dernierCompte and n >= 1 and n <= 3 and visible then
			grand(tostring(n), UI.BLANC)
			Sons.jouer("compte", { groupe = "Interface" })
		end
		dernierCompte = n
		if etatPrecedent ~= "Depart" and visible then
			annoncer(UI.majuscules(tostring(ReplicatedStorage:GetAttribute("NomCarte") or "PRÉPARE-TOI")), "Prépare-toi, la partie commence", UI.CYAN, 2)
		end
	elseif etat == "EnCours" and etatPrecedent == "Depart" and visible then
		grand("GO !", UI.CYAN)
		Sons.jouer("partie_debut", { groupe = "Interface" })
	elseif etat == "Fin" and etatPrecedent ~= "Fin" and etatPrecedent ~= "" and not Etat.menuPrincipal then
		Sons.jouer("partie_fin", { groupe = "Interface" })
	end
	etatPrecedent = etat
end

RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	local visible = not Etat.menuPrincipal and not Etat.pageOuverte and not Etat.bilanOuvert
	if gui.Enabled ~= visible then
		gui.Enabled = visible
		tableau.Visible = false
		if visible and premiereFois then
			premiereFois = false
			montrerAide(14)
			if Sons.etat() == "ok" or Sons.etat() == "chargement" then
				annoncer("BIENVENUE DANS L'ARÈNE", "Cours, glisse, saute sur les murs… et ne t'arrête jamais.", UI.CYAN, 3)
			else
				annoncer("PAS DE SON", Sons.explication(), UI.JAUNE, 7)
			end
		end
	end
	majPartie()

	local perso = joueur.Character
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	local vie = if hum then math.max(0, hum.Health) else 0
	local max = if hum then math.max(1, hum.MaxHealth) else 100
	local vivant = vie > 0
	local ratioVie = if vivant then vie / max else 1
	local faible = if ratioVie < 0.35 then 1 - ratioVie / 0.35 else 0
	local forceVitesse = math.clamp((Etat.vitesse - 55) / 55, 0, 1)
	couleursEcran.Saturation = if visible then -0.55 * faible + forceVitesse * 0.12 - (if vivant then 0 else 0.7) else 0
	couleursEcran.TintColor = Color3.new(1, 1 - faible * 0.15, 1 - faible * 0.15)
	if not visible then
		return
	end

	majVie(dt, vie, max)
	majArme(t)
	majMouvement(t)
	if t >= prochainLent then
		prochainLent = t + 0.25
		majScore()
		if tableau.Visible then
			remplirTableau()
		end
	end

	-- viseur
	-- (il montre la vraie précision : les balles tombent toujours à l'intérieur des branches)
	local ecart = math.tan(math.rad(Etat.dispersion)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2 / UI.facteur()
	ecartMire += (ecart - ecartMire) * (1 - math.exp(-24 * dt))
	mire:maj(2 + ecartMire)
	local avecLunette = Etat.zoomFov ~= nil and Etat.arme == "Aiguille" and vivant
	lunette.Visible = avecLunette
	mire.cadre.Visible = vivant and not avecLunette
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
		losange.Visible = devant
		losange.Position = UDim2.fromOffset(pos.X / s, pos.Y / s)
		losange.Rotation = 45 + math.sin(t * 5) * 10
		portee.Visible = false
	else
		losange.Visible = false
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
	local mort = not vivant and depuis < Config.PARTIE.DELAI_REAPPARITION + 1.5
	ecranMort.Visible = mort
	confirmation.Visible = not mort
	gains.Visible = not mort
	blocVitesse.Visible = not mort
	if mort then
		local reste = math.max(0, Config.PARTIE.DELAI_REAPPARITION - depuis)
		mortJauge:regler(depuis / Config.PARTIE.DELAI_REAPPARITION)
		mortReste.Text = if reste > 0 then `Retour dans l'arène dans {math.ceil(reste)} s` else "Retour dans l'arène…"
	end
end)
