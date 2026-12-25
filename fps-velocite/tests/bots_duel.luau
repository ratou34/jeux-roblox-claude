-- 🤖 Des bots en duel dans une arène (2V2, avec un joueur immobile à couvert) : bougent-ils, se trouvent-ils,
-- finissent-ils les manches avant la mort subite ?
--   lune run tests/bots_duel.luau build/Hookshot.rbxlx <arène> [manches] [graine] [règle de la Folie du jour]
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local arene, manches = process.args[2] or "Ruelle", tonumber(process.args[3]) or 3
math.randomseed(tonumber(process.args[4]) or 1)
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, ws = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local ArenesDuel = F.requerirServeur(RS.Shared.ArenesDuel)
-- (un joueur qui a déjà joué : face à un débutant, les bots tapent exprès moins fort et la manche dure)
local Profil = F.requerirServeur(F.service("ServerScriptService").Serveur.Profil)
Profil.donnees(J).stats.elims = 100 Profil.envoyer(J)
F.dire(J, RS.Remotes.Duel, "chercher", "2V2", arene) F.avancer(4)
local id = J:GetAttribute("Duel")
local c = id and RS.Duels:FindFirstChild(id)
if not c then print("❌ pas de duel") process.exit(1) end
local function etat() return c:GetAttribute("Etat") end
local folie = process.args[5] and F.requerirServeur(RS.Shared.Folies).liste[process.args[5]]
local soucis, distance, temps, arrets, tombes = 0, 0, 0, 0, 0
local durees = {}
local premier = {} -- quand le premier dégât arrive
while #durees < manches do
	local t0 = F.horloge
	while etat() ~= "EnCours" and F.horloge - t0 < 14 do F.avancer(0.2) end
	if etat() ~= "EnCours" then break end
	if folie then for _, b in Combattants.dans(id) do b:SetAttribute("Folie", folie.id) b:SetAttribute("ArmeImposee", folie.arme) end end
	local debut, avant, fixe, touche = F.horloge, {}, {}, nil
	while etat() == "EnCours" and F.horloge - debut < 130 do
		F.avancer(0.2)
		for _, b in Combattants.dans(id) do
			local p = Combattants.personnage(b)
			local r, h = p and p:FindFirstChild("HumanoidRootPart"), p and p:FindFirstChildOfClass("Humanoid")
			if b ~= J and r and h and h.Health > 0 then
				if h.Health < 100 and not touche then touche = F.horloge - debut end
				local x = r.Position
				if avant[b] then
					local d = (x - avant[b]).Magnitude
					distance += d temps += 0.2
					fixe[b] = if d < 0.3 then (fixe[b] or 0) + 0.2 else 0
					if fixe[b] > 4 and fixe[b] < 4.21 then arrets += 1 end
				end
				avant[b] = x
				if x.Y < -30 then tombes += 1 end
			end
		end
	end
	table.insert(durees, F.horloge - debut) table.insert(premier, touche or -1)
end
local moyenne = 0 for _, d in durees do moyenne += d / #durees end
local texte = {} for i, d in durees do table.insert(texte, string.format("%.0f s (premier dégât %.0f s)", d, premier[i])) end
print(string.format("%s : manches %s", arene, table.concat(texte, ", ")))
print(string.format("  vitesse moyenne %.1f studs/s, arrêts de plus de 4 s : %d, chutes : %d", distance / math.max(0.1, temps), arrets, tombes))
if #durees < manches then soucis += 1 print("  ❌ une manche n'a pas commencé") end
if distance / math.max(0.1, temps) < 8 then soucis += 1 print("  ❌ les bots bougent trop peu") end
if moyenne > 60 then soucis += 1 print("  ❌ les bots ne se trouvent pas") end
if tombes > 0 then soucis += 1 print("  ❌ des bots tombent") end
for i, x in F.erreurs do if type(i) == "number" then soucis += 1 print("  💥 " .. x) end end
print(if soucis == 0 then "OK" else `{soucis} soucis`)
if soucis > 0 then process.exit(1) end
