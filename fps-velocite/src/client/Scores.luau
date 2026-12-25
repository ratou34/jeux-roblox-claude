--!strict
-- 🏆 LES SCORES : la barre de portraits en haut de l'écran (qui est en vie, qui mène)
-- et le grand tableau (Tab) avec le détail de chaque combattant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local Scores = {}

local joueur: Instance = Players.LocalPlayer
local MILIEU = Vector2.new(0.5, 0.5)
local GAUCHE, CENTRE, DROITE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local ARGENT, BRONZE = Color3.fromRGB(196, 204, 214), Color3.fromRGB(205, 138, 84)

local function enVie(c: Instance): boolean
	local perso = Combattants.personnage(c)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function stat(c: Instance, nom: string): number
	local v = c:GetAttribute(nom)
	return if typeof(v) == "number" then v else 0
end

local function but(): number
	return Modes.actuel().but
end

--------------------------------------------------------------------------------
-- Le portrait : la photo Roblox du joueur, ou une tête de robot sur la couleur du bot
--------------------------------------------------------------------------------

export type Portrait = { cadre: Frame, icone: Icones.Icone, montrer: (c: Instance?, vivant: boolean) -> () }

function Scores.portrait(taille: number, position: UDim2, parent: Instance): Portrait
	local cadre = UI.cadre({ Size = UDim2.fromOffset(taille, taille), Position = position, BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, parent)
	local lettre = UI.texte({ Size = UDim2.fromScale(1, 1), Font = UI.TITRE, TextSize = math.floor(taille * 0.56), TextXAlignment = CENTRE }, cadre)
	local robot = Icones.creer(cadre, "robot", math.floor(taille * 0.74), UI.BLANC, { Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = MILIEU, Visible = false })
	local image = UI.creer("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2 }, cadre) :: ImageLabel
	-- la croix des morts
	local croix: { Frame } = {}
	for i, angle in { 45, -45 } do
		croix[i] = UI.cadre({ Size = UDim2.fromOffset(taille * 0.7, math.max(3, taille * 0.07)), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = MILIEU, Rotation = angle, BackgroundColor3 = UI.ROUGE, ZIndex = 3, Visible = false }, cadre)
	end
	local montre: Instance? = nil
	local etaitVivant: boolean? = nil
	return {
		cadre = cadre,
		icone = robot,
		montrer = function(c: Instance?, vivant: boolean)
			if c ~= montre then
				montre = c
				etaitVivant = nil
				if c then
					robot.cadre.Visible = Combattants.estBot(c)
					lettre.Text = if robot.cadre.Visible then "" else string.upper(string.sub(Combattants.nom(c), 1, 1))
					image.Image = if c:IsA("Player") and c.UserId > 0 then `rbxthumb://type=AvatarHeadShot&id={c.UserId}&w=100&h=100` else ""
				end
			end
			if not c or vivant == etaitVivant then
				return
			end
			etaitVivant = vivant
			local couleur = c:GetAttribute("Couleur")
			local vive = if typeof(couleur) == "Color3" then couleur else UI.ACCENT
			cadre.BackgroundColor3 = vive:Lerp(UI.FOND, if vivant then 0.35 else 0.85)
			lettre.TextTransparency = if vivant then 0 else 0.6
			robot:transparence(if vivant then 0 else 0.65)
			image.ImageTransparency = if vivant then 0 else 0.65
			for _, b in croix do
				b.Visible = not vivant
			end
		end,
	}
end

--------------------------------------------------------------------------------
-- La barre du haut : cinq portraits de chaque côté du chrono, du premier au dixième
--------------------------------------------------------------------------------

export type Barre = { maj: (self: Barre, classement: { Instance }) -> (), montrer: (self: Barre, oui: boolean) -> () }

function Scores.barre(parent: Instance): Barre
	local TAILLE, PAS, ECART = 46, 51, 150 -- ECART : place laissée au chrono et aux deux scores
	type Case = { boite: Frame, portrait: Portrait, score: TextLabel, trait: Frame }
	local cases: { Case } = {}
	local zone = UI.boite({ Name = "Barre", Size = UDim2.fromScale(1, 1) }, parent)
	for i = 1, 10 do
		local x = if i <= 5 then -ECART - (6 - i) * PAS + (PAS - TAILLE) else ECART + (i - 6) * PAS
		local boite = UI.boite({ Name = "Portrait", Size = UDim2.fromOffset(TAILLE, 74), Position = UDim2.new(0.5, x, 0, 20), Visible = false }, zone)
		cases[i] = {
			boite = boite,
			portrait = Scores.portrait(TAILLE, UDim2.new(), boite),
			trait = UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.fromOffset(0, TAILLE), BackgroundColor3 = UI.ACCENT }, boite),
			score = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, TAILLE + 5), TextSize = 18, TextXAlignment = CENTRE }, boite)),
		}
	end
	return {
		maj = function(_: Barre, classement: { Instance })
			for i, case in cases do
				local c: Instance? = classement[i]
				case.boite.Visible = c ~= nil
				if c then
					local vivant = enVie(c)
					case.portrait.montrer(c, vivant)
					case.score.Text = tostring(Combattants.points(c))
					case.score.TextColor3 = if vivant then UI.BLANC else UI.GRIS
					case.trait.BackgroundColor3 = if c == joueur then UI.BLEU elseif i == 1 then UI.JAUNE else UI.LIGNE
				end
			end
		end,
		montrer = function(_: Barre, oui: boolean)
			zone.Visible = oui
		end,
	}
