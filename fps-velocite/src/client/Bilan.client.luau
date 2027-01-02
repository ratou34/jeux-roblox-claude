--!strict
-- 🏁 FIN DE PARTIE : résultat, classement, ce que tu as gagné, et le vote pour la carte suivante

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local CartesUI = require(script.Parent.CartesUI)
local Etat = require(script.Parent.Etat)
local Manette = require(script.Parent.Manette)
local ProfilLocal = require(script.Parent.ProfilLocal)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer
local gui, racine = UI.ecran("BilanHookshot", 5)
gui.Enabled = false
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racine)

local MEDAILLES = { UI.JAUNE, Color3.fromRGB(200, 204, 210), Color3.fromRGB(205, 142, 92) }

UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.08 }, racine)
local titre = UI.texte({ Size = UDim2.fromOffset(900, 100), Position = UDim2.fromOffset(60, 44), Font = UI.TITRE, TextSize = 112 }, racine)
local sousTitre = UI.texte({ Size = UDim2.fromOffset(600, 28), Position = UDim2.fromOffset(64, 146), Font = UI.TEXTE, TextSize = 22, TextColor3 = UI.GRIS }, racine)

-- à gauche : ma partie
local moi = UI.boite({ Size = UDim2.new(0.5, -104, 0, 320), Position = UDim2.fromOffset(64, 204) }, racine)
UI.section("TA PARTIE", UDim2.new(), moi)
local place = UI.texte({ Size = UDim2.fromScale(1, 0) + UDim2.fromOffset(0, 26), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right }, moi)
local valeurs: { TextLabel } = {}
local noms: { TextLabel } = {}
local colonnes: { Frame } = {}
local ICONES = { "tir", "elim", "tete", "serie" }
for i, nom in { "Éliminations", "Morts", "Tirs dans la tête", "Meilleure série" } do
	local c = UI.boite({ Size = UDim2.new(0.25, -12, 0, 100), Position = UDim2.new((i - 1) / 4, 0, 0, 40) }, moi)
	UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), c)
	colonnes[i] = c
	valeurs[i] = UI.texte({ Size = UDim2.new(1, -48, 0, 56), Position = UDim2.fromOffset(48, 12), TextSize = 56 }, c)
	Icones.creer(c, ICONES[i], 36, UI.BLEU, { Position = UDim2.fromOffset(0, 24) })
	noms[i] = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 70), Text = nom, Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, c)
end
local filetMoi = UI.filet(UDim2.fromOffset(0, 176), UDim2.new(1, -12, 0, 1), moi)
local gagnes = UI.riche({ Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 192), TextSize = 42, TextColor3 = UI.JAUNE }, moi)
local niveau = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 250), Font = UI.TEXTE, TextSize = 19 }, moi)
local jauge = UI.jauge(UDim2.new(1, -12, 0, 6), UDim2.fromOffset(0, 284), moi, UI.BLANC)

-- à droite : le classement complet
local classement = UI.boite({ Size = UDim2.new(0.5, -104, 0, 460), Position = UDim2.new(0.5, 40, 0, 72) }, racine)
UI.section("CLASSEMENT", UDim2.new(), classement)
local uniteScore = UI.texte({ Size = UDim2.fromScale(1, 0) + UDim2.fromOffset(-14, 26), Text = "Éliminations / morts", Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, classement)
local lignes = UI.boite({ Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 38) }, classement)
UI.liste(lignes, true, 2)

-- en bas : le vote
local vote = UI.boite({ Size = UDim2.new(1, -128, 0, 310), Position = UDim2.new(0, 64, 1, -36), AnchorPoint = Vector2.new(0, 1) }, racine)
local voteTitre = UI.texte({ Size = UDim2.new(1, 0, 0, 28), TextSize = 21 }, vote)
local rangee = UI.boite({ Size = UDim2.new(1, 0, 0, 268), Position = UDim2.fromOffset(0, 42) }, vote)
UI.liste(rangee, false, 16)

-- un téléphone a moins de hauteur : tout se resserre pour que le vote ne recouvre rien
local function disposer()
	local petit = UI.telephone()
	local function y(normal: number, telephone: number): number
		return if petit then telephone else normal
	end
	titre.Position = UDim2.fromOffset(60, y(44, 12))
	sousTitre.Position = UDim2.fromOffset(64, y(146, 112))
	moi.Position = UDim2.fromOffset(64, y(204, 152))
	for i, c in colonnes do
		c.Position = UDim2.new((i - 1) / 4, 0, 0, y(40, 32))
	end
	filetMoi.Visible = not petit
	gagnes.cadre.Position = UDim2.fromOffset(0, y(192, 130))
	niveau.Position = UDim2.fromOffset(0, y(250, 176))
	jauge.fond.Position = UDim2.fromOffset(0, y(284, 206))
	classement.Position = UDim2.new(0.5, y(40, 150), 0, y(72, 24))
	classement.Size = UDim2.new(0.5, y(-104, -190), 0, y(460, 660))
	vote.Position = UDim2.new(0, 64, 1, -y(36, 12))
