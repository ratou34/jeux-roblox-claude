--!strict
-- 💎 LES ACHATS EN ROBUX, CÔTÉ SERVEUR (ce qui se vend : shared/VentesRobux.luau)
-- Roblox encaisse, puis nous donne un reçu. On livre l'objet, on SAUVEGARDE, et seulement après on dit à Roblox
-- que c'est livré. Si la sauvegarde rate ou si le joueur est parti, Roblox représente le reçu plus tard ; son
-- numéro est gardé dans le profil : un achat n'est donc jamais perdu, ni livré deux fois.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Catalogue = require(ReplicatedStorage.Shared.VentesRobux)
local Profil = require(script.Parent.Profil)

local Ventes = {}

-- payé, mais le reçu n'est pas encore arrivé : on ne change pas l'objet voulu pendant ce temps
local payes: { [Player]: { [string]: number } } = {}
local ATTENTE_RECU = 90

local function annoncer(joueur: Player, texte: string)
	Remotes.Gain:FireClient(joueur, "achat", texte, 0)
end

-- Donne ce qui a été payé. Si le skin voulu n'est plus à donner (reçu entre-temps dans un coffre…), le joueur
-- reçoit un bon : il choisira un autre objet de la même rareté.
local function donner(joueur: Player, d: Profil.Donnees, cle: string)
	local coffre = Economie.coffre(cle)
	if coffre then
		d.coffres[cle] = (d.coffres[cle] or 0) + 1
		annoncer(joueur, `{coffre.nom} : il t'attend dans les coffres`)
		return
	end
	local o = Economie.objet(d.voulus[cle])
	d.voulus[cle] = nil
	if o and o.rarete == cle and Catalogue.vendable(o) and not d.objets[o.id] then
		d.objets[o.id] = true
		annoncer(joueur, `{o.nom} est à toi !`)
	else
		d.bons[cle] = (d.bons[cle] or 0) + 1
		annoncer(joueur, `Choisis ton objet {cle} dans l'arsenal : il est déjà payé`)
	end
end

local function recevoir(info: any): Enum.ProductPurchaseDecision
	local plusTard = Enum.ProductPurchaseDecision.NotProcessedYet
	local cle = Catalogue.cle(info.ProductId)
	local joueur = Players:GetPlayerByUserId(info.PlayerId)
	if not cle then
		warn(`[Hookshot] Produit inconnu : {info.ProductId}. Son numéro manque dans Config.ROBUX.`)
		return plusTard
	elseif not joueur then
		return plusTard
	end
	local fin = os.clock() + 20
	while joueur.Parent and not Profil.donnees(joueur) and os.clock() < fin do
		task.wait(0.25)
	end
	local livre = Profil.livrer(joueur, tostring(info.PurchaseId), function(d)
		donner(joueur, d, cle)
	end)
	if payes[joueur] then
		payes[joueur][cle] = nil
	end
	return if livre then Enum.ProductPurchaseDecision.PurchaseGranted else plusTard
end

--------------------------------------------------------------------------------
-- Qui a droit aux coffres en Robux ? Roblox le dit pour chaque joueur, selon son pays et son âge.
--------------------------------------------------------------------------------

local function verifierDroits(joueur: Player)
	if RunService:IsStudio() then
		joueur:SetAttribute("HasardPaye", true) -- pour voir et essayer les coffres
		return
	end
	for essai = 1, 4 do
		local ok, r = pcall(function(): any
			return PolicyService:GetPolicyInfoForPlayerAsync(joueur)
		end)
		if ok and typeof(r) == "table" then
			-- (dans le doute, non : un joueur protégé ne doit jamais voir ces coffres)
			joueur:SetAttribute("HasardPaye", r.ArePaidRandomItemsRestricted == false)
			return
		end
		task.wait(3 * essai)
		if not joueur.Parent then
			return
		end
	end
end

--------------------------------------------------------------------------------
-- Demandes du joueur, démarrage
--------------------------------------------------------------------------------

local function refus(message: string): Profil.Reponse
	return { ok = false, message = message }
end

function Ventes.demarrer()
	MarketplaceService.ProcessReceipt = recevoir

	local PAS_EN_VENTE = "Pas encore en vente : il manque le numéro du produit dans Config.ROBUX."
	local PAS_SAUVABLE = "Ton profil ne peut pas être sauvegardé en ce moment : on ne te fait rien payer."

	-- acheter un objet précis
	Profil.ajouterAction("robux", function(joueur, d, id)
		local o = Economie.objet(id)
		if not o or not Catalogue.vendable(o) then
			return refus("Cet objet ne s'achète pas en Robux.")
		elseif d.objets[o.id] then
			return refus("Tu l'as déjà.")
		end
		local produit = Catalogue.produit(o.rarete)
		if not produit then
			return refus(PAS_EN_VENTE)
		elseif not Profil.sauvable(joueur) then
			return refus(PAS_SAUVABLE)
		end
		local p = payes[joueur]
		if p and p[o.rarete] and os.clock() - p[o.rarete] < ATTENTE_RECU then
			return refus("Ton achat précédent arrive, attends un instant.")
		end
		d.voulus[o.rarete] = o.id
		MarketplaceService:PromptProductPurchase(joueur, produit)
		return { ok = true }
	end)
	Profil.ajouterAction("coffreRobux", function(joueur, d, id)
		local c = Economie.coffre(id)
		if not c or not c.robux or not Catalogue.coffreVisible(joueur, c) then
			return refus("Ce coffre n'est pas disponible.")
		elseif #Economie.lots(c, false, d.objets) == 0 then
			return refus("Tu as déjà tout ce qu'il contient.")
		end
		local produit = Catalogue.produit(c.id)
		if not produit then
			return refus(PAS_EN_VENTE)
		elseif not Profil.sauvable(joueur) then
			return refus(PAS_SAUVABLE)
		end
		MarketplaceService:PromptProductPurchase(joueur, produit)
		return { ok = true }
	end)
	-- utiliser un bon
	Profil.ajouterAction("bon", function(joueur, d, id)
		local o = Economie.objet(id)
		if not o or o.saison or (d.bons[o.rarete] or 0) < 1 then
			return refus("Tu n'as pas de bon pour cet objet.")
		elseif d.objets[o.id] then
			return refus("Tu l'as déjà.")
		end
		d.bons[o.rarete] -= 1
		d.objets[o.id] = true
		Profil.envoyer(joueur)
		return { ok = true, objet = o.id }
	end)

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(id: number, produit: number, achete: boolean)
		-- (cet événement ne livre rien : seul le reçu compte)
		local joueur = Players:GetPlayerByUserId(id)
		local cle = Catalogue.cle(produit)
		local d = if joueur then Profil.donnees(joueur) else nil
		if joueur and cle and d and achete and d.voulus[cle] then
			local p = payes[joueur] or {}
			payes[joueur] = p
			p[cle] = os.clock()
		end
	end)
	Players.PlayerAdded:Connect(verifierDroits)
	for _, j in Players:GetPlayers() do
		task.spawn(verifierDroits, j)
	end
	Players.PlayerRemoving:Connect(function(joueur: Player)
		payes[joueur] = nil
	end)
end

return Ventes
