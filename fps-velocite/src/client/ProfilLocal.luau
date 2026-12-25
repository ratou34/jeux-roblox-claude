--!strict
-- 👤 LE PROFIL, CÔTÉ JOUEUR : une copie de ce que le serveur sait (objets, coffres, stats…)
-- et les demandes à la boutique. Le serveur vérifie et décide toujours.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Economie = require(ReplicatedStorage.Shared.Economie)
local PassSaison = require(ReplicatedStorage.Shared.PassSaison)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Saisons = require(ReplicatedStorage.Shared.Saisons)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local Reglages = require(script.Parent.Reglages)

local joueur = Players.LocalPlayer

export type Donnees = {
	objets: { [string]: boolean },
	coffres: { [string]: number },
	equipe: { [string]: string },
	stats: { [string]: number },
	garantie: { [string]: number },
	cadeauDispo: boolean,
	cadeauSerie: number,
	commande: { [string]: any }, -- ce que la forge prépare (voir ForgeLocal.luau)
	defis: { [string]: number },
	defisPris: { [string]: boolean },
	reglages: { [string]: any },
	historique: { Economie.DuelJoue },
	bons: { [string]: number }, -- objets déjà payés qui restent à choisir, par rareté
	passes: { [string]: boolean }, -- packs déjà reçus (VentesRobux.PACKS)
	pass: PassSaison.Etat, -- le pass de saison
	sauvegarde: boolean,
	finSaison: Saisons.Fin?, -- la saison précédente vient de se terminer (voir Saison.client.luau)
}
export type Reponse = { ok: boolean, message: string?, objet: string?, doublon: number?, garanti: boolean?, combien: number? }

local ProfilLocal = {}

ProfilLocal.donnees = {
	objets = {}, coffres = {}, equipe = {}, stats = {}, garantie = {},
	cadeauDispo = false, cadeauSerie = 0, commande = {}, defis = {}, defisPris = {}, reglages = {}, historique = {}, bons = {}, passes = {}, pass = {}, sauvegarde = false,
} :: Donnees
ProfilLocal.recu = false
ProfilLocal.recuA = 0 -- quand la dernière copie est arrivée (os.clock)

local ecouteurs: { () -> () } = {}
function ProfilLocal.surChangement(f: () -> ())
	table.insert(ecouteurs, f)
end
local function prevenir()
	for _, f in ecouteurs do
		task.spawn(f)
	end
end

-- Demande au serveur. Attend la réponse (à appeler depuis un bouton).
function ProfilLocal.demander(action: string, a: any?, b: any?): Reponse
	local ok, reponse = pcall(function()
		return Remotes.Boutique:InvokeServer(action, a, b)
	end)
	if not ok or typeof(reponse) ~= "table" then
		return { ok = false, message = "Le serveur ne répond pas, réessaie." }
	end
	return reponse
end

--------------------------------------------------------------------------------
-- Réglages gardés dans le profil
--------------------------------------------------------------------------------

local jetonReglages = 0
local chargementReglages = false

local function appliquerReglages(garde: { [string]: any })
	chargementReglages = true
	for cle, defaut in Reglages.valeurs :: any do
		local v = garde[cle]
		if v ~= nil and typeof(v) == typeof(defaut) and v ~= defaut then
			Reglages.changer(cle, v)
		end
	end
	chargementReglages = false
end
Reglages.surChangement(function()
	if chargementReglages or not ProfilLocal.recu then
		return
	end
	-- on attend que le joueur ait fini de bouger le curseur avant d'envoyer
	jetonReglages += 1
	local jeton = jetonReglages
	task.delay(1.2, function()
		if jeton == jetonReglages then
			ProfilLocal.demander("reglages", table.clone(Reglages.valeurs :: any))
		end
	end)
end)

--------------------------------------------------------------------------------

Remotes.Profil.OnClientEvent:Connect(function(brut: any)
	if typeof(brut) ~= "table" then
		return
	end
	for cle, defaut in ProfilLocal.donnees :: any do
		if typeof(brut[cle]) == typeof(defaut) then
			(ProfilLocal.donnees :: any)[cle] = brut[cle]
		end
	end
	ProfilLocal.recuA = os.clock()
	ProfilLocal.donnees.finSaison = if typeof(brut.finSaison) == "table" then brut.finSaison else nil
	if not ProfilLocal.recu then
		appliquerReglages(ProfilLocal.donnees.reglages)
		ProfilLocal.recu = true
	end
	prevenir()
end)
joueur:GetAttributeChangedSignal("Eclats"):Connect(prevenir)
joueur:GetAttributeChangedSignal("VIP"):Connect(prevenir)

