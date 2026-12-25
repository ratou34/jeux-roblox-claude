-- 🌍 Le jeu en anglais, en espagnol et en portugais : la langue du joueur, le choix dans les réglages, et la liste de ce qui n'est pas traduit.
--   lune run tests/anglais.luau build/Hookshot.rbxlx
-- (pour chercher plus loin : LANGUE=en (ou es, pt) JOURNAL=vus.txt lune run tests/singe.luau … note tous les textes affichés)
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(langue)
	local F = Faux.creer(process.args[1])
	F.donnees[F.service("LocalizationService")].extra.RobloxLocaleId = langue
	F.demarrerServeur() F.connecter() F.avancer(3)
	return F
end
local function vu(F, t) return table.concat(F.textes(), "|"):find(t, 1, true) ~= nil end
local function erreurs(F) for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end end
-- un texte qui a encore l'air français
local MOTS = { "le", "la", "les", "un", "une", "des", "du", "de", "et", "tu", "ton", "ta", "tes", "pour", "dans", "sur", "avec", "est", "sans", "joueur", "arme", "coffre", "niveau", "manche" }
local function francais(t)
	t = string.gsub(t, "<[^>]*>", "")
	if string.find(t, "Français") or string.find(t, "Português") or string.find(t, "Hookshot%a+%.glb") or string.find(t, "hors ligne") then return false end
	if string.find(t, "Zéphyr") then t = string.gsub(t, "Zéphyr", "") end -- (un bot)
	for _, l in { "é", "è", "ê", "à", "â", "î", "ô", "û", "ç", "É", "È", "Ê", "À" } do if string.find(t, l, 1, true) then return true end end
	for m in string.gmatch(string.lower(t), "%a+") do if table.find(MOTS, m) then return true end end
	return false
