-- 🚀 SCRIPT PRINCIPAL DU SERVEUR
-- Il démarre le jeu et relie tous les morceaux entre eux :
-- sauvegarde, terrains, logique du label et boutique.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Calculs = require(ReplicatedStorage.Shared.Calculs)
local Artistes = require(ReplicatedStorage.Shared.Artistes)
local Donnees = require(script.Parent.Donnees)
local Terrains = require(script.Parent.Terrains)
local Label = require(script.Parent.Label)
local Boutique = require(script.Parent.Boutique)
local Classement = require(script.Parent.Classement)

local Remotes = ReplicatedStorage.Remotes

-- On fait apparaître les joueurs nous-mêmes, directement sur leur terrain.
Players.CharacterAutoLoads = false

Terrains.initialiser()
Terrains.definirActions({
	acheterBatiment = Label.acheterBatiment,
	auditionner = Label.auditionner,
	basculerAutoAudition = Label.basculerAutoAudition,
})
Label.demarrerAutoAuditions()

-- 💰 Ce que donne chaque produit Robux une fois acheté.
local produits: { [number]: (player: Player) -> boolean } = {}

if Config.PRODUITS.BOOST_X2 ~= 0 then
	produits[Config.PRODUITS.BOOST_X2] = function(player)
		local profil = Donnees.obtenir(player)
		if not profil then
			return false
		end
		-- Si un boost est déjà actif, on ajoute le temps à la suite.
		profil.finBoost = math.max(os.time(), profil.finBoost) + Config.DUREE_BOOST_SECONDES
		Label.mettreAJour(player)
		Label.notifier(player, "⚡ Boost x2 activé !")
		return true
	end
end

if Config.PRODUITS.SAC_D_ARGENT ~= 0 then
	produits[Config.PRODUITS.SAC_D_ARGENT] = function(player)
		if not Donnees.obtenir(player) then
			return false
		end
		local montant = math.max(Config.SAC_D_ARGENT_MINIMUM, Label.revenuParSeconde(player) * 60 * Config.SAC_D_ARGENT_MINUTES)
		Label.donnerArgent(player, montant)
		Label.notifier(player, "💰 +" .. Format.argent(montant) .. " !")
		return true
	end
end

if Config.PRODUITS.TOUR_DE_ROUE ~= 0 then
	produits[Config.PRODUITS.TOUR_DE_ROUE] = function(player)
		local profil = Donnees.obtenir(player)
		if not profil then
			return false
		end
		profil.toursRoue += 1
		Label.mettreAJour(player)
		Label.notifier(player, "🎡 Tour de roue ajouté : clique sur « 🎡 Tourner ! » à droite !")
		return true
	end
end

Boutique.demarrer({
	produits = produits,
	surNouveauPass = function(player, _nomDuPass)
		Label.verifierProfil(player)
		Label.mettreAJour(player)
		Label.envoyerInventaire(player)
		Label.notifier(player, "🙏 Merci pour ton achat ! C'est activé.")
	end,
})

local function faireApparaitre(player: Player)
	if not player.Parent then
		return
	end
	local terrain = Terrains.obtenir(player)
	if terrain then
		player.RespawnLocation = terrain.spawn
	end
	player:LoadCharacterAsync()
end

