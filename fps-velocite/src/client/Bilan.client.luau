--!strict
-- 🏁 FIN DE PARTIE : podium, classement, ce que tu as gagné, et le vote pour la carte suivante

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local CartesUI = require(script.Parent.CartesUI)
local Etat = require(script.Parent.Etat)
local ProfilLocal = require(script.Parent.ProfilLocal)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer
local gui, racine = UI.ecran("BilanVelocite", 5)
gui.Enabled = false
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racine)

local CENTRE = Enum.TextXAlignment.Center
local MEDAILLES = { UI.JAUNE, Color3.fromRGB(205, 214, 230), Color3.fromRGB(224, 146, 84) }

UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.22 }, racine)
local titre = UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 34), Font = UI.TITRE, TextSize = 48, TextXAlignment = CENTRE }, racine)
local sousTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 96), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, racine)

-- le podium
local podium = UI.boite({ Size = UDim2.new(0.44, -90, 0, 400), Position = UDim2.fromOffset(80, 146) }, racine)
type Marche = { bloc: Frame, nom: TextLabel, score: TextLabel, hauteur: number }
local marches: { Marche } = {}
for place, d in { { 0.5, 210 }, { 0.17, 150 }, { 0.83, 110 } } do
	local couleur = MEDAILLES[place]
	local bloc = UI.cadre({ Size = UDim2.new(0.32, -8, 0, d[2]), Position = UDim2.fromScale(d[1], 1), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = couleur }, podium)
	UI.arrondi(bloc, 10)
	UI.degrade(bloc, Color3.fromRGB(255, 255, 255), Color3.fromRGB(70, 70, 84))
	UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 12), Text = tostring(place), Font = UI.TITRE, TextSize = 46, TextColor3 = UI.FOND, TextXAlignment = CENTRE }, bloc)
	local nom = UI.texte({ Size = UDim2.new(1, 20, 0, 26), Position = UDim2.new(0, -10, 0, -62), TextSize = 20, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, bloc)
	local score = UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, -34), TextSize = 15, TextColor3 = couleur, TextXAlignment = CENTRE }, bloc)
	marches[place] = { bloc = bloc, nom = nom, score = score, hauteur = d[2] }
end

-- ma partie
local moi = UI.panneau({ Size = UDim2.new(0.28, -20, 0, 400), Position = UDim2.new(0.44, 10, 0, 146) }, racine, UI.CYAN)
UI.section("TA PARTIE", UDim2.fromOffset(20, 18), moi, UI.CYAN)
local place = UI.texte({ Size = UDim2.new(1, -40, 0, 50), Position = UDim2.fromOffset(20, 50), Font = UI.TITRE, TextSize = 36 }, moi)
local valeurs: { TextLabel } = {}
for i, nom in { "Éliminations", "Morts", "Tirs dans la tête", "Meilleure série" } do
	local y = 112 + (i - 1) * 32
	UI.texte({ Size = UDim2.new(0.7, 0, 0, 24), Position = UDim2.fromOffset(20, y), Text = nom, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, moi)
	valeurs[i] = UI.texte({ Size = UDim2.new(1, -40, 0, 24), Position = UDim2.fromOffset(20, y), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right }, moi)
end
local gagnes = UI.texte({ Size = UDim2.new(1, -40, 0, 44), Position = UDim2.fromOffset(20, 256), TextSize = 32, TextColor3 = UI.JAUNE }, moi)
local niveau = UI.texte({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 316), TextSize = 15 }, moi)
local jauge = UI.jauge(UDim2.new(1, -40, 0, 14), UDim2.fromOffset(20, 344), moi, UI.CYAN)

-- le classement complet
local classement = UI.panneau({ Size = UDim2.new(0.28, -80, 0, 400), Position = UDim2.new(0.72, 0, 0, 146) }, racine)
UI.section("CLASSEMENT", UDim2.fromOffset(20, 18), classement, UI.MAGENTA)
local lignes = UI.boite({ Size = UDim2.new(1, -32, 1, -60), Position = UDim2.fromOffset(16, 50) }, classement)
UI.liste(lignes, true, 4)

-- le vote
local vote = UI.boite({ Size = UDim2.new(1, -160, 0, 260), Position = UDim2.new(0, 80, 1, -30), AnchorPoint = Vector2.new(0, 1) }, racine)
local voteTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 26), Font = UI.TITRE, TextSize = 18, TextXAlignment = CENTRE }, vote)
local rangee = UI.boite({ Size = UDim2.new(1, 0, 0, 196), Position = UDim2.fromOffset(0, 48) }, vote)
UI.liste(rangee, false, 24, Enum.HorizontalAlignment.Center)
local tuiles: { [string]: CartesUI.Tuile } = {}
local ordre: { string } = {}
local monVote = ""

local function majVotes()
	for id, t in tuiles do
		local n = tonumber(ReplicatedStorage:GetAttribute("Votes_" .. id)) or 0
		t:marquer(id == monVote, if n > 1 then `{n} VOTES` elseif n == 1 then "1 VOTE" else "")
	end
end

local function voter(id: string)
	if Etat.bilanOuvert and tuiles[id] then
		monVote = id
		Remotes.Vote:FireServer(id)
		majVotes()
	end
end

