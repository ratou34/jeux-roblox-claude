-- 🔑 Le propriétaire du jeu a tout débloqué ; les autres joueurs non ; et rien de tout ça n'entre dans sa sauvegarde.
--   lune run tests/proprietaire.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(createur, magasin)
	local F = Faux.creer(process.args[1])
	F.magasin, F.studio = magasin, false
	F.changerCreateur(createur)
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F, F.requerirServeur(F.service("ServerScriptService").Serveur.Profil), F.requerirClient(F.client.ProfilLocal), F.requerirServeur(F.service("ReplicatedStorage").Shared.Economie)
end
local function compter(P, Economie) local n, total = 0, 0 for _, o in Economie.objets() do total += 1 if P.possede(o.id) then n += 1 end end return n, total end
local function quitter(F) local J = F.joueur J.Parent = nil F.signalDe(F.service("Players"), "PlayerRemoving"):tirer(J) F.avancer(10) end
local function erreurs(F) for i, x in F.erreurs do if type(i) == "number" then print("  💥 " .. x) rate += 1 end end end

local magasin = {}
local F, Profil, P, Economie = lancer(1, magasin)
local J, RS = F.joueur, F.service("ReplicatedStorage")
local n, total = compter(P, Economie)
verifier(n == total and total > 100, `le propriétaire voit {n} objets débloqués sur {total}`)
local function agir(j, ...)
	F.avancer(0.2)
	return F.donnees[RS.Remotes.Boutique].props.OnServerInvoke(j, ...)
end
local autre = F.ajouterJoueur("Autre") F.avancer(2)
verifier(next(Profil.donnees(autre).objets) == nil or not Profil.donnees(autre).objets["skin:Pulsar:Infernal"], "un autre joueur n'a rien de plus")
verifier(J:GetAttribute("Createur") == true and autre:GetAttribute("Createur") == nil, "lui seul est marqué « créateur »")
-- il équipe un skin Ultime, un effet et un titre, part, et revient
local refus = 0
for _, a in { { "Pulsar", "Infernal" }, { "elim", "Envol" } } do
	local r = agir(J, "equiper", a[1], a[2])
	if not (r and r.ok) then refus += 1 end
end
verifier(refus == 0 and J:GetAttribute("Skin_Pulsar") == "Infernal" and J:GetAttribute("Cosmetique_elim") == "Envol", "il équipe un skin Ultime et un effet de saison")
verifier(agir(J, "titre", "champion").ok and J:GetAttribute("Titre") == "champion", "il porte n'importe quel titre")
verifier(not agir(autre, "equiper", "Pulsar", "Infernal").ok, "un autre joueur ne peut pas équiper ce skin")
verifier(not agir(autre, "titre", "champion").ok, "ni porter ce titre")
local trophees = Profil.donnees(J).stats.trophees or 0
verifier(trophees == 0 and Profil.donnees(J).stats.tout_debloque == nil, "ses trophées ne changent pas")
F.avancer(1) quitter(F) erreurs(F)
local _, garde = next(magasin)
local k = 0 for _ in garde.objets do k += 1 end
verifier(k == 0 and garde.stats.tout_debloque == nil, `sa sauvegarde ne contient que ce qu'il a gagné ({k} objet)`)
F, Profil = lancer(1, magasin)
verifier(F.joueur:GetAttribute("Skin_Pulsar") == "Infernal" and F.joueur:GetAttribute("Titre") == "champion", "il revient : son skin et son titre sont toujours là")
quitter(F) erreurs(F)
F, Profil, P, Economie = lancer(999, magasin)
verifier(compter(P, Economie) == 0 or not P.possede("skin:Pulsar:Infernal"), "le même compte, s'il n'est plus propriétaire : plus rien de débloqué")
verifier(F.joueur:GetAttribute("Skin_Pulsar") ~= "Infernal", "et le skin est retiré proprement") erreurs(F)
-- vu par un autre joueur : le créateur arrive sur son serveur (le numéro 3), après quelqu'un d'autre
F = lancer(3, {})
local function vu(quoi) return table.concat(F.textes(), "|"):find(quoi, 1, true) ~= nil end
F.joueur:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer("VOIR LE MENU") F.avancer(1)
F.ajouterJoueur("Bruno") F.avancer(2)
verifier(not vu("LE CRÉATEUR EST LÀ") and not vu("Créateur du jeu"), "un joueur normal arrive : rien de spécial")
F.ajouterJoueur("Patron") F.avancer(1.5)
verifier(vu("LE CRÉATEUR EST LÀ") and vu("bats-le pour gagner un titre"), "le créateur arrive : un petit message le dit")
F.cliquer("JOUEURS (2)") F.avancer(0.6)
local cartes = {}
for _, o in F.joueur.PlayerGui.MenuHookshot:GetDescendants() do
	if o.ClassName == "TextLabel" and (o.Text == "Patron" or o.Text == "Bruno") then cartes[o.Text] = o.Parent.LayoutOrder end
end
verifier(vu("Créateur du jeu") and cartes.Patron and cartes.Bruno and cartes.Patron < cartes.Bruno, "sa carte est la première de la liste")
F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1") F.avancer(20)
local avant = #F.textes() F.avancer(1)
verifier(not vu("LE CRÉATEUR EST LÀ") and avant > 0, "et le message ne revient pas pendant un duel") erreurs(F)
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
