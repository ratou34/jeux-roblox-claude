-- 💎 Vérifie la boutique, les coffres et la sauvegarde :  lune run tests/economie.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local magasin = {}
local function demarrer(studio)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = magasin, studio
	F.demarrerServeur() F.connecter() F.avancer(2)
	return F
end
local F = demarrer(false)
local RS = F.service("ReplicatedStorage")
local E = F.requerirServeur(RS.Shared.Economie)
-- les chances
for _, c in E.coffres() do
	local somme = 0
	for _, v in c.chances do somme += v end
	verifier(math.abs(somme - 100) < 1e-6, `{c.nom} : les chances font {somme} %`)
	local n, compte = 40000, {}
	for _ = 1, n do local o = E.tirer(c, false, math.random) assert(not o.saison, "un objet de saison dans un coffre") compte[o.rarete] = (compte[o.rarete] or 0) + 1 end
	local bon, texte = true, ""
	for r, v in c.chances do
		local vu = (compte[r] or 0) / n * 100
		if math.abs(vu - v) > 1 then bon = false end
		texte ..= string.format(" %s %.1f/%.1f", r, vu, v)
	end
	verifier(bon, `{c.nom} : 40 000 tirages =` .. texte)
	for _ = 1, 300 do assert(E.rarete(E.tirer(c, true, math.random).rarete).ordre >= 4, "garantie non respectée") end
end
local ids = {}
for _, o in E.objets() do assert(not ids[o.id], "objet en double " .. o.id) ids[o.id] = true end
-- le jour change la sélection et les défis
local vues, defis = {}, {}
for j = 1, 60 do
	local choix = E.selection(j)
	assert(#choix == 6, #choix .. " objets")
	local dedans = {}
	for _, o in choix do assert(not dedans[o.id], "objet en double") dedans[o.id] = true assert(not o.saison, "un objet de saison en vente") vues[o.id] = true end
	local d = E.defis(j) assert(#d == 3) assert(d[1].id ~= d[2].id and d[2].id ~= d[3].id and d[1].id ~= d[3].id) for _, x in d do defis[x.id] = true end
end
local nv, nd = 0, 0 for _ in vues do nv += 1 end for _ in defis do nd += 1 end
verifier(nv > 40 and nd >= 6, `60 jours : {nv} objets différents dans la sélection, {nd} défis différents`)
-- niveaux
local avant = 0
for xp = 0, 60000, 37 do local n, dans, pour = E.niveau(xp) assert(n >= avant and dans >= 0 and dans < pour, "niveau") avant = n end
verifier(true, `les niveaux montent toujours (niveau {avant} à 60 000 XP)`)
-- un vrai joueur, hors Studio : 600 éclats et un coffre
local J = F.joueur
verifier(J:GetAttribute("Eclats") == 600, `nouveau joueur : {J:GetAttribute("Eclats")} éclats`)
local rep = nil
local function demande(F2, ...) local a = { ... } rep = nil F2.requerirClient(F2.client.ProfilLocal) local P = F2.requerirClient(F2.client.ProfilLocal)
	coroutine.wrap(function() rep = P.demander(table.unpack(a)) end)() F2.avancer(0.4) return rep or {} end
verifier(demande(F, "equiper", "Pulsar", "Infernal").ok == false, "équiper sans posséder : refusé")
verifier(demande(F, "acheterCoffre", "Arene", -5).ok ~= nil and J:GetAttribute("Eclats") >= 0, "quantité négative : pas de triche")
verifier(demande(F, "acheterCoffre", "Arene", 0 / 0) ~= nil and J:GetAttribute("Eclats") >= 0, "quantité NaN : pas de triche")
verifier(demande(F, "ouvrir", "Rituel").ok == false, "ouvrir un coffre qu'on n'a pas : refusé")
local r = demande(F, "ouvrir", "Arene")
verifier(r.ok == true and E.objet(r.objet) ~= nil, `coffre ouvert : {r.objet}`)
local P = F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true))
local d = P.donnees(J)
P.gagner(J, 40000, "test")
local max = 0
for _ = 1, 25 do
	demande(F, "acheterCoffre", "Arene", 1)
	local x = demande(F, "ouvrir", "Arene")
	max = math.max(max, d.garantie.Arene or 0)
	assert(x.ok, x.message)
