--!strict
-- 🎁 LES CODES CADEAUX : un mot à taper dans la boutique (donné dans une vidéo, par exemple). Chaque code sert une fois par joueur.
-- La liste reste sur le serveur : personne ne peut la lire en fouillant le jeu.
-- Pour en ajouter un : une ligne de plus ici, puis republier. `jusqua` (facultatif) : le dernier jour où il marche.

local Economie = require(game:GetService("ReplicatedStorage").Shared.Economie)
local Profil = require(script.Parent.Profil)

local Codes = {}

type Code = { eclats: number, coffre: string?, jusqua: { year: number, month: number, day: number }? }

Codes.liste = {
	HOOKSHOT = { eclats = 500 },
	GRAPPIN = { eclats = 0, coffre = "Arene" },
	BONNEANNEE = { eclats = 1000, jusqua = { year = 2027, month = 1, day = 7 } }, -- à donner en live ou en vidéo pour le Nouvel An
} :: { [string]: Code }

local ATTENTE = 1 -- secondes entre deux essais, pour qu'on ne puisse pas tous les deviner

local derniers: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

local function fini(code: Code): boolean
	local j = code.jusqua
	return j ~= nil and os.time() > os.time({ year = j.year, month = j.month, day = j.day, hour = 23, min = 59, sec = 59 })
end

local function utiliser(joueur: Player, d: Profil.Donnees, texte: any): Profil.Reponse
	if typeof(texte) ~= "string" or #texte > 40 then
		return { ok = false, message = "Ce code n'existe pas." }
	end
	local mot = string.gsub(string.upper(texte), "%s", "")
	local code = Codes.liste[mot]
	if not code then
		return { ok = false, message = "Ce code n'existe pas." }
	elseif d.stats["code_" .. mot] then
		return { ok = false, message = "Tu as déjà utilisé ce code." }
	elseif fini(code) then
		return { ok = false, message = "Ce code est terminé." }
	end
	d.stats["code_" .. mot] = 1 -- (d'abord : jamais deux fois)
	local coffre = Economie.coffre(code.coffre)
	if coffre then
		d.coffres[coffre.id] = (d.coffres[coffre.id] or 0) + 1
	end
	if code.eclats > 0 then
		Profil.gagner(joueur, code.eclats, "Code cadeau", 0)
	end
	Profil.envoyer(joueur)
	return { ok = true, message = if coffre and code.eclats > 0 then `+{code.eclats} {Economie.MONNAIE} et un {coffre.nom}` elseif coffre then `Code cadeau : {coffre.nom}` else `Code cadeau : +{code.eclats} {Economie.MONNAIE}` }
end

-- Un lien de partage peut contenir un code (« LaunchData », sur le site de Roblox) : il s'applique tout seul en arrivant
function Codes.duLien(joueur: Player, texte: any)
	local d = Profil.donnees(joueur)
	local r = if d then utiliser(joueur, d, texte) else nil
	if r and r.ok then
		Profil.notifier(joueur, "cadeau", r.message or "", 0)
	end
end

function Codes.demarrer()
	Profil.ajouterAction("code", function(joueur: Player, d, texte: any)
		local t = os.clock()
		if t - (derniers[joueur] or -ATTENTE) < ATTENTE then
			return { ok = false, message = "Doucement !" }
		end
		derniers[joueur] = t
		return utiliser(joueur, d, texte)
	end)
end

return Codes
