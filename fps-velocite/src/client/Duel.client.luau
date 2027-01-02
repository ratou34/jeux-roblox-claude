--!strict
-- ⚔️ LE DUEL À L'ÉCRAN : recherche et invitations, présentation des équipes, score des manches,
-- caméra sur le coéquipier quand on est éliminé, et l'écran de fin (trophées, Éclats, REJOUER).
-- L'état du duel est écrit par le serveur dans ReplicatedStorage.Duels.<Duel_n> (voir server/Duels.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local PassSaison = require(ReplicatedStorage.Shared.PassSaison)
local Rangs = require(ReplicatedStorage.Shared.Rangs)
local StylesBots = require(ReplicatedStorage.Shared.StylesBots)
local Titres = require(ReplicatedStorage.Shared.Titres)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Client = script.Parent
local CartesUI = require(Client.CartesUI)
local ActionFinale = require(Client.ActionFinale)
local AmiRoblox = require(Client.Invitation)
local Conseils = require(Client.Conseils)
local DuelLocal = require(Client.DuelLocal)
local Eclairage = require(Client.Eclairage)
local Entrees = require(Client.Entrees)
local Etat = require(Client.Etat)
local ForgeLocal = require(Client.ForgeLocal)
local Icones = require(Client.Icones)
local Manette = require(Client.Manette)
local Nouveautes = require(Client.Nouveautes)
local ProfilLocal = require(Client.ProfilLocal)
local RangUI = require(Client.RangUI)
local Scores = require(Client.Scores)
local Survol = require(Client.Survol)
local UI = require(Client.UI)
local Vignettes = require(Client.Vignettes)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local MILIEU = Vector2.new(0.5, 0.5)
local CENTRE, DROITE = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local BLEU, ROUGE = UI.ACCENT, Color3.fromRGB(196, 48, 38)

local duel: Configuration? = nil -- le duel en cours

local function lire(nom: string): any
	return if duel then duel:GetAttribute(nom) else nil
end
local function monEquipe(): number
	return if joueur:GetAttribute("Equipe") == 2 then 2 else 1
end
local function score(moi: boolean): number
	local e = monEquipe()
	return tonumber(lire("Score" .. (if moi then e else 3 - e))) or 0
end
local function trophees(c: Instance): number
	return tonumber(c:GetAttribute("Trophees")) or 0
end

-- Les participants : moi d'abord, puis mon équipe ; en face, les autres
local function equipes(): ({ Instance }, { Instance })
	local nous: { Instance }, eux: { Instance } = {}, {}
	if duel then
		for _, c in Combattants.dans(duel.Name) do
			table.insert(if c:GetAttribute("Equipe") == monEquipe() then nous else eux, c)
		end
	end
	local function ordre(a: Instance, b: Instance): boolean
		if a == joueur or b == joueur then
			return a == joueur
		end
		return Combattants.nom(a) < Combattants.nom(b)
	end
	table.sort(nous, ordre)
	table.sort(eux, ordre)
	return nous, eux
end

local function enVie(c: Instance): boolean
	local perso = Combattants.personnage(c)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

--------------------------------------------------------------------------------
-- Pendant le duel : le score des manches, en haut au centre
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("DuelHookshot", 3)
gui.Enabled = false

local haut = UI.boite({ Size = UDim2.fromOffset(330, 90), Position = UDim2.new(0.5, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0) }, racine)
local milieu = UI.cadre({ Size = UDim2.fromOffset(150, 60), Position = UDim2.fromOffset(90, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1 }, haut)
local chrono = UI.texte({ Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 1), TextSize = 32, TextXAlignment = CENTRE }, milieu)
local mancheTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 37), TextSize = 16, Font = UI.TEXTE, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, milieu)
-- la règle de la Folie du jour, sous le score
local regleTexte = UI.ombre(UI.texte({ Size = UDim2.fromOffset(330, 22), Position = UDim2.fromOffset(0, 78), Text = "", TextSize = 18, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE }, haut))

-- combien de personnes regardent ce duel depuis le menu : un œil et un nombre, seulement s'il y en a
local public = UI.cadre({ Name = "Public", Size = UDim2.fromOffset(64, 26), Position = UDim2.fromOffset(165, 80), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, Visible = false }, haut)
UI.arrondi(public)
Icones.creer(public, "oeil", 18, UI.JAUNE, { Position = UDim2.fromOffset(9, 4) })
local publicTexte = UI.texte({ Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(32, 0), TextSize = 18 }, public)
local function majPublic(regle: boolean)
	local id, n = joueur:GetAttribute("Duel"), 0
	for _, j in Players:GetPlayers() do
		if id and j:GetAttribute("Regarde") == id then
			n += 1
		end
	end
	public.Visible = n > 0
	publicTexte.Text = tostring(n)
	public.Position = UDim2.fromOffset(165, if regle then 104 else 80)
end

type Camp = { score: TextLabel, pions: { Frame }, portraits: { { boite: Frame, portrait: Scores.Portrait, vie: UI.Jauge } }, couleur: Color3 }
local MANCHES = 5
local function camp(gauche: boolean): Camp
	local couleur = if gauche then BLEU else ROUGE
	local carre = UI.cadre({ Size = UDim2.fromOffset(90, 60), Position = UDim2.fromOffset(if gauche then 0 else 240, 0), BackgroundColor3 = couleur }, haut)
	local c: Camp = { score = UI.texte({ Size = UDim2.fromScale(1, 1), Font = UI.TITRE, TextSize = 50, TextXAlignment = CENTRE }, carre), pions = {}, portraits = {}, couleur = couleur }
	-- une barre par manche à gagner ; elles se remplissent vers le centre
	for i = 1, MANCHES do
		local x = if gauche then 90 + 72 - i * 15 else 240 - 72 + 3 + (i - 1) * 15
		c.pions[i] = UI.cadre({ Size = UDim2.fromOffset(12, 8), Position = UDim2.fromOffset(x, 66), BackgroundColor3 = UI.CLAIR }, haut)
	end
	for i = 1, 2 do
		local x = if gauche then -(i * 68) else 330 + (i - 1) * 68 + 8
		local boite = UI.boite({ Size = UDim2.fromOffset(60, 72), Position = UDim2.fromOffset(x, 0), Visible = false }, haut)
		c.portraits[i] = { boite = boite, portrait = Scores.portrait(60, UDim2.new(), boite), vie = UI.jauge(UDim2.fromOffset(60, 5), UDim2.fromOffset(0, 62), boite, if gauche then UI.BLEU else UI.ROUGE) }
	end
	return c
end
local campNous, campEux = camp(true), camp(false)
local voile = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.ROUGE, BackgroundTransparency = 1, ZIndex = 0 }, racine) -- mort subite

local function majCamp(c: Camp, points: number, liste: { Instance })
	c.score.Text = tostring(points)
	local but = tonumber(lire("Manches")) or MANCHES
	for i, p in c.pions do
		p.Visible = i <= but
		p.BackgroundColor3 = if i <= points then c.couleur:Lerp(UI.BLANC, 0.25) else UI.CLAIR
	end
	for i, p in c.portraits do
		local qui: Instance? = liste[i]
		p.boite.Visible = qui ~= nil
		if qui then
			local perso = Combattants.personnage(qui)
			local hum = perso and perso:FindFirstChildOfClass("Humanoid")
			p.portrait.montrer(qui, enVie(qui))
			-- on ne donne pas la vie des adversaires : seulement celle de son camp
			p.vie:regler(if hum and enVie(qui) then (if c == campNous then hum.Health / math.max(1, hum.MaxHealth) else 1) else 0)
		end
	end
end

--------------------------------------------------------------------------------
-- La présentation : les deux équipes face à face
--------------------------------------------------------------------------------

