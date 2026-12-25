-- 🌍 Deux serveurs dans le même test : leurs joueurs se cherchent, se trouvent et jouent ensemble.
--   lune run tests/rencontres.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local memoire = {}
local function serveur(id, o)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.memoire, F.serveurId = {}, if o and o.studio then true else false, memoire, id
	F.donnees[F.service("Players").Parent].extra.JobId = id
	F.demarrerServeur() F.connecter()
	table.clear(F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).DUEL.DEBUTS) -- (des duels normaux : un débutant ne cherche personne)
	return F
end
local function ensemble(liste, duree, arret)
	for _ = 1, math.ceil(duree / 0.2) do
		for _, F in liste do F.avancer(0.2) end
		if arret and arret() then return true end
	end
	return false
end
local function chercher(F, j, mode) F.dire(j, F.service("ReplicatedStorage").Remotes.Duel, "chercher", mode) end
local function duel(F, j) local id = j:GetAttribute("Duel") return id and F.service("ReplicatedStorage").Duels:FindFirstChild(id) end
-- Roblox emmène vraiment les joueurs : ils quittent l'un et entrent dans l'autre
local function emmener(de, vers, v)
	local arrives = {}
	vers.entrees = vers.entrees or {}
	for _, j in v.joueurs do
		local nom = `{j.Name}_{de.serveurId}`
		vers.entrees[nom] = { SourcePlaceId = v.lieu, TeleportData = v.donnees }
		de.retirerJoueur(j)
		local a = vers.ajouterJoueur(nom)
		vers.dire(a, vers.service("ReplicatedStorage").Remotes.Profil)
		table.insert(arrives, a)
	end
	return arrives
end
local function fin(liste) for _, F in liste do for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end for _, a in F.avertis do if string.find(a, "Recherche") or string.find(a, "Téléport") then print("   (averti) " .. a) end end end end

do -- 1. un 1V1 entre deux serveurs
	memoire = {}
	local A, B = serveur("A"), serveur("B")
	ensemble({ A, B }, 3)
	chercher(A, A.joueur, "1V1") ensemble({ A, B }, 2)
	chercher(B, B.joueur, "1V1")
	ensemble({ A, B }, 9, function() return B.voyages ~= nil or A.voyages ~= nil end)
	verifier(B.voyages ~= nil and A.voyages == nil, "le dernier arrivé part chez celui qui attend depuis plus longtemps")
	local v = B.voyages and B.voyages[1]
	verifier(v and v.serveur == "A" and v.donnees.duel == "1V1", "vers le bon serveur, pour le bon mode")
	-- il est déjà en train de partir : plus moyen d'annuler ni de changer de mode, et l'accueil le dit
	local function vu(t) return table.concat(B.textes(), "|"):find(t, 1, true) ~= nil end
	local Local = B.requerirClient(B.client.DuelLocal)
	verifier(vu("on te téléporte") and vu("On y va !") and not vu("Annuler"), "pendant le voyage : « On y va ! » au lieu de « Annuler »")
	Local.annuler() Local.chercher("2V2") B.avancer(0.3)
	verifier(Local.recherche == "1V1" and vu("on te téléporte"), "un clic de trop ne change rien")
	ensemble({ A, B }, 9)
	verifier(duel(A, A.joueur) == nil, "l'hôte attend son invité au lieu de prendre un bot")
	local a = emmener(B, A, v)[1]
	ensemble({ A }, 6, function() return duel(A, a) ~= nil end)
	local d = duel(A, a)
	verifier(d ~= nil and d == duel(A, A.joueur) and d:GetAttribute("ContreJoueurs") == true, "ils jouent l'un contre l'autre")
	ensemble({ A }, 5)
	verifier(next(memoire["Duels_1V1"] or {}) == nil, "plus personne n'attend : les fiches sont effacées")
	fin({ A, B })
end
do -- 2. personne ailleurs : des bots, sans attendre trop
	memoire = {}
	local A = serveur("A") A.avancer(3)
	chercher(A, A.joueur, "1V1")
	local t = A.horloge
	ensemble({ A }, 20, function() return duel(A, A.joueur) ~= nil end)
	verifier(duel(A, A.joueur) ~= nil and A.horloge - t < 13, string.format("personne nulle part : un bot après %.1f s", A.horloge - t))
	verifier((A.requetes or 0) < 25, `{A.requetes} requêtes seulement`)
	local avant = A.requetes ensemble({ A }, 20)
	verifier(A.requetes - avant <= 2, "en duel, plus aucune recherche")
	fin({ A })
end
do -- 3. la téléportation refusée : retour dans la file, puis un bot
	memoire = {}
	local A, B = serveur("A"), serveur("B")
	ensemble({ A, B }, 3)
	B.voyagePanne = true
	chercher(A, A.joueur, "1V1") ensemble({ A, B }, 2) chercher(B, B.joueur, "1V1")
	verifier(ensemble({ A, B }, 25, function() return duel(B, B.joueur) ~= nil end), "téléportation refusée : il joue quand même, sur place")
	verifier(ensemble({ A, B }, 40, function() return duel(A, A.joueur) ~= nil end), "et l'hôte finit par prendre un bot")
	fin({ A, B })
end
do -- 4. un 2V2 : deux ici, deux là-bas
	memoire = {}
	local A, B = serveur("A"), serveur("B")
	ensemble({ A, B }, 3)
	local a2, b2 = A.ajouterJoueur("AmiA"), B.ajouterJoueur("AmiB")
	ensemble({ A, B }, 2)
	chercher(A, A.joueur, "2V2") chercher(A, a2, "2V2") ensemble({ A, B }, 1)
	chercher(B, B.joueur, "2V2") chercher(B, b2, "2V2")
	ensemble({ A, B }, 9, function() return B.voyages ~= nil end)
	local v = B.voyages and B.voyages[1]
	verifier(v ~= nil and #v.joueurs == 2, "les deux partent ensemble")
	if v then
		local arrives = emmener(B, A, v)
		ensemble({ A }, 8, function() return duel(A, a2) ~= nil end)
		local d = duel(A, a2)
		verifier(d ~= nil and d == duel(A, arrives[1]) and d == duel(A, arrives[2]) and d == duel(A, A.joueur), "un 2V2 avec quatre vrais joueurs")
	end
	fin({ A, B })
end
do -- 5. l'invité ne vient jamais ; et la liste partagée en panne
	memoire = {}
	local A, B = serveur("A"), serveur("B")
	ensemble({ A, B }, 3)
	chercher(A, A.joueur, "1V1") ensemble({ A, B }, 2) chercher(B, B.joueur, "1V1")
	ensemble({ A, B }, 9, function() return B.voyages ~= nil end)
	verifier(ensemble({ A }, 45, function() return duel(A, A.joueur) ~= nil end), "l'invité ne vient jamais : un bot le remplace")
	memoire = {}
	local C = serveur("C") C.memoirePanne = true C.avancer(3)
	chercher(C, C.joueur, "1V1")
	verifier(ensemble({ C }, 15, function() return duel(C, C.joueur) ~= nil end), "liste partagée en panne : un bot, comme avant")
	fin({ A })
	-- dans Studio : rien de tout ça
	local S = serveur("", { studio = true }) S.avancer(3)
	chercher(S, S.joueur, "1V1") S.avancer(6)
	verifier(S.requetes == nil and duel(S, S.joueur) ~= nil, "dans Studio : aucune requête, le bot arrive tout de suite")
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
