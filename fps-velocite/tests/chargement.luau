-- ⏳ L'écran de chargement : tout est préparé avant le menu, il ne bloque jamais, et le téléphone est ménagé.
--   lune run tests/chargement.luau build/Hookshot.rbxlx pieces.json [fichier.json : images des écrans]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(o)
	local F = Faux.creer(process.args[1])
	F.chargement, F.delaiChargement, F.arrivee = true, o.delai or 0.1, o.arrivee
	if o.tactile then local u = F.donnees[F.service("UserInputService")].extra u.TouchEnabled, u.MouseEnabled, u.KeyboardEnabled = true, false, false end
	if process.args[2] and not o.sansPieces then
		F.pieces = serde.decode("json", fs.readFile(process.args[2]))
		local ids = F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).ARMES_3D.ID_SKINS
		for k = 2, 8 do F.pieces[tostring(ids[k])] = F.pieces[tostring(k)] end
	end
	if not o.sansServeur then F.demarrerServeur() end
	F.connecter()
	return F
end
local function faire(n) return process.args[4] == nil or string.find(process.args[4], tostring(n)) ~= nil end -- (facultatif : « 145 », seulement ces parties)
local function ecran(F) return F.joueur.PlayerGui:FindFirstChild("Chargement") end
local function vu(F, t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function jusqua(F, f, duree) local t = F.horloge while not f() and F.horloge - t < duree do F.avancer(0.1) end return F.horloge - t end
local function compter(F)
	local RS, n, total = F.service("ReplicatedStorage"), 0, 0
	local modele = RS:FindFirstChild(F.requerirServeur(RS.Shared.Config).ARMES_3D.NOM_MODELE)
	for _, l in { modele, RS:FindFirstChild("DecorsRanges") } do for _, p in l:GetDescendants() do total += 1 if (F.precharges or {})[p] then n += 1 end end end
	return n, total
end
local function erreurs(F) for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end end
if faire(1) then -- 1. ordinateur : tout
	local F = lancer({ delai = 0.15 })
	local photo, ecrire = require("./photo")(F, process.args[3])
	F.avancer(0.3)
	verifier(ecran(F) ~= nil and vu(F, "HOOKSHOT"), "l'écran est là tout de suite") photo("c1_debut")
	jusqua(F, function() return vu(F, "Armes, skins et décors") end, 20) F.avancer(3) photo("c2_milieu")
	local recule, avant = false, -1
	local duree = jusqua(F, function()
		for _, t in F.textes() do local v = tonumber(string.match(t, "^(%d+) %%$")) if v then if v < avant then recule = true end avant = v end end
		return ecran(F) == nil
	end, 100)
	local n, total = compter(F)
	verifier(ecran(F) == nil and avant >= 99, string.format("il s'en va tout seul à %d %% (%.1f s ici, simulé)", avant, duree))
	verifier(not recule, "la barre ne recule jamais")
	verifier(total > 500 and n == total, `{n} pièces et textures préparées sur {total}`)
	verifier(F.joueur:GetAttribute("Charge") == true and vu(F, "JOUER"), "le menu est derrière, prêt")
	ecrire() erreurs(F)
end
if faire(2) then -- 2. téléphone : l'essentiel seulement
	local F = lancer({ tactile = true })
	jusqua(F, function() return ecran(F) == nil end, 100)
	local n, total = compter(F)
	verifier(ecran(F) == nil and n > 20 and n < total * 0.45, `téléphone : {n} sur {total}, pour garder de la mémoire`)
	local mienne = false
	for p in F.precharges do if F.donnees[p] and p.Name == "Pulsar_Corps" then mienne = true end end
	verifier(mienne, "avec les armes de base")
	erreurs(F)
end
if faire(3) then -- 3. internet très lent : le bouton passer
	local F = lancer({ delai = 40 })
	local photo, ecrire = require("./photo")(F, process.args[5])
	F.avancer(6)
	verifier(not vu(F, "PASSER"), "pas de bouton au début")
	jusqua(F, function() return vu(F, "PASSER") end, 25)
	verifier(vu(F, "PASSER") and ecran(F) ~= nil, "connexion lente : le bouton PASSER arrive")
	photo("c3_passer") ecrire()
	F.cliquer("PASSER") F.avancer(1.5)
	verifier(ecran(F) == nil, "et il marche")
	F.avancer(60) erreurs(F)
end
if faire(4) then -- 4. Roblox ne répond jamais : la durée maximale
	local F = lancer({ delai = 1e6 })
	local t = jusqua(F, function() return ecran(F) == nil end, 120)
	verifier(ecran(F) == nil and t < 95, string.format("rien ne répond : on entre quand même après %.0f s", t))
end
if faire(5) then -- 5. on arrive d'un autre serveur pour un duel
	local F = lancer({ delai = 40, arrivee = { duel = "1V1" } })
	F.avancer(1) verifier(vu(F, "Adversaire trouvé"), "arrivée pour un duel : il le dit")
	F.avancer(3) F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1")
	jusqua(F, function() return F.joueur:GetAttribute("Duel") ~= nil end, 10) F.avancer(1)
	verifier(F.joueur:GetAttribute("Duel") ~= nil and ecran(F) == nil, "le duel commence : l'écran s'en va aussitôt")
	erreurs(F)
end
if faire(6) then -- 6. aucune arme importée : pas de blocage
	local F = lancer({ sansPieces = true })
	local t = jusqua(F, function() return ecran(F) == nil end, 60)
	verifier(ecran(F) == nil, string.format("sans aucun modèle importé : %.0f s", t)) erreurs(F)
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
