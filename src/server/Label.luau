-- 🎵 LA LOGIQUE DU LABEL
-- Tout ce qui touche à l'argent : revenus, achats de bâtiments, auditions,
-- artistes équipés, fusion, rebirth, codes, récompenses…
-- Toutes les vérifications se font ici, sur le serveur, pour empêcher la triche.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local BadgeService = game:GetService("BadgeService")

local Config = require(ReplicatedStorage.Shared.Config)
local Batiments = require(ReplicatedStorage.Shared.Batiments)
local Castings = require(ReplicatedStorage.Shared.Castings)
local Artistes = require(ReplicatedStorage.Shared.Artistes)
local Raretes = require(ReplicatedStorage.Shared.Raretes)
local Format = require(ReplicatedStorage.Shared.Format)
local Calculs = require(ReplicatedStorage.Shared.Calculs)
local Objectifs = require(ReplicatedStorage.Shared.Objectifs)
local Quetes = require(ReplicatedStorage.Shared.Quetes)
local Donnees = require(script.Parent.Donnees)
local Terrains = require(script.Parent.Terrains)
local Boutique = require(script.Parent.Boutique)

local Remotes = ReplicatedStorage.Remotes
local remoteNotification = Remotes.Notification :: RemoteEvent
local remoteResultatAudition = Remotes.ResultatAudition :: RemoteEvent
local remoteInventaire = Remotes.Inventaire :: RemoteEvent
local remoteEffet = Remotes.Effet :: RemoteEvent

local Label = {}

local batimentParId: { [string]: Batiments.Batiment } = {}
for _, batiment in Batiments do
	batimentParId[batiment.id] = batiment
end

local castingParId: { [string]: Castings.Casting } = {}
for _, casting in Castings do
	castingParId[casting.id] = casting
end

-- Pour ne pas répéter « il te manque X $ » 30 fois par seconde.
local derniereAlerte: { [Player]: number } = {}
local clics: { [Player]: { debut: number, nombre: number } } = {}
local distinctionsVues: { [Player]: number } = {} -- 💿 Dernière distinction déjà fêtée (cette session).
local gainsFrenesie: { [Player]: { argent: number, clics: number } } = {} -- 🔥 Pour le bilan de fin de frénésie.

function Label.notifier(player: Player, message: string)
	remoteNotification:FireClient(player, message)
end

-- Demande à l'interface du joueur de jouer un effet (son, confettis…).
function Label.effet(player: Player, nom: string, details: any?)
	remoteEffet:FireClient(player, nom, details)
end

local function compter(ensemble: { [string]: boolean }): number
	local n = 0
	for _ in ensemble do
		n += 1
	end
	return n
end

function Label.emplacements(player: Player): number
	local profil = Donnees.obtenir(player)
	local bonusVIP = if Boutique.possede(player, "VIP") then Config.EMPLACEMENTS_BONUS_VIP else 0
	local bonusRebirth = if profil then Calculs.emplacementsRebirth(profil.rebirths) else 0
	return Config.EMPLACEMENTS_DE_BASE + bonusVIP + bonusRebirth
end

-- 🏅 Donne un badge Roblox (une seule tentative par partie et par badge).
local badgesTentes: { [Player]: { [string]: boolean } } = {}
local function donnerBadge(player: Player, nom: string)
	local id = (Config.BADGES :: any)[nom]
	if type(id) ~= "number" or id == 0 then
		return
	end
	local tentes = badgesTentes[player] or {}
	badgesTentes[player] = tentes
	if tentes[nom] then
		return
	end
	tentes[nom] = true
	task.spawn(function()
		local ok, possede = pcall(function()
			return BadgeService:UserHasBadgeAsync(player.UserId, id)
		end)
		if ok and not possede then
			local okDon, erreur = pcall(function()
				BadgeService:AwardBadgeAsync(player.UserId, id)
			end)
			if not okDon then
				warn("[Badges] Impossible de donner le badge " .. nom .. " : " .. tostring(erreur))
			end
		end
	end)
end

local NOMBRE_ARTISTES = 0
for _ in Artistes do
	NOMBRE_ARTISTES += 1
end

-- 👥 Nombre d'amis Roblox présents sur le serveur (compté par Main).
local amisPresents: { [Player]: number } = {}
function Label.definirAmis(player: Player, nombre: number)
	amisPresents[player] = nombre
end
function Label.nombreAmis(player: Player): number
	return amisPresents[player] or 0
end
local function bonusAmis(player: Player): number
	return 1 + Config.BONUS_PAR_AMI * math.min(amisPresents[player] or 0, Config.AMIS_MAX)
end

-- 🏠 Membres du groupe Roblox du jeu (vérifié par Main).
local membresGroupe: { [Player]: boolean } = {}
function Label.definirMembreGroupe(player: Player, membre: boolean)
	membresGroupe[player] = membre
end
local function bonusGroupe(player: Player): number
	return if membresGroupe[player] then 1 + Config.BONUS_GROUPE else 1
end
Label.multiplicateurGroupe = bonusGroupe

-- 💎 Bonus des membres Roblox Premium.
local function bonusPremium(player: Player): number
	return if player.MembershipType == Enum.MembershipType.Premium then 1 + Config.BONUS_PREMIUM else 1
end

-- Tous les bonus de revenus multipliés ensemble.
function Label.multiplicateur(player: Player): number
	local profil = Donnees.obtenir(player)
	if not profil then
		return 1
	end
	local multi = Calculs.bonusRebirth(profil.rebirths) * Calculs.bonusIndex(compter(profil.decouverts))
	if Boutique.possede(player, "ARGENT_X2") then
		multi *= 2
	end
	if profil.finBoost > os.time() then
		multi *= 2
	end
	return multi * Label.multiplicateurEvenement() * bonusAmis(player) * bonusGroupe(player) * bonusPremium(player)
end

-- 🎉 Week-end ou jour de fête : c'est le plus fort des deux qui compte (ils ne s'additionnent pas).
function Label.multiplicateurEvenement(): number
	local multi = 1
	if workspace:GetAttribute("WeekEnd") == true then
		multi = math.max(multi, Config.WEEKEND_MULTIPLICATEUR)
	end
	local fete = workspace:GetAttribute("Fete")
	if type(fete) == "string" and fete ~= "" then
		multi = math.max(multi, Config.FETE_MULTIPLICATEUR)
	end
	return multi
end

-- Le détail du multiplicateur, à afficher dans les statistiques (ex : « Rebirths x1.5 • Index x1.2 »).
local function detailMultiplicateur(player: Player, profil: Donnees.Profil): string
	local morceaux = {}
	local function ajouter(nom: string, valeur: number)
		if valeur > 1.001 then
			table.insert(morceaux, nom .. " x" .. string.format("%.2f", valeur):gsub("%.?0+$", ""))
		end
	end
	ajouter("Rebirths", Calculs.bonusRebirth(profil.rebirths))
	ajouter("Index", Calculs.bonusIndex(compter(profil.decouverts)))
	ajouter("Game Pass", if Boutique.possede(player, "ARGENT_X2") then 2 else 1)
	ajouter("Boost", if profil.finBoost > os.time() then 2 else 1)
	local fete = workspace:GetAttribute("Fete")
	ajouter(if type(fete) == "string" and fete ~= "" then fete else "Week-end", Label.multiplicateurEvenement())
	ajouter("Amis", bonusAmis(player))
	ajouter("Groupe", bonusGroupe(player))
	ajouter("💎 Premium", bonusPremium(player))
	return if #morceaux > 0 then table.concat(morceaux, " • ") else "aucun bonus pour l'instant"
