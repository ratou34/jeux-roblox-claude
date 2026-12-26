--!strict
-- 👋 L'ÉCRAN DU RETOUR ET DE LA FORGE.
-- Le premier passage au menu d'une nouvelle journée : son skin terminé et son cadeau, à prendre d'un seul bouton.
-- Ensuite (ou en cliquant sur la forge à l'accueil) : choisir le prochain skin, ou voir où il en est et ce qui l'attend demain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Folies = require(ReplicatedStorage.Shared.Folies)
local Sons = require(ReplicatedStorage.Shared.Sons)
local DuelLocal = require(script.Parent.DuelLocal)
local Etat = require(script.Parent.Etat)
local ForgeLocal = require(script.Parent.ForgeLocal)
local Icones = require(script.Parent.Icones)
local Manette = require(script.Parent.Manette)
local ProfilLocal = require(script.Parent.ProfilLocal)
local UI = require(script.Parent.UI)
local Vignettes = require(script.Parent.Vignettes)

local joueur = Players.LocalPlayer
local CENTRE = Enum.TextXAlignment.Center
local LARGE, HAUT = 860, 540
local SEMAINE = Vector2.new(1160, 620) -- la carte est plus grande pour les sept cadeaux

local gui, racine = UI.ecran("RetourHookshot", 18)
gui.Enabled = false
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, Active = true }, racine)
local carte = UI.panneau({ Size = UDim2.fromOffset(LARGE, HAUT), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0 }, racine)
local titre = UI.texte({ Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 28), Font = UI.TITRE, TextSize = 54, TextXAlignment = CENTRE }, carte)
local sous = UI.texte({ Size = UDim2.new(1, -80, 0, 28), Position = UDim2.fromOffset(40, 90), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, carte)
local corps = UI.boite({ Size = UDim2.new(1, -80, 0, 290), Position = UDim2.fromOffset(40, 136) }, carte)

local premier: GuiObject? = nil -- le bouton choisi à la manette
local function fermer()
	gui.Enabled = false
end

-- Une grande case avec un skin (ou un coffre) dedans, et deux lignes en bas
local function case(x: number, large: number, couleur: Color3, haut: string, texte: string, brille: boolean?): Frame
	local c = UI.cadre({ Size = UDim2.new(0, large, 1, 0), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = UI.CLAIR, ClipsDescendants = not brille }, corps)
	if brille then
		UI.briller(c, couleur)
	end
	UI.arrondi(c)
	local lueur = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = couleur, ZIndex = 0 }, c)
	UI.fondu(lueur, 1, 0.75, 90)
	UI.cadre({ Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, -4), BackgroundColor3 = couleur }, c)
	UI.texte({ Size = UDim2.new(1, -32, 0, 30), Position = UDim2.new(0, 16, 1, -76), Text = haut, TextSize = 25, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, c)
	UI.riche({ Size = UDim2.new(1, -24, 0, 24), Position = UDim2.new(0, 12, 1, -42), Text = texte, TextSize = 19, TextColor3 = couleur:Lerp(UI.BLANC, 0.35), TextXAlignment = CENTRE }, c)
	return UI.boite({ Size = UDim2.new(1, -16, 1, -84), Position = UDim2.fromOffset(8, 6) }, c)
end
local function caseSkin(x: number, large: number, objet: Economie.Objet, texte: string)
	Vignettes.image(case(x, large, Economie.rarete(objet.rarete).couleur, objet.nom, texte), objet)
end
local function caseCadeau(x: number, large: number, numero: number, cadeau: Economie.CadeauJour)
	local def = Economie.coffre(cadeau.coffre)
	local place = case(x, large, if def then def.couleur else UI.JAUNE, `Cadeau du jour {numero}`, ForgeLocal.texteCadeau(cadeau), def ~= nil)
	if cadeau.coffre then
		Vignettes.coffre(place, cadeau.coffre)
	else
		Icones.creer(place, "cadeau", 110, UI.JAUNE, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5) })
	end
end

