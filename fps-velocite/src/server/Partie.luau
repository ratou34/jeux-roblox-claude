--!strict
-- 🏆 LA PARTIE : chacun pour soi
-- Le premier à SCORE_VICTOIRE éliminations (ou le meilleur à la fin du temps) gagne.
-- Gère aussi les apparitions, la vie (régénération, soins, chute dans le vide) et le score.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Combat = require(script.Parent.Combat)
local Arene = require(script.Parent.Arene)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local P = Config.PARTIE

local Partie = {}

local apparitions: { CFrame } = {}
local enJeu: { [Player]: boolean } = {} -- a cliqué sur JOUER dans le menu
local series: { [Player]: number } = {} -- éliminations depuis la dernière mort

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

local function stat(joueur: Player, nom: string): IntValue?
	local dossier = joueur:FindFirstChild("leaderstats")
	return dossier and dossier:FindFirstChild(nom) :: IntValue?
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

-- Choisit la zone d'apparition la plus éloignée des autres joueurs.
local function choisirApparition(joueur: Player): CFrame
	if #apparitions == 0 then
		return CFrame.new(0, 10, 0)
	end
	local meilleure, meilleurScore = apparitions[1], -math.huge
	for _, cf in apparitions do
		local plusProche = math.huge
		for _, autre in Players:GetPlayers() do
			local perso = autre.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if autre ~= joueur and racine then
				plusProche = math.min(plusProche, (racine.Position - cf.Position).Magnitude)
			end
		end
		local score = plusProche + math.random() * 25
		if score > meilleurScore then
			meilleure, meilleurScore = cf, score
		end
	end
	return meilleure
end

local function classement(): { Player }
	local liste = Players:GetPlayers()
	table.sort(liste, function(a, b)
		local ka, kb = stat(a, "Élims"), stat(b, "Élims")
		local va, vb = ka and ka.Value or 0, kb and kb.Value or 0
		if va ~= vb then
			return va > vb
		end
		local ma, mb = stat(a, "Morts"), stat(b, "Morts")
		return (ma and ma.Value or 0) < (mb and mb.Value or 0)
	end)
	return liste
end

local function majMeneur()
	local premier = classement()[1]
	local elims = premier and stat(premier, "Élims")
	if premier and elims and elims.Value > 0 then
		ReplicatedStorage:SetAttribute("Meneur", `{premier.DisplayName} ({elims.Value})`)
	else
		ReplicatedStorage:SetAttribute("Meneur", "")
	end
end

local victoireAtteinte = false

local function surMort(victime: Player)
	local morts = stat(victime, "Morts")
	if morts then
		morts.Value += 1
	end
	series[victime] = 0
	local tueur, arme = Combat.dernierAttaquant(victime, P.DELAI_CREDIT)
	local serie = 0
	if tueur and tueur ~= victime then
		serie = (series[tueur] or 0) + 1
		series[tueur] = serie
		local elims = stat(tueur, "Élims")
		if elims and Combat.actif then
			elims.Value += 1
			if elims.Value >= P.SCORE_VICTOIRE then
				victoireAtteinte = true
			end
		end
	end
	Remotes.Elimination:FireAllClients(
		tueur and tueur.DisplayName or nil,
		victime.DisplayName,
		arme or "Vide",
		serie,
		tueur and tueur.UserId or 0,
		victime.UserId
	)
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
			if joueur.Character == perso or joueur.Character == nil then
				chargerPersonnage(joueur)
			end
		end)
	end)
	task.defer(function()
		if racine.Parent then
			perso:PivotTo(choisirApparition(joueur))
		end
	end)
	local bouclier = Instance.new("ForceField")
	bouclier.Visible = true
	bouclier.Parent = perso
	task.delay(P.PROTECTION, function()
		if bouclier.Parent then
			bouclier:Destroy()
		end
	end)
	Combat.preparerPersonnage(joueur)
end

