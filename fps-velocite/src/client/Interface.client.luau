--!strict
-- 🖥️ L'INTERFACE : menu principal, réglages, viseur, vie, munitions, vitesse, dash, grappin,
-- fil des éliminations, séries, chrono et compte à rebours, podium, aide des touches (H),
-- et les sons de la partie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Config = require(ReplicatedStorage.Shared.Config)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local POLICE = Enum.Font.GothamBold
local POLICE_FINE = Enum.Font.GothamMedium
local CYAN = Color3.fromRGB(0, 225, 255)
local BLANC = Color3.fromRGB(240, 244, 255)
local ROUGE = Color3.fromRGB(255, 70, 90)
local FOND = Color3.fromRGB(10, 12, 22)
local MAGENTA = Color3.fromRGB(255, 40, 170)
local JAUNE = Color3.fromRGB(255, 220, 40)
local GRIS = Color3.fromRGB(170, 180, 210)

Sons.precharger()

-- On cache les éléments Roblox inutiles ici (sac à dos, barre de vie par défaut).
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

-- Roblox utilise la position physique des touches : on affiche la lettre réelle du clavier
-- du joueur (par exemple « A » au lieu de « Q » sur un clavier AZERTY).
local function touche(code: Enum.KeyCode): string
	local ok, lettre = pcall(function()
		return UserInputService:GetStringForKeyCode(code)
	end)
	if ok and typeof(lettre) == "string" and lettre ~= "" then
		return string.upper(lettre)
	end
	return code.Name
end

--------------------------------------------------------------------------------
-- Petits outils de création d'interface
--------------------------------------------------------------------------------

local function creer(classe: string, proprietes: { [string]: any }, parent: Instance?): any
	local objet = Instance.new(classe)
	for cle, valeur in proprietes do
		(objet :: any)[cle] = valeur
	end
	objet.Parent = parent
	return objet
end

local function cadre(proprietes: { [string]: any }, parent: Instance?): Frame
	local p = table.clone(proprietes)
	p.BorderSizePixel = 0
	if p.BackgroundColor3 == nil then
		p.BackgroundColor3 = FOND
	end
	return creer("Frame", p, parent)
end

local function texte(proprietes: { [string]: any }, parent: Instance?): TextLabel
	local p = table.clone(proprietes)
	p.BackgroundTransparency = 1
	if p.Font == nil then
		p.Font = POLICE
	end
	if p.TextColor3 == nil then
		p.TextColor3 = BLANC
	end
	if p.TextScaled == nil and p.TextSize == nil then
		p.TextScaled = true
	end
	return creer("TextLabel", p, parent)
end

local function arrondi(objet: Instance, rayon: number?)
	creer("UICorner", { CornerRadius = UDim.new(0, rayon or 6) }, objet)
end