local presentation = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20 }, racine)
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.6, ZIndex = 20 }, presentation)
local titreCarte = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromScale(0, 0.14), Font = UI.TITRE, TextSize = 72, TextXAlignment = CENTRE, ZIndex = 22 }, presentation))
local titreMode = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0, 0, 0.14, 76), Font = UI.TEXTE, TextSize = 24, TextXAlignment = CENTRE, ZIndex = 22 }, presentation))
-- les premiers duels : le cadeau qui l'attend à la fin de celui-ci
local cadeauPresente = UI.cadre({ Size = UDim2.fromOffset(560, 48), Position = UDim2.new(0.5, 0, 0.36, 326), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.1, Visible = false, ZIndex = 22 }, presentation)
UI.arrondi(cadeauPresente)
UI.contour(cadeauPresente, UI.JAUNE, 0.3, 2)
local cadeauTexte = UI.riche({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 22, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE, Icone = "cadeau", ZIndex = 23 }, cadeauPresente)
local bandes: { Frame } = {}
for i, couleur in { BLEU, ROUGE } do
	bandes[i] = UI.cadre({ Size = UDim2.new(0.5, 0, 0, 300), Position = UDim2.fromScale(if i == 1 then 0 else 0.5, 0.36), BackgroundColor3 = couleur, BackgroundTransparency = 0.12, ZIndex = 21 }, presentation)
	UI.degrade(bandes[i], Color3.fromRGB(176, 178, 188), UI.BLANC, if i == 1 then 0 else 180) -- (plus sombre vers les bords de l'écran)
end
local versus = UI.cadre({ Size = UDim2.fromOffset(120, 120), Position = UDim2.new(0.5, 0, 0.36, 150), AnchorPoint = MILIEU, Rotation = 45, BackgroundColor3 = UI.FOND, ZIndex = 24 }, presentation)
UI.texte({ Size = UDim2.fromScale(1, 1), Rotation = -45, Text = "VS", Font = UI.TITRE, TextSize = 62, TextXAlignment = CENTRE, ZIndex = 25 }, versus)

-- L'arme qu'il va jouer : celle imposée, sinon celle qui a le plus beau skin
local function plusBelleArme(c: Instance): (string, string, Economie.Rarete?)
	local arme, skin, rarete = Armes.ORDRE[1], "", nil :: Economie.Rarete?
	local imposee = if lire("Surprise") then nil else lire("Arme")
	for _, nom in Armes.ORDRE do
		if not Armes.liste[tostring(imposee)] or nom == imposee then
			local id = Assembleur.skinValide(c:GetAttribute("Skin_" .. nom))
			local objet = Economie.objet(`skin:{nom}:{id}`)
			local r = if objet then Economie.rarete(objet.rarete) else nil
			if skin == "" or (r and (not rarete or r.ordre > rarete.ordre)) then
				arme, skin, rarete = nom, id, r
			end
		end
	end
	return arme, skin, rarete
end

-- En 1V1, sur ordinateur : le combattant en grand, en 3D, arme en main et tourné vers l'autre ; il dépasse du bandeau.
-- Renvoie faux s'il n'est pas encore là : on garde alors la carte simple.
local function combattantEnGrand(bande: Frame, c: Instance, gauche: boolean): boolean
	local perso = Combattants.personnage(c)
	local copie = if perso and perso:FindFirstChild("ArmeVisible") then Vignettes.figer(perso) else nil
	if not copie then
		return false
	end
	local place = UI.boite({ Name = "Combattant", Size = UDim2.fromOffset(700, 390), Position = UDim2.new(if gauche then 1 else 0, if gauche then 80 else -88, 1, 0), AnchorPoint = Vector2.new(if gauche then 1 else 0, 1), ClipsDescendants = true, ZIndex = 22 }, bande)
	-- (la vue descend un peu sous le bandeau, qui la coupe : elle garde ainsi de la place pour les chapeaux)
	local vue = UI.boite({ Size = UDim2.new(1, 0, 0, 420), ZIndex = 22 }, place)
	if not Vignettes.heros(vue, copie, if gauche then BLEU else ROUGE, not gauche, 22, 27.3) then
		place:Destroy()
		copie:Destroy()
		return false
	end
	local cote = if gauche then 0 else 1
	local boite = UI.boite({ Size = UDim2.fromOffset(360, 300), Position = UDim2.new(cote, if gauche then 48 else -48, 0, 0), AnchorPoint = Vector2.new(cote, 0), ZIndex = 23 }, bande)
	local alignement = if gauche then Enum.TextXAlignment.Left else DROITE
	local y = 40
	local function ligne(texte: string, h: number, taille: number, couleur: Color3)
		UI.texte({ Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y), Text = texte, TextSize = taille, TextColor3 = couleur, TextXAlignment = alignement, TextWrapped = h > 40 and taille < 30, TextYAlignment = if h > 40 and taille < 30 then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 23 }, boite)
		y += h
	end
	ligne(Combattants.nom(c), 52, 48, if c:GetAttribute("VIP") then UI.JAUNE else UI.BLANC)
	local titre = Titres.titre(c:GetAttribute("Titre"))
	if c:GetAttribute("Createur") then
		ligne("Créateur du jeu", 28, 21, UI.JAUNE)
	elseif titre then
		ligne(titre.nom, 28, 21, Titres.couleur(titre))
	end
	y += 8
	local blason = RangUI.blason(boite, 40, { Position = UDim2.new(cote, 0, 0, y), AnchorPoint = Vector2.new(cote, 0), ZIndex = 23 })
	blason:montrer(trophees(c))
	UI.texte({ Size = UDim2.new(1, -52, 0, 40), Position = UDim2.fromOffset(if gauche then 52 else 0, y), Text = `{Rangs.de(trophees(c)).nom}  {trophees(c)} trophées`, Font = UI.TEXTE, TextSize = 21, TextXAlignment = alignement, ZIndex = 23 }, boite)
	y += 50
	local arme, idSkin, rarete = plusBelleArme(c)
	ligne(if rarete then Assembleur.skin(idSkin).nom else Armes.liste[arme].affichage, 30, 23, if rarete then rarete.couleur:Lerp(UI.BLANC, 0.55) else UI.BLANC)
	local serie = tonumber(c:GetAttribute("SerieDuels")) or 0
	local style = StylesBots.de(c:GetAttribute("Style"))
	if serie >= 2 then
		ligne(`{serie} victoires d'affilée`, 28, 19, UI.JAUNE)
	elseif style then
		ligne(`{style.nom}. {style.conseil}`, 50, 19, UI.JAUNE)
	end
	return true
end

local function carteJoueur(bande: Frame, c: Instance, gauche: boolean, i: number, total: number)
	if total == 1 and not UI.telephone() and not UI.etroit() and combattantEnGrand(bande, c, gauche) then
		return
	end
	local h = if total == 1 then 150 else 132
	local y = 150 - total * h / 2 + (i - 1) * h
	local boite = UI.boite({ Size = UDim2.fromOffset(500, h), Position = UDim2.new(if gauche then 1 else 0, if gauche then -110 else 110, 0, y), AnchorPoint = Vector2.new(if gauche then 1 else 0, 0), ZIndex = 22 }, bande)
	local taille = if total == 1 then 120 else 92
	local cote = if gauche then 1 else 0
	local alignement = if gauche then DROITE else Enum.TextXAlignment.Left
	local p = Scores.portrait(taille, UDim2.new(cote, 0, 0.5, 0), boite)
	p.cadre.AnchorPoint = Vector2.new(cote, 0.5)
	for _, d in p.cadre:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex += 22
		end
	end
	p.cadre.ZIndex = 22
	p.montrer(c, true)
	-- un bot : son vrai buste en 3D, avec son armure (un joueur a déjà la photo de son personnage)
	local corps = if Combattants.estBot(c) then Combattants.personnage(c) else nil
	if corps and Vignettes.buste(p.cadre, corps, gauche, 24) then
		p.icone.cadre.Visible = false
	end
	local marge = taille + 24
	local titre = Titres.titre(c:GetAttribute("Titre"))
	local bas = 0 -- le titre se glisse entre le nom et le rang
	if c:GetAttribute("Createur") then
		bas = 8
		UI.texte({ Size = UDim2.new(1, -marge, 0, 24), Position = UDim2.new(0, if gauche then 0 else marge, 0.5, -17), Text = "Créateur du jeu", TextSize = 21, TextColor3 = UI.JAUNE, TextXAlignment = alignement, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 22 }, boite)
	elseif titre then
		bas = 8
		UI.texte({ Size = UDim2.new(1, -marge, 0, 24), Position = UDim2.new(0, if gauche then 0 else marge, 0.5, -17), Text = titre.nom, TextSize = 21, TextColor3 = Titres.couleur(titre), TextXAlignment = alignement, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 22 }, boite)
	end
	UI.texte({ Size = UDim2.new(1, -marge, 0, 48), Position = UDim2.new(0, if gauche then 0 else marge, 0.5, -46 - bas * 2), Text = Combattants.nom(c), TextColor3 = if c:GetAttribute("VIP") then UI.JAUNE else UI.BLANC, TextSize = if total == 1 then 46 else 36, TextXAlignment = alignement, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 22 }, boite)
	local rang = Rangs.de(trophees(c))
	local blason = RangUI.blason(boite, 40, { Position = UDim2.new(cote, if gauche then -marge + 4 else marge - 4, 0.5, 4 + bas - 2), AnchorPoint = Vector2.new(cote, 0), ZIndex = 22 })
	blason:montrer(trophees(c))
	UI.texte({ Size = UDim2.new(1, -marge - 46, 0, 26), Position = UDim2.new(0, if gauche then 0 else marge + 46, 0.5, 11 + bas - 2), Text = `{rang.nom}  {trophees(c)} trophées`, Font = UI.TEXTE, TextSize = 21, TextXAlignment = alignement, ZIndex = 22 }, boite)
	-- son arme et son skin, en 3D, tournés vers l'adversaire
	local arme, idSkin, rarete = plusBelleArme(c)
	local skin = Assembleur.skin(idSkin)
	local grande = total == 1
	local vitrine = UI.boite({ Size = if grande then UDim2.fromOffset(if UI.etroit() then 170 else 290, 180) else UDim2.fromOffset(if UI.etroit() then 170 else 220, 100), Position = UDim2.new(if gauche then 1 else 0, if gauche then -500 else 500, 0, y + h / 2 - (if grande then 110 else 62)), AnchorPoint = Vector2.new(if gauche then 1 else 0, 0), ZIndex = 21 }, bande)
	Vignettes.arme(vitrine, arme, skin.id, skin.neon, gauche)
	UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, if grande then 6 else -8), Text = if rarete then skin.nom else Armes.liste[arme].affichage, TextSize = if grande then 21 else 18, TextColor3 = if rarete then rarete.couleur:Lerp(UI.BLANC, 0.45) else UI.BLANC, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 22 }, vitrine)
	-- un bot : sa façon de jouer, et comment l'affronter
	local style = StylesBots.de(c:GetAttribute("Style"))
	if style then
		UI.texte({ Size = UDim2.new(1, -marge, 0, 24), Position = UDim2.new(0, if gauche then 0 else marge, 0.5, 40 + bas - 2), Text = if total == 1 then `{style.nom}. {style.conseil}` else style.nom, TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = alignement, ZIndex = 22 }, boite)
	end
	local serie = tonumber(c:GetAttribute("SerieDuels")) or 0
	if serie >= 2 then
		UI.texte({ Size = UDim2.new(1, -marge, 0, 24), Position = UDim2.new(0, if gauche then 0 else marge, 0.5, 40 + bas - 2), Text = `{serie} victoires d'affilée`, TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = alignement, ZIndex = 22 }, boite)
	end
end

local function armeImposee(): string?
	local a = Armes.liste[tostring(lire("Arme"))]
	return if a then a.affichage else nil
end

