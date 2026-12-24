-- 🌍 Le jeu en anglais : la langue du joueur, le choix dans les réglages, et la liste de ce qui n'est pas traduit.
--   lune run tests/anglais.luau build/Hookshot.rbxlx
-- (pour chercher plus loin : LANGUE=en JOURNAL=vus.txt lune run tests/singe.luau … note tous les textes affichés)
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
	if string.find(t, "Français") or string.find(t, "Hookshot%a+%.glb") or string.find(t, "hors ligne") then return false end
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
	for _, nom in { "Economie", "Armes3D", "Titres", "Rangs", "Modes", "Folies", "Parcours", "ArenesDuel", "Armes", "StylesBots", "Style" } do parcourir(F.requerirClient(RS[nom]), {}) end
	verifier(#manque == 0 and total > 250, `{total} noms et descriptions, {#manque} sans anglais : {table.concat(manque, " | ")}`)
	-- toutes les pages du menu
	manque, total = {}, 0
	local vus = {}
	local function regarder() for _, t in F.textes() do if not vus[t] then vus[t] = true total += 1 if francais(t) then table.insert(manque, t) end end end end
	regarder()
	for _, page in { "ARSENAL", "BOUTIQUE", "COFFRES", "PROFIL", "RÉGLAGES", "JOUER" } do F.cliquerEn(page) F.avancer(1.5) regarder() end
	verifier(vu(F, "PLAY") and vu(F, "ARMORY"), "le menu est en anglais")
	F.dire(F.joueur, F.service("ReplicatedStorage").Remotes.Duel, "chercher", "1V1")
	for _ = 1, 90 do F.avancer(0.5) regarder() end
	verifier(vu(F, "ROUND") or F.joueur:GetAttribute("Duel") ~= nil, "un duel se joue")
	verifier(#manque == 0 and total > 150, `{total} textes affichés, {#manque} encore en français : {table.concat(manque, " | ")}`)
	erreurs(F)
end
print("Le choix dans les réglages")
do
	local F = lancer("fr-fr")
	verifier(vu(F, "JOUER") and not vu(F, "ARMORY"), "un joueur français voit le français")
	F.cliquer("RÉGLAGES") F.avancer(1) F.cliquer("English") F.avancer(0.5)
	verifier(vu(F, "SETTINGS") and vu(F, "PLAY") and not vu(F, "RÉGLAGES"), "« English » : tout passe en anglais aussitôt")
	F.cliquer("Français") F.avancer(0.5)
	verifier(vu(F, "RÉGLAGES") and vu(F, "JOUER") and not vu(F, "SETTINGS"), "« Français » : tout revient")
	F.avancer(8)
	local garde = false
	for _, d in F.joueur:GetAttributes() do if d == "Français" then garde = true end end
	verifier(garde, "le choix est gardé") erreurs(F)
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
