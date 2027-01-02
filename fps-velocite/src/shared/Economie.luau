--!strict
-- 💠 L'ÉCONOMIE : monnaie, raretés, objets, coffres, sélection du jour, défis et niveaux.
-- La monnaie (les Éclats) se gagne UNIQUEMENT en jouant. En Robux, on peut acheter des skins et deux coffres :
-- ce qui se vend et les règles à suivre sont dans VentesRobux.luau.
-- Ce fichier est lu par le serveur (qui décide) et par le joueur (qui affiche) : les prix et les
-- chances montrés dans la boutique sont donc toujours les vrais.

local Armes = require(script.Parent.Armes)
local Armes3D = require(script.Parent.Armes3D)

local Economie = {}

-- Un duel gardé dans l'historique du profil
export type DuelJoue = { mode: string, carte: string, arme: string?, victoire: boolean, pour: number, contre: number, trophees: number, date: number, bots: boolean }

export type Rarete = { ordre: number, couleur: Color3, doublon: number }
export type Objet = {
	id: string, -- « skin:Pulsar:Infernal », « elim:Pixels », « trainee:Flammes », « corde:Laser »
	type: string, -- skin, elim, trainee, corde
	nom: string,
	rarete: string,
	description: string,
	arme: string?, -- pour les skins
	cle: string, -- id du skin ou du cosmétique
	couleur: Color3,
	couleur2: Color3,
	collection: number?, -- objets de saison : quelle collection (les saisons en changent à tour de rôle, voir Saisons.luau)
	saison: number?, -- ne s'achète pas : se gagne en finissant une saison à ce rang (numéro dans Rangs.liste) ou mieux
	exclusif: string?, -- « pass » : seulement dans le pass premium (PassSaison.luau) ; « vip » : seulement pour les VIP (VentesRobux.luau)
}
export type Coffre = { id: string, nom: string, prix: number, description: string, couleur: Color3, couleur2: Color3, chances: { [string]: number }, garantie: number, robux: boolean? }
export type Defi = { id: string, texte: string, mesure: string, but: number, gain: number }

Economie.MONNAIE = "Éclats"
Economie.SYMBOLE = "◈"

local rgb = Color3.fromRGB

--------------------------------------------------------------------------------
-- Raretés : couleur, et Éclats rendus quand un coffre donne un objet déjà possédé
--------------------------------------------------------------------------------

Economie.ORDRE_RARETES = { "Commun", "Rare", "Épique", "Légendaire", "Mythique", "Ultime" }
local RARETES: { [string]: Rarete } = {
	Commun = { ordre = 1, couleur = rgb(170, 178, 196), doublon = 120 },
	Rare = { ordre = 2, couleur = rgb(70, 150, 255), doublon = 260 },
	["Épique"] = { ordre = 3, couleur = rgb(185, 80, 255), doublon = 600 },
	["Légendaire"] = { ordre = 4, couleur = rgb(255, 185, 45), doublon = 1300 },
	Mythique = { ordre = 5, couleur = rgb(255, 75, 75), doublon = 2600 },
	Ultime = { ordre = 6, couleur = rgb(255, 40, 120), doublon = 4500 },
}
Economie.RARETES = RARETES

function Economie.rarete(nom: string): Rarete
	return RARETES[nom] or RARETES.Commun
end