end
print("Le dictionnaire")
do
	local F = lancer("en-us")
	local L, RS = F.requerirClient(F.client.Langue), F.service("ReplicatedStorage").Shared
	for fr, en in {
		["Niveau 12"] = "Level 12", ["RANG DIAMANT"] = "DIAMOND RANK", ["Médaille or"] = "Gold medal", ["Encore 3 cibles à toucher !"] = "3 targets left to hit!", ["Toi (2e)"] = "You (#2)",
		["PULSAR  –  Givre éternel"] = "PULSAR  –  Eternal Frost", ["12 trophées  <font color=\"#9EA2A9\">rien à perdre ici</font>"] = "12 trophies  <font color=\"#9EA2A9\">nothing to lose here</font>",
		["Folie du jour, Vampires : chaque tir qui touche te rend de la vie."] = "Daily Madness, Vampires: every shot that hits gives you health.", ["123"] = "123", ["0,45 %"] = "0.45%", ["1,25"] = "1.25", ["Zed42"] = "Zed42", ["Fournaise : 4"] = "Furnace: 4",
		["L'Anneau : Une centrifugeuse. Cours sur le mur sans jamais t'arrêter : il n'a pas de fin."] = "The Ring: A centrifuge. Run on the wall and never stop: it has no end.",
		["Acrobate. Souvent en l'air : vise son atterrissage"] = "Acrobat. Often in the air: aim where they land",
	} do verifier(L.traduire(fr) == en, `{fr}  →  {L.traduire(fr)}`) end
	local manque, total = {}, 0
	local function voir(t) total += 1 if francais(L.traduire(t)) then table.insert(manque, t) end end
	local function parcourir(t, vus)
		if vus[t] then return end vus[t] = true
		for k, v in t do
			if type(v) == "table" then parcourir(v, vus) elseif type(v) == "string" and type(k) == "string" and table.find({ "nom", "description", "regle", "conseil", "comment", "affichage", "texte", "unite", "rarete" }, k) then voir(v) end
		end
	end
	for _, nom in { "Economie", "Armes3D", "Titres", "Rangs", "Modes", "Folies", "Parcours", "ArenesDuel", "Armes", "StylesBots", "Style", "VentesRobux" } do parcourir(F.requerirClient(RS[nom]), {}) end
	verifier(#manque == 0 and total > 250, `{total} noms et descriptions, {#manque} sans anglais : {table.concat(manque, " | ")}`)
	-- toutes les pages du menu
	manque, total = {}, 0
	local vus = {}
	local function regarder() for _, t in F.textes() do if not vus[t] then vus[t] = true total += 1 if francais(t) then table.insert(manque, t) end end end end
	regarder()
	for _, page in { "Pass", "Arsenal", "Boutique", "Coffres", "Profil", "Reglages", "Accueil" } do F.onglet(page) F.avancer(1.5) regarder() end
	verifier(vu(F, "PLAY") and vu(F, "ARMORY"), "le menu est en anglais")
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1")
	for _ = 1, 90 do F.avancer(0.5) regarder() end
	verifier(vu(F, "ROUND") or F.joueur:GetAttribute("Duel") ~= nil, "un duel se joue")
	verifier(#manque == 0 and total > 150, `{total} textes affichés, {#manque} encore en français : {table.concat(manque, " | ")}`)
	erreurs(F)
end
print("L'espagnol et le portugais")
for _, l in {
	{ code = "es", pays = "es-mx", module = "Espagnol", menu = { "JUGAR", "TIENDA", "COFRES" }, manche = "RONDA",
		textes = { ["Niveau 12"] = "Nivel 12", ["RANG DIAMANT"] = "RANGO DIAMANTE", ["Médaille or"] = "Medalla de oro", ["0,45 %"] = "0,45%", ["Fournaise : 4"] = "Horno: 4", ["PULSAR  –  GIVRE ÉTERNEL"] = "PULSAR  –  ESCARCHA ETERNA", ["CONSTELLATION"] = "CONSTELACIÓN", ["Zed42"] = "Zed42" } },
	{ code = "pt", pays = "pt-br", module = "Portugais", menu = { "JOGAR", "LOJA", "BAÚS" }, manche = "RODADA",
		textes = { ["Niveau 12"] = "Nível 12", ["RANG DIAMANT"] = "RANK DIAMANTE", ["Médaille or"] = "Medalha de ouro", ["0,45 %"] = "0,45%", ["Fournaise : 4"] = "Fornalha: 4", ["SACRIFICE"] = "SACRIFÍCIO", ["CONSTELLATION"] = "CONSTELAÇÃO", ["Zed42"] = "Zed42" } },
} do
	local F = lancer(l.pays)
	local L, RS = F.requerirClient(F.client.Langue), F.service("ReplicatedStorage").Shared
	verifier(L.code() == l.code, `{l.pays} : le jeu est en « {L.code()} »`)
	-- mêmes phrases que l'anglais, avec les mêmes morceaux variables
	local en, d = F.requerirClient(RS.Anglais), F.requerirClient(RS[l.module])
	local function trous(t) local r = {} for n in string.gmatch(t, "{(%d)}") do table.insert(r, n) end table.sort(r) return table.concat(r) end
	local soucis, n = {}, 0
	for fr, a in en do n += 1 if not d[fr] or trous(d[fr]) ~= trous(a) then table.insert(soucis, fr) end end
	for fr in d do if not en[fr] then table.insert(soucis, fr) end end
	verifier(#soucis == 0 and n > 900, `{n} textes, {#soucis} oubliés ou mal remplis : {table.concat(soucis, " | ")}`)
	for fr, voulu in l.textes do verifier(L.traduire(fr) == voulu, `{fr}  →  {L.traduire(fr)}`) end
	for _, m in l.menu do verifier(vu(F, m), `le menu montre « {m} »`) end
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1")
	local manche = false
	for _ = 1, 60 do F.avancer(0.5) manche = manche or vu(F, l.manche) end
	verifier(manche, `en duel : « {l.manche} »`)
	erreurs(F)
end
print("Le choix dans les réglages")
do
	local F = lancer("fr-fr")
	verifier(vu(F, "JOUER") and not vu(F, "ARMORY"), "un joueur français voit le français")
	F.onglet("Reglages") F.avancer(1) F.cliquer("English") F.avancer(0.5)
	verifier(vu(F, "ARMORY") and vu(F, "PLAY") and not vu(F, "BOUTIQUE"), "« English » : tout passe en anglais aussitôt")
	F.cliquer("Español") F.avancer(0.5)
	verifier(vu(F, "COFRES") and vu(F, "TIENDA") and not vu(F, "SHOP"), "« Español » : de l'anglais à l'espagnol")
	F.cliquer("Português") F.avancer(0.5)
	verifier(vu(F, "LOJA") and vu(F, "BAÚS") and not vu(F, "TIENDA"), "« Português » : de l'espagnol au portugais")
	F.cliquer("Français") F.avancer(0.5)
	verifier(vu(F, "BOUTIQUE") and vu(F, "JOUER") and not vu(F, "ARMORY"), "« Français » : tout revient")
	F.avancer(8)
	local garde = false
	for _, d in F.joueur:GetAttributes() do if d == "Français" then garde = true end end
	verifier(garde, "le choix est gardé") erreurs(F)
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
