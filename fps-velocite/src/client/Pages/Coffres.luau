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
	local gauche = UI.boite({ Size = UDim2.new(0, 330, 1, -140), Position = UDim2.fromOffset(64, 104) }, panneaux)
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
	local cases: { Frame } = {}
	for i = 1, Economie.GARANTIE do
		local c = UI.cadre({ Size = UDim2.fromOffset(31, 8), Position = UDim2.fromOffset(24 + (i - 1) * 35, 512), BackgroundColor3 = UI.CLAIR }, droite)
		cases[i] = c
	end
	UI.texte({ Size = UDim2.new(1, -48, 0, 110), Position = UDim2.fromOffset(24, 540), Text = `Si tu as déjà l'objet, tu reçois des {Economie.MONNAIE} à la place : de {Economie.rarete("Commun").doublon} (Commun) à {UI.nombre(Economie.rarete("Ultime").doublon)} (Ultime). Les coffres se gagnent aussi avec le cadeau du jour et tous les {Economie.GAINS.COFFRE_TOUS_LES} niveaux.`, Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, droite)

	-- en bas au centre : nom et boutons
	local bas = UI.boite({ Size = UDim2.new(1, -410 - 412, 0, 190), Position = UDim2.new(0, 410, 1, -40), AnchorPoint = Vector2.new(0, 1) }, panneaux)
	local milieu = Vector2.new(0.5, 0)
	UI.panneau({ Size = UDim2.new(1, -20, 1, 28), Position = UDim2.fromOffset(10, -8), BackgroundTransparency = 0.12, ZIndex = 0 }, bas)
	local nom = UI.texte({ Size = UDim2.new(1, 0, 0, 50), Font = UI.TITRE, TextSize = 46, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local description = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 58), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, bas)
	local boutons = UI.boite({ Size = UDim2.fromOffset(700, 64), Position = UDim2.new(0.5, 0, 0, 112), AnchorPoint = milieu }, bas)
	-- petit téléphone : les trois boutons se serrent pour tenir entre les coffres et les chances
	local serre = UI.creer("UIScale", {}, boutons) :: UIScale
	local function serrer()
		serre.Scale = math.clamp((workspace.CurrentCamera.ViewportSize.X / UI.facteur() - 822 - 44) / 700, 0.6, 1)
	end
	serrer()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(serrer)

	-- la révélation
	local revelation = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, cadre)
	local bandeau = UI.cadre({ Size = UDim2.new(1, 0, 0, 250), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0) }, revelation)
	UI.fondu(bandeau, 1, 0.1, 90)
	local rRarete = UI.texte({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -226), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rNom = UI.texte({ Size = UDim2.new(1, 0, 0, 62), Position = UDim2.new(0, 0, 1, -204), Font = UI.TITRE, TextSize = 60, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rDetail = UI.riche({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -140), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, revelation)
	local rBoutons = UI.boite({ Size = UDim2.fromOffset(760, 54), Position = UDim2.new(0.5, 0, 1, -96), AnchorPoint = milieu }, revelation)
	local passer = UI.creer("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Visible = false }, cadre) :: TextButton
	local passerTexte = UI.texte({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -50), Text = "Clique pour accélérer", Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, passer)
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
		nom.TextColor3 = UI.BLANC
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
			l.fond.BackgroundColor3 = if id == choisi then UI.ACCENT else UI.PANNEAU
			local combien = ProfilLocal.coffres(id)
			l.compte.Text = if combien > 0 then `×{combien}` else ""
		end
		boutonOuvrir:texte(if n > 0 then `OUVRIR  (×{n})` else "OUVRIR")
		boutonOuvrir:actif(n > 0 and not enCours)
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

	bEquiper = UI.bouton("ÉQUIPER", UDim2.fromOffset(220, 54), UDim2.fromOffset(0, 0), rBoutons, { plein = true, taille = 22, clic = function()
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
	bEncore = UI.bouton("", UDim2.fromOffset(320, 54), UDim2.fromOffset(232, 0), rBoutons, { clic = function()
		revelation.Visible = false
		ouvrir()
	end })
	UI.bouton("RETOUR", UDim2.fromOffset(196, 54), UDim2.fromOffset(564, 0), rBoutons, { clic = function()
		fermerRevelation()
		choisir(choisi)
	end })

	for i, c in Economie.coffres() do
		local b = UI.cadre({ Size = UDim2.fromOffset(330, 146), LayoutOrder = i, ClipsDescendants = true }, gauche)
		UI.arrondi(b)
		Vignettes.coffre(UI.boite({ Size = UDim2.fromOffset(170, 130), Position = UDim2.fromOffset(4, 10) }, b), c.id)
		UI.texte({ Size = UDim2.fromOffset(150, 50), Position = UDim2.fromOffset(172, 20), Text = c.nom, TextSize = 21, TextWrapped = true, Fixe = true, TextYAlignment = Enum.TextYAlignment.Top }, b)
		UI.riche({ Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(172, 74), Text = `{UI.nombre(c.prix)} {Economie.SYMBOLE}`, TextSize = 19, TextColor3 = UI.JAUNE }, b)
		local compte = UI.texte({ Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(172, 104), TextSize = 26 }, b)
		lignes[c.id] = { fond = b, compte = compte }
		UI.zone(b, function()
			if not enCours then
				choisir(c.id)
			end
		end)
	end
	UI.bouton("RETOUR À LA BOUTIQUE", UDim2.fromOffset(330, 44), UDim2.fromOffset(0, 0), gauche, { taille = 18, ordre = 9, clic = function()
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
