-- 🧮 PETITS CALCULS PARTAGÉS
-- Utilisés à la fois par le serveur (pour donner l'argent)
-- et par l'interface (pour afficher les bons chiffres).

local Config = require(script.Parent:WaitForChild("Config"))
local Artistes = require(script.Parent:WaitForChild("Artistes"))
local Raretes = require(script.Parent:WaitForChild("Raretes"))
local Castings = require(script.Parent:WaitForChild("Castings"))

local Calculs = {}

-- ⭐ L'artiste du jour : le même pour tout le monde, il change chaque jour à minuit UTC.
local candidatsDuJour: { string } = {}
for id, artiste in Artistes do
	if artiste.rarete ~= "Mythique" then
		table.insert(candidatsDuJour, id)
	end
end
table.sort(candidatsDuJour) -- Même ordre partout (serveur et joueurs), donc le même tirage.

local estClient = game:GetService("RunService"):IsClient()
local jourEnCache, artisteEnCache = -1, ""
function Calculs.artisteDuJour(): string
	-- Côté joueur, on suit le serveur (son horloge fait foi au moment de minuit).
	if estClient then
		local duServeur = workspace:GetAttribute("ArtisteDuJour")
		if type(duServeur) == "string" and Artistes[duServeur] then
			return duServeur
		end
	end
	local jour = os.time() // 86400
	if jour ~= jourEnCache then
		jourEnCache = jour
		artisteEnCache = candidatsDuJour[Random.new(jour):NextInteger(1, #candidatsDuJour)]
	end
	return artisteEnCache
end

-- Revenu par seconde d'un artiste (x6 s'il est doré, x2 si c'est l'artiste du jour).
function Calculs.revenuArtiste(idArtiste: string, dore: boolean?): number
	local artiste = Artistes[idArtiste]
	if not artiste then
		return 0
	end
	local bonusDuJour = if idArtiste == Calculs.artisteDuJour() then Config.MULTIPLICATEUR_ARTISTE_DU_JOUR else 1
	return artiste.revenu * (if dore then Config.MULTIPLICATEUR_DORE else 1) * bonusDuJour
end

-- Bonus de revenus grâce aux rebirths : 1 = pas de bonus, 1.5 = +50 %…
function Calculs.bonusRebirth(rebirths: number): number
	return 1 + rebirths * Config.REBIRTH_BONUS_REVENU
end

-- Prix du prochain rebirth : 100M, puis 400M, 1.6B…
function Calculs.prixRebirth(rebirths: number): number
	return Config.REBIRTH_PRIX_DE_BASE * Config.REBIRTH_PRIX_CROISSANCE ^ rebirths
end

-- Emplacements d'artistes gagnés grâce aux rebirths (aux rebirths 1, 3, 5…).
function Calculs.emplacementsRebirth(rebirths: number): number
	return math.min(Config.REBIRTH_EMPLACEMENTS_MAX, math.ceil(rebirths / 2))
end

-- Bonus de revenus grâce à l'index : +2 % par artiste différent découvert.
function Calculs.bonusIndex(nombreDecouverts: number): number
	return 1 + nombreDecouverts * Config.BONUS_PAR_DECOUVERTE
end

-- Nom affiché d'un artiste (avec ✨ s'il est doré).
-- Le nom du casting où l'on peut trouver cet artiste (le premier qui le propose).
function Calculs.castingDe(idArtiste: string): string?
	for _, casting in Castings do
		for _, chance in casting.chances do
			if chance.artiste == idArtiste then
				return casting.nom
			end
		end
	end
	return nil
end

function Calculs.nomArtiste(idArtiste: string, dore: boolean?): string
	local artiste = Artistes[idArtiste]
	local nom = if artiste then artiste.nom else idArtiste
	return if dore then "✨ " .. nom else nom
end

-- Un casting est-il débloqué ? (bon bâtiment, et assez de rebirths si besoin)
function Calculs.castingDebloque(casting: { debloquePar: string, rebirthsRequis: number? }, batiments: { [string]: boolean }, rebirths: number): boolean
	return batiments[casting.debloquePar] == true and rebirths >= (casting.rebirthsRequis or 0)
end

-- 💰 Prime quand on vend un artiste : quelques secondes de ses revenus (avec ton multiplicateur),
-- sans dépasser une part du prix de son casting (pour qu'acheter puis vendre ne rapporte pas).
function Calculs.primeVente(idArtiste: string, dore: boolean, multiplicateur: number): number
	local artiste = Artistes[idArtiste]
	local prime = Calculs.revenuArtiste(idArtiste, dore) * Config.VENTE_SECONDES_DE_REVENU * multiplicateur
	for _, casting in Castings do
		if casting.id == artiste.casting then
			local plafond = casting.prix
				* Raretes[artiste.rarete].multiplicateur
				* Config.VENTE_MAX_PART_DU_PRIX
				* (if dore then Config.MULTIPLICATEUR_DORE else 1)
			prime = math.min(prime, plafond)
		end
	end
	return math.max(1, math.floor(prime))
end

return Calculs
