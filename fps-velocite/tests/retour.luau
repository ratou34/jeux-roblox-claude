-- 👋 Revenir le lendemain : la forge (choisir un skin, l'attendre, le prendre), l'écran du retour, le cadeau du jour, les défis des premiers jours.
--   [TACTILE=1 ECRAN=667x375] lune run tests/retour.luau build/Hookshot.rbxlx <début du nom des fichiers d'écrans, ou -> [lendemain | habitue | sortir | seul]
-- (quatre parties indépendantes, à lancer en même temps pour aller plus vite)
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local JOUR, H = 86400, 3600
local MATIN = 1766400000 -- l'heure de départ du faux Roblox
local fichiers = 0
local seule = process.args[3]
local function partie(nom) return seule == nil or seule == nom end
local images = if process.args[2] ~= "-" then process.args[2] else nil

-- arrive dans le jeu `temps` secondes après le premier jour, avec ce que la sauvegarde contient
local function arriver(magasin, temps)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.temps = magasin, false, temps
	F.demarrerServeur() F.connecter() F.avancer(3)
	local J, RS = F.joueur, F.service("ReplicatedStorage")
	local serveur = F.service("ServerScriptService").Serveur
	local P, Combat, Co = F.requerirServeur(serveur.Profil), F.requerirServeur(serveur.Combat), F.requerirServeur(RS.Shared.Combattants)
	local x = { F = F, J = J, RS = RS, P = P, E = F.requerirServeur(RS.Shared.Economie), d = function() return P.donnees(J) end, ecran = J.PlayerGui.RetourHookshot }
	fichiers += 1
	local photo, ecrire = require("./photo")(F, if images then `{images}_{seule or "tout"}{fichiers}.json` else nil)
	x.photo = photo
	function x.demander(...) return F.demander(RS.Remotes.Boutique, ...) end
	function x.pret() J:SetAttribute("Charge", true) F.avancer(1.5) end
	function x.vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
	local function config() local id = J:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
	local function attendre(f, s) local t = F.horloge while not f() and F.horloge - t < s do F.avancer(0.1) end end
	function x.duel()
		F.dire(J, RS.Remotes.Duel, "chercher", "1V1") attendre(config, 20)
		local c = config()
		while c.Parent and c:GetAttribute("Etat") ~= "Fin" do
			attendre(function() return c:GetAttribute("Etat") == "EnCours" end, 30)
			if c:GetAttribute("Etat") ~= "EnCours" then break end
			F.avancer(0.6)
			for _, b in Co.bots() do if b:GetAttribute("Duel") == c.Name then Combat.infliger(b, 500, J, "Pulsar") end end
			attendre(function() return c:GetAttribute("Etat") ~= "EnCours" end, 5)
		end
		attendre(function() return J.PlayerGui.ResultatDuel.Enabled end, 20) F.avancer(1.5)
	end
	-- s'en va : tout est écrit
	function x.partir()
		F.avancer(125, 1 / 4) ecrire()
		for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
		return F.magasin
	end
	return x
end

if partie("lendemain") then
print("Le premier jour")
local a = arriver({}, 0)
a.pret()
a.F.cliquer("VOIR LE MENU") a.F.avancer(1)
verifier(not a.J.PlayerGui.MenuHookshot.Racine:FindFirstChild("Forge", true).Visible, "avant d'avoir joué, on ne parle pas de la forge")
verifier(not a.demander("forger", "skin:Pulsar:Carbone").ok, "le serveur refuse aussi")
verifier(not a.ecran.Enabled, "l'écran du retour ne dérange pas un nouveau joueur")
a.duel()
local fin = a.J.PlayerGui.ResultatDuel.Racine.Forge
verifier(not fin.Visible, "à la fin de son premier duel : l'écran court, sans la forge")
a.F.cliquer("MENU") a.F.avancer(1)
verifier(a.J.PlayerGui.MenuHookshot.Racine:FindFirstChild("Forge", true).Visible, "… mais elle l'attend au menu")
a.duel()
verifier(fin.Visible, "à la fin du deuxième : la forge")
a.photo("fin_choix")
local choix = a.E.choixForge(a.d().stats, a.d().objets)
verifier(#choix >= 3 and choix[1].rarete == "Rare" and choix[1].arme == "Pulsar", `il choisit parmi {choix[1].nom}, {choix[2].nom}, {choix[3].nom}`)
for _, o in a.E.objets() do
	if o.rarete ~= "Rare" and o.type == "skin" or o.type ~= "skin" then
		if a.demander("forger", o.id).ok then verifier(false, `refuse {o.id}`) end
	end
end
verifier(a.d().commande.auto == true and a.d().commande.objet == choix[1].id, "aucun autre objet n'est accepté ; en attendant, la forge a commencé le premier toute seule")
for _, n in { 0 / 0, true, {}, "", "rien" } do if a.demander("forger", n).ok then verifier(false, "demande bizarre acceptée") end end
a.F.cliquer(choix[2].nom) a.F.avancer(1)
verifier(a.d().commande.objet == choix[2].id, `un clic : {choix[2].nom} est commandé`)
verifier(a.vu("Prêt dans"), "on lit dans combien de temps il est prêt")
a.photo("fin_attente")
verifier(not a.demander("forger", choix[1].id).ok, "une seule commande à la fois")
verifier(not a.demander("prendreForge").ok, "impossible de le prendre en avance")
a.F.cliquer("MENU") a.F.avancer(5)
a.photo("menu_attente")
a.F.cliquer("La forge travaille") a.F.avancer(1)
a.J.PlayerGui.MenuHookshot.Racine:FindFirstChild("Forge", true)
local pret = a.d().commande.pret
verifier(pret >= MATIN + 6 * H and pret // JOUR == MATIN // JOUR + 1, string.format("prêt le lendemain (dans %.0f h)", (pret - MATIN) / H))
local defis = a.E.defis(a.E.jour(MATIN), a.d().stats.premier_jour)
verifier(#defis == 3 and defis[2].mesure == "duels", "ses défis du premier jour sont faciles")
local magasin = a.partir()

print("Le lendemain")
local b = arriver(magasin, JOUR)
verifier(b.d().commande.objet == choix[2].id, "la commande est bien sauvegardée")
b.pret()
verifier(b.ecran.Enabled and b.vu("TE REVOILÀ !"), "l'écran du retour s'ouvre tout seul")
b.photo("retour")
verifier(b.vu("Cadeau du jour 2"), "le cadeau du deuxième jour, même s'il n'a pas pris le premier")
local avant, coffres = b.d().eclats, b.d().coffres.Prisme or 0
b.F.cliquer("TOUT PRENDRE") b.F.avancer(1.5)
verifier(b.d().objets[choix[2].id] == true and b.d().equipe.Pulsar == choix[2].cle, "le skin est à lui, et déjà sur son arme")
verifier(b.d().eclats == avant + 200 and b.d().coffres.Prisme == coffres + 1, "et le cadeau : 200 Éclats et un coffre prisme")
verifier(b.vu("IL EST À TOI !") and b.vu("OUVRIR MON COFFRE"), "on le lui montre, et il peut ouvrir son coffre")
b.photo("pris")
verifier(not b.demander("prendreForge").ok and not b.demander("cadeau").ok, "rien ne se prend deux fois")
b.F.cliquer("CONTINUER") b.F.avancer(1)
verifier(b.vu("CHOISIS TON SKIN") and b.vu("joué 5 jours"), "la suite : un skin Épique, en jouant 5 jours")
b.photo("choix2")
local epiques = b.E.choixForge(b.d().stats, b.d().objets)
verifier(epiques[1].rarete == "Épique", `parmi {epiques[1].nom}, {epiques[2].nom}, {epiques[3].nom}`)
b.F.cliquer(epiques[1].nom) b.F.avancer(1)
verifier(b.vu("LA FORGE TRAVAILLE") and b.vu("Jours joués : 0 / 5"), "commandé")
b.photo("attente2")
b.F.cliquer("JOUER EN 1V1") b.F.avancer(0.5)
verifier(not b.ecran.Enabled, "l'écran se ferme et la recherche part")
b.F.dire(b.J, b.RS.Remotes.Duel, "annuler") b.F.avancer(0.5)
b.duel()
verifier(b.d().commande.jours == 1, "il a joué : un jour de plus")
b.F.cliquer("MENU") b.F.avancer(5) b.duel()
verifier(b.d().commande.jours == 1, "… un seul par jour")
b.F.cliquer("MENU") b.F.avancer(5)
verifier(not b.ecran.Enabled, "l'écran du retour ne revient pas dans la même journée")
b.photo("menu_jour2")
local revient = 0
for _, e in b.F.analyses do if e[1] == "compte" and e[2] == "Revient, jours après" then revient += 1 end end
verifier(revient == 1, "les Analyses savent qu'il est revenu")
b.partir()
end

if partie("lendemain") then
print("Les sept cadeaux")
for _, droit in { true, false } do -- a-t-il droit aux coffres vendus en Robux ?
	local a = arriver({}, 0)
	local d = a.d()
	d.stats.duels, d.stats.debuts, d.stats.elims, d.stats.premier_jour, d.cadeauSerie = 6, 3, 60, 1, 7 a.P.envoyer(a.J) -- (sa semaine est finie : il repart au premier cadeau)
	a.pret() a.F.avancer(3)
	a.J:SetAttribute("HasardPaye", droit) a.F.avancer(0.2)
	verifier(a.F.requerirServeur(a.RS.Shared.VentesRobux).hasard(a.J) == droit, if droit then "un joueur qui a droit aux coffres payants" else "un joueur protégé (son pays ou son âge)")
	local recus = {}
	for i = 1, 7 do
		d.cadeauJour = 0
		local avant = table.clone(d.coffres)
		local r = a.demander("cadeau") a.F.avancer(0.5)
		if not r.ok then verifier(false, `cadeau {i} : {r.message}`) end
		local recu = "-"
		for nom, n in d.coffres do if n > (avant[nom] or 0) then recu = nom end end
		if r.objet ~= (if recu == "-" then nil else recu) then verifier(false, `cadeau {i} : le serveur annonce {r.objet}`) end
		table.insert(recus, recu)
	end
	local lu = table.concat(recus, " ")
	verifier(lu == (if droit then "- Prisme - - - - Astral" else "- Arene - - - - Rituel"), "ses coffres, du jour 1 au jour 7 : " .. lu)
	local ouvre = a.demander("ouvrir", recus[7]) a.F.avancer(0.5)
	verifier(ouvre.ok == true, "il peut ouvrir celui du septième jour")
	a.partir()
end
end

if partie("seul") then
print("Il ne choisit rien")
local a = arriver({}, 0)
a.pret() a.F.cliquer("VOIR LE MENU") a.F.avancer(1)
a.duel()
local prevu = a.E.objet(a.d().commande.objet)
verifier(prevu ~= nil and prevu.rarete == "Rare" and a.vu("Demain") and a.vu(prevu.nom) and a.vu("Ton skin gratuit t'attendra"), `dès la fin de son premier duel, on lui montre son skin de demain ({prevu and prevu.nom})`)
a.photo("fin1")
a.F.cliquer("MENU") a.F.avancer(5)
verifier(a.vu("À toi demain, gratuit") and a.vu("CHANGER"), "au menu aussi, et il peut en choisir un autre")
a.photo("menu")
verifier(not a.demander("prendreForge").ok, "impossible de le prendre en avance")
local b = arriver(a.partir(), JOUR)
b.pret()
verifier(b.ecran.Enabled and b.vu(prevu.nom), "le lendemain, il l'attend")
verifier(not b.demander("forger", "skin:Pulsar:Toxique").ok, "prêt : trop tard pour changer")
b.F.cliquer("TOUT PRENDRE") b.F.avancer(1.5)
verifier(b.d().objets[prevu.id] == true and b.d().stats.forge == 1 and b.d().commande.objet == nil, "il est à lui")
b.F.cliquer("CONTINUER") b.F.avancer(1)
verifier(b.vu("joué 5 jours"), "le suivant, il le choisit")
b.F.cliquer("PLUS TARD") b.duel()
verifier(b.d().commande.objet == nil, "… la forge ne commence toute seule que la première fois")
b.partir()
end

if partie("habitue") then
print("Il rate deux jours")
local a = arriver({}, JOUR)
do
	local d = a.d()
	d.stats.duels, d.stats.forge, d.stats.elims_Pulsar, d.stats.premier_jour = 4, 1, 8, a.E.jour(MATIN)
	d.cadeauSerie, d.cadeauJour = 2, a.E.jour(MATIN + JOUR)
	d.commande = { objet = a.E.choixForge(d.stats, d.objets)[1].id, jours = 1, but = 5, dernier = a.E.jour(MATIN + JOUR) }
end
local epiques = a.E.choixForge(a.d().stats, a.d().objets)
local magasin = a.partir()
local c = arriver(magasin, 4 * JOUR)
c.pret()
verifier(c.ecran.Enabled and c.vu("Cadeau du jour 3"), "il reprend au cadeau n° 3 : rien de perdu")
c.photo("retour_cadeau")
c.F.cliquer("PRENDRE") c.F.avancer(1)
verifier(c.vu("Jours joués : 1 / 5"), "la forge aussi l'a attendu")
c.photo("attente3")
c.F.cliquer("MENU") c.F.avancer(0.5)
c.d().commande.jours = 4 c.duel()
verifier(c.d().commande.jours == 5, "cinquième jour joué")
c.photo("fin_prete")
verifier(c.vu("Il est prêt ! Passe au menu"), "l'écran de fin le dit")
c.F.cliquer("MENU") c.F.avancer(5)
verifier(c.ecran.Enabled and c.vu("TON SKIN EST PRÊT"), "prêt : on le lui dit tout de suite")
c.photo("prete")
-- il l'a trouvé dans un coffre entre-temps
c.d().objets[epiques[1].id] = true
local e0 = c.d().eclats
c.F.cliquer("PRENDRE") c.F.avancer(1)
verifier(c.d().eclats > e0 and c.vu("Tu l'avais déjà"), "il l'avait déjà : des Éclats à la place")
c.F.cliquer("CONTINUER") c.F.avancer(1)
verifier(c.vu("joué 8 jours"), "le suivant demande 8 jours")
c.F.cliquer("PLUS TARD") c.F.avancer(0.5)
verifier(not c.ecran.Enabled, "« plus tard » ferme")
magasin = c.partir()

print("Une ancienne sauvegarde")
do
	local cle, garde = nil, nil
	local function chercher(t) for k, v in t do if type(v) == "table" then if v.eclats and v.stats then garde = v else chercher(v) end end end end
	chercher(magasin)
	verifier(garde ~= nil, "sauvegarde trouvée")
	garde.commande, garde.stats.premier_jour, garde.stats.forge, garde.stats.revenu, garde.cadeauSerie = nil, nil, nil, nil, 5
	garde.cadeauJour = c.E.jour(MATIN) + 2
	local d = arriver(magasin, 6 * JOUR)
	d.pret()
	verifier(d.ecran.Enabled and d.vu("Cadeau du jour 6"), "un habitué garde sa série")
	d.F.cliquer("PRENDRE") d.F.avancer(1)
	verifier(d.vu("CHOISIS TON SKIN") and d.vu("il est à toi demain"), "et la forge lui est ouverte")
	local r = d.demander("forger", "skin:Pulsar:Carbone")
	d.F.avancer(0.5)
	-- (une commande abîmée ou un objet disparu ne bloque pas le profil)
	d.d().commande = { objet = "skin:Pulsar:Disparu", pret = 1 }
	magasin = d.partir()
	local e = arriver(magasin, 7 * JOUR)
	e.pret()
	verifier(e.d().commande.objet == nil, "une commande dont le skin n'existe plus est oubliée")
	e.partir()
end

end

if partie("sortir") then
print("Sortir d'un duel fini")
do
	local g = arriver({}, 0)
	g.pret() g.F.cliquer("VOIR LE MENU") g.F.avancer(1)
	for _, bouton in { "DUEL SUIVANT", "OUVRIR MON COFFRE", "MENU" } do
		g.duel()
		local encore = g.J:GetAttribute("Duel")
		verifier(encore ~= nil, "l'écran de fin est là, l'arène pas encore rangée")
		local vide, t, resultat = 0, g.F.horloge, g.J.PlayerGui.ResultatDuel
		g.F.cliquer(bouton)
		while g.J:GetAttribute("Duel") == encore and g.F.horloge - t < 8 do
			g.F.avancer(1 / 60, 1 / 60)
			if g.J:GetAttribute("Duel") == encore and not resultat.Enabled then vide += 1 end
		end
		g.F.avancer(0.3)
		verifier(g.F.horloge - t < 1.2 and vide == 0, string.format("%s : sorti en %.1f s, sans revoir l'arène vide", bouton, g.F.horloge - t - 0.3))
		verifier(not resultat.Enabled, "l'écran de fin est fermé")
		if bouton == "OUVRIR MON COFFRE" then
			g.F.avancer(12) verifier(g.vu("DUEL SUIVANT") and g.vu("RETOUR"), "le coffre s'est ouvert, avec le duel suivant juste à côté")
			g.F.cliquer("RETOUR") g.F.avancer(0.5) verifier(g.vu("Coffre d'arène"), "RETOUR : les coffres")
		end
	end
	g.partir()
end

print("Les rappels par notification")
do
	local f = arriver({}, 0)
	verifier(f.RS:GetAttribute("Rappels") == false, "éteints tant que rien n'est réglé")
	f.partir()
end
end
print(if rate == 0 then "\n✅ TOUT EST BON" else `\n❌ {rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