-- Les sept cadeaux de la semaine : six petites cases, et le dernier en grand. Les deux coffres brillent.
local function dessinerSemaine()
	for i = 1, #Economie.CADEAUX do
		local cadeau, etat = ForgeLocal.cadeauNumero(i), ForgeLocal.etatCadeau(i)
		local def = Economie.coffre(cadeau.coffre)
		local grand = i == #Economie.CADEAUX
		local pris, ceJour = etat == "pris", etat == "maintenant"
		local c = UI.cadre({
			Name = "Jour" .. i, BackgroundColor3 = if ceJour then UI.ACCENT else UI.CLAIR, BackgroundTransparency = if pris then 0.55 else 0,
			Size = if grand then UDim2.new(0, 316, 1, 0) else UDim2.new(0, 240, 0.5, -7),
			Position = if grand then UDim2.new(1, -316, 0, 0) else UDim2.new(0, (i - 1) % 3 * 254, (i - 1) // 3 * 0.5, (i - 1) // 3 * 7),
		}, corps)
		UI.arrondi(c)
		if def and not pris then
			UI.fondu(UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = def.couleur }, c), 1, 0.6, 90)
			UI.briller(c, def.couleur)
		end
		UI.texte({ Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(16, 12), Text = if ceJour then "Ce jour" elseif etat == "demain" then "Demain" else `Jour {i}`, TextSize = if grand then 26 else 21, TextColor3 = if ceJour or etat == "demain" then UI.BLANC else UI.GRIS }, c)
		if pris then
			Icones.creer(c, "coche", 26, UI.VERT, { Position = UDim2.new(1, -14, 0, 12), AnchorPoint = Vector2.new(1, 0) })
		end
		local couleur = if pris then UI.GRIS elseif ceJour then UI.BLANC else UI.JAUNE
		if def then
			Vignettes.coffre(UI.boite({ Size = UDim2.new(1, -16, 1, if grand then -138 else -92), Position = UDim2.fromOffset(8, if grand then 44 else 32) }, c), def.id)
			UI.texte({ Size = UDim2.new(1, -20, 0, if grand then 36 else 26), Position = UDim2.new(0, 10, 1, if grand then -88 else -60), Text = def.nom, TextSize = if grand then 32 else 22, TextColor3 = if pris then UI.GRIS else def.couleur:Lerp(UI.BLANC, 0.45), TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, c)
			UI.riche({ Size = UDim2.new(1, -20, 0, if grand then 32 else 24), Position = UDim2.new(0, 10, 1, if grand then -46 else -32), Text = `+ {cadeau.eclats} {Economie.SYMBOLE}`, TextSize = if grand then 26 else 19, TextColor3 = couleur, TextXAlignment = CENTRE }, c)
		else
			UI.riche({ Size = UDim2.new(1, -20, 0, 50), Position = UDim2.new(0, 10, 0.5, -16), Text = `{cadeau.eclats} {Economie.SYMBOLE}`, TextSize = 42, TextColor3 = couleur, TextXAlignment = CENTRE }, c)
		end
	end
end

type Choix = { texte: string, icone: string?, discret: boolean?, clic: () -> () }
local boutons: { UI.Bouton } = {}
-- Un ou deux boutons en bas, au milieu
local function placerBoutons(liste: { Choix })
	for _, b in boutons do
		b.objet:Destroy()
	end
	table.clear(boutons)
	local x = (carte.Size.X.Offset - (if #liste > 1 then 340 + 16 + 200 else 340)) / 2
	for i, b in liste do
		local nouveau = UI.bouton(b.texte, UDim2.fromOffset(if i == 1 then 340 else 200, 66), UDim2.fromOffset(x + (i - 1) * 356, carte.Size.Y.Offset - 92), carte, { plein = i == 1 and not b.discret, couleur = UI.ACCENT, taille = if i == 1 then 26 else 19, icone = b.icone, clic = b.clic })
		table.insert(boutons, nouveau)
	end
	premier = boutons[1].objet
end

local function ouvrir(nom: string, phrase: string, taille: Vector2?)
	UI.vider(corps)
	local t = taille or Vector2.new(LARGE, HAUT)
	carte.Size, corps.Size = UDim2.fromOffset(t.X, t.Y), UDim2.new(1, -80, 0, t.Y - 250)
	titre.Text, sous.Text = nom, phrase
	if not gui.Enabled then
		Sons.jouer("serie", { groupe = "Interface", volume = 0.6 })
	end
	gui.Enabled = true
end
local JOUER: Choix = { texte = "JOUER EN 1V1", icone = "jouer", clic = function()
	fermer()
	DuelLocal.chercher("1V1")
end }
local MENU: Choix = { texte = "MENU", icone = "menu", clic = fermer }

local function ouvrirCoffre(id: string): Choix
	return { texte = "OUVRIR MON COFFRE", icone = "coffres", clic = function()
		fermer()
		local f = Etat.commandes.Coffres
		if f and not DuelLocal.enDuel() then
			Etat.coffreOffert = id
			f(true)
		end
	end }
end

-- La semaine en grand, depuis l'accueil. `pris` : il vient de prendre son cadeau, avec ce coffre dedans (ou nil)
local montrerCadeaux: () -> ()
ForgeLocal.semaine = function(pris: boolean?, coffre: string?, ensuite: (() -> ())?)
	if ProfilLocal.donnees.cadeauDispo and not pris then
		montrerCadeaux()
		return
	end
	ouvrir(if pris then "CADEAU RÉCUPÉRÉ !" else "CADEAU DU JOUR", "Reviens demain pour le suivant. Rater un jour ne fait rien perdre.", SEMAINE)
	dessinerSemaine()
	placerBoutons(if pris and coffre then { ouvrirCoffre(coffre), { texte = "PLUS TARD", clic = ensuite or fermer } :: Choix } else { JOUER, MENU })
end

-- Il travaille : le skin commandé, et ce qui attend le joueur demain
local function montrerAttente()
	local _, objet = ForgeLocal.etat()
	if not objet then
		fermer()
		return
	end
	ouvrir("LA FORGE TRAVAILLE", "Tu peux jouer ou partir : elle continue sans toi.")
	caseSkin(0, 400, objet, ForgeLocal.attente())
	local d = ProfilLocal.donnees
	local demain = UI.boite({ Size = UDim2.new(0, 356, 1, 0), Position = UDim2.fromOffset(424, 0) }, corps)
	UI.section("Demain", UDim2.fromOffset(0, 0), demain)
	local _, cadeau = ForgeLocal.cadeau(if d.cadeauDispo then 1 else 0)
	local folie = Folies.duJour(os.time() + 86400)
	for i, l in {
		{ "cadeau", "Ton cadeau", ForgeLocal.texteCadeau(cadeau) },
		{ folie.icone, "La Folie du jour change", folie.nom },
		{ "victoire", "Une nouvelle Coupe", `{Economie.COUPE.PREMIERE} {Economie.SYMBOLE} et un coffre` },
	} do
		local ligne = UI.boite({ Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 40 + (i - 1) * 84) }, demain)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), ligne)
		Icones.creer(ligne, l[1], 34, if i == 1 then UI.JAUNE else UI.BLEU, { Position = UDim2.fromOffset(4, 24) })
		UI.texte({ Size = UDim2.new(1, -56, 0, 22), Position = UDim2.fromOffset(56, 16), Text = l[2], Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS }, ligne)
		UI.riche({ Size = UDim2.new(1, -56, 0, 26), Position = UDim2.fromOffset(56, 40), Text = l[3], TextSize = 20 }, ligne)
	end
	placerBoutons({ JOUER, MENU })
