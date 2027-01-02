--!strict
-- 🏠 ACCUEIL : une seule chose en grand, JOUER. Le reste est rangé dans des pages : « Autres modes », « Arènes »,
-- « Joueurs et classement », « Défis et pass ». À droite, de quoi revenir demain : les sept cadeaux, la forge, les défis.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Modes = require(ReplicatedStorage.Shared.Modes)
local PassSaison = require(ReplicatedStorage.Shared.PassSaison)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Saisons = require(ReplicatedStorage.Shared.Saisons)
local Sons = require(ReplicatedStorage.Shared.Sons)
local CartesUI = require(script.Parent.Parent.CartesUI)
local DuelLocal = require(script.Parent.Parent.DuelLocal)
local Etat = require(script.Parent.Parent.Etat)
local ForgeLocal = require(script.Parent.Parent.ForgeLocal)
local HeureDoree = require(script.Parent.Parent.HeureDoree)
local Nouveautes = require(script.Parent.Parent.Nouveautes)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local Icones = require(script.Parent.Parent.Icones)
local Invitation = require(script.Parent.Parent.Invitation)
local RangUI = require(script.Parent.Parent.RangUI)
local Scores = require(script.Parent.Parent.Scores)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local joueur = Players.LocalPlayer
local Accueil = {}

local BONUS = math.floor(Economie.BONUS_AMIS * 100 + 0.5) -- en pourcent

local ASTUCES = {
	"La Folie du jour change de règle chaque jour, et tu n'y perds jamais de trophées.",
	"En 2V2, montre un ennemi à ton coéquipier avec F : même un bot t'écoute.",
	"La Coupe : trois duels de plus en plus durs. La première gagnée chaque jour offre un coffre.",
	"Un duel tout le monde au sniper ? Choisis l'arme imposée au-dessus des arènes.",
	"Le « ? » à côté des armes : une arme surprise à chaque manche, la même pour tout le monde.",
	"En duel, le soin est au centre : le prendre au bon moment fait gagner la manche.",
	"En duel, on change de côté à chaque manche.",
	"Un trampoline ou un mur te fait arriver par le haut : l'adversaire regarde rarement en l'air.",
	"Vise pendant un saut : tu planes un instant, le temps d'ajuster ton tir.",
	"Glisse dans les descentes : tu accélères au lieu de ralentir.",
	"Garde Espace enfoncé pour enchaîner les sauts sans perdre ta vitesse.",
	"En l'air, appuie sur glisser pour plonger, puis glisse avec toute la vitesse de la chute.",
	"Le double saut réoriente tout ton élan vers la direction que tu tiens.",
	"Tant que tu ne touches pas le sol, ton grappin est illimité : enchaîne les accroches !",
	"Chaque saut mural ajoute un peu de vitesse ; regarde où tu veux rebondir.",
	"Saute vers un rebord, tu l'escalades automatiquement.",
	"La Comète te propulse aussi : tire à tes pieds pour un saut-roquette.",
	"Les éliminations sans toucher le sol comptent pour un défi du jour.",
	"Les auras s'effacent quand tu vises, pour ne jamais te gêner.",
	"Recharge avec un chargeur plein : tu admires ton arme sous tous les angles.",
}
if game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled then -- (téléphone, tablette : pas de touches)
	ASTUCES[2] = "En 2V2, montre un ennemi à ton coéquipier avec le bouton MONTRER : même un bot t'écoute."
	ASTUCES[11] = "Garde le bouton de saut enfoncé pour enchaîner les sauts sans perdre ta vitesse."
	table.insert(ASTUCES, 1, "Garde le doigt posé après avoir sauté ou dashé : il tourne aussi la vue.")
	table.insert(ASTUCES, 2, "Un petit appui sur le bouton de glissade suffit : tu glisses jusqu'au bout.")
	table.insert(ASTUCES, 3, "Regarde un mur devant toi et lance ton grappin : il l'accroche en hauteur pour t'envoler.")
end

-- L'icône d'un défi, selon ce qu'il compte
local ICONES: { [string]: string } = {
	elims = "tir", tetes = "tete", parties = "parties", podiums = "victoire", series = "serie", elims_air = "air", elims_style = "enchainement",
	saut_mural = "mur", grappin = "grappin", glisse = "glisse", trampoline = "trampoline", parcours = "parcours", duels = "parties", duels_gagnes = "victoire", manches = "medaille", manches_parfaites = "vie", tours_coupe = "victoire", gagnes_2V2 = "victoire", gagnes_Folie = "eclair", enchainements = "enchainement",
}
local function iconeDefi(mesure: string): string
	local arme = string.match(mesure, "^elims_(.+)$")
	return if arme and Armes.liste[arme] then arme else ICONES[mesure] or "record"
end