--------------------------------------------------------------------------------
-- Cosmétiques (en plus des skins d'armes)
--------------------------------------------------------------------------------

type Cosmetique = { cle: string, nom: string, rarete: string, description: string, couleur: Color3, couleur2: Color3, saison: number?, collection: number?, exclusif: string?, modele: string? } -- `modele` : dessiné comme cet autre cosmétique, avec ses couleurs à lui

local COSMETIQUES: { [string]: { Cosmetique } } = {
	-- ce qui arrive aux adversaires que tu élimines
	elim = {
		{ cle = "Confettis", nom = "Confettis", rarete = "Commun", description = "Une explosion de confettis multicolores.", couleur = rgb(255, 90, 150), couleur2 = rgb(80, 200, 255) },
		{ cle = "Bulle", nom = "Bulle de savon", rarete = "Commun", description = "Enfermé dans une bulle, il s'envole… et ploc.", couleur = rgb(150, 225, 255), couleur2 = rgb(255, 190, 240) },
		{ cle = "Fantome", nom = "Esprit libéré", rarete = "Rare", description = "Son fantôme s'envole doucement vers le ciel.", couleur = rgb(170, 220, 255), couleur2 = rgb(235, 245, 255) },
		{ cle = "Pixels", nom = "Désintégration", rarete = "Rare", description = "Il se défait en pixels qui remontent.", couleur = rgb(255, 40, 190), couleur2 = rgb(0, 240, 255) },
		{ cle = "Fusee", nom = "Décollage", rarete = "Rare", description = "Il part comme une fusée et finit en feu d'artifice.", couleur = rgb(255, 120, 60), couleur2 = rgb(110, 200, 255) },
		{ cle = "Foudre", nom = "Coup de foudre", rarete = "Épique", description = "Un éclair tombe du ciel sur lui.", couleur = rgb(120, 190, 255), couleur2 = rgb(255, 255, 255) },
		{ cle = "Glace", nom = "Statue de glace", rarete = "Épique", description = "Il gèle sur place, puis éclate en morceaux.", couleur = rgb(150, 225, 255), couleur2 = rgb(235, 250, 255) },
		{ cle = "Tornade", nom = "Tornade", rarete = "Épique", description = "Un tourbillon le soulève et le fait tourner.", couleur = rgb(190, 205, 225), couleur2 = rgb(120, 220, 200) },
		{ cle = "Brasier", nom = "Brasier", rarete = "Légendaire", description = "Une colonne de feu l'emporte.", couleur = rgb(255, 100, 15), couleur2 = rgb(255, 210, 90) },
		{ cle = "StatueOr", nom = "Toucher de Midas", rarete = "Légendaire", description = "Transformé en or, il s'effondre en pièces.", couleur = rgb(255, 190, 50), couleur2 = rgb(255, 240, 170) },
		{ cle = "Portail", nom = "Sans fin", rarete = "Légendaire", description = "Il tombe dans un portail, encore et encore.", couleur = rgb(255, 140, 40), couleur2 = rgb(60, 150, 255) },
		{ cle = "TrouNoir", nom = "Trou noir", rarete = "Mythique", description = "L'espace se replie et l'avale.", couleur = rgb(130, 70, 255), couleur2 = rgb(20, 10, 40) },
		{ cle = "Serpent", nom = "Serpent de lumière", rarete = "Mythique", description = "Un grand serpent d'étoiles l'encercle et l'avale.", couleur = rgb(60, 255, 190), couleur2 = rgb(255, 225, 120) },
		{ cle = "Rituel", nom = "Sacrifice", rarete = "Ultime", description = "Un cercle rituel s'ouvre sous lui et l'aspire.", couleur = rgb(255, 20, 10), couleur2 = rgb(255, 130, 50) },
		{ cle = "Horloge", nom = "Fin des temps", rarete = "Ultime", description = "Une horloge s'ouvre sous lui et arrête son temps.", couleur = rgb(255, 205, 110), couleur2 = rgb(120, 235, 255) },
		{ cle = "Sacre", nom = "Sacre", rarete = "Légendaire", description = "Changé en statue de marbre, couronné de lauriers… puis brisé.", couleur = rgb(255, 200, 70), couleur2 = rgb(238, 236, 228), saison = 3, collection = 1 },
		{ cle = "Eclipse", nom = "Éclipse", rarete = "Légendaire", description = "La lune passe devant le soleil… et l'emporte avec elle.", couleur = rgb(255, 160, 50), couleur2 = rgb(255, 236, 196), saison = 3, collection = 2 },
		{ cle = "Envol", nom = "Envol", rarete = "Légendaire", description = "De grandes ailes s'ouvrent… et il part en nuée de papillons.", couleur = rgb(190, 90, 255), couleur2 = rgb(100, 240, 255), saison = 3, collection = 3 },
		{ cle = "PassFoudre1", nom = "Foudre d'améthyste", rarete = "Épique", description = "Un éclair violet tombe du ciel sur lui.", couleur = rgb(190, 90, 255), couleur2 = rgb(255, 225, 255), exclusif = "pass", collection = 1, modele = "Foudre" },
		{ cle = "PassFoudre2", nom = "Foudre boréale", rarete = "Épique", description = "Un éclair vert tombe du ciel sur lui.", couleur = rgb(70, 255, 170), couleur2 = rgb(225, 255, 245), exclusif = "pass", collection = 2, modele = "Foudre" },
		{ cle = "PassFoudre3", nom = "Foudre écarlate", rarete = "Épique", description = "Un éclair rouge tombe du ciel sur lui.", couleur = rgb(255, 60, 80), couleur2 = rgb(255, 225, 210), exclusif = "pass", collection = 3, modele = "Foudre" },
		{ cle = "VipFoudre", nom = "Foudre royale", rarete = "Épique", description = "Un éclair d'or tombe du ciel sur lui.", couleur = rgb(255, 200, 60), couleur2 = rgb(255, 250, 225), exclusif = "vip", modele = "Foudre" },
	},
	-- la traînée derrière toi quand tu vas vite (vue par les autres)
	trainee = {
		{ cle = "Vapeur", nom = "Sillage blanc", rarete = "Commun", description = "Deux filets de vapeur, comme un avion.", couleur = rgb(235, 240, 255), couleur2 = rgb(160, 180, 210) },
		{ cle = "Neon", nom = "Néon", rarete = "Rare", description = "Une bande lumineuse cyan et magenta.", couleur = rgb(0, 230, 255), couleur2 = rgb(255, 40, 190) },
		{ cle = "Etincelles", nom = "Étincelles", rarete = "Rare", description = "Tes bottes crachent des étincelles.", couleur = rgb(255, 180, 60), couleur2 = rgb(255, 90, 20) },
		{ cle = "Givre", nom = "Sillage de givre", rarete = "Rare", description = "Un ruban gelé et des flocons derrière toi.", couleur = rgb(150, 225, 255), couleur2 = rgb(235, 250, 255) },
		{ cle = "ArcEnCiel", nom = "Arc-en-ciel", rarete = "Épique", description = "Toutes les couleurs, tout le temps.", couleur = rgb(255, 80, 80), couleur2 = rgb(90, 120, 255) },
		{ cle = "Petales", nom = "Pétales", rarete = "Épique", description = "Une pluie de pétales de cerisier.", couleur = rgb(255, 150, 185), couleur2 = rgb(255, 215, 225) },
		{ cle = "Helice", nom = "Double hélice", rarete = "Épique", description = "Deux rubans qui s'enroulent autour de toi.", couleur = rgb(80, 255, 170), couleur2 = rgb(170, 90, 255) },
		{ cle = "Flammes", nom = "Traînée de feu", rarete = "Légendaire", description = "Tu laisses des flammes derrière toi.", couleur = rgb(255, 110, 20), couleur2 = rgb(255, 220, 110) },
		{ cle = "Etoiles", nom = "Poussière d'étoiles", rarete = "Mythique", description = "Une queue de comète pleine d'étoiles.", couleur = rgb(170, 120, 255), couleur2 = rgb(255, 245, 255) },
		{ cle = "Ailes", nom = "Ailes de lumière", rarete = "Mythique", description = "Des ailes s'ouvrent dans ton dos quand tu vas vite.", couleur = rgb(255, 225, 130), couleur2 = rgb(120, 220, 255) },
		{ cle = "Ombres", nom = "Ombres vivantes", rarete = "Ultime", description = "Des ombres rouges et noires te poursuivent.", couleur = rgb(160, 0, 20), couleur2 = rgb(12, 4, 8) },
		{ cle = "Echos", nom = "Échos du temps", rarete = "Ultime", description = "Des copies de toi te suivent, un instant en retard.", couleur = rgb(80, 210, 255), couleur2 = rgb(255, 90, 210) },
		{ cle = "Lauriers", nom = "Lauriers", rarete = "Ultime", description = "Une couronne de lauriers d'or s'ouvre dans ton dos.", couleur = rgb(255, 200, 70), couleur2 = rgb(255, 244, 200), saison = 5, collection = 1 },
		{ cle = "Couronne", nom = "Couronne solaire", rarete = "Ultime", description = "Un soleil noir brûle dans ton dos.", couleur = rgb(255, 150, 40), couleur2 = rgb(255, 236, 196), saison = 5, collection = 2 },
		{ cle = "Papillon", nom = "Ailes de papillon", rarete = "Ultime", description = "Quatre grandes ailes battent dans ton dos.", couleur = rgb(190, 90, 255), couleur2 = rgb(100, 240, 255), saison = 5, collection = 3 },
		{ cle = "PassAiles1", nom = "Ailes d'améthyste", rarete = "Légendaire", description = "Des ailes violettes s'ouvrent dans ton dos quand tu vas vite.", couleur = rgb(180, 90, 255), couleur2 = rgb(255, 150, 240), exclusif = "pass", collection = 1, modele = "Ailes" },
		{ cle = "PassAiles2", nom = "Ailes boréales", rarete = "Légendaire", description = "Des ailes d'aurore boréale s'ouvrent dans ton dos quand tu vas vite.", couleur = rgb(90, 255, 180), couleur2 = rgb(110, 130, 255), exclusif = "pass", collection = 2, modele = "Ailes" },
		{ cle = "PassAiles3", nom = "Ailes écarlates", rarete = "Légendaire", description = "Des ailes rouges s'ouvrent dans ton dos quand tu vas vite.", couleur = rgb(255, 60, 80), couleur2 = rgb(255, 180, 110), exclusif = "pass", collection = 3, modele = "Ailes" },
		{ cle = "VipHelice", nom = "Sillage royal", rarete = "Épique", description = "Deux rubans d'or s'enroulent autour de toi.", couleur = rgb(255, 200, 60), couleur2 = rgb(255, 245, 205), exclusif = "vip", modele = "Helice" },
	},
	-- la corde de ton grappin
	corde = {
		{ cle = "Liane", nom = "Liane", rarete = "Commun", description = "Une liane bien solide.", couleur = rgb(90, 190, 70), couleur2 = rgb(40, 110, 40) },
		{ cle = "Ruban", nom = "Ruban de fête", rarete = "Commun", description = "Un ruban rose et blanc, comme sur un cadeau.", couleur = rgb(255, 110, 170), couleur2 = rgb(255, 240, 245) },
		{ cle = "Laser", nom = "Laser", rarete = "Rare", description = "Un rayon rouge parfaitement droit.", couleur = rgb(255, 40, 50), couleur2 = rgb(255, 170, 170) },
		{ cle = "Toile", nom = "Fil de soie", rarete = "Rare", description = "Un fil blanc, fin et brillant.", couleur = rgb(245, 248, 255), couleur2 = rgb(190, 205, 230) },
		{ cle = "Bulles", nom = "Perles de verre", rarete = "Rare", description = "Un collier de perles colorées.", couleur = rgb(90, 220, 255), couleur2 = rgb(255, 150, 220) },
		{ cle = "Glace", nom = "Pic de glace", rarete = "Épique", description = "Un trait de givre bleu pâle.", couleur = rgb(150, 225, 255), couleur2 = rgb(240, 252, 255) },
		{ cle = "Adn", nom = "Code génétique", rarete = "Épique", description = "Une double hélice, avec ses barreaux.", couleur = rgb(80, 255, 170), couleur2 = rgb(90, 140, 255) },
		{ cle = "ChaineOr", nom = "Chaîne d'or", rarete = "Légendaire", description = "Une grosse chaîne en or massif.", couleur = rgb(255, 190, 50), couleur2 = rgb(255, 236, 160) },
		{ cle = "Vertebres", nom = "Colonne d'os", rarete = "Légendaire", description = "Les vertèbres d'une très vieille bête.", couleur = rgb(236, 226, 200), couleur2 = rgb(120, 255, 190) },
		{ cle = "Eclair", nom = "Éclair", rarete = "Mythique", description = "La foudre, tenue en laisse.", couleur = rgb(110, 170, 255), couleur2 = rgb(255, 255, 255) },
		{ cle = "Comete", nom = "Pluie d'étoiles", rarete = "Mythique", description = "Des étoiles filent sans arrêt le long de la corde.", couleur = rgb(255, 220, 120), couleur2 = rgb(150, 120, 255) },
		{ cle = "Infernal", nom = "Chaîne infernale", rarete = "Ultime", description = "Une chaîne brûlante, forgée tout en bas.", couleur = rgb(255, 30, 10), couleur2 = rgb(255, 150, 60) },
		{ cle = "Branche", nom = "Branche d'or", rarete = "Mythique", description = "Une branche de laurier en or, feuille après feuille.", couleur = rgb(255, 200, 70), couleur2 = rgb(255, 244, 200), saison = 4, collection = 1 },
		{ cle = "Constellation", nom = "Constellation", rarete = "Mythique", description = "Des étoiles reliées par un trait, comme sur une carte du ciel.", couleur = rgb(120, 165, 255), couleur2 = rgb(255, 240, 205), saison = 4, collection = 2 },
		{ cle = "Nuee", nom = "Nuée", rarete = "Mythique", description = "Des papillons volent le long d'un fil de lumière.", couleur = rgb(190, 90, 255), couleur2 = rgb(100, 240, 255), saison = 4, collection = 3 },
		{ cle = "PassChaine1", nom = "Chaîne d'améthyste", rarete = "Épique", description = "Une grosse chaîne taillée dans l'améthyste.", couleur = rgb(170, 90, 255), couleur2 = rgb(235, 190, 255), exclusif = "pass", collection = 1, modele = "ChaineOr" },
		{ cle = "PassChaine2", nom = "Chaîne boréale", rarete = "Épique", description = "Une grosse chaîne aux couleurs du ciel polaire.", couleur = rgb(60, 220, 190), couleur2 = rgb(150, 170, 255), exclusif = "pass", collection = 2, modele = "ChaineOr" },
		{ cle = "PassChaine3", nom = "Chaîne écarlate", rarete = "Épique", description = "Une grosse chaîne laquée de rouge.", couleur = rgb(235, 50, 70), couleur2 = rgb(255, 180, 150), exclusif = "pass", collection = 3, modele = "ChaineOr" },
		{ cle = "VipEclair", nom = "Éclair royal", rarete = "Épique", description = "Un éclair d'or, tenu en laisse.", couleur = rgb(255, 195, 50), couleur2 = rgb(255, 250, 225), exclusif = "vip", modele = "Eclair" },
	},
}
Economie.NOMS_TYPES = { skin = "Skin d'arme", elim = "Élimination", trainee = "Traînée", corde = "Grappin" } :: { [string]: string }
Economie.TYPES_COSMETIQUES = { "elim", "trainee", "corde" }

--------------------------------------------------------------------------------
-- Tous les objets du jeu
--------------------------------------------------------------------------------

local objets: { Objet } = {}
local parId: { [string]: Objet } = {}

local function ajouter(o: Objet)
	table.insert(objets, o)
	parId[o.id] = o
end

for i, skin in Armes3D.skins do
	if i > 1 then -- le premier (Usine) est offert à tout le monde
		for _, arme in Armes.ORDRE do
			ajouter({
				id = `skin:{arme}:{skin.id}`,
				type = "skin",
				nom = skin.nom,
				rarete = skin.rarete,
				description = skin.description,
				arme = arme,
				cle = skin.id,
				couleur = skin.neon,
				couleur2 = skin.verre,
			})
		end
	end
end
for _, genre in Economie.TYPES_COSMETIQUES do
	for _, c in COSMETIQUES[genre] do
		ajouter({
			id = `{genre}:{c.cle}`,
			type = genre,
			nom = c.nom,
			rarete = c.rarete,
			description = c.description,
			cle = c.cle,
			couleur = c.couleur,
			couleur2 = c.couleur2,
			saison = c.saison,
			exclusif = c.exclusif,
			collection = c.collection,
		})
	end
end

function Economie.objets(): { Objet }
	return objets
end

function Economie.objet(id: any): Objet?
	return if typeof(id) == "string" then parId[id] else nil
end

-- Un objet ordinaire : dans les coffres, à la forge, en vente. (les autres se gagnent d'une seule façon)
function Economie.ordinaire(o: { saison: number?, exclusif: string? }): boolean
	return o.saison == nil and o.exclusif == nil
end

function Economie.cosmetiques(genre: string): { Cosmetique }
	return COSMETIQUES[genre] or {}
end

function Economie.cosmetique(genre: string, cle: any): Cosmetique?
	for _, c in Economie.cosmetiques(genre) do
		if c.cle == cle then
			return c
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Coffres. Les chances sont en pourcentage et font 100.
-- `garantie` : au bout de ce nombre de coffres du même type sans Légendaire (ou mieux), on en reçoit un.
-- `robux` : il s'achète en Robux (voir VentesRobux.luau) et ne donne jamais un objet qu'on a déjà.
--------------------------------------------------------------------------------

local COFFRES: { Coffre } = {
	{
		id = "Arene",
		nom = "Coffre d'arène",
		prix = 600,
		description = "Le coffre de base. Y trouver un Légendaire est un vrai coup de chance.",
		couleur = rgb(0, 210, 255),
		couleur2 = rgb(40, 60, 90),
		garantie = 50,
		chances = { Commun = 72, Rare = 24, ["Épique"] = 3.5, ["Légendaire"] = 0.45, Mythique = 0.04, Ultime = 0.01 },
	},
	{
		id = "Forge",
		nom = "Coffre de la forge",
		prix = 1600,
		description = "Plus de commun ici : au minimum un objet Rare.",
		couleur = rgb(255, 150, 40),
		couleur2 = rgb(90, 50, 25),
		garantie = 40,
		chances = { Rare = 90, ["Épique"] = 9, ["Légendaire"] = 0.85, Mythique = 0.12, Ultime = 0.03 },
	},
	{
		id = "Rituel",
		nom = "Coffre du rituel",
		prix = 4000,
		description = "Scellé par des runes. Au minimum un objet Épique.",
		couleur = rgb(255, 30, 40),
		couleur2 = rgb(40, 8, 16),
		garantie = 25,
		chances = { ["Épique"] = 96, ["Légendaire"] = 3.5, Mythique = 0.4, Ultime = 0.1 },
	},
	{
		id = "Prisme",
		nom = "Coffre prisme",
		prix = 0,
		robux = true,
		description = "Bien plus de chances de tomber sur du rare. Jamais de doublon.",
		couleur = rgb(255, 205, 90),
		couleur2 = rgb(120, 90, 30),
		garantie = 15,
		chances = { Rare = 60, ["Épique"] = 30, ["Légendaire"] = 8, Mythique = 1.6, Ultime = 0.4 },
	},
	{
		id = "Astral",
		nom = "Coffre astral",
		prix = 0,
		robux = true,
		description = "Les meilleures chances du jeu. Au minimum un Épique, jamais de doublon.",
		couleur = rgb(170, 100, 255),
		couleur2 = rgb(40, 20, 90),
		garantie = 8,
		chances = { ["Épique"] = 62, ["Légendaire"] = 28, Mythique = 7.5, Ultime = 2.5 },
	},
}

function Economie.coffres(): { Coffre }
	return COFFRES
end

function Economie.coffre(id: any): Coffre?
	for _, c in COFFRES do
		if c.id == id then
			return c
		end
	end
	return nil
end

export type Lot = { rarete: string, chance: number, objets: { Objet } }

-- Le prochain coffre de ce type est-il celui de la garantie ? (`compte` : ouverts sans Légendaire)
function Economie.garanti(coffre: Coffre, compte: number): boolean
	return compte + 1 >= coffre.garantie
end

-- Ce que contient un coffre pour CE joueur : la chance de chaque rareté (en %, total 100) et ses objets,
-- qui se la partagent à parts égales. Le tirage et l'affichage utilisent tous les deux cette fonction.
-- Coffre en Robux : les objets déjà possédés n'y sont plus. Une liste vide : le joueur a tout.
function Economie.lots(coffre: Coffre, garanti: boolean, possedes: { [string]: boolean }): { Lot }
	local lots: { Lot } = {}
	local function remplir(mini: number)
		local total = 0
		for _, nom in Economie.ORDRE_RARETES do
			local poids = coffre.chances[nom] or 0
			local liste: { Objet } = {}
			if poids > 0 and RARETES[nom].ordre >= mini then
				for _, o in objets do
					if o.rarete == nom and Economie.ordinaire(o) and not (coffre.robux and possedes[o.id]) then
						table.insert(liste, o)
					end
				end
			end
			if #liste > 0 then
				total += poids
				table.insert(lots, { rarete = nom, chance = poids, objets = liste })
			end
		end
		if math.abs(total - 100) > 1e-6 then -- (sinon les chances écrites plus haut sont déjà exactes)
			for _, l in lots do
				l.chance = l.chance / total * 100
			end
		end
	end
	if garanti then
		remplir(RARETES["Légendaire"].ordre)
	end
	if #lots == 0 then
		remplir(0)
	end
	return lots
end

-- Tire un objet au hasard. `hasard` renvoie un nombre entre 0 et 1.
function Economie.tirer(coffre: Coffre, garanti: boolean, hasard: () -> number, possedes: { [string]: boolean }?): Objet?
	local lots = Economie.lots(coffre, garanti, possedes or {})
	local choisi = lots[#lots]
	if not choisi then
		return nil
	end
	local tirage = hasard() * 100
	for _, l in lots do
		if tirage < l.chance then
			choisi = l
			break
		end
		tirage -= l.chance
	end
	return choisi.objets[math.clamp(math.floor(hasard() * #choisi.objets) + 1, 1, #choisi.objets)]
end

--------------------------------------------------------------------------------
-- Sélection du jour : 6 objets mis en avant dans la boutique, les mêmes pour tout le monde (change à minuit UTC).
-- Un skin ne s'achète JAMAIS en Éclats : il sort d'un coffre, ou s'achète en Robux (VentesRobux.luau).
--------------------------------------------------------------------------------

function Economie.jour(maintenant: number): number
	return math.floor(maintenant / 86400)
end

function Economie.selection(jour: number): { Objet }
	local alea = Random.new(jour * 7919 + 13)
	local liste: { Objet } = {}
	local pris: { [string]: boolean } = {}
	-- une belle pièce, puis du plus courant
	local VOULUES = { { 4, 6 }, { 3, 4 }, { 3, 3 }, { 2, 3 }, { 1, 2 }, { 1, 6 } }
	for _, bornes in VOULUES do
		local candidats: { Objet } = {}
		for _, o in objets do
			local ordre = RARETES[o.rarete].ordre
			if ordre >= bornes[1] and ordre <= bornes[2] and not pris[o.id] and Economie.ordinaire(o) then
				table.insert(candidats, o)
			end
		end
		if #candidats > 0 then
			local o = candidats[alea:NextInteger(1, #candidats)]
			pris[o.id] = true
			table.insert(liste, o)
		end
	end
	return liste
end

--------------------------------------------------------------------------------
-- Gains, niveaux, cadeau et défis du jour
--------------------------------------------------------------------------------

-- Les cadeaux des six premiers duels finis (gagnés ou perdus) : une seule fois par joueur, une bonne raison de rejouer
-- (trois jusqu'au 2 janvier 2027 : un nouveau joueur sur deux s'arrêtait entre le deuxième et le troisième, et plus rien n'attendait les autres)
Economie.DEBUTS = {
	{ eclats = 200 },
	{ coffre = "Arene" },
	{ coffre = "Forge" },
	{ eclats = 400 },
	{ coffre = "Arene" },
	{ coffre = "Rituel" },
} :: { { eclats: number?, coffre: string? } }

Economie.GAINS = {
	ELIMINATION = 20,
	TETE = 8, -- en plus, pour une élimination d'un tir dans la tête
	SERIE = 10, -- en plus, par élimination à partir de la 3e sans mourir
	BOT = 0.5, -- éliminer un bot rapporte la moitié
	PORTEUR = 15, -- en plus, pour avoir éliminé le porteur du noyau (mode Surtension)
	NOYAU = 10, -- tous les 10 points marqués avec le noyau
	VICTOIRE = 180,
	PODIUM = { 0, 110, 70 }, -- 2e et 3e
	DUEL_MANCHE = 14, -- par manche gagnée
	DUEL_PARFAITE = 20, -- en plus : gagnée sans que personne de l'équipe soit touché
	DUEL_VICTOIRE = 120,
	DUEL_DEFAITE = 45, -- pour avoir joué jusqu'au bout
	DUEL_BOTS = 0.6, -- part gagnée quand on affronte des bots
	MINUTE = 12, -- par minute de partie jouée
	NIVEAU = 120, -- à chaque niveau gagné
	COFFRE_TOUS_LES = 5, -- un coffre de la forge offert tous les 5 niveaux
}

Economie.BONUS_AMIS = 0.2 -- en plus, tant qu'un ami joue sur le même serveur

-- 🌟 L'HEURE DORÉE : deux fois par jour, partout au même moment, tout ce qu'on gagne en jouant compte double (Éclats et
-- points du pass). Les joueurs viennent à la même heure : ils se trouvent plus vite. (heures universelles : 18 h, c'est
-- 19 h en France l'hiver ; minuit, c'est le début de soirée en Amérique)
Economie.HEURES_DOREES = { 0, 18 }
Economie.HEURE_DOREE = 2 -- multiplié par

-- Est-ce l'heure dorée ? Et combien de secondes avant qu'elle finisse, ou avant la prochaine
function Economie.heureDoree(temps: number): (boolean, number)
	local dansJour = temps % 86400
	local attente = math.huge
	for _, h in Economie.HEURES_DOREES do
		local debut = h * 3600
		if dansJour >= debut and dansJour < debut + 3600 then
			return true, debut + 3600 - dansJour
		end
		attente = math.min(attente, (debut - dansJour) % 86400)
	end
	return false, attente
end

function Economie.partHeure(temps: number): number
	return if Economie.heureDoree(temps) then Economie.HEURE_DOREE else 1
end

-- Un nouveau joueur invité finit son premier duel : un cadeau pour lui, un pour celui qui l'a invité (server/Parrains.luau)
Economie.FILLEUL = { eclats = 300 }
Economie.PARRAIN = { eclats = 500, coffre = "Arene", maximum = 20 }

-- Gagner la Coupe : la première du jour offre un coffre en plus
Economie.FOLIE = 150 -- la première Folie du jour gagnée, chaque jour
-- 🗺️ LE TOUR DES ARÈNES : la première victoire dans chaque arène de duel rapporte des Éclats ; toutes gagnées : un coffre et un titre
Economie.TOUR = { ECLATS = 75, COFFRE = "Forge" }
Economie.COUPE = { PREMIERE = 250, COFFRE = "Arene", SUIVANTES = 120 }

-- Expérience nécessaire pour passer du niveau n au suivant
function Economie.xpNiveau(n: number): number
	return 200 + (n - 1) * 60
end

-- Expérience totale → niveau, avancement dans ce niveau
function Economie.niveau(xp: number): (number, number, number)
	local n, reste = 1, math.max(0, xp)
	while reste >= Economie.xpNiveau(n) and n < 500 do
		reste -= Economie.xpNiveau(n)
		n += 1
	end
	return n, reste, Economie.xpNiveau(n)
end

-- 🔨 LA FORGE : le joueur choisit un skin, elle le prépare pendant qu'il n'est pas là.
--   • la première, après son premier duel : prête le lendemain. Elle commence toute seule (`auto`) ; il peut encore choisir un autre skin ;
--   • les suivantes : un skin Épique, prêt quand il a joué assez de jours (pas forcément à la suite). La dernière ligne se répète.
-- (rien de plus rare qu'Épique ici : le reste vient des coffres, des saisons ou de la boutique)
export type EtapeForge = { rarete: string, jours: number? } -- `jours` : jours joués ; sinon, prêt le lendemain
Economie.FORGE = {
	{ rarete = "Rare" },
	{ rarete = "Épique", jours = 5 },
	{ rarete = "Épique", jours = 8 },
} :: { EtapeForge }
Economie.FORGE_ATTENTE = 6 * 3600 -- « le lendemain » : minuit (UTC), mais jamais moins de six heures plus tard

function Economie.etapeForge(recus: number): EtapeForge
	return Economie.FORGE[math.min(recus + 1, #Economie.FORGE)]
end

-- Quand une commande passée maintenant sera-t-elle prête ? (secondes, os.time)
function Economie.pretForge(maintenant: number): number
	return math.max((Economie.jour(maintenant) + 1) * 86400, maintenant + Economie.FORGE_ATTENTE)
end

-- La forge peut-elle faire ce skin pour lui ? (la bonne rareté, pas un objet de saison, et pas un skin qu'il a déjà… sauf
-- s'il les a tous : il en refait un, et reçoit des Éclats en échange comme pour un doublon)
function Economie.choixForge(stats: { [string]: number }, possedes: { [string]: boolean }): { Objet }
	if (stats.duels or 0) + (stats.parties or 0) < 1 then
		return {} -- d'abord, il joue
	end
	local rarete = Economie.etapeForge(stats.forge or 0).rarete
	local tous: { Objet }, nouveaux: { Objet } = {}, {}
	-- l'arme dont il se sert le plus d'abord
	local armes = table.clone(Armes.ORDRE)
	table.sort(armes, function(a: string, b: string)
		local ea, eb = stats["elims_" .. a] or 0, stats["elims_" .. b] or 0
		return if ea ~= eb then ea > eb else (table.find(Armes.ORDRE, a) :: number) < (table.find(Armes.ORDRE, b) :: number)
	end)
	for _, a in armes do
		for _, o in objets do
			if o.type == "skin" and o.arme == a and o.rarete == rarete and Economie.ordinaire(o) then
				table.insert(tous, o)
				if not possedes[o.id] then
					table.insert(nouveaux, o)
				end
			end
		end
	end
	return if #nouveaux > 0 then nouveaux else tous
end

-- Cadeau de connexion : un par jour, de plus en plus gros. Rater un jour ne fait rien perdre, on reprend où on en était.
Economie.HISTORIQUE = 8 -- duels gardés dans le profil

Economie.CADEAUX = {
	{ eclats = 150 },
	{ eclats = 200, coffre = "Prisme", sinon = "Arene" }, -- (le lendemain : c'est là qu'on perd le plus de monde)
	{ eclats = 250 },
	{ eclats = 300 },
	{ eclats = 350 },
	{ eclats = 450 },
	{ eclats = 600, coffre = "Astral", sinon = "Rituel" },
} :: { { eclats: number, coffre: string?, sinon: string? } }

export type CadeauJour = { eclats: number, coffre: string? }
-- Le cadeau n° `i` pour ce joueur. `hasard` : a-t-il droit aux coffres vendus en Robux ? (VentesRobux.hasard ; dans certains pays et
-- à certains âges, il ne pourrait pas les ouvrir : il reçoit alors le coffre `sinon`)
function Economie.cadeauJour(i: number, hasard: boolean): CadeauJour
	local c = Economie.CADEAUX[i]
	local coffre = Economie.coffre(c.coffre)
	return { eclats = c.eclats, coffre = if coffre and coffre.robux and not hasard then c.sinon else c.coffre }
end

-- (tous peuvent se faire en duel comme dans la grande arène)
local DEFIS: { Defi } = {
	{ id = "elims", texte = "Élimine 15 adversaires", mesure = "elims", but = 15, gain = 250 },
	{ id = "tetes", texte = "Réussis 5 éliminations dans la tête", mesure = "tetes", but = 5, gain = 250 },
	{ id = "serie", texte = "Fais 3 séries de 3 éliminations", mesure = "series", but = 3, gain = 250 },
	{ id = "pulsar", texte = "10 éliminations au Pulsar", mesure = "elims_Pulsar", but = 10, gain = 200 },
	{ id = "eventail", texte = "8 éliminations à l'Éventail", mesure = "elims_Eventail", but = 8, gain = 220 },
	{ id = "comete", texte = "6 éliminations à la Comète", mesure = "elims_Comete", but = 6, gain = 220 },
	{ id = "aiguille", texte = "6 éliminations à l'Aiguille", mesure = "elims_Aiguille", but = 6, gain = 250 },
	{ id = "air", texte = "8 éliminations sans toucher le sol", mesure = "elims_air", but = 8, gain = 300 },
}
-- les défis de mouvement : il y en a toujours un par jour
local DEFIS_MOUVEMENT: { Defi } = {
	{ id = "style", texte = "6 éliminations en plein enchaînement", mesure = "elims_style", but = 6, gain = 300 },
	{ id = "murs", texte = "Réussis 25 sauts muraux", mesure = "saut_mural", but = 25, gain = 220 },
	{ id = "grappin", texte = "Accroche ton grappin 40 fois", mesure = "grappin", but = 40, gain = 200 },
	{ id = "glisse", texte = "Fais 30 glissades", mesure = "glisse", but = 30, gain = 200 },
	{ id = "trampolines", texte = "Rebondis 12 fois sur un trampoline", mesure = "trampoline", but = 12, gain = 200 },
	{ id = "parcours", texte = "Termine 3 parcours d'entraînement", mesure = "parcours", but = 3, gain = 220 },
	{ id = "enchainements", texte = "Réussis 5 enchaînements de 6 mouvements", mesure = "enchainements", but = 5, gain = 280 },
}

-- et toujours un défi de duel
local DEFIS_DUEL: { Defi } = {
	{ id = "duels", texte = "Joue 3 duels", mesure = "duels", but = 3, gain = 220 },
	{ id = "duels_gagnes", texte = "Gagne 2 duels", mesure = "duels_gagnes", but = 2, gain = 300 },
	{ id = "manches", texte = "Gagne 12 manches de duel", mesure = "manches", but = 12, gain = 280 },
	{ id = "deux", texte = "Gagne un 2V2", mesure = "gagnes_2V2", but = 1, gain = 250 },
	{ id = "parfaites", texte = "Gagne 2 manches sans être touché", mesure = "manches_parfaites", but = 2, gain = 300 },
	{ id = "folie", texte = "Gagne la Folie du jour", mesure = "gagnes_Folie", but = 1, gain = 250 },
	{ id = "coupe", texte = "Gagne 2 tours de la Coupe", mesure = "tours_coupe", but = 2, gain = 280 },
}

-- 📅 LE DÉFI DE LA SEMAINE : le même pour tout le monde, du lundi au dimanche (UTC). Il donne un coffre.
Economie.COFFRE_SEMAINE = "Forge"
local DEFIS_SEMAINE: { Defi } = {
	{ id = "sem_gagnes", texte = "Gagne 12 duels cette semaine", mesure = "duels_gagnes", but = 12, gain = 0 },
	{ id = "sem_elims", texte = "Élimine 100 adversaires cette semaine", mesure = "elims", but = 100, gain = 0 },
	{ id = "sem_manches", texte = "Gagne 60 manches cette semaine", mesure = "manches", but = 60, gain = 0 },
	{ id = "sem_tetes", texte = "30 éliminations dans la tête", mesure = "tetes", but = 30, gain = 0 },
	{ id = "sem_duels", texte = "Joue 18 duels cette semaine", mesure = "duels", but = 18, gain = 0 },
	{ id = "sem_air", texte = "40 éliminations sans toucher le sol", mesure = "elims_air", but = 40, gain = 0 },
}

-- (le 1er janvier 1970 était un jeudi)
function Economie.semaine(jour: number): number
	return (jour + 3) // 7
end

function Economie.defiSemaine(semaine: number): Defi
	return DEFIS_SEMAINE[semaine % #DEFIS_SEMAINE + 1]
end

-- Les premiers jours d'un nouveau joueur (statistique « premier_jour ») : des défis qu'il réussit en jouant normalement
Economie.JOURS_FACILES = 3
local DEFIS_DEBUT: { Defi } = {
	{ id = "deb_glisse", texte = "Fais 8 glissades", mesure = "glisse", but = 8, gain = 100 },
	{ id = "deb_duels", texte = "Joue 2 duels", mesure = "duels", but = 2, gain = 150 },
	{ id = "deb_elims", texte = "Élimine 5 adversaires", mesure = "elims", but = 5, gain = 150 },
}

function Economie.defis(jour: number, premierJour: number?): { Defi }
	if premierJour and jour - premierJour < Economie.JOURS_FACILES then
		return table.clone(DEFIS_DEBUT)
	end
	local alea = Random.new(jour * 104729 + 5)
	local liste: { Defi } = {}
	table.insert(liste, DEFIS_MOUVEMENT[alea:NextInteger(1, #DEFIS_MOUVEMENT)])
	table.insert(liste, DEFIS_DUEL[alea:NextInteger(1, #DEFIS_DUEL)])
	table.insert(liste, DEFIS[alea:NextInteger(1, #DEFIS)])
	return liste
end

return Economie