local function presenter()
	local d = duel
	if not d then
		return
	end
	local mode = Modes.duel[tostring(lire("Mode"))] or Modes.duel["1V1"]
	titreCarte.Text = UI.majuscules(tostring(lire("NomCarte")))
	local tour = Modes.COUPE.TOURS[lire("Coupe")]
	local folie = Folies.liste[tostring(lire("FolieJour"))]
	if folie then
		titreMode.Text = `Folie du jour, {folie.nom} : {string.lower(string.sub(folie.regle, 1, 1))}{string.sub(folie.regle, 2)}`
	else
		titreMode.Text = `{if tour then `La Coupe {mode.nom} : {string.lower(tour.nom)}` else mode.nom}, premier à {lire("Manches")} manches` .. (if lire("Surprise") then ", arme surprise à chaque manche" elseif armeImposee() then `, {armeImposee()} seulement` else "")
	end
	local fin = os.clock() + 2
	local nous, eux = equipes()
	local function armes(): boolean -- (en 1V1, on montre leur corps : il faut qu'ils aient leur arme en main)
		for _, c in { nous[1], eux[1] } do
			local perso = Combattants.personnage(c)
			if not perso or not perso:FindFirstChild("ArmeVisible") or (c:IsA("Player") and not c:HasAppearanceLoaded()) then
				return false -- (et ses habits)
			end
		end
		return true
	end
	while (#nous < mode.equipe or #eux < mode.equipe or (mode.equipe == 1 and os.clock() < fin - 0.8 and not armes())) and os.clock() < fin and duel == d do
		task.wait(0.05) -- les bots arrivent juste après
		nous, eux = equipes()
	end
	for i, liste in { nous, eux } do
		UI.vider(bandes[i])
		for k, c in liste do
			carteJoueur(bandes[i], c, i == 1, k, #liste)
		end
	end
	if duel ~= d or lire("Etat") ~= "Depart" then
		return
	end
	local cadeau = if tour then nil else ProfilLocal.cadeauDebut() -- (pendant une Coupe, il attend le duel suivant)
	local arene = tostring(lire("Carte"))
	local aGagner = cadeau == nil and ProfilLocal.recu and ArenesDuel.liste[arene] ~= nil and (ProfilLocal.donnees.stats[ArenesDuel.stat(arene)] or 0) == 0
	-- (contre le créateur du jeu : le titre à gagner passe avant)
	local createur = false
	for _, c in Combattants.dans(d.Name) do
		if c ~= joueur and c:GetAttribute("Createur") == true and not Combattants.allies(c, joueur) then
			createur = (ProfilLocal.donnees.stats.bat_createur or 0) == 0
		end
	end
	cadeauPresente.Visible = cadeau ~= nil or aGagner or createur
	if createur then
		cadeauTexte:texte("Bats le créateur : un titre exclusif à gagner")
	elseif cadeau then
		cadeauTexte:texte(`À la fin de ce duel, gagné ou perdu : {cadeau}`)
	elseif aGagner then -- (le tour des arènes)
		cadeauTexte:texte(`Première victoire ici : +{Economie.TOUR.ECLATS} {Economie.SYMBOLE}`)
	end
	presentation.Visible = true
	local centre = lire("Centre")
	if typeof(centre) == "Vector3" then
		Survol.commencer(centre)
	end
	bandes[1].Position, bandes[2].Position = UDim2.fromScale(-0.5, 0.36), UDim2.fromScale(1, 0.36)
	versus.Size = UDim2.fromOffset(10, 10)
	UI.anim(bandes[1], 0.4, { Position = UDim2.fromScale(0, 0.36) }, Enum.EasingStyle.Quint)
	UI.anim(bandes[2], 0.4, { Position = UDim2.fromScale(0.5, 0.36) }, Enum.EasingStyle.Quint)
	UI.anim(versus, 0.45, { Size = UDim2.fromOffset(120, 120) }, Enum.EasingStyle.Back)
	Sons.jouer("serie", { groupe = "Interface", volume = 0.8, vitesse = 0.8 })
end

local function finirPresentation()
	if presentation.Visible then
		UI.anim(bandes[1], 0.25, { Position = UDim2.fromScale(-0.5, 0.36) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UI.anim(bandes[2], 0.25, { Position = UDim2.fromScale(1, 0.36) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.22)
		presentation.Visible = false
		for _, b in bandes do
			UI.vider(b) -- les armes en 3D ne servent plus
		end
	end
end

--------------------------------------------------------------------------------
-- Éliminé en 2V2 : on suit son coéquipier, de derrière
--------------------------------------------------------------------------------

local suivi: Instance? = nil
local bandeauSuivi = UI.ombre(UI.texte({ Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -90), TextSize = 24, TextXAlignment = CENTRE, Visible = false }, racine))

local function suivre(c: Instance?)
	if c == suivi then
		return
	end
	suivi = c
	bandeauSuivi.Visible = c ~= nil
	local perso = Combattants.personnage(c or joueur)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	if c and hum then
		bandeauSuivi.Text = `Tu regardes {Combattants.nom(c)}`
		joueur.CameraMode = Enum.CameraMode.Classic
		joueur.CameraMaxZoomDistance, joueur.CameraMinZoomDistance = 11, 11
		camera.CameraSubject = hum
	else
		joueur.CameraMinZoomDistance, joueur.CameraMaxZoomDistance = 0.5, 0.5
		joueur.CameraMode = Enum.CameraMode.LockFirstPerson
		if hum then
			camera.CameraSubject = hum
		end
	end
end

--------------------------------------------------------------------------------
-- La fin du duel
--------------------------------------------------------------------------------

local ecranFin, racineFin = UI.ecran("ResultatDuel", 20)
ecranFin.Enabled = false
UI.creer("TextButton", { Name = "LibereSouris", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true }, racineFin)
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND }, racineFin)
-- (le fond prend une teinte : celle de l'arène quand on gagne, du rouge quand on perd)
local teinteFin = UI.cadre({ Name = "Teinte", Size = UDim2.fromScale(1, 1) }, racineFin)
UI.creer("UIGradient", { Rotation = 28, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.5, 0.92), NumberSequenceKeypoint.new(1, 1) }) }, teinteFin)
local bande = UI.cadre({ Size = UDim2.new(0, 10, 1, 0), BackgroundColor3 = BLEU }, racineFin)
local finTitre = UI.texte({ Size = UDim2.fromOffset(900, 130), Position = UDim2.fromOffset(80, 70), Font = UI.TITRE, TextSize = 140 }, racineFin)
local finSous = UI.texte({ Size = UDim2.fromOffset(700, 30), Position = UDim2.fromOffset(86, 204), Font = UI.TEXTE, TextSize = 24, TextColor3 = UI.GRIS }, racineFin)
local finScore = UI.texte({ Size = UDim2.fromOffset(500, 150), Position = UDim2.new(1, -80, 0, 70), AnchorPoint = Vector2.new(1, 0), Font = UI.TITRE, TextSize = 150, TextXAlignment = DROITE, RichText = true }, racineFin)

-- le tableau de la Coupe : ses trois tours
local tableauCoupe = UI.boite({ Size = UDim2.fromOffset(480, 64), Position = UDim2.fromOffset(700, 128), Visible = false }, racineFin)
local tours: { { fond: Frame, nom: TextLabel, etat: Frame } } = {}
for i, t in Modes.COUPE.TOURS do
	local fond = UI.cadre({ Size = UDim2.fromOffset(152, 64), Position = UDim2.fromOffset((i - 1) * 164, 0), BackgroundColor3 = UI.CLAIR }, tableauCoupe)
	UI.arrondi(fond)
	if i > 1 then
		UI.cadre({ Size = UDim2.fromOffset(12, 3), Position = UDim2.new(0, -12, 0.5, -1), BackgroundColor3 = UI.CLAIR }, fond)
	end
	tours[i] = {
		fond = fond,
		nom = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 36), Text = t.court, TextSize = 17, TextXAlignment = CENTRE }, fond),
		etat = UI.boite({ Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0.5, -13, 0, 8) }, fond),
	}
end
local function montrerCoupe(c: any)
	tableauCoupe.Visible = c ~= nil
	if not c then
		return
	end
	for i, t in tours do
		local gagne = i < c.tour or (i == c.tour and (c.gagnee or c.suivant))
		local perdu = i == c.tour and not gagne
		local couleur = if gagne then UI.JAUNE elseif perdu then UI.ROUGE elseif i == c.suivant then UI.BLANC else UI.GRIS
		UI.vider(t.etat)
		Icones.creer(t.etat, if gagne then (if i == #tours then "victoire" else "coche") elseif perdu then "aucun" else "tir", 26, couleur)
		t.nom.TextColor3 = couleur
		t.fond.BackgroundTransparency = if i == c.suivant then 0 else 0.45
	end
end

-- à gauche : les trophées et les Éclats
local blocRang = UI.panneau({ Size = UDim2.new(0.42, -80, 0, 330), Position = UDim2.fromOffset(80, 290) }, racineFin)
local finBlason = RangUI.blason(blocRang, 130, { Position = UDim2.fromOffset(24, 30) })
local finRang = UI.texte({ Size = UDim2.new(1, -200, 0, 50), Position = UDim2.fromOffset(180, 36), Font = UI.TITRE, TextSize = 52 }, blocRang)
local finTrophees = UI.texte({ Size = UDim2.new(1, -200, 0, 30), Position = UDim2.fromOffset(180, 90), TextSize = 26, RichText = true }, blocRang)
local finJauge = UI.jauge(UDim2.new(1, -204, 0, 8), UDim2.fromOffset(180, 132), blocRang, UI.BLANC)
local finSuivant = UI.texte({ Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(180, 148), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, blocRang)
UI.filet(UDim2.fromOffset(24, 198), UDim2.new(1, -48, 0, 1), blocRang)
local finEclats = UI.riche({ Size = UDim2.new(1, -48, 0, 60), Position = UDim2.fromOffset(24, 212), TextSize = 52, TextColor3 = UI.JAUNE }, blocRang)
-- à droite des Éclats : ce que ce duel rapporte au pass de saison (un clic l'ouvre)
local finPass = UI.boite({ Name = "Pass", Size = UDim2.new(1, -284, 0, 70), Position = UDim2.fromOffset(260, 206), Visible = false }, blocRang)
local finPassTitre = UI.texte({ Size = UDim2.new(1, -80, 0, 24), Position = UDim2.fromOffset(0, 2), TextSize = 19 }, finPass)
local finPassGain = UI.texte({ Size = UDim2.fromOffset(80, 24), Position = UDim2.new(1, 0, 0, 2), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, finPass)
local finPassJauge = UI.jauge(UDim2.new(1, 0, 0, 6), UDim2.fromOffset(0, 32), finPass, UI.JAUNE)
local finPassSuite = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 44), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextTruncate = Enum.TextTruncate.AtEnd }, finPass)
local finSerie = UI.texte({ Size = UDim2.new(1, -48, 0, 26), Position = UDim2.fromOffset(24, 282), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS }, blocRang)
local finCadeaux: { UI.Riche } = {} -- un cadeau par ligne
for i = 1, 3 do
	finCadeaux[i] = UI.riche({ Size = UDim2.new(1, -48, 0, 30), Position = UDim2.fromOffset(24, 318 + (i - 1) * 36), TextSize = 24, TextColor3 = UI.JAUNE }, blocRang)
end

-- à droite : ce que chacun a fait
local tableau = UI.boite({ Size = UDim2.new(0.58, -120, 0, 330), Position = UDim2.new(0.42, 40, 0, 290) }, racineFin)
local COLONNES: { { any } } = { { "Élims", -360 }, { "Morts", -260 }, { "Dégâts", -150 }, { "Trophées", -20 } }
for _, c in COLONNES do
	UI.texte({ Size = UDim2.fromOffset(100, 24), Position = UDim2.new(1, c[2], 0, 0), AnchorPoint = Vector2.new(1, 0), Text = c[1], Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextXAlignment = DROITE }, tableau)
end
local lignes = UI.boite({ Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34) }, tableau)

-- dessous : sa visée, comparée à d'habitude
local blocVisee = UI.panneau({ Size = UDim2.new(0.58, -120, 0, 92), Position = UDim2.new(0.42, 40, 0, 634) }, racineFin)
local viseeValeurs: { TextLabel } = {}
for i, nom in { "Précision", "D'habitude", "Dans la tête" } do
	local c = UI.boite({ Size = UDim2.new(1 / 3, -24, 1, 0), Position = UDim2.new((i - 1) / 3, 24, 0, 0) }, blocVisee)
	UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 12), Text = nom, Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS }, c)
	viseeValeurs[i] = UI.texte({ Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 36), Font = UI.TITRE, TextSize = 40, RichText = true }, c)