end

local function trouverArtiste(profil: Donnees.Profil, uid: string): (Donnees.ArtistePossede?, number?)
	for index, possede in profil.artistes do
		if possede.uid == uid then
			return possede, index
		end
	end
	return nil, nil
end

-- Revenu par seconde AVANT les bonus (bâtiments + artistes équipés).
function Label.revenuDeBase(player: Player): number
	local profil = Donnees.obtenir(player)
	if not profil then
		return 0
	end
	local total = 0
	for id in profil.batiments do
		local batiment = batimentParId[id]
		if batiment then
			total += batiment.revenu
		end
	end
	for _, uid in profil.equipes do
		local possede = trouverArtiste(profil, uid)
		if possede then
			total += Calculs.revenuArtiste(possede.id, possede.dore)
		end
	end
	return total
end

function Label.revenuParSeconde(player: Player): number
	return Label.revenuDeBase(player) * Label.multiplicateur(player)
end

function Label.valeurClic(player: Player): number
	local valeur = math.max(Config.CLIC_MINIMUM, math.floor(Label.revenuParSeconde(player) * Config.CLIC_POURCENTAGE_DU_REVENU))
	-- 🔥 Pendant une frénésie, chaque clic rapporte plus.
	local finFrenesie = workspace:GetAttribute("FinFrenesie")
	if type(finFrenesie) == "number" and os.time() < finFrenesie then
		valeur *= Config.FRENESIE_MULTIPLICATEUR
	end
	return valeur
end

-- 🎯 Avancement d'un objectif : (progrès actuel, valeur à atteindre).
local function avancement(profil: Donnees.Profil, objectif: Objectifs.Objectif): (number, number)
	if objectif.type == "batiment" then
		local possede = profil.batiments[objectif.cible :: string] == true
		return (if possede then 1 else 0), 1
	end
	local cible = objectif.cible :: number
	if objectif.type == "auditions" then
		return profil.stats.auditions, cible
	elseif objectif.type == "fusions" then
		return profil.stats.fusions, cible
	elseif objectif.type == "clics" then
		return profil.stats.clics, cible
	elseif objectif.type == "decouverts" then
		return compter(profil.decouverts), cible
	elseif objectif.type == "rebirths" then
		return profil.rebirths, cible
	elseif objectif.type == "concerts" then
		return profil.stats.concerts, cible
	elseif objectif.type == "frenesie" then
		return profil.stats.recordFrenesie, cible
	end
	return 0, cible
end

-- 📅 QUÊTES DU JOUR
-- Remet les compteurs à zéro quand on change de jour.
local function quotidienAJour(profil: Donnees.Profil)
	local aujourdhui = os.time() // 86400
	if profil.quotidien.jour ~= aujourdhui then
		profil.quotidien = { jour = aujourdhui, compteurs = {}, reclamees = {} }
	end
end

-- Ajoute `n` au compteur d'un type de quête (auditions, clics, ventes…).
function Label.compterQuete(player: Player, typeQuete: string, n: number)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	quotidienAJour(profil)
	local compteurs = profil.quotidien.compteurs
	compteurs[typeQuete] = (compteurs[typeQuete] or 0) + n
end

local function quetesDuJoueur(player: Player, profil: Donnees.Profil)
	quotidienAJour(profil)
	return Quetes.duJour(player.UserId, profil.quotidien.jour)
end

local function recompenseQuete(player: Player, minutes: number, difficulte: number): number
	return math.max(Quetes.MINIMUM * difficulte, Label.revenuParSeconde(player) * 60 * minutes * difficulte)
end

local function quetesAReclamer(player: Player, profil: Donnees.Profil): number
	local n = 0
	for _, choix in quetesDuJoueur(player, profil) do
		local progres = profil.quotidien.compteurs[choix.quete.type] or 0
		if progres >= choix.cible and not profil.quotidien.reclamees[choix.quete.id] then
			n += 1
		end
	end
	return n
end

local function objectifsAReclamer(profil: Donnees.Profil): number
	local n = 0
	for _, objectif in Objectifs do
		local progres, cible = avancement(profil, objectif)
		if progres >= cible and not profil.objectifsReclames[objectif.id] then
			n += 1
		end
	end
	return n
end

local function recompenseObjectif(player: Player, objectif: Objectifs.Objectif): number
	return math.max(objectif.minimum, Label.revenuParSeconde(player) * 60 * objectif.minutes)
end

-- La liste des objectifs avec leur avancement, pour l'interface.
function Label.listeObjectifs(player: Player): { any }
	local profil = Donnees.obtenir(player)
	local liste = {}
	if not profil then
		return liste
	end
	for _, choix in quetesDuJoueur(player, profil) do
		local progres = profil.quotidien.compteurs[choix.quete.type] or 0
		table.insert(liste, {
			id = "q_" .. choix.quete.id,
			texte = string.format(choix.quete.texte, choix.cible),
			quotidien = true,
			progres = math.floor(math.min(progres, choix.cible)),
			cible = choix.cible,
			reclame = profil.quotidien.reclamees[choix.quete.id] == true,
			recompense = recompenseQuete(player, choix.quete.minutes, choix.difficulte),
		})
	end
	for _, objectif in Objectifs do
		local progres, cible = avancement(profil, objectif)
		table.insert(liste, {
			id = objectif.id,
			progres = math.min(progres, cible),
			cible = cible,
			reclame = profil.objectifsReclames[objectif.id] == true,
			recompense = recompenseObjectif(player, objectif),
		})
	end
	return liste
end

function Label.reclamerObjectif(player: Player, id: string): string
	local profil = Donnees.obtenir(player)
	if not profil then
		return "Réessaie dans quelques secondes."
	end
	if string.sub(id, 1, 2) == "q_" then
		local idQuete = string.sub(id, 3)
		for _, choix in quetesDuJoueur(player, profil) do
			if choix.quete.id == idQuete then
				if profil.quotidien.reclamees[idQuete] then
					return "Déjà réclamée !"
				end
				local progres = profil.quotidien.compteurs[choix.quete.type] or 0
				if progres < choix.cible then
					return string.format("Pas encore terminée ! (%d/%d)", math.floor(progres), choix.cible)
				end
				profil.quotidien.reclamees[idQuete] = true
				local gain = recompenseQuete(player, choix.quete.minutes, choix.difficulte)
				Label.donnerArgent(player, gain)
				Label.mettreAJour(player) -- Le badge des objectifs change tout de suite.
				Label.effet(player, "recompense")
				return "📅 Quête du jour réussie : +" .. Format.argent(gain) .. " !"
			end
		end
		return "Cette quête n'est plus disponible (nouveau jour !)."
	end
	for _, objectif in Objectifs do
		if objectif.id == id then
			if profil.objectifsReclames[id] then
				return "Déjà réclamé !"
			end
			local progres, cible = avancement(profil, objectif)
			if progres < cible then
				return "Pas encore terminé ! (" .. Format.nombre(math.floor(progres)) .. "/" .. Format.nombre(cible) .. ")"
			end
			profil.objectifsReclames[id] = true
			local gain = recompenseObjectif(player, objectif)
			Label.donnerArgent(player, gain)
			Label.mettreAJour(player) -- Le badge des objectifs change tout de suite.
			Label.effet(player, "recompense")
			return "🎯 Objectif réussi : +" .. Format.argent(gain) .. " !"
		end
	end
	return "Objectif inconnu."
