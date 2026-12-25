-- 💎 Les achats en Robux : coffres, skins à l'unité, reçus présentés deux fois, sauvegarde en panne, pays interdits.
--   lune run tests/achats.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local magasin = {}
local PRODUITS = { Commun = 101, Rare = 102, ["Épique"] = 103, ["Légendaire"] = 104, Mythique = 105, Ultime = 106 }
local COFFRES = { Prisme = 201, Astral = 202 }
local function demarrer(o)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.hasardInterdit, F.politiquePanne = if o.sansMagasin then nil else magasin, o.studio == true, o.interdit, o.panne
	F.prixRobux = { [102] = 149, [106] = 1499, [201] = 39, [202] = 99 }
	local RS = F.service("ReplicatedStorage")
	if o.produits ~= "vrais" then
		for _, C in { F.requerirServeur(RS.Shared.Config), F.requerirClient(RS.Shared.Config) } do
			C.ROBUX.OBJETS, C.ROBUX.COFFRES = table.clone(PRODUITS), table.clone(COFFRES)
			if o.produits == false then
				for _, t in { C.ROBUX.OBJETS, C.ROBUX.COFFRES } do for k in t do t[k] = 0 end end
			end
		end
	end
	F.demarrerServeur() F.connecter() F.avancer(2)
	local P = F.requerirClient(F.client.ProfilLocal)
	local function demande(...)
		local a, rep = { ... }, nil
		coroutine.wrap(function() rep = P.demander(table.unpack(a)) end)() F.avancer(0.4) return rep or {}
	end
	local d = F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true)).donnees(F.joueur)
	return F, demande, d, F.requerirServeur(RS.Shared.Economie)
