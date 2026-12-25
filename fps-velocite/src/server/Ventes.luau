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
	if cle == Catalogue.PASS_SAISON then
		if d.pass.premium then
			d.pass.avance = true -- (deux reçus dans le même mois : le deuxième vaut pour la saison suivante)
			annoncer(joueur, "Ton pass premium de la saison prochaine est déjà payé")
		else
			d.pass.premium = true
			annoncer(joueur, "Le pass premium est à toi !")
		end
		return
	end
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
-- 📦 Les packs : des passes Roblox. Pas de reçu : on demande à Roblox si le joueur a le passe, à son arrivée et après un achat.
--------------------------------------------------------------------------------

type Possession = { achete: boolean, actif: boolean } -- actif : acheté, ou prêté le temps d'une partie (essai gratuit)
local function possession(joueur: Player, passe: number): Possession?
	for essai = 1, 4 do
		local ok, r = pcall(function(): any
			return (MarketplaceService :: any):GetPassOwnershipAsync(joueur, passe)
		end)
		if ok and typeof(r) == "table" then
			return { achete = r.Owned == true, actif = r.Active == true or r.Owned == true }
		end
		task.wait(2 * essai)
		if not joueur.Parent then
			return nil
		end
	end
	return nil
end

-- Un essai gratuit donne seulement les avantages VIP, qui s'arrêtent avec lui. Les objets d'un pack sont donnés pour
-- toujours : il faut que le passe soit vraiment acheté.
local function verifierPack(joueur: Player, pack: Catalogue.Pack)
	local passe = Catalogue.produit(pack.cle)
	local d = Profil.donnees(joueur)
	if not passe or not d or (d.passes[pack.cle] and not pack.vip) then
		return
	end
	local p = possession(joueur, passe)
	if not p or not joueur.Parent then
		return
	end
	if pack.vip then
		Profil.vip(joueur, p.actif)
		return
	end
	if p.achete and not d.passes[pack.cle] then
		Profil.livrer(joueur, "pack " .. pack.cle, function(donnees)
			if donnees.passes[pack.cle] then
				return -- (deux vérifications en même temps)
			end
			donnees.passes[pack.cle] = true -- (d'abord : jamais deux fois)
			for _, id in pack.contenu do
				local o = Economie.objet(id)
				if o and donnees.objets[id] then
					donnees.bons[o.rarete] = (donnees.bons[o.rarete] or 0) + 1
				elseif o then
					donnees.objets[id] = true
				end
			end
			annoncer(joueur, `{pack.nom} : c'est à toi !`)
		end)
	end
end

local function verifierPacks(joueur: Player)
	local fin = os.clock() + 60
	while joueur.Parent and not Profil.donnees(joueur) and os.clock() < fin do
		task.wait(0.5)
	end
	for _, pack in Catalogue.PACKS do
		if joueur.Parent then
			verifierPack(joueur, pack)
		end
	end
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
	-- le pass de saison premium
	Profil.ajouterAction("passPremium", function(joueur, d)
		local produit = Catalogue.produit(Catalogue.PASS_SAISON)
		if d.pass.premium then
			return refus("Tu l'as déjà.")
		elseif not produit then
			return refus(PAS_EN_VENTE)
		elseif not Profil.sauvable(joueur) then
			return refus(PAS_SAUVABLE)
		end
		MarketplaceService:PromptProductPurchase(joueur, produit)
		return { ok = true }
	end)
	-- un pack
	Profil.ajouterAction("pack", function(joueur, d, cle)
		local pack = Catalogue.pack(cle)
		if not pack then
			return refus("Ce pack n'existe pas.")
		elseif d.passes[pack.cle] or (pack.vip and joueur:GetAttribute("VIP")) then
			return refus("Tu l'as déjà.")
		end
		local passe = Catalogue.produit(pack.cle)
		if not passe then
			return refus(PAS_EN_VENTE)
		elseif not Profil.sauvable(joueur) then
			return refus(PAS_SAUVABLE)
		end
		MarketplaceService:PromptGamePassPurchase(joueur, passe)
		return { ok = true }
	end)
	-- utiliser un bon
	Profil.ajouterAction("bon", function(joueur, d, id)
		local o = Economie.objet(id)
		if not o or not Economie.ordinaire(o) or (d.bons[o.rarete] or 0) < 1 then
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
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur: Player, passe: number, achete: boolean)
		local pack = Catalogue.packDuPasse(passe)
		if pack and achete then
			verifierPack(joueur, pack) -- (« achete » est vrai aussi pour un essai gratuit : on redemande)
			-- Roblox peut mettre un moment à le savoir
			for _, attente in { 3, 10, 30 } do
				local d = Profil.donnees(joueur)
				if not d or d.passes[pack.cle] or joueur:GetAttribute("VIP") and pack.vip then
					break
				end
				task.wait(attente)
				verifierPack(joueur, pack)
			end
		end
	end)
	Players.PlayerAdded:Connect(verifierDroits)
	Players.PlayerAdded:Connect(verifierPacks)
	for _, j in Players:GetPlayers() do
		task.spawn(verifierDroits, j)
		task.spawn(verifierPacks, j)
	end
	-- le VIP se revérifie de temps en temps : un essai se termine, un achat peut être remboursé
	task.spawn(function()
		while true do
			task.wait(300)
			for _, j in Players:GetPlayers() do
				for _, pack in Catalogue.PACKS do
					if pack.vip then
						verifierPack(j, pack)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(joueur: Player)
		payes[joueur] = nil
	end)
end

return Ventes
