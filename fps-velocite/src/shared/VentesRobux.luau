--!strict
-- 💎 CE QUI PEUT S'ACHETER EN ROBUX : des coffres et des skins à l'unité. Jamais un avantage en combat.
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

-- Le numéro du produit d'une rareté (« Rare »…) ou d'un coffre (« Prisme »…)
function Ventes.produit(cle: string): number?
	local n = R.OBJETS[cle] or R.COFFRES[cle]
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
	end
	return nil
end

function Ventes.visible(cle: string): boolean
	return Ventes.produit(cle) ~= nil or RunService:IsStudio()
end

-- Les objets de saison se gagnent : ils ne se vendent pas
function Ventes.vendable(o: Economie.Objet): boolean
	return not o.saison and Ventes.visible(o.rarete)
end

-- Ce joueur a-t-il le droit d'acheter et d'ouvrir des coffres en Robux ? (décidé par le serveur)
function Ventes.hasard(joueur: Player): boolean
	return joueur:GetAttribute("HasardPaye") == true
end

function Ventes.coffreVisible(joueur: Player, c: Economie.Coffre): boolean
	return not c.robux or (Ventes.visible(c.id) and Ventes.hasard(joueur))
end

return Ventes