end

local function montrerVisee(v: any)
	local tirs, touches = tonumber(v and v.tirs) or 0, tonumber(v and v.touches) or 0
	blocVisee.Visible = tirs > 0
	if tirs == 0 then
		return
	end
	local function pourcent(x: number): number
		return math.floor(x * 100 + 0.5)
	end
	local moyenne = tonumber(v.moyenne)
	local ecart = if moyenne then pourcent(touches / tirs) - pourcent(moyenne) else 0
	viseeValeurs[1].Text = `{pourcent(touches / tirs)} %` .. (if ecart ~= 0 then `  <font size="24" color="{if ecart > 0 then "#5CC484" else "#9EA2A9"}">{if ecart > 0 then "+" else ""}{ecart}</font>` else "")
	viseeValeurs[3].Text = if touches > 0 then `{pourcent((tonumber(v.tetes) or 0) / touches)} %` else "—"
	viseeValeurs[2].Text = if moyenne then `{pourcent(moyenne)} %` else "—"
end

-- dessous encore : la forge (choisir le skin à retrouver demain, ou voir où il en est)
local blocForge = UI.panneau({ Name = "Forge", Size = UDim2.new(0.58, -120, 0, 118), Visible = false }, racineFin)
local forgeTitre = UI.texte({ Size = UDim2.fromOffset(190, 28), Position = UDim2.fromOffset(18, 14), TextSize = 22 }, blocForge)
local forgeSous = UI.texte({ Size = UDim2.fromOffset(180, 64), Position = UDim2.fromOffset(18, 44), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, blocForge)
local forgePlace = UI.boite({ Size = UDim2.new(1, -218, 1, -16), Position = UDim2.fromOffset(210, 8) }, blocForge)
local forgeMontree = ""
local function majForge()
	local etat, objet = ForgeLocal.etat()
	local choix: { Economie.Objet } = if etat == "libre" then ForgeLocal.choix() else {}
	local montree = etat .. (if objet then objet.id else "") .. (if choix[1] then choix[1].id else "")
	if montree == forgeMontree and #forgePlace:GetChildren() > 0 then
		if objet and etat == "travaille" then
			forgeSous.Text = ForgeLocal.attente()
		end
		return
	end
	forgeMontree = montree
	UI.vider(forgePlace)
	forgeTitre.Text = if objet then objet.nom else "CHOISIS TON SKIN"
	forgeTitre.TextColor3 = if etat == "travaille" then UI.BLANC else UI.JAUNE
	forgeSous.Text = if etat == "prete" then "Il est prêt ! Passe au menu pour le prendre." elseif objet then ForgeLocal.attente() else ForgeLocal.regle()
	for i, o in choix do
		local c = UI.cadre({ Size = UDim2.new(1 / #choix, -8, 1, 0), Position = UDim2.fromScale((i - 1) / #choix, 0), BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, forgePlace)
		UI.arrondi(c)
		Vignettes.image(UI.boite({ Size = UDim2.new(1, -8, 1, -28), Position = UDim2.fromOffset(4, 2) }, c), o)
		UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = Economie.rarete(o.rarete).couleur }, c)
		UI.texte({ Size = UDim2.new(1, -12, 0, 22), Position = UDim2.new(0, 6, 1, -28), Text = o.nom, TextSize = 16, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, c)
		UI.zone(c, function()
			local r = ForgeLocal.commander(o)
			if r.ok then
				Sons.jouer("serie", { groupe = "Interface" })
			else
				forgeSous.Text = r.message or "Le serveur ne répond pas, réessaie."
			end
		end, function(oui: boolean)
			c.BackgroundColor3 = if oui then UI.LIGNE else UI.CLAIR
		end)
	end
	if objet then
		Vignettes.image(UI.boite({ Size = UDim2.new(0.5, 0, 1, 0) }, forgePlace), objet)
		-- et demain, il n'y a pas que lui
		local _, cadeau = ForgeLocal.cadeau(if ProfilLocal.donnees.cadeauDispo then 1 else 0)
		UI.texte({ Size = UDim2.new(0.5, -16, 0, 22), Position = UDim2.new(0.5, 16, 0, 22), Text = "Et demain, ton cadeau", Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, forgePlace)
		UI.riche({ Size = UDim2.new(0.5, -16, 0, 26), Position = UDim2.new(0.5, 16, 0, 48), Text = ForgeLocal.texteCadeau(cadeau), TextSize = 18, TextColor3 = UI.JAUNE }, forgePlace)
	end
end
ProfilLocal.surChangement(function()
	if blocForge.Visible then
		majForge()
	end
end)

local function fermerFin()
	Etat.resultatOuvert = false
	ecranFin.Enabled = false
	Etat.menuOuvert = Etat.pageOuverte or Etat.bilanOuvert
end
-- Un bouton de l'écran de fin : il reste devant jusqu'à ce que le joueur soit sorti de l'arène, on ne la revoit jamais vide
local enSortie = false
local function quitterFin(ensuite: (() -> ())?)
	if enSortie then
		return
	end
	enSortie = true
	DuelLocal.sortir(2)
	enSortie = false
	fermerFin()
	if ensuite then
		ensuite()
	end
end
local revancheTexte = UI.texte({ Size = UDim2.new(1, -160, 0, 30), Position = UDim2.new(0, 82, 1, -192), TextSize = 24, TextColor3 = UI.JAUNE }, racineFin)
local revancheOfferte = false
local revanche: UI.Bouton
revanche = UI.bouton("REVANCHE", UDim2.fromOffset(340, 80), UDim2.new(0, 80, 1, -150), racineFin, { plein = true, taille = 36, icone = "tir", clic = function()
	revanche:actif(false)
	revanche:texte("EN ATTENTE…")
	Remotes.Duel:FireServer("revanche")
end })
local finCoupe = false -- le duel qui vient de finir était un tour de la Coupe
local rejouer = UI.bouton("REJOUER", UDim2.fromOffset(340, 80), UDim2.new(0, 80, 1, -150), racineFin, { plein = true, taille = 36, icone = "recharge", clic = function()
	quitterFin(function()
		if finCoupe then
			DuelLocal.coupe(DuelLocal.dernier)
		else
			DuelLocal.chercher(DuelLocal.dernier)
		end
	end)
end })
local retourMenu = UI.bouton("MENU", UDim2.fromOffset(220, 80), UDim2.new(0, 436, 1, -150), racineFin, { taille = 28, icone = "menu", clic = function()
	if revancheOfferte then
		revancheOfferte = false
		Remotes.Duel:FireServer("revanche", false)
	end
	Remotes.Duel:FireServer("menu") -- (pour savoir où les nouveaux s'arrêtent : server/Mesures.luau)
	quitterFin()
end })

local enchaine, enchaineA = 0, 0 -- le duel suivant qui part tout seul : le numéro de l'attente en cours, et quand elle a (re)commencé
-- seul sur le serveur, contre des bots : c'est le moment de proposer un vrai adversaire
local inviter = UI.bouton("INVITER UN AMI", UDim2.fromOffset(300, 80), UDim2.new(0, 672, 1, -150), racineFin, { taille = 24, icone = "profil", clic = function()
	enchaine += 1 -- (la fenêtre de Roblox est devant : le duel suivant n'attend plus)
	AmiRoblox.ouvrir()
end })

-- il vient de recevoir un coffre (ses premiers duels) : l'ouvrir tout de suite, à la place d'inviter un ami
UI.zone(finPass, function()
	quitterFin(function()
		local f = Etat.commandes.Pass
		if f and not DuelLocal.enDuel() then
			f(true)
		end
	end)
end)
local function montrerPass(p: any)
	local avant, apres = tonumber(p and p.avant), tonumber(p and p.apres)
	finPass.Visible = avant ~= nil and apres ~= nil
	if not avant or not apres then
		return
	end
	local niveauAvant, dansAvant, pourAvant = PassSaison.niveau(avant)
	local niveau, dans, pour = PassSaison.niveau(apres)
	finPassTitre.Text = `PASS, niveau {niveau}`
	finPassGain.Text = `+{apres - avant}`
	finPassJauge:regler(if niveau == niveauAvant then dansAvant / pourAvant else 0)
	finPassJauge:regler(dans / pour, 1.3)
	local d = ProfilLocal.donnees.pass
	local n, cadeau = PassSaison.prochaine(d, niveau)
	local quoi = if cadeau then PassSaison.texte(cadeau) else nil
	finPassSuite.TextColor3 = if niveau > niveauAvant then UI.JAUNE else UI.GRIS
	finPassSuite.Text = if niveau > niveauAvant and PassSaison.aPrendre({ numero = d.numero, points = apres, gratuit = d.gratuit, payant = d.payant, premium = d.premium }) > 0 then "Niveau gagné : ta récompense t'attend"
		elseif n and quoi then `Niveau {n} : {quoi}`
		else ""
end

-- en haut, au milieu : le vainqueur en 3D avec son arme, toi ou celui qui t'a battu (pas sur téléphone, où la place manque)
local blocHeros = UI.boite({ Name = "Heros", Size = UDim2.fromOffset(680, 290), Position = UDim2.new(0.5, 90, 0, 0), AnchorPoint = Vector2.new(0.5, 0), Visible = false }, racineFin)
local heros: Model? = nil
local herosCouleur = UI.ACCENT -- celle de l'arène où il a gagné
local function montrerHeros(oui: boolean)
	UI.vider(blocHeros)
	local copie = heros
	heros = nil
	blocHeros.Visible = false
	if not copie then
		return
	elseif not oui then
		copie:Destroy()
		return
	end
	local halo = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = herosCouleur }, blocHeros)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, halo)
	blocHeros.Visible = Vignettes.heros(blocHeros, copie, herosCouleur)
	-- il est coupé net par un fin trait, qui s'efface aux deux bouts
	local trait = UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = herosCouleur, ZIndex = 3 }, blocHeros)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, trait)
