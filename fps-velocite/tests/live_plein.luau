-- 🎥 Une heure de live, en accéléré : le créateur sur un serveur plein, des fans qui le défient, partent en plein duel, reviennent.
--   lune run tests/live_plein.luau build/Hookshot.rbxlx [minutes] [graine]
-- Après chaque instant : personne n'est dans deux duels, personne ne reste coincé, les défis passent, rien ne s'accumule.
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local minutes, graine = tonumber(process.args[2]) or 8, tonumber(process.args[3]) or 1
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local hasard = graine
local function de(n) hasard = (hasard * 1103515245 + 12345) % 2147483648 return math.floor(hasard / 65536) % n + 1 end
F.magasin, F.studio, F.memoire, F.serveurId = {}, false, {}, "LIVE"
F.donnees[F.service("Players").Parent].extra.JobId = "LIVE"
F.changerCreateur(1)
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, Joueurs = F.service("ReplicatedStorage"), F.joueur, F.service("Players")
local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
local Combattants = F.requerirServeur(RS.Shared.Combattants)
F.dire(J, RS.Remotes.Duel, "annuler") F.avancer(0.5)
F.dire(J, RS.Remotes.Live, "mode", true) F.avancer(1)
verifier(J:GetAttribute("Live") == true, "le mode live est allumé")
local fans, numero = {}, 0
local function arriver()
	numero += 1
	local f = F.ajouterJoueur("Fan" .. numero)
	F.dire(f, RS.Remotes.Profil) f:SetAttribute("Charge", true)
	table.insert(fans, f)
end
for _ = 1, Joueurs.MaxPlayers - 1 do arriver() end
F.avancer(2)
local MODES = { "1V1", "1V1", "2V2", "Folie" }
local duelsCreateur, vusCreateur, contre, coince, pire = {}, 0, {}, {}, 0
local erreurs, mauvais, defisRecus, partis = 0, {}, 0, 0
local debut = F.horloge
while F.horloge - debut < minutes * 60 do
	-- les fans bougent
	local f = fans[de(#fans)]
	local quoi = de(12)
	if quoi <= 4 then F.dire(f, RS.Remotes.Duel, "defier", J, MODES[de(#MODES)])
	elseif quoi == 5 then F.dire(f, RS.Remotes.Duel, "chercher", MODES[de(3)])
	elseif quoi == 6 then F.dire(f, RS.Remotes.Duel, "annuler")
	elseif quoi == 7 then F.dire(f, RS.Remotes.Duel, "defier", fans[de(#fans)], "1V1")
	elseif quoi == 8 then F.dire(f, RS.Remotes.Duel, "regarder", J)
	elseif quoi == 9 then F.dire(f, RS.Remotes.Duel, "quitter")
	elseif quoi == 10 and de(3) == 1 then
		table.remove(fans, table.find(fans, f)) F.retirerJoueur(f) partis += 1
		F.avancer(0.2) arriver()
	end
	-- chacun répond au défi qu'il reçoit ; le créateur dit presque toujours oui
	for _, x in fans do if x ~= f then F.dire(J, RS.Remotes.Duel, "repondre", x, de(8) > 1) end if de(6) == 1 then F.dire(x, RS.Remotes.Duel, "repondre", fans[de(#fans)], true) end end
	F.avancer(1)
	-- les duels avancent
	for _, c in RS.Duels:GetChildren() do
		if c:GetAttribute("Etat") == "EnCours" and de(3) == 1 then
			local ici = Combattants.dans(c.Name)
			if #ici >= 2 then
				local v = ici[de(#ici)]
				for _, a in ici do if a:GetAttribute("Equipe") ~= v:GetAttribute("Equipe") and typeof(a) == "Instance" and a:IsA("Player") then Combat.infliger(v, 500, a, "Pulsar") break end end
			end
		end
	end
	-- tout est-il cohérent ?
	local id = J:GetAttribute("Duel")
	if id and not duelsCreateur[id] then
		duelsCreateur[id] = true vusCreateur += 1
		for _, x in fans do if x:GetAttribute("Duel") == id then contre[x.Name] = true end end
	end
	for _, x in Joueurs:GetPlayers() do
		local d = x:GetAttribute("Duel")
		local c = d and RS.Duels:FindFirstChild(d)
		if d and not c then mauvais[`{x.Name} dans un duel qui n'existe plus`] = true end
		-- toujours le même duel depuis trop longtemps : coincé
		local e = coince[x]
		if d then
			if not e or e.d ~= d then coince[x] = { d = d, t = F.horloge } else pire = math.max(pire, F.horloge - e.t) end
		else coince[x] = nil end
	end
	for _, c in RS.Duels:GetChildren() do
		local n = 0 for _, x in Joueurs:GetPlayers() do if x:GetAttribute("Duel") == c.Name then n += 1 end end
		if n == 0 and c:GetAttribute("Etat") ~= "Fin" then c:SetAttribute("VideDepuis", c:GetAttribute("VideDepuis") or F.horloge) if F.horloge - c:GetAttribute("VideDepuis") > 15 then mauvais[`{c.Name} : un duel sans personne ({c:GetAttribute("Etat")})`] = true end end
	end
end
local n = 0 for _ in contre do n += 1 end
print(string.format("  %d minutes : %d duels du créateur contre ou avec %d fans différents, %d fans partis, le plus long duel %d s", minutes, vusCreateur, n, partis, pire))
verifier(vusCreateur >= minutes / 3 and n >= math.min(4, minutes / 2), "le créateur enchaîne les duels avec ses fans")
verifier(pire < 400, "personne ne reste coincé dans un duel")
for m in mauvais do verifier(false, m) end
verifier(J:GetAttribute("Live") == true and RS:GetAttribute("ServeurLive") == true, "le live est toujours allumé à la fin")
verifier(F.voyages == nil, "personne n'a été emmené sur un autre serveur")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
for _, a in F.avertis do if not tostring(a):find("modèle") and not tostring(a):find("importées") then print("  avertissement : " .. tostring(a):sub(1, 160)) end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