end

local function montrerChoix()
	local choix = ForgeLocal.choix()
	ouvrir("CHOISIS TON SKIN", ForgeLocal.regle())
	local large = 252
	for i, objet in choix do
		local place = UI.boite({ Size = UDim2.new(0, large, 1, 0), Position = UDim2.fromOffset((i - 1) * (large + 12), 0) }, corps)
		Vignettes.carte(place, objet, UDim2.fromScale(1, 1), i, function()
			local r = ForgeLocal.commander(objet)
			if r.ok then
				Sons.jouer("serie", { groupe = "Interface" })
				montrerAttente()
			else
				sous.Text = r.message or "Le serveur ne répond pas, réessaie."
			end
		end, `{(Armes.liste[objet.arme or ""] or { affichage = "" }).affichage}  –  {objet.rarete}`)
	end
	placerBoutons({ { texte = "PLUS TARD", discret = true, clic = fermer } :: Choix })
end

local function suite()
	local etat = ForgeLocal.etat()
	if etat == "libre" then
		montrerChoix()
	elseif etat == "prete" then
		montrerCadeaux() -- (il n'a pas pu le prendre : il réessaie)
	else
		montrerAttente()
	end
end

-- Le voilà : il est déjà sur son arme
local function montrerPris(objet: Economie.Objet, doublon: number?, coffre: string?)
	ouvrir("IL EST À TOI !", if doublon then `Tu l'avais déjà : +{doublon} Éclats` else `Il est déjà sur ton arme : {(Armes.liste[objet.arme or ""] or { affichage = "" }).affichage}`)
	caseSkin(110, 560, objet, objet.rarete)
	Sons.jouer("partie_fin", { groupe = "Interface", volume = 0.7 })
	local continuer: Choix = { texte = "CONTINUER", clic = suite }
	placerBoutons(if coffre then { ouvrirCoffre(coffre), continuer } else { continuer })
end

montrerCadeaux = function()
	local etat, objet = ForgeLocal.etat()
	local pret = etat == "prete" and objet ~= nil
	local d = ProfilLocal.donnees
	local cadeau = d.cadeauDispo
	if not pret and not cadeau then
		suite()
		return
	end
	if pret then
		ouvrir(if cadeau then "TE REVOILÀ !" else "TON SKIN EST PRÊT", if cadeau then "Ton skin est prêt, et tu as un cadeau." else "La forge a terminé.")
	end
	local deux = pret and cadeau
	local numero, contenu = ForgeLocal.cadeau(0)
	if cadeau and not pret then
		ouvrir("TE REVOILÀ !", `Cadeau du jour {numero}`, SEMAINE)
		dessinerSemaine()
	end
	if objet and pret then
		caseSkin(if deux then 0 else 190, if deux then 384 else 400, objet, "Terminé !")
	end
	if deux then
		caseCadeau(396, 384, numero, contenu)
	end
	local pris = false
	placerBoutons({ { texte = if deux then "TOUT PRENDRE" else "PRENDRE", icone = "cadeau", clic = function()
		if pris then
			return
		end
		pris = true
		local coffre: string? = nil
		if cadeau then
			local c = ForgeLocal.demander("cadeau")
			coffre = if c.ok then c.objet else nil
			task.wait(0.3) -- (le serveur refuse deux demandes trop rapprochées)
		end
		local r = if pret then ForgeLocal.demander("prendreForge") else nil
		local recu = if r and r.ok then Economie.objet(r.objet) else nil
		if r and recu then
			montrerPris(recu, r.doublon, coffre)
		elseif coffre then
			ForgeLocal.semaine(true, coffre, suite) -- (il peut l'ouvrir tout de suite)
		else
			suite()
		end
	end } })
end
ForgeLocal.ouvrir = montrerCadeaux

Manette.ecran(18, function()
	return gui.Enabled
end, function()
	return racine
end, function()
	return premier
end)

local function occupe(): boolean
	return DuelLocal.enDuel() or DuelLocal.recherche ~= nil or Etat.entrainement ~= nil
end

-- Une fois par jour, dès qu'il est tranquille au menu. (Le tout premier jour, le cadeau reste à l'accueil : on ne dérange pas.)
local vuJour, vuObjet = 0, ""
task.spawn(function()
	while true do
		task.wait(0.4)
		if gui.Enabled then
			if occupe() then
				fermer()
			end
			continue
		end
		if not ProfilLocal.recu or joueur:GetAttribute("Charge") ~= true or occupe() or not Etat.menuPrincipal or not Etat.pageOuverte or Etat.resultatOuvert then
			continue
		end
		local d = ProfilLocal.donnees
		local jour = Economie.jour(os.time())
		local habitue = (d.stats.duels or 0) + (d.stats.parties or 0) > 0 and d.stats.premier_jour ~= jour
		local etat, objet = ForgeLocal.etat()
		local nouveau = etat == "prete" and objet ~= nil and objet.id ~= vuObjet
		if nouveau or (habitue and d.cadeauDispo and vuJour ~= jour) then
			vuJour, vuObjet = jour, if etat == "prete" and objet then objet.id else vuObjet
			montrerCadeaux()
		end
	end
end)