end

-- Met à jour tout ce que le joueur voit : argent, revenu, artistes qui le suivent…
local derniereMajComplete: { [Player]: number } = {}

function Label.mettreAJour(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	derniereMajComplete[player] = os.clock()
	-- 💿 Distinctions : à l'arrivée on note juste la dernière obtenue ; ensuite chaque nouvelle est fêtée.
	local niveau = 0
	for index, distinction in Config.DISTINCTIONS do
		if profil.totalGagne >= distinction.seuil then
			niveau = index
			if distinction.badge then
				donnerBadge(player, distinction.badge) -- Une seule tentative par partie.
			end
		end
	end
	local dejaVue = distinctionsVues[player]
	distinctionsVues[player] = niveau
	player:SetAttribute("Distinction", if niveau > 0 then Config.DISTINCTIONS[niveau].nom else "")
	if dejaVue and niveau > dejaVue then
		local nom = Config.DISTINCTIONS[niveau].nom
		Label.effet(player, "distinction", nom)
		Label.notifier(player, nom .. " ! Ton label a gagné plus de " .. Format.argent(Config.DISTINCTIONS[niveau].seuil) .. " au total.")
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local argent = leaderstats:FindFirstChild("Argent")
		if argent and argent:IsA("IntValue") then
			argent.Value = math.floor(math.min(profil.argent, 2 ^ 62))
		end
		local rebirths = leaderstats:FindFirstChild("Rebirths")
		if rebirths and rebirths:IsA("IntValue") then
			rebirths.Value = profil.rebirths
		end
	end
	player:SetAttribute("Argent", profil.argent)
	player:SetAttribute("Revenu", Label.revenuParSeconde(player))
	player:SetAttribute("Multiplicateur", Label.multiplicateur(player))
	player:SetAttribute("DetailMultiplicateur", detailMultiplicateur(player, profil))
	player:SetAttribute("ValeurClic", Label.valeurClic(player))
	player:SetAttribute("FinBoost", profil.finBoost)
	player:SetAttribute("Rebirths", profil.rebirths)
	player:SetAttribute("VIP", Boutique.possede(player, "VIP"))
	player:SetAttribute("Manager", Boutique.possede(player, "MANAGER"))
	player:SetAttribute("ProchaineRoue", profil.prochaineRoue)
	player:SetAttribute("ToursRoue", profil.toursRoue)
	player:SetAttribute("PrixRebirth", Calculs.prixRebirth(profil.rebirths))
	player:SetAttribute("ObjectifsAReclamer", objectifsAReclamer(profil) + quetesAReclamer(player, profil))
	-- 📊 Statistiques (affichées dans la fenêtre Options).
	player:SetAttribute("StatTotalGagne", profil.totalGagne)
	player:SetAttribute("VenteAuto", profil.venteAuto)
	player:SetAttribute("StatAuditions", profil.stats.auditions)
	player:SetAttribute("StatFusions", profil.stats.fusions)
	player:SetAttribute("StatClics", profil.stats.clics)
	player:SetAttribute("StatVentes", profil.stats.ventes)
	player:SetAttribute("StatConcerts", profil.stats.concerts)
	player:SetAttribute("StatRecordFrenesie", profil.stats.recordFrenesie)
	player:SetAttribute("StatTemps", math.floor(profil.stats.tempsDeJeu / 60))
	player:SetAttribute("StatSerie", profil.serieJours)
	player:SetAttribute("StatDecouverts", compter(profil.decouverts))
	player:SetAttribute(
		"PeutRebirth",
		profil.batiments[Config.REBIRTH_BATIMENT_REQUIS] == true and profil.argent >= Calculs.prixRebirth(profil.rebirths)
	)

	-- La liste des artistes équipés, lue par chaque joueur pour afficher les figurines.
	-- Un artiste doré est noté « id:or ».
	local suiveurs = {}
	for _, uid in profil.equipes do
		local possede = trouverArtiste(profil, uid)
		if possede then
			table.insert(suiveurs, if possede.dore then possede.id .. ":or" else possede.id)
		end
	end
	player:SetAttribute("Suiveurs", table.concat(suiveurs, ","))
end

-- Les envois trop rapprochés sont regroupés : au plus un envoi toutes les 0,2 seconde
-- (sinon, cliquer très vite sur « Équiper » enverrait tout l'inventaire à chaque clic).
local dernierEnvoi: { [Player]: number } = {}
local envoiPrevu: { [Player]: boolean } = {}

function Label.envoyerInventaire(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local attente = (dernierEnvoi[player] or 0) + 0.2 - os.clock()
	if attente > 0 then
		if not envoiPrevu[player] then
			envoiPrevu[player] = true
			task.delay(attente, function()
				envoiPrevu[player] = nil
				if player.Parent then
					Label.envoyerInventaire(player)
				end
			end)
		end
		return
	end
	dernierEnvoi[player] = os.clock()
	remoteInventaire:FireClient(player, {
		artistes = profil.artistes,
		equipes = profil.equipes,
		emplacements = Label.emplacements(player),
		max = Config.INVENTAIRE_MAX,
		decouverts = profil.decouverts,
	})
end

function Label.donnerArgent(player: Player, montant: number)
	local profil = Donnees.obtenir(player)
	if not profil or montant ~= montant or montant <= 0 then
		return
	end
	profil.argent += montant
	profil.totalGagne += montant
	-- La mise à jour complète (objectifs, quêtes, multiplicateur…) coûte cher : avec les clics,
	-- elle pourrait tourner 12 fois par seconde. On la fait au plus toutes les 0,5 seconde,
	-- et entre-temps on met seulement à jour l'argent.
	if os.clock() - (derniereMajComplete[player] or 0) >= 0.5 then
		Label.mettreAJour(player)
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local argent = leaderstats and leaderstats:FindFirstChild("Argent")
	if argent and argent:IsA("IntValue") then
		argent.Value = math.floor(math.min(profil.argent, 2 ^ 62))
	end
	player:SetAttribute("Argent", profil.argent)
	player:SetAttribute("StatTotalGagne", profil.totalGagne)
	player:SetAttribute(
		"PeutRebirth",
		profil.batiments[Config.REBIRTH_BATIMENT_REQUIS] == true and profil.argent >= Calculs.prixRebirth(profil.rebirths)
	)
end

local function alerterManqueArgent(player: Player, prix: number, argent: number)
	local maintenant = os.clock()
	if (derniereAlerte[player] or 0) + 2 > maintenant then
		return
	end
	derniereAlerte[player] = maintenant
	local manque = prix - argent
	local message = "💸 Il te manque " .. Format.argent(manque) .. " !"
	-- Une idée de l'attente, au rythme actuel (hors clics).
	local revenu = Label.revenuParSeconde(player)
	if revenu > 0 then
		local secondes = math.ceil(manque / revenu)
		local attente = if secondes < 60
			then secondes .. " s"
			elseif secondes < 3600 then math.ceil(secondes / 60) .. " min"
			elseif secondes < 86400 then math.ceil(secondes / 3600) .. " h"
			else nil
		-- Au-delà d'un jour, le chiffre ne veut plus rien dire : on conseille plutôt.
		message ..= if attente then " (environ " .. attente .. " de revenus)" else " Construis et signe des artistes pour gagner plus vite."
	end
	Label.notifier(player, message)
end

function Label.acheterBatiment(player: Player, id: string)
	local profil = Donnees.obtenir(player)
	local batiment = batimentParId[id]
	if not profil or not batiment or profil.batiments[id] then
		return
	end
	-- On doit acheter les bâtiments dans l'ordre.
	for _, autre in Batiments do
		if autre.id == id then
			break
		end
		if not profil.batiments[autre.id] then
			return
		end
	end
	if profil.argent < batiment.prix then
		alerterManqueArgent(player, batiment.prix, profil.argent)
		return
	end
	profil.argent -= batiment.prix
	profil.batiments[id] = true
	Terrains.rafraichir(player, id)
	Label.mettreAJour(player)
	Label.effet(player, "achat")
	-- Le vrai gain, bonus compris (rebirths, index, amis, boost…) : le panneau, lui, montre le revenu de base.
	local multi = Label.multiplicateur(player)
	Label.notifier(
		player,
		"🏗️ " .. batiment.nom .. " construit ! +" .. Format.argent(batiment.revenu * multi) .. "/s" .. (if multi > 1 then " avec tes bonus" else "")
	)
	for _, casting in Castings do
		if casting.debloquePar == id then
			if Calculs.castingDebloque(casting, profil.batiments, profil.rebirths) then
				Label.notifier(player, "🎤 Nouveau casting débloqué : " .. casting.nom .. " !")
			else
				Label.notifier(player, "🌌 Le " .. casting.nom .. " apparaîtra ici après ton premier rebirth !")
			end
		end
	end
	if id == Config.REBIRTH_BATIMENT_REQUIS then
		Label.notifier(player, "🔁 Le REBIRTH est débloqué ! Regarde le bouton Rebirth à gauche.")
	end
end

-- Tire un artiste au hasard selon les chances du casting.
local function tirerArtiste(player: Player, casting: Castings.Casting): string
	local chanceux = Boutique.possede(player, "OREILLE_D_OR")
	local finChance = workspace:GetAttribute("FinChance")
	local heureDeChance = type(finChance) == "number" and finChance > os.time()
	local poids = {}
	local total = 0
	for _, chance in casting.chances do
		local valeur = chance.chance
		if Raretes[Artistes[chance.artiste].rarete].ordre >= 3 then
			-- Le Game Pass « Oreille d'or » double les chances des artistes Rare et mieux.
			if chanceux then
				valeur *= 2
			end
			-- Pendant l'heure de chance aussi (et ça s'ajoute à l'Oreille d'or).
			if heureDeChance then
				valeur *= Config.CHANCE_MULTIPLICATEUR
			end
		end
		table.insert(poids, valeur)
		total += valeur
	end
	local tirage = Random.new():NextNumber(0, total)
	for index, chance in casting.chances do
		tirage -= poids[index]
		if tirage <= 0 then
			return chance.artiste
		end
	end
	return casting.chances[#casting.chances].artiste
end

-- 💰 Ce que rapporte la vente d'un artiste (plafonné, voir Config.VENTE_MAX_PART_DU_PRIX).
local function primeVente(player: Player, idArtiste: string, dore: boolean): number
	return Calculs.primeVente(idArtiste, dore, Label.multiplicateur(player))
end

-- Dernière alerte « label presque plein » (une par minute au maximum).
local alertesPlein: { [Player]: number } = {}

-- Fait passer `nombre` auditions d'un coup (1, ou 3 avec le Game Pass « Triple audition »).
-- Renvoie le nombre d'auditions vraiment faites (0 si pas assez d'argent, etc.).
function Label.auditionner(player: Player, castingId: string, nombre: number?): number
	local profil = Donnees.obtenir(player)
	local casting = castingParId[castingId]
	if not profil or not casting or not Calculs.castingDebloque(casting, profil.batiments, profil.rebirths) then
		return 0
	end
	local combien = nombre or 1
	if combien > 1 then
		if not Boutique.possede(player, "TRIPLE_AUDITION") then
			-- Pas encore le Game Pass : on propose de l'acheter.
			if Config.GAME_PASS.TRIPLE_AUDITION ~= 0 then
				MarketplaceService:PromptGamePassPurchase(player, Config.GAME_PASS.TRIPLE_AUDITION)
			end
			return 0
		end
		combien = 3
	end

	local resultats = {}
	for _ = 1, combien do
		-- Avec la vente auto, on peut continuer : la plupart des artistes seront vendus,
		-- et un artiste gardé peut dépasser un peu la limite (5 places de marge).
		local limite = if profil.venteAuto > 0 then Config.INVENTAIRE_MAX + 5 else Config.INVENTAIRE_MAX
		if #profil.artistes >= limite then
			Label.notifier(player, "🎒 Ton label est plein ! Fusionne ou vends des artistes dans ton inventaire.")
			break
		end
		if profil.argent < casting.prix then
			if #resultats == 0 then
				alerterManqueArgent(player, casting.prix, profil.argent)
			end
			break
		end
		profil.argent -= casting.prix
		profil.stats.auditions += 1

		local idArtiste = tirerArtiste(player, casting)
		Label.compterQuete(player, "auditions", 1)
		if Raretes[Artistes[idArtiste].rarete].ordre >= 3 then
			Label.compterQuete(player, "rares", 1)
		end
		local nouveau = not profil.decouverts[idArtiste]
		profil.decouverts[idArtiste] = true

		-- 🤖 Vente automatique des petites raretés (sauf la toute première fois, pour l'index).
		if not nouveau and Raretes[Artistes[idArtiste].rarete].ordre <= profil.venteAuto then
			local prime = primeVente(player, idArtiste, false)
			profil.argent += prime
			profil.totalGagne += prime
			profil.stats.ventes += 1
			Label.compterQuete(player, "ventes", 1)
			table.insert(resultats, { id = idArtiste, nouveau = false, vendu = prime })
			continue
		end

		local uid = tostring(profil.prochainUid)
		profil.prochainUid += 1
		table.insert(profil.artistes, { uid = uid, id = idArtiste })
		table.insert(resultats, { id = idArtiste, nouveau = nouveau })

		-- S'il reste une place, le nouvel artiste te suit directement.
		if #profil.equipes < Label.emplacements(player) then
			table.insert(profil.equipes, uid)
		end
	end
	if
		#profil.artistes >= Config.INVENTAIRE_MAX - 5
		and #profil.artistes < Config.INVENTAIRE_MAX
		and os.clock() - (alertesPlein[player] or -math.huge) > 60
	then
		alertesPlein[player] = os.clock()
		Label.notifier(player, "🎒 Label presque plein (" .. #profil.artistes .. "/" .. Config.INVENTAIRE_MAX .. ") : vends, fusionne ou active la vente auto (⚙️ Options).")
	end
	if #resultats == 0 then
		return 0
	end

	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	remoteResultatAudition:FireClient(player, resultats)
	-- 🌟 Les artistes Légendaires et Mythiques sont annoncés à tout le serveur.
	for _, resultat in resultats do
		local artiste = Artistes[resultat.id]
		local rarete = Raretes[artiste.rarete]
		if rarete.ordre >= 5 then
			local message = "🌟 " .. player.DisplayName .. " vient de signer " .. artiste.nom .. " (" .. rarete.nom .. ") !"
			for _, autre in Players:GetPlayers() do
				if autre ~= player then
					Label.notifier(autre, message)
				end
			end
		end
	end
	for _, resultat in resultats do
		if resultat.nouveau then
			Label.notifier(player, "📖 Nouvel artiste dans ton index : +" .. math.round(Config.BONUS_PAR_DECOUVERTE * 100) .. " % de revenus !")
		end
	end
	-- 🏆 Collection du casting complétée : une récompense unique. Elle ne peut arriver qu'une fois,
	-- à l'audition qui découvre le dernier artiste manquant (un artiste n'est découvert qu'une fois).
	local nouvelleDecouverte = false
	for _, resultat in resultats do
		if resultat.nouveau then
			nouvelleDecouverte = true
		end
	end
	if nouvelleDecouverte then
		Terrains.majDecouvertes(player)
		local complet = true
		for _, chance in casting.chances do
			if not profil.decouverts[chance.artiste] then
				complet = false
				break
			end
		end
		if complet then
			local prime = math.max(casting.prix * 10, Label.revenuParSeconde(player) * 60 * Config.MINUTES_COLLECTION_COMPLETE)
			Label.donnerArgent(player, prime)
			Label.effet(player, "recompense")
			Label.notifier(player, "🏆 Collection complète : " .. casting.nom .. " ! +" .. Format.argent(prime))
		end
	end
	-- 🏅 Badges
	donnerBadge(player, "PREMIERE_AUDITION")
	for _, resultat in resultats do
		local ordre = Raretes[Artistes[resultat.id].rarete].ordre
		if ordre == 5 then
			donnerBadge(player, "LEGENDAIRE")
		elseif ordre >= 6 then
			donnerBadge(player, "MYTHIQUE")
		end
	end
	if compter(profil.decouverts) >= NOMBRE_ARTISTES then
		donnerBadge(player, "INDEX_COMPLET")
	end
	return #resultats
end

-- 🔁 AUTO-AUDITION
local autoAuditions: { [Player]: string } = {}

-- Joueurs dont l'auto-audition attend de l'argent (pour ne prévenir qu'une fois).
local autoEnPause: { [Player]: boolean } = {}

local function assezPourAuto(player: Player, castingId: string): boolean
	local profil = Donnees.obtenir(player)
	local casting = castingParId[castingId]
	return profil ~= nil and casting ~= nil and profil.argent >= casting.prix
end

local function arreterAuto(player: Player, raison: string?)
	autoEnPause[player] = nil
	if not autoAuditions[player] then
		return
	end
	autoAuditions[player] = nil
	player:SetAttribute("AutoAudition", nil)
	if raison then
		Label.notifier(player, raison)
	end
end

function Label.basculerAutoAudition(player: Player, castingId: string)
	if autoAuditions[player] == castingId then
		arreterAuto(player, "⏹ Auto-audition arrêtée.")
		return
	end
	if not castingParId[castingId] then
		return
	end
	autoAuditions[player] = castingId
	player:SetAttribute("AutoAudition", castingId)
	Label.notifier(player, "🔁 Auto-audition lancée ! Reste près du casting.")
end

function Label.demarrerAutoAuditions()
	task.spawn(function()
		while true do
			task.wait(Config.AUTO_AUDITION_SECONDES)
			for player, castingId in autoAuditions do
				local position = Terrains.positionCasting(player, castingId)
				local personnage = player.Character
				local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
				if not position or not racine or not racine:IsA("BasePart") then
					arreterAuto(player, nil)
				elseif (racine.Position - position).Magnitude > Config.AUTO_AUDITION_DISTANCE then
					arreterAuto(player, "⏹ Auto-audition arrêtée : tu t'es trop éloigné du casting.")
				elseif not assezPourAuto(player, castingId) then
					-- ⏳ Pas assez d'argent : l'auto attend au lieu de s'arrêter (un seul message).
					if not autoEnPause[player] then
						autoEnPause[player] = true
						local profil = Donnees.obtenir(player)
						local casting = castingParId[castingId]
						local manque = if profil and casting then math.max(0, casting.prix - profil.argent) else 0
						Label.notifier(player, "⏳ Auto-audition en pause (il manque " .. Format.argent(manque) .. ") : elle reprendra toute seule.")
					end
				else
					autoEnPause[player] = nil
					-- Avec la Triple audition, l'auto en fait 3 à la fois.
					local nombre = if Boutique.possede(player, "TRIPLE_AUDITION") then 3 else 1
					task.spawn(function()
						if Label.auditionner(player, castingId, nombre) == 0 then
							arreterAuto(player, "⏹ Auto-audition arrêtée.")
						end
					end)
				end
			end
		end
	end)
end

function Label.equiper(player: Player, uid: string, equiper: boolean)
	local profil = Donnees.obtenir(player)
	if not profil or not trouverArtiste(profil, uid) then
		return
	end
	local position = table.find(profil.equipes, uid)
	if equiper and not position then
		if #profil.equipes >= Label.emplacements(player) then
			Label.notifier(player, "Tous tes emplacements sont pris : retire d'abord un artiste.")
			return
		end
		table.insert(profil.equipes, uid)
	elseif not equiper and position then
		table.remove(profil.equipes, position)
	end
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
end

function Label.equiperMeilleurs(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local tries = table.clone(profil.artistes)
	table.sort(tries, function(a, b)
		return Calculs.revenuArtiste(a.id, a.dore) > Calculs.revenuArtiste(b.id, b.dore)
	end)
	profil.equipes = {}
	for index = 1, math.min(Label.emplacements(player), #tries) do
		table.insert(profil.equipes, tries[index].uid)
	end
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
end

function Label.relacher(player: Player, uid: string)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local possede, index = trouverArtiste(profil, uid)
	if not possede or not index then
		return
	end
	table.remove(profil.artistes, index)
	local position = table.find(profil.equipes, uid)
	if position then
		table.remove(profil.equipes, position)
	end
	Label.compterQuete(player, "ventes", 1)
	profil.stats.ventes += 1
	-- L'artiste part avec une petite prime pour ton label.
	local prime = primeVente(player, possede.id, possede.dore)
	Label.donnerArgent(player, prime)
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	Label.notifier(player, "💰 " .. Calculs.nomArtiste(possede.id, possede.dore) .. " vendu : +" .. Format.argent(prime))
end

-- 🧹 Vend d'un coup les Communs et Peu communs en double : on garde toujours au moins
-- 1 exemplaire de chaque artiste, et on ne touche ni aux artistes équipés ni aux dorés.
function Label.vendreDoublons(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local gardes: { [string]: boolean } = {}
	-- Un artiste équipé ou doré compte comme l'exemplaire gardé.
	for _, possede in profil.artistes do
		if possede.dore or table.find(profil.equipes, possede.uid) then
			gardes[possede.id] = true
		end
	end
	local restants = {}
	local nombre, total = 0, 0
	for _, possede in profil.artistes do
		local petiteRarete = Raretes[Artistes[possede.id].rarete].ordre <= 2
		local protege = possede.dore or table.find(profil.equipes, possede.uid) ~= nil
		if not protege and petiteRarete and gardes[possede.id] then
			nombre += 1
			total += primeVente(player, possede.id, false)
		else
			gardes[possede.id] = true
			table.insert(restants, possede)
		end
	end
	if nombre == 0 then
		Label.notifier(player, "🧹 Aucun doublon Commun ou Peu commun à vendre.")
		return
	end
	profil.artistes = restants
	profil.stats.ventes += nombre
	Label.compterQuete(player, "ventes", nombre)
	Label.donnerArgent(player, total)
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	Label.effet(player, "recompense")
	Label.notifier(player, "🧹 " .. nombre .. " doublons vendus : +" .. Format.argent(total))
end

-- ✨ Fusionne plusieurs exemplaires normaux du même artiste en 1 version dorée.
function Label.fusionner(player: Player, idArtiste: string)
	local profil = Donnees.obtenir(player)
	if not profil or not Artistes[idArtiste] then
		return
	end
	-- On prend d'abord les exemplaires non équipés.
	local choisis = {}
	for _, passe in { false, true } do
		for _, possede in profil.artistes do
			if #choisis >= Config.FUSION_NOMBRE then
				break
			end
			local equipe = table.find(profil.equipes, possede.uid) ~= nil
			if possede.id == idArtiste and not possede.dore and equipe == passe then
				table.insert(choisis, possede.uid)
			end
		end
	end
	if #choisis < Config.FUSION_NOMBRE then
		Label.notifier(player, "Il faut " .. Config.FUSION_NOMBRE .. " exemplaires de cet artiste pour la fusion.")
		return
	end

	local etaitEquipe = false
	for _, uid in choisis do
		local _, index = trouverArtiste(profil, uid)
		if index then
			table.remove(profil.artistes, index)
		end
		local position = table.find(profil.equipes, uid)
		if position then
			table.remove(profil.equipes, position)
			etaitEquipe = true
		end
	end

	local uid = tostring(profil.prochainUid)
	profil.prochainUid += 1
	table.insert(profil.artistes, { uid = uid, id = idArtiste, dore = true })
	profil.stats.fusions += 1
	Label.compterQuete(player, "fusions", 1)
	if etaitEquipe or #profil.equipes < Label.emplacements(player) then
		table.insert(profil.equipes, uid)
	end

	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	Label.effet(player, "fusion", idArtiste)
	Label.notifier(
		player,
		string.format(
			"✨ %s rejoint ton label ! Il rapporte %s/s (x%d).",
			Calculs.nomArtiste(idArtiste, true),
			Format.argent(Calculs.revenuArtiste(idArtiste, true)),
			Config.MULTIPLICATEUR_DORE
		)
	)
end

-- 🔁 REBIRTH : on repart de zéro (argent et bâtiments), on garde ses artistes,
-- et on gagne un bonus de revenus pour toujours.
function Label.rebirth(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	if not profil.batiments[Config.REBIRTH_BATIMENT_REQUIS] then
		local requis = batimentParId[Config.REBIRTH_BATIMENT_REQUIS]
		Label.notifier(player, "🔒 Construis d'abord : " .. (if requis then requis.nom else Config.REBIRTH_BATIMENT_REQUIS))
		return
	end
	local prix = Calculs.prixRebirth(profil.rebirths)
	if profil.argent < prix then
		alerterManqueArgent(player, prix, profil.argent)
		return
	end
	arreterAuto(player, nil) -- Les castings vont être reconstruits.
	profil.rebirths += 1
	profil.argent = Config.ARGENT_DE_DEPART
	profil.batiments = {}
	Terrains.reinitialiser(player)
	Label.verifierProfil(player)
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	Label.effet(player, "rebirth", profil.rebirths)
	donnerBadge(player, "PREMIER_REBIRTH")
	local bonus = Calculs.bonusRebirth(profil.rebirths)
	Label.notifier(player, string.format("🔁 Rebirth n°%d ! Tes revenus sont maintenant x%s.", profil.rebirths, tostring(bonus)))
	-- 🔓 Un casting réservé à ce nombre de rebirths ? On le dit tout de suite.
	for _, casting in Castings do
		if casting.rebirthsRequis == profil.rebirths then
			local batiment = batimentParId[casting.debloquePar]
			Label.notifier(
				player,
				"🔓 Nouveau : le " .. casting.nom .. " apparaîtra quand tu auras construit : " .. (if batiment then batiment.nom else casting.debloquePar) .. " !"
			)
		end
	end
end

-- 🎟️ Codes promo. Renvoie le message à afficher au joueur.
function Label.utiliserCode(player: Player, texte: string): string
	local profil = Donnees.obtenir(player)
	if not profil then
		return "Réessaie dans quelques secondes."
	end
	local code = string.upper((string.gsub(texte, "%s", "")))
	local recompense = Config.CODES[code]
	if not recompense then
		return "❌ Code invalide."
	end
	if profil.codesUtilises[code] then
		return "Tu as déjà utilisé ce code."
	end
	if recompense.finLe and os.time() >= recompense.finLe then
		return "⌛ Ce code a expiré."
	end
	profil.codesUtilises[code] = true
	local montant = (recompense.argent or 0) + (recompense.minutesDeRevenus or 0) * 60 * Label.revenuParSeconde(player)
	montant = math.max(montant, 100)
	Label.donnerArgent(player, montant)
	Label.effet(player, "recompense")
	return "🎉 Code activé : +" .. Format.argent(montant) .. " !"
end

-- 🧪 Argent de test : fonctionne UNIQUEMENT dans Roblox Studio.
function Label.argentDeTest(player: Player)
	if not (RunService:IsStudio() and Config.BOUTON_TEST_STUDIO) then
		return
	end
	local profil = Donnees.obtenir(player)
	if profil then
		Label.donnerArgent(player, profil.argent * 9 + 1000)
	end
end

-- À l'arrivée du joueur : gains hors ligne et récompense quotidienne.
-- 🤖 Règle la vente automatique (0 = non, 1 = Communs, 2 = Communs et Peu communs).
function Label.reglerVenteAuto(player: Player, niveau: number)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	profil.venteAuto = math.clamp(math.floor(niveau), 0, 2)
	Label.mettreAJour(player)
end

-- ⚙️ Options de la fenêtre Options, gardées dans la sauvegarde (seulement celles-ci).
local OPTIONS_SAUVEGARDEES = {
	OptionSons = true,
	OptionGuide = true,
	OptionAutresArtistes = true,
	OptionConcerts = true,
	OptionNeige = true,
	OptionFeux = true,
}

function Label.reglerOption(player: Player, nom: string, active: boolean)
	local profil = Donnees.obtenir(player)
	if not profil or not OPTIONS_SAUVEGARDEES[nom] then
		return
	end
	profil.optionsCoupees[nom] = if active then nil else true
	player:SetAttribute(nom, active)
end

-- À l'arrivée : remet les options comme le joueur les avait laissées.
function Label.appliquerOptions(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	for nom in profil.optionsCoupees do
		if OPTIONS_SAUVEGARDEES[nom] then
			player:SetAttribute(nom, false)
		end
	end
end

-- 🎡 ROUE DE LA CHANCE : renvoie le numéro du lot gagné (ou nil si ce n'est pas encore l'heure).
-- Le lot est donné tout de suite ; le message arrive après l'animation de la roue côté joueur.
function Label.tournerRoue(player: Player): number?
	local profil = Donnees.obtenir(player)
	if not profil or #Config.ROUE_LOTS == 0 then
		return nil
	end
	-- Le tour gratuit d'abord ; sinon, un tour acheté s'il en reste.
	local gratuit = Config.ROUE_HEURES > 0 and os.time() >= profil.prochaineRoue
	if not gratuit and profil.toursRoue <= 0 then
		return nil
	end
	local total = 0
	for _, lot in Config.ROUE_LOTS do
		total += lot.poids
	end
	local tirage = math.random() * total
	local numero = #Config.ROUE_LOTS
	for i, lot in Config.ROUE_LOTS do
		tirage -= lot.poids
		if tirage <= 0 then
			numero = i
			break
		end
	end
	local lot = Config.ROUE_LOTS[numero]
	if gratuit then
		profil.prochaineRoue = os.time() + Config.ROUE_HEURES * 3600
	else
		profil.toursRoue -= 1
	end
	local message
	if lot.boostMinutes then
		profil.finBoost = math.max(os.time(), profil.finBoost) + lot.boostMinutes * 60
		message = "🎡 Roue de la chance : " .. lot.texte .. " !"
		Label.mettreAJour(player)
	else
		local gain = math.max(Config.ROUE_MINIMUM, Label.revenuParSeconde(player) * 60 * (lot.minutes or 5))
		Label.donnerArgent(player, gain)
		message = "🎡 Roue de la chance : +" .. Format.argent(gain) .. " (" .. lot.texte .. ") !"
		Label.mettreAJour(player)
	end
	task.delay(3.2, function()
		if player.Parent then
			Label.effet(player, "recompense")
			Label.notifier(player, message)
		end
	end)
	return numero
end

-- 🎁 CADEAUX DE TEMPS DE JEU
local debutsSession: { [Player]: number } = {}
local cadeauxOuverts: { [Player]: number } = {}

function Label.ouvrirCadeau(player: Player)
	local debut = debutsSession[player]
	if not debut then
		return
	end
	local numero = (cadeauxOuverts[player] or 0) + 1
	local palier = Config.CADEAUX_MINUTES[numero]
	if not palier then
		return
	end
	if os.time() - debut < palier * 60 then
		Label.notifier(player, "🎁 Ce cadeau n'est pas encore prêt !")
		return
	end
	cadeauxOuverts[player] = numero
	player:SetAttribute("CadeauxOuverts", numero)
	-- Équilibré par simulation : 1, 1, 1,5, 2, 2,5 puis 3 minutes de revenus.
	local minutes = math.max(1, numero * 0.5)
	local gain = math.max(Config.CADEAU_MINIMUM * numero, Label.revenuParSeconde(player) * 60 * minutes)
	Label.compterQuete(player, "cadeaux", 1) -- Avant l'argent : la mise à jour qui suit montre la quête.
	Label.donnerArgent(player, gain)
	Label.effet(player, "recompense")
	local suivant = Config.CADEAUX_MINUTES[numero + 1]
	local message = "🎁 Cadeau ouvert : +" .. Format.argent(gain) .. " !"
	if suivant then
		local resteMinutes = math.max(1, math.ceil((debut + suivant * 60 - os.time()) / 60))
		message ..= " Le prochain dans " .. resteMinutes .. " min."
	else
		message ..= " C'était le dernier de la session, bravo !"
	end
	Label.notifier(player, message)
end

-- 🎁 Récompense quotidienne : à l'arrivée, et à minuit (UTC) pour ceux qui jouent déjà.
-- Renvoie vrai si elle a été donnée (une seule fois par jour).
function Label.recompenseJournaliere(player: Player): boolean
	local profil = Donnees.obtenir(player)
	if not profil then
		return false
	end
	local aujourdhui = os.time() // 86400
	if aujourdhui <= profil.dernierJour then
		return false
	end
	profil.serieJours = if aujourdhui == profil.dernierJour + 1 then profil.serieJours + 1 else 1
	profil.dernierJour = aujourdhui
	local serie = math.min(profil.serieJours, Config.JOURNALIER_SERIE_MAX)
	local gain = math.max(Config.JOURNALIER_MINIMUM * serie, Label.revenuParSeconde(player) * 60 * Config.JOURNALIER_MINUTES_PAR_JOUR * serie)
	Label.donnerArgent(player, gain)
	local suite = if profil.serieJours < Config.JOURNALIER_SERIE_MAX
		then " Reviens demain : elle sera encore plus grosse !"
		else " Série au maximum, garde-la !"
	Label.notifier(player, string.format("🎁 Récompense du jour %d : +%s !", profil.serieJours, Format.argent(gain)) .. suite)
	-- Le grand « JOUR X ! » seulement à partir du 2e jour (le 1er jour, l'écran de bienvenue est affiché).
	if profil.serieJours >= 2 then
		Label.effet(player, "journalier", profil.serieJours)
	end
	return true
end

function Label.accueillir(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	debutsSession[player] = os.time()
	cadeauxOuverts[player] = 0
	player:SetAttribute("DebutSession", os.time())
	player:SetAttribute("CadeauxOuverts", 0)
	local maintenant = os.time()
	local revenu = Label.revenuParSeconde(player)

	if profil.derniereConnexion > 0 and revenu > 0 then
		local absenceReelle = math.max(0, maintenant - profil.derniereConnexion)
		local absence = math.min(absenceReelle, Config.HORS_LIGNE_MAX_HEURES * 3600)
		if absence >= 60 then
			local gain = revenu * absence * Config.HORS_LIGNE_POURCENTAGE
			Label.donnerArgent(player, gain)
			-- « 2 h 15 » ou « 45 min » : plus parlant qu'un chronomètre.
			local heures, minutes = absence // 3600, absence % 3600 // 60
			local duree = if heures > 0 then string.format("%d h %02d", heures, minutes) else minutes .. " min"
			local message = "🌙 Pendant ton absence (" .. duree .. "), ton label a gagné " .. Format.argent(gain) .. " !"
			if absenceReelle > absence then
				message ..= " (" .. Config.HORS_LIGNE_MAX_HEURES .. " h max)"
			end
			Label.notifier(player, message)
		end
	end

	Label.recompenseJournaliere(player)

	-- ⭐ L'artiste du jour (rappelé un peu plus tard, pour ne pas noyer les messages d'arrivée).
	if Config.MULTIPLICATEUR_ARTISTE_DU_JOUR > 1 then
		task.delay(20, function()
			if player.Parent then
				local idDuJour = Calculs.artisteDuJour()
				local artiste = Artistes[idDuJour]
				Label.notifier(player, string.format("⭐ Artiste du jour : %s (%s, %s), revenus x%d aujourd'hui !", artiste.nom, Raretes[artiste.rarete].nom, Calculs.castingDe(idDuJour) or "?", Config.MULTIPLICATEUR_ARTISTE_DU_JOUR))
			end
		end)
	end
end

-- 🎤 Concert du serveur : une barre commune remplie par les clics de tout le monde.
local concertClics = 0
local concertMajPrevue = false
local concertPresqueAnnonce = false

local function objectifConcert(): number
	return math.max(1, #Players:GetPlayers()) * Config.CONCERT_CLICS_PAR_JOUEUR
end

local function publierConcert()
	workspace:SetAttribute("ConcertClics", concertClics)
	workspace:SetAttribute("ConcertObjectif", objectifConcert())
end

local function ajouterClicConcert()
	if Config.CONCERT_CLICS_PAR_JOUEUR <= 0 then
		return
	end
	concertClics += 1
	-- À 80 %, on prévient tout le serveur (une fois par concert) pour que tout le monde vienne cliquer.
	if not concertPresqueAnnonce and #Players:GetPlayers() > 1 and concertClics >= objectifConcert() * 0.8 then
		concertPresqueAnnonce = true
		for _, autre in Players:GetPlayers() do
			Label.notifier(autre, "🎤 Le concert du serveur est presque prêt : tout le monde sur Promouvoir !")
		end
	end
	if concertClics >= objectifConcert() then
		concertClics = 0
		concertPresqueAnnonce = false
		publierConcert()
		for _, autre in Players:GetPlayers() do
			local profilAutre = Donnees.obtenir(autre)
			if profilAutre then
				profilAutre.stats.concerts += 1
				autre:SetAttribute("StatConcerts", profilAutre.stats.concerts)
				Label.compterQuete(autre, "concerts", 1)
				local gain = math.max(Config.CONCERT_MINIMUM, Label.revenuParSeconde(autre) * 60 * Config.CONCERT_MINUTES)
				Label.donnerArgent(autre, gain)
				Label.effet(autre, "recompense")
				Label.notifier(autre, "🎤 CONCERT DU SERVEUR réussi ! Tout le monde gagne +" .. Format.argent(gain) .. " !")
			end
		end
		return
	end
	-- La barre est mise à jour au plus 4 fois par seconde (pas à chaque clic).
	if not concertMajPrevue then
		concertMajPrevue = true
		task.delay(0.25, function()
			concertMajPrevue = false
			publierConcert()
		end)
	end
end

-- 🧪 Test dans Studio : remplit la barre et réussit le concert tout de suite.
function Label.concertDeTest()
	concertClics = objectifConcert() - 1
	ajouterClicConcert()
end

-- Quand un joueur arrive ou part, l'objectif change.
Players.PlayerAdded:Connect(publierConcert)
Players.PlayerRemoving:Connect(function()
	-- Le joueur qui part est encore dans la liste pendant PlayerRemoving : on attend un peu.
	task.delay(1, publierConcert)
end)
publierConcert()

function Label.promouvoir(player: Player)
	local maintenant = os.clock()
	local compteur = clics[player]
	if not compteur or maintenant - compteur.debut >= 1 then
		compteur = { debut = maintenant, nombre = 0 }
		clics[player] = compteur
	end
	compteur.nombre += 1
	if compteur.nombre > Config.CLICS_MAX_PAR_SECONDE then
		return
	end
	local profil = Donnees.obtenir(player)
	if profil then
		profil.stats.clics += 1
		Label.compterQuete(player, "clics", 1)
		ajouterClicConcert()
	end
	local valeur = Label.valeurClic(player)
	local finFrenesie = workspace:GetAttribute("FinFrenesie")
	if type(finFrenesie) == "number" and os.time() < finFrenesie then
		local bilan = gainsFrenesie[player] or { argent = 0, clics = 0 }
		bilan.argent += valeur
		bilan.clics += 1
		gainsFrenesie[player] = bilan
		Label.compterQuete(player, "frenesie", 1)
	end
	Label.donnerArgent(player, valeur)
end

-- 🔥 À la fin d'une frénésie : dit au joueur combien ses clics lui ont rapporté.
function Label.bilanFrenesie(player: Player)
	local bilan = gainsFrenesie[player]
	gainsFrenesie[player] = nil
	if bilan and bilan.clics > 0 then
		local profil = Donnees.obtenir(player)
		local record = ""
		if profil and bilan.clics > profil.stats.recordFrenesie then
			-- Pas de « nouveau record » la toute première fois : il n'y avait rien à battre.
			if profil.stats.recordFrenesie > 0 then
				record = " 🏆 Nouveau record !"
			end
			profil.stats.recordFrenesie = bilan.clics
			player:SetAttribute("StatRecordFrenesie", bilan.clics)
		end
		Label.notifier(player, string.format("🔥 Frénésie terminée : %d clics, +%s !%s", bilan.clics, Format.argent(bilan.argent), record))
	end
end

-- Nettoie les artistes inconnus (par exemple si tu en supprimes un du catalogue)
-- et les emplacements en trop.
function Label.verifierProfil(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local valides = {}
	local uidsValides = {}
	for _, possede in profil.artistes do
		if Artistes[possede.id] then
			table.insert(valides, possede)
			uidsValides[possede.uid] = true
		end
	end
	profil.artistes = valides
	for id in profil.decouverts do
		if not Artistes[id] then
			profil.decouverts[id] = nil
		end
	end
	local equipes = {}
	for _, uid in profil.equipes do
		if uidsValides[uid] and not table.find(equipes, uid) and #equipes < Label.emplacements(player) then
			table.insert(equipes, uid)
		end
	end
	profil.equipes = equipes
end

function Label.oublier(player: Player)
	dernierEnvoi[player] = nil
	envoiPrevu[player] = nil
	derniereMajComplete[player] = nil
	amisPresents[player] = nil
	membresGroupe[player] = nil
	badgesTentes[player] = nil
	alertesPlein[player] = nil
	debutsSession[player] = nil
	cadeauxOuverts[player] = nil
	autoAuditions[player] = nil
	autoEnPause[player] = nil
	derniereAlerte[player] = nil
	clics[player] = nil
	gainsFrenesie[player] = nil
	distinctionsVues[player] = nil
end

-- Toutes les secondes, chaque joueur gagne son revenu.
function Label.demarrerRevenus(joueurs: () -> { Player })
	task.spawn(function()
		local precedent = os.clock()
		while true do
			task.wait(1)
			local maintenant = os.clock()
			local ecoule = maintenant - precedent
			precedent = maintenant
			for _, player in joueurs() do
				if Donnees.obtenir(player) then
					Label.compterQuete(player, "minutes", ecoule / 60)
					local profil = Donnees.obtenir(player)
					if profil then
						profil.stats.tempsDeJeu += ecoule
					end
					local gain = Label.revenuParSeconde(player) * ecoule
					-- 🤖 Game Pass Manager : des clics « Promouvoir » automatiques.
					if Boutique.possede(player, "MANAGER") then
						gain += Label.valeurClic(player) * Config.AUTO_PROMO_CLICS_PAR_SECONDE * ecoule
					end
					Label.donnerArgent(player, gain)
				end
			end
		end
	end)
end

return Label
