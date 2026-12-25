-- 🎫 Le pass de saison, l'heure dorée, les packs, le VIP et le parrainage : ce que le serveur donne, et jamais deux fois.
--   lune run tests/pass.luau build/Hookshot.rbxlx [catalogue | pass | saison | packs | parrain]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function partie(nom) if process.args[2] and process.args[2] ~= nom then return false end print(nom) return true end
local PASSES, PRODUIT = { DEPART = 301, VIP = 302, SAKURA = 303, PHOENIX = 304 }, 401
local MIDI = 1766400000 // 86400 * 86400 + 12 * 3600 - 1766400000 -- F.temps pour qu'il soit midi (heure universelle)
local FEVRIER = os.time({ year = 2027, month = 2, day = 3, hour = 12 }) - 1766400000

local function demarrer(magasin, temps, avant)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio, F.temps, F.passes = magasin, false, temps or MIDI, {}
	F.prixRobux = { [301] = 79, [302] = 199, [303] = 799, [304] = 1999, [401] = 249 }
	local RS = F.service("ReplicatedStorage")
	for _, C in { F.requerirServeur(RS.Shared.Config), F.requerirClient(RS.Shared.Config) } do
		C.ROBUX.PASSES, C.ROBUX.PASS_SAISON = table.clone(PASSES), PRODUIT
	end
	if avant then avant(F) end
	F.demarrerServeur() F.connecter() F.avancer(3)
	local serveur = F.service("ServerScriptService").Serveur
	local x = { F = F, J = F.joueur, RS = RS, P = F.requerirServeur(serveur.Profil), E = F.requerirServeur(RS.Shared.Economie), S = F.requerirServeur(RS.Shared.PassSaison), V = F.requerirServeur(RS.Shared.VentesRobux), serveur = serveur }
	function x.d() return x.P.donnees(x.J) end
	function x.demander(...) F.avancer(0.2) local r = F.demander(RS.Remotes.Boutique, ...) F.avancer(0.2) return r end
	function x.partir() F.avancer(125, 1 / 4) for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end return F.magasin end
	return x
end

if partie("catalogue") then
	local x = demarrer({})
	local E, S, V = x.E, x.S, x.V
	local bons, exclusifs, manque = 0, {}, 0
	for n = 2, 13 do
		local r = S.recompenses(n)
		for i, c in r.premium do
			if c.eclats or c.coffre or i > S.NIVEAUX or not (c.bon or c.objet) then bons += 1 end
			if c.objet then local o = E.objet(c.objet) if not o then manque += 1 elseif o.exclusif then exclusifs[o.id] = true end end
		end
		for _, c in r.gratuit do if c.objet and not (E.objet(c.objet) and E.ordinaire(E.objet(c.objet))) or c.coffre and (not E.coffre(c.coffre) or E.coffre(c.coffre).robux) then manque += 1 end end
	end
	verifier(bons == 0, "la piste premium (payée) ne contient jamais d'Éclats ni de coffre")
	verifier(manque == 0, "toutes les récompenses existent, sur douze saisons")
	local n = 0 for _ in exclusifs do n += 1 end
	verifier(n == 9, `{n} objets réservés au pass, trois par saison`)
	local dansCoffre, dansVente, dansPack = 0, 0, 0
	for _, c in E.coffres() do for _, g in { false, true } do for _, l in E.lots(c, g, {}) do for _, o in l.objets or {} do if o.exclusif then dansCoffre += 1 end end end end end
	for j = 20000, 20200 do for _, o in E.selection(j) do if o.exclusif then dansVente += 1 end end end
	for _, o in E.objets() do if o.exclusif and V.vendable(o) then dansVente += 1 end end
	for _, o in E.choixForge({ duels = 50 }, {}) do if o.exclusif then dansVente += 1 end end
	verifier(dansCoffre == 0 and dansVente == 0, "les exclusifs ne sont ni dans les coffres, ni en vente, ni à la forge")
	for _, p in V.PACKS do for _, id in p.contenu do local o = E.objet(id) if not o or (o.exclusif == "vip") ~= (p.vip == true) or o.saison then dansPack += 1 print(id) end end end
	verifier(dansPack == 0, "le contenu des packs existe, et le VIP a ses objets à lui")
	-- les points
	local total = 0 for i = 1, S.NIVEAUX do total += S.cout(i) verifier(S.niveau(total) == i and S.niveau(total - 1) == i - 1, `niveau {i} : {total} points`) if i == 4 then break end end
	for i = 5, S.NIVEAUX do total += S.cout(i) end
	verifier(S.niveau(total) == 30 and S.niveau(total - 1) == 29 and S.niveau(10 ^ 6) == 30, `30 niveaux : {total} points`)
	-- l'heure dorée
	local J0 = 20000 * 86400
	local function h(s) local o, r = E.heureDoree(J0 + s) return `{o} {r}` end
	verifier(h(0) == "true 3600" and h(3599) == "true 1" and h(3600) == "false 52200" == false and h(3600) == `false {17 * 3600}` and h(18 * 3600) == "true 3600" and h(19 * 3600) == `false {5 * 3600}`, "l'heure dorée : de 18 h à 19 h et de minuit à 1 h, temps universel")
	verifier(S.reste(os.time({ year = 2026, month = 12, day = 31, hour = 12 })) == 32 and S.numero(os.time({ year = 2026, month = 12, day = 26, hour = 12 })) == 2 and S.numero(os.time({ year = 2027, month = 1, day = 31, hour = 12 })) == 2 and S.numero(os.time({ year = 2027, month = 2, day = 1, hour = 12 })) == 3, "le premier pass court de fin décembre à fin janvier")
