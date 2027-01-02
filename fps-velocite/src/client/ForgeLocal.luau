--!strict
-- 🔨 LA FORGE, CÔTÉ JOUEUR : où en est le skin qu'elle prépare, ce qu'on peut lui demander, et ce qui attend le joueur demain.
-- (les règles sont dans shared/Economie.luau, le serveur décide dans server/Profil.luau)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economie = require(ReplicatedStorage.Shared.Economie)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local ProfilLocal = require(script.Parent.ProfilLocal)

local ForgeLocal = {}

export type Etape = "rien" | "libre" | "travaille" | "prete"

ForgeLocal.CHOIX = 3 -- skins proposés à la fois
ForgeLocal.ouvrir = function() end -- l'écran de la forge (Retour.client.luau)
ForgeLocal.semaine = function(_pris: boolean?, _coffre: string?, _ensuite: (() -> ())?) end -- les sept cadeaux en grand (Retour.client.luau)

local function reste(): number?
	local r = ProfilLocal.donnees.commande.reste
	return if typeof(r) == "number" then math.max(0, r - (os.clock() - ProfilLocal.recuA)) else nil
end

-- Les skins qu'on peut lui demander
function ForgeLocal.choix(): { Economie.Objet }
	local d = ProfilLocal.donnees
	return table.move(Economie.choixForge(d.stats, d.objets), 1, ForgeLocal.CHOIX, 1, {})
end

function ForgeLocal.etat(): (Etape, Economie.Objet?)
	local c = ProfilLocal.donnees.commande
	local objet = Economie.objet(c.objet)
	if not ProfilLocal.recu then
		return "rien", nil
	elseif not objet then
		return if #ForgeLocal.choix() > 0 then "libre" else "rien", nil
	end
	local r = reste()
	local fini = if r then r <= 0 else (c.jours or 0) >= (c.but or 1)
	if c.auto and not fini then
		return "libre", nil -- (commencée toute seule : il peut encore choisir, voir ForgeLocal.prevu)
	end
	return if fini then "prete" else "travaille", objet
end

-- Le skin que la forge a commencé toute seule, tant qu'il n'a rien choisi
function ForgeLocal.prevu(): Economie.Objet?
	local c = ProfilLocal.donnees.commande
	return if c.auto and ForgeLocal.etat() == "libre" then Economie.objet(c.objet) else nil
end

-- « Prêt dans 8 h », « Jours joués : 2 / 5 »
function ForgeLocal.attente(): string
	local c, r = ProfilLocal.donnees.commande, reste()
	if not r then
		return `Jours joués : {c.jours or 0} / {c.but or 1}`
	elseif r >= 3600 then
		return `Prêt dans {math.ceil(r / 3600)} h`
	end
	return `Prêt dans {math.max(1, math.ceil(r / 60))} min`
end

-- Ce que coûte le prochain skin, en temps
function ForgeLocal.regle(): string
	local prevu = ForgeLocal.prevu()
	if prevu then
		return `Gratuit, à toi demain. Si tu ne choisis pas : {prevu.nom}.`
	end
	local etape = Economie.etapeForge(ProfilLocal.donnees.stats.forge or 0)
	return if etape.jours then `Gratuit : prêt quand tu auras joué {etape.jours} jours, pas forcément à la suite.` else "Gratuit : la forge le prépare, il est à toi demain."
end

-- Le cadeau de demain (celui d'aujourd'hui, s'il attend encore, passe d'abord)
function ForgeLocal.cadeauNumero(i: number): Economie.CadeauJour
	return Economie.cadeauJour(i, VentesRobux.hasard(Players.LocalPlayer))
end
function ForgeLocal.cadeau(decalage: number): (number, Economie.CadeauJour)
	local i = (ProfilLocal.donnees.cadeauSerie + decalage) % #Economie.CADEAUX + 1
	return i, ForgeLocal.cadeauNumero(i)
end
-- Où en est chaque jour de la semaine : "pris", "maintenant" (à prendre tout de suite), "demain" ou "plus tard"
function ForgeLocal.etatCadeau(i: number): string
	local d = ProfilLocal.donnees
	local total = #Economie.CADEAUX
	if d.cadeauDispo then
		local prochain = d.cadeauSerie % total + 1
		return if i < prochain then "pris" elseif i == prochain then "maintenant" else "plus tard"
	end
	return if i <= d.cadeauSerie then "pris" elseif i == d.cadeauSerie + 1 then "demain" else "plus tard"
end
function ForgeLocal.texteCadeau(cadeau: Economie.CadeauJour): string
	local coffre = Economie.coffre(cadeau.coffre)
	return `{cadeau.eclats} {Economie.SYMBOLE}` .. (if coffre then ` + {coffre.nom}` else "")
end

-- Une demande au serveur : on attend aussi que le profil à jour soit arrivé (les deux ne voyagent pas toujours ensemble)
function ForgeLocal.demander(action: string, a: any?): ProfilLocal.Reponse
	local avant = ProfilLocal.recuA
	local r = ProfilLocal.demander(action, a)
	local fin = os.clock() + 2
	while r.ok and ProfilLocal.recuA == avant and os.clock() < fin do
		task.wait()
	end
	return r
end

-- Demander un skin. Roblox peut alors proposer d'activer les notifications du jeu, si on sait lui en envoyer (server/Rappels.luau)
function ForgeLocal.commander(objet: Economie.Objet): ProfilLocal.Reponse
	local r = ForgeLocal.demander("forger", objet.id)
	if r.ok and ReplicatedStorage:GetAttribute("Rappels") == true and reste() then
		task.delay(1.5, function()
			pcall(function()
				local service = game:GetService("ExperienceNotificationService")
				if service:CanPromptOptInAsync() then
					service:PromptOptIn()
				end
			end)
		end)
	end
	return r
end

return ForgeLocal
