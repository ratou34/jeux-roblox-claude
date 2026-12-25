--!strict
-- ⚔️ LES DUELS, CÔTÉ JOUEUR : chercher un adversaire, défier quelqu'un, abandonner.
-- L'accueil et l'écran de duel s'en servent tous les deux ; le serveur (server/Duels.luau) décide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Reseau)

local joueur = Players.LocalPlayer

local DuelLocal = {
	recherche = nil :: string?, -- le mode cherché en ce moment (« 1V1 », « 2V2 »)
	depuis = 0, -- depuis quand (os.clock)
	arene = nil :: string?, -- l'arène voulue (nil : au hasard)
	arme = nil :: string?, -- l'arme imposée voulue (nil : toutes les armes)
	voyage = "", -- adversaire trouvé sur un autre serveur : "arrivee" (il vient) ou "depart" (on y va)
	dernier = "1V1", -- le dernier mode joué, pour REJOUER
	regarde = nil :: Player?, -- celui dont on a voulu regarder le duel (Regarder.client.luau)
	defiLance = nil :: Player?, -- … et celui qu'on a défié pour après
}

local ecouteurs: { () -> () } = {}
function DuelLocal.surChangement(f: () -> ())
	table.insert(ecouteurs, f)
end
local function prevenir()
	for _, f in ecouteurs do
		task.spawn(f)
	end
end

function DuelLocal.enDuel(): boolean
	return joueur:GetAttribute("Duel") ~= nil
end

-- Adversaire trouvé, on part chez lui : trop tard pour annuler ou changer d'avis (si le voyage rate, le serveur nous le dit)
function DuelLocal.enRoute(): boolean
	return DuelLocal.recherche ~= nil and DuelLocal.voyage == "depart"
end

-- Le duel est fini : on demande à sortir de l'arène tout de suite, et on attend d'être dehors (jamais longtemps)
function DuelLocal.sortir(duree: number)
	if DuelLocal.enDuel() then
		Remotes.Duel:FireServer("sortir")
	end
	local fin = os.clock() + duree
	while DuelLocal.enDuel() and os.clock() < fin do
		task.wait()
	end
end

function DuelLocal.chercher(mode: string)
	if DuelLocal.enRoute() then
		return
	end
	DuelLocal.recherche, DuelLocal.dernier, DuelLocal.depuis, DuelLocal.voyage = mode, mode, os.clock(), ""
	prevenir()
	DuelLocal.sortir(8)
	if DuelLocal.recherche == mode then
		Remotes.Duel:FireServer("chercher", mode, DuelLocal.arene, DuelLocal.arme)
	end
end

-- Le tout premier duel : contre un bot facile, sans attendre personne
function DuelLocal.premier()
	if DuelLocal.enRoute() then
		return
	end
	DuelLocal.recherche, DuelLocal.dernier, DuelLocal.depuis, DuelLocal.voyage = "1V1", "1V1", os.clock(), ""
	prevenir()
	Remotes.Duel:FireServer("premier")
end

-- La Coupe : la commencer, ou jouer le tour suivant
function DuelLocal.coupe(mode: string)
	if DuelLocal.enRoute() then
		return
	end
	DuelLocal.recherche, DuelLocal.dernier = nil, mode
	prevenir()
	DuelLocal.sortir(8)
	Remotes.Duel:FireServer("coupe", mode)
end

-- Le tour qui attend le joueur, s'il a une Coupe en cours dans ce mode
function DuelLocal.tourCoupe(mode: string): number?
	local t = joueur:GetAttribute("Coupe")
	return if typeof(t) == "number" and joueur:GetAttribute("CoupeMode") == mode then t else nil
end

function DuelLocal.annuler()
	if DuelLocal.enRoute() then
		return
	end
	DuelLocal.recherche = nil
	Remotes.Duel:FireServer("annuler")
	prevenir()
end

function DuelLocal.choisirArene(id: string?)
	DuelLocal.arene = id
	if DuelLocal.recherche then
		Remotes.Duel:FireServer("chercher", DuelLocal.recherche, id, DuelLocal.arme)
	end
	prevenir()
end

function DuelLocal.choisirArme(nom: string?)
	DuelLocal.arme = nom
	if DuelLocal.recherche then
		Remotes.Duel:FireServer("chercher", DuelLocal.recherche, DuelLocal.arene, nom)
	end
	prevenir()
end

function DuelLocal.defier(cible: Player, mode: string)
	DuelLocal.dernier = mode
	Remotes.Duel:FireServer("defier", cible, mode, DuelLocal.arene, DuelLocal.arme)
end

-- Regarder le duel de quelqu'un, depuis le menu (nil : on arrête)
function DuelLocal.regarder(cible: Player?)
	DuelLocal.regarde = cible
	DuelLocal.defiLance = nil
	Remotes.Duel:FireServer("regarder", cible)
end

function DuelLocal.abandonner()
	Remotes.Duel:FireServer("quitter")
end

Remotes.Duel.OnClientEvent:Connect(function(quoi: any, mode: any)
	if quoi == "file" and mode ~= DuelLocal.recherche then
		if DuelLocal.recherche == nil then
			DuelLocal.depuis = os.clock() -- (on vient d'arriver d'un autre serveur : la recherche continue)
		end
		DuelLocal.recherche = if typeof(mode) == "string" then mode else nil
		DuelLocal.voyage = ""
		prevenir()
	elseif quoi == "voyage" then
		DuelLocal.voyage = tostring(mode)
		prevenir()
	end
end)
joueur:GetAttributeChangedSignal("Coupe"):Connect(prevenir)
joueur:GetAttributeChangedSignal("Duel"):Connect(function()
	if DuelLocal.enDuel() then
		DuelLocal.recherche = nil -- trouvé !
	end
	prevenir()
end)

return DuelLocal