end

if partie("pass") then
	local x = demarrer({})
	local F, J, P, S, E = x.F, x.J, x.P, x.S, x.E
	verifier(x.d().pass.numero == 2 and P.pointsPass(J) == 0, "un nouveau joueur commence le pass à zéro")
	P.duelPass(J, true)
	verifier(P.pointsPass(J) == 100 and S.aPrendre(x.d().pass) == 1, "premier duel gagné : 30 + 20 + 50 du jour, et déjà un niveau")
	P.duelPass(J, false)
	verifier(P.pointsPass(J) == 130, "duel perdu, le même jour : 30")
	local avant = x.d().eclats
	local r = x.demander("pass")
	verifier(r.ok and r.combien == 1 and x.d().eclats == avant + 100, "récupérer : +100 Éclats")
	verifier(not x.demander("pass").ok and x.d().eclats == avant + 100, "pas deux fois")
	F.temps = MIDI + 6.2 * 3600 - F.horloge
	P.duelPass(J, true)
	verifier(P.pointsPass(J) == 230, "à l'heure dorée, les points comptent double")
	F.temps = MIDI
	-- tout le pass, avec un objet déjà possédé
	x.d().objets["skin:Pulsar:Graffiti"], x.d().objets["skin:Pulsar:Carbone"], x.d().objets["skin:Pulsar:Toxique"] = true, true, true
	P.duelPass(J, false) x.d().pass.points = 100000
	avant = x.d().eclats
	r = x.demander("pass")
	local eclats = 0 for i, c in S.recompenses(2).gratuit do if i > 1 then eclats += c.eclats or 0 end end
	verifier(r.combien == 15 and x.d().eclats == avant + eclats + E.rarete("Rare").doublon, `la piste gratuite entière : +{eclats} Éclats, et des Éclats pour le skin déjà possédé`)
	verifier((x.d().coffres.Forge or 0) == 1, "le coffre de la forge aussi")
	-- le premium
	local nb = #(F.fenetres or {})
	verifier(x.demander("passPremium").ok and #F.fenetres == nb + 1 and F.fenetres[nb + 1][2] == PRODUIT, "le bouton premium ouvre la fenêtre d'achat")
	verifier(not x.d().pass.premium, "rien n'est donné avant le paiement")
	local rare = S.recompenses(2).premium[3].objet
	x.d().objets[rare] = true
	local rep = F.payer(J, PRODUIT, "recu-pass-1") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and x.d().pass.premium == true, "payé : le premium est à lui")
	F.payer(J, PRODUIT, "recu-pass-1") F.avancer(1)
	verifier(not x.d().pass.avance, "le même reçu une 2e fois : rien de plus")
	avant = x.d().eclats
	local bonsRares = x.d().bons.Rare or 0
	r = x.demander("pass")
	verifier(r.combien == 12 and x.d().eclats == avant, "les douze récompenses déjà atteintes arrivent d'un coup, sans un seul Éclat")
	verifier(x.d().bons.Rare == bonsRares + 2 and x.d().bons["Légendaire"] == 1 and x.d().bons["Épique"] == 1, "l'objet déjà possédé devient un bon")
	verifier(x.d().objets[S.recompenses(2).premium[1].objet] == true and x.demander("equiper", "trainee", "PassAiles2").ok, "il porte les ailes du pass")
	verifier(J:GetAttribute("Cosmetique_trainee") == "PassAiles2", "et tout le monde les voit")
	verifier(not x.demander("passPremium").ok, "on ne propose pas de le racheter")
	rep = F.payer(J, PRODUIT, "recu-pass-2") F.avancer(1)
	verifier(rep() == "PurchaseGranted" and x.d().pass.avance == true, "payé deux fois quand même : il aura la saison suivante")
	verifier(not x.demander("bon", "trainee:PassAiles1").ok and not x.demander("robux", "trainee:PassAiles1").ok, "un exclusif ne s'obtient ni avec un bon, ni en Robux")
	x.partir()