end

--------------------------------------------------------------------------------
-- Le grand tableau (Tab)
--------------------------------------------------------------------------------

export type Tableau = { cadre: Frame, maj: (self: Tableau, classement: { Instance }, chrono: string, duel: Instance?) -> () }

local LIGNES, HAUT = 12, 43
-- { titre, position, largeur, alignement }
local COLONNES: { { any } } = {
	{ "Ping", 14, 56, CENTRE },
	{ "Joueur", 158, 250, GAUCHE },
	{ "Arme", 424, 130, GAUCHE },
	{ "Élims", 560, 74, CENTRE },
	{ "Assists", 640, 82, CENTRE },
	{ "Morts", 728, 74, CENTRE },
	{ "Ratio", 808, 74, CENTRE },
	{ "% tête", 888, 80, CENTRE },
	{ "Dégâts", 974, 90, CENTRE },
	{ "Niveau", 1070, 82, CENTRE },
}

function Scores.tableau(parent: Instance): Tableau
	local cadre = UI.panneau({ Name = "Scores", Size = UDim2.fromOffset(1166, 134 + LIGNES * HAUT), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = MILIEU, BackgroundTransparency = 0.08, Visible = false, ZIndex = 8 }, parent)
	UI.cadre({ Size = UDim2.fromOffset(6, 82), BackgroundColor3 = UI.ACCENT }, cadre)
	local titre = UI.texte({ Size = UDim2.fromOffset(700, 40), Position = UDim2.fromOffset(28, 12), Font = UI.TITRE, TextSize = 38 }, cadre)
	local sousTitre = UI.texte({ Size = UDim2.fromOffset(700, 24), Position = UDim2.fromOffset(28, 50), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS }, cadre)
	local temps = UI.texte({ Size = UDim2.fromOffset(200, 48), Position = UDim2.new(1, -224, 0, 16), Font = UI.TITRE, TextSize = 46, TextXAlignment = DROITE }, cadre)
	local entete = UI.cadre({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 88), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.2 }, cadre)
	local titreScore: TextLabel
	for _, c in COLONNES do
		local titreColonne = UI.texte({ Size = UDim2.new(0, c[3], 1, 0), Position = UDim2.fromOffset(c[2], 0), Text = UI.majuscules(c[1]), TextSize = 15, TextColor3 = if c[1] == "Élims" then UI.BLANC else UI.GRIS, TextXAlignment = c[4] }, entete)
		if c[1] == "Élims" then
			titreScore = titreColonne
		end
	end

	type Ligne = { fond: Frame, trait: Frame, rang: TextLabel, portrait: Portrait, cellules: { TextLabel } }
	local lignes: { Ligne } = {}
	for i = 1, LIGNES do
		local fond = UI.cadre({ Size = UDim2.new(1, -16, 0, HAUT - 3), Position = UDim2.fromOffset(8, 126 + (i - 1) * HAUT), Visible = false }, cadre)
		-- la colonne des éliminations est un peu plus claire : c'est elle qui fait gagner
		UI.cadre({ Size = UDim2.new(0, 74, 1, 0), Position = UDim2.fromOffset(552, 0), BackgroundColor3 = UI.BLANC, BackgroundTransparency = 0.93 }, fond)
		local cellules: { TextLabel } = {}
		for k, c in COLONNES do
			cellules[k] = UI.texte({ Size = UDim2.new(0, c[3], 1, 0), Position = UDim2.fromOffset(c[2] - 8, 0), TextSize = if k == 2 or k == 4 then 22 else 19, Font = if k == 2 or k == 4 then UI.GRAS else UI.TEXTE, TextXAlignment = c[4], TextTruncate = Enum.TextTruncate.AtEnd }, fond)
		end
		lignes[i] = {
			fond = fond,
			trait = UI.cadre({ Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = UI.BLANC, Visible = false }, fond),
			rang = UI.texte({ Size = UDim2.new(0, 30, 1, 0), Position = UDim2.fromOffset(64, 0), Font = UI.TITRE, TextSize = 22, TextXAlignment = CENTRE }, fond),
			portrait = Scores.portrait(HAUT - 7, UDim2.fromOffset(102, 2), fond),
			cellules = cellules,
		}
	end

	return {
		cadre = cadre,
		maj = function(_: Tableau, classement: { Instance }, chrono: string, duel: Instance?)
			titre.Text = UI.majuscules(tostring((duel or ReplicatedStorage):GetAttribute("NomCarte") or "SCORES"))
			local vivants = 0
			for _, c in classement do
				vivants += if enVie(c) then 1 else 0
			end
			sousTitre.Text = `{Modes.actuel().nom}, premier à {but()} {Modes.actuel().unite}.  {vivants} en vie sur {#classement}`
			if duel then
				local e = if joueur:GetAttribute("Equipe") == 2 then 2 else 1
				sousTitre.Text = `{duel:GetAttribute("Mode")}, manche {duel:GetAttribute("Manche")}, premier à {duel:GetAttribute("Manches")}.  Score : {duel:GetAttribute("Score" .. e)} – {duel:GetAttribute("Score" .. (3 - e))}`
			end
			temps.Text = chrono
			local surtension = duel == nil and Modes.actuel().id == "Surtension"
			titreScore.Text = if surtension then "POINTS" else "ÉLIMS"
			local monRang = table.find(classement, joueur) or 1
			for i, l in lignes do
				-- si je suis trop loin dans le classement, la dernière ligne est pour moi
				local rang = if i == LIGNES and monRang > LIGNES then monRang else i
				local c: Instance? = classement[rang]
				l.fond.Visible = c ~= nil
				if not c then
					continue
				end
				local moi, vivant, bot = c == joueur, enVie(c), Combattants.estBot(c)
				local elims, morts = Combattants.score(c, "Élims"), Combattants.score(c, "Morts")
				l.fond.BackgroundColor3 = if moi then UI.ACCENT else UI.CLAIR
				l.fond.BackgroundTransparency = if moi then 0.25 elseif i % 2 == 0 then 0.72 else 0.5
				l.trait.Visible = moi or duel ~= nil
				l.trait.BackgroundColor3 = if moi then UI.BLANC elseif Combattants.allies(joueur, c) then UI.BLEU else UI.ROUGE
				l.rang.Text = tostring(rang)
				l.rang.TextColor3 = if rang == 1 then UI.JAUNE elseif rang == 2 then ARGENT elseif rang == 3 then BRONZE else UI.GRIS
				l.portrait.montrer(c, vivant)
				local perso = Combattants.personnage(c)
				local arme = Armes.liste[tostring(perso and perso:GetAttribute("Arme") or "")]
				local ping = stat(c, "Ping")
				local textes = {
					if bot then "BOT" else tostring(ping),
					Combattants.nom(c),
					if vivant and arme then arme.affichage else "",
					tostring(Combattants.points(c)),
					tostring(stat(c, "Assists")),
					tostring(morts),
					(string.gsub(string.format("%.1f", elims / math.max(1, morts)), "%.", ",")),
					if elims > 0 then `{math.floor(math.min(1, stat(c, "Tetes") / elims) * 100 + 0.5)} %` else "0 %",
					tostring(math.floor(stat(c, "Degats") + 0.5)),
					tostring(c:GetAttribute("Niveau") or 1),
				}
				for k, t in textes do
					local cellule = l.cellules[k]
					cellule.Text = t
					cellule.TextTransparency = if vivant then 0 else 0.5
					cellule.TextColor3 = if k == 2 and c:GetAttribute("VIP") then UI.JAUNE elseif moi or k == 2 or k == 4 then UI.BLANC elseif k == 1 and not bot and ping > 150 then UI.ROUGE else Color3.fromRGB(206, 209, 214)
				end
			end
		end,
	}
end

return Scores
