--!strict
-- 🎫 LE PASS DE SAISON : à gauche où on en est, à droite la piste premium, en bas les 30 niveaux et leurs récompenses.
-- (les règles : shared/PassSaison.luau ; le serveur compte et donne : server/Profil.luau)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local PassSaison = require(ReplicatedStorage.Shared.PassSaison)
local Sons = require(ReplicatedStorage.Shared.Sons)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local DuelLocal = require(script.Parent.Parent.DuelLocal)
local HeureDoree = require(script.Parent.Parent.HeureDoree)
local Icones = require(script.Parent.Parent.Icones)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)
local Vignettes = require(script.Parent.Parent.Vignettes)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Pass = {}

local CENTRE = Enum.TextXAlignment.Center
local LARGE, ECART = 128, 8 -- une colonne par niveau
local VERROU = 0.55 -- pas encore atteint : plus sombre

type Case = { fond: Frame, trait: UIStroke, voile: Frame, coche: Frame, niveau: number, premium: boolean, objet: Economie.Objet? }

function Pass.creer(parent: Frame, message: (string, Color3?) -> (), aller: (string, any?) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local voileGauche = UI.cadre({ Size = UDim2.fromScale(0.45, 1), BackgroundColor3 = UI.FOND, ZIndex = 0 }, cadre)
	UI.fondu(voileGauche, 0.1, 1)

	-- à gauche : où j'en suis
	local titre = UI.texte({ Size = UDim2.fromOffset(560, 66), Position = UDim2.fromOffset(62, 88), Text = "PASS DE SAISON", Font = UI.TITRE, TextSize = 64 }, cadre)
	local niveau = UI.texte({ Size = UDim2.fromOffset(240, 30), Position = UDim2.fromOffset(64, 160), TextSize = 25 }, cadre)
	local reste = UI.texte({ Size = UDim2.fromOffset(220, 30), Position = UDim2.fromOffset(274, 160), Font = UI.TEXTE, TextSize = 19, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, cadre)
	local jauge = UI.jauge(UDim2.fromOffset(430, 8), UDim2.fromOffset(64, 196), cadre, UI.JAUNE)
	local points = UI.texte({ Size = UDim2.fromOffset(430, 24), Position = UDim2.fromOffset(64, 210), TextSize = 18 }, cadre)
	local comment = UI.texte({ Size = UDim2.fromOffset(430, 24), Position = UDim2.fromOffset(64, 236), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, Text = `Duel fini +{PassSaison.POINTS.DUEL}, victoire +{PassSaison.POINTS.VICTOIRE}, défi réussi +{PassSaison.POINTS.DEFI}` }, cadre)
	local heure = UI.texte({ Size = UDim2.fromOffset(430, 24), Position = UDim2.fromOffset(64, 262), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS }, cadre)
	local occupe = false
	local bouton: UI.Bouton
	bouton = UI.bouton("", UDim2.fromOffset(430, 60), UDim2.fromOffset(64, 300), cadre, { plein = true, couleur = UI.JAUNE, taille = 23, icone = "cadeau", clic = function()
		if occupe then
			return
		elseif PassSaison.aPrendre(ProfilLocal.donnees.pass) == 0 then
			if not DuelLocal.enDuel() and not DuelLocal.recherche then
				DuelLocal.chercher("1V1")
			end
			return
		end
		occupe = true
		local r = ProfilLocal.demander("pass")
		occupe = false
		if r.ok then
			Sons.jouer("partie_fin", { groupe = "Interface", volume = 0.7 })
			local n = r.combien or 0
			message(if n > 1 then `{n} récompenses récupérées !` else "Récompense récupérée !", UI.VERT)
		else
			message(r.message or "Le serveur ne répond pas, réessaie.", UI.ROUGE)
		end
	end })

	-- à droite : la piste premium
	local premium = UI.panneau({ Size = UDim2.fromOffset(392, 340), Position = UDim2.new(1, -64, 0, 104), AnchorPoint = Vector2.new(1, 0) }, cadre)
	UI.cadre({ Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = UI.JAUNE }, premium)
	local premiumTitre = UI.texte({ Size = UDim2.new(1, -48, 0, 40), Position = UDim2.fromOffset(24, 20), Text = "PREMIUM", Font = UI.TITRE, TextSize = 38, TextColor3 = UI.JAUNE }, premium)
	local arguments: { TextLabel } = {}
	for i = 1, 4 do
		Icones.creer(premium, "coche", 18, UI.JAUNE, { Position = UDim2.fromOffset(24, 77 + (i - 1) * 44) })
		arguments[i] = UI.texte({ Size = UDim2.new(1, -78, 0, 42), Position = UDim2.fromOffset(54, 66 + (i - 1) * 44), Font = UI.TEXTE, TextSize = 18, TextWrapped = true }, premium)
	end
	local acheter: UI.Bouton
	acheter = UI.bouton("", UDim2.new(1, -48, 0, 58), UDim2.new(0, 24, 1, -78), premium, { plein = true, couleur = UI.ACCENT, taille = 24, clic = function()
		if occupe or ProfilLocal.donnees.pass.premium then
			return
		end
		occupe = true
		local r = ProfilLocal.demander("passPremium")
		occupe = false
		if not r.ok then
			message(r.message or "Achat impossible.", UI.ROUGE)
		end
	end })

	-- au centre, sous l'objet montré : son nom
	local nomObjet = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 28), Position = UDim2.fromOffset(570, 468), TextSize = 22, TextXAlignment = CENTRE }, cadre))
	local sousObjet = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 22), Position = UDim2.fromOffset(570, 496), TextSize = 17, TextXAlignment = CENTRE }, cadre))

	-- en bas : les niveaux
	local bas = UI.boite({ Size = UDim2.new(1, -128, 0, 330), Position = UDim2.new(0, 64, 1, -30), AnchorPoint = Vector2.new(0, 1) }, cadre)
	local lignes: { Frame } = {}
	for i, nom in { "GRATUIT", "PREMIUM" } do
		local l = UI.cadre({ Size = UDim2.fromOffset(112, 132), Position = UDim2.fromOffset(0, 40 + (i - 1) * 140), BackgroundColor3 = UI.PANNEAU }, bas)
		UI.arrondi(l)
		UI.texte({ Size = UDim2.fromScale(1, 1), Text = nom, TextSize = 19, TextColor3 = if i == 2 then UI.JAUNE else UI.BLANC, TextXAlignment = CENTRE }, l)
		lignes[i] = l
	end
	local rail = UI.creer("ScrollingFrame", {
		Name = "Rail", Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(120, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(PassSaison.NIVEAUX * (LARGE + ECART), 0), ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 6, ScrollBarImageColor3 = UI.GRIS, ScrollBarImageTransparency = 0.3,
	}, bas) :: ScrollingFrame

	local cases: { Case } = {}
	local pastilles: { { fond: Frame, texte: TextLabel, trait: Frame } } = {}
	local numero = 0

	local function montrer(o: Economie.Objet)
		Vitrine.objet(o, 0.45)
		nomObjet.Text = o.nom
		sousObjet.Text = `{o.rarete}  ·  {Vignettes.genre(o)}`
		sousObjet.TextColor3 = Economie.rarete(o.rarete).couleur:Lerp(UI.BLANC, 0.25)
		for _, c in cases do
			c.fond.BackgroundColor3 = if c.objet == o then UI.LIGNE else UI.CLAIR
		end
	end

	local function creerCase(i: number, cadeau: PassSaison.Cadeau?, paye: boolean)
		local y = if paye then 180 else 40
		local fond = UI.cadre({ Name = `{if paye then "Premium" else "Gratuit"}{i}`, Size = UDim2.fromOffset(LARGE, 132), Position = UDim2.fromOffset((i - 1) * (LARGE + ECART), y), BackgroundColor3 = UI.CLAIR, BackgroundTransparency = if cadeau then 0 else 0.75, ClipsDescendants = true }, rail)
		UI.arrondi(fond)
		if not cadeau then
			return
		end
		local objet = Economie.objet(cadeau.objet)
		local coffre = Economie.coffre(cadeau.coffre)
		local couleur, texte = UI.GRIS, ""
		if objet then
			couleur, texte = Economie.rarete(objet.rarete).couleur, objet.nom
			local lueur = UI.cadre({ Size = UDim2.new(1, 0, 1, -30), BackgroundColor3 = couleur, ZIndex = 0 }, fond)
			UI.fondu(lueur, 1, 0.75, 90)
			Vignettes.image(UI.boite({ Size = UDim2.new(1, -8, 1, -38), Position = UDim2.fromOffset(4, 4) }, fond), objet)
		elseif coffre then
			couleur, texte = coffre.couleur, coffre.nom
			Icones.creer(fond, "coffres", 50, coffre.couleur:Lerp(UI.BLANC, 0.3), { Position = UDim2.new(0.5, 0, 0, 52), AnchorPoint = Vector2.new(0.5, 0.5) })
		elseif cadeau.bon then
			couleur, texte = Economie.rarete(cadeau.bon).couleur, `{cadeau.bon} au choix`
			local lueur = UI.cadre({ Size = UDim2.new(1, 0, 1, -30), BackgroundColor3 = couleur, ZIndex = 0 }, fond)
			UI.fondu(lueur, 1, 0.75, 90)
			Icones.creer(fond, "record", 50, couleur:Lerp(UI.BLANC, 0.25), { Position = UDim2.new(0.5, 0, 0, 52), AnchorPoint = Vector2.new(0.5, 0.5) })
		else
			couleur, texte = UI.JAUNE, Economie.MONNAIE
			UI.riche({ Size = UDim2.new(1, 0, 0, 104), Text = `{cadeau.eclats} {Economie.SYMBOLE}`, TextSize = 27, TextColor3 = UI.JAUNE, TextXAlignment = CENTRE }, fond)
		end
		UI.cadre({ Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = couleur }, fond)
		UI.texte({ Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 1, -28), Text = texte, TextSize = 15, TextXAlignment = CENTRE, TextTruncate = Enum.TextTruncate.AtEnd }, fond)
		local voile = UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = VERROU, ZIndex = 5 }, fond)
		local coche = UI.cadre({ Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -6, 0, 6), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = UI.VERT, ZIndex = 6, Visible = false }, fond)
		UI.arrondi(coche)
		Icones.creer(coche, "coche", 20, UI.FOND, { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 7 })
		local case: Case = { fond = fond, trait = UI.contour(fond, UI.JAUNE, 1, 3), voile = voile, coche = coche, niveau = i, premium = paye, objet = objet }
		table.insert(cases, case)
		UI.zone(fond, function()
			if objet then
				montrer(objet)
			elseif cadeau.bon then
				message(`Un bon : tu choisis l'objet {cadeau.bon} que tu veux dans l'arsenal.`)
			elseif coffre then
				message(`{coffre.nom} : {coffre.description}`)
			end
		end)
	end

	local function construire()
		UI.vider(rail)
		table.clear(cases)
		table.clear(pastilles)
		local r = PassSaison.recompenses(numero)
		for i = 1, PassSaison.NIVEAUX do
			local x = (i - 1) * (LARGE + ECART)
			local trait = UI.cadre({ Size = UDim2.fromOffset(LARGE + ECART, 4), Position = UDim2.fromOffset(x, 14), BackgroundColor3 = UI.CLAIR }, rail)
			local fond = UI.cadre({ Size = UDim2.fromOffset(44, 30), Position = UDim2.fromOffset(x + LARGE / 2 - 22, 1), BackgroundColor3 = UI.CLAIR, ZIndex = 2 }, rail)
			UI.arrondi(fond)
			pastilles[i] = { fond = fond, trait = trait, texte = UI.texte({ Size = UDim2.fromScale(1, 1), Text = tostring(i), TextSize = 18, TextXAlignment = CENTRE, ZIndex = 3 }, fond) }
			creerCase(i, r.gratuit[i], false)
			if VentesRobux.visible(VentesRobux.PASS_SAISON) then
				creerCase(i, r.premium[i], true)
			end
		end
	end

	local function maj()
		local p = ProfilLocal.donnees.pass
		local n = p.numero or PassSaison.numero(os.time())
		if n ~= numero then
			numero = n
			if #cases > 0 then -- (la saison change pendant qu'il regarde)
				construire()
			end
		end
		local atteint, dans, pour = PassSaison.niveau(p.points or 0)
		local fini = atteint >= PassSaison.NIVEAUX
		niveau.Text = `Niveau {atteint} / {PassSaison.NIVEAUX}`
		local jours = PassSaison.reste(os.time())
		reste.Text = if jours > 1 then `encore {jours} jours` else "dernier jour !"
		jauge:regler(dans / pour, 0.3)
		points.Text = if fini then "Tu as fini le pass, bravo !" else `{dans} / {pour} points`
		local texteHeure, maintenant = HeureDoree.texte()
		heure.Text, heure.TextColor3 = texteHeure, if maintenant then UI.JAUNE else UI.GRIS
		local attente = PassSaison.aPrendre(p)
		bouton:couleur(if attente > 0 then UI.JAUNE else UI.ACCENT)
		bouton:texte(if attente > 1 then `TOUT RÉCUPÉRER ({attente})` elseif attente == 1 then "RÉCUPÉRER" else "JOUER EN 1V1")
		bouton:actif(attente > 0 or not DuelLocal.enDuel())
		for i, x in pastilles do
			local ok = i <= atteint
			x.fond.BackgroundColor3 = if ok then UI.JAUNE else UI.CLAIR
			x.texte.TextColor3 = if ok then UI.FOND else UI.GRIS
			x.trait.BackgroundColor3 = if ok then UI.JAUNE else UI.CLAIR
		end
		for _, c in cases do
			local ok = c.niveau <= atteint and (not c.premium or p.premium == true)
			local pris = ok and c.niveau <= ((if c.premium then p.payant else p.gratuit) or 0)
			c.voile.BackgroundTransparency = if pris then 0.45 elseif ok then 1 else VERROU
			c.coche.Visible = pris
			c.trait.Transparency = if ok and not pris then 0 else 1
		end
		-- la piste premium
		local vente = VentesRobux.visible(VentesRobux.PASS_SAISON)
		premium.Visible, lignes[2].Visible = vente, vente
		local a = p.premium == true
		premiumTitre.Text = if a then "PREMIUM ACTIF" else "PREMIUM"
		acheter:actif(not a)
		if a then
			acheter:texte("MERCI !")
		else
			ProfilLocal.ecrirePrix(VentesRobux.PASS_SAISON, function(t)
				if not ProfilLocal.donnees.pass.premium then
					acheter:texte(t)
				end
			end)
		end
		local r = PassSaison.recompenses(numero).premium
		local ailes, skin = Economie.objet(r[1].objet), Economie.objet(r[5].objet)
		arguments[1].Text = if ailes then `{ailes.nom}, seulement ici` else ""
		arguments[2].Text = if skin then `{skin.nom} sur tes 4 armes` else ""
		arguments[3].Text = "Un Légendaire de ton choix"
		arguments[4].Text = "Tes niveaux déjà atteints comptent"
	end

	local function disposer()
		local petit = UI.telephone()
		local dy = if petit then -16 else 0
		titre.Position = UDim2.fromOffset(62, 88 + dy)
		niveau.Position, reste.Position = UDim2.fromOffset(64, 160 + dy), UDim2.fromOffset(274, 160 + dy)
		jauge.fond.Position, points.Position = UDim2.fromOffset(64, 196 + dy), UDim2.fromOffset(64, 210 + dy)
		comment.Position, heure.Position = UDim2.fromOffset(64, 237 + dy), UDim2.fromOffset(64, 263 + dy)
		bouton.objet.Position = UDim2.fromOffset(64, 300 + dy)
		bas.Position = UDim2.new(0, 64, 1, if petit then -8 else -30)
		premium.Position = UDim2.new(1, if petit then -24 else -64, 0, if petit then 74 else 104)
		local milieu = (64 + 430 + workspace.CurrentCamera.ViewportSize.X / UI.facteur() - (if petit then 24 else 64) - 392) / 2
		nomObjet.Position, sousObjet.Position = UDim2.fromOffset(milieu - 250, if petit then 372 else 468), UDim2.fromOffset(milieu - 250, if petit then 398 else 496)
	end
	disposer()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(disposer)

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(_: any)
			Vitrine.decalage, Vitrine.hauteur, Vitrine.recul = 0.02, 0.175, 1.25
			numero = ProfilLocal.donnees.pass.numero or PassSaison.numero(os.time())
			construire()
			maj()
			local atteint = PassSaison.niveau(ProfilLocal.donnees.pass.points or 0)
			rail.CanvasPosition = Vector2.new(math.max(0, (atteint - 2) * (LARGE + ECART)) * UI.facteur(), 0)
			-- la plus belle récompense à regarder en premier
			local r = PassSaison.recompenses(numero)
			local premiere = if VentesRobux.visible(VentesRobux.PASS_SAISON) then r.premium[1] else r.gratuit[PassSaison.NIVEAUX]
			local o = Economie.objet(premiere.objet)
			if o then
				montrer(o)
			end
		end,
		fermer = function()
			UI.vider(rail)
			table.clear(cases)
			table.clear(pastilles)
		end,
		maj = maj,
	}
end

return Pass