end

local coffreGagne: string? = nil
local ouvrirCoffre = UI.bouton("OUVRIR MON COFFRE", UDim2.fromOffset(300, 80), UDim2.new(0, 672, 1, -150), racineFin, { taille = 24, icone = "coffres", clic = function()
	quitterFin(function()
		local f = Etat.commandes.Coffres
		if f and not DuelLocal.enDuel() then
			Etat.coffreOffert = coffreGagne
			f(true)
		end
	end)
end })

-- en bas à droite : dire quelque chose de gentil ; la phrase s'affiche sous le nom, chez tout le monde
local boutonsPhrases: { UI.Bouton } = {}
for i, phrase in Modes.PHRASES do
	local x, y = (i - 1) % 2, (i - 1) // 2
	boutonsPhrases[i] = UI.bouton(phrase, UDim2.fromOffset(196, 52), UDim2.new(1, -480 + x * 204, 1, -182 + y * 60), racineFin, { taille = 19, clic = function()
		Remotes.Duel:FireServer("dire", i)
		for _, b in boutonsPhrases do
			b:actif(false)
		end
		task.delay(1.6, function()
			for _, b in boutonsPhrases do
				b:actif(true)
			end
		end)
	end })
end
type Bulle = { nom: TextLabel, phrase: TextLabel, jeton: number }
local bulles: { [number]: Bulle } = {} -- une par ligne du tableau
local function montrerPhrase(ligne: any, numero: any)
	local b = bulles[ligne]
	local texte = Modes.PHRASES[numero]
	if not b or not texte or not ecranFin.Enabled then
		return
	end
	b.jeton += 1
	local jeton = b.jeton
	b.phrase.Text = texte
	b.phrase.Visible = true
	b.nom.Size = UDim2.new(1, -520, 0, 32)
	Sons.jouer("menu_clic", { groupe = "Interface" })
	task.delay(5, function()
		if b.jeton == jeton then
			b.phrase.Visible = false
			b.nom.Size = UDim2.new(1, -520, 1, 0)
		end
	end)
end

-- Les premiers duels ont chacun leur cadeau (Economie.DEBUTS). On en montre trois : ceux qu'on vient d'avoir, et la suite
local blocDebuts = UI.boite({ Size = UDim2.fromOffset(592, 64), Position = UDim2.new(0, 80, 1, -230), Visible = false }, racineFin)
type Etape = { fond: Frame, contour: UIStroke, etat: Frame, titre: TextLabel, cadeau: UI.Riche }
local etapes: { Etape } = {}
local ETAPES = 3 -- cases à l'écran
local function nomCadeau(n: number): string
	local cadeau = Economie.DEBUTS[n]
	local coffre = Economie.coffre(cadeau.coffre or "")
	return if coffre then coffre.nom else `+{cadeau.eclats} {Economie.SYMBOLE}`
end
for i = 1, ETAPES do
	local fond = UI.cadre({ Size = UDim2.fromOffset(190, 64), Position = UDim2.fromOffset((i - 1) * 201, 0), BackgroundColor3 = UI.PANNEAU }, blocDebuts)
	UI.arrondi(fond)
	etapes[i] = {
		fond = fond, contour = UI.contour(fond, UI.JAUNE, 1, 2),
		etat = UI.boite({ Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(12, 19) }, fond),
		titre = UI.texte({ Size = UDim2.new(1, -50, 0, 20), Position = UDim2.fromOffset(48, 10), Text = `Duel {i}`, Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS }, fond),
		cadeau = UI.riche({ Size = UDim2.new(1, -50, 0, 24), Position = UDim2.fromOffset(48, 31), Text = nomCadeau(i), TextSize = 16 }, fond),
	}