local function contour(objet: Instance, couleur: Color3, transparence: number?): UIStroke
	return creer("UIStroke", { Color = couleur, Thickness = 1.5, Transparency = transparence or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, objet)
end

local ecran = creer("ScreenGui", {
	Name = "HUDVelocite",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, joueur:WaitForChild("PlayerGui"))

--------------------------------------------------------------------------------
-- Viseur et marqueur de touche
--------------------------------------------------------------------------------

local viseur = cadre({ Name = "Viseur", Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, ecran)
local point = cadre({ Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = BLANC }, viseur)
arrondi(point, 2)
local branches: { Frame } = {}
for i = 1, 4 do
	local b = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = BLANC }, viseur)
	contour(b, Color3.new(0, 0, 0), 0.5)
	branches[i] = b
end

local marqueur = cadre({ Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, ecran)
local branchesMarqueur: { Frame } = {}
for i = 1, 4 do
	local angle = 45 + 90 * (i - 1)
	local b = cadre({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(12, 3),
		Rotation = angle,
		Position = UDim2.fromOffset(math.cos(math.rad(angle)) * 14, math.sin(math.rad(angle)) * 14),
		BackgroundColor3 = BLANC,
		BackgroundTransparency = 1,
	}, marqueur)
	branchesMarqueur[i] = b
end
local finMarqueur = 0

local degatsTexte = texte({
	Size = UDim2.fromOffset(120, 26),
	Position = UDim2.new(0.5, 34, 0.5, -40),
	Text = "",
	TextTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
}, ecran)

-- Lunette de l'Aiguille
local lunette = cadre({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, ecran)
for _, info in {
	{ UDim2.new(1, 0, 0, 2), UDim2.fromScale(0, 0.5) },
	{ UDim2.new(0, 2, 1, 0), UDim2.fromScale(0.5, 0) },
} do
	cadre({ Size = info[1], Position = info[2], AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Color3.fromRGB(70, 255, 130), BackgroundTransparency = 0.35 }, lunette)
end
for _, info in {
	{ UDim2.new(0.5, -260, 1, 0), UDim2.fromScale(0, 0) },
	{ UDim2.new(0.5, -260, 1, 0), UDim2.new(0.5, 260, 0, 0) },
} do
	cadre({ Size = info[1], Position = info[2], BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25 }, lunette)
end
local anneauLunette = cadre({ Size = UDim2.fromOffset(520, 520), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, lunette)
arrondi(anneauLunette, 260)
creer("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 6, Transparency = 0.1 }, anneauLunette)

-- Grappin : losange jaune sur le point accroché par l'assistance, petit trait sous le viseur
-- quand une surface est à portée.
local losange = cadre({ Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundTransparency = 1, Visible = false }, ecran)
creer("UIStroke", { Color = JAUNE, Thickness = 2.5 }, losange)
local portee = cadre({ Size = UDim2.fromOffset(10, 3), Position = UDim2.new(0.5, 0, 0.5, 22), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = JAUNE, Visible = false }, ecran)
arrondi(portee, 2)

-- Lignes de vitesse sur les bords de l'écran
type Ligne = { cadre: Frame, angle: number, phase: number }
local lignesVitesse: { Ligne } = {}
for i = 1, 30 do
	local angle = (i / 30) * math.pi * 2 + math.random() * 0.15
	local c = cadre({
		Size = UDim2.fromOffset(2, 60 + math.random(0, 80)),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = math.deg(angle) + 90,
		BackgroundColor3 = BLANC,
		BackgroundTransparency = 1,
	}, ecran)
	table.insert(lignesVitesse, { cadre = c, angle = angle, phase = math.random() })
end

-- Couleurs de l'écran : désaturé quand on a peu de vie, plus vif à grande vitesse
local couleursEcran = Instance.new("ColorCorrectionEffect")
couleursEcran.Name = "CouleursJoueur"
couleursEcran.Parent = camera

--------------------------------------------------------------------------------
-- Vie (en bas à gauche)
--------------------------------------------------------------------------------

local blocVie = cadre({ Size = UDim2.fromOffset(300, 64), Position = UDim2.new(0, 28, 1, -28), AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 0.35 }, ecran)
arrondi(blocVie, 8)
contour(blocVie, CYAN, 0.6)
local vieChiffre = texte({ Size = UDim2.fromOffset(80, 40), Position = UDim2.fromOffset(14, 12), Text = "100", TextXAlignment = Enum.TextXAlignment.Left }, blocVie)
texte({ Size = UDim2.fromOffset(60, 14), Position = UDim2.fromOffset(92, 12), Text = "VIE", Font = POLICE_FINE, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Left }, blocVie)
local fondBarre = cadre({ Size = UDim2.new(1, -106, 0, 12), Position = UDim2.fromOffset(92, 32), BackgroundColor3 = Color3.fromRGB(40, 44, 60) }, blocVie)
arrondi(fondBarre, 4)
local barreVie = cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = CYAN }, fondBarre)
arrondi(barreVie, 4)

--------------------------------------------------------------------------------
-- Arme et munitions (en bas à droite)
--------------------------------------------------------------------------------

local blocArme = cadre({ Size = UDim2.fromOffset(300, 104), Position = UDim2.new(1, -28, 1, -28), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 0.35 }, ecran)
arrondi(blocArme, 8)
contour(blocArme, CYAN, 0.6)
local nomArme = texte({ Size = UDim2.new(1, -28, 0, 20), Position = UDim2.fromOffset(14, 10), Text = "PULSAR", TextXAlignment = Enum.TextXAlignment.Right }, blocArme)
local munitionsTexte = texte({ Size = UDim2.new(1, -28, 0, 40), Position = UDim2.fromOffset(14, 30), Text = "30 / 30", TextXAlignment = Enum.TextXAlignment.Right }, blocArme)
local emplacements = cadre({ Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 74), BackgroundTransparency = 1 }, blocArme)
creer("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6) }, emplacements)
local cases: { [string]: TextLabel } = {}
for i, nom in Armes.ORDRE do
	local c = texte({
		Size = UDim2.fromOffset(62, 22),
		Text = `{i} {string.sub(Armes.liste[nom].affichage, 1, 4)}`,
		TextScaled = false,
		TextSize = 13,
		BackgroundTransparency = 0.2,
		BackgroundColor3 = Color3.fromRGB(30, 34, 50),
		LayoutOrder = i,
	}, emplacements)
	arrondi(c, 4)
	cases[nom] = c
end

--------------------------------------------------------------------------------
-- Vitesse, dash et grappin (en bas au centre)
--------------------------------------------------------------------------------

local blocVitesse = cadre({ Size = UDim2.fromOffset(240, 70), Position = UDim2.new(0.5, 0, 1, -24), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 }, ecran)
local vitesseTexte = texte({ Size = UDim2.fromOffset(240, 34), Text = "0", TextColor3 = BLANC }, blocVitesse)
texte({ Size = UDim2.fromOffset(240, 12), Position = UDim2.fromOffset(0, 34), Text = "STUDS / S", Font = POLICE_FINE, TextColor3 = CYAN }, blocVitesse)
-- Pastilles de dash (à gauche) et jauge du grappin (à droite)
local pastillesDash: { Frame } = {}
for i = 1, Config.MOUVEMENT.DASH_CHARGES do
	local p = cadre({ Size = UDim2.fromOffset(34, 6), Position = UDim2.fromOffset(40 + (i - 1) * 40, 54), BackgroundColor3 = CYAN }, blocVitesse)
	arrondi(p, 3)
	pastillesDash[i] = p
end
local fondGrappin = cadre({ Size = UDim2.fromOffset(74, 6), Position = UDim2.fromOffset(166, 54), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(60, 56, 30) }, blocVitesse)
arrondi(fondGrappin, 3)
local barreGrappin = cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 220, 40) }, fondGrappin)
arrondi(barreGrappin, 3)
texte({ Size = UDim2.fromOffset(74, 12), Position = UDim2.fromOffset(40, 62), Text = `{touche(Enum.KeyCode.Q)}  DASH`, TextScaled = false, TextSize = 10, Font = POLICE_FINE, TextColor3 = Color3.fromRGB(150, 160, 190) }, blocVitesse)
texte({ Size = UDim2.fromOffset(74, 12), Position = UDim2.fromOffset(129, 62), Text = `{touche(Enum.KeyCode.E)}  GRAPPIN`, TextScaled = false, TextSize = 10, Font = POLICE_FINE, TextColor3 = Color3.fromRGB(150, 160, 190) }, blocVitesse)

--------------------------------------------------------------------------------
-- Haut de l'écran : chrono, objectif, meneur ; fil des éliminations
--------------------------------------------------------------------------------

local blocHaut = cadre({ Size = UDim2.fromOffset(260, 62), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0.35 }, ecran)
arrondi(blocHaut, 8)
contour(blocHaut, CYAN, 0.6)
local chrono = texte({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 6), Text = "8:00" }, blocHaut)
local objectif = texte({ Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 38), Text = "", Font = POLICE_FINE, TextColor3 = Color3.fromRGB(170, 180, 210) }, blocHaut)