local function surJoueurAjoute(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local argent = Instance.new("IntValue")
	argent.Name = "Argent"
	argent.Parent = leaderstats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats
	leaderstats.Parent = player

	Donnees.charger(player)
	if not player.Parent then
		-- Le joueur est parti pendant le chargement.
		Donnees.liberer(player)
		return
	end
	Boutique.chargerPasses(player)
	Label.verifierProfil(player)
	-- Si Roblox n'a pas pu charger la sauvegarde, on prévient le joueur (après l'écran de chargement) :
	-- sinon il jouerait une partie entière sans savoir qu'elle ne sera pas gardée.
	if not Donnees.peutSauvegarder(player) then
		task.delay(8, function()
			if player.Parent then
				Label.notifier(player, "⚠️ Ta sauvegarde n'a pas pu être chargée. Rejoins un autre serveur pour la retrouver.")
			end
		end)
	end
	local profilCharge = Donnees.obtenir(player)
	-- Pour afficher l'écran de bienvenue aux tout nouveaux joueurs.
	local estNouveau = profilCharge ~= nil and profilCharge.rebirths == 0 and next(profilCharge.batiments) == nil
	player:SetAttribute("NouveauJoueur", estNouveau)
	-- 📰 Les anciens joueurs voient les nouveautés une fois par version.
	if profilCharge then
		player:SetAttribute("AfficherNouveautes", not estNouveau and profilCharge.versionVue ~= Config.VERSION)
		profilCharge.versionVue = Config.VERSION
		Label.appliquerOptions(player)
	end

	local terrain = Terrains.attribuer(player)

	-- 🏷️ Le titre au-dessus de la tête : le nom du label et les rebirths (⭐).
	local function majTitre()
		local personnage = player.Character
		local tete = personnage and personnage:FindFirstChild("Head")
		if not tete or not terrain then
			return
		end
		local gui = tete:FindFirstChild("Titre") :: BillboardGui?
		if not gui then
			local nouveau = Instance.new("BillboardGui")
			nouveau.Name = "Titre"
			nouveau.Size = UDim2.fromOffset(200, 44)
			nouveau.StudsOffset = Vector3.new(0, 2.4, 0)
			nouveau.MaxDistance = 80
			nouveau.Parent = tete
			for numero, couleur in { Color3.fromRGB(255, 205, 50), Color3.fromRGB(255, 255, 255) } do
				local ligne = Instance.new("TextLabel")
				ligne.Name = "Ligne" .. numero
				ligne.BackgroundTransparency = 1
				ligne.Position = UDim2.fromScale(0, (numero - 1) * 0.55)
				ligne.Size = UDim2.fromScale(1, if numero == 1 then 0.55 else 0.45)
				ligne.Font = Enum.Font.FredokaOne
				ligne.TextScaled = true
				ligne.TextColor3 = couleur
				ligne.TextStrokeTransparency = 0.4
				ligne.Parent = nouveau
			end
			gui = nouveau
		end
		assert(gui)
		local rebirths = player:GetAttribute("Rebirths")
		local nombre = if type(rebirths) == "number" then rebirths else 0
		local ligne1 = gui:FindFirstChild("Ligne1") :: TextLabel
		local ligne2 = gui:FindFirstChild("Ligne2") :: TextLabel
		ligne1.Text = "🎵 " .. terrain.nomLabel
		local etoiles = if nombre > 0 then string.rep("⭐", math.min(nombre, 5)) .. (if nombre > 5 then " x" .. nombre else "") else ""
		-- Les joueurs qui ont le Game Pass VIP ont un badge 👑 VIP.
		local vip = if player:GetAttribute("VIP") == true then "👑 VIP" else ""
		-- 💿 La dernière distinction obtenue (juste son emoji : 📀, 💿, 💎 ou 🏆).
		local distinction = player:GetAttribute("Distinction")
		local icone = if type(distinction) == "string" then string.match(distinction, "^(%S+)") or "" else ""
		local morceaux = {}
		for _, morceau in { vip, etoiles, icone } do
			if morceau ~= "" then
				table.insert(morceaux, morceau)
			end
		end
		ligne2.Text = table.concat(morceaux, "  ")
	end
	player:GetAttributeChangedSignal("Rebirths"):Connect(majTitre)
	player:GetAttributeChangedSignal("VIP"):Connect(majTitre)
	player:GetAttributeChangedSignal("Distinction"):Connect(majTitre)

	player.CharacterAdded:Connect(function(personnage)
		task.defer(function()
			personnage:WaitForChild("Head", 10)
			majTitre()
		end)
		local humanoid = personnage:WaitForChild("Humanoid") :: Humanoid
		-- Notre titre affiche déjà « Pseudo Records » : on cache le nom Roblox par défaut.
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.Died:Connect(function()
			task.delay(Players.RespawnTime, faireApparaitre, player)
		end)
	end)

	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	faireApparaitre(player)
	-- On laisse le temps à l'interface du joueur de se charger avant les messages.
	task.wait(2)
	if not player.Parent then
		return
	end

	if terrain then
		Label.notifier(player, "🎵 Bienvenue chez " .. terrain.nomLabel .. " !")
		local fete = workspace:GetAttribute("Fete")
		if type(fete) == "string" and fete ~= "" then
			Label.notifier(player, fete .. " : tous les revenus sont x" .. Config.FETE_MULTIPLICATEUR .. " aujourd'hui !")
		elseif workspace:GetAttribute("WeekEnd") == true then
			Label.notifier(player, "🎉 C'est le week-end : tous les revenus sont x" .. Config.WEEKEND_MULTIPLICATEUR .. " !")
		end
		local profil = Donnees.obtenir(player)
		if profil and not profil.batiments.garage then
			Label.notifier(player, "👉 Suis la flèche et marche sur le bouton vert « Garage du label » !")
		end
		Label.accueillir(player)
	else
		Label.notifier(player, "😕 Plus de terrain libre sur ce serveur, essaie un autre serveur.")
	end
