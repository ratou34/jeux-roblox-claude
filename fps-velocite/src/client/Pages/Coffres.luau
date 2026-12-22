--!strict
-- 🎁 COFFRES : choisir, acheter, ouvrir. Les chances affichées sont exactement celles du serveur
-- (tout est dans shared/Economie.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Sons = require(ReplicatedStorage.Shared.Sons)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Coffres = {}

local function pourcent(v: number): string
	local t = if v == math.floor(v) then tostring(v) else string.format("%.1f", v)
	return (string.gsub(t, "%.", ",")) .. " %"
end

function Coffres.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> (), pleinEcran: (boolean) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local choisi = Economie.coffres()[1].id
	local enCours = false

	local panneaux = UI.boite({ Size = UDim2.fromScale(1, 1) }, cadre)

	-- à gauche : les trois coffres
	local gauche = UI.boite({ Size = UDim2.new(0, 330, 1, -140), Position = UDim2.fromOffset(40, 104) }, panneaux)
	UI.liste(gauche, true, 14)
	type Ligne = { trait: UIStroke, compte: TextLabel }
	local lignes: { [string]: Ligne } = {}

	-- à droite : le contenu
	local droite = UI.panneau({ Size = UDim2.fromOffset(380, 560), Position = UDim2.new(1, -40, 0, 104), AnchorPoint = Vector2.new(1, 0) }, panneaux)
	local titre = UI.section("CHANCES", UDim2.fromOffset(20, 18), droite, UI.MAGENTA)
	local barres: { [string]: { ligne: Frame, jauge: UI.Jauge, texte: TextLabel } } = {}
	for i, nom in Economie.ORDRE_RARETES do
		local r = Economie.rarete(nom)
		local l = UI.boite({ Size = UDim2.new(1, -40, 0, 46), Position = UDim2.fromOffset(20, 54 + (i - 1) * 50) }, droite)
		UI.texte({ Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.fromOffset(0, 4), Text = nom, TextColor3 = r.couleur }, l)
		local t = UI.texte({ Size = UDim2.fromScale(1, 0) + UDim2.fromOffset(0, 20), Position = UDim2.fromOffset(0, 4), TextXAlignment = Enum.TextXAlignment.Right }, l)
		barres[nom] = { ligne = l, jauge = UI.jauge(UDim2.new(1, 0, 0, 6), UDim2.fromOffset(0, 30), l, r.couleur), texte = t }
	end
	UI.section("GARANTIE", UDim2.fromOffset(20, 366), droite, UI.JAUNE)
	local garantie = UI.texte({ Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 394), Font = UI.TEXTE, TextSize = 14, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, droite)
	local cases: { Frame } = {}
	for i = 1, Economie.GARANTIE do
		local c = UI.cadre({ Size = UDim2.fromOffset(28, 10), Position = UDim2.fromOffset(20 + (i - 1) * 34, 442), BackgroundColor3 = UI.CLAIR }, droite)
		UI.arrondi(c, 3)
		cases[i] = c
	end
	UI.texte({ Size = UDim2.new(1, -40, 0, 74), Position = UDim2.fromOffset(20, 468), Text = `Si tu as déjà l'objet, tu reçois des {Economie.MONNAIE} à la place : de {Economie.rarete("Commun").doublon} (Commun) à {UI.nombre(Economie.rarete("Ultime").doublon)} (Ultime). Les coffres se gagnent aussi avec le cadeau du jour et tous les {Economie.GAINS.COFFRE_TOUS_LES} niveaux.`, Font = UI.TEXTE, TextSize = 13, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, droite)

	-- en bas au centre : nom et boutons
	local bas = UI.boite({ Size = UDim2.new(1, -390 - 440, 0, 176), Position = UDim2.new(0, 390, 1, -36), AnchorPoint = Vector2.new(0, 1) }, panneaux)
	local milieu = Vector2.new(0.5, 0)
	local nom = UI.texte({ Size = UDim2.new(1, 0, 0, 36), Font = UI.TITRE, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local description = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 42), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local boutons = UI.boite({ Size = UDim2.fromOffset(700, 64), Position = UDim2.new(0.5, 0, 0, 92), AnchorPoint = milieu }, bas)

	-- la révélation
	local revelation = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, cadre)
	local bandeau = UI.cadre({ Size = UDim2.new(1, 0, 0, 250), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0) }, revelation)
	UI.fondu(bandeau, 1, 0.1, 90)
	local rRarete = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -226), Font = UI.TITRE, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rNom = UI.texte({ Size = UDim2.new(1, 0, 0, 54), Position = UDim2.new(0, 0, 1, -200), Font = UI.TITRE, TextSize = 44, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rDetail = UI.texte({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -140), Font = UI.TEXTE, TextSize = 16, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rBoutons = UI.boite({ Size = UDim2.fromOffset(760, 54), Position = UDim2.new(0.5, 0, 1, -96), AnchorPoint = milieu }, revelation)
	local passer = UI.creer("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Visible = false }, cadre) :: TextButton
	local passerTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -50), Text = "Clique pour accélérer", Font = UI.TEXTE, TextSize = 14, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, passer)
	passerTexte.TextTransparency = 0.2
	passer.Activated:Connect(Vitrine.passer)

	local gagne: Economie.Objet? = nil
	local ouvrir: () -> ()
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
		nom.TextColor3 = c.couleur
		description.Text = c.description
		titre.Text = "CHANCES"
		for _, rarete in Economie.ORDRE_RARETES do
			local chance = c.chances[rarete] or 0
			local b = barres[rarete]
			b.texte.Text = if chance > 0 then pourcent(chance) else "—"
			b.texte.TextColor3 = if chance > 0 then UI.BLANC else UI.GRIS
			b.jauge:regler(math.sqrt(chance / 100), 0.25)
		end
		local compte = ProfilLocal.donnees.garantie[c.id] or 0
		local reste = Economie.GARANTIE - compte
		garantie.Text = if reste <= 1 then "Le prochain coffre donne un objet Légendaire ou mieux, c'est sûr !" else `Un objet Légendaire (ou mieux) garanti dans {reste} coffres au plus.`
		for i, k in cases do
			k.BackgroundColor3 = if i <= compte then UI.JAUNE else UI.CLAIR
		end
		for id, l in lignes do
			l.trait.Transparency = if id == choisi then 0 else 0.7
			l.trait.Thickness = if id == choisi then 3 else 1.5
			local combien = ProfilLocal.coffres(id)
			l.compte.Text = if combien > 0 then `×{combien}` else ""
		end
		boutonOuvrir:texte(if n > 0 then `OUVRIR  (×{n})` else "OUVRIR")
		boutonOuvrir:actif(n > 0 and not enCours)
		boutonOuvrir:couleur(c.couleur)
		boutonUn:texte(`ACHETER ×1   {UI.nombre(c.prix)} {Economie.SYMBOLE}`)
		boutonUn:actif(ProfilLocal.eclats() >= c.prix)
		boutonCinq:texte(`×5   {UI.nombre(c.prix * 5)} {Economie.SYMBOLE}`)
		boutonCinq:actif(ProfilLocal.eclats() >= c.prix * 5)
		bEncore:texte(if n > 0 then `OUVRIR LE SUIVANT  (×{n})` else "PLUS DE COFFRE")
		bEncore:actif(n > 0)
	end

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
	end

	local function acheter(combien: number)
		if enCours then
			return
		end
		enCours = true
		local r = ProfilLocal.demander("acheterCoffre", choisi, combien)
		enCours = false
		if r.ok then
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
		Vitrine.ouvrirCoffre(choisi, ob, function()
			enCours = false
			passer.Visible = false
			gagne = ob
			local rarete = Economie.rarete(ob.rarete)
			rRarete.Text = `{UI.majuscules(ob.rarete)}  ·  {UI.majuscules(Vignettes.genre(ob))}`
			rRarete.TextColor3 = rarete.couleur
			rNom.Text = UI.majuscules(ob.nom)
			rDetail.Text = if r.doublon then `Tu l'avais déjà : +{UI.nombre(r.doublon)} {Economie.SYMBOLE}` elseif r.garanti then "Garantie Légendaire ! " .. ob.description else ob.description
			rDetail.TextColor3 = if r.doublon then UI.JAUNE else UI.GRIS
			revelation.Visible = true
			rNom.TextTransparency, rRarete.TextTransparency, rDetail.TextTransparency = 1, 1, 1
			UI.anim(rNom, 0.4, { TextTransparency = 0 })
			UI.anim(rRarete, 0.4, { TextTransparency = 0 })
			UI.anim(rDetail, 0.7, { TextTransparency = 0 })
			bEquiper:actif(ProfilLocal.equipe(ProfilLocal.emplacement(ob)) ~= ob.cle)
			bEquiper:texte("ÉQUIPER")
			maj()
		end)
	end

	boutonOuvrir = UI.bouton("OUVRIR", UDim2.fromOffset(260, 60), UDim2.fromOffset(0, 0), boutons, { plein = true, taille = 20, clic = function()
		ouvrir()
	end })
	boutonUn = UI.bouton("", UDim2.fromOffset(240, 60), UDim2.fromOffset(272, 0), boutons, { couleur = UI.JAUNE, clic = function()
		acheter(1)
	end })
	boutonCinq = UI.bouton("", UDim2.fromOffset(176, 60), UDim2.fromOffset(524, 0), boutons, { couleur = UI.JAUNE, taille = 15, clic = function()
		acheter(5)
	end })

	bEquiper = UI.bouton("ÉQUIPER", UDim2.fromOffset(220, 54), UDim2.fromOffset(0, 0), rBoutons, { plein = true, couleur = UI.VERT, taille = 18, clic = function()
		local ob = gagne
		if ob then
			local r = ProfilLocal.demander("equiper", ProfilLocal.emplacement(ob), ob.cle)
			if r.ok then
				bEquiper:texte("ÉQUIPÉ")
				bEquiper:actif(false)
				Sons.jouer("changer_arme", { groupe = "Interface" })
			end
		end
	end })
	bEncore = UI.bouton("", UDim2.fromOffset(320, 54), UDim2.fromOffset(232, 0), rBoutons, { couleur = UI.MAGENTA, clic = function()
		revelation.Visible = false
		ouvrir()
	end })
	UI.bouton("RETOUR", UDim2.fromOffset(196, 54), UDim2.fromOffset(564, 0), rBoutons, { couleur = UI.GRIS, clic = function()
		fermerRevelation()
		choisir(choisi)
	end })

	for i, c in Economie.coffres() do
		local b = UI.cadre({ Size = UDim2.fromOffset(330, 150), LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, gauche)
		UI.arrondi(b, 10)
		UI.degrade(b, c.couleur2:Lerp(Color3.new(0, 0, 0), 0.35), c.couleur:Lerp(Color3.new(0, 0, 0), 0.65), 20)
		local trait = UI.contour(b, c.couleur, 0.7)
		Vignettes.coffre(UI.boite({ Size = UDim2.fromOffset(170, 130), Position = UDim2.fromOffset(4, 10) }, b), c.id)
		UI.texte({ Size = UDim2.fromOffset(150, 44), Position = UDim2.fromOffset(172, 24), Text = c.nom, TextSize = 18, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, b)
		UI.texte({ Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(172, 74), Text = `{UI.nombre(c.prix)} {Economie.SYMBOLE}`, TextColor3 = UI.JAUNE }, b)
		local compte = UI.texte({ Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(172, 104), TextSize = 24, TextColor3 = UI.VERT }, b)
		lignes[c.id] = { trait = trait, compte = compte }
		UI.zone(b, function()
			if not enCours then
				choisir(c.id)
			end
		end)
	end
	UI.bouton("RETOUR À LA BOUTIQUE", UDim2.fromOffset(330, 42), UDim2.fromOffset(0, 0), gauche, { couleur = UI.GRIS, taille = 14, ordre = 9, clic = function()
		aller("Boutique")
	end })

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(arg: any)
			enCours = false
			fermerRevelation()
			choisir(if Economie.coffre(arg) then arg else choisi)
		end,
		fermer = function()
			enCours = false
			fermerRevelation()
		end,
		maj = maj,
	}
end

return Coffres
