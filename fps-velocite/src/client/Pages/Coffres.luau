--!strict
-- 🎁 COFFRES : choisir, acheter, ouvrir. Les chances affichées sont exactement celles du serveur
-- (tout est dans shared/Economie.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Sons = require(ReplicatedStorage.Shared.Sons)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local DuelLocal = require(script.Parent.Parent.DuelLocal)
local Etat = require(script.Parent.Parent.Etat)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Coffres = {}

-- Toujours assez de chiffres pour lire la vraie chance : quatre après le premier qui n'est pas un zéro
local function pourcent(v: number): string
	local decimales = if v >= 1 then 4 else math.min(9, 4 + math.ceil(-math.log10(math.max(v, 1e-5))))
	local t = string.format(`%.{decimales}f`, v)
	t = string.gsub(string.gsub(t, "0+$", ""), "%.$", "")
	return (string.gsub(t, "%.", ",")) .. " %"
end

function Coffres.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> (), pleinEcran: (boolean) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local joueur = Players.LocalPlayer
	local choisi = Economie.coffres()[1].id
	local enCours = false

	local panneaux = UI.boite({ Size = UDim2.fromScale(1, 1) }, cadre)

	-- à gauche : les coffres
	local gauche = UI.defile({ Size = UDim2.new(0, 340, 1, -120), Position = UDim2.fromOffset(64, 104) }, 0, panneaux)
	UI.liste(gauche, true, 10)
	type Ligne = { fond: Frame, compte: TextLabel }
	local lignes: { [string]: Ligne } = {}

	-- à droite : le contenu
	local droite = UI.panneau({ Size = UDim2.new(0, 396, 1, -64), Position = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(1, 0) }, panneaux)
	local titre = UI.section("CHANCES", UDim2.fromOffset(24, 20), droite)
	local barres: { [string]: { ligne: Frame, jauge: UI.Jauge, texte: TextLabel } } = {}
	for i, nom in Economie.ORDRE_RARETES do
		local r = Economie.rarete(nom)
		local l = UI.boite({ Size = UDim2.new(1, -48, 0, 48), Position = UDim2.fromOffset(24, 64 + (i - 1) * 54) }, droite)
		UI.texte({ Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.fromOffset(0, 4), Text = nom, TextSize = 19, TextColor3 = r.couleur:Lerp(UI.BLANC, 0.25) }, l)
		local t = UI.texte({ Size = UDim2.fromScale(1, 0) + UDim2.fromOffset(0, 20), Position = UDim2.fromOffset(0, 4), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right }, l)
		barres[nom] = { ligne = l, jauge = UI.jauge(UDim2.new(1, 0, 0, 5), UDim2.fromOffset(0, 32), l, r.couleur), texte = t }
	end
	UI.section("GARANTIE", UDim2.fromOffset(24, 420), droite)
	local garantie = UI.texte({ Size = UDim2.new(1, -48, 0, 44), Position = UDim2.fromOffset(24, 454), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, droite)
	local avancee = UI.jauge(UDim2.new(1, -48, 0, 8), UDim2.fromOffset(24, 512), droite, UI.JAUNE)
	local doublons = UI.texte({ Size = UDim2.new(1, -48, 0, 110), Position = UDim2.fromOffset(24, 540), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, droite)

	-- en bas au centre : nom et boutons
	local bas = UI.boite({ Size = UDim2.new(1, -410 - 412, 0, 190), Position = UDim2.new(0, 410, 1, -40), AnchorPoint = Vector2.new(0, 1) }, panneaux)
	local milieu = Vector2.new(0.5, 0)
	UI.panneau({ Size = UDim2.new(1, -20, 1, 28), Position = UDim2.fromOffset(10, -8), BackgroundTransparency = 0.12, ZIndex = 0 }, bas)
	local nom = UI.texte({ Size = UDim2.new(1, 0, 0, 50), Font = UI.TITRE, TextSize = 46, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local description = UI.texte({ Size = UDim2.new(1, -44, 0, 48), Position = UDim2.fromOffset(22, 58), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local boutons = UI.boite({ Size = UDim2.fromOffset(700, 64), Position = UDim2.new(0.5, 0, 0, 112), AnchorPoint = milieu }, bas)
	local serre = UI.creer("UIScale", {}, boutons) :: UIScale

	-- la chance exacte de chaque objet
	local hautPetit = if UI.telephone() then 54 else 36
	local details = UI.panneau({ Size = UDim2.new(0, 780, 1, -64), Position = UDim2.new(1, 0, 0, 64), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 0, Visible = false, ZIndex = 20 }, cadre)
	local detailsTitre = UI.section("", UDim2.fromOffset(24, 20), details)
	UI.texte({ Size = UDim2.new(1, -48, 0, 44), Position = UDim2.fromOffset(24, 54), Text = "Dans une même rareté, tous les objets ont la même chance. Les chances sont arrondies : le total affiché peut être légèrement différent de 100 %.", Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextWrapped = true }, details)
	local detailsListe = UI.defile({ Size = UDim2.new(1, -36, 1, -120), Position = UDim2.fromOffset(24, 108) }, 0, details)
	local function fermerDetails()
		details.Visible = false
	end
	UI.bouton("FERMER", UDim2.fromOffset(130, hautPetit), UDim2.new(1, -154, 0, if hautPetit > 40 then 6 else 14), details, { taille = 17, clic = fermerDetails })
	local function ouvrirDetails()
		local c = Economie.coffre(choisi)
		if not c then
			return
		end
		detailsTitre.Text = UI.majuscules(c.nom)
		UI.vider(detailsListe)
		local y = 0
		for _, l in Economie.lots(c, Economie.garanti(c, ProfilLocal.donnees.garantie[c.id] or 0), ProfilLocal.donnees.objets) do
			local couleur = Economie.rarete(l.rarete).couleur:Lerp(UI.BLANC, 0.25)
			UI.texte({ Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(0, y), Text = `{l.rarete} : {pourcent(l.chance)}`, TextSize = 20, TextColor3 = couleur }, detailsListe)
			UI.texte({ Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(0, y + 26), Text = `Chance de chaque objet de cette liste : {pourcent(l.chance / #l.objets)}`, Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.JAUNE }, detailsListe)
			y += 54
			for k, o in l.objets do
				local colonne, rang = (k - 1) % 2, (k - 1) // 2
				UI.texte({ Size = UDim2.new(0.5, -20, 0, 22), Position = UDim2.new(colonne * 0.5, 0, 0, y + rang * 24), Text = `{o.nom} ({Vignettes.genre(o)})`, Font = UI.TEXTE, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd }, detailsListe)
			end
			y += math.ceil(#l.objets / 2) * 24 + 22
		end
		detailsListe.CanvasSize = UDim2.fromOffset(0, y)
		detailsListe.CanvasPosition = Vector2.zero
		details.Visible = true
	end
	UI.bouton("DÉTAILS", UDim2.fromOffset(130, hautPetit), UDim2.new(1, -154, 0, if hautPetit > 40 then 6 else 14), droite, { taille = 17, clic = ouvrirDetails })

	-- la révélation
	local revelation = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, cadre)
	local bandeau = UI.cadre({ Size = UDim2.new(1, 0, 0, 250), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0) }, revelation)
	UI.fondu(bandeau, 1, 0.1, 90)
	local rRarete = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -226), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rNom = UI.texte({ Size = UDim2.new(1, 0, 0, 62), Position = UDim2.new(0, 0, 1, -204), Font = UI.TITRE, TextSize = 60, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rDetail = UI.riche({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -140), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local hautBoutons = if UI.telephone() then 76 else 54 -- (assez haut pour un doigt)
	local rBoutons = UI.boite({ Size = UDim2.fromOffset(760, hautBoutons), Position = UDim2.new(0.5, 0, 1, if UI.telephone() then -100 else -96), AnchorPoint = milieu }, revelation)
	local passer = UI.creer("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Visible = false }, cadre) :: TextButton
	local passerTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -50), Text = "Clique pour accélérer", Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, passer)
	passerTexte.TextTransparency = 0.2
	passer.Activated:Connect(Vitrine.passer)

	local gagne: Economie.Objet? = nil
	local suite = false -- le coffre gagné à la fin d'un duel : après lui, le duel suivant
	local ouvrir: () -> ()
	local placer: () -> ()
	local boutonOuvrir: UI.Bouton
	local boutonUn: UI.Bouton
	local boutonCinq: UI.Bouton
	local bEquiper: UI.Bouton
	local bEncore: UI.Bouton

	local function maj()
		local c = Economie.coffre(choisi)
		if not c then
			return
		end
		local n = ProfilLocal.coffres(c.id)
		nom.Text = UI.majuscules(c.nom)
		nom.TextColor3 = UI.BLANC
		description.Text = c.description
		local compte = ProfilLocal.donnees.garantie[c.id] or 0
		local garanti = Economie.garanti(c, compte)
		local lots = Economie.lots(c, garanti, ProfilLocal.donnees.objets)
		titre.Text = if garanti then "CHANCES (GARANTIE)" else "CHANCES"
		local chances: { [string]: number } = {}
		for _, l in lots do
			chances[l.rarete] = l.chance
		end
		for _, rarete in Economie.ORDRE_RARETES do
			local chance = chances[rarete] or 0
			local b = barres[rarete]
			b.texte.Text = if chance > 0 then pourcent(chance) else "—"
			b.texte.TextColor3 = if chance > 0 then UI.BLANC else UI.GRIS
			b.jauge:regler(math.sqrt(chance / 100), 0.25)
		end
		garantie.Text = if garanti then "Le prochain coffre donne un objet Légendaire ou mieux, c'est sûr !" else `Un objet Légendaire (ou mieux) garanti dans {c.garantie - compte} coffres au plus.`
		avancee:regler(math.min(1, (compte + 1) / c.garantie), 0.25)
		doublons.Text = if c.robux
			then "Jamais de doublon : ce que tu possèdes déjà est retiré, et les chances ci-dessus en tiennent compte."
			else `Si tu as déjà l'objet, tu reçois des {Economie.MONNAIE} à la place : de {Economie.rarete("Commun").doublon} (Commun) à {UI.nombre(Economie.rarete("Ultime").doublon)} (Ultime). Les coffres se gagnent aussi avec le cadeau du jour et tous les {Economie.GAINS.COFFRE_TOUS_LES} niveaux.`
		for id, l in lignes do
			l.fond.BackgroundColor3 = if id == choisi then UI.ACCENT else UI.PANNEAU
			local def = Economie.coffre(id)
			l.fond.Visible = def ~= nil and (VentesRobux.coffreVisible(joueur, def) or ProfilLocal.coffres(id) > 0)
			local combien = ProfilLocal.coffres(id)
			l.compte.Text = if combien > 0 then `×{combien}` else ""
		end
		boutonOuvrir:texte(if n > 0 then `OUVRIR  (×{n})` else "OUVRIR")
		boutonOuvrir:actif(n > 0 and not enCours)
		boutonCinq.objet.Visible = not c.robux
		placer()
		if c.robux then
			boutonUn:actif(#lots > 0 and VentesRobux.coffreVisible(joueur, c))
			ProfilLocal.ecrirePrix(c.id, function(prix)
				if choisi == c.id then
					boutonUn:texte(if #lots > 0 then `ACHETER ×1   {prix}` else "TU AS DÉJÀ TOUT")
				end
			end)
		else
			boutonUn:texte(`ACHETER ×1   {UI.nombre(c.prix)} {Economie.SYMBOLE}`)
			boutonUn:actif(ProfilLocal.eclats() >= c.prix)
		end
		boutonCinq:texte(`×5   {UI.nombre(c.prix * 5)} {Economie.SYMBOLE}`)
		boutonCinq:actif(ProfilLocal.eclats() >= c.prix * 5)
		bEncore:texte(if n > 0 then `OUVRIR LE SUIVANT  (×{n})` else "PLUS DE COFFRE")
		bEncore:actif(n > 0)
		if suite then
			bEncore:texte("DUEL SUIVANT")
			bEncore:actif(true)
		end
		-- (un seul bouton bleu à la fois : ÉQUIPER, puis DUEL SUIVANT)
		local ob = gagne
		bEncore:couleur(if suite and ob and ProfilLocal.equipe(ProfilLocal.emplacement(ob)) == ob.cle then UI.ACCENT else UI.CLAIR)
	end

	-- ordinateur : trois boutons côte à côte. Téléphone : OUVRIR sur toute la largeur, les achats dessous, assez hauts pour un doigt.
	placer = function()
		local c = Economie.coffre(choisi)
		local robux = c ~= nil and c.robux == true
		local libre = workspace.CurrentCamera.ViewportSize.X / UI.facteur() - 822 - 44
		local tel = UI.telephone()
		serre.Scale = if tel then 1 else math.clamp(libre / 700, 0.6, 1)
		bas.Size = UDim2.new(1, -410 - 412, 0, if tel then 272 else 190)
		if tel then
			local large = math.min(700, libre)
			local moitie = (large - 10) / 2
			boutons.Size = UDim2.fromOffset(large, 160)
			boutons.Position = UDim2.new(0.5, 0, 0, 104)
			boutonOuvrir.objet.Size = UDim2.fromOffset(large, 76)
			boutonUn.objet.Size, boutonUn.objet.Position = UDim2.fromOffset(if robux then large else moitie, 76), UDim2.fromOffset(0, 86)
			boutonCinq.objet.Size, boutonCinq.objet.Position = UDim2.fromOffset(moitie, 76), UDim2.fromOffset(moitie + 10, 86)
		else
			boutons.Size = UDim2.fromOffset(700, 64)
			boutons.Position = UDim2.new(0.5, 0, 0, 112)
			boutonOuvrir.objet.Size = UDim2.fromOffset(260, 60)
			boutonUn.objet.Size, boutonUn.objet.Position = UDim2.fromOffset(if robux then 428 else 240, 60), UDim2.fromOffset(272, 0)
			boutonCinq.objet.Size, boutonCinq.objet.Position = UDim2.fromOffset(176, 60), UDim2.fromOffset(524, 0)
		end
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placer)

	local function choisir(id: string)
		choisi = id
		Vitrine.coffre(id)
		maj()
	end

	local function fermerRevelation()
		revelation.Visible = false
		passer.Visible = false
		panneaux.Visible = true
		pleinEcran(false)
		Vitrine.decalage = 0
		Vitrine.hauteur = if UI.telephone() then 0.05 else 0 -- (le panneau du bas y est plus haut)
	end

	local function acheter(combien: number)
		if enCours then
			return
		end
		enCours = true
		local def = Economie.coffre(choisi)
		local robux = def ~= nil and def.robux == true
		local r = if robux then ProfilLocal.demander("coffreRobux", choisi) else ProfilLocal.demander("acheterCoffre", choisi, combien)
		enCours = false
		if r.ok and robux then
			-- (la fenêtre de Roblox s'ouvre ; le coffre arrive quand c'est payé)
		elseif r.ok then
			Sons.jouer("changer_arme", { groupe = "Interface" })
			message(if combien > 1 then `{combien} coffres achetés !` else "Coffre acheté !", UI.VERT)
		else
			message(r.message or "Achat impossible.", UI.ROUGE)
		end
		maj()
	end

	ouvrir = function()
		if enCours then
			return
		end
		enCours = true
		local r = ProfilLocal.demander("ouvrir", choisi)
		local ob = Economie.objet(r.objet)
		if not r.ok or not ob then
			enCours = false
			fermerRevelation()
			message(r.message or "Impossible d'ouvrir ce coffre.", UI.ROUGE)
			maj()
			return
		end
		panneaux.Visible = false
		revelation.Visible = false
		passer.Visible = true
		pleinEcran(true)
		Vitrine.hauteur = 0
		Vitrine.ouvrirCoffre(choisi, ob, function()
			enCours = false
			passer.Visible = false
			gagne = ob
			local rarete = Economie.rarete(ob.rarete)
			rRarete.Text = `{UI.majuscules(ob.rarete)}  ·  {UI.majuscules(Vignettes.genre(ob))}`
			rRarete.TextColor3 = rarete.couleur
			rNom.Text = UI.majuscules(ob.nom)
			rDetail:texte(if r.doublon then `Tu l'avais déjà : +{UI.nombre(r.doublon)} {Economie.SYMBOLE}` elseif r.garanti then "Garantie Légendaire ! " .. ob.description else ob.description)
			rDetail:couleur(if r.doublon then UI.JAUNE else UI.GRIS)
			revelation.Visible = true
			rNom.TextTransparency, rRarete.TextTransparency = 1, 1
			rDetail:transparence(1)
			UI.anim(rNom, 0.4, { TextTransparency = 0 })
			UI.anim(rRarete, 0.4, { TextTransparency = 0 })
			rDetail:transparence(0, 0.7)
			bEquiper:actif(ProfilLocal.equipe(ProfilLocal.emplacement(ob)) ~= ob.cle)
			bEquiper:texte("ÉQUIPER")
			maj()
		end)
	end

	boutonOuvrir = UI.bouton("OUVRIR", UDim2.fromOffset(260, 60), UDim2.fromOffset(0, 0), boutons, { plein = true, taille = 24, icone = "coffres", clic = function()
		ouvrir()
	end })
	boutonUn = UI.bouton("", UDim2.fromOffset(240, 60), UDim2.fromOffset(272, 0), boutons, { clic = function()
		acheter(1)
	end })
	boutonCinq = UI.bouton("", UDim2.fromOffset(176, 60), UDim2.fromOffset(524, 0), boutons, { clic = function()
		acheter(5)
	end })

	bEquiper = UI.bouton("ÉQUIPER", UDim2.fromOffset(220, hautBoutons), UDim2.fromOffset(0, 0), rBoutons, { plein = true, taille = 22, clic = function()
		local ob = gagne
		if ob then
			local r = ProfilLocal.demander("equiper", ProfilLocal.emplacement(ob), ob.cle)
			if r.ok then
				bEquiper:texte("ÉQUIPÉ")
				bEquiper:actif(false)
				maj()
				Sons.jouer("changer_arme", { groupe = "Interface" })
			end
		end
	end })
	bEncore = UI.bouton("", UDim2.fromOffset(320, hautBoutons), UDim2.fromOffset(232, 0), rBoutons, { plein = true, couleur = UI.CLAIR, clic = function()
		if suite then
			suite = false
			fermerRevelation()
			choisir(choisi)
			DuelLocal.chercher("1V1")
			return
		end
		revelation.Visible = false
		ouvrir()
	end })
	UI.bouton("RETOUR", UDim2.fromOffset(196, hautBoutons), UDim2.fromOffset(564, 0), rBoutons, { clic = function()
		suite = false
		fermerRevelation()
		choisir(choisi)
	end })

	for i, c in Economie.coffres() do
		local b = UI.cadre({ Size = UDim2.fromOffset(330, 146), LayoutOrder = i, ClipsDescendants = true }, gauche)
		UI.arrondi(b)
		Vignettes.coffre(UI.boite({ Size = UDim2.fromOffset(170, 130), Position = UDim2.fromOffset(4, 10) }, b), c.id)
		UI.texte({ Size = UDim2.fromOffset(150, 50), Position = UDim2.fromOffset(172, 20), Text = c.nom, TextSize = 21, TextWrapped = true, Fixe = true, TextYAlignment = Enum.TextYAlignment.Top }, b)
		local prix = UI.riche({ Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(172, 74), Text = `{UI.nombre(c.prix)} {Economie.SYMBOLE}`, TextSize = 19, TextColor3 = UI.JAUNE }, b)
		if c.robux then
			ProfilLocal.ecrirePrix(c.id, function(t)
				prix:texte(t)
			end)
		end
		local compte = UI.texte({ Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(172, 104), TextSize = 26 }, b)
		lignes[c.id] = { fond = b, compte = compte }
		UI.zone(b, function()
			if not enCours then
				choisir(c.id)
			end
		end)
	end
	UI.bouton("RETOUR À LA BOUTIQUE", UDim2.fromOffset(330, if UI.telephone() then 64 else 44), UDim2.fromOffset(0, 0), gauche, { taille = 18, ordre = 9, clic = function()
		aller("Boutique")
	end })

	local function hauteurListe()
		local n = 0
		for _, l in lignes do
			n += if l.fond.Visible then 1 else 0
		end
		gauche.CanvasSize = UDim2.fromOffset(0, n * 156 + 70)
	end

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(arg: any)
			enCours = false
			fermerRevelation()
			fermerDetails()
			local offert = Etat.coffreOffert
			Etat.coffreOffert = nil
			suite = offert ~= nil and ProfilLocal.coffres(offert) > 0
			choisir(if suite then offert :: string elseif Economie.coffre(arg) then arg else choisi)
			hauteurListe()
			if suite then
				task.spawn(ouvrir)
			end
		end,
		fermer = function()
			enCours, suite = false, false
			fermerRevelation()
		end,
		maj = function()
			maj()
			hauteurListe()
		end,
	}
end

return Coffres