end

Players.PlayerAdded:Connect(surJoueurAjoute)

-- 💎 Un joueur devient membre Premium pendant la partie : son bonus s'applique tout de suite.
Players.PlayerMembershipChanged:Connect(function(player)
	Label.mettreAJour(player)
	if player.MembershipType == Enum.MembershipType.Premium and Config.BONUS_PREMIUM > 0 then
		Label.notifier(player, string.format("💎 Merci ! Bonus Premium : +%d %% de revenus.", math.floor(Config.BONUS_PREMIUM * 100 + 0.5)))
	end
end)
for _, player in Players:GetPlayers() do
	task.spawn(surJoueurAjoute, player)
end

-- 👥 BONUS D'AMIS : on compte les amis Roblox de chaque joueur présents sur le serveur.
-- `amities[a][b]` garde la réponse de Roblox (une seule question par paire de joueurs).
local amities: { [Player]: { [Player]: boolean } } = {}
local function sontAmis(a: Player, b: Player): boolean
	local connus = amities[a] or {}
	amities[a] = connus
	if connus[b] == nil then
		local ok, amis = pcall(function()
			return a:IsFriendsWithAsync(b.UserId)
		end)
		if not ok then
			return false -- On redemandera au prochain comptage.
		end
		connus[b] = amis == true
		local inverse = amities[b] or {}
		amities[b] = inverse
		inverse[a] = amis == true
	end
	return connus[b]
end
-- `parti` : le joueur en train de quitter (encore dans la liste pendant PlayerRemoving).
local function recompterAmis(parti: Player?)
	for _, player in Players:GetPlayers() do
		if player == parti then
			continue
		end
		local nombre = 0
		for _, autre in Players:GetPlayers() do
			if autre ~= player and autre ~= parti and autre.Parent and sontAmis(player, autre) then
				nombre += 1
			end
		end
		Label.definirAmis(player, nombre)
		if player.Parent then
			Label.mettreAJour(player)
		end
	end