local fil = cadre({ Size = UDim2.fromOffset(340, 200), Position = UDim2.new(1, -20, 0, 20), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1 }, ecran)
creer("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, fil)
local ordreFil = 0

local NOMS_ARMES: { [string]: string } = { Vide = "LE VIDE" }
for nom, a in Armes.liste do
	NOMS_ARMES[nom] = a.affichage
end

--------------------------------------------------------------------------------
-- Messages au centre, dégâts, podium, aide
--------------------------------------------------------------------------------

local message = texte({ Size = UDim2.fromOffset(700, 40), Position = UDim2.new(0.5, 0, 0.32, 0), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", TextTransparency = 1 }, ecran)
local sousMessage = texte({ Size = UDim2.fromOffset(700, 24), Position = UDim2.new(0.5, 0, 0.32, 32), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", Font = POLICE_FINE, TextColor3 = Color3.fromRGB(190, 200, 230), TextTransparency = 1 }, ecran)
local jetonMessage = 0

local function afficherMessage(titre: string, sous: string?, couleur: Color3?, duree: number?)
	jetonMessage += 1
	local jeton = jetonMessage
	message.Text = titre
	message.TextColor3 = couleur or BLANC
	sousMessage.Text = sous or ""
	message.TextTransparency = 0
	sousMessage.TextTransparency = 0
	task.delay(duree or 2.5, function()
		if jeton == jetonMessage then
			TweenService:Create(message, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(sousMessage, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		end
	end)
end

-- Bords rouges quand on prend des dégâts
local bords: { Frame } = {}
type Bord = { taille: UDim2, position: UDim2, rotation: number }
local infosBords: { Bord } = {
	{ taille = UDim2.new(1, 0, 0.18, 0), position = UDim2.fromScale(0, 0), rotation = 90 },
	{ taille = UDim2.new(1, 0, 0.18, 0), position = UDim2.fromScale(0, 0.82), rotation = 270 },
	{ taille = UDim2.new(0.12, 0, 1, 0), position = UDim2.fromScale(0, 0), rotation = 0 },
	{ taille = UDim2.new(0.12, 0, 1, 0), position = UDim2.fromScale(0.88, 0), rotation = 180 },
}
for i, info in infosBords do
	local b = cadre({ Size = info.taille, Position = info.position, BackgroundColor3 = ROUGE, BackgroundTransparency = 1 }, ecran)
	creer("UIGradient", { Rotation = info.rotation, Transparency = NumberSequence.new(0, 1) }, b)
	bords[i] = b
end
local indicateur = cadre({ Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, ecran)
local flecheDegats = cadre({ Size = UDim2.fromOffset(44, 8), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = ROUGE, BackgroundTransparency = 1 }, indicateur)
arrondi(flecheDegats, 4)
local sourceDegats: Vector3? = nil
local finDegats = 0

-- Podium de fin de partie
local podium = cadre({ Size = UDim2.fromOffset(460, 300), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.15, Visible = false }, ecran)
arrondi(podium, 12)
contour(podium, CYAN, 0.3)
texte({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 18), Text = "FIN DE LA PARTIE", TextColor3 = CYAN }, podium)
local lignesPodium: { TextLabel } = {}
for i = 1, 3 do
	lignesPodium[i] = texte({ Size = UDim2.new(1, -60, 0, 34), Position = UDim2.fromOffset(30, 70 + (i - 1) * 50), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, podium)
end
local podiumChrono = texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -40), Text = "", Font = POLICE_FINE, TextColor3 = Color3.fromRGB(170, 180, 210) }, podium)

-- Aide des touches
local aide = cadre({ Size = UDim2.fromOffset(330, 380), Position = UDim2.new(0, 28, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 0.25, Visible = false }, ecran)
arrondi(aide, 10)
contour(aide, CYAN, 0.5)
local deplacement = touche(Enum.KeyCode.W) .. touche(Enum.KeyCode.A) .. touche(Enum.KeyCode.S) .. touche(Enum.KeyCode.D)
local lignesAide = {
	{ "VÉLOCITÉ", "" },
	{ deplacement, "courir (sprint auto)" },
	{ "Espace", "saut · double saut" },
	{ "Espace maintenu", "sauts enchaînés" },
	{ "Longer un mur en l'air", "course murale" },
	{ "Espace sur un mur", "saut mural" },
	{ "Sauter vers un rebord", "escalade auto" },
	{ `{touche(Enum.KeyCode.C)} / Ctrl en courant`, "glissade" },
	{ `{touche(Enum.KeyCode.C)} / Ctrl en l'air`, "frappe au sol" },
	{ touche(Enum.KeyCode.Q), "dash" },
	{ touche(Enum.KeyCode.E), "grappin (vise ◆)" },
	{ "Clic gauche / droit", "tirer / viser" },
	{ "1 2 3 4 · molette", "armes" },
	{ touche(Enum.KeyCode.R), "recharger" },
	{ `{touche(Enum.KeyCode.H)} · {touche(Enum.KeyCode.P)} · {touche(Enum.KeyCode.K)}`, "aide · réglages · skins" },
}
for i, ligne in lignesAide do
	local y = 12 + (i - 1) * 23
	if i == 1 then
		texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, y), Text = ligne[1], TextColor3 = CYAN }, aide)
	else
		texte({ Size = UDim2.new(0.55, -12, 0, 15), Position = UDim2.fromOffset(12, y + 3), Text = ligne[1], TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = BLANC }, aide)
		texte({ Size = UDim2.new(0.45, -12, 0, 15), Position = UDim2.new(0.55, 0, 0, y + 3), Text = ligne[2], Font = POLICE_FINE, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GRIS }, aide)
	end
end
local jetonAide = 0
local montrerAide: (duree: number?) -> () -- définie plus bas, avec le menu

--------------------------------------------------------------------------------
-- Événements du serveur
--------------------------------------------------------------------------------

Remotes.Touche.OnClientEvent:Connect(function(degats: number, tete: boolean, elimine: boolean)
	local couleur = if elimine then ROUGE elseif tete then Color3.fromRGB(255, 220, 40) else BLANC
	for _, b in branchesMarqueur do
		b.BackgroundColor3 = couleur
		b.BackgroundTransparency = 0
	end
	finMarqueur = os.clock() + (if elimine then 0.45 else 0.18)
	if elimine then
		Sons.jouer("elimination", { groupe = "Interface" })
	elseif tete then
		Sons.jouer("touche_tete", { groupe = "Interface", variation = 0.03 })
	else
		Sons.jouer("touche", { groupe = "Interface", variation = 0.06 })
	end
	degatsTexte.Text = tostring(degats)
	degatsTexte.TextColor3 = couleur
	degatsTexte.TextTransparency = 0
	TweenService:Create(degatsTexte, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
end)

Remotes.Degats.OnClientEvent:Connect(function(source: Vector3, degats: number)
	sourceDegats = source
	finDegats = os.clock() + 1.2
	local intensite = math.clamp(degats / 60, 0.25, 0.8)
	Sons.jouer("degats", { variation = 0.08, volume = math.clamp(degats / 40, 0.5, 1) })
	if Reglages.valeurs.secousses then
		Etat.secousse += Vector2.new(intensite * 2, (math.random() - 0.5) * intensite * 3)
	end
	for _, b in bords do
		b.BackgroundTransparency = 1 - intensite
		TweenService:Create(b, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	end
end)

-- Séries : plusieurs éliminations rapprochées, ou sans mourir
local MULTIPLES = { [2] = "DOUBLE ÉLIMINATION", [3] = "TRIPLE ÉLIMINATION", [4] = "QUADRUPLE ÉLIMINATION" }
local SERIES = { [3] = "SÉRIE DE 3", [5] = "INARRÊTABLE", [8] = "LÉGENDAIRE", [12] = "DIVIN" }
local elimsRapprochees = 0
local derniereElim = -10

Remotes.Elimination.OnClientEvent:Connect(function(tueur: string?, victime: string, arme: string, serie: number?, tueurId: number?, victimeId: number?)
	local moi = joueur.UserId
	local jeSuisTueur = tueurId == moi and victimeId ~= moi
	local jeSuisVictime = victimeId == moi
	ordreFil += 1
	local ligne = texte({
		Size = UDim2.fromOffset(340, 24),
		Text = if tueur then `{tueur}  [{NOMS_ARMES[arme] or arme}]  {victime}` else `{victime}  [{NOMS_ARMES[arme] or arme}]`,
		TextScaled = false,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Right,
		LayoutOrder = -ordreFil,
	}, fil)
	if jeSuisTueur or jeSuisVictime then
		ligne.TextColor3 = CYAN
	end
	task.delay(6, function()
		TweenService:Create(ligne, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		task.wait(0.6)
		ligne:Destroy()
	end)
	if jeSuisTueur then
		local t = os.clock()
		elimsRapprochees = if t - derniereElim < 4 then elimsRapprochees + 1 else 1
		derniereElim = t
		local titre = MULTIPLES[math.min(elimsRapprochees, 4)] or `ÉLIMINÉ : {victime}`
		local enSerie = serie ~= nil and SERIES[serie] ~= nil
		local sous = if enSerie then SERIES[serie :: number] elseif elimsRapprochees > 1 then victime else nil
		afficherMessage(titre, sous, if elimsRapprochees > 1 or enSerie then JAUNE else CYAN, 1.8)
		if elimsRapprochees > 1 or enSerie then
			Sons.jouer("serie", { groupe = "Interface", vitesse = 1 + 0.08 * math.min(elimsRapprochees, 4) })
		end
	elseif jeSuisVictime then
		elimsRapprochees = 0
		local par = if tueur and tueur ~= victime then `Éliminé par {tueur}` else "Tu es tombé…"
		afficherMessage(par, `Réapparition dans {Config.PARTIE.DELAI_REAPPARITION} s`, ROUGE, Config.PARTIE.DELAI_REAPPARITION)
	elseif tueur and serie and serie >= 5 and SERIES[serie] then
		afficherMessage(`{tueur} : {SERIES[serie]}`, nil, MAGENTA, 1.6)
	end
end)

--------------------------------------------------------------------------------
-- Menu principal et réglages
--------------------------------------------------------------------------------

local GuiService = game:GetService("GuiService")

local menuEcran = creer("ScreenGui", {
	Name = "MenuVelocite",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, joueur:WaitForChild("PlayerGui"))
aide.Parent = menuEcran
local menuPrincipal = true

local function bouton(libelle: string, taille: UDim2, position: UDim2, parent: Instance, couleur: Color3?): TextButton
	local accent = couleur or CYAN
	local b = creer("TextButton", {
		Size = taille,
		Position = position,
		Text = libelle,
		Font = POLICE,
		TextSize = 22,
		TextColor3 = BLANC,
		BackgroundColor3 = FOND,
		BackgroundTransparency = 0.15,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, parent) :: TextButton
	arrondi(b, 8)
	contour(b, accent, 0.3)
	local info = TweenInfo.new(0.12)
	b.MouseEnter:Connect(function()
		Sons.jouer("menu_survol", { groupe = "Interface" })
		TweenService:Create(b, info, { BackgroundColor3 = accent, TextColor3 = FOND, BackgroundTransparency = 0 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, info, { BackgroundColor3 = FOND, TextColor3 = BLANC, BackgroundTransparency = 0.15 }):Play()
	end)
	b.MouseButton1Click:Connect(function()
		Sons.jouer("menu_clic", { groupe = "Interface" })
	end)
	return b
end

-- Écran titre
local menu = cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0 }, menuEcran)
creer("UIGradient", { Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.15),
	NumberSequenceKeypoint.new(0.45, 0.55),
	NumberSequenceKeypoint.new(1, 1),
}) }, menu)
local titre = texte({ Size = UDim2.fromOffset(620, 120), Position = UDim2.fromScale(0.07, 0.2), Text = "VÉLOCITÉ", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack }, menu)
creer("UIGradient", { Color = ColorSequence.new(CYAN, MAGENTA) }, titre)
texte({ Size = UDim2.fromOffset(620, 26), Position = UDim2.new(0.07, 4, 0.2, 124), Text = "FPS DE MOUVEMENT  ·  ARÈNE NÉON  ·  CHACUN POUR SOI", TextXAlignment = Enum.TextXAlignment.Left, Font = POLICE_FINE, TextColor3 = GRIS }, menu)
local boutonJouer = bouton("JOUER", UDim2.fromOffset(320, 58), UDim2.new(0.07, 0, 0.2, 190), menu)
boutonJouer.TextSize = 28
boutonJouer.Modal = true
local ORANGE = Color3.fromRGB(255, 130, 30)
local boutonSkins = bouton("SKINS D'ARMES", UDim2.fromOffset(320, 46), UDim2.new(0.07, 0, 0.2, 262), menu, ORANGE)
local boutonReglages = bouton("RÉGLAGES", UDim2.fromOffset(320, 46), UDim2.new(0.07, 0, 0.2, 320), menu, MAGENTA)
local boutonAide = bouton("COMMENT JOUER", UDim2.fromOffset(320, 46), UDim2.new(0.07, 0, 0.2, 378), menu, JAUNE)
local astuce = texte({ Size = UDim2.fromOffset(640, 20), Position = UDim2.new(0.07, 0, 1, -70), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Font = POLICE_FINE, TextColor3 = GRIS }, menu)
-- État des sons : dit clairement pourquoi on n'entend rien
local etatSons = texte({
	Size = UDim2.fromOffset(760, 34),
	Position = UDim2.new(0.07, 0, 1, -52),
	Text = "",
	TextScaled = false,
	TextSize = 15,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = POLICE_FINE,
}, menu)
local function majEtatSons()
	local e = Sons.etat()
	if e == "ok" then
		etatSons.Text = "🔊 Sons chargés · modèles et lumières faits dans Blender"
		etatSons.TextColor3 = Color3.fromRGB(110, 200, 150)
	elseif e == "chargement" then
		etatSons.Text = "⏳ " .. Sons.explication()
		etatSons.TextColor3 = GRIS
	else
		etatSons.Text = "🔇 " .. Sons.explication()
		etatSons.TextColor3 = if e == "aucun" then JAUNE else ROUGE
	end
end
Sons.surEtat(majEtatSons)
majEtatSons()

-- État des armes détaillées : dit clairement pourquoi on ne les voit pas
local etatArmes = texte({
	Size = UDim2.fromOffset(760, 40),
	Position = UDim2.new(0.07, 0, 1, -118),
	Text = "",
	TextScaled = false,
	TextSize = 15,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Bottom,
	Font = POLICE_FINE,
}, menu)
local function messageArmes(): (string, string)
	local forme = Assembleur.problemeForme()
	if forme then
		return "probleme", forme
	end
	local etat, message = ReplicatedStorage:GetAttribute("EtatArmes"), ReplicatedStorage:GetAttribute("MessageArmes")
	return if typeof(etat) == "string" then etat else "chargement", if typeof(message) == "string" then message else "Chargement des armes…"
end
local function majEtatArmes()
	local etat, message = messageArmes()
	etatArmes.Text = (if etat == "ok" then "🔫 " elseif etat == "chargement" then "⏳ " else "⚠ ") .. message
	etatArmes.TextColor3 = if etat == "ok" then Color3.fromRGB(110, 200, 150) elseif etat == "chargement" then GRIS else JAUNE
end
ReplicatedStorage:GetAttributeChangedSignal("EtatArmes"):Connect(majEtatArmes)
majEtatArmes()

local ASTUCES = {
	"Astuce : glisse dans les descentes, tu accélères au lieu de ralentir.",
	"Astuce : garde Espace enfoncé pour enchaîner les sauts sans perdre ta vitesse.",
	"Astuce : en l'air, appuie sur glisser pour plonger, puis glisse avec toute la vitesse de la chute.",
	"Astuce : le double saut réoriente tout ton élan vers la direction que tu tiens.",
	"Astuce : vise près d'un point jaune ◆ et le grappin l'accroche tout seul.",
	"Astuce : chaque saut mural ajoute un peu de vitesse ; regarde où tu veux rebondir.",
	"Astuce : saute vers un rebord, tu l'escalades automatiquement.",
	"Astuce : la Comète te propulse aussi : tire à tes pieds pour un saut-roquette.",
	"Astuce : les trampolines te renvoient dans la direction de leurs flèches.",
}
local indexAstuce = math.random(1, #ASTUCES)
astuce.Text = ASTUCES[indexAstuce]
task.spawn(function()
	while true do
		task.wait(6)
		indexAstuce = indexAstuce % #ASTUCES + 1
		astuce.Text = ASTUCES[indexAstuce]
	end
end)

-- Panneau des réglages (menu ou touche P en jeu)
local panneau = cadre({ Size = UDim2.fromOffset(480, 430), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.08, Visible = false }, menuEcran)
arrondi(panneau, 12)
contour(panneau, MAGENTA, 0.3)
texte({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 16), Text = "RÉGLAGES", TextColor3 = MAGENTA }, panneau)

local function libelle(t: string, y: number)
	texte({ Size = UDim2.new(0.4, -24, 0, 18), Position = UDim2.fromOffset(24, y + 4), Text = t, TextXAlignment = Enum.TextXAlignment.Left, Font = POLICE_FINE }, panneau)
end

local valeurs = Reglages.valeurs :: any
local afficheurs: { () -> () } = {}

local function curseur(nom: string, y: number, min: number, max: number, pas: number, cle: string, format: (number) -> string)
	libelle(nom, y)
	local barre = cadre({ Size = UDim2.new(0.38, 0, 0, 8), Position = UDim2.new(0.4, 0, 0, y + 9), BackgroundColor3 = Color3.fromRGB(40, 44, 60) }, panneau)
	arrondi(barre, 4)
	local rempli = cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = MAGENTA }, barre)
	arrondi(rempli, 4)
	local poignee = cadre({ Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = BLANC }, barre)
	arrondi(poignee, 8)
	local valeurTexte = texte({ Size = UDim2.fromOffset(70, 18), Position = UDim2.new(1, -24, 0, y + 4), AnchorPoint = Vector2.new(1, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Right }, panneau)
	local function afficher()
		local v = valeurs[cle] :: number
		local f = math.clamp((v - min) / (max - min), 0, 1)
		rempli.Size = UDim2.fromScale(f, 1)
		poignee.Position = UDim2.fromScale(f, 0.5)
		valeurTexte.Text = format(v)
	end
	table.insert(afficheurs, afficher)
	local glisse = false
	local function regler(x: number)
		local f = math.clamp((x - barre.AbsolutePosition.X) / math.max(barre.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor((min + f * (max - min)) / pas + 0.5) * pas
		Reglages.changer(cle, v)
		afficher()
	end
	local zone = creer("TextButton", { Size = UDim2.new(1, 16, 0, 26), Position = UDim2.new(0, -8, 0.5, -13), BackgroundTransparency = 1, Text = "" }, barre) :: TextButton
	zone.InputBegan:Connect(function(e: InputObject)
		if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
			glisse = true
			regler(e.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(e: InputObject)
		if glisse and (e.UserInputType == Enum.UserInputType.MouseMovement or e.UserInputType == Enum.UserInputType.Touch) then
			regler(e.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(e: InputObject)
		if e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch then
			glisse = false
		end
	end)
end

local function interrupteur(nom: string, y: number, cle: string)
	libelle(nom, y)
	local b = creer("TextButton", {
		Size = UDim2.fromOffset(90, 26),
		Position = UDim2.new(1, -24, 0, y),
		AnchorPoint = Vector2.new(1, 0),
		Font = POLICE,
		TextSize = 16,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, panneau) :: TextButton
	arrondi(b, 6)
	local function afficher()
		local v = valeurs[cle] == true
		b.Text = if v then "OUI" else "NON"
		b.BackgroundColor3 = if v then MAGENTA else Color3.fromRGB(40, 44, 60)
		b.TextColor3 = if v then FOND else BLANC
	end
	table.insert(afficheurs, afficher)
	b.MouseButton1Click:Connect(function()
		Reglages.changer(cle, not (valeurs[cle] == true))
		Sons.jouer("menu_clic", { groupe = "Interface" })
		afficher()
	end)
end

local function pourcent(v: number): string
	return `{math.floor(v * 100 + 0.5)} %`
end
curseur("Sensibilité", 70, 0.2, 3, 0.05, "sensibilite", function(v)
	return string.format("%.2f", v)
end)
curseur("Champ de vision", 110, 70, 110, 1, "fov", function(v)
	return `{math.floor(v + 0.5)}°`
end)
curseur("Volume des effets", 150, 0, 1, 0.05, "volumeEffets", pourcent)
interrupteur("Sprint automatique", 196, "sprintAuto")
interrupteur("Balancement de la tête", 236, "balancement")
interrupteur("Secousses de caméra", 276, "secousses")
local boutonFermer = bouton("FERMER", UDim2.fromOffset(200, 42), UDim2.new(0.5, -100, 1, -62), panneau, MAGENTA)
boutonFermer.Modal = true


--------------------------------------------------------------------------------
-- Panneau des SKINS : onglets d'armes, aperçu 3D qui tourne, cartes de skins, ÉQUIPER
--------------------------------------------------------------------------------
local panneauSkins = cadre({ Size = UDim2.fromOffset(900, 540), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.05, Visible = false }, menuEcran)
arrondi(panneauSkins, 12)
contour(panneauSkins, ORANGE, 0.3)
-- le panneau rétrécit sur les petits écrans
local echelleSkins = creer("UIScale", {}, panneauSkins) :: UIScale
local function majEchelleSkins()
	local v = camera.ViewportSize
	echelleSkins.Scale = math.clamp(math.min(v.X / 940, v.Y / 580), 0.35, 1.25)
end
majEchelleSkins()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(majEchelleSkins)
texte({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 14), Text = "SKINS D'ARMES", TextColor3 = ORANGE }, panneauSkins)

local armeSkins = Armes.ORDRE[1]
local skinApercu = Armes3D.skins[1].id
local onglets: { [string]: TextButton } = {}
local cartes: { [string]: { cadre: TextButton, equipe: TextLabel, contour: UIStroke } } = {}

-- aperçu 3D
local vueSkins = creer("ViewportFrame", {
	Size = UDim2.fromOffset(540, 330),
	Position = UDim2.fromOffset(24, 104),
	BackgroundColor3 = Color3.fromRGB(14, 16, 28),
	BackgroundTransparency = 0,
	Ambient = Color3.fromRGB(120, 120, 135),
	LightColor = Color3.fromRGB(255, 248, 235),
	LightDirection = Vector3.new(-0.6, -1, -0.5),
}, panneauSkins) :: ViewportFrame
arrondi(vueSkins, 10)
creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 74, 100), Color3.fromRGB(20, 20, 30)) }, vueSkins)
local cameraSkins = Instance.new("Camera")
cameraSkins.FieldOfView = 32
cameraSkins.Parent = vueSkins
vueSkins.CurrentCamera = cameraSkins
local mondeSkins = Instance.new("WorldModel")
mondeSkins.Parent = vueSkins
local modeleApercu: Model? = nil
local centreApercu = Vector3.zero

local nomSkin = texte({ Size = UDim2.fromOffset(540, 30), Position = UDim2.fromOffset(24, 442), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 26, TextScaled = false, Font = Enum.Font.GothamBlack }, panneauSkins)
local rareteSkin = texte({ Size = UDim2.fromOffset(200, 20), Position = UDim2.fromOffset(24, 474), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 16 }, panneauSkins)
local descSkin = texte({ Size = UDim2.fromOffset(540, 36), Position = UDim2.fromOffset(24, 494), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextScaled = false, TextSize = 14, Font = POLICE_FINE, TextColor3 = GRIS }, panneauSkins)
local avisImport = texte({ Size = UDim2.fromOffset(520, 36), Position = UDim2.fromOffset(34, 394), Text = "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 13, Font = POLICE_FINE, TextColor3 = JAUNE, ZIndex = 3 }, panneauSkins)

local function skinDe(id: string): Armes3D.Skin
	for _, sk in Armes3D.skins do
		if sk.id == id then
			return sk
		end
	end
	return Armes3D.skins[1]
end

local function skinEquipe(nom: string): string
	return Assembleur.skinValide(joueur:GetAttribute("Skin_" .. nom))
end

local function majApercu()
	if modeleApercu then
		modeleApercu:Destroy()
	end
	local m = Assembleur.construire(armeSkins, { ancre = true, collisions = false, skin = skinApercu })
	local def = Armes3D.armes[armeSkins]
	centreApercu = if def then def.pieces.Corps.centre else Vector3.zero
	local taille = if def then def.pieces.Corps.taille else Vector3.new(1, 1, 3)
	local distance = math.max(taille.Z, taille.Y * 2.2) * 1.65 + 0.6
	cameraSkins.CFrame = CFrame.lookAt(Vector3.new(0, distance * 0.18, distance), Vector3.zero)
	m.Parent = mondeSkins
	modeleApercu = m
	local sk = skinDe(skinApercu)
	nomSkin.Text = string.upper(sk.nom) .. "  ·  " .. string.upper(Armes.liste[armeSkins].affichage)
	rareteSkin.Text = string.upper(sk.rarete)
	rareteSkin.TextColor3 = sk.couleurRarete
	descSkin.Text = sk.description
	local etat, message = messageArmes()
	avisImport.Text = if etat == "ok" then "" else "⚠ " .. message
	majEtatArmes()
end

local function majCartes()
	local equipe = skinEquipe(armeSkins)
	for id, c in cartes do
		c.equipe.Visible = id == equipe
		c.contour.Transparency = if id == skinApercu then 0 else 0.7
		c.contour.Thickness = if id == skinApercu then 2 else 1
	end
	for nom, b in onglets do
		b.BackgroundColor3 = if nom == armeSkins then ORANGE else FOND
		b.TextColor3 = if nom == armeSkins then FOND else BLANC
	end
end

-- onglets des armes
for i, nom in Armes.ORDRE do
	local b = creer("TextButton", {
		Size = UDim2.fromOffset(196, 36),
		Position = UDim2.fromOffset(24 + (i - 1) * 216, 56),
		Text = string.upper(Armes.liste[nom].affichage),
		Font = POLICE,
		TextSize = 18,
		TextColor3 = BLANC,
		BackgroundColor3 = FOND,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, panneauSkins) :: TextButton
	arrondi(b, 8)
	contour(b, ORANGE, 0.4)
	b.MouseButton1Click:Connect(function()
		Sons.jouer("menu_clic", { groupe = "Interface" })
		armeSkins = nom
		skinApercu = skinEquipe(nom)
		majApercu()
		majCartes()
	end)
	onglets[nom] = b
end

-- cartes des skins
local liste = creer("ScrollingFrame", {
	Size = UDim2.fromOffset(300, 370),
	Position = UDim2.fromOffset(580, 104),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.fromOffset(0, #Armes3D.skins * 62),
}, panneauSkins) :: ScrollingFrame
creer("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, liste)
for i, sk in Armes3D.skins do
	local carte = creer("TextButton", {
		Size = UDim2.new(1, -8, 0, 56),
		LayoutOrder = i,
		Text = "",
		BackgroundColor3 = Color3.fromRGB(18, 20, 34),
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, liste) :: TextButton
	arrondi(carte, 8)
	local trait = contour(carte, sk.couleurRarete, 0.7)
	creer("UIGradient", { Color = ColorSequence.new(sk.couleurRarete:Lerp(Color3.new(0, 0, 0), 0.65), Color3.fromRGB(18, 20, 34)) }, carte)
	local pastille = cadre({ Size = UDim2.fromOffset(6, 40), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = sk.couleurRarete, BackgroundTransparency = 0 }, carte)
	arrondi(pastille, 3)
	local lueur = cadre({ Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -24, 0, 10), BackgroundColor3 = sk.neon, BackgroundTransparency = 0 }, carte)
	arrondi(lueur, 7)
	texte({ Size = UDim2.new(1, -60, 0, 22), Position = UDim2.fromOffset(24, 7), Text = string.upper(sk.nom), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 18 }, carte)
	texte({ Size = UDim2.new(1, -60, 0, 16), Position = UDim2.fromOffset(24, 31), Text = sk.rarete, TextColor3 = sk.couleurRarete, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 14, Font = POLICE_FINE }, carte)
	local equipe = texte({ Size = UDim2.fromOffset(80, 16), Position = UDim2.new(1, -10, 1, -8), AnchorPoint = Vector2.new(1, 1), Text = "✔ ÉQUIPÉ", TextColor3 = Color3.fromRGB(120, 255, 160), TextXAlignment = Enum.TextXAlignment.Right, TextScaled = false, TextSize = 13, Visible = false }, carte)
	carte.MouseEnter:Connect(function()
		Sons.jouer("menu_survol", { groupe = "Interface" })
	end)
	carte.MouseButton1Click:Connect(function()
		Sons.jouer("menu_clic", { groupe = "Interface" })
		skinApercu = sk.id
		majApercu()
		majCartes()
	end)
	cartes[sk.id] = { cadre = carte, equipe = equipe, contour = trait }
end

local boutonEquiper = bouton("ÉQUIPER", UDim2.fromOffset(300, 46), UDim2.fromOffset(580, 478), panneauSkins, ORANGE)
local boutonFermerSkins = bouton("✕", UDim2.fromOffset(40, 40), UDim2.new(1, -54, 0, 12), panneauSkins, ORANGE)
boutonEquiper.MouseButton1Click:Connect(function()
	Remotes.ChoisirSkin:FireServer(armeSkins, skinApercu)
end)
joueur.AttributeChanged:Connect(function(attribut)
	if string.sub(attribut, 1, 5) == "Skin_" and panneauSkins.Visible then
		majCartes()
	end
end)

-- l'arme tourne doucement dans l'aperçu
RunService.RenderStepped:Connect(function()
	local m = modeleApercu
	if m and panneauSkins.Visible then
		local angle = os.clock() * 0.6
		m:PivotTo(CFrame.Angles(0.12, angle, 0) * CFrame.new(-centreApercu))
	end
end)

local function majEtatMenu()
	Etat.menuOuvert = menuPrincipal or panneau.Visible or panneauSkins.Visible
	Etat.reglagesOuverts = panneau.Visible
	menu.Visible = menuPrincipal
	ecran.Enabled = not menuPrincipal
	UserInputService.MouseIconEnabled = Etat.menuOuvert
	if Etat.menuOuvert and UserInputService.GamepadEnabled then
		GuiService.SelectedObject = if panneau.Visible then boutonFermer elseif panneauSkins.Visible then boutonEquiper else boutonJouer
	end
end

local function ouvrirReglages(ouvert: boolean)
	panneau.Visible = ouvert
	for _, f in afficheurs do
		f()
	end
	majEtatMenu()
end

local function ouvrirSkins(ouvert: boolean)
	panneauSkins.Visible = ouvert
	if ouvert then
		panneau.Visible = false
		skinApercu = skinEquipe(armeSkins)
		majApercu()
		majCartes()
	elseif modeleApercu then
		modeleApercu:Destroy()
		modeleApercu = nil
	end
	majEtatMenu()
end

montrerAide = function(duree: number?)
	if menuPrincipal then
		aide.Position = UDim2.new(1, -40, 0.5, 0)
		aide.AnchorPoint = Vector2.new(1, 0.5)
	else
		aide.Position = UDim2.new(0, 28, 0.5, 0)
		aide.AnchorPoint = Vector2.new(0, 0.5)
	end
	aide.Visible = true
	jetonAide += 1
	local jeton = jetonAide
	if duree then
		task.delay(duree, function()
			if jeton == jetonAide then
				aide.Visible = false
			end
		end)
	end
end

local function jouer()
	if not menuPrincipal then
		return
	end
	menuPrincipal = false
	aide.Visible = false
	Remotes.Rejoindre:FireServer()
	camera.CameraType = Enum.CameraType.Custom
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if h then
		camera.CameraSubject = h
	end
	majEtatMenu()
	montrerAide(14)
	if Sons.etat() == "ok" or Sons.etat() == "chargement" then
		afficherMessage("BIENVENUE DANS L'ARÈNE", "Cours, glisse, saute sur les murs… et ne t'arrête jamais.", CYAN, 3)
	else
		afficherMessage("PAS DE SON", Sons.explication(), JAUNE, 7)
	end
end

boutonJouer.MouseButton1Click:Connect(jouer)
boutonReglages.MouseButton1Click:Connect(function()
	ouvrirSkins(false)
	ouvrirReglages(true)
end)
boutonSkins.MouseButton1Click:Connect(function()
	ouvrirSkins(true)
end)
boutonFermerSkins.MouseButton1Click:Connect(function()
	ouvrirSkins(false)
end)
boutonAide.MouseButton1Click:Connect(function()
	if aide.Visible then
		aide.Visible = false
	else
		montrerAide(nil)
	end
end)
boutonFermer.MouseButton1Click:Connect(function()
	ouvrirReglages(false)
end)

UserInputService.InputBegan:Connect(function(entree, traite)
	if traite then
		return
	end
	if entree.KeyCode == Enum.KeyCode.H and not menuPrincipal then
		if aide.Visible then
			aide.Visible = false
		else
			montrerAide(nil)
		end
	elseif entree.KeyCode == Enum.KeyCode.P and not menuPrincipal then
		ouvrirReglages(not panneau.Visible)
	elseif entree.KeyCode == Enum.KeyCode.K and not menuPrincipal then
		ouvrirSkins(not panneauSkins.Visible)
	elseif entree.KeyCode == Enum.KeyCode.ButtonStart and not menuPrincipal then
		ouvrirReglages(not panneau.Visible)
	end
end)

majEtatMenu()

-- Grand compte à rebours au centre
local compteGrand = texte({ Size = UDim2.fromOffset(400, 140), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", TextTransparency = 1, Font = Enum.Font.GothamBlack }, ecran)
creer("UIStroke", { Color = FOND, Thickness = 3, Transparency = 0.3 }, compteGrand)
local function afficherGrand(t: string, couleur: Color3)
	compteGrand.Text = t
	compteGrand.TextColor3 = couleur
	compteGrand.TextTransparency = 0
	compteGrand.Size = UDim2.fromOffset(520, 180)
	TweenService:Create(compteGrand, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(380, 130),
		TextTransparency = 1,
	}):Play()
end
local dernierCompte = -1

--------------------------------------------------------------------------------
-- Mise à jour à chaque image
--------------------------------------------------------------------------------

local function formatTemps(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", secondes // 60, secondes % 60)
end

local etatPrecedent = ""

local angleMenu = 0

RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()

	-- Caméra qui tourne autour de l'arène derrière le menu
	if menuPrincipal then
		angleMenu += dt * 0.07
		camera.CameraType = Enum.CameraType.Scriptable
		local pos = Vector3.new(math.cos(angleMenu) * 175, 78, math.sin(angleMenu) * 175)
		camera.CFrame = CFrame.lookAt(pos, Vector3.new(0, 12, 0))
		camera.FieldOfView = 62
	end
	if Etat.menuOuvert then
		UserInputService.MouseIconEnabled = true
	end
	local perso = joueur.Character
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")

	-- Vie
	local vie = if hum then math.max(0, hum.Health) else 0
	local max = if hum then hum.MaxHealth else 100
	vieChiffre.Text = tostring(math.ceil(vie))
	barreVie.Size = UDim2.fromScale(math.clamp(vie / max, 0, 1), 1)
	barreVie.BackgroundColor3 = if vie / max < 0.35 then ROUGE else CYAN

	-- Arme
	local arme = Armes.liste[Etat.arme]
	if arme then
		nomArme.Text = arme.affichage
		nomArme.TextColor3 = arme.couleur
		if Etat.enRecharge then
			munitionsTexte.Text = "RECHARGE…"
		else
			munitionsTexte.Text = `{Etat.munitions[arme.nom] or 0} / {arme.chargeur}`
		end
		for nom, c in cases do
			local actif = nom == arme.nom
			c.BackgroundColor3 = if actif then Armes.liste[nom].couleur else Color3.fromRGB(30, 34, 50)
			c.TextColor3 = if actif then FOND else BLANC
		end
	end

	-- Viseur : s'écarte après un tir et quand on va vite
	local ecartTir = math.clamp(1 - (t - Etat.dernierTir) * 4, 0, 1)
	local ecart = 7 + ecartTir * 9 + math.clamp(Etat.vitesse / 12, 0, 6)
	if arme and arme.nom == "Eventail" then
		ecart += 10
	end
	local positions = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }
	for i, b in branches do
		local d = positions[i]
		b.Size = if d.X == 0 then UDim2.fromOffset(2, 9) else UDim2.fromOffset(9, 2)
		b.Position = UDim2.fromOffset(d.X * (ecart + 4.5), d.Y * (ecart + 4.5))
	end
	local avecLunette = Etat.zoomFov ~= nil and arme ~= nil and arme.nom == "Aiguille"
	lunette.Visible = avecLunette
	viseur.Visible = not avecLunette and hum ~= nil and hum.Health > 0
	if t > finMarqueur then
		for _, b in branchesMarqueur do
			b.BackgroundTransparency = math.min(1, b.BackgroundTransparency + 0.15)
		end
	end

	-- Vitesse, dash, grappin
	vitesseTexte.Text = tostring(math.floor(Etat.vitesse + 0.5))
	local ratio = math.clamp((Etat.vitesse - 20) / 70, 0, 1)
	vitesseTexte.TextColor3 = BLANC:Lerp(CYAN, ratio)
	for i, p in pastillesDash do
		p.BackgroundTransparency = if i <= Etat.chargesDash then 0 else 0.75
	end
	local resteGrappin = Etat.grappinPretA - t
	barreGrappin.Size = UDim2.fromScale(if resteGrappin > 0 then 1 - resteGrappin / Config.MOUVEMENT.GRAPPIN_RECHARGE else 1, 1)

	-- Grappin : losange sur le point jaune visé, trait sous le viseur si une surface est à portée
	local cible = Etat.cibleGrappin
	if cible and Etat.cibleGrappinAssistee then
		local pos, visible = camera:WorldToViewportPoint(cible)
		losange.Visible = visible
		losange.Position = UDim2.fromOffset(pos.X, pos.Y)
		portee.Visible = false
	else
		losange.Visible = false
		portee.Visible = cible ~= nil and not avecLunette and viseur.Visible
	end

	-- Lignes de vitesse
	local forceVitesse = math.clamp((Etat.vitesse - 55) / 55, 0, 1)
	for _, l in lignesVitesse do
		l.phase = (l.phase + dt * (1.2 + forceVitesse * 3)) % 1
		local r = 0.34 + l.phase * 0.18
		l.cadre.Position = UDim2.fromScale(0.5 + math.cos(l.angle) * r, 0.5 + math.sin(l.angle) * r)
		l.cadre.BackgroundTransparency = 1 - forceVitesse * 0.5 * (1 - l.phase)
	end

	-- Couleurs : désaturé quand on a peu de vie
	local ratioVie = if hum and max > 0 then vie / max else 1
	local faible = if hum and ratioVie < 0.35 then 1 - ratioVie / 0.35 else 0
	couleursEcran.Saturation = -0.6 * faible + forceVitesse * 0.12
	couleursEcran.TintColor = Color3.new(1, 1 - faible * 0.15, 1 - faible * 0.15)

	-- Indicateur de direction des dégâts
	if sourceDegats and t < finDegats and perso then
		local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if racine then
			local vers = sourceDegats - racine.Position
			local local_ = camera.CFrame:VectorToObjectSpace(vers)
			local angle = math.atan2(local_.X, -local_.Z)
			flecheDegats.Position = UDim2.fromOffset(math.sin(angle) * 90, -math.cos(angle) * 90)
			flecheDegats.Rotation = math.deg(angle) + 90
			flecheDegats.BackgroundTransparency = math.clamp(1 - (finDegats - t), 0, 1)
		end
	else
		flecheDegats.BackgroundTransparency = 1
	end

	-- Partie
	local etat = (ReplicatedStorage:GetAttribute("EtatPartie") or "EnCours") :: string
	local finPhase = (ReplicatedStorage:GetAttribute("FinPhase") or 0) :: number
	local reste = finPhase - workspace:GetServerTimeNow()
	chrono.Text = formatTemps(reste)
	local meneur = (ReplicatedStorage:GetAttribute("Meneur") or "") :: string
	local scoreMax = (ReplicatedStorage:GetAttribute("ScoreVictoire") or Config.PARTIE.SCORE_VICTOIRE) :: number
	objectif.Text = if meneur ~= "" then `Objectif {scoreMax} · En tête : {meneur}` else `Premier à {scoreMax} éliminations`

	-- Compte à rebours, début et fin de partie
	if etat == "Depart" then
		local n = math.ceil(reste)
		if n ~= dernierCompte and n >= 1 and n <= 3 and not menuPrincipal then
			afficherGrand(tostring(n), BLANC)
			Sons.jouer("compte", { groupe = "Interface" })
		end
		dernierCompte = n
		if etatPrecedent ~= "Depart" then
			afficherMessage("PRÉPAREZ-VOUS", `Premier à {scoreMax} éliminations`, CYAN, 2)
		end
	elseif etat == "EnCours" and etatPrecedent == "Depart" and not menuPrincipal then
		afficherGrand("GO !", CYAN)
		Sons.jouer("partie_debut", { groupe = "Interface" })
	end
	if etat == "Fin" and etatPrecedent ~= "Fin" and etatPrecedent ~= "" then
		Sons.jouer("partie_fin", { groupe = "Interface" })
	end

	if etat == "Fin" then
		podium.Visible = true
		podiumChrono.Text = `Nouvelle partie dans {math.max(0, math.ceil(reste))} s`
		if etatPrecedent ~= "Fin" then
			local texteBrut = (ReplicatedStorage:GetAttribute("Podium") or "") :: string
			local medailles = { "🥇", "🥈", "🥉" }
			local i = 0
			for entree in string.gmatch(texteBrut, "[^|]+") do
				i += 1
				if i > 3 then
					break
				end
				local nom, score = string.match(entree, "^(.*):(%d+)$")
				lignesPodium[i].Text = `{medailles[i]}  {nom or entree}   —   {score or "0"} élim.`
			end
			for j = i + 1, 3 do
				lignesPodium[j].Text = ""
			end
		end
	else
		podium.Visible = false
	end
	etatPrecedent = etat
end)