-- Vie : régénération, soins ramassés, chute dans le vide.
local function boucleVie(soins: { Model })
	local accumulateur = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulateur += dt
		if accumulateur < 0.1 then
			return
		end
		local pas = accumulateur
		accumulateur = 0
		local t = os.clock()
		for _, joueur in Players:GetPlayers() do
			local perso = joueur.Character
			local hum = perso and perso:FindFirstChildOfClass("Humanoid")
			local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and racine and hum.Health > 0 then
				if racine.Position.Y < P.HAUTEUR_VIDE then
					hum.Health = 0
				elseif hum.Health < hum.MaxHealth then
					if t - Combat.dernierDegat(joueur) > P.REGEN_DELAI then
						hum.Health = math.min(hum.MaxHealth, hum.Health + P.REGEN_PAR_SECONDE * pas)
					end
					for _, soin in soins do
						if soin:GetAttribute("Disponible") and (soin:GetPivot().Position - racine.Position).Magnitude < 5.5 then
							hum.Health = math.min(hum.MaxHealth, hum.Health + P.SOIN_MONTANT)
							soin:SetAttribute("Disponible", false)
							task.delay(P.SOIN_RECHARGE, function()
								soin:SetAttribute("Disponible", true)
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
	for _, joueur in Players:GetPlayers() do
		for _, nom in { "Élims", "Morts" } do
			local v = stat(joueur, nom)
			if v then
				v.Value = 0
			end
		end
	end
	victoireAtteinte = false
	table.clear(series)
	majMeneur()
end

local function boucleParties()
	while true do
		-- ⏱️ Compte à rebours : tout le monde réapparaît, on peut bouger mais pas blesser
		remettreAZero()
		Combat.actif = false
		for _, joueur in Players:GetPlayers() do
			task.spawn(chargerPersonnage, joueur)
		end
		ReplicatedStorage:SetAttribute("EtatPartie", "Depart")
		ReplicatedStorage:SetAttribute("FinPhase", workspace:GetServerTimeNow() + P.COMPTE_A_REBOURS)
		task.wait(P.COMPTE_A_REBOURS)

		-- ▶️ Une partie
		Combat.actif = true
		local fin = workspace:GetServerTimeNow() + P.DUREE
		ReplicatedStorage:SetAttribute("EtatPartie", "EnCours")
		ReplicatedStorage:SetAttribute("FinPhase", fin)
		while workspace:GetServerTimeNow() < fin and not victoireAtteinte do
			task.wait(0.25)
		end

		-- ⏸️ Entracte : on affiche le podium
		Combat.actif = false
		local podium = {}
		for i, joueur in classement() do
			if i > 3 then
				break
			end
			local elims = stat(joueur, "Élims")
			table.insert(podium, `{joueur.DisplayName}:{elims and elims.Value or 0}`)
		end
		ReplicatedStorage:SetAttribute("Podium", table.concat(podium, "|"))
		ReplicatedStorage:SetAttribute("EtatPartie", "Fin")
		ReplicatedStorage:SetAttribute("FinPhase", workspace:GetServerTimeNow() + P.ENTRACTE)
		task.wait(P.ENTRACTE)
	end
end

function Partie.demarrer(infos: Arene.Infos)
	apparitions = infos.apparitions
	Players.RespawnTime = P.DELAI_REAPPARITION
	ReplicatedStorage:SetAttribute("ScoreVictoire", P.SCORE_VICTOIRE)
	ReplicatedStorage:SetAttribute("Meneur", "")

	-- « JOUER » dans le menu : le joueur entre dans l'arène
	Remotes.Rejoindre.OnServerEvent:Connect(function(joueur: Player)
		if enJeu[joueur] then
			return
		end
		enJeu[joueur] = true
		if not joueur.Character then
			chargerPersonnage(joueur)
		end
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
		task.defer(majMeneur)
	end)

	boucleVie(infos.soins)
	task.spawn(boucleParties)
end

return Partie