function Accueil.creer(parent: Frame, message: (string, Color3?) -> (), jouer: () -> (), enPartie: () -> boolean, aller: (string) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local maison = UI.boite({ Name = "Maison", Size = UDim2.fromScale(1, 1) }, cadre) -- l'accueil lui-même ; les autres pages le remplacent

	local voile = UI.cadre({ Size = UDim2.fromScale(0.45, 1), BackgroundColor3 = UI.FOND, ZIndex = 0 }, maison)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.66, 0.3), NumberSequenceKeypoint.new(1, 1) }) }, voile) -- (les textes de gauche restent lisibles devant la ville)

	--------------------------------------------------------------------------------
	-- Les pages rangées derrière l'accueil : un fond sombre, RETOUR, un titre, et une toile à la taille de l'écran
	--------------------------------------------------------------------------------

	local LARGE = 1472 -- la largeur d'une toile, avant d'être mise à l'échelle
	local CARTE = UI.PANNEAU:Lerp(UI.CLAIR, 0.55) -- les panneaux de ces pages, assez clairs pour se détacher du fond
	type SousPage = { fond: Frame, toile: Frame, echelle: UIScale, hauteur: number, ouvrir: (() -> ())? }
	local sousPages: { [string]: SousPage } = {}
	local ouverte = "" -- la page montrée ("" : l'accueil)
	local function montrer(id: string)
		ouverte = id
		maison.Visible = id == ""
		for nom, p in sousPages do
			p.fond.Visible = nom == id
			if nom == id and p.ouvrir then
				p.ouvrir()
			end
		end
	end
	local function sousPage(id: string, titre: string, hauteur: number): SousPage
		local fond = UI.cadre({ Name = "Page" .. id, Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1, Visible = false }, cadre)
		UI.bouton("RETOUR", UDim2.fromOffset(140, 50), UDim2.fromOffset(64, 84), fond, { taille = 19, clic = function()
			montrer("")
		end })
		UI.texte({ Size = UDim2.fromOffset(900, 50), Position = UDim2.fromOffset(228, 84), Text = titre, Font = UI.TITRE, TextSize = 44 }, fond)
		local toile = UI.boite({ Size = UDim2.fromOffset(LARGE, hauteur), Position = UDim2.fromOffset(64, 156) }, fond)
		local p: SousPage = { fond = fond, toile = toile, echelle = UI.creer("UIScale", {}, toile) :: UIScale, hauteur = hauteur }
		sousPages[id] = p
		return p
	end

	--------------------------------------------------------------------------------
	-- L'accueil : à gauche, jouer
	--------------------------------------------------------------------------------

	UI.texte({ Size = UDim2.fromOffset(600, 104), Position = UDim2.fromOffset(60, 84), Text = "HOOKSHOT", Font = UI.TITRE, TextSize = 110 }, maison)

	-- mon rang en duel
	local monRang = UI.boite({ Size = UDim2.fromOffset(430, 56), Position = UDim2.fromOffset(64, 200), Visible = false }, maison)
	local blason = RangUI.blason(monRang, 56)
	local rangNom = UI.texte({ Size = UDim2.fromOffset(200, 28), Position = UDim2.fromOffset(70, 6), TextSize = 26 }, monRang)
	local rangTrophees = UI.texte({ Size = UDim2.fromOffset(360, 28), Position = UDim2.fromOffset(70, 6), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, monRang)
	local rangJauge = UI.jauge(UDim2.fromOffset(360, 6), UDim2.fromOffset(70, 42), monRang, UI.BLANC)

	-- il n'a encore jamais joué : rien d'autre à l'écran que de quoi jouer
	local function nouveau(): boolean
		return ProfilLocal.recu and (ProfilLocal.donnees.stats.duels or 0) == 0 and not DuelLocal.enDuel()
	end

	-- JOUER (un 1V1) en très grand, le 2V2 et le reste en dessous. Pendant un duel : y retourner, ou l'abandonner.
	local ABANDON = Color3.fromRGB(176, 44, 36)
	local boutonDuel = UI.cadre({ Name = "Jouer", Size = UDim2.fromOffset(430, 152), BackgroundColor3 = UI.ACCENT }, maison)
	UI.arrondi(boutonDuel)
	local duelTitre = UI.texte({ Size = UDim2.new(1, -44, 0, 92), Position = UDim2.fromOffset(22, 10), Text = "JOUER", Font = UI.TITRE, TextSize = 100 }, boutonDuel)
	local duelMode = UI.texte({ Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -22, 0, 18), AnchorPoint = Vector2.new(1, 0), Text = "1V1", Font = UI.TITRE, TextSize = 38, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Right }, boutonDuel)
	local duelSous = UI.texte({ Size = UDim2.new(1, -44, 0, 28), Position = UDim2.fromOffset(22, 108), TextSize = 22 }, boutonDuel)
	UI.zone(boutonDuel, function()
		if DuelLocal.enDuel() then
			jouer()
		elseif DuelLocal.recherche == "1V1" then
			DuelLocal.annuler()
		elseif nouveau() and not DuelLocal.arene and not DuelLocal.arme then
			DuelLocal.premier() -- (jamais joué : pas d'attente, un bot facile)
		else
			DuelLocal.chercher("1V1")
		end
	end, function(oui: boolean)
		UI.anim(boutonDuel, 0.12, { BackgroundColor3 = if oui then UI.ACCENT:Lerp(UI.BLANC, 0.18) else UI.ACCENT })
	end)
	local function petitBouton(nom: string, x: number, titre: string, clic: () -> ()): (Frame, TextLabel, TextLabel)
		local b = UI.cadre({ Name = nom, Size = UDim2.fromOffset(209, 78), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = UI.CLAIR }, maison)
		UI.arrondi(b)
		local t = UI.texte({ Size = UDim2.new(1, -32, 0, 34), Position = UDim2.fromOffset(16, 9), Text = titre, TextSize = 24 }, b)
		local s = UI.texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(16, 44), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		UI.zone(b, clic, function(oui: boolean)
			UI.anim(b, 0.12, { BackgroundColor3 = if oui then UI.LIGNE elseif nom == "Deux" and DuelLocal.enDuel() then ABANDON else UI.CLAIR })
		end)
		return b, t, s
	end
	local boutonDeux, deuxTitre, deuxSous = petitBouton("Deux", 64, "2V2", function()
		if DuelLocal.enDuel() then
			DuelLocal.abandonner()
		elseif DuelLocal.recherche == "2V2" then
			DuelLocal.annuler()
		else
			DuelLocal.chercher("2V2")
		end
	end)
	local function quitterEntrainement()
		Remotes.Entrainement:FireServer("quitter")
		aller("")
	end
	local function coupeEnCours(): (string?, number?) -- le mode et le tour
		for _, id in Modes.DUELS do
			local tour = DuelLocal.tourCoupe(id)
			if tour and not DuelLocal.enDuel() then
				return id, tour
			end
		end
		return nil, nil
	end
	-- (pendant l'entraînement : en sortir ; une Coupe commencée : la continuer)
	local boutonModes, modesTitre, modesSous = petitBouton("Modes", 285, "AUTRES MODES", function()
		local coupe = coupeEnCours()
		if Etat.entrainement then
			quitterEntrainement()
		elseif coupe then
			DuelLocal.coupe(coupe)
		else
			montrer("Modes")
		end
	end)

	-- l'arène du prochain duel
	local puce = UI.panneau({ Name = "Arene", Size = UDim2.fromOffset(430, 76) }, maison)
	local puceImage = UI.cadre({ Size = UDim2.fromOffset(118, 76), BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, puce)
	UI.arrondi(puceImage)
	local puceNom = UI.texte({ Size = UDim2.new(1, -250, 0, 26), Position = UDim2.fromOffset(134, 14), TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd }, puce)
	local puceSous = UI.texte({ Size = UDim2.new(1, -250, 0, 22), Position = UDim2.fromOffset(134, 40), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, puce)
	UI.texte({ Size = UDim2.new(0, 110, 1, 0), Position = UDim2.new(1, -16, 0, 0), AnchorPoint = Vector2.new(1, 0), Text = "CHANGER", TextSize = 17, TextColor3 = UI.BLEU, TextXAlignment = Enum.TextXAlignment.Right }, puce)
	UI.zone(puce, function()
		montrer("Arenes")
	end, function(oui: boolean)
		UI.anim(puce, 0.12, { BackgroundColor3 = if oui then UI.LIGNE else UI.PANNEAU })
	end)
	local puceMontree = "-"
	local function majPuce()
		local id = DuelLocal.arene
		if (id or "") ~= puceMontree then
			puceMontree = id or ""
			UI.vider(puceImage)
			UI.arrondi(puceImage)
			if id then
				CartesUI.vue(puceImage, id, 118, 76, {})()
			else
				UI.texte({ Size = UDim2.fromScale(1, 1), Text = "?", Font = UI.TITRE, TextSize = 56, TextColor3 = UI.BLEU, TextXAlignment = Enum.TextXAlignment.Center }, puceImage)
			end
		end
		local arme = DuelLocal.arme
		puceNom.Text = if id then CartesUI.nom(id) else "Arène au hasard"
		puceSous.Text = if arme == "Surprise" then "Arme surprise" elseif arme then `{Armes.liste[arme].affichage} seulement` else "Toutes les armes"
	end

	-- en bas : les autres joueurs, et le classement
	local montrerVue: (string) -> ()
	local boutonAmis = UI.bouton("JOUER ENTRE AMIS", UDim2.fromOffset(209, 46), UDim2.fromOffset(64, 0), maison, { taille = 17, plein = true, couleur = UI.CLAIR, clic = function()
		montrerVue("Joueurs")
	end })
	local boutonClassement = UI.bouton("CLASSEMENT", UDim2.fromOffset(209, 46), UDim2.fromOffset(285, 0), maison, { taille = 17, plein = true, couleur = UI.CLAIR, clic = function()
		montrerVue("Classement")
	end })

	--------------------------------------------------------------------------------
	-- « Autres modes » : la Coupe, la Folie du jour, la grande arène, l'entraînement
	--------------------------------------------------------------------------------

	local pageModes = sousPage("Modes", "AUTRES MODES", 540)
	type Mode = { fond: Frame, titre: TextLabel, sous: UI.Riche, gain: UI.Riche, icone: Frame, actif: (oui: boolean) -> () }
	local function carteMode(nom: string, icone: string, couleur: Color3, x: number, y: number, l: number, h: number, clic: () -> ()): Mode
		local c = UI.panneau({ Name = nom, Size = UDim2.fromOffset(l, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = CARTE, ClipsDescendants = true }, pageModes.toile)
		local carre = UI.cadre({ Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(24, 24), BackgroundColor3 = couleur, ZIndex = 3 }, c)
		UI.arrondi(carre)
		Icones.carre(carre, icone, 34, UI.BLANC, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local permis = true
		UI.zone(c, function()
			if permis then
				clic()
			end
		end, function(oui: boolean)
			UI.anim(c, 0.12, { BackgroundColor3 = if oui and permis then UI.LIGNE else CARTE })
		end)
		return {
			fond = c, icone = carre,
			titre = UI.texte({ Size = UDim2.new(1, -124, 0, 40), Position = UDim2.fromOffset(98, 32), TextSize = 30, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, c),
			sous = UI.riche({ Size = UDim2.new(1, -48, 0, 26), Position = UDim2.new(0, 24, 1, -76), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.BLANC, ZIndex = 3 }, c),
			gain = UI.riche({ Size = UDim2.new(1, -48, 0, 26), Position = UDim2.new(0, 24, 1, -46), TextSize = 20, TextColor3 = UI.JAUNE, ZIndex = 3 }, c),
			actif = function(oui: boolean)
				permis = oui
				carre.BackgroundTransparency = if oui then 0 else 0.6
			end,
		}
	end

	-- la Coupe, en 1V1 ou en 2V2 : trois duels à la suite contre des bots
	local coupes: { [string]: Mode } = {}
	for i, id in Modes.DUELS do
		coupes[id] = carteMode("Coupe" .. id, "victoire", Color3.fromRGB(150, 98, 20), (i - 1) * 496, 0, 480, 210, function()
			if not DuelLocal.enDuel() then
				DuelLocal.coupe(id)
			end
		end)
	end
	-- la Folie du jour : une règle différente chaque jour, sans trophées en jeu
	local folie = carteMode("Folie", "eclair", Color3.fromRGB(104, 58, 178), 992, 0, 480, 210, function()
		if DuelLocal.recherche == "Folie" then
			DuelLocal.annuler()
		elseif not DuelLocal.enDuel() then
			DuelLocal.chercher("Folie")
		end
	end)
	local folieMontree = ""
	-- la grande arène (avec sa vue en 3D) et l'entraînement
	local grande = carteMode("Grande", "jouer", UI.ACCENT, 0, 226, 976, 250, jouer)
	local entrainement = carteMode("Entrainement", "parcours", Color3.fromRGB(44, 128, 84), 992, 226, 480, 250, function()
		if Etat.entrainement then
			quitterEntrainement()
		else
			aller("Entrainement")
		end
	end)
	local VUE = 560 -- la vue est à droite de la carte, et se fond dans le panneau
	local grandeVue = UI.boite({ Size = UDim2.new(0, VUE, 1, 0), Position = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(1, 0), ClipsDescendants = true }, grande.fond)
	local grandeVoile = UI.cadre({ Size = UDim2.new(0, VUE * 0.5, 1, 0), Position = UDim2.new(1, -VUE, 0, 0), BackgroundColor3 = CARTE, ZIndex = 2 }, grande.fond)
	UI.fondu(grandeVoile, 0, 1)
	local grandeMontree = ""
	pageModes.ouvrir = function()
		local id = tostring(ReplicatedStorage:GetAttribute("Carte") or "")
		if id ~= grandeMontree or #grandeVue:GetChildren() == 0 then
			grandeMontree = id
			UI.vider(grandeVue)
			CartesUI.vue(grandeVue, id, VUE, 250, {})()
		end
	end
	UI.bouton("CHOISIR L'ARÈNE", UDim2.fromOffset(240, 50), UDim2.new(1, -64, 0, 84), pageModes.fond, { taille = 19, clic = function()
		montrer("Arenes")
	end }).objet.AnchorPoint = Vector2.new(1, 0)
	local astuce = UI.texte({ Size = UDim2.fromOffset(LARGE, 30), Position = UDim2.fromOffset(0, 498), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, pageModes.toile)

	--------------------------------------------------------------------------------
	-- L'accueil : au centre le personnage, à droite de quoi revenir demain (les cadeaux, la forge, les défis)
	--------------------------------------------------------------------------------

	-- son personnage, l'arme en main, dans le studio
	local armeMontree = ""
	local function montrerArme(force: boolean)
		if not cadre.Visible then
			return
		end
		local arme = if Armes.liste[Etat.arme] then Etat.arme else Armes.ORDRE[1]
		local skin = Assembleur.skin(ProfilLocal.equipe(arme))
		local cle = arme .. skin.id
		if cle ~= armeMontree or force then
			armeMontree = cle
			Vitrine.combattant(arme, skin.id, 0.6)
		end
	end

	type Rappel = { fond: Frame, trait: UIStroke, image: Frame, titre: TextLabel, sous: UI.Riche, action: TextLabel }
	local function rappel(nom: string, clic: () -> ()): Rappel
		local p = UI.panneau({ Name = nom, Size = UDim2.fromOffset(392, 76), AnchorPoint = Vector2.new(1, 0), Visible = false }, maison)
		UI.zone(p, clic, function(oui: boolean)
			UI.anim(p, 0.12, { BackgroundColor3 = if oui then UI.LIGNE else UI.PANNEAU })
		end)
		return {
			fond = p, trait = UI.contour(p, UI.JAUNE, 1, 2),
			image = UI.boite({ Size = UDim2.fromOffset(84, 64), Position = UDim2.fromOffset(6, 6) }, p),
			titre = UI.texte({ Size = UDim2.new(1, -220, 0, 26), Position = UDim2.fromOffset(100, 13), TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd }, p),
			sous = UI.riche({ Size = UDim2.new(1, -220, 0, 22), Position = UDim2.fromOffset(100, 40), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, p),
			action = UI.texte({ Size = UDim2.fromOffset(120, 76), Position = UDim2.new(1, -16, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right }, p),
		}
	end
	local function prendreCadeau()
		local r = ProfilLocal.demander("cadeau")
		if r.ok then
			Sons.jouer("serie", { groupe = "Interface" })
			ForgeLocal.semaine(true, r.objet)
		else
			message(r.message or "Pas de cadeau pour l'instant.", UI.ROUGE)
		end
	end
	-- les sept cadeaux du jour, et le bouton pour prendre celui d'aujourd'hui
	local panneauCadeau = UI.panneau({ Name = "CadeauDuJour", Size = UDim2.fromOffset(392, 330), AnchorPoint = Vector2.new(1, 0), Visible = false }, maison)
	UI.section("Cadeau du jour", UDim2.fromOffset(24, 18), panneauCadeau)
	local calendrier = UI.boite({ Size = UDim2.fromOffset(344, 184), Position = UDim2.fromOffset(24, 58) }, panneauCadeau)
	-- trois rangées : 1, 2 (coffre), 3 ; puis 4, 5, 6 ; puis le septième sur toute la largeur. Un clic les montre en grand.
	type CaseCadeau = { fond: Frame, jour: TextLabel, gain: UI.Riche, image: Frame?, nom: TextLabel?, coffre: string?, briller: ((oui: boolean) -> ())? }
	local cases: { CaseCadeau } = {}
	local PLACES = { { 0, 80, 1 }, { 88, 168, 1 }, { 264, 80, 1 }, { 0, 109, 2 }, { 117, 110, 2 }, { 235, 109, 2 }, { 0, 344, 3 } } -- x, largeur, rangée
	for i, place in PLACES do
		local def = Economie.coffre(Economie.CADEAUX[i].coffre)
		local grand = i == #PLACES
		local c = UI.cadre({ Name = "Cadeau" .. i, Size = UDim2.fromOffset(place[2], if grand then 64 else 52), Position = UDim2.fromOffset(place[1], (place[3] - 1) * 60), BackgroundColor3 = UI.CLAIR }, calendrier)
		UI.arrondi(c)
		if def then
			UI.fondu(UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = def.couleur }, c), 1, 0.65)
		end
		cases[i] = {
			fond = c,
			jour = UI.texte({ Size = UDim2.fromOffset(74, 18), Position = UDim2.fromOffset(9, 5), TextSize = 15, Font = UI.TEXTE, TextColor3 = UI.GRIS }, c),
			gain = UI.riche({ Size = UDim2.fromOffset(74, 24), Position = UDim2.new(0, 9, 1, -29), Text = `{Economie.CADEAUX[i].eclats} {Economie.SYMBOLE}`, TextSize = 20 }, c),
			image = if def then UI.boite({ Size = UDim2.new(0, if grand then 116 else 76, 1, -4), Position = UDim2.new(1, -4, 0, 2), AnchorPoint = Vector2.new(1, 0) }, c) else nil,
			nom = if grand then UI.texte({ Size = UDim2.new(1, -214, 1, 0), Position = UDim2.fromOffset(98, 0), TextSize = 22, TextColor3 = if def then def.couleur:Lerp(UI.BLANC, 0.45) else UI.BLANC }, c) else nil,
			briller = if def then UI.briller(c, def.couleur) else nil,
		}
		UI.zone(c, function()
			ForgeLocal.semaine()
		end)
	end
	local boutonCadeau: UI.Bouton
	boutonCadeau = UI.bouton("", UDim2.fromOffset(344, 54), UDim2.fromOffset(24, 256), panneauCadeau, { plein = true, couleur = UI.JAUNE, taille = 20, icone = "cadeau", clic = function()
		boutonCadeau:actif(false)
		prendreCadeau()
	end })
	local rappelDefis = rappel("RappelDefis", function()
		montrer("Defis")
	end)
	-- (les trois défis, écrits dessous quand l'écran est assez haut)
	local courts: { { bloc: Frame, texte: TextLabel, compte: TextLabel } } = {}
	for i = 1, 3 do
		local l = UI.boite({ Size = UDim2.new(1, -40, 0, 42), Position = UDim2.fromOffset(20, 76 + (i - 1) * 44) }, rappelDefis.fond)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), l)
		courts[i] = {
			bloc = l,
			texte = UI.texte({ Size = UDim2.new(1, -80, 1, 0), Font = UI.TEXTE, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd }, l),
			compte = UI.texte({ Size = UDim2.new(0, 76, 1, 0), Position = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, l),
		}
	end
	Icones.creer(rappelDefis.image, "coche", 34, UI.BLEU, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	-- la forge (choisir un skin, combien de temps encore, il est prêt)
	local forge = rappel("Forge", function()
		if not DuelLocal.enDuel() then
			ForgeLocal.ouvrir()
		end
	end)
	-- l'heure dorée, seulement pendant qu'elle dure
	local heure = UI.ombre(UI.texte({ Name = "Heure", Size = UDim2.fromOffset(392, 24), AnchorPoint = Vector2.new(1, 0), TextSize = 17, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Center }, maison))

	local forgeMontree = ""
	local function majForge()
		local etat, objet = ForgeLocal.etat()
		local visible = etat ~= "rien" and not DuelLocal.enDuel() and ProfilLocal.recu
		forge.fond.Visible = visible
		if not visible then
			return
		end
		local prevu = ForgeLocal.prevu() -- (commencé tout seul : il l'aura demain, sauf s'il en choisit un autre)
		local montre = objet or prevu
		local id = if montre then montre.id else ""
		if id ~= forgeMontree or #forge.image:GetChildren() == 0 then
			forgeMontree = id
			UI.vider(forge.image)
			if montre then
				Vignettes.image(forge.image, montre)
			else
				Icones.creer(forge.image, "arsenal", 38, UI.JAUNE, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
			end
		end
		forge.titre.Text = if montre then montre.nom else "LA FORGE"
		forge.sous:texte(if etat == "prete" then "Il est prêt !" elseif objet then "La forge travaille" elseif prevu then "À toi demain, gratuit" else "Un skin de ton choix")
		forge.action.Text = if etat == "prete" then "RÉCUPÉRER" elseif objet then ForgeLocal.attente() elseif prevu then "CHANGER" else "CHOISIR"
		forge.action.TextColor3 = if etat == "prete" then UI.JAUNE elseif etat == "travaille" then UI.GRIS else UI.BLEU
		forge.trait.Transparency = if etat == "prete" then 0.3 else 1
	end
	-- les blocs se suivent, sans trou
	local function rangerRappels()
		local haut = workspace.CurrentCamera.ViewportSize.Y / UI.facteur()
		local details = haut >= 800
		rappelDefis.fond.Size = UDim2.fromOffset(392, if details then 216 else 76)
		for _, l in courts do
			l.bloc.Visible = details
		end
		local y = if haut < 800 then 84 else 104
		for _, r in { panneauCadeau, forge.fond, rappelDefis.fond } do
			if r.Visible then
				r.Position = UDim2.new(1, -64, 0, y)
				y += r.Size.Y.Offset + 10
			end
		end
		local t, maintenant = HeureDoree.texte()
		heure.Text = if maintenant and ProfilLocal.recu then t else ""
		heure.Position = UDim2.new(1, -64, 0, y + 4)
	end
	task.spawn(function() -- (le temps passe, même si le serveur ne dit rien)
		while true do
			task.wait(10)
			if cadre.Visible then
				majForge()
				rangerRappels()
			end
		end
	end)

	-- on ne parle des fichiers importés que s'il y a un problème (le premier trouvé)
	local probleme = UI.texte({ Size = UDim2.new(1, -1060, 0, 46), Position = UDim2.new(0, 530, 1, -24), AnchorPoint = Vector2.new(0, 1), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.JAUNE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false }, maison)
	local function majEtats()
		local e = Sons.etat()
		local etat, texteArmes = ReplicatedStorage:GetAttribute("EtatArmes"), ReplicatedStorage:GetAttribute("MessageArmes")
		local forme = Assembleur.problemeForme()
		if forme then
			etat, texteArmes = "probleme", forme
		end
		local texteDecors = ReplicatedStorage:GetAttribute("MessageDecors")
		local texte = ""
		if etat ~= "ok" and etat ~= "chargement" and etat ~= nil and typeof(texteArmes) == "string" then
			texte = texteArmes
		elseif e ~= "ok" and e ~= "chargement" then
			texte = Sons.explication()
		elseif typeof(texteDecors) == "string" then
			texte = texteDecors
		end
		probleme.Text = texte
		probleme.Visible = texte ~= ""
		montrerArme(etat == "ok")
	end
	Sons.surEtat(majEtats)
	ReplicatedStorage:GetAttributeChangedSignal("EtatArmes"):Connect(majEtats)
	ReplicatedStorage:GetAttributeChangedSignal("MessageArmes"):Connect(majEtats)
	ReplicatedStorage:GetAttributeChangedSignal("MessageDecors"):Connect(majEtats)
	majEtats()

	local index = math.random(1, #ASTUCES)
	astuce.Text = ASTUCES[index]
	task.spawn(function()
		while true do
			task.wait(7)
			index = index % #ASTUCES + 1
			if cadre.Visible then
				UI.anim(astuce, 0.25, { TextTransparency = 1 })
				task.wait(0.3)
			end
			astuce.Text = ASTUCES[index]
			UI.anim(astuce, 0.25, { TextTransparency = 0 })
		end
	end)

	--------------------------------------------------------------------------------
	-- « Arènes » : celle du prochain duel, ou la grande arène ; et l'arme imposée
	--------------------------------------------------------------------------------

	local pageArenes = sousPage("Arenes", "CHOISIS TON ARÈNE", 632)
	sousPage("Joueurs", "JOUEURS ET CLASSEMENT", 360)
	local vues: { [string]: Frame } = {}
	local onglets: { [string]: UI.Bouton } = {}
	local DANS: { [string]: string } = { Duels = "Arenes", Grandes = "Arenes", Joueurs = "Joueurs", Classement = "Joueurs" }
	for i, v in { { "Duels", "ARÈNES DE DUEL" }, { "Grandes", "GRANDES ARÈNES" }, { "Joueurs", "JOUEURS" }, { "Classement", "CLASSEMENT" } } do
		local id = v[1]
		local toile = sousPages[DANS[id]].toile
		onglets[id] = UI.bouton(v[2], UDim2.fromOffset(200, 50), UDim2.fromOffset((i - 1) % 2 * 208, 0), toile, { taille = 18, plein = true, couleur = UI.CLAIR, clic = function()
			montrerVue(id)
		end })
		vues[id] = UI.boite({ Name = id, Size = UDim2.new(1, 0, 1, -62), Position = UDim2.fromOffset(0, 62), Visible = false }, toile)
	end
	local tuilesDuel: { [string]: CartesUI.Tuile } = {}
	local tuiles: { [string]: CartesUI.Tuile } = {}
	montrerVue = function(id: string)
		local page = DANS[id]
		for nom, v in vues do
			if DANS[nom] == page then
				v.Visible = nom == id
				onglets[nom]:couleur(if nom == id then UI.ACCENT else UI.CLAIR)
			end
		end
		if ouverte ~= page then
			montrer(page)
		end
		-- (les vues 3D ne sont fabriquées que la première fois qu'on les regarde)
		if page == "Arenes" then
			local l: { [string]: CartesUI.Tuile } = if id == "Duels" then tuilesDuel else tuiles
			for _, t in l do
				t.dessiner()
			end
		end
	end
	pageArenes.ouvrir = function()
		montrerVue(if vues.Grandes.Visible then "Grandes" else "Duels")
	end

	-- 1. les arènes de duel : au hasard (sur trois places), ou celle qu'on préfère ; cinq par rangée
	local TUILE, ECART = Vector2.new(284, 182), 13
	local hasard = UI.cadre({ Name = "Hasard", Size = UDim2.fromOffset(TUILE.X * 3 + ECART * 2, TUILE.Y), BackgroundColor3 = CARTE, ClipsDescendants = true }, vues.Duels)
	UI.arrondi(hasard)
	local hasardBord = UI.contour(hasard, UI.ACCENT, 0, 3)
	UI.texte({ Size = UDim2.fromOffset(180, TUILE.Y), Text = "?", Font = UI.TITRE, TextSize = 130, TextColor3 = UI.BLEU, TextXAlignment = Enum.TextXAlignment.Center }, hasard)
	UI.texte({ Size = UDim2.new(1, -200, 0, 44), Position = UDim2.fromOffset(184, 32), Text = "Au hasard", TextSize = 34 }, hasard)
	UI.texte({ Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(184, 78), Text = "Une arène différente à chaque duel", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS }, hasard)
	UI.zone(hasard, function()
		DuelLocal.choisirArene(nil)
		montrer("")
	end)
	-- le tour des arènes : combien on en a gagné
	local tourTexte = UI.riche({ Name = "Tour", Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(184, 120), TextSize = 19, TextColor3 = UI.VERT }, hasard)
	for i, id in ArenesDuel.ORDRE do
		local place = i + 2 -- (les trois premières places : « au hasard »)
		tuilesDuel[id] = CartesUI.tuileCouchee(vues.Duels, id, TUILE, UDim2.fromOffset(place % 5 * (TUILE.X + ECART), place // 5 * (TUILE.Y + ECART - 1)), function()
			DuelLocal.choisirArene(id)
			montrer("")
			local gagnee = (ProfilLocal.donnees.stats[ArenesDuel.stat(id)] or 0) > 0
			message(`{ArenesDuel.liste[id].nom} : {ArenesDuel.liste[id].description}` .. (if gagnee then "" else ` Première victoire ici : +{Economie.TOUR.ECLATS} {Economie.MONNAIE}.`))
		end)
	end
	-- au-dessus, à droite : une arme imposée à tout le monde, une surprise à chaque manche, ou toutes les armes
	UI.texte({ Size = UDim2.fromOffset(200, 50), Position = UDim2.fromOffset(LARGE - 106 - (#Armes.ORDRE + 1) * 68, -62), AnchorPoint = Vector2.new(1, 0), Text = "Arme du duel", Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, vues.Duels)
	local choixArmes: { { nom: string?, fond: Frame } } = {}
	for k = 1, #Armes.ORDRE + 2 do
		local i = k - 1 -- (la première case : toutes les armes ; la dernière : la surprise)
		local surprise = i > #Armes.ORDRE
		local nom: string? = if surprise then "Surprise" else Armes.ORDRE[i]
		local fond = UI.cadre({ Name = "Arme_" .. (nom or "Toutes"), Size = UDim2.fromOffset(if nom then 62 else 90, 50), Position = UDim2.fromOffset(if nom then LARGE - 62 - (#Armes.ORDRE + 1 - i) * 68 else LARGE - 90 - (#Armes.ORDRE + 1) * 68, -62), BackgroundColor3 = UI.CLAIR }, vues.Duels)
		UI.arrondi(fond)
		if surprise then
			UI.texte({ Size = UDim2.fromScale(1, 1), Text = "?", Font = UI.TITRE, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center }, fond)
		elseif nom then
			Icones.carre(fond, nom, 46, UI.BLANC, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		else
			UI.texte({ Size = UDim2.fromScale(1, 1), Text = "Toutes", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center }, fond)
		end
		UI.zone(fond, function()
			DuelLocal.choisirArme(nom)
			message(if surprise then "Arme surprise : à chaque manche, tout le monde reçoit la même arme, tirée au sort." elseif nom then `Duel {Armes.liste[nom].affichage} : tout le monde joue avec cette arme (contre un joueur, il faut qu'il ait choisi la même).` else "Duel avec toutes les armes.")
		end)
		table.insert(choixArmes, { nom = nom, fond = fond })
	end
	local function majArenesDuel()
		for _, c in choixArmes do
			c.fond.BackgroundColor3 = if c.nom == DuelLocal.arme then UI.ACCENT else UI.CLAIR
		end
		hasardBord.Enabled = DuelLocal.arene == nil
		majPuce()
		local stats = ProfilLocal.donnees.stats
		for id, t in tuilesDuel do
			t:marquer(id == DuelLocal.arene, "")
			if t.gagner then
				t.gagner((stats[ArenesDuel.stat(id)] or 0) > 0)
			end
		end
		tourTexte:texte(`{ArenesDuel.gagnees(stats)} / {#ArenesDuel.ORDRE} gagnées`)
	end

	-- 2. les grandes arènes, et leur mode (quand on est seul, on les choisit ; sinon, c'est au vote)
	local boutonsMode: { [string]: UI.Bouton } = {}
	for i, id in Modes.ORDRE do
		local mode = Modes.liste[id]
		boutonsMode[id] = UI.bouton(mode.nom, UDim2.fromOffset(180, 50), UDim2.fromOffset(LARGE - 180 - (#Modes.ORDRE - i) * 188, -62), vues.Grandes, { taille = 17, plein = true, icone = if id == "Surtension" then "eclair" else "tir", clic = function()
			if id == Modes.actuel().id then
				message(`{mode.nom} : {mode.regle}`)
			elseif #Players:GetPlayers() > 1 then
				message(`Il y a d'autres joueurs : les modes alternent. {mode.nom} : {mode.regle}`)
			elseif ReplicatedStorage:GetAttribute("EtatPartie") ~= "EnCours" then
				message("Attends que la partie commence pour changer de mode.")
			else
				Remotes.Vote:FireServer(id, true)
				message(`{mode.nom} : {mode.regle}`)
			end
		end })
	end
	UI.bouton("JOUER", UDim2.fromOffset(200, 50), UDim2.fromOffset(440, -62), vues.Grandes, { taille = 18, plein = true, icone = "jouer", clic = function()
		if not DuelLocal.enDuel() then
			jouer()
		end
	end })
	local rangee = UI.boite({ Size = UDim2.fromScale(1, 1) }, vues.Grandes)
	UI.creer("UIGridLayout", { CellSize = UDim2.fromOffset(482, 279), CellPadding = UDim2.fromOffset(13, 12), SortOrder = Enum.SortOrder.LayoutOrder }, rangee)
	local function majCartes()
		local actuelle = ReplicatedStorage:GetAttribute("Carte")
		for id, t in tuiles do
			t:marquer(id == actuelle, "")
		end
		for id, b in boutonsMode do
			b:couleur(if id == Modes.actuel().id then UI.ACCENT else UI.CLAIR)
		end
	end
	local function creerCartes()
		for _, t in tuiles do
			t.cadre:Destroy()
		end
		table.clear(tuiles)
		for i, id in CartesUI.liste() do
			tuiles[id] = CartesUI.tuile(rangee, id, UDim2.fromOffset(482, 279), i, function()
				if id == ReplicatedStorage:GetAttribute("Carte") then
					return
				elseif #Players:GetPlayers() > 1 then
					message("Il y a d'autres joueurs : la carte se choisit par vote à la fin de la partie.")
				elseif ReplicatedStorage:GetAttribute("EtatPartie") ~= "EnCours" then
					message("Attends que la partie commence pour changer de carte.")
				else
					Remotes.Vote:FireServer(id, true)
					message(`En route vers {CartesUI.nom(id)}…`)
				end
			end)
		end
		majCartes()
		if ouverte == "Arenes" and vues.Grandes.Visible then
			montrerVue("Grandes")
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Cartes"):Connect(creerCartes)
	ReplicatedStorage:GetAttributeChangedSignal("NomCarte"):Connect(majCartes)
	ReplicatedStorage:GetAttributeChangedSignal("Mode"):Connect(majCartes)

	--------------------------------------------------------------------------------
	-- « Joueurs et classement » (écrits un peu plus grand que dessinés)
	--------------------------------------------------------------------------------

	local function agrandie(vue: Frame): Frame
		local b = UI.boite({ Size = UDim2.fromOffset(1070, 214), Position = UDim2.fromOffset(0, 10) }, vue)
		UI.creer("UIScale", { Scale = LARGE / 1070 }, b)
		return b
	end
	local zoneJoueurs, zoneClassement = agrandie(vues.Joueurs), agrandie(vues.Classement)

	-- 3. les joueurs du serveur : les défier, ou faire équipe avec eux
	local listeJoueurs = UI.creer("ScrollingFrame", {
		Name = "Liste", Size = UDim2.new(1, 0, 1, 10), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 6, ScrollBarImageColor3 = UI.GRIS, ScrollBarImageTransparency = 0.3,
	}, zoneJoueurs) :: ScrollingFrame
	UI.liste(listeJoueurs, false, 12)
	local personne = UI.texte({ Size = UDim2.new(1, 0, 0, 60), Text = "Personne d'autre ici pour l'instant. Invite un ami dans le jeu, ou lance un duel contre un bot.", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, zoneJoueurs)
	local boutonInviter = UI.bouton("INVITER UN AMI", UDim2.fromOffset(260, 56), UDim2.fromOffset(0, 72), zoneJoueurs, { plein = true, couleur = UI.ACCENT, taille = 20, icone = "profil", clic = Invitation.ouvrir })
	local bonusAmis = UI.texte({ Size = UDim2.fromOffset(520, 26), Position = UDim2.fromOffset(280, 72), Text = `+{BONUS} % d'Éclats tant que vous jouez ensemble`, TextSize = 19, TextColor3 = UI.JAUNE }, zoneJoueurs)
	local bonusParrain = UI.texte({ Size = UDim2.fromOffset(520, 26), Position = UDim2.fromOffset(280, 102), Text = `+{Economie.PARRAIN.eclats} {Economie.MONNAIE} et un coffre quand il finit son premier duel`, TextSize = 19, TextColor3 = UI.JAUNE }, zoneJoueurs)
	local function majJoueurs()
		UI.vider(listeJoueurs)
		local n = 0
		for _, j in Players:GetPlayers() do
			if j == Players.LocalPlayer then
				continue
			end
			n += 1
			local id = j:GetAttribute("Duel")
			local duels = ReplicatedStorage:FindFirstChild("Duels")
			local config = if typeof(id) == "string" and duels then duels:FindFirstChild(id) else nil
			local trophees = tonumber(j:GetAttribute("Trophees")) or 0
			local rang = Rangs.de(trophees)
			-- le créateur du jeu : toujours en premier, en doré
			local createur = j:GetAttribute("Createur") == true
			local c = UI.panneau({ Size = UDim2.fromOffset(204, 204), LayoutOrder = if createur then -1000000 else -trophees }, listeJoueurs)
			if createur then
				UI.cadre({ Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = UI.JAUNE }, c)
			end
			local p = Scores.portrait(56, UDim2.fromOffset(12, 12), c)
			p.montrer(j, true)
			UI.texte({ Size = UDim2.new(1, -88, 0, 26), Position = UDim2.fromOffset(78, 14), Text = j.DisplayName, TextSize = 20, TextColor3 = if createur then UI.JAUNE else UI.BLANC, TextTruncate = Enum.TextTruncate.AtEnd }, c)
			UI.texte({ Size = UDim2.new(1, -88, 0, 22), Position = UDim2.fromOffset(78, 40), Text = if config then `En duel  {config:GetAttribute("Score1") or 0} – {config:GetAttribute("Score2") or 0}` elseif createur then "Créateur du jeu" else `{rang.nom}  {trophees}`, Font = UI.TEXTE, TextSize = 17, TextColor3 = if createur and not config then UI.JAUNE elseif config then UI.ROUGE:Lerp(UI.BLANC, 0.3) else rang.couleur }, c)
			if config then -- il joue : on peut le regarder, et prendre son tour
				UI.bouton("REGARDER", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 84), c, { plein = true, couleur = UI.JAUNE, taille = 18, icone = "oeil", clic = function()
					DuelLocal.regarder(j)
				end })
				UI.bouton("DÉFIER APRÈS", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 142), c, { taille = 18, clic = function()
					DuelLocal.defier(j, "1V1")
				end })
				continue
			end
			UI.bouton("DÉFIER EN 1V1", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 84), c, { plein = true, taille = 18, clic = function()
				DuelLocal.defier(j, "1V1")
			end })
			UI.bouton("2V2", UDim2.new(0.5, -16, 0, 50), UDim2.fromOffset(12, 142), c, { taille = 18, clic = function()
				DuelLocal.defier(j, "2V2")
			end })
			UI.bouton("FOLIE", UDim2.new(0.5, -16, 0, 50), UDim2.new(0.5, 4, 0, 142), c, { taille = 18, clic = function()
				DuelLocal.defier(j, "Folie")
			end })
		end
		-- le créateur allume son mode live ici ; les autres serveurs y voient le chemin vers le sien
		local monLive = joueur:GetAttribute("Createur") == true
		local nomLive = ReplicatedStorage:GetAttribute("LiveNom")
		local live = monLive or typeof(nomLive) == "string"
		local ami = n < 9 and (n > 0 or live) and Invitation.possible
		listeJoueurs.CanvasSize = UDim2.fromOffset((n + (if ami then 1 else 0) + (if live then 1 else 0)) * 216, 0)
		personne.Visible = n == 0 and not live
		boutonInviter.objet.Visible = personne.Visible and Invitation.possible
		bonusAmis.Visible = boutonInviter.objet.Visible
		bonusParrain.Visible = bonusAmis.Visible
		if ami then -- après les joueurs présents, la place d'un ami
			local c = UI.panneau({ Size = UDim2.fromOffset(204, 204), LayoutOrder = 1 }, listeJoueurs)
			UI.texte({ Size = UDim2.new(1, -24, 0, 70), Position = UDim2.fromOffset(12, 12), Text = if joueur:GetAttribute("Amis") then `Un ami est là : +{BONUS} % d'Éclats en jouant !` else `Invite un ami : +{BONUS} % d'Éclats tant que vous êtes ensemble.`, Font = UI.TEXTE, TextSize = 17, TextColor3 = if joueur:GetAttribute("Amis") then UI.JAUNE else UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, c)
			UI.bouton("INVITER UN AMI", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 142), c, { plein = true, couleur = UI.ACCENT, taille = 17, clic = Invitation.ouvrir })
		end
		if live then
			local c = UI.panneau({ Size = UDim2.fromOffset(204, 204), LayoutOrder = -2000000 }, listeJoueurs)
			UI.cadre({ Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = UI.JAUNE }, c)
			UI.texte({ Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 14), Text = if monLive then "MODE LIVE" else tostring(nomLive), TextSize = 20, TextColor3 = UI.JAUNE, TextTruncate = Enum.TextTruncate.AtEnd }, c)
			UI.texte({
				Size = UDim2.new(1, -24, 0, 88), Position = UDim2.fromOffset(12, 44), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
				Text = if not monLive then "Le créateur du jeu est en live. Va jouer sur son serveur !" elseif joueur:GetAttribute("Live") then "Allumé : les joueurs des autres serveurs peuvent venir ici." else "Allume-le pendant ton live : les joueurs des autres serveurs pourront te rejoindre.",
			}, c)
			if monLive then
				local allume = joueur:GetAttribute("Live") == true
				UI.bouton(if allume then "ÉTEINDRE" else "ALLUMER", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 142), c, { plein = true, couleur = if allume then UI.ROUGE else UI.ACCENT, taille = 18, clic = function()
					Remotes.Live:FireServer("mode", not allume)
				end })
			else
				local plein = (tonumber(ReplicatedStorage:GetAttribute("LivePlaces")) or 0) <= 0
				UI.bouton(if plein then "SERVEUR PLEIN" else "REJOINDRE", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 142), c, { plein = true, couleur = if plein then UI.CLAIR else UI.JAUNE, taille = 18, clic = function()
					Remotes.Live:FireServer("rejoindre")
				end })
			end
		end
		boutonAmis:texte(if n > 0 then `JOUEURS ({n})` elseif Invitation.possible then "JOUER ENTRE AMIS" else "JOUEURS")
		boutonAmis:couleur(if live or joueur:GetAttribute("Amis") then UI.ACCENT else UI.CLAIR)
	end
	Invitation.surChangement(majJoueurs)
	-- quelqu'un commence ou finit un duel : sa carte change (seulement si on la regarde)
	local prevuJoueurs = false
	local function bientotJoueurs()
		if prevuJoueurs or not cadre.Visible then
			return
		end
		prevuJoueurs = true
		task.delay(0.3, function()
			prevuJoueurs = false
			majJoueurs()
		end)
	end
	local function quandLibre(f: () -> ())
		task.spawn(function()
			while DuelLocal.enDuel() or not ProfilLocal.recu do -- jamais en plein combat
				task.wait(1)
			end
			f()
		end)
	end
	-- de nouvelles arènes sont arrivées : un joueur qui revient l'apprend une fois par visite, tant qu'il n'a gagné dans aucune
	task.spawn(function()
		while joueur:GetAttribute("Charge") ~= true or not ProfilLocal.recu or DuelLocal.enDuel() or not Etat.menuPrincipal do
			task.wait(1)
		end
		local stats = ProfilLocal.donnees.stats
		local noms: { string } = {}
		for _, id in ArenesDuel.ORDRE do
			if ArenesDuel.nouvelle(id) then
				if (stats[ArenesDuel.stat(id)] or 0) > 0 then
					return
				end
				table.insert(noms, ArenesDuel.liste[id].nom)
			end
		end
		if #noms == 2 and (stats.duels or 0) >= 3 then
			Nouveautes.dire("victoire", "2 NOUVELLES ARÈNES", `{noms[1]} et {noms[2]} : +{Economie.TOUR.ECLATS} {Economie.MONNAIE} à gagner`, UI.JAUNE)
		end
	end)
	local annonce = false
	local function annoncerCreateur(j: Player)
		if annonce or j:GetAttribute("Createur") ~= true then
			return
		end
		annonce = true -- (une seule fois par visite)
		quandLibre(function()
			if j.Parent then
				local deja = (ProfilLocal.donnees.stats.bat_createur or 0) > 0
				Nouveautes.dire("medaille", "LE CRÉATEUR EST LÀ", if deja then `{j.DisplayName} : défie-le, onglet JOUEURS` else "Onglet JOUEURS : bats-le pour gagner un titre", UI.JAUNE)
			end
		end)
	end
	local liveAnnonce = false
	local function majLive()
		bientotJoueurs()
		local nom = ReplicatedStorage:GetAttribute("LiveNom")
		if liveAnnonce or typeof(nom) ~= "string" then
			return
		end
		liveAnnonce = true
		quandLibre(function()
			if ReplicatedStorage:GetAttribute("LiveNom") then
				Nouveautes.dire("medaille", "LE CRÉATEUR EST EN LIVE", `{nom} : onglet JOUEURS pour aller sur son serveur`, UI.JAUNE)
			end
		end)
	end
	ReplicatedStorage:GetAttributeChangedSignal("LiveNom"):Connect(majLive)
	ReplicatedStorage:GetAttributeChangedSignal("LivePlaces"):Connect(bientotJoueurs)
	for _, a in { "Live", "Createur" } do
		joueur:GetAttributeChangedSignal(a):Connect(bientotJoueurs)
	end
	task.defer(majLive)
	Remotes.Live.OnClientEvent:Connect(function(quoi: any, nom: any, autre: any)
		if quoi == "depart" then
			message(`En route vers le serveur de {tostring(nom)}…`)
		elseif quoi == "plein" then
			message("Son serveur est plein. Réessaie dans un instant.")
		elseif quoi == "fini" then
			message("Le live est terminé.")
		elseif quoi == "battu" then
			Nouveautes.dire("victoire", "LE CRÉATEUR EST BATTU", `{tostring(nom)} a gagné contre {tostring(autre)}`, UI.JAUNE)
		elseif quoi == "impossible" then
			message("Le mode live ne marche que dans le vrai jeu, sur un serveur public.")
		else
			message("Impossible d'aller sur son serveur pour l'instant. Réessaie dans un instant.")
		end
	end)
	local function suivreJoueur(j: Player)
		if j ~= joueur then
			j:GetAttributeChangedSignal("Duel"):Connect(bientotJoueurs)
			j:GetAttributeChangedSignal("Trophees"):Connect(bientotJoueurs)
			j:GetAttributeChangedSignal("Createur"):Connect(function()
				bientotJoueurs()
				annoncerCreateur(j)
			end)
			annoncerCreateur(j)
		end
	end
	Players.PlayerAdded:Connect(suivreJoueur)
	for _, j in Players:GetPlayers() do
		suivreJoueur(j)
	end
	joueur:GetAttributeChangedSignal("Amis"):Connect(majJoueurs)
	Players.PlayerAdded:Connect(function(j: Player)
		task.defer(majJoueurs)
		majCartes()
		-- un ami arrive pendant qu'on est au menu : on le dit (le bouton JOUEURS devient bleu)
		task.spawn(function()
			if Invitation.estAmi(j) and cadre.Visible and not DuelLocal.enDuel() then
				message(`{j.DisplayName} est là ! Lance un défi en 1V1, ou faites équipe en 2V2.`)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(majJoueurs)
		task.defer(majCartes)
	end)

	-- 4. les meilleurs joueurs en duel : trois colonnes de cinq
	local saisonTexte = UI.riche({ Size = UDim2.fromOffset(700, 25), Position = UDim2.fromOffset(LARGE - 700, -62), Font = UI.TEXTE, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right }, vues.Classement)
	-- ce que donne le prochain rang
	local rangCadeau = UI.riche({ Size = UDim2.fromOffset(700, 25), Position = UDim2.fromOffset(LARGE - 700, -37), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, vues.Classement)
	local function majSaison()
		local t = os.time()
		local reste = Saisons.reste(t)
		local cadeau = Saisons.cadeau(math.max(ProfilLocal.donnees.stats.saison_max or 0, ProfilLocal.donnees.stats.trophees or 0))
		saisonTexte:texte(`Saison {Saisons.numero(t)} : ` .. (if reste > 1 then `encore {reste} jours   ` else "dernier jour !   ") .. `+{cadeau.eclats} {Economie.SYMBOLE}` .. (if cadeau.coffre then " + coffre" else ""))
	end
	local listeRangs = UI.boite({ Size = UDim2.fromScale(1, 1) }, zoneClassement)
	local vide = UI.texte({ Size = UDim2.fromScale(1, 1), Text = "Personne n'a encore de trophées. Gagne un duel pour ouvrir le classement !", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, zoneClassement)
	local PODIUM = { Color3.fromRGB(255, 200, 70), Color3.fromRGB(205, 212, 222), Color3.fromRGB(215, 145, 90) }
	local function majClassement()
		local ok, lignes: any = pcall(function(): any
			return HttpService:JSONDecode((ReplicatedStorage:GetAttribute("Classement") :: string?) or "[]")
		end)
		if not ok or typeof(lignes) ~= "table" then
			return
		end
		UI.vider(listeRangs)
		for i, l in lignes do
			if i > 15 then
				break
			end
			local moi = l.id == Players.LocalPlayer.UserId
			local rang = Rangs.de(l.trophees)
			local c = UI.cadre({ Size = UDim2.fromOffset(350, 37), Position = UDim2.fromOffset((i - 1) // 5 * 360, (i - 1) % 5 * 41.75), BackgroundColor3 = if moi then UI.ACCENT else UI.PANNEAU, BackgroundTransparency = if moi then 0 else 0.15 }, listeRangs)
			UI.arrondi(c)
			UI.texte({ Size = UDim2.new(0, 40, 1, 0), Text = tostring(i), Font = UI.TITRE, TextSize = 24, TextColor3 = if moi then UI.BLANC else PODIUM[i] or UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, c)
			RangUI.blason(c, 32, { Position = UDim2.fromOffset(42, 3) }):montrer(l.trophees)
			UI.texte({ Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(84, 0), Text = tostring(l.nom), TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd }, c)
			UI.texte({ Size = UDim2.new(0, 80, 1, 0), Position = UDim2.new(1, -12, 0, 0), AnchorPoint = Vector2.new(1, 0), Text = tostring(l.trophees), TextSize = 19, TextColor3 = if moi then UI.BLANC else rang.couleur, TextXAlignment = Enum.TextXAlignment.Right }, c)
		end
		vide.Visible = #lignes == 0
	end
	ReplicatedStorage:GetAttributeChangedSignal("Classement"):Connect(majClassement)
	majClassement()
	creerCartes()
	majArenesDuel()
	majJoueurs()
	vues.Duels.Visible = true
	onglets.Duels:couleur(UI.ACCENT)

	--------------------------------------------------------------------------------
	-- « Défis et pass »
	--------------------------------------------------------------------------------

	local pageDefis = sousPage("Defis", "DÉFIS ET PASS", 590)
	local panneauDefis = UI.panneau({ Size = UDim2.fromOffset(LARGE, 500), BackgroundColor3 = CARTE }, pageDefis.toile)
	UI.section("Défis du jour", UDim2.fromOffset(28, 22), panneauDefis)
	type Ligne = { texte: TextLabel, gain: UI.Riche, compte: TextLabel, jauge: UI.Jauge, icone: Frame, montre: string }
	local lignes: { Ligne } = {}
	for i = 1, 4 do -- (le 4e est celui de la semaine)
		local l = UI.boite({ Size = UDim2.new(1, -56, 0, 100), Position = UDim2.fromOffset(28, 66 + (i - 1) * 104) }, panneauDefis)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), l)
		lignes[i] = {
			montre = "",
			icone = UI.cadre({ Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(0, 20), BackgroundColor3 = UI.CLAIR }, l),
			texte = UI.texte({ Size = UDim2.new(1, -240, 0, 28), Position = UDim2.fromOffset(80, 16), Font = UI.TEXTE, TextSize = 22 }, l),
			gain = UI.riche({ Size = UDim2.fromOffset(150, 28), Position = UDim2.new(1, 0, 0, 16), AnchorPoint = Vector2.new(1, 0), TextSize = 22, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, l),
			compte = UI.texte({ Size = UDim2.fromOffset(260, 24), Position = UDim2.fromOffset(80, 46), TextSize = 18, TextColor3 = UI.GRIS }, l),
			jauge = UI.jauge(UDim2.new(1, -80, 0, 6), UDim2.fromOffset(80, 78), l, UI.BLANC),
		}
	end

	-- dessous : le pass de saison
	local pass = UI.panneau({ Name = "Pass", Size = UDim2.fromOffset(LARGE, 70), Position = UDim2.fromOffset(0, 516), BackgroundColor3 = CARTE }, pageDefis.toile)
	local passTrait = UI.contour(pass, UI.JAUNE, 1, 2)
	Icones.creer(pass, "medaille", 38, UI.JAUNE, { Position = UDim2.fromOffset(26, 16) })
	local passTitre = UI.texte({ Size = UDim2.fromOffset(300, 70), Position = UDim2.fromOffset(88, 0), TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd }, pass)
	local passJauge = UI.jauge(UDim2.fromOffset(460, 8), UDim2.fromOffset(400, 31), pass, UI.JAUNE)
	local passHeure = UI.texte({ Size = UDim2.fromOffset(400, 70), Position = UDim2.fromOffset(884, 0), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, pass)
	local passAction = UI.texte({ Size = UDim2.new(0, 170, 1, 0), Position = UDim2.new(1, -28, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right }, pass)
	UI.zone(pass, function()
		local f = Etat.commandes.Pass
		if f then
			f(true)
		end
	end, function(oui)
		UI.anim(pass, 0.12, { BackgroundColor3 = if oui then UI.LIGNE else CARTE })
	end)
	local function majPass()
		local p = ProfilLocal.donnees.pass
		local niveau, dans, pour = PassSaison.niveau(p.points or 0)
		local attente = PassSaison.aPrendre(p)
		passTitre.Text = `Pass de saison, niveau {niveau}`
		passJauge:regler(dans / pour, 0.3)
		passAction.Text = if attente > 0 then "RÉCUPÉRER" else `{dans} / {pour}`
		passAction.TextColor3 = if attente > 0 then UI.JAUNE else UI.GRIS
		passTrait.Transparency = if attente > 0 then 0.3 else 1
		passHeure.Text = (HeureDoree.texte())
	end

	-- la place dépend de la hauteur de l'écran : un téléphone en a moins
	local function disposer()
		local v = workspace.CurrentCamera.ViewportSize / UI.facteur()
		for _, p in sousPages do
			p.echelle.Scale = math.clamp(math.min((v.X - 128) / LARGE, (v.Y - 156 - 20) / p.hauteur), 0.4, 1)
		end
		local y = 284 -- (un nouveau joueur n'a pas encore de rang : JOUER remonte)
		if not monRang.Visible then
			y = 230
		end
		boutonDuel.Position = UDim2.fromOffset(64, y)
		boutonDeux.Position = UDim2.fromOffset(64, y + 164)
		boutonModes.Position = UDim2.fromOffset(285, y + 164)
		puce.Position = UDim2.fromOffset(64, y + 254)
		for _, b in { boutonAmis, boutonClassement } do
			b.objet.Position = UDim2.new(0, b.objet.Position.X.Offset, 1, if v.Y < 800 then -70 else -86)
		end
	end
	disposer()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(disposer)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rangerRappels)

	local function maj()
		local d = ProfilLocal.donnees
		local enDuel = DuelLocal.enDuel()
		local debutant = nouveau()
		local complet = ProfilLocal.recu and not debutant and not enDuel -- (un nouveau joueur n'a encore ni arène à choisir ni classement)
		local revenir = ProfilLocal.recu and not enDuel -- (à droite, pour tout le monde)
		local cadeauDuel = ProfilLocal.cadeauDebut() -- (ses premiers duels)
		local sous = if debutant and not DuelLocal.arene and not DuelLocal.arme then "Ton premier duel, contre un bot facile" elseif cadeauDuel and not string.find(cadeauDuel, Economie.SYMBOLE, 1, true) then "Un coffre à gagner" elseif cadeauDuel and (d.stats.duels or 0) > 0 then "Un cadeau à gagner" else "Face à face"
		duelSous.Text = if enDuel then "Retour au duel" elseif DuelLocal.recherche == "1V1" then (if DuelLocal.enRoute() then "On y va !" else "Annuler") else sous
		duelTitre.Text = "JOUER"
		duelMode.Visible = not enDuel
		deuxTitre.Text = if enDuel then "QUITTER" else "2V2"
		deuxSous.Text = if enDuel then (if cadeauDuel then "Ton cadeau t'attend à la fin" else "Le duel est perdu") elseif DuelLocal.recherche == "2V2" then (if DuelLocal.enRoute() then "On y va !" else "Annuler") else "Avec un coéquipier"
		deuxSous.TextColor3 = if enDuel then UI.BLANC else UI.GRIS
		boutonDeux.BackgroundColor3 = if enDuel then ABANDON else UI.CLAIR
		local coupeMode, coupeTour = coupeEnCours()
		modesTitre.Text = if Etat.entrainement then "QUITTER" elseif coupeTour then Modes.COUPE.TOURS[coupeTour].court else "AUTRES MODES"
		modesSous.Text = if Etat.entrainement then "Entraînement" elseif coupeMode then `Continuer en {coupeMode}` elseif (d.stats.medaille_Decouverte or 0) == 0 then "Tutoriel, Coupe, Folie" else "Coupe, Folie, arènes"
		if ProfilLocal.recu and (d.stats.duels_gagnes or 0) < 3 then
			Invitation.favori(d.stats.duels_gagnes or 0)
		end
		puce.Visible = complet
		boutonClassement.objet.Visible = complet
		monRang.Visible = ProfilLocal.recu and not debutant
		disposer()
		local trophees = d.stats.trophees or 0
		local rang, _, part, suivant = Rangs.de(trophees)
		blason:montrer(trophees)
		rangNom.Text, rangNom.TextColor3 = rang.nom, rang.couleur:Lerp(UI.BLANC, 0.25)
		rangTrophees.Text = if suivant then `{trophees} / {suivant} trophées` else `{trophees} trophées`
		rangJauge.barre.BackgroundColor3 = rang.couleur
		rangJauge:regler(part, 0.3)
		local _, numero = Rangs.de(trophees)
		local prochainRang = Rangs.liste[numero + 1]
		local cadeau = if prochainRang then prochainRang.cadeau else nil
		if prochainRang and cadeau and (d.stats.rang_recompense or 1) <= numero then
			local coffre = Economie.coffre(cadeau.coffre)
			rangCadeau:texte(`{prochainRang.nom} : {cadeau.eclats} {Economie.SYMBOLE}` .. (if coffre then ` + {coffre.nom}` else ""))
		else
			rangCadeau:texte("")
		end
		majSaison()
		grande.actif(not enDuel)
		grande.titre.Text = if enPartie() and not enDuel then "REPRENDRE" else "GRANDE ARÈNE"
		grande.sous:texte(`{CartesUI.nom(tostring(ReplicatedStorage:GetAttribute("Carte") or ""))}  –  {Modes.actuel().nom}`)
		grande.gain:texte("Tous contre tous, sans trophées")
		local premiere = (d.stats.coupe_jour or 0) < Economie.jour(os.time())
		for id, c in coupes do
			local tour = DuelLocal.tourCoupe(id)
			c.actif(not enDuel)
			c.titre.Text = if tour and not enDuel then Modes.COUPE.TOURS[tour].court else `COUPE {id}`
			c.sous:texte(if enDuel then "Après ce duel" elseif tour then `Continuer en {id}` else "Trois duels de plus en plus durs")
			c.gain:texte(if premiere and not tour then `{Economie.COUPE.PREMIERE} {Economie.SYMBOLE} et un coffre` else `{Economie.COUPE.SUIVANTES} {Economie.SYMBOLE}`)
		end
		majForge()
		majPass()
		majArenesDuel()
		local f = Folies.duJour(os.time())
		if f.id ~= folieMontree then
			folieMontree = f.id
			UI.vider(folie.icone)
			UI.arrondi(folie.icone)
			Icones.carre(folie.icone, f.icone, 34, UI.BLANC, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		end
		folie.actif(not enDuel)
		folie.titre.Text = `FOLIE : {UI.majuscules(f.nom)}`
		folie.sous:texte(if enDuel then "Après ce duel" elseif DuelLocal.recherche == "Folie" then (if DuelLocal.enRoute() then "On y va !" else "Annuler") else f.regle)
		folie.gain:texte(if (d.stats.folie_jour or 0) < Economie.jour(os.time()) then `+{Economie.FOLIE} {Economie.SYMBOLE}` else "")
		-- un nouveau joueur : on lui propose le tutoriel, et ce qu'il rapporte
		local aApprendre = (d.stats.medaille_Decouverte or 0) == 0
		entrainement.actif(not enDuel)
		entrainement.titre.Text = if Etat.entrainement then "QUITTER" elseif aApprendre then "TUTORIEL" else "ENTRAÎNEMENT"
		entrainement.sous:texte(if aApprendre then "Apprends les mouvements en deux minutes" else "Parcours chronométrés et stand de tir")
		entrainement.gain:texte(if aApprendre then `+{Parcours.liste[1].gains[3]} {Economie.SYMBOLE}` else "")
		for i, c in cases do
			local etat = ForgeLocal.etatCadeau(i)
			local pris = etat == "pris"
			c.fond.BackgroundColor3 = if etat == "maintenant" then UI.ACCENT else UI.CLAIR
			c.fond.BackgroundTransparency = if pris then 0.6 else 0
			c.jour.Text = if pris then "Pris" elseif etat == "maintenant" then "Ce jour" elseif etat == "demain" then "Demain" else `Jour {i}`
			c.jour.TextColor3 = if etat == "maintenant" then UI.BLANC else UI.GRIS
			c.gain:couleur(if pris then UI.GRIS else UI.BLANC)
			local coffre = ForgeLocal.cadeauNumero(i).coffre
			if c.image and coffre and coffre ~= c.coffre then
				c.coffre = coffre
				UI.vider(c.image)
				Vignettes.coffre(c.image, coffre)
				local def = Economie.coffre(coffre)
				if c.nom and def then
					c.nom.Text = def.nom
				end
			end
			if c.briller then
				c.briller(not pris)
			end
		end
		boutonCadeau:actif(d.cadeauDispo)
		boutonCadeau:texte(if d.cadeauDispo then "RÉCUPÉRER MON CADEAU" elseif ProfilLocal.recu then "REVIENS DEMAIN !" else "…")
		local semaine = Economie.semaine(Economie.jour(os.time()))
		local defis = Economie.defis(Economie.jour(os.time()), d.stats.premier_jour)
		table.insert(defis, Economie.defiSemaine(semaine))
		local faits = 0
		for i, defi in defis do
			local l = lignes[i]
			local hebdo = i == 4
			local fait = math.min(defi.but, if hebdo then (if d.stats.semaine == semaine then d.stats.semaine_fait or 0 else 0) else d.defis[defi.mesure] or 0)
			local fini = if hebdo then fait >= defi.but else d.defisPris[defi.id] == true
			if fini and not hebdo then
				faits += 1
			end
			l.texte.Text = defi.texte
			l.texte.TextColor3 = if fini then UI.VERT else UI.BLANC
			l.gain:texte(if fini then "" elseif hebdo then "+1 coffre" else `+{defi.gain} {Economie.SYMBOLE}`)
			local icone = if fini then "coche" else iconeDefi(defi.mesure)
			if l.montre ~= icone then
				l.montre = icone
				UI.vider(l.icone)
				Icones.carre(l.icone, icone, if Armes.liste[icone] then 52 else 34, if fini then UI.VERT elseif hebdo then UI.JAUNE else UI.BLEU, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			end
			l.compte.Text = if fini then "Fait" elseif hebdo then `Semaine : {fait} / {defi.but}` else `{fait} / {defi.but}`
			l.compte.TextColor3 = if fini then UI.VERT else UI.GRIS
			l.jauge.barre.BackgroundColor3 = if fini then UI.VERT elseif hebdo then UI.JAUNE else UI.BLANC
			l.jauge:regler(if fini then 1 else fait / defi.but, 0.3)
			local court = courts[i]
			if court then
				court.texte.Text, court.texte.TextColor3 = l.texte.Text, l.texte.TextColor3
				court.compte.Text, court.compte.TextColor3 = l.compte.Text, l.compte.TextColor3
			end
		end
		panneauCadeau.Visible = revenir
		rappelDefis.fond.Visible = revenir
		rappelDefis.titre.Text = "Défis du jour"
		rappelDefis.sous:texte(if faits >= 3 then "Tous faits !" else `{faits} / 3 faits`)
		rappelDefis.action.Text, rappelDefis.action.TextColor3 = "VOIR", UI.BLEU
		rangerRappels()
	end

	DuelLocal.surChangement(function()
		majArenesDuel()
		maj()
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("HasardPaye"):Connect(maj) -- (les coffres offerts les jours 2 et 7 en dépendent)

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(_: any)
			Vitrine.decalage = 0.12
			montrer("")
			majCartes()
			majJoueurs()
			maj()
			montrerArme(true)
			if ProfilLocal.recu and not DuelLocal.enDuel() then
				Invitation.favori(ProfilLocal.donnees.stats.duels_gagnes or 0)
			end
		end,
		fermer = function() end,
		maj = function()
			maj()
			montrerArme(false)
		end,
	}, function(): boolean -- revenir à l'accueil depuis une des pages rangées (manette : B). Faux : on y est déjà.
		if ouverte == "" then
			return false
		end
		montrer("")
		return true
	end
end

return Accueil