end

if partie("saison") then
	local magasin = {}
	local x = demarrer(magasin)
	x.P.duelPass(x.J, true) x.d().pass.points = 700 x.d().pass.premium = true x.d().pass.avance = true
	local atteint = x.S.niveau(700)
	x.F.retirerJoueur(x.J) x.partir()
	local y = demarrer(magasin, FEVRIER)
	local p = y.d().pass
	verifier(p.numero == 3 and p.points == 0 and p.premium == true and not p.avance, "nouvelle saison : à zéro, et le premium payé d'avance compte")
	verifier(y.d().objets[y.S.recompenses(2).premium[1].objet] == true and y.d().eclats >= 250, `les récompenses oubliées de l'ancien pass (niveau {atteint}) sont données`)
	y.partir()
	local z = demarrer(magasin, FEVRIER + 30 * 86400)
	verifier(z.d().pass.numero == 4 and not z.d().pass.premium, "la saison d'après : plus de premium")
	z.partir()
end

if partie("packs") then
	local magasin = {}
	local x = demarrer(magasin)
	local F, J = x.F, x.J
	verifier(not x.d().objets["skin:Pulsar:Neon"] and not J:GetAttribute("VIP"), "sans passe : rien")
	verifier(x.demander("pack", "DEPART").ok and F.fenetres[#F.fenetres][2] == 301 and F.fenetres[#F.fenetres][3] == "passe", "le bouton ouvre la fenêtre du passe")
	x.d().objets["trainee:Neon"] = true
	F.acheterPasse(J, 301) F.avancer(1)
	verifier(x.d().objets["skin:Pulsar:Neon"] and x.d().objets["elim:Pixels"] and x.d().passes.DEPART == true, "pack de départ acheté : tout est livré")
	verifier(x.d().bons[x.E.objet("trainee:Neon").rarete] == 1, "ce qu'il avait déjà devient un bon")
	F.acheterPasse(J, 301) F.avancer(1)
	verifier(x.d().bons[x.E.objet("trainee:Neon").rarete] == 1, "jamais livré deux fois")
	verifier(not x.demander("pack", "DEPART").ok and not x.demander("pack", "RIEN").ok and not x.demander("pack", {}).ok, "on ne le rachète pas ; un pack bidon est refusé")
	-- l'essai gratuit
	F.acheterPasse(J, 304, "essai") F.avancer(60)
	verifier(not x.d().objets["skin:Pulsar:Phoenix"], "un essai gratuit ne donne pas les skins pour toujours")
	F.acheterPasse(J, 302, "essai") F.avancer(1)
	verifier(J:GetAttribute("VIP") == true and x.demander("equiper", "trainee", "VipHelice").ok and J:GetAttribute("Cosmetique_trainee") == "VipHelice", "essai VIP : le nom en or et ses effets")
	verifier(not x.d().objets["trainee:VipHelice"], "mais rien n'est sauvegardé")
	F.passes[302] = nil F.avancer(305, 1 / 4)
	verifier(not J:GetAttribute("VIP") and J:GetAttribute("Cosmetique_trainee") == "" and not x.demander("equiper", "corde", "VipEclair").ok, "l'essai est fini : les effets VIP aussi")
	F.passes[302] = "achete"
	F.retirerJoueur(J) x.partir()
	-- il revient, avec le VIP acheté et un pack acheté sur le site
	local y = demarrer(magasin, MIDI + 86400, function(G) G.passes = { [301] = "achete", [302] = "achete", [303] = "achete" } end)
	verifier(y.J:GetAttribute("VIP") == true and y.J:GetAttribute("Cosmetique_trainee") == "VipHelice", "VIP acheté : il retrouve ce qu'il portait")
	verifier(y.d().objets["skin:Comete:Sakura"] and y.d().passes.SAKURA, "un pack acheté sur le site est livré en arrivant")
	verifier((y.d().bons["Épique"] or 0) == 0, "le pack de départ n'est pas relivré")
	y.partir()
	-- Roblox ne répond pas, puis si
	local z = demarrer({}, MIDI, function(G) G.passes, G.passesPanne = { [304] = "achete" }, true end)
	verifier(not z.d().objets["skin:Pulsar:Phoenix"], "Roblox en panne : on attend")
	z.F.passesPanne = false z.F.avancer(60)
	verifier(z.d().objets["skin:Pulsar:Phoenix"] == true and z.d().objets["skin:Aiguille:Phoenix"] == true, "il répond : la collection arrive")
	z.partir()
end

if partie("parrain") then
	local magasin = {}
	-- « Testeur » (1) est invité par « Nova », qui n'est pas là, avec un lien qui contient un code
	local x = demarrer(magasin, MIDI, function(F) F.entrees = { Testeur = { ReferredByPlayerId = 2, LaunchData = "HOOKSHOT" } } end)
	local F, J = x.F, x.J
	local Parrains = F.requerirServeur(x.serveur.Parrains)
	verifier(x.d().stats.code_HOOKSHOT == 1 and x.d().eclats >= 500, "le code du lien de partage s'applique tout seul")
	local avant = x.d().eclats
	Parrains.premierDuel(J) F.avancer(1)
	verifier(x.d().eclats == avant + x.E.FILLEUL.eclats and magasin.parrain_2 == 1, `l'invité finit son premier duel : +{x.E.FILLEUL.eclats}, et une lettre pour son ami`)
	Parrains.premierDuel(J) F.avancer(1)
	verifier(x.d().eclats == avant + x.E.FILLEUL.eclats and magasin.parrain_2 == 1, "une seule fois")
	local N = F.ajouterJoueur("Nova") F.avancer(4)
	local n = x.P.donnees(N)
	verifier(n.stats.filleuls == 1 and n.eclats >= x.E.PARRAIN.eclats and (n.coffres.Arene or 0) >= 1 and magasin.parrain_2 == 0, "son ami revient : 500 Éclats et un coffre l'attendaient")
	-- le parrain est là : tout de suite
	local coffres = n.coffres.Arene
	F.entrees.Kaly = { ReferredByPlayerId = 2 } F.entrees.Triche = { ReferredByPlayerId = 4 }
	local K = F.ajouterJoueur("Kaly") F.avancer(3) Parrains.premierDuel(K) F.avancer(2)
	verifier(n.stats.filleuls == 2 and n.coffres.Arene == coffres + 1, "s'il est dans la partie, il le reçoit aussitôt")
	local T = F.ajouterJoueur("Triche") F.avancer(3) Parrains.premierDuel(T) F.avancer(2)
	verifier(not x.P.donnees(T).stats.parrain, "on ne s'invite pas soi-même")
	x.partir()
	-- un joueur qui connaît déjà le jeu n'est plus « invité »
	local y = demarrer(magasin, MIDI + 3 * 86400, function(G) G.entrees = { Testeur = { ReferredByPlayerId = 2, LaunchData = "PASUNCODE" } } end)
	local e = y.d().eclats
	y.F.requerirServeur(y.serveur.Parrains).premierDuel(y.J) y.F.avancer(1)
	verifier(y.d().eclats == e and (y.d().stats.parrain or 0) < 0, "revenir par une invitation ne redonne rien ; un faux code non plus")
	-- le maximum
	magasin.parrain_1 = 500
	y.F.retirerJoueur(y.J) y.partir()
	local z = demarrer(magasin, MIDI + 4 * 86400) z.F.avancer(2)
	verifier(z.d().stats.filleuls == 500 and (z.d().coffres.Arene or 0) <= z.E.PARRAIN.maximum + 3, `{z.E.PARRAIN.maximum} invités récompensés au plus`)
	z.partir()
end

print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