end
local function montrerDebuts(n: number?)
	blocDebuts.Visible = n ~= nil
	if not n then
		return
	end
	local premiere = math.clamp(n - 1, 1, #Economie.DEBUTS - ETAPES + 1)
	for place, e in etapes do
		local i = premiere + place - 1
		local eu, suivant = i <= n, i == n + 1
		e.titre.Text = `Duel {i}`
		e.cadeau:texte(nomCadeau(i))
		UI.vider(e.etat)
		Icones.creer(e.etat, if eu then "coche" else "cadeau", 26, if eu then UI.VERT elseif suivant then UI.JAUNE else UI.GRIS)
		e.fond.BackgroundTransparency = if i > n + 1 then 0.45 else 0
		e.contour.Transparency = if suivant then 0.2 else 1
		e.cadeau:couleur(if i > n + 1 then UI.GRIS elseif suivant then UI.JAUNE else UI.BLANC)
	end
end

-- Après son tout premier duel, un écran à part : ses cadeaux et le skin qui l'attend demain, un gros bouton, et rien d'autre à lire.
-- (3 joueurs sur 10 s'arrêtaient là : l'écran complet montre dix choses d'un coup ; il le voit dès le deuxième duel)
local blocSuite = UI.boite({ Name = "Suite", Size = UDim2.new(1, -160, 0, 330), Position = UDim2.fromOffset(80, 300), Visible = false }, racineFin)
local function montrerSuite(oui: boolean, victoire: boolean)
	blocSuite.Visible = oui
	UI.vider(blocSuite)
	blocRang.Visible, tableau.Visible = not oui, not oui
	for _, b in boutonsPhrases do
		b.objet.Visible = not oui
	end
	if not oui then
		return
	end
	blocVisee.Visible, blocForge.Visible, blocDebuts.Visible = false, false, false
	inviter.objet.Visible, ouvrirCoffre.objet.Visible = false, false
	local petit = UI.telephone()
	blocSuite.Position = UDim2.fromOffset(80, if petit then 212 else 300)
	blocSuite.Size = UDim2.new(1, -160, 0, if petit then 400 else 350)
	if not victoire then
		finSous.Text = "Ton cadeau est à toi quand même"
	end
	local prevu = ForgeLocal.prevu() -- (la forge a commencé toute seule : un skin à lui demain)
	local cases = if prevu then 4 else 3
	local function case(i: number, titre: string, icone: string, couleur: Color3, fort: boolean, nom: string, dessous: string): Frame
		local fond = UI.cadre({ Size = UDim2.new(1 / cases, -16, 1, 0), Position = UDim2.new((i - 1) / cases, (i - 1) * 16 / (cases - 1), 0, 0), BackgroundColor3 = if fort then UI.CLAIR else UI.PANNEAU, BackgroundTransparency = if fort then 0 else 0.25 }, blocSuite)
		UI.arrondi(fond)
		if fort then
			UI.contour(fond, couleur, 0, 3)
			UI.fondu(UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur, ZIndex = 0 }, fond), 1, 0.8, 90)
		end
		UI.texte({ Size = UDim2.new(1, -40, 0, 36), Position = UDim2.fromOffset(20, 16), Text = titre, TextSize = 30, TextColor3 = if fort then UI.BLANC else UI.GRIS }, fond)
		Icones.creer(fond, icone, 34, couleur, { Position = UDim2.new(1, -20, 0, 18), AnchorPoint = Vector2.new(1, 0) })
		UI.texte({ Size = UDim2.new(1, -24, 0, 36), Position = UDim2.new(0, 12, 1, -94), Text = nom, TextSize = 28, TextColor3 = if fort then couleur:Lerp(UI.BLANC, 0.25) else UI.BLANC, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, fond)
		UI.texte({ Size = UDim2.new(1, -24, 0, 28), Position = UDim2.new(0, 12, 1, -52), Text = dessous, Font = UI.TEXTE, TextSize = 21, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, fond)
		return UI.boite({ Size = UDim2.new(1, -40, 1, -164), Position = UDim2.fromOffset(20, 58) }, fond)
	end
	for i = 1, 3 do
		local coffre = Economie.coffre(Economie.DEBUTS[i].coffre or "")
		local eu, prochain = i == 1, i == 2
		local image = case(i, `Duel {i}`, if eu then "coche" else "cadeau", if eu then UI.VERT elseif prochain then UI.JAUNE else UI.GRIS, prochain, if coffre then coffre.nom else "Cadeau reçu", if eu then "" else "Offert, gagné ou perdu")
		if coffre then
			Vignettes.coffre(image, coffre.id)
		else
			UI.riche({ Size = UDim2.fromScale(1, 1), Text = nomCadeau(i), TextSize = 64, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE }, image)
		end
	end
	if prevu then
		Vignettes.image(case(4, "Demain", "temps", UI.BLEU, true, prevu.nom, "Ton skin gratuit t'attendra"), prevu)
	end
	-- un seul gros bouton ; MENU est au milieu, loin des pouces
	local haut = rejouer.objet.Size.Y.Offset + 16
	rejouer.objet.Size, retourMenu.objet.Size = UDim2.fromOffset(620, haut), UDim2.fromOffset(220, haut)
	local bas = rejouer.objet.Position.Y.Offset - (if petit then 24 else 0)
	rejouer.objet.Position, retourMenu.objet.Position = UDim2.new(0, 80, 1, bas), UDim2.new(0, 80 + 620 + 16, 1, bas)
end

-- Pendant ces premiers duels, le suivant part tout seul au bout de quelques secondes. Après le tout premier, toucher l'écran n'y
-- change rien (celui qui tapotait sans arrêt attendait pour toujours). Après le deuxième, toucher redonne du temps pour lire,
-- mais pas plus de ENCHAINER_MAX en tout. Un bouton qui mène ailleurs l'arrête.
local ENCHAINER_PREMIER, ENCHAINER, ENCHAINER_COFFRE, ENCHAINER_MAX = 4, 7, 10, 14 -- (plus long quand un coffre attend d'être ouvert)
local function arreterEnchainement()
	enchaine += 1
end
UserInputService.InputBegan:Connect(function(e: InputObject)
	-- (la première seconde ne compte pas : il était encore en train de tirer)
	if ecranFin.Enabled and not blocSuite.Visible and e.UserInputType ~= Enum.UserInputType.Focus and os.clock() - enchaineA > 1 then
		enchaineA = os.clock()
	end
end)
local function enchainer()
	enchaine += 1
	local mienne = enchaine
	enchaineA = os.clock()
	local debut = enchaineA
	local duree = if blocSuite.Visible then ENCHAINER_PREMIER elseif ouvrirCoffre.objet.Visible then ENCHAINER_COFFRE else ENCHAINER
	while mienne == enchaine and ecranFin.Enabled do
		local reste = math.min(duree - (os.clock() - enchaineA), ENCHAINER_MAX - (os.clock() - debut))
		if reste <= 0 then
			quitterFin(function()
				DuelLocal.chercher("1V1")
			end)
			return
		end
		rejouer:texte(`DUEL SUIVANT  {math.ceil(reste)}`)
		task.wait(0.1)
	end
	if ecranFin.Enabled then
		rejouer:texte("DUEL SUIVANT")
	end
end

-- la revanche passe devant ; REJOUER cherche alors quelqu'un d'autre
local function placerBoutons(avecRevanche: boolean, mode: string)
	revancheOfferte = avecRevanche
	revancheTexte.Text = ""
	-- (téléphone) moins de hauteur : les blocs remontent, les boutons se serrent
	local petit = UI.telephone()
	local function y(normal: number, telephone: number): number
		return if petit then telephone else normal
	end
	finTitre.Position, finScore.Position = UDim2.fromOffset(80, y(70, 14)), UDim2.new(1, -80, 0, y(70, 6))
	finSous.Position, tableauCoupe.Position = UDim2.fromOffset(86, y(204, 144)), UDim2.fromOffset(700, y(128, 94))
	blocRang.Position, tableau.Position = UDim2.fromOffset(80, y(290, 186)), UDim2.new(0.42, 40, 0, y(290, 186))
	revancheTexte.Position = UDim2.new(0, 82, 1, -y(192, 132))
	local bas, haut = -y(150, 92), y(80, 72)
	local l1, l2, l3 = y(340, 300), y(340, if avecRevanche then 260 elseif UI.etroit() then 300 else 340), y(220, if UI.etroit() then 160 else 180)
	revanche.objet.Position, revanche.objet.Size = UDim2.new(0, 80, 1, bas), UDim2.fromOffset(l1, haut)
	rejouer.objet.Size, retourMenu.objet.Size = UDim2.fromOffset(l2, haut), UDim2.fromOffset(l3, haut)
	for i, b in boutonsPhrases do
		b.objet.Position = UDim2.new(1, -480 + (i - 1) % 2 * 204, 1, -y(182, 140) + (i - 1) // 2 * y(60, 64))
		b.objet.Size = UDim2.fromOffset(196, y(52, 56))
	end
	blocDebuts.Position = UDim2.new(0, 80, 1, -y(230, 164))
	revanche.objet.Visible = avecRevanche
	revanche:actif(true)
	revanche:texte("REVANCHE")
	rejouer.objet.Position = UDim2.new(0, if avecRevanche then 80 + l1 + 16 else 80, 1, bas)
	rejouer:couleur(if avecRevanche then UI.CLAIR else UI.ACCENT)
	rejouer:texte(if avecRevanche then "AUTRE DUEL" else `REJOUER EN {mode}`)
	retourMenu.objet.Position = UDim2.new(0, 80 + l2 + 16 + (if avecRevanche then l1 + 16 else 0), 1, bas)
	inviter.objet.Visible = not avecRevanche and AmiRoblox.possible and #Players:GetPlayers() == 1
	inviter.objet.Position, inviter.objet.Size = UDim2.new(0, 80 + l2 + l3 + 32, 1, bas), UDim2.fromOffset(y(300, if UI.etroit() then 250 else 270), haut)
end

Manette.ecran(20, function()
	return ecranFin.Enabled
end, function()
	return racineFin
end, function()
	return if revanche.objet.Visible then revanche.objet else rejouer.objet
end)

joueur:GetAttributeChangedSignal("Duel"):Connect(function()
	if joueur:GetAttribute("Duel") and ecranFin.Enabled then
		fermerFin() -- la revanche commence
	end
end)

local function montrerFin(r: any)
	local victoire = r.victoire == true
	bande.BackgroundColor3 = if victoire then BLEU else ROUGE
	teinteFin.BackgroundColor3 = if victoire then Etat.accentArene else ROUGE
	finTitre.Text = if victoire then "VICTOIRE" else "DÉFAITE"
	finTitre.TextColor3 = if victoire then UI.BLANC else UI.ROUGE
	local mode = Modes.duel[tostring(r.mode)] or Modes.duel["1V1"]
	finSous.Text = `{mode.nom}, {CartesUI.nom(tostring(r.carte))}` .. (if r.abandon then (if victoire then " : l'adversaire a quitté" else " : abandon") else "")
	finScore.Text = `{r.pour}<font color="#9EA2A9"> – </font>{r.contre}`
	placerBoutons(r.revanche == true, mode.nom)
	local folie = r.folie and Folies.liste[tostring(r.folie.id)]
	if folie then
		finSous.Text = `Folie du jour, {folie.nom}, {CartesUI.nom(tostring(r.carte))}`
	end
	local coupe = r.coupe
	finCoupe = coupe ~= nil
	montrerCoupe(coupe)
	montrerHeros(coupe == nil)
	if coupe then
		finSous.Text = `La Coupe {mode.nom}, {string.lower(Modes.COUPE.TOURS[coupe.tour].nom)}, {CartesUI.nom(tostring(r.carte))}`
		rejouer:texte(if coupe.suivant then Modes.COUPE.TOURS[coupe.suivant].court else "NOUVELLE COUPE")
		if coupe.gagnee then
			finTitre.Text = "CHAMPION"
			finTitre.TextColor3 = UI.JAUNE
		end
	end
	local debut = if coupe then nil else tonumber(r.debut)
	montrerDebuts(debut)
	local cadeauDebut = if debut then Economie.DEBUTS[debut] else nil
	ouvrirCoffre.objet.Visible = cadeauDebut ~= nil and cadeauDebut.coffre ~= nil and r.revanche ~= true
	coffreGagne = if cadeauDebut then cadeauDebut.coffre else nil
	if ouvrirCoffre.objet.Visible then
		ouvrirCoffre.objet.Position, ouvrirCoffre.objet.Size = inviter.objet.Position, inviter.objet.Size
		inviter.objet.Visible = false
	end
	montrerVisee(r.visee)
	montrerPass(r.pass)
	UI.vider(lignes)
	table.clear(bulles)
	local ordre: { any } = {}
	for i, l in r.lignes or {} do
		l.numero = i
		table.insert(ordre, l)
	end
	table.sort(ordre, function(a: any, b: any)
		if (a.equipe == r.equipe) ~= (b.equipe == r.equipe) then
			return a.equipe == r.equipe
		end
		return a.elims > b.elims
	end)
	blocVisee.Position = UDim2.new(0.42, 40, 0, tableau.Position.Y.Offset + 34 + #ordre * 62 + 18 + 14) -- juste sous le tableau
	-- (à quatre joueurs, il n'y a plus la place)
	blocForge.Position = blocVisee.Position + UDim2.fromOffset(0, 102)
	blocForge.Visible = #ordre <= 2 and coupe == nil and ForgeLocal.etat() ~= "rien"
	if blocForge.Visible then
		majForge()
	end
	for i, l in ordre do
		local allie = l.equipe == r.equipe
		local h = 62
		local ligne = UI.cadre({ Size = UDim2.new(1, 0, 0, h - 6), Position = UDim2.fromOffset(0, (i - 1) * h + (if allie then 0 else 18)), BackgroundColor3 = if l.ref == joueur then UI.ACCENT else UI.PANNEAU }, lignes)
		UI.cadre({ Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = if allie then UI.BLEU else UI.ROUGE }, ligne)
		local blason = RangUI.blason(ligne, 40, { Position = UDim2.new(0, 18, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
		blason:montrer(tonumber(l.trophees) or 0)
		local nom = UI.texte({ Size = UDim2.new(1, -520, 1, 0), Position = UDim2.fromOffset(72, 0), Text = tostring(l.nom), TextSize = 25, TextTruncate = Enum.TextTruncate.AtEnd }, ligne)
		local phrase = UI.texte({ Size = UDim2.new(1, -520, 0, 22), Position = UDim2.fromOffset(72, 30), TextSize = 18, TextColor3 = UI.JAUNE, Visible = false }, ligne)
		bulles[l.numero] = { nom = nom, phrase = phrase, jeton = 0 }
		for k, v in { l.elims, l.morts, l.degats, l.trophees } do
			UI.texte({ Size = UDim2.new(0, 100, 1, 0), Position = UDim2.new(1, COLONNES[k][2], 0, 0), AnchorPoint = Vector2.new(1, 0), Text = tostring(v), TextSize = 24, TextXAlignment = DROITE }, ligne)
		end
	end
	local avant, apres = tonumber(r.avant) or 0, tonumber(r.apres) or 0
	local gagne = apres - avant
	local serie, record = tonumber(r.serie) or 0, tonumber(r.serieRecord) or 0
	finSerie.TextColor3 = if victoire and serie >= 2 then UI.JAUNE else UI.GRIS
	finSerie.Text = if folie then ""
		elseif victoire and serie >= 2 and serie >= record
		then `{serie} victoires d'affilée : ton record !`
		elseif victoire and serie >= 2 then `{serie} victoires d'affilée (record : {record})`
		elseif r.plusFacile then "Ton prochain adversaire sera plus facile"
		elseif not victoire and serie >= 2 then `Ta série de {serie} victoires s'arrête ici`
		elseif record >= 2 then `Record : {record} victoires d'affilée`
		else ""
	-- un rang atteint pour la première fois : son cadeau (compté à part des Éclats du duel)
	local eclatsRang, coffres, nomRang = 0, {} :: { string }, ""
	for _, i in r.rangs or {} do
		local rang = Rangs.liste[i]
		local cadeau = rang and rang.cadeau
		if cadeau then
			eclatsRang += cadeau.eclats
			nomRang = rang.nom
			local coffre = Economie.coffre(cadeau.coffre)
			if coffre then
				table.insert(coffres, coffre.nom)
			end
		end
	end
	local cadeaux = {}
	if eclatsRang > 0 then
		table.insert(cadeaux, `Rang {nomRang} : +{eclatsRang} {Economie.SYMBOLE}` .. (if #coffres > 0 then ` + {table.concat(coffres, " + ")}` else ""))
	end
	if coupe and coupe.gagnee then
		local coffre = Economie.coffre(coupe.coffre)
		table.insert(cadeaux, `Coupe : +{coupe.eclats} {Economie.SYMBOLE}` .. (if coffre then ` + {coffre.nom}` else ""))
	end
	if folie and (tonumber(r.folie.eclats) or 0) > 0 then
		table.insert(cadeaux, `Première Folie du jour : +{r.folie.eclats} {Economie.SYMBOLE}`)
	end
	local tour = r.tour
	if tour then
		local coffre = Economie.coffre(tour.coffre)
		table.insert(cadeaux, `Tour des arènes {tour.fait}/{tour.total} : +{tour.eclats} {Economie.SYMBOLE}` .. (if coffre then ` + {coffre.nom}` else ""))
	end
	blocRang.Size = UDim2.new(0.42, -80, 0, 330 + (if #cadeaux > 0 then 2 + 36 * #cadeaux else 0))
	for i, l in finCadeaux do
		l:texte(cadeaux[i] or "")
	end
	-- son tout premier duel, contre un bot : l'écran court
	montrerSuite(debut == 1 and r.mode == "1V1" and r.revanche ~= true, victoire)
	Etat.resultatOuvert, Etat.menuOuvert = true, true
	ecranFin.Enabled = true
	Sons.jouer(if victoire then "partie_fin" else "vide", { groupe = "Interface" })
	-- (il n'a ni tiré ni bougé : il n'est peut-être plus là, on ne l'emmène pas dans un autre duel)
	local nouveau = debut ~= nil and debut < #Economie.DEBUTS and (ProfilLocal.donnees.stats.duels or 0) <= 2 * #Economie.DEBUTS -- (un habitué choisit lui-même)
	if nouveau and r.mode == "1V1" and not r.revanche and (r.bouge == true or (tonumber(r.visee and r.visee.tirs) or 0) > 0) then
		task.spawn(enchainer)
	else
		arreterEnchainement()
		if nouveau and r.mode == "1V1" and not r.revanche then
			rejouer:texte("DUEL SUIVANT")
		end
	end
	-- les trophées et les Éclats défilent ; le blason change au passage d'un rang
	task.spawn(function()
		local debut = os.clock()
		local dernier = -1
		while ecranFin.Enabled do
			local p = math.clamp((os.clock() - debut - 0.4) / 1.3, 0, 1)
			local n = math.floor(avant + gagne * p + 0.5)
			if n ~= dernier then
				local rang, i, part, suivant = Rangs.de(n)
				local _, iAvant = Rangs.de(if dernier < 0 then n else dernier)
				finBlason:montrer(n)
				finRang.Text, finRang.TextColor3 = UI.majuscules(rang.nom), rang.couleur:Lerp(UI.BLANC, 0.2)
				finTrophees.Text = if folie then `{n} trophées  <font color="#9EA2A9">rien à perdre ici</font>` else `{n} trophées  <font color="{if gagne >= 0 then "#5CC484" else "#EE483C"}">{if gagne >= 0 then "+" else ""}{gagne}</font>`
				finJauge.barre.BackgroundColor3 = rang.couleur
				finJauge:regler(part)
				local prochain = Rangs.liste[i + 1]
				finSuivant.Text = if suivant and prochain then `Encore {suivant - n} pour {prochain.nom}` else "Tu es au sommet"
				if i > iAvant then
					RangUI.feter(finBlason, rang.couleur)
					Nouveautes.dire("medaille", `RANG {UI.majuscules(rang.nom)}`, "Tu montes de rang, bravo !", rang.couleur:Lerp(UI.BLANC, 0.25))
				end
				dernier = n
			end
			finEclats:texte(`+{UI.nombre(math.floor((tonumber(r.eclats) or 0) * p + 0.5))} {Economie.SYMBOLE}`)
			if p >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

--------------------------------------------------------------------------------
-- La recherche, les invitations et les messages : visibles partout
--------------------------------------------------------------------------------

local guiFile, racineFile = UI.ecran("FileDuel", 21) -- (par-dessus l'écran de fin : un défi peut arriver à ce moment-là)
Manette.partout(racineFile)
local recherche = UI.panneau({ Size = UDim2.fromOffset(470, 60), Position = UDim2.new(0.5, 0, 0, 74), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UI.ACCENT, BackgroundTransparency = 0, Visible = false }, racineFile)
UI.suivreEtroit(function(etroit: boolean)
	recherche.Size, recherche.Position = UDim2.fromOffset(if etroit then 420 else 470, 60), UDim2.new(0.5, if etroit then 38 else 0, 0, 74)
end)
local rechercheTexte = UI.texte({ Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(20, 0), TextSize = 22 }, recherche)
local boutonAnnuler = UI.bouton("ANNULER", UDim2.fromOffset(126, 40), UDim2.new(1, -136, 0, 10), recherche, { taille = 18, clic = DuelLocal.annuler })

local infos = UI.panneau({ Size = UDim2.fromOffset(520, 44), Position = UDim2.new(0.5, 0, 0, 144), AnchorPoint = Vector2.new(0.5, 0), Visible = false }, racineFile)
local infosTexte = UI.texte({ Size = UDim2.fromScale(1, 1), TextSize = 19, TextXAlignment = CENTRE }, infos)
local jetonInfos = 0
local function informer(t: string)
	jetonInfos += 1
	local jeton = jetonInfos
	infosTexte.Text = t
	infos.Visible = true
	task.delay(3.5, function()
		if jeton == jetonInfos then
			infos.Visible = false
		end
	end)
end
presentation:GetPropertyChangedSignal("Visible"):Connect(function()
	infos.Visible = false -- (« Défi envoyé » cachait le nom de l'arène)
end)

type Invitation = { de: Player, fin: number }
local invitation: Invitation? = nil
local invitationArme = ""
local carte = UI.panneau({ Size = UDim2.fromOffset(400, 142), Position = UDim2.new(1, -40, 0, 84), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 0, Visible = false }, racineFile)
UI.cadre({ Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = UI.ACCENT }, carte)
local carteTexte = UI.texte({ Size = UDim2.new(1, -40, 0, 30), Position = UDim2.fromOffset(24, 14), TextSize = 23, TextTruncate = Enum.TextTruncate.AtEnd }, carte)
local carteSous = UI.texte({ Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(24, 44), TextSize = 18, Font = UI.TEXTE, TextColor3 = UI.GRIS }, carte)
local function repondre(oui: boolean)
	local i = invitation
	if i then
		invitation = nil
		carte.Visible = false
		Remotes.Duel:FireServer("repondre", i.de, oui)
	end
end
UI.bouton("ACCEPTER", UDim2.fromOffset(176, 46), UDim2.fromOffset(24, 80), carte, { plein = true, taille = 19, icone = "coche", clic = function()
	repondre(true)
end })
UI.bouton("REFUSER", UDim2.fromOffset(164, 46), UDim2.fromOffset(212, 80), carte, { taille = 19, clic = function()
	repondre(false)
end })
UserInputService.InputBegan:Connect(function(e: InputObject, pris: boolean)
	if invitation and not pris then -- en jeu, la souris vise : on répond au clavier
		if e.KeyCode == Enum.KeyCode.Y or e.KeyCode == Enum.KeyCode.DPadUp then
			repondre(true)
		elseif e.KeyCode == Enum.KeyCode.N then
			repondre(false)
		end
	end
end)

Remotes.Duel.OnClientEvent:Connect(function(quoi: any, a: any, b: any, c: any, e: any)
	if quoi == "message" or (quoi == "file" and a == nil and b ~= nil) then
		informer(tostring(if quoi == "message" then a else b))
	elseif quoi == "invitation" and typeof(a) == "Instance" and (a :: Instance):IsA("Player") then
		local de = a :: Player
		invitation = { de = de, fin = os.clock() + (tonumber(c) or 20) }
		carteTexte.Text = if b == "2V2" then `{de.DisplayName} t'invite en 2V2` elseif b == "Folie" then `{de.DisplayName} te défie : {Folies.duJour(os.time()).nom}` else `{de.DisplayName} te défie en 1V1`
		invitationArme = if b == "Folie" then "Folie du jour   " elseif e == "Surprise" then "Arme surprise   " elseif Armes.liste[tostring(e)] then `{Armes.liste[tostring(e)].affichage} seulement   ` else ""
		carte.Visible = true
		Sons.jouer("serie", { groupe = "Interface" })
	elseif quoi == "revanche" then
		if typeof(a) == "Instance" and (a :: Instance):IsA("Player") then
			revancheTexte.Text = `{(a :: Player).DisplayName} veut une revanche !`
			Sons.jouer("serie", { groupe = "Interface" })
		elseif revancheOfferte then
			revancheOfferte = false
			revancheTexte.Text = tostring(b)
			revanche:actif(false)
			revanche:texte("REVANCHE")
		end
	elseif quoi == "phrase" then
		montrerPhrase(a, b)
	elseif quoi == "resultat" and typeof(a) == "table" then
		DuelLocal.dernier = tostring(a.mode)
		-- (tout de suite : le serveur va bientôt retirer les personnages)
		heros = nil
		if a.abandon ~= true and not UI.telephone() and not UI.etroit() then
			if a.victoire == true then
				local perso = joueur.Character
				heros = if perso then Vignettes.figer(perso) else nil
			else
				for _, c in Combattants.dans(tostring(joueur:GetAttribute("Duel"))) do
					local perso = Combattants.personnage(c)
					if not heros and perso and not Combattants.allies(c, joueur) then
						heros = Vignettes.figer(perso) -- (rien s'il est éliminé : on essaie le suivant)
					end
				end
			end
		end
		herosCouleur = if a.victoire == true then Etat.accentArene else UI.ROUGE
		task.spawn(function()
			-- la dernière action : en vrai, puis au ralenti
			task.wait(1.1)
			if ActionFinale.possible() then
				ActionFinale.jouer()
			else
				task.wait(0.8)
			end
			montrerFin(a)
		end)
	end
end)

--------------------------------------------------------------------------------
-- Le déroulement : on suit l'état écrit par le serveur
--------------------------------------------------------------------------------

local function annoncer(titre: string, sous: string?, couleur: Color3?, duree: number?)
	if Etat.annoncer then
		Etat.annoncer(titre, sous, couleur, duree)
	end
end

local jetonPhase = 0
local function surEtat()
	local etat = lire("Etat")
	jetonPhase += 1
	local jeton = jetonPhase
	Etat.fige = etat == "Construction" or etat == "Depart"
	if etat == "EnCours" or etat == "FinManche" or etat == "Fin" then
		-- (« Fin » arrive sans « EnCours » quand l'adversaire part pendant la présentation)
		Survol.arreter()
		presentation.Visible = false
	end
	if etat == "Depart" then
		suivre(nil)
		local premiere = lire("Manche") == 1 and score(true) + score(false) == 0
		if premiere then
			task.spawn(presenter)
		end
		-- le compte à rebours : 3, 2, 1
		local dernier = 4
		while jetonPhase == jeton and duel do
			local reste = (tonumber(lire("FinPhase")) or 0) - workspace:GetServerTimeNow()
			if premiere and reste < 3.3 then
				premiere = false
				Survol.plonger()
				finirPresentation()
			end
			local n = math.ceil(reste)
			if n < dernier and n >= 1 then
				if dernier == 4 then
					local but = tonumber(lire("Manches")) or 5
					local nous, eux = score(true), score(false)
					local enjeu = if nous == but - 1 and eux == but - 1 then "La dernière : tout se joue maintenant" elseif nous == but - 1 then "Gagne celle-ci et c'est fini" elseif eux == but - 1 then "Tu n'as plus le droit à l'erreur" else nil
					local surprise = if lire("Surprise") then armeImposee() else nil
					local regle = if lire("FolieJour") then Folies.de(joueur) else nil
					if regle and not enjeu then
						enjeu = regle.regle
					end
					annoncer(if regle then `MANCHE {lire("Manche")} : {UI.majuscules(regle.nom)}` elseif surprise then `MANCHE {lire("Manche")} : {surprise}` else `MANCHE {lire("Manche")}`, enjeu, UI.BLANC, 2)
				end
				dernier = n
				if Etat.compter then
					Etat.compter(tostring(n), UI.BLANC)
				end
				Sons.jouer("compte", { groupe = "Interface" })
			end
			task.wait(0.05)
		end
	elseif etat == "EnCours" then
		if Etat.compter then
			Etat.compter("GO !", UI.BLANC)
		end
		Sons.jouer("partie_debut", { groupe = "Interface" })
		Conseils.manche()
	elseif etat == "FinManche" or etat == "Fin" then
		Conseils.cacher()
		local gagnant = lire("Gagnant")
		local moi = gagnant == monEquipe()
		Conseils.fin(moi)
		local texte = `{score(true)} – {score(false)}`
		if etat == "Fin" then
			annoncer(if moi then "DUEL GAGNÉ" else "DUEL PERDU", texte, if moi then UI.VERT else UI.ROUGE, 1.8)
		elseif gagnant == 0 then
			annoncer("ÉGALITÉ", "La manche est rejouée", UI.BLANC, 2)
		else
			local parfaite = moi and lire("Parfaite") == true
			annoncer(if parfaite then "MANCHE PARFAITE" elseif moi then "MANCHE GAGNÉE" else "MANCHE PERDUE", if parfaite then `{texte}   Pas une égratignure` else texte, if parfaite then UI.JAUNE elseif moi then UI.VERT else UI.ROUGE, 2)
			Sons.jouer(if moi then "serie" else "vide", { groupe = "Interface" })
		end
	end
end

-- La gravité des duels, la même dans toutes les arènes (sauf avec certaines Folies du jour)
local function graviteDuel(): number
	local folie = Folies.de(joueur)
	return Parcours.GRAVITE * (if folie then folie.gravite or 1 else 1)
end

local function entrer(id: string)
	local dossier = ReplicatedStorage:WaitForChild("Duels", 10)
	local config = dossier and dossier:WaitForChild(id, 10)
	if not config or not config:IsA("Configuration") or joueur:GetAttribute("Duel") ~= id then
		return
	end
	if duel == config then
		return -- (deux annonces pour le même duel)
	end
	ActionFinale.oublier()
	duel = config
	Etat.duel = config
	if Etat.resultatOuvert then
		fermerFin()
	end
	workspace.Gravity = graviteDuel()
	Eclairage.duel(config)
	config:GetAttributeChangedSignal("Etat"):Connect(function()
		if duel == config then
			surEtat()
		end
	end)
	config:GetAttributeChangedSignal("MortSubite"):Connect(function()
		if duel == config and config:GetAttribute("MortSubite") then
			annoncer("MORT SUBITE", "Ta vie descend : élimine-le avant de tomber !", UI.ROUGE, 2.5)
			Sons.jouer("compte", { groupe = "Interface", vitesse = 0.7 })
		end
	end)
	task.spawn(surEtat)
end

local function sortir()
	duel = nil
	jetonPhase += 1
	Etat.duel = nil
	Etat.fige = false
	presentation.Visible = false
	Survol.arreter()
	suivre(nil)
	Eclairage.duel(nil)
	local g = ReplicatedStorage:GetAttribute("Gravite")
	if typeof(g) == "number" then
		workspace.Gravity = g
	end
end

local function changer()
	local id = joueur:GetAttribute("Duel")
	if typeof(id) == "string" then
		entrer(id)
	elseif duel then
		sortir()
	end
end
joueur:GetAttributeChangedSignal("Duel"):Connect(changer)
task.spawn(changer)
-- la grande arène change de carte pendant le duel : ici, la gravité reste la même
workspace:GetPropertyChangedSignal("Gravity"):Connect(function()
	if duel and math.abs(workspace.Gravity - graviteDuel()) > 0.01 then
		workspace.Gravity = graviteDuel()
	end
end)
joueur:GetAttributeChangedSignal("Folie"):Connect(function()
	if duel then
		workspace.Gravity = graviteDuel()
	end
end)

--------------------------------------------------------------------------------

local prochain, mortDepuis = 0, 0
local dernierBip = 0
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	guiFile.Enabled = DuelLocal.recherche ~= nil or invitation ~= nil or infos.Visible
	if DuelLocal.recherche then
		local s = math.floor(t - DuelLocal.depuis)
		local voyage = DuelLocal.voyage
		boutonAnnuler.objet.Visible = voyage ~= "depart"
		rechercheTexte.Size = UDim2.new(1, if voyage == "depart" then -40 else -170, 1, 0)
		rechercheTexte.Text = if voyage == "depart" then "Adversaire trouvé, on te téléporte" elseif voyage == "arrivee" then "Adversaire trouvé, il arrive" else `{if DuelLocal.recherche == "Folie" then "Folie du jour" else `Recherche d'un {DuelLocal.recherche}`}…   {UI.duree(s)}`
	end
	recherche.Visible = DuelLocal.recherche ~= nil
	local i = invitation
	if i then
		local suite = tonumber(joueur:GetAttribute("Defis")) or 0
		carteSous.Text = invitationArme .. (if suite > 0 then `+{suite} en attente   ` else "") .. (if Etat.menuOuvert then "" elseif Entrees.genre() == "Manette" then "Croix haut : accepter   " elseif Entrees.genre() == "Clavier" then "Y : accepter   N : refuser   " else "") .. `{math.max(0, math.ceil(i.fin - t))} s`
		if t > i.fin or not i.de.Parent then
			invitation = nil
			carte.Visible = false
		end
	end
	if Etat.resultatOuvert then
		UserInputService.MouseIconEnabled = true
	end

	local d = duel
	local visible = d ~= nil and not Etat.pageOuverte and not Etat.resultatOuvert
	if gui.Enabled ~= visible then
		gui.Enabled = visible
	end
	if not d or not visible then
		return
	end
	local etat = lire("Etat")
	local reste = math.max(0, (tonumber(lire("FinPhase")) or 0) - workspace:GetServerTimeNow())
	local subite = etat == "EnCours" and lire("MortSubite") == true
	if etat == "EnCours" then
		chrono.Text = if subite then "MORT SUBITE" else UI.duree(reste)
		chrono.TextSize = if subite then 22 else 32
		chrono.TextColor3 = if subite or reste < 10 then UI.ROUGE else UI.BLANC
		if reste < 5 and reste > 0 and math.ceil(reste) ~= dernierBip then
			dernierBip = math.ceil(reste)
			Sons.jouer("compte", { groupe = "Interface", volume = 0.6 })
		end
	else
		chrono.Text, chrono.TextSize, chrono.TextColor3 = "–:––", 32, UI.GRIS
	end
	voile.BackgroundTransparency = if subite then 0.93 + 0.04 * math.sin(t * 5) else 1
	if t < prochain then
		return
	end
	prochain = t + 0.1
	local regle = Folies.de(joueur)
	mancheTexte.Text = `Manche {lire("Manche")}`
	regleTexte.Text = if regle then regle.nom else ""
	majPublic(regle ~= nil)
	local nous, eux = equipes()
	majCamp(campNous, score(true), nous)
	majCamp(campEux, score(false), eux)
	-- éliminé, avec un coéquipier encore debout : on le regarde jouer
	if etat == "EnCours" and not enVie(joueur) then
		mortDepuis = if mortDepuis == 0 then t else mortDepuis
		if t - mortDepuis > 2.2 and not (suivi and enVie(suivi)) then
			local vu: Instance? = nil
			for _, c in nous do
				if c ~= joueur and enVie(c) then
					vu = c
				end
			end
			suivre(vu)
		end
	else
		mortDepuis = 0
		if etat ~= "Depart" and enVie(joueur) then
			suivre(nil)
		end
	end
end)
