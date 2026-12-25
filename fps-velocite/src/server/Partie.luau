--!strict
-- 🏆 LA GRANDE ARÈNE : deux modes qui alternent (voir shared/Modes.luau), chacun pour soi
-- Le premier au score demandé (ou le meilleur à la fin du temps) gagne.
-- Gère aussi les apparitions, la vie (régénération, soins), le score,
-- les bots qui complètent la partie, les récompenses, et le vote pour la carte suivante.
-- Les duels (1V1, 2V2) se jouent à part : voir Duels.luau. Ils passent par ici pour les apparitions et les éliminations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Amis = require(script.Parent.Amis)
local Combat = require(script.Parent.Combat)
local Arene = require(script.Parent.Arene)
local Bots = require(script.Parent.Bots)
local Duels = require(script.Parent.Duels)
local Entrainement = require(script.Parent.Entrainement)
local Mesures = require(script.Parent.Mesures)
local Profil = require(script.Parent.Profil)
local Surtension = require(script.Parent.Surtension)

local Modes = require(ReplicatedStorage.Shared.Modes)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Style = require(ReplicatedStorage.Shared.Style)
local P = Config.PARTIE

local Partie = {}

local apparitions: { CFrame } = {}
local enJeu: { [Player]: boolean } = {} -- a cliqué sur JOUER dans le menu
local soins: { Model } = {}
local series: { [Instance]: number } = {} -- éliminations depuis la dernière mort (joueurs et bots)

