--!strict
-- 🖥️ L'INTERFACE : viseur, vie, munitions, vitesse, dash, grappin, fil des éliminations,
-- chrono de la partie, podium, aide des touches (H).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Config = require(ReplicatedStorage.Shared.Config)
local Etat = require(script.Parent.Etat)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local POLICE = Enum.Font.GothamBold
local POLICE_FINE = Enum.Font.GothamMedium
local CYAN = Color3.fromRGB(0, 225, 255)
local BLANC = Color3.fromRGB(240, 244, 255)
local ROUGE = Color3.fromRGB(255, 70, 90)
local FOND = Color3.fromRGB(10, 12, 22)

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
UserInputService.MouseIconEnabled = false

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

local function contour(objet: Instance, couleur: Color3, transparence: number?)
	creer("UIStroke", { Color = couleur, Thickness = 1.5, Transparency = transparence or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, objet)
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
local aide = cadre({ Size = UDim2.fromOffset(290, 300), Position = UDim2.new(0, 28, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 0.25 }, ecran)
arrondi(aide, 10)
contour(aide, CYAN, 0.5)
local deplacement = touche(Enum.KeyCode.W) .. touche(Enum.KeyCode.A) .. touche(Enum.KeyCode.S) .. touche(Enum.KeyCode.D)
local lignesAide = {
	{ "VÉLOCITÉ", "" },
	{ deplacement, "se déplacer" },
	{ "Maj", "sprint" },
	{ "Espace", "saut · double saut" },
	{ "Espace sur un mur", "saut mural" },
	{ `{touche(Enum.KeyCode.C)} / Ctrl`, "glissade" },
	{ touche(Enum.KeyCode.Q), "dash" },
	{ touche(Enum.KeyCode.E), "grappin" },
	{ "Clic gauche / droit", "tirer / viser" },
	{ "1 2 3 4 · molette", "armes" },
	{ touche(Enum.KeyCode.R), "recharger" },
	{ touche(Enum.KeyCode.H), "cacher cette aide" },
}
for i, ligne in lignesAide do
	local y = 12 + (i - 1) * 23
	if i == 1 then
		texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, y), Text = ligne[1], TextColor3 = CYAN }, aide)
	else
		texte({ Size = UDim2.new(0.5, -12, 0, 16), Position = UDim2.fromOffset(12, y + 3), Text = ligne[1], TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = BLANC }, aide)
		texte({ Size = UDim2.new(0.5, -12, 0, 16), Position = UDim2.new(0.5, 0, 0, y + 3), Text = ligne[2], Font = POLICE_FINE, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(170, 180, 210) }, aide)
	end
end
task.delay(15, function()
	aide.Visible = false
end)
UserInputService.InputBegan:Connect(function(entree, traite)
	if not traite and entree.KeyCode == Enum.KeyCode.H then
		aide.Visible = not aide.Visible
	end
end)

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
	degatsTexte.Text = tostring(degats)
	degatsTexte.TextColor3 = couleur
	degatsTexte.TextTransparency = 0
	TweenService:Create(degatsTexte, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
end)

Remotes.Degats.OnClientEvent:Connect(function(source: Vector3, degats: number)
	sourceDegats = source
	finDegats = os.clock() + 1.2
	local intensite = math.clamp(degats / 60, 0.25, 0.8)
	for _, b in bords do
		b.BackgroundTransparency = 1 - intensite
		TweenService:Create(b, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	end
end)

Remotes.Elimination.OnClientEvent:Connect(function(tueur: string?, victime: string, arme: string)
	ordreFil += 1
	local ligne = texte({
		Size = UDim2.fromOffset(340, 24),
		Text = if tueur then `{tueur}  [{NOMS_ARMES[arme] or arme}]  {victime}` else `{victime}  [{NOMS_ARMES[arme] or arme}]`,
		TextScaled = false,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Right,
		LayoutOrder = -ordreFil,
	}, fil)
	if tueur == joueur.DisplayName or victime == joueur.DisplayName then
		ligne.TextColor3 = CYAN
	end
	task.delay(6, function()
		TweenService:Create(ligne, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		task.wait(0.6)
		ligne:Destroy()
	end)
	if tueur == joueur.DisplayName and victime ~= joueur.DisplayName then
		afficherMessage(`ÉLIMINÉ : {victime}`, nil, CYAN, 1.6)
	elseif victime == joueur.DisplayName then
		local par = if tueur and tueur ~= victime then `Éliminé par {tueur}` else "Tu es tombé…"
		afficherMessage(par, `Réapparition dans {Config.PARTIE.DELAI_REAPPARITION} s`, ROUGE, Config.PARTIE.DELAI_REAPPARITION)
	end
end)

--------------------------------------------------------------------------------
-- Mise à jour à chaque image
--------------------------------------------------------------------------------

local function formatTemps(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	return string.format("%d:%02d", secondes // 60, secondes % 60)
end

local etatPrecedent = ""

RunService.RenderStepped:Connect(function()
	local t = os.clock()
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
		if etatPrecedent == "Fin" then
			afficherMessage("NOUVELLE PARTIE", `Premier à {scoreMax} éliminations !`, CYAN, 2.5)
		end
	end
	etatPrecedent = etat
end)
