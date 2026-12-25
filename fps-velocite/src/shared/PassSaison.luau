--!strict
-- 🎫 LE PASS DE SAISON : on gagne des points en jouant, et 30 niveaux de récompenses. Une piste gratuite pour tout le
-- monde, une piste premium achetée une fois par saison. Le serveur (Profil.luau) compte et donne ; ce fichier dit quoi.
--
-- Règles à garder :
--   • la piste premium est payée en Robux : elle ne contient JAMAIS de coffre ni d'Éclats (ce seraient des objets aléatoires
--     payants), seulement des objets précis et des bons (« un objet de cette rareté, à toi de choisir ») ;
--   • acheter en cours de saison donne tout de suite les récompenses des niveaux déjà atteints ;
--   • rien n'est perdu : à la fin de la saison, ce qui n'a pas été récupéré est donné tout seul.

local Economie = require(script.Parent.Economie)
local Saisons = require(script.Parent.Saisons)

local PassSaison = {}

-- `bon` : un objet au choix de cette rareté
export type Cadeau = { eclats: number?, coffre: string?, objet: string?, bon: string? }
-- Où en est le joueur. gratuit, payant : le dernier niveau récupéré sur chaque piste ; jour : le dernier jour où il a joué
export type Etat = { numero: number?, points: number?, gratuit: number?, payant: number?, premium: boolean?, avance: boolean?, jour: number? }

PassSaison.NIVEAUX = 30

PassSaison.POINTS = {
	DUEL = 30, -- un duel fini, gagné ou perdu
	VICTOIRE = 20, -- en plus, s'il est gagné
	JOUR = 50, -- en plus, la première partie de chaque jour
	DEFI = 60,
	SEMAINE = 200,
	MINUTE = 4, -- par minute dans la grande arène
}

-- Les points de chaque niveau : le premier duel suffit pour le premier, puis environ trois niveaux par jour
-- (30 niveaux : une dizaine de jours à quatre ou cinq duels, sans jamais devoir jouer tous les jours)
local DEBUT = { 60, 80, 90 }
function PassSaison.cout(niveau: number): number
	return DEBUT[niveau] or (if niveau <= 10 then 100 else 120)
end

-- Niveau atteint, points dans le suivant, points du suivant
function PassSaison.niveau(points: number): (number, number, number)
	local n, reste = 0, math.max(0, points)
	while n < PassSaison.NIVEAUX and reste >= PassSaison.cout(n + 1) do
		n += 1
		reste -= PassSaison.cout(n)
	end
	if n >= PassSaison.NIVEAUX then
		return n, 1, 1
	end
	return n, reste, PassSaison.cout(n + 1)
end

--------------------------------------------------------------------------------
-- Quel pass, et jusqu'à quand : un par mois, comme les saisons de duels.
-- Le premier est celui de janvier 2027 (saison 2) : il a commencé en avance, à la fin de décembre.
--------------------------------------------------------------------------------

local PREMIER = 2

function PassSaison.numero(temps: number): number
	return math.max(PREMIER, Saisons.numero(temps))
end

-- Combien de jours il reste, aujourd'hui compris
function PassSaison.reste(temps: number): number
	return Saisons.reste(temps) + (if Saisons.numero(temps) < PREMIER then 31 else 0)
end

--------------------------------------------------------------------------------
-- Les récompenses : elles changent à chaque saison, à tour de rôle
--------------------------------------------------------------------------------

local EPIQUES = { "Neon", "Givre", "Circuit" }
local RARES = { "Graffiti", "Carbone", "Toxique" }

-- Un objet réservé au pass de cette saison
local function exclusif(genre: string, collection: number): string
	for _, c in Economie.cosmetiques(genre) do
		if c.exclusif == "pass" and c.collection == collection then
			return `{genre}:{c.cle}`
		end
	end
	error(`[Hookshot] pas d'objet du pass : {genre}, collection {collection}`)
end

export type Pistes = { gratuit: { [number]: Cadeau }, premium: { [number]: Cadeau } }
local prets: { [number]: Pistes } = {}

local function construire(numero: number): Pistes
	local k = Saisons.collection(numero)
	local epique, suivant, rare = EPIQUES[k], EPIQUES[k % #EPIQUES + 1], RARES[k]
	local gratuit: { [number]: Cadeau } = {
		[1] = { eclats = 100 },
		[2] = { coffre = "Arene" },
		[4] = { eclats = 150 },
		[6] = { coffre = "Arene" },
		[8] = { eclats = 200 },
		[10] = { objet = `skin:Pulsar:{rare}` },
		[12] = { eclats = 250 },
		[14] = { coffre = "Arene" },
		[16] = { eclats = 300 },
		[18] = { coffre = "Arene" },
		[20] = { objet = `skin:Aiguille:{rare}` },
		[22] = { eclats = 350 },
		[24] = { coffre = "Forge" },
		[26] = { eclats = 400 },
		[28] = { coffre = "Arene" },
		[30] = { objet = `skin:Pulsar:{suivant}` },
	}
	local premium: { [number]: Cadeau } = {
		[1] = { objet = exclusif("trainee", k) },
		[3] = { objet = `skin:Eventail:{rare}` },
		[5] = { objet = `skin:Pulsar:{epique}` },
		[8] = { bon = "Rare" },
		[10] = { objet = `skin:Eventail:{epique}` },
		[13] = { objet = exclusif("corde", k) },
		[15] = { objet = `skin:Comete:{rare}` },
		[18] = { objet = `skin:Comete:{epique}` },
		[21] = { bon = "Épique" },
		[24] = { objet = `skin:Aiguille:{epique}` },
		[27] = { objet = exclusif("elim", k) },
		[30] = { bon = "Légendaire" },
	}
	return { gratuit = gratuit, premium = premium }
end

function PassSaison.recompenses(numero: number): Pistes
	local r = prets[numero] or construire(numero)
	prets[numero] = r
	return r
end

-- Une récompense en quelques mots
function PassSaison.texte(c: Cadeau): string
	local objet, coffre = Economie.objet(c.objet), Economie.coffre(c.coffre)
	return if objet then objet.nom elseif coffre then coffre.nom elseif c.bon then `{c.bon} au choix` else `{c.eclats} {Economie.MONNAIE}`
end

-- Combien de récompenses l'attendent
function PassSaison.aPrendre(etat: Etat): number
	local r = PassSaison.recompenses(etat.numero or PREMIER)
	local niveau = PassSaison.niveau(etat.points or 0)
	local n = 0
	for i = (etat.gratuit or 0) + 1, niveau do
		n += if r.gratuit[i] then 1 else 0
	end
	if etat.premium then
		for i = (etat.payant or 0) + 1, niveau do
			n += if r.premium[i] then 1 else 0
		end
	end
	return n
end

-- La prochaine récompense de la piste gratuite (ou premium, s'il l'a) après ce niveau
function PassSaison.prochaine(etat: Etat, niveau: number): (number?, Cadeau?)
	local r = PassSaison.recompenses(etat.numero or PREMIER)
	for i = niveau + 1, PassSaison.NIVEAUX do
		local c = (if etat.premium then r.premium[i] else nil) or r.gratuit[i]
		if c then
			return i, c
		end
	end
	return nil, nil
end

return PassSaison