-- Ce que chaque joueur a fait et gagné dans la partie (pour l'écran de fin)
type Bilan = { eclats: number, tetes: number, serie: number, minutes: number, xpDebut: number }
local bilans: { [Player]: Bilan } = {}

local function bilanDe(joueur: Player): Bilan
	local b = bilans[joueur]
	if not b then
		b = { eclats = 0, tetes = 0, serie = 0, minutes = 0, xpDebut = 0 }
		bilans[joueur] = b
	end
	return b
end

local function recompenser(joueur: Player, eclats: number, texte: string)
	local gagnes = Profil.gagner(joueur, eclats * Amis.part(joueur) * Economie.partHeure(os.time()), texte, eclats)
	if Duels.actif(joueur) then
		Duels.noterGain(joueur, gagnes)
	else
		bilanDe(joueur).eclats += gagnes
	end
end

-- Joue-t-il dans la grande arène en ce moment ? (ni en duel, ni à l'entraînement, ni au menu)
local function dansLaPartie(joueur: Player): boolean
	return enJeu[joueur] == true and joueur.Parent ~= nil and not Entrainement.actif(joueur) and not Duels.actif(joueur)
end

-- Fait (ré)apparaître un joueur qui a quitté le menu.
local function chargerPersonnage(joueur: Player)
	if not enJeu[joueur] or not joueur.Parent then
		return
	end
	local ok = pcall(function()
		(joueur :: any):LoadCharacterAsync()
	end)
	if not ok and joueur.Parent then
		pcall(function()
			(joueur :: any):LoadCharacter()
		end)
	end
end

local function creerStats(joueur: Player)
	local dossier = Instance.new("Folder")
	dossier.Name = "leaderstats"
	for _, nom in { "Élims", "Morts" } do
		local v = Instance.new("IntValue")
		v.Name = nom
		v.Parent = dossier
	end
	dossier.Parent = joueur
end

-- Choisit la zone d'apparition la plus éloignée des autres combattants.
local function choisirApparition(pour: Instance): CFrame
	if #apparitions == 0 then
		return CFrame.new(0, 10, 0)
	end
	local meilleure, meilleurScore = apparitions[1], -math.huge
	for _, cf in apparitions do
		local plusProche = 400
		for _, autre in Combattants.dans("") do
			local perso = Combattants.personnage(autre)
			local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if autre ~= pour and racine then
				plusProche = math.min(plusProche, (racine.Position - cf.Position).Magnitude)
			end
		end
		-- à l'abri, mais pas perdu à l'autre bout de la carte : l'idéal est entre 90 et 150 studs du premier ennemi
		local score = math.min(plusProche, 90) - math.max(0, plusProche - 150) * 0.6 + math.random() * 25
		if score > meilleurScore then
			meilleure, meilleurScore = cf, score
		end
	end
	return meilleure
end

local function majMeneur()
	local premier = Combattants.classement()[1]
	local n = if premier then Combattants.points(premier) else 0
	ReplicatedStorage:SetAttribute("Meneur", if premier and n > 0 then `{Combattants.nom(premier)} ({n})` else "")
end

local victoireAtteinte = false
local carteDemandee: string? = nil
local modeDemande: string? = nil

local function verifierVictoire(c: Instance)
	if Combattants.points(c) >= Modes.actuel().but then
		victoireAtteinte = true
	end
end

-- Surtension : des points pour quelqu'un
local function marquerPoints(c: Instance, n: number)
	if not Combat.actif then
		return
	end
	c:SetAttribute("Points", ((c:GetAttribute("Points") :: number?) or 0) + n)
	verifierVictoire(c)
	majMeneur()
end

-- Récompenses et statistiques d'une élimination
local function crediter(tueur: Player, victime: Instance, arme: string, tete: boolean, serie: number)
	local G = Economie.GAINS
	local part = if Combattants.estBot(victime) then G.BOT else 1
	local total = G.ELIMINATION
	local texte = "Élimination"
	if tete then
		total += G.TETE
		texte = "Tir dans la tête"
		bilanDe(tueur).tetes += 1
		Profil.compter(tueur, "tetes")
	end
	if serie >= 3 then
		total += G.SERIE
		texte = `Série de {serie}`
	end
	local style = Combat.enchainement(tueur)
	if style >= Style.MINIMUM then
		total += Style.bonus(style)
		texte ..= `, enchaînement ×{style}`
		Profil.compter(tueur, "elims_style")
	end
	recompenser(tueur, total * part, texte)
	bilanDe(tueur).serie = math.max(bilanDe(tueur).serie, serie)
	Profil.compter(tueur, "elims")
	Profil.compter(tueur, "elims_" .. arme)
	if serie == 3 then
		Profil.compter(tueur, "series")
	end
	if Combat.enLAir(tueur) then
		Profil.compter(tueur, "elims_air")
	end
	Profil.record(tueur, "meilleure_serie", serie)
end

local function surMort(victime: Instance)
	local enDuel = Duels.actif(victime)
	local compte = Combat.enCours(victime) and Combattants.monde(victime) ~= "Entrainement"
	local morts = Combattants.valeur(victime, "Morts")
	if morts and compte then
		morts.Value += 1
	end
	if victime:IsA("Player") then
		Profil.compter(victime, "morts")
	end
	series[victime] = 0
	local participants = Combat.participants(victime)
	local tueur, arme, tete = Combat.dernierAttaquant(victime, P.DELAI_CREDIT)
	local serie = 0
	local vol = 0
	local reste: number? = nil -- la vie qu'il restait à l'adversaire (avant d'en voler)
	if tueur and tueur ~= victime then
		local corps = Combattants.personnage(tueur)
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		reste = if h then math.ceil(h.Health) else nil
		-- mode sangsue : le joueur vole de la vie à sa victime
		local persoTueur = if tueur:IsA("Player") then Combattants.personnage(tueur) else nil
		local humTueur = persoTueur and persoTueur:FindFirstChildOfClass("Humanoid")
		if humTueur and humTueur.Health > 0 then
			vol = math.floor(math.min(P.SANGSUE, humTueur.MaxHealth - humTueur.Health) + 0.5)
			humTueur.Health = math.min(humTueur.MaxHealth, humTueur.Health + P.SANGSUE)
		end
		serie = (series[tueur] or 0) + 1
		series[tueur] = serie
		local elims = Combattants.valeur(tueur, "Élims")
		if elims and compte then
			elims.Value += 1
			if enDuel then
				-- les manches et la victoire : Duels.luau
			elseif Modes.actuel().id == "Surtension" then
				marquerPoints(tueur, if Surtension.porteur() == victime then Modes.POINTS_PORTEUR else Modes.POINTS_ELIMINATION)
				if Surtension.porteur() == victime and tueur:IsA("Player") then
					recompenser(tueur, Economie.GAINS.PORTEUR, "Porteur éliminé")
				end
			else
				verifierVictoire(tueur)
			end
			if tueur:IsA("Player") then
				crediter(tueur, victime, arme or "Pulsar", tete, serie)
			end
		end
	end
	if compte then
		if tueur and tueur ~= victime and tete then
			tueur:SetAttribute("Tetes", ((tueur:GetAttribute("Tetes") :: number?) or 0) + 1)
		end
		for c, degats in participants do
			if c ~= tueur and c ~= victime and c.Parent and degats >= P.DEGATS_ASSIST then
				c:SetAttribute("Assists", ((c:GetAttribute("Assists") :: number?) or 0) + 1)
			end
		end
	end
	Surtension.lacher(victime)
	local perso = Combattants.personnage(victime)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	Combat.diffuser(Remotes.Elimination, victime, {
		tueur = tueur,
		victime = victime,
		nomTueur = if tueur then Combattants.nom(tueur) else nil,
		nomVictime = Combattants.nom(victime),
		arme = arme or "Vide",
		tete = tete,
		serie = serie,
		vol = vol,
		reste = reste,
		skin = if tueur and arme then Assembleur.skinValide(tueur:GetAttribute("Skin_" .. arme)) else nil,
		effet = if tueur and tueur ~= victime then tueur:GetAttribute("Cosmetique_elim") else nil,
		position = if racine then racine.Position else nil,
	})
	majMeneur()
end

local function surPersonnage(joueur: Player, perso: Model)
	local hum = perso:WaitForChild("Humanoid") :: Humanoid
	local racine = perso:WaitForChild("HumanoidRootPart") :: BasePart
	hum.MaxHealth = P.VIE_MAX
	hum.Health = P.VIE_MAX
	hum.BreakJointsOnDeath = true
	hum.Died:Once(function()
		surMort(joueur)
		task.delay(P.DELAI_REAPPARITION, function()
			if Duels.actif(joueur) then
				return -- en duel, on revient à la manche suivante
			end
			if joueur.Character == perso or joueur.Character == nil then
				chargerPersonnage(joueur)
			end
		end)
	end)
	task.defer(function()
		if racine.Parent then
			perso:PivotTo(Entrainement.depart(joueur) or Duels.depart(joueur) or choisirApparition(joueur))
			-- le compte à rebours d'une manche : on reste sur place, mais on peut déjà choisir son arme
			if Duels.fige(joueur) then
				racine.Anchored = true
			end
		end
	end)
	if not Duels.actif(joueur) then
		local bouclier = Instance.new("ForceField")
		bouclier.Visible = true
		bouclier.Parent = perso
		task.delay(P.PROTECTION, function()
			if bouclier.Parent then
				bouclier:Destroy()
			end
		end)
	end
	Combat.preparerPersonnage(joueur)
end

-- Vie : régénération, soins ramassés.
local function boucleVie()
	local accumulateur = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulateur += dt
		if accumulateur < 0.1 then
			return
		end
		local pas = accumulateur
		accumulateur = 0
		local t = os.clock()
		for _, joueur in Combattants.tous() do
			local perso = Combattants.personnage(joueur)
			local hum = perso and perso:FindFirstChildOfClass("Humanoid")
			local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if perso and hum and racine and hum.Health > 0 then
				local enDuel = Duels.actif(joueur)
				if racine.Position.Y < (if enDuel then Duels.vide(joueur) else Arene.vide) then
					-- On ne meurt jamais d'une chute. Les cartes ont un sol partout et des bords fermés :
					-- si quelqu'un passe quand même à travers, on le ramène simplement en jeu.
					perso:PivotTo(Duels.depart(joueur) or choisirApparition(joueur))
					racine.AssemblyLinearVelocity = Vector3.zero
				elseif hum.Health < hum.MaxHealth then
					-- (en duel, la vie ne remonte pas toute seule : se cacher ne sert à rien)
					if not enDuel and t - Combat.dernierDegat(joueur) > P.REGEN_DELAI then
						hum.Health = math.min(hum.MaxHealth, hum.Health + P.REGEN_PAR_SECONDE * pas)
					end
					local autour: { Model } = if enDuel then Duels.soins(joueur) else soins
					for _, soin in autour do
						if soin:GetAttribute("Disponible") and (soin:GetPivot().Position - racine.Position).Magnitude < 5.5 then
							hum.Health = math.min(hum.MaxHealth, hum.Health + P.SOIN_MONTANT)
							soin:SetAttribute("Disponible", false)
							task.delay(P.SOIN_RECHARGE, function()
								if soin.Parent then
									soin:SetAttribute("Disponible", true)
								end
							end)
							break
						end
					end
				end
			end
		end
	end)
end

local function remettreAZero()
	for _, c in Combattants.classement() do
		for _, nom in { "Élims", "Morts" } do
			local v = Combattants.valeur(c, nom)
			if v then
				v.Value = 0
			end
		end
		for _, nom in { "Assists", "Tetes", "Degats", "Points" } do
			c:SetAttribute(nom, 0)
		end
	end
	victoireAtteinte = false
	table.clear(series)
	table.clear(bilans)
	majMeneur()
end

--------------------------------------------------------------------------------
-- Les cartes et le vote
--------------------------------------------------------------------------------

local function chargerCarte(id: string)
	local infos = Arene.charger(id)
	apparitions, soins = infos.apparitions, infos.soins
	Bots.preparerCarte(apparitions, Arene.vide)
end

local choix: { string } = {}
local votes: { [Player]: string } = {}

local function publierVotes()
	local compte: { [string]: number } = {}
	for _, id in votes do
		compte[id] = (compte[id] or 0) + 1
	end
	for _, id in choix do
		ReplicatedStorage:SetAttribute("Votes_" .. id, compte[id] or 0)
	end
	return compte
end

local function ouvrirVote()
	table.clear(votes)
	table.clear(choix)
	local possibles: { string } = {}
	for _, id in Arene.ordre do
		if id ~= Arene.carte then
			table.insert(possibles, id)
		end
	end
	while #possibles > 0 and #choix < 3 do
		table.insert(choix, table.remove(possibles, math.random(#possibles)) :: string)
	end
	publierVotes()
	ReplicatedStorage:SetAttribute("VoteChoix", table.concat(choix, ","))
end

local function resultatVote(): string
	local compte = publierVotes()
	local gagnants: { string }, meilleur = {}, -1
	for _, id in choix do
		local n = compte[id] or 0
		if n > meilleur then
			gagnants, meilleur = { id }, n
		elseif n == meilleur then
			table.insert(gagnants, id)
		end
	end
	ReplicatedStorage:SetAttribute("VoteChoix", "")
	return if #gagnants > 0 then gagnants[math.random(#gagnants)] else Arene.ordre[1]
end

local function humainsEnJeu(): number
	local n = 0
	for joueur in enJeu do
		if dansLaPartie(joueur) then
			n += 1
		end
	end
	return n
end

--------------------------------------------------------------------------------
-- Les bots
--------------------------------------------------------------------------------

local function botsDeLArene(): { Instance }
	local liste: { Instance } = {}
	for _, bot in Combattants.dans("") do
		if Combattants.estBot(bot) then
			table.insert(liste, bot)
		end
	end
	return liste
end

local function ajusterBots()
	local humains = humainsEnJeu()
	-- personne n'a encore cliqué sur JOUER : la démonstration tourne derrière le menu
	local voulus = math.clamp(Config.BOTS.COMBATTANTS_MIN - humains, 0, 11)
	if humains == 0 and next(enJeu) ~= nil then
		voulus = 0 -- tout le monde est en duel ou à l'entraînement : inutile de faire courir des bots pour rien
	end
	local bots = botsDeLArene()
	for i = #bots, voulus + 1, -1 do
		Bots.retirer(bots[i])
	end
	for _ = #bots + 1, voulus do
		local bot = Bots.ajouter()
		task.spawn(Bots.apparaitre, bot, choisirApparition(bot))
	end
end

local function surMortBot(bot: Instance)
	surMort(bot)
	if Duels.actif(bot) then
		return
	end
	task.delay(P.DELAI_REAPPARITION, function()
		if bot.Parent then
			Bots.apparaitre(bot, choisirApparition(bot))
		end
	end)
end

--------------------------------------------------------------------------------
-- La boucle des parties
--------------------------------------------------------------------------------

local function finDePartie()
	local podium = {}
	local classement = Combattants.classement()
	local lignes = {}
	for i, c in classement do
		local elims = Combattants.score(c, "Élims")
		if i <= 3 then
			table.insert(podium, `{Combattants.nom(c)}:{Combattants.points(c)}`)
		end
		table.insert(lignes, { nom = Combattants.nom(c), elims = elims, points = Combattants.points(c), morts = Combattants.score(c, "Morts"), ref = c })
	end
	ReplicatedStorage:SetAttribute("Podium", table.concat(podium, "|"))
	for i, c in classement do
		if c:IsA("Player") and dansLaPartie(c) then
			local elims = Combattants.score(c, "Élims")
			Profil.compter(c, "parties")
			if i <= 3 and Combattants.points(c) > 0 then
				Profil.compter(c, "podiums")
				if i == 1 then
					Profil.compter(c, "victoires")
					recompenser(c, Economie.GAINS.VICTOIRE, "Victoire !")
				else
					recompenser(c, Economie.GAINS.PODIUM[i], `{i}e place`)
				end
			end
			Profil.record(c, "record_elims", elims)
			local b = bilanDe(c)
			Remotes.Bilan:FireClient(c, {
				place = i,
				elims = elims,
				points = Combattants.points(c),
				mode = Modes.actuel().id,
				morts = Combattants.score(c, "Morts"),
				tetes = b.tetes,
				serie = b.serie,
				eclats = b.eclats,
				lignes = lignes,
				carte = Arene.carte,
			})
			Profil.envoyer(c)
		end
	end
end

local function boucleParties()
	while true do
		-- ⏱️ Compte à rebours : tout le monde réapparaît, on peut bouger mais pas blesser
		remettreAZero()
		Combat.actif = false
		Surtension.arreter()
		local mode = Modes.actuel()
		ReplicatedStorage:SetAttribute("ScoreVictoire", mode.but)
		for _, joueur in Players:GetPlayers() do
			if dansLaPartie(joueur) then
				task.spawn(chargerPersonnage, joueur)
			end
		end
		ajusterBots()
		for _, bot in botsDeLArene() do
			task.spawn(Bots.apparaitre, bot, choisirApparition(bot))
		end
		ReplicatedStorage:SetAttribute("EtatPartie", "Depart")
		ReplicatedStorage:SetAttribute("FinPhase", workspace:GetServerTimeNow() + P.COMPTE_A_REBOURS)
		task.wait(P.COMPTE_A_REBOURS)

		-- ▶️ Une partie
		Combat.actif = true
		local fin = workspace:GetServerTimeNow() + mode.duree
		if mode.id == "Surtension" then
			Surtension.demarrerPartie()
		end
		ReplicatedStorage:SetAttribute("EtatPartie", "EnCours")
		ReplicatedStorage:SetAttribute("FinPhase", fin)
		local minute = os.clock() + 60
		while workspace:GetServerTimeNow() < fin and not victoireAtteinte and not carteDemandee and not modeDemande do
			task.wait(0.25)
			if os.clock() >= minute then
				minute += 60
				for joueur in enJeu do
					if not Duels.actif(joueur) then
						recompenser(joueur, Economie.GAINS.MINUTE, "Temps de jeu")
					end
					Profil.compter(joueur, "minutes")
				end
			end
		end

		Combat.actif = false
		Surtension.arreter()
		local demandee: string?, nouveauMode: string? = carteDemandee, modeDemande
		if demandee or nouveauMode then
			-- un joueur seul a choisi sa carte ou son mode dans le menu : on y va tout de suite
			carteDemandee, modeDemande = nil, nil
			if nouveauMode then
				ReplicatedStorage:SetAttribute("Mode", nouveauMode)
			end
			if demandee then
				chargerCarte(demandee)
			end
			continue
		end

		if humainsEnJeu() == 0 and next(enJeu) ~= nil then
			continue -- personne dans la grande arène : on recommence sur la même carte, sans rien reconstruire
		end

		-- ⏸️ Entracte : podium, bilan et vote pour la carte suivante
		finDePartie()
		ouvrirVote()
		ReplicatedStorage:SetAttribute("EtatPartie", "Fin")
		ReplicatedStorage:SetAttribute("FinPhase", workspace:GetServerTimeNow() + P.ENTRACTE)
		-- les modes alternent ; le bilan annonce le suivant
		local i = table.find(Modes.ORDRE, mode.id) or 1
		local suivant = Modes.ORDRE[i % #Modes.ORDRE + 1]
		ReplicatedStorage:SetAttribute("ModeSuivant", suivant)
		task.wait(P.ENTRACTE)
		local carte = resultatVote()
		ReplicatedStorage:SetAttribute("Mode", suivant)
		chargerCarte(carte)
	end
end

function Partie.demarrer()
	ReplicatedStorage:SetAttribute("Mode", Config.MODE_DEPART)
	chargerCarte(Config.CARTE_DEPART)
	local cartes = {}
	for _, id in Arene.ordre do
		local c = Arene.infosCarte(id)
		table.insert(cartes, id)
		ReplicatedStorage:SetAttribute("CarteNom_" .. id, c.nom)
		ReplicatedStorage:SetAttribute("CarteDesc_" .. id, c.description)
		ReplicatedStorage:SetAttribute("CarteCouleur_" .. id, c.accent)
	end
	ReplicatedStorage:SetAttribute("Cartes", table.concat(cartes, ","))
	Bots.demarrer(surMortBot)
	-- chaque mouvement compte pour les statistiques et les défis de mouvement
	Combat.surMouvement = function(joueur: Player, nom: string, enchainement: number)
		Profil.compter(joueur, nom)
		if enchainement == 6 then
			Profil.compter(joueur, "enchainements")
		end
		if enchainement >= Style.MINIMUM then
			Profil.record(joueur, "meilleur_enchainement", enchainement)
		end
	end

	-- Vote de fin de partie ; ou, quand on est seul, changement de carte immédiat depuis le menu
	Remotes.Vote.OnServerEvent:Connect(function(joueur: Player, id: any, toutDeSuite: any)
		if typeof(id) == "string" and Modes.liste[id] and toutDeSuite == true then
			if #Players:GetPlayers() == 1 and ReplicatedStorage:GetAttribute("EtatPartie") == "EnCours" and Modes.actuel().id ~= id then
				modeDemande = id
			end
			return
		end
		if typeof(id) ~= "string" or not table.find(Arene.ordre, id) then
			return
		end
		if toutDeSuite == true then
			if #Players:GetPlayers() == 1 and ReplicatedStorage:GetAttribute("EtatPartie") == "EnCours" then
				carteDemandee = id
			end
		elseif table.find(choix, id) and ReplicatedStorage:GetAttribute("EtatPartie") == "Fin" then
			votes[joueur] = id
			publierVotes()
		end
	end)
	Players.RespawnTime = P.DELAI_REAPPARITION
	-- le ping de chacun, pour le tableau des scores
	task.spawn(function()
		while true do
			for _, joueur in Players:GetPlayers() do
				local ok, ping = pcall(function()
					return joueur:GetNetworkPing()
				end)
				if ok then
					joueur:SetAttribute("Ping", math.floor(ping * 1000 + 0.5))
				end
			end
			task.wait(2)
		end
	end)
	Surtension.demarrer(function(c: Instance, n: number)
		marquerPoints(c, n)
		if c:IsA("Player") then
			local avant = Profil.donnees(c)
			local total = if avant then avant.stats.points_noyau or 0 else 0
			Profil.compter(c, "points_noyau", n)
			-- une petite récompense tous les dix points marqués avec le noyau
			if (total + n) // 10 > total // 10 then
				recompenser(c, Economie.GAINS.NOYAU, "Noyau")
			end
		end
	end)
	ReplicatedStorage:SetAttribute("Meneur", "")

	-- Les duels : ils prennent des joueurs au menu ou dans la grande arène, et les rendent au menu
	Duels.demarrer({
		apparaitre = chargerPersonnage,
		auMenu = function(joueur: Player): boolean
			return not enJeu[joueur] and not Entrainement.actif(joueur)
		end,
		entrer = function(joueur: Player)
			Surtension.lacher(joueur)
			Entrainement.oublier(joueur)
			series[joueur] = nil
			enJeu[joueur] = true
			ajusterBots()
		end,
		sortir = function(joueur: Player)
			enJeu[joueur] = nil
			series[joueur] = nil
			for _, nom in { "Élims", "Morts" } do
				local v = Combattants.valeur(joueur, nom)
				if v then
					v.Value = 0
				end
			end
			for _, nom in { "Assists", "Tetes", "Degats", "Points" } do
				joueur:SetAttribute(nom, 0)
			end
			local perso = joueur.Character
			if perso then
				joueur.Character = nil
				perso:Destroy()
			end
			ajusterBots()
		end,
		recompenser = function(joueur: Player, eclats: number, texte: string): number
			return Profil.gagner(joueur, eclats * Amis.part(joueur) * Economie.partHeure(os.time()), texte, eclats)
		end,
	})

	-- L'entraînement : le joueur va et vient, la partie continue
	Entrainement.demarrer(function(joueur: Player)
		enJeu[joueur] = true
		chargerPersonnage(joueur)
		ajusterBots()
	end)

	-- « JOUER » dans le menu : le joueur entre dans l'arène
	Remotes.Rejoindre.OnServerEvent:Connect(function(joueur: Player)
		if enJeu[joueur] then
			return
		end
		joueur:SetAttribute("Regarde", nil)
		Mesures.choix(joueur, "Grande arène")
		enJeu[joueur] = true
		if not joueur.Character then
			chargerPersonnage(joueur)
		end
		ajusterBots()
	end)

	local function surJoueur(joueur: Player)
		creerStats(joueur)
		joueur.CharacterAdded:Connect(function(perso)
			surPersonnage(joueur, perso)
		end)
		if joueur.Character then
			task.spawn(surPersonnage, joueur, joueur.Character)
		end
	end
	Players.PlayerAdded:Connect(surJoueur)
	for _, joueur in Players:GetPlayers() do
		task.spawn(surJoueur, joueur)
	end
	Players.PlayerRemoving:Connect(function(joueur)
		enJeu[joueur] = nil
		series[joueur] = nil
		bilans[joueur] = nil
		votes[joueur] = nil
		Surtension.lacher(joueur)
		task.defer(majMeneur)
		task.defer(ajusterBots)
	end)

	boucleVie()
	task.spawn(boucleParties)
end

return Partie
