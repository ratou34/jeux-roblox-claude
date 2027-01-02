--!strict
-- 🏠 ACCUEIL : les duels d'abord (1V1, 2V2, le rang), puis la grande arène et l'entraînement ;
-- en bas le choix de l'arène et les joueurs à défier, à droite les défis et le cadeau du jour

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
local Cartes = require(script.Parent.Parent.CartesUI)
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

	local voile = UI.cadre({ Size = UDim2.fromScale(0.45, 1), BackgroundColor3 = UI.FOND, ZIndex = 0 }, cadre)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.66, 0.3), NumberSequenceKeypoint.new(1, 1) }) }, voile) -- (les textes de gauche restent lisibles devant la ville)

	local grandTitre = UI.texte({ Size = UDim2.fromOffset(600, 104), Position = UDim2.fromOffset(60, 84), Text = "HOOKSHOT", Font = UI.TITRE, TextSize = 110 }, cadre)

	-- mon rang en duel
	local monRang = UI.boite({ Size = UDim2.fromOffset(430, 56), Position = UDim2.fromOffset(64, 198) }, cadre)
	local blason = RangUI.blason(monRang, 56)
	local rangNom = UI.texte({ Size = UDim2.fromOffset(200, 28), Position = UDim2.fromOffset(70, 2), TextSize = 26 }, monRang)
	local rangTrophees = UI.texte({ Size = UDim2.fromOffset(360, 28), Position = UDim2.fromOffset(70, 2), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, monRang)
	local rangJauge = UI.jauge(UDim2.fromOffset(360, 6), UDim2.fromOffset(70, 36), monRang, UI.BLANC)
	-- ce que donne le prochain rang
	local rangCadeau = UI.riche({ Size = UDim2.fromOffset(360, 20), Position = UDim2.fromOffset(70, 47), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, monRang)

	-- les duels, en grand : c'est le cœur du jeu
	type Duel = { fond: Frame, titre: TextLabel, sous: TextLabel }
	local duels: { [string]: Duel } = {}
	local function teinte(i: number): Color3 -- en duel, le deuxième bouton sert à quitter
		return if i == 2 and DuelLocal.enDuel() then Color3.fromRGB(176, 44, 36) else UI.ACCENT
	end
	local debut: Frame -- l'étiquette « COMMENCE ICI »
	for i, id in Modes.DUELS do
		local fond = UI.cadre({ Size = UDim2.fromOffset(209, 128), Position = UDim2.fromOffset(64 + (i - 1) * 221, 270), BackgroundColor3 = UI.ACCENT }, cadre)
		UI.arrondi(fond)
		local titre = UI.texte({ Size = UDim2.new(1, -36, 0, 80), Position = UDim2.fromOffset(18, 10), Text = id, Font = UI.TITRE, TextSize = 92 }, fond)
		local sous = UI.texte({ Size = UDim2.new(1, -36, 0, 24), Position = UDim2.fromOffset(18, 92), TextSize = 19 }, fond)
		duels[id] = { fond = fond, titre = titre, sous = sous }
		UI.zone(fond, function()
			if DuelLocal.enDuel() then
				if i == 1 then
					jouer()
				else
					DuelLocal.abandonner()
				end
			elseif DuelLocal.recherche == id then
				DuelLocal.annuler()
			elseif id == "1V1" and debut.Visible and not DuelLocal.arene and not DuelLocal.arme then
				DuelLocal.premier() -- (jamais joué : pas d'attente, un bot facile)
			else
				DuelLocal.chercher(id)
			end
		end, function(oui: boolean)
			UI.anim(fond, 0.12, { BackgroundColor3 = if oui then teinte(i):Lerp(UI.BLANC, 0.18) else teinte(i) })
		end)
	end

	-- jamais joué : on montre par où commencer
	debut = UI.cadre({ Size = UDim2.fromOffset(106, 24), Position = UDim2.new(1, -8, 1, -12), AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = UI.JAUNE, Visible = false }, duels["1V1"].fond)
	UI.arrondi(debut)
	UI.texte({ Size = UDim2.fromScale(1, 1), Text = "COMMENCE ICI", TextSize = 15, TextColor3 = UI.FOND, TextXAlignment = Enum.TextXAlignment.Center }, debut)

	-- la Coupe, en 1V1 ou en 2V2 : trois duels à la suite contre des bots
	local OR = Color3.fromRGB(150, 98, 20)
	type Coupe = { fond: Frame, titre: TextLabel, sous: UI.Riche }
	local coupes: { [string]: Coupe } = {}
	for i, id in Modes.DUELS do
		local fond = UI.cadre({ Size = UDim2.fromOffset(209, 52), Position = UDim2.fromOffset(64 + (i - 1) * 221, 407), BackgroundColor3 = OR }, cadre)
		UI.arrondi(fond)
		Icones.creer(fond, "victoire", 26, UI.BLANC, { Position = UDim2.fromOffset(14, 13) })
		coupes[id] = {
			fond = fond,
			titre = UI.texte({ Size = UDim2.new(1, -60, 0, 24), Position = UDim2.fromOffset(52, 4), Text = `COUPE {id}`, TextSize = 20 }, fond),
			sous = UI.riche({ Size = UDim2.new(1, -60, 0, 20), Position = UDim2.fromOffset(52, 27), Font = UI.TEXTE, TextSize = 17 }, fond),
		}
		UI.zone(fond, function()
			if not DuelLocal.enDuel() then
				DuelLocal.coupe(id)
			end
		end, function(oui: boolean)
			UI.anim(fond, 0.12, { BackgroundColor3 = if oui then OR:Lerp(UI.BLANC, 0.18) else OR })
		end)
	end

	-- la Folie du jour : une règle différente chaque jour, sans trophées en jeu
	local VIOLET = Color3.fromRGB(104, 58, 178)
	local folieFond = UI.cadre({ Name = "Folie", Size = UDim2.fromOffset(430, 50), Position = UDim2.fromOffset(64, 467), BackgroundColor3 = VIOLET }, cadre)
	UI.arrondi(folieFond)
	local folieIcone = UI.boite({ Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(13, 12) }, folieFond)
	local folieTitre = UI.texte({ Size = UDim2.new(1, -180, 0, 24), Position = UDim2.fromOffset(52, 4), TextSize = 20 }, folieFond)
	local folieSous = UI.texte({ Size = UDim2.new(1, -62, 0, 20), Position = UDim2.fromOffset(52, 27), Font = UI.TEXTE, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd }, folieFond)
	local folieGain = UI.riche({ Size = UDim2.fromOffset(120, 24), Position = UDim2.new(1, -14, 0, 4), AnchorPoint = Vector2.new(1, 0), TextSize = 18, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, folieFond)
	UI.zone(folieFond, function()
		if DuelLocal.recherche == "Folie" then
			DuelLocal.annuler()
		elseif not DuelLocal.enDuel() then
			DuelLocal.chercher("Folie")
		end
	end, function(oui: boolean)
		UI.anim(folieFond, 0.12, { BackgroundColor3 = if oui then VIOLET:Lerp(UI.BLANC, 0.18) else VIOLET })
	end)
	local folieMontree = ""

	-- la grande arène et l'entraînement, plus discrets
	local boutonJouer = UI.bouton("GRANDE ARÈNE", UDim2.fromOffset(209, 42), UDim2.fromOffset(64, 525), cadre, { taille = 18, icone = "jouer", clic = jouer })
	local boutonEntrainement = UI.bouton("ENTRAÎNEMENT", UDim2.fromOffset(209, 42), UDim2.fromOffset(285, 525), cadre, { taille = 18, icone = "parcours", clic = function()
		if Etat.entrainement then
			Remotes.Entrainement:FireServer("quitter")
			aller("")
		else
			aller("Entrainement")
		end
	end })
	local astuce = UI.texte({ Size = UDim2.fromOffset(430, 44), Position = UDim2.fromOffset(64, 571), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)

	-- au centre : son personnage, l'arme en main, dans le studio
	local armeMontree = ""
	local nomArme = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 30), Position = UDim2.fromOffset(570, 560), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center }, cadre))
	local function montrerArme(force: boolean)
		if not cadre.Visible then
			return
		end
		local arme = if Armes.liste[Etat.arme] then Etat.arme else Armes.ORDRE[1]
		local skin = Assembleur.skin(ProfilLocal.equipe(arme))
		local cle = arme .. skin.id
		if cle ~= armeMontree or force then
			armeMontree = cle
			nomArme.Text = `{Armes.liste[arme].affichage}  –  {skin.nom}`
			Vitrine.combattant(arme, skin.id, 0.6)
		end
	end

	-- au-dessus de l'arme : la forge (choisir un skin, combien de temps encore, il est prêt)
	local forge = UI.panneau({ Name = "Forge", Size = UDim2.fromOffset(500, 68), Position = UDim2.fromOffset(570, 84), Visible = false }, cadre)
	local forgeTrait = UI.contour(forge, UI.JAUNE, 1, 2)
	local forgeImage = UI.boite({ Size = UDim2.fromOffset(104, 60), Position = UDim2.fromOffset(8, 4) }, forge)
	local forgeTitre = UI.texte({ Size = UDim2.new(1, -290, 0, 26), Position = UDim2.fromOffset(122, 9), TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd }, forge)
	local forgeSous = UI.texte({ Size = UDim2.new(1, -290, 0, 22), Position = UDim2.fromOffset(122, 36), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, forge)
	local forgeAction = UI.texte({ Size = UDim2.new(0, 150, 1, 0), Position = UDim2.new(1, -16, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right }, forge)
	UI.zone(forge, function()
		if not DuelLocal.enDuel() then
			ForgeLocal.ouvrir()
		end
	end, function(oui: boolean)
		UI.anim(forge, 0.12, { BackgroundColor3 = if oui then UI.LIGNE else UI.PANNEAU })
	end)
	-- juste dessous : le pass de saison, et l'heure dorée (maintenant, ou la prochaine)
	local pass = UI.panneau({ Name = "Pass", Size = UDim2.fromOffset(500, 62) }, cadre)
	local passTrait = UI.contour(pass, UI.JAUNE, 1, 2)
	Icones.creer(pass, "medaille", 34, UI.JAUNE, { Position = UDim2.fromOffset(18, 14) })
	local passTitre = UI.texte({ Size = UDim2.new(1, -230, 0, 24), Position = UDim2.fromOffset(68, 9), TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd }, pass)
	local passJauge = UI.jauge(UDim2.new(1, -236, 0, 6), UDim2.fromOffset(68, 42), pass, UI.JAUNE)
	local passAction = UI.texte({ Size = UDim2.new(0, 150, 1, 0), Position = UDim2.new(1, -16, 0, 0), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right }, pass)
	UI.zone(pass, function()
		local f = Etat.commandes.Pass
		if f then
			f(true)
		end
	end, function(oui)
		UI.anim(pass, 0.12, { BackgroundColor3 = if oui then UI.LIGNE else UI.PANNEAU })
	end)
	local heure = UI.ombre(UI.texte({ Name = "Heure", Size = UDim2.fromOffset(500, 24), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center }, cadre))
	local function majPass()
		local p = ProfilLocal.donnees.pass
		local niveau, dans, pour = PassSaison.niveau(p.points or 0)
		local attente = PassSaison.aPrendre(p)
		passTitre.Text = `Pass de saison, niveau {niveau}`
		passJauge:regler(dans / pour, 0.3)
		passAction.Text = if attente > 0 then "RÉCUPÉRER" else `{dans} / {pour}`
		passAction.TextColor3 = if attente > 0 then UI.JAUNE else UI.GRIS
		passTrait.Transparency = if attente > 0 then 0.3 else 1
		local t, maintenant = HeureDoree.texte()
		heure.Text, heure.TextColor3 = t, if maintenant then UI.JAUNE else UI.BLANC
		-- (la forge n'est pas toujours là : le pass prend sa place)
		local petit = UI.telephone()
		local x, y, l = if petit then 514 else 570, if petit then 74 else 84, if petit then 414 else 500
		if forge.Visible then
			y += 76
		end
		pass.Position, pass.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, 62)
		heure.Position, heure.Size = UDim2.fromOffset(x, y + 70), UDim2.fromOffset(l, 24)
	end

	local forgeMontree = ""
	local function majForge()
		local etat, objet = ForgeLocal.etat()
		forge.Visible = etat ~= "rien" and not DuelLocal.enDuel()
		if not forge.Visible then
			return
		end
		local prevu = ForgeLocal.prevu() -- (commencé tout seul : il l'aura demain, sauf s'il en choisit un autre)
		local montre = objet or prevu
		local id = if montre then montre.id else ""
		if id ~= forgeMontree or #forgeImage:GetChildren() == 0 then
			forgeMontree = id
			UI.vider(forgeImage)
			if montre then
				Vignettes.image(forgeImage, montre)
			else
				Icones.creer(forgeImage, "arsenal", 40, UI.JAUNE, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
			end
		end
		forgeTitre.Text = if montre then montre.nom else "LA FORGE"
		forgeSous.Text = if etat == "prete" then "Il est prêt !" elseif objet then "La forge travaille" elseif prevu then "À toi demain, gratuit" else "Un skin de ton choix"
		forgeAction.Text = if etat == "prete" then "RÉCUPÉRER" elseif objet then ForgeLocal.attente() elseif prevu then "CHANGER" else "CHOISIR"
		forgeAction.TextColor3 = if etat == "travaille" then UI.GRIS else UI.JAUNE
		forgeTrait.Transparency = if etat == "travaille" then 1 else 0.3
	end
	task.spawn(function() -- (le temps passe, même si le serveur ne dit rien)
		while true do
			task.wait(10)
			if cadre.Visible then
				majForge()
			end
		end
	end)

	-- on ne parle des fichiers importés que s'il y a un problème (le premier trouvé, à la place de l'astuce)
	local probleme = UI.texte({ Size = UDim2.fromOffset(430, 36), Position = UDim2.fromOffset(64, 571), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.JAUNE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false }, cadre)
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
		astuce.Visible = texte == ""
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

	-- en bas : trois rangées au choix (arènes de duel, grandes arènes, joueurs présents)
	local vues: { [string]: Frame } = {}
	local ongletsBas: { [string]: UI.Bouton } = {}
	local function montrerVue(id: string)
		for nom, v in vues do
			v.Visible = nom == id
			ongletsBas[nom]:couleur(if nom == id then UI.ACCENT else UI.CLAIR)
		end
	end
	for i, v in { { "Duels", "ARÈNES DE DUEL", 178 }, { "Grandes", "GRANDES ARÈNES", 178 }, { "Joueurs", "JOUEURS", 178 }, { "Classement", "CLASSEMENT", 178 } } :: { { any } } do
		local id: string = v[1]
		ongletsBas[id] = UI.bouton(v[2], UDim2.fromOffset(v[3], 42), UDim2.new(0, 64 + (i - 1) * 186, 1, -292), cadre, { taille = 17, plein = true, couleur = UI.CLAIR, clic = function()
			montrerVue(id)
		end })
		vues[id] = UI.boite({ Name = id, Size = UDim2.fromOffset(1070, 204), Position = UDim2.new(0, 64, 1, -40), AnchorPoint = Vector2.new(0, 1), Visible = false }, cadre)
	end

	-- 1. les arènes de duel : au hasard, ou celle qu'on préfère
	local listeDuels = UI.boite({ Size = UDim2.fromScale(1, 1) }, vues.Duels)
	-- « au hasard » à gauche, puis les arènes sur deux rangées (leur largeur dépend de leur nombre)
	local HASARD, ECART = 102, 8
	local COLONNES = math.ceil(#ArenesDuel.ORDRE / 2)
	local LARGE = (1070 - HASARD - ECART * COLONNES) // COLONNES
	local tuilesDuel: { [string]: Cartes.Tuile } = {}
	local hasard = UI.cadre({ Size = UDim2.fromOffset(HASARD, 204), BackgroundColor3 = UI.PANNEAU, ClipsDescendants = true }, listeDuels)
	UI.arrondi(hasard)
	UI.texte({ Size = UDim2.new(1, 0, 1, -62), Text = "?", Font = UI.TITRE, TextSize = 100, TextColor3 = UI.BLEU, TextXAlignment = Enum.TextXAlignment.Center }, hasard)
	local hasardBas = UI.cadre({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1) }, hasard)
	UI.texte({ Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(10, 0), Text = "Au hasard", TextSize = 17 }, hasardBas)
	UI.zone(hasard, function()
		DuelLocal.choisirArene(nil)
	end)
	-- le tour des arènes : combien on en a gagné
	local tourTexte = UI.texte({ Name = "Tour", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -66), TextSize = 15, TextColor3 = UI.VERT, TextXAlignment = Enum.TextXAlignment.Center }, hasard)
	for i, id in ArenesDuel.ORDRE do
		local colonne, ligne = (i - 1) % COLONNES, (i - 1) // COLONNES
		tuilesDuel[id] = Cartes.tuileCouchee(listeDuels, id, Vector2.new(LARGE, 98), UDim2.fromOffset(HASARD + ECART + colonne * (LARGE + ECART), ligne * 106), function()
			DuelLocal.choisirArene(id)
			local gagnee = (ProfilLocal.donnees.stats[ArenesDuel.stat(id)] or 0) > 0
			message(`{ArenesDuel.liste[id].nom} : {ArenesDuel.liste[id].description}` .. (if gagnee then "" else ` Première victoire ici : +{Economie.TOUR.ECLATS} {Economie.MONNAIE}.`))
		end)
	end
	-- au-dessus, à droite : une arme imposée à tout le monde, une surprise à chaque manche, ou toutes les armes
	local choixArmes: { { nom: string?, fond: Frame } } = {}
	for k = 1, #Armes.ORDRE + 2 do
		local i = k - 1 -- (la première case : toutes les armes ; la dernière : la surprise)
		local surprise = i > #Armes.ORDRE
		local nom: string? = if surprise then "Surprise" else Armes.ORDRE[i]
		local fond = UI.cadre({ Name = "Arme_" .. (nom or "Toutes"), Size = UDim2.fromOffset(if nom then 48 else 62, 42), Position = UDim2.fromOffset(if nom then 814 + (i - 1) * 52 else 748, -48), BackgroundColor3 = UI.CLAIR }, vues.Duels)
		UI.arrondi(fond)
		if surprise then
			UI.texte({ Size = UDim2.fromScale(1, 1), Text = "?", Font = UI.TITRE, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center }, fond)
		elseif nom then
			Icones.carre(fond, nom, 40, UI.BLANC, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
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
		hasardBas.BackgroundColor3 = if DuelLocal.arene == nil then UI.ACCENT else UI.CLAIR
		local stats = ProfilLocal.donnees.stats
		for id, t in tuilesDuel do
			t:marquer(id == DuelLocal.arene, "")
			if t.gagner then
				t.gagner((stats[ArenesDuel.stat(id)] or 0) > 0)
			end
		end
		tourTexte.Text = `{ArenesDuel.gagnees(stats)} / {#ArenesDuel.ORDRE}` .. (if UI.telephone() then "" else " gagnées")
	end

	-- 2. les grandes arènes, et leur mode (quand on est seul, on les choisit ; sinon, c'est au vote)
	local boutonsMode: { [string]: UI.Bouton } = {}
	for i, id in Modes.ORDRE do
		local mode = Modes.liste[id]
		boutonsMode[id] = UI.bouton(mode.nom, UDim2.fromOffset(150, 42), UDim2.fromOffset(762 + (i - 1) * 158, -48), vues.Grandes, { taille = 17, plein = true, icone = if id == "Surtension" then "eclair" else "tir", clic = function()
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
	local rangee = UI.boite({ Size = UDim2.fromScale(1, 1) }, vues.Grandes)
	UI.liste(rangee, false, 12)
	local tuiles: { [string]: Cartes.Tuile } = {}
	local function majCartes()
		local actuelle = ReplicatedStorage:GetAttribute("Carte")
		for id, t in tuiles do
			t:marquer(id == actuelle, "")
		end
		for id, b in boutonsMode do
			b:couleur(if id == Modes.actuel().id then UI.ACCENT else UI.CLAIR)
		end
		if not enPartie() then
			boutonJouer:texte("GRANDE ARÈNE")
		end
	end
	local function creerCartes()
		UI.vider(rangee)
		table.clear(tuiles)
		for i, id in Cartes.liste() do
			tuiles[id] = Cartes.tuile(rangee, id, UDim2.fromOffset(168, 204), i, function()
				if id == ReplicatedStorage:GetAttribute("Carte") then
					return
				elseif #Players:GetPlayers() > 1 then
					message("Il y a d'autres joueurs : la carte se choisit par vote à la fin de la partie.")
				elseif ReplicatedStorage:GetAttribute("EtatPartie") ~= "EnCours" then
					message("Attends que la partie commence pour changer de carte.")
				else
					Remotes.Vote:FireServer(id, true)
					message(`En route vers {Cartes.nom(id)}…`)
				end
			end)
		end
		majCartes()
	end
	ReplicatedStorage:GetAttributeChangedSignal("Cartes"):Connect(creerCartes)
	ReplicatedStorage:GetAttributeChangedSignal("NomCarte"):Connect(majCartes)
	ReplicatedStorage:GetAttributeChangedSignal("Mode"):Connect(majCartes)

	-- 3. les joueurs du serveur : les défier, ou faire équipe avec eux
	local listeJoueurs = UI.creer("ScrollingFrame", {
		Name = "Liste", Size = UDim2.new(1, 0, 1, 10), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 6, ScrollBarImageColor3 = UI.GRIS, ScrollBarImageTransparency = 0.3,
	}, vues.Joueurs) :: ScrollingFrame
	UI.liste(listeJoueurs, false, 12)
	local personne = UI.texte({ Size = UDim2.new(1, 0, 0, 60), Text = "Personne d'autre ici pour l'instant. Invite un ami dans le jeu, ou lance un duel contre un bot.", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, vues.Joueurs)
	local boutonInviter = UI.bouton("INVITER UN AMI", UDim2.fromOffset(260, 56), UDim2.fromOffset(0, 72), vues.Joueurs, { plein = true, couleur = UI.ACCENT, taille = 20, icone = "profil", clic = Invitation.ouvrir })
	local bonusAmis = UI.texte({ Size = UDim2.fromOffset(520, 26), Position = UDim2.fromOffset(280, 72), Text = `+{BONUS} % d'Éclats tant que vous jouez ensemble`, TextSize = 19, TextColor3 = UI.JAUNE }, vues.Joueurs)
	local bonusParrain = UI.texte({ Size = UDim2.fromOffset(520, 26), Position = UDim2.fromOffset(280, 102), Text = `+{Economie.PARRAIN.eclats} {Economie.MONNAIE} et un coffre quand il finit son premier duel`, TextSize = 19, TextColor3 = UI.JAUNE }, vues.Joueurs)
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
		ongletsBas.Joueurs:texte(if n > 0 then `JOUEURS ({n})` elseif Invitation.possible then "JOUER ENTRE AMIS" else "JOUEURS")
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
		-- un ami arrive pendant qu'on est au menu : on montre où le défier
		task.spawn(function()
			if Invitation.estAmi(j) and cadre.Visible and not DuelLocal.enDuel() then
				montrerVue("Joueurs")
				message(`{j.DisplayName} est là ! Lance un défi en 1V1, ou faites équipe en 2V2.`)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(majJoueurs)
		task.defer(majCartes)
	end)

	-- 4. les meilleurs joueurs en duel : trois colonnes de cinq
	local saisonTexte = UI.riche({ Size = UDim2.fromOffset(312, 42), Position = UDim2.fromOffset(758, -48), Font = UI.TEXTE, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right }, vues.Classement)
	local function majSaison()
		local t = os.time()
		local reste = Saisons.reste(t)
		local cadeau = Saisons.cadeau(math.max(ProfilLocal.donnees.stats.saison_max or 0, ProfilLocal.donnees.stats.trophees or 0))
		saisonTexte:texte(`Saison {Saisons.numero(t)} : ` .. (if reste > 1 then `encore {reste} jours   ` else "dernier jour !   ") .. `+{cadeau.eclats} {Economie.SYMBOLE}` .. (if cadeau.coffre then " + coffre" else ""))
	end
	local listeRangs = UI.boite({ Size = UDim2.fromScale(1, 1) }, vues.Classement)
	local vide = UI.texte({ Size = UDim2.fromScale(1, 1), Text = "Personne n'a encore de trophées. Gagne un duel pour ouvrir le classement !", Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, vues.Classement)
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
	montrerVue("Duels")

	-- à droite, sur toute la hauteur : les défis, puis le cadeau
	local droite = UI.panneau({ Size = UDim2.new(0, 392, 1, -144), Position = UDim2.new(1, -64, 0, 104), AnchorPoint = Vector2.new(1, 0) }, cadre)
	local titreDefis = UI.section("Défis du jour", UDim2.fromOffset(24, 20), droite)
	type Ligne = { texte: TextLabel, gain: UI.Riche, compte: TextLabel, jauge: UI.Jauge, icone: Frame, montre: string }
	local lignes: { Ligne } = {}
	local blocsDefis: { Frame } = {}
	for i = 1, 4 do -- (le 4e est celui de la semaine)
		local l = UI.boite({ Size = UDim2.new(1, -48, 0, 92), Position = UDim2.fromOffset(24, 62 + (i - 1) * 100) }, droite)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), l)
		blocsDefis[i] = l
		lignes[i] = {
			montre = "",
			icone = UI.cadre({ Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(0, 20), BackgroundColor3 = UI.CLAIR }, l),
			texte = UI.texte({ Size = UDim2.new(1, -62, 0, 24), Position = UDim2.fromOffset(62, 14), Font = UI.TEXTE, TextSize = 18 }, l),
			gain = UI.riche({ Size = UDim2.fromOffset(90, 24), Position = UDim2.new(1, 0, 0, 40), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, l),
			compte = UI.texte({ Size = UDim2.fromOffset(170, 22), Position = UDim2.fromOffset(62, 41), TextSize = 17, TextColor3 = UI.GRIS }, l),
			jauge = UI.jauge(UDim2.new(1, -62, 0, 5), UDim2.fromOffset(62, 69), l, UI.BLANC),
		}
	end

	local titreCadeau = UI.section("Cadeau du jour", UDim2.new(0, 24, 1, -310), droite)
	-- trois rangées : 1, 2 (coffre), 3 ; puis 4, 5, 6 ; puis le septième sur toute la largeur. Un clic les montre en grand.
	type CaseCadeau = { fond: Frame, jour: TextLabel, gain: UI.Riche, image: Frame?, nom: TextLabel?, coffre: string?, briller: ((oui: boolean) -> ())? }
	local cases: { CaseCadeau } = {}
	local PLACES = { { 0, 80, 1 }, { 88, 168, 1 }, { 264, 80, 1 }, { 0, 109, 2 }, { 117, 110, 2 }, { 235, 109, 2 }, { 0, 344, 3 } } -- x, largeur, rangée
	for i, place in PLACES do
		local def = Economie.coffre(Economie.CADEAUX[i].coffre)
		local grand = i == #PLACES
		local c = UI.cadre({ Name = "Cadeau" .. i, Size = UDim2.fromOffset(place[2], 52), BackgroundColor3 = UI.CLAIR }, droite)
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
	boutonCadeau = UI.bouton("", UDim2.new(1, -48, 0, 56), UDim2.new(0, 24, 1, -80), droite, { plein = true, couleur = UI.JAUNE, taille = 21, icone = "cadeau", clic = function()
		boutonCadeau:actif(false)
		local r = ProfilLocal.demander("cadeau")
		if r.ok then
			Sons.jouer("serie", { groupe = "Interface" })
			ForgeLocal.semaine(true, r.objet)
		else
			message(r.message or "Pas de cadeau pour l'instant.", UI.ROUGE)
		end
	end })

	-- SUR UN TÉLÉPHONE, il y a moins de hauteur : le titre et les conseils s'en vont, tout remonte, et la colonne de
	-- droite montre soit les défis, soit le cadeau
	local ongletsDroite: { UI.Bouton } = {}
	local vueDroite = 1
	local cadeauAvant = false
	local function majDroite()
		local petit = UI.telephone()
		for i, b in ongletsDroite do
			b.objet.Visible = petit
			b:couleur(if i == vueDroite then UI.ACCENT else UI.CLAIR)
		end
		titreDefis.Visible, titreCadeau.Visible = not petit, not petit
		for i, l in blocsDefis do
			l.Position = UDim2.fromOffset(24, if petit then 72 + (i - 1) * 75 else 62 + (i - 1) * 96)
			l.Visible = not petit or vueDroite == 1
		end
		for i, c in cases do
			local rangee = PLACES[i][3]
			local haut = if petit then (if rangee == 3 then 72 else 60) else (if rangee == 3 then 64 else 52)
			c.fond.Visible = not petit or vueDroite == 2
			c.fond.Size = UDim2.fromOffset(PLACES[i][2], haut)
			c.fond.Position = if petit then UDim2.fromOffset(24 + PLACES[i][1], 76 + (rangee - 1) * 68) else UDim2.new(0, 24 + PLACES[i][1], 1, -276 + (rangee - 1) * 58)
		end
		boutonCadeau.objet.Visible = not petit or vueDroite == 2
	end
	for i, nom in { "DÉFIS", "CADEAU" } do
		ongletsDroite[i] = UI.bouton(nom, UDim2.new(0.5, -18, 0, 54), UDim2.new((i - 1) * 0.5, if i == 1 then 12 else 6, 0, 12), droite, { plein = true, taille = 18, clic = function()
			vueDroite = i
			majDroite()
		end })
	end
	local function disposer()
		local petit = UI.telephone()
		local function y(normal: number, telephone: number): number
			return if petit then telephone else normal
		end
		grandTitre.Visible = not petit
		-- (les petits textes sont plus grands au téléphone : l'étiquette y prend la place de « Face à face »)
		debut.AnchorPoint = if petit then Vector2.new(0, 1) else Vector2.new(1, 1)
		debut.Position = if petit then UDim2.new(0, 16, 1, -10) else UDim2.new(1, -8, 1, -12)
		debut.Size = UDim2.fromOffset(if petit then 130 else 106, 24)
		duels["1V1"].sous.Visible = not (petit and debut.Visible)
		monRang.Position = UDim2.fromOffset(64, y(198, 76))
		for i, id in Modes.DUELS do
			local x = 64 + (i - 1) * 221
			duels[id].fond.Position = UDim2.fromOffset(x, y(270, 148))
			duels[id].fond.Size = UDim2.fromOffset(209, y(128, 120))
			coupes[id].fond.Position = UDim2.fromOffset(x, y(407, 276))
		end
		folieFond.Position = UDim2.fromOffset(64, y(467, 334))
		for _, b in { boutonJouer, boutonEntrainement } do
			b.objet.Position = UDim2.fromOffset(b.objet.Position.X.Offset, y(525, 390))
			b.objet.Size = UDim2.fromOffset(209, y(42, 46))
		end
		-- (un problème de fichiers reste affiché, à droite des boutons)
		astuce.Position = UDim2.fromOffset(64, if petit then 5000 else 571)
		probleme.Position = if petit then UDim2.fromOffset(516, 390) else UDim2.fromOffset(64, 571)
		forge.Position, forge.Size = UDim2.fromOffset(if petit then 514 else 570, y(84, 74)), UDim2.fromOffset(if petit then 414 else 500, 68)
		nomArme.Position = if petit then UDim2.new(0, 540, 1, -312) else UDim2.fromOffset(570, 560)
		local bas = if petit then 14 else 40
		for id, v in vues do
			v.Position = UDim2.new(0, 64, 1, -bas)
			ongletsBas[id].objet.Position = UDim2.new(0, ongletsBas[id].objet.Position.X.Offset, 1, -bas - y(252, 262))
			ongletsBas[id].objet.Size = UDim2.fromOffset(178, y(42, 52))
		end
		for _, c in choixArmes do -- (plus hauts au téléphone, pour un doigt)
			c.fond.Position = UDim2.fromOffset(c.fond.Position.X.Offset, y(-48, -58))
			c.fond.Size = UDim2.fromOffset(c.fond.Size.X.Offset, y(42, 52))
		end
		droite.Size = if petit then UDim2.fromOffset(392, 372) else UDim2.new(0, 392, 1, -144)
		droite.Position = UDim2.new(1, if petit then -24 else -64, 0, if petit then 74 else 104)
		majDroite()
	end
	disposer()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(disposer)

	local function maj()
		local d = ProfilLocal.donnees
		local enDuel = DuelLocal.enDuel()
		-- (téléphone) un cadeau attend : on le montre d'abord
		if d.cadeauDispo ~= cadeauAvant then
			cadeauAvant = d.cadeauDispo
			if d.cadeauDispo then
				vueDroite = 2
				majDroite()
			end
		end
		local cadeauDuel = ProfilLocal.cadeauDebut() -- (ses premiers duels)
		for i, id in Modes.DUELS do
			local t = duels[id]
			local cherche = DuelLocal.recherche == id
			t.titre.Text = if enDuel then (if i == 1 then "JOUER" else "QUITTER") else id
			t.titre.TextSize = if enDuel then 50 else 92
			t.sous.Text = if enDuel then (if i == 1 then "Retour au duel" elseif cadeauDuel then "Ton cadeau t'attend à la fin" else "Le duel est perdu") elseif cherche then (if DuelLocal.enRoute() then "On y va !" else "Annuler") elseif i == 1 then (if cadeauDuel and not string.find(cadeauDuel, Economie.SYMBOLE, 1, true) then "Un coffre à gagner" elseif cadeauDuel and (d.stats.duels or 0) > 0 then "Un cadeau à gagner" else "Face à face") else "Avec un coéquipier"
			t.fond.BackgroundColor3 = teinte(i)
		end
		if ProfilLocal.recu and (d.stats.duels_gagnes or 0) < 3 then
			Invitation.favori(d.stats.duels_gagnes or 0)
		end
		debut.Visible = ProfilLocal.recu and (d.stats.duels or 0) == 0 and not enDuel
		duels["1V1"].sous.Visible = not (debut.Visible and UI.telephone())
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
		boutonJouer:actif(not enDuel)
		local premiere = (d.stats.coupe_jour or 0) < Economie.jour(os.time())
		for id, c in coupes do
			local tour = DuelLocal.tourCoupe(id)
			c.fond.BackgroundTransparency = if enDuel then 0.6 else 0
			c.titre.Text = if tour and not enDuel then Modes.COUPE.TOURS[tour].court else `COUPE {id}`
			c.sous:texte(if enDuel then "Après ce duel"
				elseif tour then `Continuer en {id}`
				elseif premiere then `{Economie.COUPE.PREMIERE} {Economie.SYMBOLE} et un coffre`
				else `{Economie.COUPE.SUIVANTES} {Economie.SYMBOLE}`)
		end
		majForge()
		majPass()
		majArenesDuel()
		local folie = Folies.duJour(os.time())
		if folie.id ~= folieMontree then
			folieMontree = folie.id
			UI.vider(folieIcone)
			Icones.creer(folieIcone, folie.icone, 28, UI.BLANC)
		end
		folieFond.BackgroundTransparency = if enDuel then 0.6 else 0
		-- (au téléphone, un long nom prend toute la place)
		folieTitre.Text = if UI.telephone() and #folie.nom > 14 then UI.majuscules(folie.nom) else `FOLIE : {UI.majuscules(folie.nom)}`
		folieSous.Text = if enDuel then "Après ce duel" elseif DuelLocal.recherche == "Folie" then (if DuelLocal.enRoute() then "On y va !" else "Annuler") else folie.regle
		folieGain:texte(if (d.stats.folie_jour or 0) < Economie.jour(os.time()) then `+{Economie.FOLIE} {Economie.SYMBOLE}` else "")
		boutonJouer:texte(if enPartie() and not enDuel then "REPRENDRE" else "GRANDE ARÈNE")
		boutonEntrainement:actif(not enDuel)
		-- un nouveau joueur : on lui propose le tutoriel, et ce qu'il rapporte
		local nouveau = (d.stats.medaille_Decouverte or 0) == 0
		boutonEntrainement:texte(if Etat.entrainement then "QUITTER" elseif nouveau then `TUTORIEL  +{Parcours.liste[1].gains[3]} {Economie.SYMBOLE}` else "ENTRAÎNEMENT")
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
		for i, defi in defis do
			local l = lignes[i]
			local hebdo = i == 4
			local fait = math.min(defi.but, if hebdo then (if d.stats.semaine == semaine then d.stats.semaine_fait or 0 else 0) else d.defis[defi.mesure] or 0)
			local fini = if hebdo then fait >= defi.but else d.defisPris[defi.id] == true
			l.texte.Text = defi.texte
			l.texte.TextSize = if utf8.len(defi.texte) :: number > 32 then 18 else UI.lisible(18)
			l.texte.TextColor3 = if fini then UI.VERT else UI.BLANC
			l.gain:texte(if fini then "" elseif hebdo then "+1 coffre" else `+{defi.gain} {Economie.SYMBOLE}`)
			local icone = if fini then "coche" else iconeDefi(defi.mesure)
			if l.montre ~= icone then
				l.montre = icone
				UI.vider(l.icone)
				Icones.carre(l.icone, icone, if Armes.liste[icone] then 42 else 28, if fini then UI.VERT elseif hebdo then UI.JAUNE else UI.BLEU, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			end
			l.compte.Text = if fini then "Fait" elseif hebdo then `Semaine : {fait} / {defi.but}` else `{fait} / {defi.but}`
			l.compte.TextColor3 = if fini then UI.VERT else UI.GRIS
			l.jauge.barre.BackgroundColor3 = if fini then UI.VERT elseif hebdo then UI.JAUNE else UI.BLANC
			l.jauge:regler(if fini then 1 else fait / defi.but, 0.3)
		end
	end

	DuelLocal.surChangement(function()
		majArenesDuel()
		maj()
	end)

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(_: any)
			Vitrine.decalage = 0.12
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
	}
end

return Accueil