end
disposer()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(disposer)

local tuiles: { [string]: CartesUI.Tuile } = {}
local ordre: { string } = {}
local monVote = ""

local function majVotes()
	for id, t in tuiles do
		local n = tonumber(ReplicatedStorage:GetAttribute("Votes_" .. id)) or 0
		t:marquer(id == monVote, if n > 1 then `{n} votes` elseif n == 1 then "1 vote" else "")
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
		tuiles[id] = CartesUI.tuile(rangee, id, UDim2.fromOffset(232, 268), i, function()
			voter(id)
		end)
		tuiles[id].dessiner()
	end
	majVotes()
end
ReplicatedStorage:GetAttributeChangedSignal("VoteChoix"):Connect(creerVote)
ReplicatedStorage.AttributeChanged:Connect(function(nom: string)
	if string.sub(nom, 1, 6) == "Votes_" then
		majVotes()
	end
end)

-- à la manette : on vote avec A
Manette.ecran(5, function()
	return gui.Enabled
end, function()
	return rangee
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

local function compter(texte: UI.Riche, vers: number, duree: number, format: (number) -> string)
	task.spawn(function()
		local debut = os.clock()
		while os.clock() - debut < duree do
			local q = (os.clock() - debut) / duree
			texte:texte(format(vers * (1 - (1 - q) ^ 3)))
			task.wait()
		end
		texte:texte(format(vers))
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
	if typeof(b) ~= "table" or Etat.menuPrincipal or Etat.entrainement or Etat.duel then
		return
	end
	local p = tonumber(b.place) or 1
	titre.Text = if p == 1 then "VICTOIRE" elseif p <= 3 then "SUR LE PODIUM" else "PARTIE TERMINÉE"
	titre.TextColor3 = MEDAILLES[p] or UI.BLANC
	local surtension = b.mode == "Surtension"
	sousTitre.Text = `{(Modes.liste[tostring(b.mode)] or Modes.liste.Melee).nom}, {CartesUI.nom(tostring(b.carte))}`
	uniteScore.Text = if surtension then "Points (élim. / morts)" else "Éliminations / morts"
	noms[4].Text = if surtension then "Points" else "Meilleure série"
	place.Text = if p == 1 then "1re place" else `{p}e place`
	place.TextColor3 = MEDAILLES[p] or UI.BLANC
	for i, cle in { "elims", "morts", "tetes", "serie" } do
		valeurs[i].Text = tostring(b[if i == 4 and surtension then "points" else cle] or 0)
	end
	compter(gagnes, tonumber(b.eclats) or 0, 1.4, function(n: number)
		return `+{UI.nombre(n)} {Economie.SYMBOLE}`
	end)
	UI.vider(lignes)
	for i, l in b.lignes or {} do
		if i <= 10 then
			local moiMeme = l.ref == joueur
			local ligne = UI.cadre({ Size = UDim2.new(1, 0, 0, 40), LayoutOrder = i, BackgroundColor3 = if moiMeme then UI.ACCENT else UI.PANNEAU }, lignes)
			UI.texte({ Size = UDim2.new(0, 30, 1, 0), Position = UDim2.fromOffset(14, 0), Text = tostring(i), TextSize = 20, TextColor3 = if moiMeme then UI.BLANC else MEDAILLES[i] or UI.GRIS }, ligne)
			UI.texte({ Size = UDim2.new(1, -160, 1, 0), Position = UDim2.fromOffset(50, 0), Text = tostring(l.nom), TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd }, ligne)
			UI.texte({ Size = UDim2.new(1, -14, 1, 0), Text = if surtension then `{l.points}   ({l.elims} / {l.morts})` else `{l.elims} / {l.morts}`, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right }, ligne)
		end
	end
	local n, dans, pour = ProfilLocal.niveau()
	niveau.Text = `Niveau {n} : {UI.nombre(dans)} / {UI.nombre(pour)} XP`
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
	local suivant = Modes.liste[tostring(ReplicatedStorage:GetAttribute("ModeSuivant"))] or Modes.liste.Melee
	voteTitre.Text = if etat == "Fin" then `PROCHAINE PARTIE EN {suivant.nom} : vote pour l'arène, {reste} s` else "FIN DE LA PARTIE"
end)
