-- 🎵 LA LOGIQUE DU LABEL
-- Tout ce qui touche à l'argent : revenus, achats de bâtiments,
-- auditions, artistes équipés, clics « Promouvoir ».
-- Toutes les vérifications se font ici, sur le serveur, pour empêcher la triche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Batiments = require(ReplicatedStorage.Shared.Batiments)
local Castings = require(ReplicatedStorage.Shared.Castings)
local Artistes = require(ReplicatedStorage.Shared.Artistes)
local Raretes = require(ReplicatedStorage.Shared.Raretes)
local Format = require(ReplicatedStorage.Shared.Format)
local Donnees = require(script.Parent.Donnees)
local Terrains = require(script.Parent.Terrains)
local Boutique = require(script.Parent.Boutique)

local Remotes = ReplicatedStorage.Remotes
local remoteNotification = Remotes.Notification :: RemoteEvent
local remoteResultatAudition = Remotes.ResultatAudition :: RemoteEvent
local remoteInventaire = Remotes.Inventaire :: RemoteEvent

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

function Label.notifier(player: Player, message: string)
	remoteNotification:FireClient(player, message)
end

function Label.emplacements(player: Player): number
	local bonus = if Boutique.possede(player, "VIP") then Config.EMPLACEMENTS_BONUS_VIP else 0
	return Config.EMPLACEMENTS_DE_BASE + bonus
end

function Label.multiplicateur(player: Player): number
	local profil = Donnees.obtenir(player)
	local multi = 1
	if Boutique.possede(player, "ARGENT_X2") then
		multi *= 2
	end
	if profil and profil.finBoost > os.time() then
		multi *= 2
	end
	return multi
end

local function trouverArtiste(profil: Donnees.Profil, uid: string): (Donnees.ArtistePossede?, number?)
	for index, possede in profil.artistes do
		if possede.uid == uid then
			return possede, index
		end
	end
	return nil, nil
end

function Label.revenuParSeconde(player: Player): number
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
		local artiste = possede and Artistes[possede.id]
		if artiste then
			total += artiste.revenu
		end
	end
	return total * Label.multiplicateur(player)
end

function Label.valeurClic(player: Player): number
	return math.max(Config.CLIC_MINIMUM, math.floor(Label.revenuParSeconde(player) * Config.CLIC_POURCENTAGE_DU_REVENU))
end

-- Met à jour tout ce que le joueur voit : argent, revenu, artistes qui le suivent.
function Label.mettreAJour(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local argent = leaderstats and leaderstats:FindFirstChild("Argent")
	if argent and argent:IsA("IntValue") then
		argent.Value = math.floor(profil.argent)
	end
	player:SetAttribute("Argent", profil.argent)
	player:SetAttribute("Revenu", Label.revenuParSeconde(player))
	player:SetAttribute("ValeurClic", Label.valeurClic(player))
	player:SetAttribute("FinBoost", profil.finBoost)

	-- La liste des artistes équipés, lue par chaque joueur pour afficher les figurines.
	local suiveurs = {}
	for _, uid in profil.equipes do
		local possede = trouverArtiste(profil, uid)
		if possede then
			table.insert(suiveurs, possede.id)
		end
	end
	player:SetAttribute("Suiveurs", table.concat(suiveurs, ","))
end

function Label.envoyerInventaire(player: Player)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	remoteInventaire:FireClient(player, {
		artistes = profil.artistes,
		equipes = profil.equipes,
		emplacements = Label.emplacements(player),
		max = Config.INVENTAIRE_MAX,
	})
end

function Label.donnerArgent(player: Player, montant: number)
	local profil = Donnees.obtenir(player)
	if not profil then
		return
	end
	profil.argent += montant
	profil.totalGagne += montant
	Label.mettreAJour(player)
end

local function alerterManqueArgent(player: Player, prix: number, argent: number)
	local maintenant = os.clock()
	if (derniereAlerte[player] or 0) + 2 > maintenant then
		return
	end
	derniereAlerte[player] = maintenant
	Label.notifier(player, "💸 Il te manque " .. Format.argent(prix - argent) .. " !")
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
	Label.notifier(player, "🏗️ " .. batiment.nom .. " construit ! +" .. Format.argent(batiment.revenu) .. "/s")
	for _, casting in Castings do
		if casting.debloquePar == id then
			Label.notifier(player, "🎤 Nouveau casting débloqué : " .. casting.nom .. " !")
		end
	end
end

-- Tire un artiste au hasard selon les chances du casting.
local function tirerArtiste(player: Player, casting: Castings.Casting): string
	local chanceux = Boutique.possede(player, "OREILLE_D_OR")
	local poids = {}
	local total = 0
	for _, chance in casting.chances do
		local valeur = chance.chance
		-- Le Game Pass « Oreille d'or » double les chances des artistes Rare et mieux.
		if chanceux and Raretes[Artistes[chance.artiste].rarete].ordre >= 3 then
			valeur *= 2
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

function Label.auditionner(player: Player, castingId: string)
	local profil = Donnees.obtenir(player)
	local casting = castingParId[castingId]
	if not profil or not casting or not profil.batiments[casting.debloquePar] then
		return
	end
	if #profil.artistes >= Config.INVENTAIRE_MAX then
		Label.notifier(player, "🎒 Ton label est plein ! Relâche des artistes dans ton inventaire.")
		return
	end
	if profil.argent < casting.prix then
		alerterManqueArgent(player, casting.prix, profil.argent)
		return
	end
	profil.argent -= casting.prix

	local idArtiste = tirerArtiste(player, casting)
	local uid = tostring(profil.prochainUid)
	profil.prochainUid += 1
	table.insert(profil.artistes, { uid = uid, id = idArtiste })

	-- S'il reste une place, le nouvel artiste te suit directement.
	if #profil.equipes < Label.emplacements(player) then
		table.insert(profil.equipes, uid)
	end

	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
	remoteResultatAudition:FireClient(player, idArtiste)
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
		return Artistes[a.id].revenu > Artistes[b.id].revenu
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
	local _, index = trouverArtiste(profil, uid)
	if not index then
		return
	end
	table.remove(profil.artistes, index)
	local position = table.find(profil.equipes, uid)
	if position then
		table.remove(profil.equipes, position)
	end
	Label.mettreAJour(player)
	Label.envoyerInventaire(player)
end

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
	Label.donnerArgent(player, Label.valeurClic(player))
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
	local equipes = {}
	for _, uid in profil.equipes do
		if uidsValides[uid] and not table.find(equipes, uid) and #equipes < Label.emplacements(player) then
			table.insert(equipes, uid)
		end
	end
	profil.equipes = equipes
end

function Label.oublier(player: Player)
	derniereAlerte[player] = nil
	clics[player] = nil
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
					Label.donnerArgent(player, Label.revenuParSeconde(player) * ecoule)
				end
			end
		end
	end)
end

return Label
