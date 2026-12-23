--!strict
-- 🗓️ LES SAISONS : une par mois. À la fin, un cadeau selon le meilleur rang atteint pendant la saison, puis
-- on repart avec la moitié de ses trophées. Le classement mondial recommence de zéro.
-- Les cadeaux de rang déjà reçus, les skins et les Éclats ne bougent jamais.

local Economie = require(script.Parent.Economie)
local Rangs = require(script.Parent.Rangs)

local Saisons = {}

Saisons.DUELS_MINI = 3 -- il faut avoir joué au moins ce nombre de duels pour recevoir le cadeau
local PREMIERE = 2026 * 12 + 12 -- décembre 2026 : saison 1

-- Ce que montre l'écran de fin de saison
export type Fin = { numero: number, meilleur: number, avant: number, apres: number, eclats: number, coffre: string?, objets: { string } }

-- un par rang, dans l'ordre de Rangs.liste
local CADEAUX: { Rangs.Cadeau } = {
	{ eclats = 100 },
	{ eclats = 200 },
	{ eclats = 350, coffre = "Arene" },
	{ eclats = 500, coffre = "Forge" },
	{ eclats = 750, coffre = "Forge" },
	{ eclats = 1000, coffre = "Rituel" },
	{ eclats = 1500, coffre = "Rituel" },
}

function Saisons.cadeau(trophees: number): Rangs.Cadeau
	local _, rang = Rangs.de(trophees)
	return CADEAUX[rang]
end

-- Les objets de saison changent d'une saison à l'autre : trois collections, à tour de rôle
local COLLECTIONS = 3
function Saisons.collection(numero: number): number
	return (numero - 1) % COLLECTIONS + 1
end

-- La prochaine saison (celle-ci comprise) où l'on peut gagner les objets de cette collection
function Saisons.prochaine(collection: number, numero: number): number
	return numero + (collection - Saisons.collection(numero)) % COLLECTIONS
end

-- Les objets réservés aux saisons (Economie.luau, `saison`) que ce record de trophées fait gagner à la fin de cette saison
function Saisons.objets(trophees: number, numero: number): { string }
	local _, rang = Rangs.de(trophees)
	local liste: { string } = {}
	for _, o in Economie.objets() do
		if o.saison and rang >= o.saison and o.collection == Saisons.collection(numero) then
			table.insert(liste, o.id)
		end
	end
	return liste
end

-- Le numéro de la saison à cette date (os.time), au calendrier universel : la même pour tout le monde
function Saisons.numero(temps: number): number
	local d = os.date("!*t", temps) :: any
	return math.max(1, d.year * 12 + d.month - PREMIERE + 1)
end

-- Combien de jours il reste, aujourd'hui compris
function Saisons.reste(temps: number): number
	local d = os.date("!*t", temps) :: any
	local jours = ({ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 })[d.month]
	if d.month == 2 and d.year % 4 == 0 and (d.year % 100 ~= 0 or d.year % 400 == 0) then
		jours = 29
	end
	return jours - d.day + 1
end

function Saisons.repart(trophees: number): number
	return trophees // 2
end

return Saisons