end
Players.PlayerAdded:Connect(function(nouveau)
	-- Un seul rappel par partie, après 10 minutes, s'il joue sans ami sur le serveur.
	task.delay(600, function()
		if nouveau.Parent and Label.nombreAmis(nouveau) == 0 then
			local pourcent = math.round(Config.BONUS_PAR_AMI * 100)
			Label.notifier(nouveau, "📨 Invite tes amis (⚙️ Options) : +" .. pourcent .. " % de revenus par ami présent !")
		end
	end)
	task.wait(2) -- Le temps que son profil soit chargé.
	-- Les amis déjà là sont prévenus de son arrivée.
	for _, autre in Players:GetPlayers() do
		if autre ~= nouveau and nouveau.Parent and sontAmis(autre, nouveau) then
			local pourcent = math.round(Config.BONUS_PAR_AMI * 100)
			Label.notifier(autre, "👥 Ton ami " .. nouveau.DisplayName .. " est là : +" .. pourcent .. " % de revenus !")
			Label.notifier(nouveau, "👥 Ton ami " .. autre.DisplayName .. " est là : +" .. pourcent .. " % de revenus !")
		end
	end
	recompterAmis()
end)
-- 🏠 BONUS DE GROUPE : vérifié à l'arrivée, puis toutes les 2 minutes
-- (pour qu'un joueur qui rejoint le groupe pendant la partie reçoive le bonus).
if Config.ID_GROUPE ~= 0 then
	local function verifierGroupe(player: Player)
		local ok, membre = pcall(function()
			return player:IsInGroupAsync(Config.ID_GROUPE)
		end)
		if ok and player.Parent then
			Label.definirMembreGroupe(player, membre == true)
		end
	end
	Players.PlayerAdded:Connect(function(player)
		verifierGroupe(player)
		-- Un seul rappel par partie, après 7 minutes, pour ceux qui ne sont pas membres.
		task.delay(420, function() -- 7 min : après le premier cadeau (5 min), avant le rappel des amis (10 min).
			if player.Parent and Label.multiplicateurGroupe(player) <= 1 then
				local pourcent = math.round(Config.BONUS_GROUPE * 100)
				Label.notifier(player, "🏠 Rejoins notre groupe Roblox : +" .. pourcent .. " % de revenus !")
			end
		end)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(verifierGroupe, player)
	end
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				task.spawn(verifierGroupe, player)
			end
		end
	end)
end

Players.PlayerRemoving:Connect(function(parti)
	amities[parti] = nil
	for _, connus in amities do
		connus[parti] = nil
	end
	task.spawn(recompterAmis, parti)
end)

Players.PlayerRemoving:Connect(function(player)
	Terrains.liberer(player)
	Label.oublier(player)
	-- Dernier score pour le classement (lu tout de suite, avant que le profil soit libéré).
	task.spawn(Classement.enregistrer, player)
	Donnees.liberer(player)
end)

-- 📡 Les demandes envoyées par les joueurs. On vérifie toujours le type des
-- valeurs reçues : un tricheur peut envoyer n'importe quoi.
local remotePromouvoir = Remotes.Promouvoir :: RemoteEvent
local remoteEquiper = Remotes.Equiper :: RemoteEvent
local remoteEquiperMeilleurs = Remotes.EquiperMeilleurs :: RemoteEvent
local remoteVendreDoublons = Remotes.VendreDoublons :: RemoteEvent
local remoteRelacher = Remotes.Relacher :: RemoteEvent
local remoteDemanderInventaire = Remotes.DemanderInventaire :: RemoteEvent
local remoteFusionner = Remotes.Fusionner :: RemoteEvent
local remoteRebirth = Remotes.Rebirth :: RemoteEvent
local remoteArgentTest = Remotes.ArgentTest :: RemoteEvent
local remoteReclamerCadeau = Remotes.ReclamerCadeau :: RemoteEvent
local remoteReglerVenteAuto = Remotes.ReglerVenteAuto :: RemoteEvent
local remoteReglerOption = Remotes.ReglerOption :: RemoteEvent
local remoteTournerRoue = Remotes.TournerRoue :: RemoteFunction
local remoteUtiliserCode = Remotes.UtiliserCode :: RemoteFunction
local remoteObtenirObjectifs = Remotes.ObtenirObjectifs :: RemoteFunction
local remoteReclamerObjectif = Remotes.ReclamerObjectif :: RemoteFunction

remotePromouvoir.OnServerEvent:Connect(function(player)
	Label.promouvoir(player)
end)

remoteEquiper.OnServerEvent:Connect(function(player, uid, equiper)
	if type(uid) == "string" and type(equiper) == "boolean" then
		Label.equiper(player, uid, equiper)
	end
end)

remoteEquiperMeilleurs.OnServerEvent:Connect(function(player)
	Label.equiperMeilleurs(player)
end)

-- Vente groupée : au plus une fois par seconde (elle parcourt tout l'inventaire).
local dernieresVentesGroupees: { [Player]: number } = {}
remoteVendreDoublons.OnServerEvent:Connect(function(player)
	if os.clock() - (dernieresVentesGroupees[player] or 0) < 1 then
		return
	end
	dernieresVentesGroupees[player] = os.clock()
	Label.vendreDoublons(player)
end)
Players.PlayerRemoving:Connect(function(player)
	dernieresVentesGroupees[player] = nil
end)

remoteRelacher.OnServerEvent:Connect(function(player, uid)
	if type(uid) == "string" then
		Label.relacher(player, uid)
	end
end)

-- Anti-abus : au plus une demande d'inventaire toutes les 0,5 seconde par joueur.
local dernieresDemandes: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	dernieresDemandes[player] = nil
end)
remoteDemanderInventaire.OnServerEvent:Connect(function(player)
	local maintenant = os.clock()
	if (dernieresDemandes[player] or 0) + 0.5 > maintenant then
		return
	end
	dernieresDemandes[player] = maintenant
	Label.envoyerInventaire(player)
end)

remoteFusionner.OnServerEvent:Connect(function(player, idArtiste)
	if type(idArtiste) == "string" then
		Label.fusionner(player, idArtiste)
	end
end)

remoteRebirth.OnServerEvent:Connect(function(player)
	Label.rebirth(player)
end)

remoteArgentTest.OnServerEvent:Connect(function(player, quoi)
	if quoi == nil then
		Label.argentDeTest(player)
	end
end)

remoteReclamerCadeau.OnServerEvent:Connect(function(player)
	Label.ouvrirCadeau(player)
end)

remoteReglerVenteAuto.OnServerEvent:Connect(function(player, niveau)
	if type(niveau) == "number" and niveau == niveau then
		Label.reglerVenteAuto(player, niveau)
	end
end)

local derniereRoue: { [Player]: number } = {}
remoteTournerRoue.OnServerInvoke = function(player)
	if os.clock() - (derniereRoue[player] or 0) < 2 then
		return nil
	end
	derniereRoue[player] = os.clock()
	return Label.tournerRoue(player)
end
Players.PlayerRemoving:Connect(function(player)
	derniereRoue[player] = nil
end)

remoteReglerOption.OnServerEvent:Connect(function(player, nom, active)
	if type(nom) == "string" and type(active) == "boolean" then
		Label.reglerOption(player, nom, active)
	end
end)

local dernierCode: { [Player]: number } = {}
remoteUtiliserCode.OnServerInvoke = function(player, texte)
	if type(texte) ~= "string" or #texte > 40 then
		return "❌ Code invalide."
	end
	-- Une tentative toutes les 2 secondes maximum, pour éviter qu'on devine les codes.
	if (dernierCode[player] or 0) + 2 > os.clock() then
		return "Doucement ! Réessaie dans 2 secondes."
	end
	dernierCode[player] = os.clock()
	return Label.utiliserCode(player, texte)
end
Players.PlayerRemoving:Connect(function(player)
	dernierCode[player] = nil
end)

-- Anti-abus : si on redemande la liste très vite, on renvoie la même (gardée 0,5 seconde).
local listesRecentes: { [Player]: { temps: number, liste: any } } = {}
remoteObtenirObjectifs.OnServerInvoke = function(player)
	local recente = listesRecentes[player]
	if recente and os.clock() - recente.temps < 0.5 then
		return recente.liste
	end
	local liste = Label.listeObjectifs(player)
	listesRecentes[player] = { temps = os.clock(), liste = liste }
	return liste
end
Players.PlayerRemoving:Connect(function(player)
	listesRecentes[player] = nil
end)

remoteReclamerObjectif.OnServerInvoke = function(player, id)
	if type(id) ~= "string" then
		return "Objectif inconnu."
	end
	listesRecentes[player] = nil -- La liste a changé : on la recalculera.
	return Label.reclamerObjectif(player, id)
end

Classement.demarrer()

-- 🎉 Le week-end (samedi et dimanche, heure UTC), les revenus sont multipliés.
if Config.WEEKEND_MULTIPLICATEUR > 1 then
	task.spawn(function()
		while true do
			local jour = os.date("!*t").wday -- 1 = dimanche, 7 = samedi.
			local weekEnd = jour == 1 or jour == 7
			if workspace:GetAttribute("WeekEnd") ~= weekEnd then
				workspace:SetAttribute("WeekEnd", weekEnd)
				for _, player in Players:GetPlayers() do
					Label.mettreAJour(player)
					if weekEnd then
						Label.notifier(player, "🎉 C'est le week-end : tous les revenus sont x" .. Config.WEEKEND_MULTIPLICATEUR .. " !")
					end
				end
			end
			task.wait(60)
		end
	end)
end

-- 🎆 Jours de fête (Noël, Nouvel An…) : revenus multipliés toute la journée (heure UTC).
local feteDeTest: string? = nil -- 🧪 Dans Studio, le bouton « 🧪 Fête » la force.
local function feteDuJour(): string
	if feteDeTest then
		return feteDeTest
	end
	local date = os.date("!*t")
	return Config.JOURS_DE_FETE[date.month .. "-" .. date.day] or ""
end
local function verifierFete()
	local fete = feteDuJour()
	if workspace:GetAttribute("Fete") ~= fete then
		workspace:SetAttribute("Fete", fete)
		for _, player in Players:GetPlayers() do
			Label.mettreAJour(player)
			if fete ~= "" then
				Label.notifier(player, fete .. " : tous les revenus sont x" .. Config.FETE_MULTIPLICATEUR .. " aujourd'hui !")
			end
		end
	end
end
workspace:SetAttribute("Fete", feteDuJour())
task.spawn(function()
	while true do
		task.wait(60)
		verifierFete()
	end
end)

-- 🧪 Boutons de test Studio : « Fête » (active ou coupe un jour de fête) et « Concert » (le réussit).
remoteArgentTest.OnServerEvent:Connect(function(_player, quoi)
	if not (RunService:IsStudio() and Config.BOUTON_TEST_STUDIO) then
		return
	end
	if quoi == "fete" then
		feteDeTest = if workspace:GetAttribute("Fete") ~= "" then "" else "🎄 Noël (test)"
		verifierFete()
	elseif quoi == "concert" then
		Label.concertDeTest()
	end
end)

-- 🌅 Minuit (UTC) pour les joueurs déjà connectés : nouvel artiste du jour, nouvelles quêtes
-- et récompense quotidienne, sans devoir se reconnecter.
workspace:SetAttribute("ArtisteDuJour", Calculs.artisteDuJour())
task.spawn(function()
	local jour = os.time() // 86400
	while true do
		task.wait(30)
		local maintenant = os.time() // 86400
		if maintenant ~= jour then
			jour = maintenant
			local id = Calculs.artisteDuJour()
			workspace:SetAttribute("ArtisteDuJour", id)
			for _, player in Players:GetPlayers() do
				Label.mettreAJour(player) -- Recalcule les revenus et remet les quêtes du jour à zéro.
				Label.notifier(player, "🌅 Nouveau jour : 3 nouvelles quêtes du jour t'attendent (🎯 Objectifs) !")
				if Config.MULTIPLICATEUR_ARTISTE_DU_JOUR > 1 then
					Label.notifier(player, "⭐ Nouvel artiste du jour : " .. Artistes[id].nom .. " (" .. (Calculs.castingDe(id) or "?") .. "), revenus x" .. Config.MULTIPLICATEUR_ARTISTE_DU_JOUR .. " !")
				end
				Label.recompenseJournaliere(player)
			end
		end
	end
end)

-- 🍀 Heure de chance pour tout le serveur, à intervalles réguliers.
if Config.CHANCE_INTERVALLE_MINUTES > 0 then
	task.spawn(function()
		while true do
			task.wait(Config.CHANCE_INTERVALLE_MINUTES * 60)
			workspace:SetAttribute("FinChance", os.time() + Config.CHANCE_DUREE_MINUTES * 60)
			for _, player in Players:GetPlayers() do
				Label.notifier(player, "🍀 HEURE DE CHANCE ! Artistes rares x" .. Config.CHANCE_MULTIPLICATEUR .. " pendant " .. Config.CHANCE_DUREE_MINUTES .. " min, vite !")
			end
		end
	end)
end

-- 🔥 Frénésie de clics pour tout le serveur, à intervalles réguliers.
-- Lance une frénésie et attend sa fin (rien si une frénésie est déjà en cours).
local function lancerFrenesie()
	local fin = workspace:GetAttribute("FinFrenesie")
	if type(fin) == "number" and fin > os.time() then
		return
	end
	workspace:SetAttribute("FinFrenesie", os.time() + Config.FRENESIE_DUREE_SECONDES)
	for _, player in Players:GetPlayers() do
		Label.notifier(player, "🔥 FRÉNÉSIE ! Les clics sur Promouvoir rapportent x" .. Config.FRENESIE_MULTIPLICATEUR .. " pendant " .. Config.FRENESIE_DUREE_SECONDES .. " secondes !")
		Label.mettreAJour(player) -- Pour que le « +X $ » affiché au clic soit le bon.
	end
	task.wait(Config.FRENESIE_DUREE_SECONDES + 1)
	for _, player in Players:GetPlayers() do
		Label.bilanFrenesie(player) -- Avant la mise à jour : le record compte pour un objectif.
		Label.mettreAJour(player)
	end
end

-- 🧪 Dans Studio, le bouton « 🧪 Frénésie » en lance une tout de suite (pour tester).
remoteArgentTest.OnServerEvent:Connect(function(_player, quoi)
	if quoi == "frenesie" and RunService:IsStudio() and Config.BOUTON_TEST_STUDIO then
		task.spawn(lancerFrenesie)
	end
end)

if Config.FRENESIE_INTERVALLE_MINUTES > 0 then
	task.spawn(function()
		while true do
			local attente = Config.FRENESIE_INTERVALLE_MINUTES * 60
			-- Une annonce 30 secondes avant, pour que les joueurs se tiennent prêts.
			if attente > 60 then
				task.wait(attente - 30)
				for _, player in Players:GetPlayers() do
					Label.notifier(player, "🔥 Frénésie dans 30 secondes : prépare-toi à cliquer sur Promouvoir !")
				end
				task.wait(30)
			else
				task.wait(attente)
			end
			lancerFrenesie()
		end
	end)
end

-- 🌗 Cycle jour/nuit : l'heure avance doucement.
if Config.DUREE_JOURNEE_MINUTES > 0 then
	task.spawn(function()
		local heuresParSeconde = 24 / (Config.DUREE_JOURNEE_MINUTES * 60)
		while true do
			local ecoule = task.wait(0.5)
			Lighting.ClockTime = (Lighting.ClockTime + ecoule * heuresParSeconde) % 24
		end
	end)
end

-- 💡 Les lumières marquées « LumiereNuit » ne s'allument que la nuit.
local function estLaNuit(): boolean
	return Lighting.ClockTime < 6.3 or Lighting.ClockTime > 17.7
end
local nuit = estLaNuit()
local function reglerLumiere(lumiere: Instance)
	if lumiere:IsA("Light") then
		lumiere.Enabled = nuit
	end
end
for _, lumiere in CollectionService:GetTagged("LumiereNuit") do
	reglerLumiere(lumiere)
end
CollectionService:GetInstanceAddedSignal("LumiereNuit"):Connect(reglerLumiere)
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	if estLaNuit() ~= nuit then
		nuit = not nuit
		for _, lumiere in CollectionService:GetTagged("LumiereNuit") do
			reglerLumiere(lumiere)
		end
	end
end)

Label.demarrerRevenus(function()
	return Players:GetPlayers()
end)
