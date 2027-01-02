-- 🗺️ Le tour des arènes : la première victoire dans chaque arène paie une fois, se voit au menu et à la fin du duel ;
-- toutes gagnées : un coffre et un titre. Et tout est gardé d'une partie à l'autre.
--   [TACTILE=1 ECRAN=667x375] lune run tests/tour_arenes.luau build/Hookshot.rbxlx [fichier.json : les écrans]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local magasin, photo, ecrire = {}, nil, nil
local function demarrer()
	local F = Faux.creer(process.args[1])
	F.magasin = magasin
	photo, ecrire = require("./photo")(F, process.args[2] or "-")
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F, F.requerirServeur(F.service("ServerScriptService").Serveur.Profil), F.requerirServeur(F.service("ReplicatedStorage").Shared.ArenesDuel)
end
local F, Profil, Arenes = demarrer()
local J, RS = F.joueur, F.service("ReplicatedStorage")
local Eco = F.requerirServeur(RS.Shared.Economie)
local function vu(t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function coches() local n = 0 for _, g in J.PlayerGui:GetDescendants() do if g.Name == "Gagnee" and g.Visible then n += 1 end end return n end
local d = Profil.donnees(J)
d.stats.elims, d.stats.duels, d.stats.debuts, d.stats.niveau_vu = 100, 20, 6, 1
Profil.envoyer(J) F.avancer(0.5) F.onglet("Accueil") F.avancer(0.5)
F.cliquer("AUTRES MODES") F.cliquer("CHOISIR L'ARÈNE") F.avancer(0.5) verifier(vu("0 / " .. #Arenes.ORDRE .. " gagnées") and coches() == 0, "au départ : 0 arène, aucune coche")
verifier(Profil.gagnerArene(J, "Nimporte") == nil and Profil.gagnerArene(J, "Neon") == nil, "une arène qui n'existe pas ne rapporte rien")

-- un vrai duel gagné, jusqu'à l'écran de fin (on retire l'adversaire à chaque manche)

local Etat, C = F.requerirClient(F.client.Etat), F.requerirServeur(RS.Shared.Combattants)
local annonce = false
local function duel(arene)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(3.5)
	if not annonce then photo("vs_" .. arene .. (d.stats.arene_Fonderie or 0)) end
	annonce = vu("Première victoire ici : +75")
	local t = 0
	while not Etat.resultatOuvert and t < 300 do
		F.avancer(0.5) t += 0.5
		for _, b in C.dans(tostring(J:GetAttribute("Duel"))) do
			local p = b ~= J and C.personnage(b)
			local h = p and p:FindFirstChildOfClass("Humanoid")
			if h and t % 3 == 0 then h:TakeDamage(500) end
		end
	end
	F.avancer(3)
	return Etat.resultatOuvert
end
verifier(duel("Fonderie"), "un duel gagné à la Fonderie")
verifier(annonce, "la présentation du duel annonçait le bonus")
verifier((d.stats.arene_Fonderie or 0) == 1 and vu("Tour des arènes 1/" .. #Arenes.ORDRE), "l'écran de fin annonce la première victoire")
photo("fin")
F.cliquer("MENU") F.avancer(3)
F.onglet("Accueil") F.avancer(1) F.cliquer("Arène au hasard") F.avancer(1) photo("menu")
verifier(coches() == 1 and vu("1 / " .. #Arenes.ORDRE .. " gagnées"), "au menu : une coche, 1 sur " .. #Arenes.ORDRE)

verifier(duel("Fonderie") and not annonce and not vu("Tour des arènes"), "deuxième victoire au même endroit : plus rien d'annoncé")
F.cliquer("MENU") F.avancer(3)

-- la suite, sans rejouer onze duels
local avant = d.eclats
verifier(Profil.gagnerArene(J, "Fonderie") == nil and d.eclats == avant, "la même arène ne paie qu'une fois")
local coffres = d.coffres[Eco.TOUR.COFFRE] or 0
local dernier
for _, id in Arenes.ORDRE do dernier = Profil.gagnerArene(J, id) or dernier end
F.avancer(0.5)
verifier(dernier.fait == #Arenes.ORDRE and dernier.coffre == Eco.TOUR.COFFRE and d.coffres[Eco.TOUR.COFFRE] >= coffres + 1, "toutes gagnées : un coffre")
verifier(d.eclats >= avant + Eco.TOUR.ECLATS * (#Arenes.ORDRE - 1), "chaque nouvelle arène a payé")
Profil.envoyer(J) F.avancer(0.5)
verifier(vu("Globe-trotteur") or (d.stats.arenes_gagnees == #Arenes.ORDRE), "le titre « Globe-trotteur » est gagné")
verifier(coches() == #Arenes.ORDRE, "toutes les cases sont cochées")
F.avancer(6) photo("menu_plein")
for _, e in F.erreurs do verifier(false, tostring(e)) end
ecrire()
print(if rate == 0 then "OK" else rate .. " problème(s)") process.exit(if rate == 0 then 0 else 1)