end
local G = E.coffre("Arene").garantie
verifier(max < G, `garantie : jamais plus de {max} coffres sans Légendaire`)
d.garantie.Arene = G - 1
demande(F, "acheterCoffre", "Arene", 1)
local x = demande(F, "ouvrir", "Arene")
verifier(x.garanti and E.rarete(E.objet(x.objet).rarete).ordre >= 4 and d.garantie.Arene == 0, `le {G}e coffre donne {x.objet}`)
d.eclats += 1000000
local riche = d.eclats
for _, o in E.objets() do if not d.objets[o.id] then assert(demande(F, "acheter", o.id).ok ~= true and not d.objets[o.id], o.id .. " acheté en Éclats") break end end
verifier(demande(F, "acheter", "skin:Pulsar:Infernal").ok ~= true and not d.objets["skin:Pulsar:Infernal"] and d.eclats == riche, "même riche, un skin ne s'achète pas en Éclats")
d.eclats -= 1000000
d.objets["skin:Pulsar:Infernal"] = true demande(F, "equiper", "Pulsar", "Infernal")
demande(F, "reglages", { sensibilite = 1.7, viseur = "Cercle", pirate = {}, fov = 1e9 })
verifier(d.reglages.pirate == nil and d.reglages.fov ~= 1e9, "réglages : seules les bonnes valeurs passent")
P.noterDuel(J, { mode = "1V1", carte = "Sas", victoire = true, pour = 5, contre = 2, trophees = 16, date = os.time(), bots = true })
local eclats, nb = d.eclats, 0 for _ in d.objets do nb += 1 end
-- le joueur part, puis revient
J.Parent = nil F.signalDe(F.service("Players"), "PlayerRemoving"):tirer(J) F.avancer(1)
verifier(next(magasin) ~= nil, "profil sauvegardé en partant")
local F2 = demarrer(false)
local d2 = F2.requerirServeur(F2.service("ServerScriptService"):FindFirstChild("Profil", true)).donnees(F2.joueur)
local nb2 = 0 for _ in d2.objets do nb2 += 1 end
verifier(d2.eclats == eclats and nb2 == nb and F2.joueur:GetAttribute("Skin_Pulsar") == "Infernal", `au retour : {d2.eclats} éclats, {nb2} objets, skin équipé`)
verifier(#d2.historique == 1 and d2.historique[1].carte == "Sas" and d2.historique[1].contre == 2, "l'historique des duels revient")
local R2 = F2.requerirClient(F2.client.Reglages)
verifier(R2.valeurs.sensibilite == 1.7 and R2.valeurs.viseur == "Cercle", "les réglages reviennent aussi")
-- changement de serveur rapide : l'ancien serveur n'écrase pas les gains du nouveau
do
	local cle = next(magasin)
	verifier(magasin[cle].serveur ~= nil, "le profil est tenu par le serveur en cours")
	local F4 = Faux.creer(process.args[1]) F4.magasin, F4.studio = magasin, false
	F4.demarrerServeur() F4.connecter() F4.avancer(1)
	local P2, P4 = F2.requerirServeur(F2.service("ServerScriptService"):FindFirstChild("Profil", true)), F4.requerirServeur(F4.service("ServerScriptService"):FindFirstChild("Profil", true))
	verifier(P4.donnees(F4.joueur) == nil, "le nouveau serveur attend que l'ancien ait sauvé")
	P2.gagner(F2.joueur, 777, "dernier gain")
	F2.pannes = 2 -- le DataStore refuse deux fois : on insiste
	F2.joueur.Parent = nil F2.signalDe(F2.service("Players"), "PlayerRemoving"):tirer(F2.joueur) F2.avancer(5)
	F4.avancer(4)
	local d4 = P4.donnees(F4.joueur)
	verifier(d4 ~= nil and d4.eclats >= eclats + 777, `le dernier gain est arrivé malgré deux pannes ({d4 and d4.eclats})`)
	-- un serveur qui avait perdu la main ne réécrit rien
	magasin[cle].serveur = "un autre" magasin[cle].eclats = 123456
	P4.gagner(F4.joueur, 5, "trop tard") coroutine.wrap(F4.fermeture)() F4.avancer(2)
	verifier(magasin[cle].eclats == 123456, "un profil repris ailleurs n'est pas écrasé")
	magasin[cle].serveur = nil magasin[cle].eclats = d4.eclats
	for i, e in F4.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
-- l'ancien skin Démoniaque devient Infernal Wrath chez ceux qui l'avaient
F2.joueur.Parent = nil F2.signalDe(F2.service("Players"), "PlayerRemoving"):tirer(F2.joueur) F2.avancer(1)
for _, brut in magasin do
	if type(brut) == "table" and brut.objets then
		brut.historique = nil -- une sauvegarde d'avant l'historique
		brut.objets["skin:Pulsar:Infernal"] = nil brut.objets["skin:Pulsar:Demon"] = true brut.equipe.Pulsar = "Demon"
	end
end
local F3 = demarrer(false)
verifier(F3.joueur:GetAttribute("Skin_Pulsar") == "Infernal", `ancien Démoniaque échangé : {F3.joueur:GetAttribute("Skin_Pulsar")}`)
for _, x in { F, F2, F3 } do for i, e in x.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