end
local function vu(F, t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local ID = "skin:Pulsar:Infernal"
do -- 1. la vente normale
	local F, demande, d, E = demarrer({})
	local J = F.joueur
	verifier(J:GetAttribute("HasardPaye") == true, "coffres permis pour ce joueur")
	verifier(demande("robux", ID).ok and #F.fenetres == 1 and F.fenetres[1][2] == 106, "le skin ouvre la bonne fenêtre d'achat")
	verifier(not d.objets[ID], "rien n'est donné avant le paiement")
	local rep = F.payer(J, 106, "recu-1") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and d.objets[ID] == true, "payé : le skin est livré")
	verifier(next(magasin) and select(2, next(magasin)).objets[ID] == true, "et déjà sauvegardé")
	rep = F.payer(J, 106, "recu-1") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and (d.bons.Ultime or 0) == 0, "le même reçu une 2e fois : rien de plus")
	verifier(demande("robux", ID).ok == false, "déjà possédé : on ne peut pas le repayer")
	-- payé sans objet choisi : un bon
	rep = F.payer(J, 106, "recu-2") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and d.bons.Ultime == 1, "objet inconnu : un bon Ultime")
	verifier(demande("bon", "skin:Pulsar:Carbone").ok == false, "le bon ne marche que pour sa rareté")
	verifier(demande("bon", "skin:Comete:Infernal").ok and d.objets["skin:Comete:Infernal"] and d.bons.Ultime == 0, "le bon donne l'objet choisi")
	verifier(demande("bon", "skin:Eventail:Infernal").ok == false, "un seul objet par bon")
	-- objets de saison
	local saison for _, o in E.objets() do if o.saison then saison = o end end
	verifier(demande("robux", saison.id).ok == false, "les objets de saison ne se vendent pas")
	verifier(demande("robux", "n'importe quoi").ok == false and demande("robux", 12).ok == false and demande("bon", {}).ok == false, "demandes bidon refusées")
	-- les coffres
	verifier(demande("acheterCoffre", "Astral", 5).ok == false, "un coffre en Robux ne s'achète pas en Éclats")
	verifier(demande("coffreRobux", "Arene").ok == false, "et l'inverse non plus")
	verifier(demande("coffreRobux", "Astral").ok and F.fenetres[#F.fenetres][2] == 202, "le coffre ouvre sa fenêtre d'achat")
	rep = F.payer(J, 202, "recu-3") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and d.coffres.Astral == 1, "le coffre est livré")
	local r = demande("ouvrir", "Astral")
	verifier(r.ok and r.doublon == nil and E.rarete(E.objet(r.objet).rarete).ordre >= 3, `ouvert : {r.objet}`)
	-- jamais de doublon, jusqu'au dernier objet
	d.coffres.Prisme = 1000
	local avant, n, eclats, doublons, pire, sans = J:GetAttribute("Eclats"), 0, 0, 0, 0, 0
	local G = E.coffre("Prisme").garantie
	while n < 1000 do
		local c = demande("ouvrir", "Prisme")
		if not c.ok then break end
		n += 1
		doublons += if c.doublon then 1 else 0
		if n <= 60 then
			sans = if E.rarete(E.objet(c.objet).rarete).ordre >= 4 then 0 else sans + 1
			pire = math.max(pire, sans)
		end
	end
	local reste = 0
	for _, o in E.objets() do if E.ordinaire(o) and o.rarete ~= "Commun" and not d.objets[o.id] then reste += 1 end end
	verifier(doublons == 0 and reste == 0 and J:GetAttribute("Eclats") == avant, `{n} coffres : zéro doublon, puis il ne reste rien`)
	verifier(pire < G, `garantie prisme : {pire} coffres de suite sans Légendaire au pire (limite {G})`)
	verifier(d.coffres.Prisme == 1000 - n and demande("coffreRobux", "Prisme").ok == false, "tout possédé : le coffre reste, et on ne peut plus en acheter")
	rep = F.payer(J, 999, "recu-4") F.avancer(1)
	verifier(rep() == "NotProcessedYet", "produit inconnu : Roblox garde le reçu")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
do -- 1 bis. la fiche d'un skin : son prix en Robux, et les coffres
	magasin = {}
	local F, _, d = demarrer({})
	F.cliquer("ARSENAL") F.avancer(1) F.cliquer("Infernal Wrath") F.avancer(0.5)
	verifier(vu(F, "Disponible aussi dans les coffres") and vu(F, "1499") and not vu(F, "ACHETER"), "arsenal : le prix en Robux, et aussi dans les coffres")
	F.cliquer("COFFRES") F.avancer(1)
	verifier(vu(F, "DÉTAILS"), "le petit bouton emmène aux coffres")
	F.cliquer("ARSENAL") F.avancer(1) F.cliquer("Infernal Wrath") F.avancer(0.5)
	local n = 0 for _, t in F.textes() do if string.find(t, "1499", 1, true) then n += 1 end end
	F.cliquer("1499", n) F.avancer(0.5) -- (le dernier : le bouton de la fiche, après les cartes)
	verifier(F.fenetres and F.fenetres[1][2] == 106 and d.voulus.Ultime == ID, "son prix ouvre la fenêtre d'achat de Roblox")
	F.payer(F.joueur, 106, "recu-b") F.avancer(1)
	verifier(d.objets[ID] == true and vu(F, "ÉQUIPER"), "payé : on peut l'équiper")
	-- un bon : il demande confirmation, et ne coûte rien
	d.bons.Mythique = 1 F.requerirServeur(F.service("ServerScriptService"):FindFirstChild("Profil", true)).envoyer(F.joueur) F.avancer(1)
	F.cliquer("ARSENAL") F.avancer(1) F.cliquer("Dragon") F.avancer(0.5)
	F.cliquer("MON BON") F.avancer(0.3)
	verifier(vu(F, "CONFIRMER") and d.bons.Mythique == 1, "un bon demande confirmation")
	F.cliquer("CONFIRMER") F.avancer(0.6)
	verifier(d.objets["skin:Pulsar:Dragon"] == true and (d.bons.Mythique or 0) == 0, "puis donne l'objet")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
do -- 2. la sauvegarde en panne
	magasin = {}
	local F, _, d = demarrer({})
	F.pannes = 50
	local rep = F.payer(F.joueur, 201, "recu-9") F.avancer(20)
	verifier(rep() == "NotProcessedYet", `sauvegarde en panne : pas livré officiellement ({rep()})`)
	F.pannes = 0
	rep = F.payer(F.joueur, 201, "recu-9") F.avancer(2)
	verifier(rep() == "PurchaseGranted" and d.coffres.Prisme == 1, "au 2e essai : livré, une seule fois")
	verifier(select(2, next(magasin)).coffres.Prisme == 1, "et sauvegardé")
end
do -- 3. joueur parti, puis un joueur qui n'a pas droit aux coffres
	magasin = {}
	local F, demande, d = demarrer({ interdit = true })
	verifier(F.joueur:GetAttribute("HasardPaye") == false, "joueur protégé : pas de coffres payants")
	verifier(demande("coffreRobux", "Prisme").ok == false and F.fenetres == nil, "achat refusé")
	d.coffres.Prisme = 1
	verifier(demande("ouvrir", "Prisme").ok == false and d.coffres.Prisme == 1, "ouverture refusée, le coffre est gardé")
	d.coffres.Prisme = nil
	F.cliquer("BOUTIQUE") F.avancer(1)
	verifier(not vu(F, "Coffre astral") and not vu(F, "COFFRES EN ROBUX"), "rien n'est affiché dans la boutique")
	verifier(demande("robux", ID).ok, "les skins à l'unité restent en vente")
	local rep = F.payer({ UserId = 77 }, 201, "recu-10") F.avancer(1)
	verifier(rep() == "NotProcessedYet", "joueur parti : le reçu attend")
	local F2 = demarrer({ panne = true }) F2.avancer(30)
	verifier(F2.joueur:GetAttribute("HasardPaye") ~= true, "Roblox ne répond pas : coffres cachés, par prudence")
end
do -- 4. rien n'est réglé : rien n'est en vente
	magasin = {}
	local F, demande = demarrer({ produits = false })
	F.cliquer("BOUTIQUE") F.avancer(1)
	verifier(not vu(F, "COFFRES EN ROBUX") and not vu(F, "À CRÉER"), "numéros à 0 : rien d'affiché")
	F.cliquer("ARSENAL") F.avancer(1) F.cliquer("Infernal Wrath") F.avancer(0.5)
	verifier(vu(F, "DISPONIBLE EN COFFRE") and not vu(F, "aussi dans les coffres"), "l'arsenal parle seulement des coffres")
	verifier(demande("robux", ID).ok == false and demande("coffreRobux", "Prisme").ok == false and F.fenetres == nil, "et rien ne s'achète")
end
do -- 5. dans Studio : visible, mais on ne peut pas payer
	local F, demande = demarrer({ produits = false, studio = true, sansMagasin = true })
	F.cliquer("BOUTIQUE") F.avancer(1)
	verifier(vu(F, "COFFRES EN ROBUX") and vu(F, "Coffre astral") and vu(F, "À CRÉER"), "Studio : on voit les coffres en Robux")
	verifier(demande("coffreRobux", "Prisme").ok == false and F.fenetres == nil, "mais l'achat explique qu'il manque le produit")
	verifier(demande("ouvrir", "Astral").ok, "et on peut ouvrir les trois offerts")
	F.cliquer("COFFRES") F.avancer(1)
	F.cliquer("DÉTAILS") F.avancer(0.5)
	verifier(vu(F, "Chance de chaque objet") and vu(F, "arrondies"), "la chance de chaque objet est affichée")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
do -- 6. les vrais numéros du jeu : chacun ouvre sa fenêtre et livre la bonne chose
	magasin = {}
	local F, demande, d, E = demarrer({ produits = "vrais" })
	local R, vus, n = F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).ROBUX, {}, 0
	local V = F.requerirServeur(F.service("ReplicatedStorage").Shared.VentesRobux)
	for _, rarete in E.ORDRE_RARETES do
		local id, produit = nil, R.OBJETS[rarete]
		for _, s in F.requerirServeur(F.service("ReplicatedStorage").Shared.Armes3D).skins do
			local o = E.objet(`skin:Pulsar:{s.id}`)
			if o and o.rarete == rarete and V.vendable(o) and not d.objets[o.id] then id = o.id break end
		end
		local ouvert = id and demande("robux", id).ok and F.fenetres[#F.fenetres][2] == produit
		local rep = F.payer(F.joueur, produit, "vrai-" .. rarete) F.avancer(1)
		verifier(ouvert and produit > 0 and not vus[produit] and rep() == "PurchaseGranted" and d.objets[id] == true, `{rarete} : le produit {produit} livre {id}`)
		vus[produit] = true n += 1
	end
	for _, coffre in { "Prisme", "Astral" } do
		local produit, avant = R.COFFRES[coffre], d.coffres[coffre] or 0
		local ouvert = demande("coffreRobux", coffre).ok and F.fenetres[#F.fenetres][2] == produit
		local rep = F.payer(F.joueur, produit, "vrai-" .. coffre) F.avancer(1)
		verifier(ouvert and produit > 0 and not vus[produit] and rep() == "PurchaseGranted" and d.coffres[coffre] == avant + 1, `{coffre} : le produit {produit} livre un coffre`)
		vus[produit] = true n += 1
	end
	verifier(n == 8, "les 8 produits sont en vente")
	-- le pass de saison, un vrai numéro lui aussi
	local ouvert = demande("passPremium").ok and F.fenetres[#F.fenetres][2] == R.PASS_SAISON
	local rep = F.payer(F.joueur, R.PASS_SAISON, "vrai-pass") F.avancer(1)
	verifier(ouvert and R.PASS_SAISON > 0 and not vus[R.PASS_SAISON] and rep() == "PurchaseGranted" and d.pass.premium == true, `Pass de saison : le produit {R.PASS_SAISON} ouvre la piste premium`)
	vus[R.PASS_SAISON] = true
	-- les quatre packs : des passes, achetés dans leur propre fenêtre
	F.passes = {}
	for _, pack in V.PACKS do
		local passe = R.PASSES[pack.cle]
		local ouvert = demande("pack", pack.cle).ok and F.fenetres[#F.fenetres][2] == passe
		F.acheterPasse(F.joueur, passe) F.avancer(2)
		local livre = if pack.vip then F.joueur:GetAttribute("VIP") == true else d.passes[pack.cle] == true
		for _, id in pack.contenu do livre = livre and (pack.vip == true or d.objets[id] == true) end
		verifier(ouvert and passe > 0 and not vus[passe] and livre, `{pack.cle} : le passe {passe} livre le pack`)
		vus[passe] = true
	end
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
