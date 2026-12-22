--!strict
-- 🏠 ACCUEIL : le titre, JOUER, le choix de la carte, le cadeau et les défis du jour

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Cartes = require(script.Parent.Parent.CartesUI)
local ProfilLocal = require(script.Parent.Parent.ProfilLocal)
local UI = require(script.Parent.Parent.UI)

local Accueil = {}

local ASTUCES = {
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

function Accueil.creer(parent: Frame, message: (string, Color3?) -> (), jouer: () -> (), enPartie: () -> boolean)
	local cadre = UI.boite({ Size = UDim2.fromScale(1, 1), Visible = false }, parent)
	local voile = UI.cadre({ Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 0 }, cadre)
	UI.creer("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, voile)

	local titre = UI.texte({ Size = UDim2.fromOffset(900, 110), Position = UDim2.fromOffset(76, 128), Text = "VÉLOCITÉ", Font = UI.TITRE, TextSize = 92 }, cadre)
	UI.creer("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, UI.CYAN), ColorSequenceKeypoint.new(0.55, UI.BLANC), ColorSequenceKeypoint.new(1, UI.MAGENTA) }), Rotation = 12 }, titre)
	local trait = UI.cadre({ Size = UDim2.fromOffset(420, 3), Position = UDim2.fromOffset(82, 244), BackgroundColor3 = UI.CYAN }, cadre)
	UI.fondu(trait, 0, 1)
	local lieu = UI.texte({ Size = UDim2.fromOffset(700, 26), Position = UDim2.fromOffset(82, 258), TextSize = 20 }, cadre)
	local lieuDesc = UI.texte({ Size = UDim2.fromOffset(620, 22), Position = UDim2.fromOffset(82, 288), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS }, cadre)

	local boutonJouer = UI.bouton("JOUER", UDim2.fromOffset(400, 88), UDim2.fromOffset(80, 340), cadre, { plein = true, police = UI.TITRE, taille = 34, clic = jouer })
	local astuce = UI.texte({ Size = UDim2.fromOffset(640, 20), Position = UDim2.fromOffset(82, 446), Font = UI.TEXTE, TextSize = 15, TextColor3 = UI.GRIS }, cadre)

	-- état des fichiers importés : on dit clairement ce qui manque
	local etatSons = UI.texte({ Size = UDim2.fromOffset(560, 34), Position = UDim2.fromOffset(82, 476), Font = UI.TEXTE, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local etatArmes = UI.texte({ Size = UDim2.fromOffset(560, 36), Position = UDim2.fromOffset(82, 512), Font = UI.TEXTE, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, cadre)
	local function majEtats()
		local e = Sons.etat()
		if e == "ok" then
			etatSons.Text, etatSons.TextColor3 = "● Sons chargés", UI.VERT
		else
			etatSons.Text, etatSons.TextColor3 = "● " .. Sons.explication(), if e == "chargement" then UI.GRIS elseif e == "aucun" then UI.JAUNE else UI.ROUGE
		end
		etatArmes.Position = UDim2.fromOffset(82, if e == "ok" then 496 else 512)
		local forme = Assembleur.problemeForme()
		local etat, texteArmes = ReplicatedStorage:GetAttribute("EtatArmes"), ReplicatedStorage:GetAttribute("MessageArmes")
		if forme then
			etat, texteArmes = "probleme", forme
		end
		etatArmes.Text = "● " .. (if typeof(texteArmes) == "string" then texteArmes else "Chargement des armes…")
		etatArmes.TextColor3 = if etat == "ok" then UI.VERT elseif etat == "chargement" or etat == nil then UI.GRIS else UI.JAUNE
	end
	Sons.surEtat(majEtats)
	ReplicatedStorage:GetAttributeChangedSignal("EtatArmes"):Connect(majEtats)
	ReplicatedStorage:GetAttributeChangedSignal("MessageArmes"):Connect(majEtats)
	majEtats()

	local index = math.random(1, #ASTUCES)
	astuce.Text = "Astuce : " .. ASTUCES[index]
	task.spawn(function()
		while true do
			task.wait(7)
			index = index % #ASTUCES + 1
			if cadre.Visible then
				UI.anim(astuce, 0.25, { TextTransparency = 1 })
				task.wait(0.3)
			end
			astuce.Text = "Astuce : " .. ASTUCES[index]
			UI.anim(astuce, 0.25, { TextTransparency = 0 })
		end
	end)

	-- en bas : les cartes
	local zoneCartes = UI.boite({ Size = UDim2.new(1, -160, 0, 226), Position = UDim2.new(0, 80, 1, -30), AnchorPoint = Vector2.new(0, 1) }, cadre)
	local titreCartes = UI.section("CARTES", UDim2.fromOffset(0, 0), zoneCartes)
	local rangee = UI.boite({ Size = UDim2.new(1, 0, 0, 180), Position = UDim2.fromOffset(0, 36) }, zoneCartes)
	UI.liste(rangee, false, 14)
	local tuiles: { [string]: Cartes.Tuile } = {}
	local function majCartes()
		local seul = #Players:GetPlayers() == 1
		local actuelle = ReplicatedStorage:GetAttribute("Carte")
		titreCartes.Text = if seul then "CARTES  ·  TU ES SEUL : CLIQUE POUR CHANGER" else "CARTES  ·  VOTE À LA FIN DE CHAQUE PARTIE"
		for id, t in tuiles do
			t:marquer(id == actuelle, if id == actuelle then "EN COURS" elseif seul then "Y ALLER" else "")
		end
		lieu.Text = UI.majuscules(tostring(ReplicatedStorage:GetAttribute("NomCarte") or ""))
		lieuDesc.Text = tostring(ReplicatedStorage:GetAttribute("CarteDesc_" .. tostring(actuelle)) or "")
		local c = ReplicatedStorage:GetAttribute("CarteCouleur_" .. tostring(actuelle))
		if typeof(c) == "Color3" then
			lieu.TextColor3 = c
			trait.BackgroundColor3 = c
		end
	end
	local function creerCartes()
		UI.vider(rangee)
		table.clear(tuiles)
		for i, id in Cartes.liste() do
			tuiles[id] = Cartes.tuile(rangee, id, UDim2.fromOffset(272, 176), i, function()
				if id == ReplicatedStorage:GetAttribute("Carte") then
					return
				elseif #Players:GetPlayers() > 1 then
					message("Il y a d'autres joueurs : la carte se choisit par vote à la fin de la partie.", UI.JAUNE)
				elseif ReplicatedStorage:GetAttribute("EtatPartie") ~= "EnCours" then
					message("Attends que la partie commence pour changer de carte.", UI.JAUNE)
				else
					Remotes.Vote:FireServer(id, true)
					message(`En route vers {Cartes.nom(id)}…`, UI.CYAN)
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

	-- à droite : cadeau et défis
	local droite = UI.panneau({ Size = UDim2.fromOffset(420, 480), Position = UDim2.new(1, -80, 0, 112), AnchorPoint = Vector2.new(1, 0) }, cadre)
	UI.section("CADEAU DU JOUR", UDim2.fromOffset(20, 18), droite, UI.JAUNE)
	local cases: { { fond: Frame, trait: UIStroke, jour: TextLabel } } = {}
	for i, cadeau in Economie.CADEAUX do
		local c = UI.cadre({ Size = UDim2.fromOffset(49, 66), Position = UDim2.fromOffset(20 + (i - 1) * 55, 50), BackgroundColor3 = UI.CLAIR }, droite)
		UI.arrondi(c, 6)
		local t = UI.contour(c, UI.JAUNE, 1)
		local j = UI.texte({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 6), Text = `J{i}`, TextSize = 12, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Center }, c)
		UI.texte({ Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 24), Text = tostring(cadeau.eclats), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center }, c)
		UI.texte({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 44), Text = if cadeau.coffre then "+coffre" else Economie.SYMBOLE, TextSize = if cadeau.coffre then 11 else 14, TextColor3 = if cadeau.coffre then UI.MAGENTA else UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Center }, c)
		cases[i] = { fond = c, trait = t, jour = j }
	end
	local boutonCadeau: UI.Bouton
	boutonCadeau = UI.bouton("", UDim2.new(1, -40, 0, 44), UDim2.fromOffset(20, 128), droite, { plein = true, couleur = UI.JAUNE, clic = function()
		boutonCadeau:actif(false)
		local r = ProfilLocal.demander("cadeau")
		if r.ok then
			Sons.jouer("serie", { groupe = "Interface" })
			message("Cadeau récupéré ! Reviens demain pour le suivant.", UI.JAUNE)
		else
			message(r.message or "Pas de cadeau pour l'instant.", UI.ROUGE)
		end
	end })

	UI.section("DÉFIS DU JOUR", UDim2.fromOffset(20, 196), droite, UI.CYAN)
	type Ligne = { texte: TextLabel, gain: TextLabel, compte: TextLabel, jauge: UI.Jauge }
	local lignes: { Ligne } = {}
	for i = 1, 3 do
		local l = UI.cadre({ Size = UDim2.new(1, -40, 0, 72), Position = UDim2.fromOffset(20, 228 + (i - 1) * 80), BackgroundColor3 = UI.CLAIR, BackgroundTransparency = 0.45 }, droite)
		UI.arrondi(l, 8)
		lignes[i] = {
			texte = UI.texte({ Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(14, 12), TextSize = 15 }, l),
			gain = UI.texte({ Size = UDim2.fromOffset(90, 20), Position = UDim2.new(1, -14, 0, 12), AnchorPoint = Vector2.new(1, 0), TextSize = 15, TextColor3 = UI.JAUNE, TextXAlignment = Enum.TextXAlignment.Right }, l),
			compte = UI.texte({ Size = UDim2.fromOffset(80, 18), Position = UDim2.new(1, -14, 0, 42), AnchorPoint = Vector2.new(1, 0), TextSize = 14, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, l),
			jauge = UI.jauge(UDim2.new(1, -110, 0, 8), UDim2.fromOffset(14, 47), l, UI.CYAN),
		}
	end

	local function maj()
		boutonJouer:texte(if enPartie() then "REPRENDRE" else "JOUER")
		local d = ProfilLocal.donnees
		local prochain = if d.cadeauDispo then d.cadeauSerie % #Economie.CADEAUX + 1 else d.cadeauSerie
		for i, c in cases do
			local pris = if d.cadeauDispo then i < prochain else i <= prochain
			c.fond.BackgroundTransparency = if pris then 0.65 else 0
			c.trait.Transparency = if i == prochain and d.cadeauDispo then 0 else 1
			c.jour.Text = if pris then "PRIS" else `J{i}`
			c.jour.TextColor3 = if pris then UI.VERT else UI.GRIS
		end
		boutonCadeau:actif(d.cadeauDispo)
		boutonCadeau:texte(if d.cadeauDispo then "RÉCUPÉRER MON CADEAU" elseif ProfilLocal.recu then "REVIENS DEMAIN !" else "…")
		for i, defi in Economie.defis(Economie.jour(os.time())) do
			local l = lignes[i]
			local fait = math.min(defi.but, d.defis[defi.mesure] or 0)
			local fini = d.defisPris[defi.id] == true
			l.texte.Text = defi.texte
			l.texte.TextColor3 = if fini then UI.VERT else UI.BLANC
			l.gain.Text = `+{defi.gain} {Economie.SYMBOLE}`
			l.compte.Text = if fini then "FAIT !" else `{fait} / {defi.but}`
			l.compte.TextColor3 = if fini then UI.VERT else UI.GRIS
			l.jauge.barre.BackgroundColor3 = if fini then UI.VERT else UI.CYAN
			l.jauge:regler(if fini then 1 else fait / defi.but, 0.3)
		end
	end

	return {
		cadre = cadre,
		vitrine = false,
		ouvrir = function(_: any)
			majCartes()
			maj()
		end,
		fermer = function() end,
		maj = maj,
	}
end

return Accueil
