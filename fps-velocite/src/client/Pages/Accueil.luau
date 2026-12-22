--!strict
-- 🏠 ACCUEIL : le titre, JOUER, le choix de la carte, le cadeau et les défis du jour

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Parcours = require(ReplicatedStorage.Shared.Parcours)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Cartes = require(script.Parent.Parent.CartesUI)
local Etat = require(script.Parent.Parent.Etat)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local Icones = require(script.Parent.Parent.Icones)
local UI = require(script.Parent.Parent.UI)
local Vitrine = require(script.Parent.Parent.Vitrine)

local Accueil = {}

local ASTUCES = {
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
}

-- L'icône d'un défi, selon ce qu'il compte
local ICONES: { [string]: string } = {
	elims = "tir", tetes = "tete", parties = "parties", podiums = "victoire", series = "serie", elims_air = "air", elims_style = "enchainement",
	saut_mural = "mur", grappin = "grappin", glisse = "glisse", trampoline = "trampoline", parcours = "parcours", enchainements = "enchainement",
}
local function iconeDefi(mesure: string): string
	local arme = string.match(mesure, "^elims_(.+)$")
	return if arme and Armes.liste[arme] then arme else ICONES[mesure] or "record"
end

function Accueil.creer(parent: Frame, message: (string, Color3?) -> (), jouer: () -> (), enPartie: () -> boolean, aller: (string) -> ())
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)

	local voile = UI.cadre({ Size = UDim2.fromScale(0.45, 1), BackgroundColor3 = UI.FOND, ZIndex = 0 }, cadre)
	UI.fondu(voile, 0.1, 1)

	-- à gauche : le jeu, l'arène en cours, JOUER
	UI.texte({ Size = UDim2.fromOffset(600, 104), Position = UDim2.fromOffset(60, 92), Text = "VÉLOCITÉ", Font = UI.TITRE, TextSize = 122 }, cadre)
	local lieu = UI.texte({ Size = UDim2.fromOffset(420, 32), Position = UDim2.fromOffset(64, 214), TextSize = 27 }, cadre)
	local lieuDesc = UI.texte({ Size = UDim2.fromOffset(340, 48), Position = UDim2.fromOffset(64, 248), Font = UI.TEXTE, TextSize = 18, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local boutonJouer = UI.bouton("JOUER", UDim2.fromOffset(340, 84), UDim2.fromOffset(64, 316), cadre, { plein = true, taille = 40, icone = "jouer", clic = jouer })
	local boutonEntrainement = UI.bouton("ENTRAÎNEMENT", UDim2.fromOffset(340, 54), UDim2.fromOffset(64, 410), cadre, { taille = 21, icone = "parcours", clic = function()
		if Etat.entrainement then
			Remotes.Entrainement:FireServer("quitter")
			aller("")
		else
			aller("Entrainement")
		end
	end })
	local astuce = UI.texte({ Size = UDim2.fromOffset(340, 66), Position = UDim2.fromOffset(64, 482), Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)

	-- au centre : l'arme en main, dans le studio
	local armeMontree = ""
	local nomArme = UI.ombre(UI.texte({ Size = UDim2.fromOffset(500, 30), Position = UDim2.fromOffset(500, 572), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center }, cadre))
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
			Vitrine.arme(arme, skin.id, 0.6)
		end
	end

	-- on ne parle des fichiers importés que s'il y a un problème
	local etatSons = UI.texte({ Size = UDim2.fromOffset(340, 40), Position = UDim2.fromOffset(64, 478), Font = UI.TEXTE, TextSize = 15, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local etatArmes = UI.texte({ Size = UDim2.fromOffset(340, 40), Position = UDim2.fromOffset(64, 520), Font = UI.TEXTE, TextSize = 15, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local etatDecors = UI.texte({ Size = UDim2.fromOffset(340, 40), Position = UDim2.fromOffset(64, 562), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.JAUNE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local function majEtats()
		local texteDecors = ReplicatedStorage:GetAttribute("MessageDecors")
		etatDecors.Text = if typeof(texteDecors) == "string" then texteDecors else ""
		etatDecors.Visible = etatDecors.Text ~= ""
		local e = Sons.etat()
		etatSons.Visible = e ~= "ok" and e ~= "chargement"
		etatSons.Text, etatSons.TextColor3 = Sons.explication(), if e == "aucun" then UI.JAUNE else UI.ROUGE
		local forme = Assembleur.problemeForme()
		local etat, texteArmes = ReplicatedStorage:GetAttribute("EtatArmes"), ReplicatedStorage:GetAttribute("MessageArmes")
		if forme then
			etat, texteArmes = "probleme", forme
		end
		etatArmes.Visible = etat ~= "ok" and etat ~= "chargement" and etat ~= nil
		etatArmes.Text = if typeof(texteArmes) == "string" then texteArmes else ""
		etatArmes.TextColor3 = UI.JAUNE
		astuce.Visible = not (etatDecors.Visible or etatSons.Visible or etatArmes.Visible)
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

	-- en bas : les cartes
	local titreCartes = UI.texte({ Size = UDim2.fromOffset(570, 26), Position = UDim2.new(0, 64, 1, -280), TextSize = 21 }, cadre)
	-- le mode de jeu (quand on est seul, on le choisit ; sinon les deux alternent)
	local boutonsMode: { [string]: UI.Bouton } = {}
	for i, id in Modes.ORDRE do
		local mode = Modes.liste[id]
		boutonsMode[id] = UI.bouton(mode.nom, UDim2.fromOffset(150, 34), UDim2.new(0, 64 + 588 + (i - 1) * 158, 1, -286), cadre, { taille = 17, plein = true, icone = if id == "Surtension" then "eclair" else "tir", clic = function()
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
	local function majMode()
		for id, b in boutonsMode do
			b:couleur(if id == Modes.actuel().id then UI.ACCENT else UI.CLAIR)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Mode"):Connect(majMode)
	majMode()
	local rangee = UI.boite({ Size = UDim2.fromOffset(900, 204), Position = UDim2.new(0, 64, 1, -40), AnchorPoint = Vector2.new(0, 1) }, cadre)
	UI.liste(rangee, false, 12)
	local tuiles: { [string]: Cartes.Tuile } = {}
	local function majCartes()
		local seul = #Players:GetPlayers() == 1
		local actuelle = ReplicatedStorage:GetAttribute("Carte")
		titreCartes.Text = if seul then "Choisis ton arène" else "Arènes (vote à la fin de chaque partie)"
		for id, t in tuiles do
			t:marquer(id == actuelle, "")
		end
		lieu.Text = tostring(ReplicatedStorage:GetAttribute("NomCarte") or "")
		lieuDesc.Text = tostring(ReplicatedStorage:GetAttribute("CarteDesc_" .. tostring(actuelle)) or "")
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
	Players.PlayerAdded:Connect(majCartes)
	Players.PlayerRemoving:Connect(function()
		task.defer(majCartes)
	end)
	creerCartes()

	-- à droite, sur toute la hauteur : les défis, puis le cadeau
	local droite = UI.panneau({ Size = UDim2.new(0, 392, 1, -144), Position = UDim2.new(1, -64, 0, 104), AnchorPoint = Vector2.new(1, 0) }, cadre)
	UI.section("Défis du jour", UDim2.fromOffset(24, 20), droite)
	type Ligne = { texte: TextLabel, gain: UI.Riche, compte: TextLabel, jauge: UI.Jauge, icone: Frame, montre: string }
	local lignes: { Ligne } = {}
	for i = 1, 3 do
		local l = UI.boite({ Size = UDim2.new(1, -48, 0, 92), Position = UDim2.fromOffset(24, 62 + (i - 1) * 100) }, droite)
		UI.filet(UDim2.new(), UDim2.new(1, 0, 0, 1), l)
		lignes[i] = {
			montre = "",
			icone = UI.cadre({ Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(0, 20), BackgroundColor3 = UI.CLAIR }, l),
			texte = UI.texte({ Size = UDim2.new(1, -62, 0, 24), Position = UDim2.fromOffset(62, 14), Font = UI.TEXTE, TextSize = 18 }, l),
			gain = UI.riche({ Size = UDim2.fromOffset(90, 24), Position = UDim2.new(1, 0, 0, 40), AnchorPoint = Vector2.new(1, 0), TextSize = 19, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, l),
			compte = UI.texte({ Size = UDim2.fromOffset(90, 22), Position = UDim2.fromOffset(62, 41), TextSize = 17, TextColor3 = UI.GRIS }, l),
			jauge = UI.jauge(UDim2.new(1, -62, 0, 5), UDim2.fromOffset(62, 69), l, UI.BLANC),
		}
	end

	UI.section("Cadeau du jour", UDim2.new(0, 24, 1, -310), droite)
	local cases: { { fond: Frame, jour: TextLabel, gain: UI.Riche } } = {}
	for i, cadeau in Economie.CADEAUX do
		local dernier = i == #Economie.CADEAUX
		local c = UI.cadre({ Size = UDim2.fromOffset(if dernier then 168 else 80, 72), Position = UDim2.new(0, 24 + ((i - 1) % 4) * 88, 1, -268 + ((i - 1) // 4) * 80), BackgroundColor3 = UI.CLAIR }, droite)
		UI.arrondi(c)
		local j = UI.texte({ Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(9, 9), TextSize = 15, Font = UI.TEXTE, TextColor3 = UI.GRIS }, c)
		local g = UI.riche({ Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(9, 32), Text = `{cadeau.eclats} {Economie.SYMBOLE}`, TextSize = 21 }, c)
		if cadeau.coffre then
			Icones.creer(c, "coffres", if dernier then 34 else 20, UI.JAUNE, { Position = UDim2.new(1, -8, 0, if dernier then 19 else 7), AnchorPoint = Vector2.new(1, 0) })
		end
		cases[i] = { fond = c, jour = j, gain = g }
	end
	local boutonCadeau: UI.Bouton
	boutonCadeau = UI.bouton("", UDim2.new(1, -48, 0, 56), UDim2.new(0, 24, 1, -80), droite, { plein = true, couleur = UI.JAUNE, taille = 21, icone = "cadeau", clic = function()
		boutonCadeau:actif(false)
		local r = ProfilLocal.demander("cadeau")
		if r.ok then
			Sons.jouer("serie", { groupe = "Interface" })
			message("Cadeau récupéré ! Reviens demain pour le suivant.")
		else
			message(r.message or "Pas de cadeau pour l'instant.", UI.ROUGE)
		end
	end })

	local function maj()
		boutonJouer:texte(if enPartie() then "REPRENDRE" else "JOUER")
		local d = ProfilLocal.donnees
		-- un nouveau joueur : on lui propose le tutoriel, et ce qu'il rapporte
		local nouveau = (d.stats.medaille_Decouverte or 0) == 0
		boutonEntrainement:texte(if Etat.entrainement then "QUITTER L'ENTRAÎNEMENT" elseif nouveau then `APPRENDRE À JOUER   +{Parcours.liste[1].gains[3]} {Economie.SYMBOLE}` else "ENTRAÎNEMENT")
		local prochain = if d.cadeauDispo then d.cadeauSerie % #Economie.CADEAUX + 1 else d.cadeauSerie
		for i, c in cases do
			local pris = if d.cadeauDispo then i < prochain else i <= prochain
			local maintenant = i == prochain and d.cadeauDispo
			c.fond.BackgroundColor3 = if maintenant then UI.LIGNE else UI.CLAIR
			c.fond.BackgroundTransparency = if pris then 0.6 else 0
			c.jour.Text = if pris then "Pris" elseif maintenant then "Aujourd'hui" else `Jour {i}`
			c.gain:couleur(if pris then UI.GRIS else UI.BLANC)
		end
		boutonCadeau:actif(d.cadeauDispo)
		boutonCadeau:texte(if d.cadeauDispo then "RÉCUPÉRER MON CADEAU" elseif ProfilLocal.recu then "REVIENS DEMAIN !" else "…")
		for i, defi in Economie.defis(Economie.jour(os.time())) do
			local l = lignes[i]
			local fait = math.min(defi.but, d.defis[defi.mesure] or 0)
			local fini = d.defisPris[defi.id] == true
			l.texte.Text = defi.texte
			l.texte.TextColor3 = if fini then UI.VERT else UI.BLANC
			l.gain:texte(if fini then "" else `+{defi.gain} {Economie.SYMBOLE}`)
			local icone = if fini then "coche" else iconeDefi(defi.mesure)
			if l.montre ~= icone then
				l.montre = icone
				UI.vider(l.icone)
				Icones.carre(l.icone, icone, if Armes.liste[icone] then 42 else 28, if fini then UI.VERT else UI.BLEU, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			end
			l.compte.Text = if fini then "Fait" else `{fait} / {defi.but}`
			l.compte.TextColor3 = if fini then UI.VERT else UI.GRIS
			l.jauge.barre.BackgroundColor3 = if fini then UI.VERT else UI.BLANC
			l.jauge:regler(if fini then 1 else fait / defi.but, 0.3)
		end
	end

	return {
		cadre = cadre,
		vitrine = true,
		ouvrir = function(_: any)
			Vitrine.decalage = 0.12
			majCartes()
			maj()
			montrerArme(true)
		end,
		fermer = function() end,
		maj = function()
			maj()
			montrerArme(false)
		end,
	}
end

return Accueil