function ProfilLocal.eclats(): number
	local n = joueur:GetAttribute("Eclats")
	return if typeof(n) == "number" then n else 0
end

-- Ses trois premiers duels ont chacun un cadeau (même compte que server/Profil.debuts) : celui du prochain duel fini, ou nil
function ProfilLocal.cadeauDebut(): string?
	local d = ProfilLocal.donnees
	if not ProfilLocal.recu then
		return nil
	end
	local cadeau = Economie.DEBUTS[(d.stats.debuts or math.min(d.stats.duels or 0, #Economie.DEBUTS)) + 1]
	if not cadeau then
		return nil
	end
	local coffre = Economie.coffre(cadeau.coffre or "")
	return if coffre then coffre.nom else `+{cadeau.eclats} {Economie.SYMBOLE}`
end

function ProfilLocal.niveau(): (number, number, number)
	local n, dans, pour = joueur:GetAttribute("Niveau"), joueur:GetAttribute("XpDans"), joueur:GetAttribute("XpPour")
	return if typeof(n) == "number" then n else 1, if typeof(dans) == "number" then dans else 0, if typeof(pour) == "number" then pour else 200
end

function ProfilLocal.possede(id: string): boolean
	return ProfilLocal.donnees.objets[id] == true
end

function ProfilLocal.coffres(id: string): number
	return ProfilLocal.donnees.coffres[id] or 0
end

function ProfilLocal.totalCoffres(): number
	local n = 0
	for _, c in ProfilLocal.donnees.coffres do
		n += c
	end
	return n
end

-- Un objet réservé (pass, VIP) ne se montre que s'il peut s'obtenir, ou s'il est déjà à lui
function ProfilLocal.montrable(ob: Economie.Objet): boolean
	return ob.exclusif == nil or ProfilLocal.possede(ob.id) or VentesRobux.visible(if ob.exclusif == "vip" then "VIP" else VentesRobux.PASS_SAISON)
end

function ProfilLocal.aPack(pack: VentesRobux.Pack): boolean
	return ProfilLocal.donnees.passes[pack.cle] == true or (pack.vip == true and joueur:GetAttribute("VIP") == true)
end

-- L'emplacement où se range un objet (l'arme, ou le genre de cosmétique)
function ProfilLocal.emplacement(o: Economie.Objet): string
	return o.arme or o.type
end

function ProfilLocal.equipe(emplacement: string): string
	if Armes.liste[emplacement] then
		return tostring(joueur:GetAttribute("Skin_" .. emplacement) or "Standard")
	end
	return tostring(joueur:GetAttribute("Cosmetique_" .. emplacement) or "")
end

-- Le vrai prix en Robux (Roblox peut l'adapter au pays du joueur). Attend la réponse la première fois.
local prixRobux: { [number]: number } = {}
local demandes: { [number]: boolean } = {} -- une seule question à la fois par produit
function ProfilLocal.prixRobux(produit: number, genre: Enum.InfoType): number?
	if demandes[produit] then
		repeat
			task.wait(0.1)
		until not demandes[produit]
		return prixRobux[produit]
	end
	if not prixRobux[produit] then
		demandes[produit] = true
		local ok, info = pcall(function(): any
			return MarketplaceService:GetProductInfoAsync(produit, genre)
		end)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			prixRobux[produit] = info.PriceInRobux
		end
		demandes[produit] = nil
	end
	return prixRobux[produit]
end

-- Écrit un prix en Robux sur un bouton, dès qu'il est connu
function ProfilLocal.ecrirePrix(cle: string, ecrire: (string) -> ())
	local produit = VentesRobux.produit(cle)
	if not produit then
		ecrire("À CRÉER") -- (seulement dans Studio : le produit n'existe pas encore)
		return
	end
	local connu = prixRobux[produit]
	if connu then
		ecrire(`{VentesRobux.SIGNE} {connu}`)
		return
	end
	ecrire(VentesRobux.SIGNE)
	task.spawn(function()
		local prix = ProfilLocal.prixRobux(produit, if VentesRobux.pack(cle) then Enum.InfoType.GamePass else Enum.InfoType.Product)
		if prix then
			ecrire(`{VentesRobux.SIGNE} {prix}`)
		end
	end)
end

-- L'interface est prête : on demande le profil
task.spawn(function()
	while not ProfilLocal.recu do
		Remotes.Profil:FireServer()
		task.wait(1.5)
	end
end)

return ProfilLocal
