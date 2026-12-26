-- 👑 Battre le créateur du jeu : un titre exclusif, annoncé à tout le serveur la première fois ; rien s'il abandonne.
--   [TACTILE=1 ECRAN=667x375] lune run tests/bat_createur.luau build/Hookshot.rbxlx [ecrans.json] [pieces.json]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
if process.args[3] then F.pieces = require("@lune/serde").decode("json", require("@lune/fs").readFile(process.args[3])) end
local photo, ecrire = require("./photo")(F, process.args[2] or "-")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.magasin, F.studio = {}, false
F.changerCreateur(3) -- (le deuxième qui arrivera après nous)
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, Etat = F.service("ReplicatedStorage"), F.joueur, F.requerirClient(F.client.Etat)
local C, Profil, Titres = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(F.service("ServerScriptService").Serveur.Profil), F.requerirServeur(RS.Shared.Titres)
local function vu(quoi) return table.concat(F.textes(), "|"):find(quoi, 1, true) ~= nil end
J:SetAttribute("Charge", true) F.avancer(1.5) F.cliquer("VOIR LE MENU") F.avancer(1)
local ami = F.ajouterJoueur("Bruno") local patron = F.ajouterJoueur("Patron") F.avancer(1.5)
verifier(patron:GetAttribute("Createur") == true and ami:GetAttribute("Createur") == nil, "Patron est le créateur")
local titre = Titres.titre("createur")
local function a(j) return Titres.gagne(titre, Profil.donnees(j).stats) end
F.avancer(12)
-- `perdant` se fait toucher jusqu'à la fin ; ou bien il s'en va
local function duel(gagnant, perdant, fuite)
	F.dire(gagnant, RS.Remotes.Duel, "defier", perdant, "1V1") F.avancer(0.5)
	F.dire(perdant, RS.Remotes.Duel, "repondre", gagnant, true) F.avancer(1.2)
	verifier(gagnant:GetAttribute("Duel") ~= nil and gagnant:GetAttribute("Duel") == perdant:GetAttribute("Duel"), `{gagnant.Name} contre {perdant.Name}`)
	local annonce = vu("Bats le créateur : un titre exclusif")
	if gagnant == J then verifier(not vu("Défi envoyé"), "« Défi envoyé » ne cache pas le nom de l'arène") end
	if annonce then photo("vs") end
	F.avancer(8)
	if fuite then F.dire(perdant, RS.Remotes.Duel, "quitter") F.avancer(3) return annonce end
	for _ = 1, 200 do
		local p = C.personnage(perdant)
		local h = p and p:FindFirstChildOfClass("Humanoid")
		if h then h:TakeDamage(500) end
		F.avancer(1)
		if gagnant:GetAttribute("Duel") == nil or (gagnant == J and Etat.resultatOuvert) then break end
	end
	F.avancer(1)
	return annonce
end
local function menu() F.avancer(3) F.cliquer("MENU") F.avancer(5) end
verifier(not a(J), "au départ : pas le titre")
verifier(duel(J, patron, true), "la présentation annonce le titre à gagner")
verifier(not a(J), "le créateur abandonne : pas de titre") menu()
duel(patron, J) verifier(not a(J) and not a(patron) or Profil.donnees(patron).stats.bat_createur == nil, "le créateur gagne : personne n'a le titre") menu()
F.avancer(6)
duel(J, patron)
verifier(a(J) and Profil.donnees(J).stats.bat_createur == 1, "je le bats : le titre est à moi")
local bandeau = false for _ = 1, 24 do F.avancer(0.5) bandeau = bandeau or vu("LE CRÉATEUR EST BATTU") end
verifier(bandeau, "tout le monde l'apprend") photo("fin")
menu() F.avancer(6)
verifier(not duel(J, patron), "deuxième fois : la présentation n'annonce plus rien")
bandeau = false for _ = 1, 24 do F.avancer(0.5) bandeau = bandeau or vu("LE CRÉATEUR EST BATTU") end
verifier(not bandeau and Profil.donnees(J).stats.bat_createur == 2, "et pas de deuxième annonce") menu()
F.avancer(6) duel(J, ami) verifier(Profil.donnees(J).stats.bat_createur == 2, "battre quelqu'un d'autre ne compte pas")
ecrire()
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
