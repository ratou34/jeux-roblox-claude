--!strict
-- 💎 CE QUI PEUT S'ACHETER EN ROBUX : des skins à l'unité, des packs, le pass de saison et des coffres. Jamais un avantage en combat.
-- Les numéros des produits se mettent dans Config.ROBUX. Un numéro à 0 : la vente n'existe pas (dans Studio, elle
-- s'affiche quand même pour voir à quoi ça ressemble, mais on ne peut pas payer).
--
-- Les coffres en Robux sont des « objets aléatoires payants » pour Roblox. Le jeu suit donc ses règles :
--   • la chance exacte de chaque objet est affichée avant l'achat, et change avec ce que le joueur possède ;
--   • on ne reçoit jamais un objet qu'on a déjà ;
--   • ils n'existent pas pour les joueurs qui n'y ont pas droit (PolicyService, voir server/Ventes.luau).
-- On ne vend pas d'Éclats : tous les coffres ordinaires deviendraient alors des coffres payants.

local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Economie = require(script.Parent.Economie)

local Ventes = {}

local R = Config.ROBUX
Ventes.SIGNE = utf8.char(0xE002) -- le symbole Robux de Roblox

Ventes.PASS_SAISON = "PassSaison"

-- 📦 LES PACKS : des « passes » Roblox, achetés une seule fois. Leur contenu est toujours affiché en entier avant l'achat, et
-- jamais tiré au sort. Un objet déjà possédé devient un bon : le joueur en choisit un autre de la même rareté.
export type Pack = { cle: string, nom: string, texte: string, contenu: { string }, vip: boolean?, couleur: Color3 }
Ventes.PACKS = {
	{ cle = "DEPART", nom = "Pack de départ", texte = "Tout pour bien commencer, à petit prix.", couleur = Color3.fromRGB(0, 200, 235),
		contenu = { "skin:Pulsar:Neon", "trainee:Neon", "elim:Pixels" } },
	{ cle = "VIP", nom = "VIP", texte = "Ton nom en or partout, et trois effets que personne d'autre ne peut avoir.", couleur = Color3.fromRGB(255, 200, 60), vip = true,
		contenu = { "trainee:VipHelice", "corde:VipEclair", "elim:VipFoudre" } },
	{ cle = "SAKURA", nom = "Collection Fleur de cerisier", texte = "Le skin Légendaire sur tes quatre armes.", couleur = Color3.fromRGB(255, 130, 175),
		contenu = { "skin:Pulsar:Sakura", "skin:Eventail:Sakura", "skin:Comete:Sakura", "skin:Aiguille:Sakura" } },
	{ cle = "PHOENIX", nom = "Collection Phoenix", texte = "Le skin Ultime sur tes quatre armes.", couleur = Color3.fromRGB(255, 110, 30),
		contenu = { "skin:Pulsar:Phoenix", "skin:Eventail:Phoenix", "skin:Comete:Phoenix", "skin:Aiguille:Phoenix" } },
} :: { Pack }

function Ventes.pack(cle: any): Pack?
	for _, p in Ventes.PACKS do
		if p.cle == cle then
			return p
		end
	end
	return nil
end

-- Le numéro du produit d'une rareté (« Rare »…), d'un coffre (« Prisme »…), du pass de saison, ou du passe d'un pack (« VIP »…)
function Ventes.produit(cle: string): number?
	local n = R.OBJETS[cle] or R.COFFRES[cle] or R.PASSES[cle] or (if cle == Ventes.PASS_SAISON then R.PASS_SAISON else nil)
	return if n and n > 0 then n else nil
end

-- À quoi correspond ce numéro de produit
function Ventes.cle(produit: number): string?
	if produit > 0 then
		for _, liste in { R.OBJETS, R.COFFRES } do
			for cle, n in liste do
				if n == produit then
					return cle
				end
			end
		end
		if produit == R.PASS_SAISON then
			return Ventes.PASS_SAISON
		end
	end
	return nil
end

-- À quel pack correspond ce numéro de passe (les passes et les produits ont chacun leurs numéros)
function Ventes.packDuPasse(passe: number): Pack?
	for cle, n in R.PASSES do
		if n > 0 and n == passe then
			return Ventes.pack(cle)
		end
	end
	return nil
end

function Ventes.visible(cle: string): boolean
	return Ventes.produit(cle) ~= nil or RunService:IsStudio()
end

-- Les objets de saison se gagnent, ceux du pass et des VIP vont avec : ils ne se vendent pas à l'unité
function Ventes.vendable(o: Economie.Objet): boolean
	return Economie.ordinaire(o) and Ventes.visible(o.rarete)
end

-- Ce joueur a-t-il le droit d'acheter et d'ouvrir des coffres en Robux ? (décidé par le serveur)
function Ventes.hasard(joueur: Player): boolean
	return joueur:GetAttribute("HasardPaye") == true
end

-- Un pack en vente qui contient cet objet
function Ventes.packAvec(id: string): Pack?
	for _, p in Ventes.PACKS do
		if Ventes.visible(p.cle) and table.find(p.contenu, id) then
			return p
		end
	end
	return nil
end

function Ventes.coffreVisible(joueur: Player, c: Economie.Coffre): boolean
	return not c.robux or (Ventes.visible(c.id) and Ventes.hasard(joueur))
end

return Ventes