local function creerVote()
	UI.vider(rangee)
	table.clear(tuiles)
	table.clear(ordre)
	monVote = ""
	local choix = ReplicatedStorage:GetAttribute("VoteChoix")
	if typeof(choix) ~= "string" or choix == "" then
		return
	end
	for i, id in string.split(choix, ",") do
		table.insert(ordre, id)
		tuiles[id] = CartesUI.tuile(rangee, id, UDim2.fromOffset(330, 196), i, function()
			voter(id)
		end)
	end
	majVotes()
end
ReplicatedStorage:GetAttributeChangedSignal("VoteChoix"):Connect(creerVote)
ReplicatedStorage.AttributeChanged:Connect(function(nom: string)
	if string.sub(nom, 1, 6) == "Votes_" then
		majVotes()
	end
end)

local TOUCHES = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
UserInputService.InputBegan:Connect(function(e: InputObject)
	local i = TOUCHES[e.KeyCode]
	if i and ordre[i] and gui.Enabled then
		Sons.jouer("menu_clic", { groupe = "Interface" })
		voter(ordre[i])
	end
end)

--------------------------------------------------------------------------------

local function compter(texte: TextLabel, vers: number, duree: number, format: (number) -> string)
	task.spawn(function()
		local debut = os.clock()
		while os.clock() - debut < duree do
			local q = (os.clock() - debut) / duree
			texte.Text = format(vers * (1 - (1 - q) ^ 3))
			task.wait()
		end
		texte.Text = format(vers)
	end)
end

local function fermer()
	Etat.bilanOuvert = false
	Etat.menuOuvert = Etat.pageOuverte
	gui.Enabled = false
	if not Etat.pageOuverte then
		UserInputService.MouseIconEnabled = false
	end
end

Remotes.Bilan.OnClientEvent:Connect(function(b: any)
	if typeof(b) ~= "table" or Etat.menuPrincipal then
		return
	end
	local p = tonumber(b.place) or 1
	titre.Text = if p == 1 then "VICTOIRE" elseif p <= 3 then "SUR LE PODIUM" else "PARTIE TERMINÉE"
	titre.TextColor3 = MEDAILLES[p] or UI.BLANC
	sousTitre.Text = CartesUI.nom(tostring(b.carte))
	place.Text = if p == 1 then "1re place" else `{p}e place`
	place.TextColor3 = MEDAILLES[p] or UI.BLANC
	for i, cle in { "elims", "morts", "tetes", "serie" } do
		valeurs[i].Text = tostring(b[cle] or 0)
	end
	compter(gagnes, tonumber(b.eclats) or 0, 1.4, function(n: number)
		return `+{UI.nombre(n)} {Economie.SYMBOLE}`
	end)
	UI.vider(lignes)
	for i, l in b.lignes or {} do
		if i <= 3 then
			local m = marches[i]
			m.nom.Text = tostring(l.nom)
			m.nom.TextColor3 = if l.ref == joueur then UI.CYAN else UI.BLANC
			m.score.Text = `{l.elims} élim.`
			m.bloc.Size = UDim2.new(0.32, -8, 0, 20)
			task.delay((3 - i) * 0.25, function()
				UI.anim(m.bloc, 0.45, { Size = UDim2.new(0.32, -8, 0, m.hauteur) }, Enum.EasingStyle.Back)
			end)
		end
		if i <= 9 then
			local ligne = UI.cadre({ Size = UDim2.new(1, 0, 0, 32), LayoutOrder = i, BackgroundColor3 = if l.ref == joueur then UI.CYAN else UI.CLAIR, BackgroundTransparency = if l.ref == joueur then 0.7 else 0.55 }, lignes)
			UI.arrondi(ligne, 6)
			UI.texte({ Size = UDim2.new(0, 24, 1, 0), Position = UDim2.fromOffset(10, 0), Text = tostring(i), TextSize = 14, TextColor3 = MEDAILLES[i] or UI.GRIS }, ligne)
			UI.texte({ Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(36, 0), Text = tostring(l.nom), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd }, ligne)
			UI.texte({ Size = UDim2.new(1, -12, 1, 0), Text = `{l.elims} / {l.morts}`, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right }, ligne)
		end
	end
	local n, dans, pour = ProfilLocal.niveau()
	niveau.Text = `NIVEAU {n}   ·   {UI.nombre(dans)} / {UI.nombre(pour)} XP`
	jauge:regler(0)
	jauge:regler(dans / math.max(1, pour), 1.2)
	Etat.bilanOuvert = true
	Etat.menuOuvert = true
	gui.Enabled = true
	creerVote()
end)

RunService.RenderStepped:Connect(function()
	if not Etat.bilanOuvert then
		return
	end
	local etat = ReplicatedStorage:GetAttribute("EtatPartie")
	-- « Bilan » arrive juste avant « Fin » : on attend la suite avant de refermer
	if etat == "Depart" then
		fermer()
		return
	end
	gui.Enabled = not Etat.pageOuverte
	UserInputService.MouseIconEnabled = true
	local reste = math.max(0, math.ceil((tonumber(ReplicatedStorage:GetAttribute("FinPhase")) or 0) - workspace:GetServerTimeNow()))
	voteTitre.Text = if etat == "Fin" then `VOTE POUR LA PROCHAINE CARTE   ·   {reste} s` else "FIN DE LA PARTIE"
end)
