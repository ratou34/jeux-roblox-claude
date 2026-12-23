--!strict
-- 🏅 LE CLASSEMENT DES DUELS : on gagne des trophées en gagnant, on en perd un peu en perdant.
-- Contre des bots on gagne moins, et plus rien (ou presque) une fois bien classé.

local Rangs = {}

-- `cadeau` : donné une seule fois, la première fois qu'on atteint le rang (coffre : voir Economie.luau)
export type Cadeau = { eclats: number, coffre: string? }
export type Rang = { nom: string, mini: number, couleur: Color3, cadeau: Cadeau? }

local rgb = Color3.fromRGB

-- du premier au dernier rang
Rangs.liste = {
	{ nom = "Bronze", mini = 0, couleur = rgb(205, 138, 84) },
	{ nom = "Argent", mini = 120, couleur = rgb(196, 204, 214), cadeau = { eclats = 300 } },
	{ nom = "Or", mini = 300, couleur = rgb(255, 200, 70), cadeau = { eclats = 400, coffre = "Arene" } },
	{ nom = "Platine", mini = 540, couleur = rgb(90, 220, 205), cadeau = { eclats = 600, coffre = "Forge" } },
	{ nom = "Diamant", mini = 840, couleur = rgb(110, 170, 255), cadeau = { eclats = 800, coffre = "Forge" } },
	{ nom = "Maître", mini = 1200, couleur = rgb(200, 110, 255), cadeau = { eclats = 1200, coffre = "Rituel" } },
	{ nom = "Vélocité", mini = 1650, couleur = rgb(255, 80, 70), cadeau = { eclats = 2000, coffre = "Rituel" } },
} :: { Rang }

-- Le rang, son numéro, l'avancement vers le suivant (0 à 1), et les trophées du suivant (nil : au sommet)
function Rangs.de(trophees: number): (Rang, number, number, number?)
	local i = 1
	for k, r in Rangs.liste do
		if trophees >= r.mini then
			i = k
		end
	end
	local rang, suivant = Rangs.liste[i], Rangs.liste[i + 1]
	if not suivant then
		return rang, i, 1, nil
	end
	return rang, i, (trophees - rang.mini) / (suivant.mini - rang.mini), suivant.mini
end

-- Les rangs dont le cadeau n'a pas encore été donné, quand on a `trophees` ; `donne` : le dernier rang récompensé
function Rangs.aRecompenser(trophees: number, donne: number): { number }
	local _, rang = Rangs.de(trophees)
	local liste: { number } = {}
	for i = math.max(2, donne + 1), rang do
		if Rangs.liste[i].cadeau then
			table.insert(liste, i)
		end
	end
	return liste
end

-- Trophées gagnés (ou perdus) après un duel.
-- `ecart` : trophées des adversaires moins les nôtres ; `bots` : les adversaires étaient des bots.
function Rangs.variation(trophees: number, gagne: boolean, ecart: number, bots: boolean): number
	local _, rang = Rangs.de(trophees)
	local v: number
	if gagne then
		v = 28 + math.clamp(ecart / 25, -14, 14)
		if bots then
			v = math.max(3, 16 - (rang - 1) * 3)
		end
	else
		-- au début on ne perd presque rien : c'est fait pour s'amuser
		v = -math.clamp(4 + (rang - 1) * 4 - ecart / 40, 2, 30)
		if bots then
			v /= 2
		end
	end
	v = if v > 0 then math.floor(v + 0.5) else math.ceil(v - 0.5)
	return math.max(v, -trophees)
end

return Rangs
