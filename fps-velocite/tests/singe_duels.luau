-- 🐒 LE SINGE À PLUSIEURS : six joueurs qui cherchent, défient, abandonnent, quittent le jeu et reviennent n'importe quand.
-- À chaque instant, chacun est dans un duel qui existe vraiment, avec des équipes complètes ; à la fin, il ne reste rien.
--   lune run tests/singe_duels.luau build/Hookshot.rbxlx [graine] [actions]
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local graine, actions = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 260
math.randomseed(graine)
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, WS, J = F.service("ReplicatedStorage"), F.service("Workspace"), F.joueur
local serveur = F.service("ServerScriptService").Serveur
local Combattants, Combat, Duels = F.requerirServeur(RS.Shared.Combattants), F.requerirServeur(serveur.Combat), F.requerirServeur(serveur.Duels)
local Profil, Modes = F.requerirServeur(serveur.Profil), F.requerirServeur(RS.Shared.Modes)
local R = RS.Remotes.Duel
local journal, rate, vues = {}, 0, 0
local function noter(t) table.insert(journal, string.format("%.0f %s", F.horloge, t)) if #journal > 12 then table.remove(journal, 1) end end
local function souci(t) rate += 1 if rate <= 6 then print("  ❌ " .. t) print("     avant : " .. table.concat(journal, " | ")) end end
local function un(l) return l[math.random(#l)] end
local autres, noms, parti = {}, { "Nova", "Rayo", "Pixel", "Zed", "Mika" }, {}
for _, n in noms do table.insert(autres, F.ajouterJoueur(n)) F.avancer(0.2) end
local function tous() local l = { J } for _, j in autres do table.insert(l, j) end return l end
local function duelDe(j) local id = j:GetAttribute("Duel") return id and RS.Duels:FindFirstChild(id) end
local dernierDepart = -100 -- la dernière fois que quelqu'un a quitté un duel ou le jeu
local depuis, joues, types = {}, 0, {} -- depuis quand un duel n'a pas bougé
local function controler()
	local n = 0
	for i, e in F.erreurs do if type(i) == "number" then n += 1 if n > vues then souci("💥 " .. e) end end end
	vues = n
	for _, j in tous() do
		local id = j:GetAttribute("Duel")
		if id and not duelDe(j) then souci(`{j.Name} est dans {id}, qui n'existe pas`) end
		if not id then for _, a in { "Folie", "ArmeImposee", "Equipe" } do if j:GetAttribute(a) ~= nil then souci(`{j.Name}, hors duel, a gardé {a}`) end end end
		if (Profil.donnees(j) and Profil.donnees(j).stats.trophees or 0) < 0 then souci(`{j.Name} a des trophées négatifs`) end
	end
	for _, b in Combattants.bots() do local id = b:GetAttribute("Duel") if id and not RS.Duels:FindFirstChild(id) then souci(`le bot {b.Name} est resté dans {id}`) end end
	for _, c in RS.Duels:GetChildren() do
		local etat = `{c:GetAttribute("Etat")} {c:GetAttribute("Manche")} {c:GetAttribute("Score1")}-{c:GetAttribute("Score2")}`
		local d = depuis[c]
		if not d then joues += 1 types[c:GetAttribute("Mode")] = (types[c:GetAttribute("Mode")] or 0) + 1 end
		if not d or d.etat ~= etat then depuis[c] = { etat = etat, t = F.horloge } d = depuis[c]
			if c:GetAttribute("Etat") == "EnCours" then
				local taille, equipes, humains = Modes.duel[c:GetAttribute("Mode")].equipe, { 0, 0 }, 0
				for _, x in Combattants.dans(c.Name) do local e = x:GetAttribute("Equipe") equipes[e] += 1 if x:IsA("Player") then humains += 1 end end
				if (equipes[1] ~= taille or equipes[2] ~= taille) and F.horloge - dernierDepart > 14 then souci(`{c.Name} ({c:GetAttribute("Mode")}) : {equipes[1]} contre {equipes[2]}`) end -- (sauf si quelqu'un vient de partir)
				if humains == 0 then souci(`{c.Name} continue sans aucun joueur`) end
			end
		elseif F.horloge - d.t > 200 then souci(`{c.Name} est bloqué en « {etat} »`) d.t = F.horloge end
	end
end
for _ = 1, actions do
	local x, j = math.random(), un(tous())
	if x < 0.34 then
		local m = un({ "1V1", "1V1", "2V2", "2V2", "Folie" }) noter(`{j.Name} cherche {m}`) F.dire(j, R, "chercher", m, un({ "Sas", "Ruelle", "" }), un({ "Pulsar", "Surprise", "" }))
	elseif x < 0.38 then
		noter(`{j.Name} coupe`) F.dire(j, R, "coupe", un({ "1V1", "2V2" }))
	elseif x < 0.5 then
		local a = un(tous()) if a ~= j then noter(`{j.Name} défie {a.Name}`) F.dire(j, R, "defier", a, un({ "1V1", "2V2", "Folie" }), "Sas", un({ "Aiguille", "" })) F.avancer(math.random() * 2) noter(`{a.Name} répond`) F.dire(a, R, "repondre", j, math.random() < 0.8) end
	elseif x < 0.56 then
		noter(`{j.Name} annule`) F.dire(j, R, "annuler")
	elseif x < 0.63 then
		noter(`{j.Name} abandonne`) dernierDepart = F.horloge F.dire(j, R, "quitter")
	elseif x < 0.7 then
		noter("revanche") for _, k in tous() do F.dire(k, R, "revanche", if math.random() < 0.8 then nil else false) end
	elseif x < 0.76 and j ~= J then
		noter(`{j.Name} quitte le jeu`) dernierDepart = F.horloge table.remove(autres, table.find(autres, j)) F.retirerJoueur(j) table.insert(parti, j.Name)
	elseif x < 0.82 and #parti > 0 then
		local nom = table.remove(parti, math.random(#parti)) noter(`{nom} arrive`) table.insert(autres, F.ajouterJoueur(nom))
	elseif x < 0.96 then
		-- des manches se terminent : une équipe entière tombe, ou tout le monde en même temps
		for _, c in RS.Duels:GetChildren() do if c:GetAttribute("Etat") == "EnCours" and math.random() < 0.8 then
			local e = math.random(0, 2) noter(`{c.Name} : équipe {e} tombe`)
			for _, k in Combattants.dans(c.Name) do if e == 0 or k:GetAttribute("Equipe") == e then local p = Combattants.personnage(k) local h = p and p:FindFirstChildOfClass("Humanoid") if h then h.Health = 0 end end end
		end end
	else
		F.dire(j, R, "dire", math.random(6))
	end
	F.avancer(math.random() * 2.5) controler()
end
-- tout le monde arrête : il ne doit rien rester
noter("fin") for _, j in tous() do F.dire(j, R, "annuler") F.dire(j, R, "quitter") end
F.avancer(45) controler()
if Duels.nombre() ~= 0 or #RS.Duels:GetChildren() ~= 0 or #WS.Duels:GetChildren() ~= 0 then souci(`il reste {Duels.nombre()} duels, {#RS.Duels:GetChildren()} états, {#WS.Duels:GetChildren()} arènes`) end
for _, b in Combattants.bots() do if b:GetAttribute("Duel") then souci("il reste un bot de duel") end end
-- et un duel normal marche encore
F.dire(J, R, "chercher", "1V1", "Sas") local t = F.horloge
while not (duelDe(J) and duelDe(J):GetAttribute("Etat") == "EnCours") and F.horloge - t < 40 do F.avancer(0.2) end
if not duelDe(J) or duelDe(J):GetAttribute("Etat") ~= "EnCours" then souci("un duel normal ne démarre plus") end
local detail = {} for m, k in types do table.insert(detail, `{m} {k}`) end
print(`  graine {graine} : {actions} actions, {joues} duels ({table.concat(detail, ", ")}), {math.floor(F.horloge)} s de jeu`)
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
