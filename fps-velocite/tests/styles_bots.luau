-- 🎭 Les styles des bots en duel : chacun doit vraiment jouer différemment, et finir ses manches.
--   lune run tests/styles_bots.luau build/Hookshot.rbxlx [duels par style] [fonceur,tireur…]
-- Le joueur court d'un côté à l'autre sans tirer ni mourir ; on mesure où le bot se bat et combien il vole.
local process = require("@lune/process")
local V = require("@lune/roblox").Vector3.new
local F = require("./faux_roblox").creer(process.args[1])
local duels = tonumber(process.args[2]) or 3
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J = F.service("ReplicatedStorage"), F.joueur
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
local Styles = F.requerirServeur(RS.Shared.StylesBots)
local ARENES = { "Ruelle", "Terrasse", "Fournaise", "Sanctuaire", "Sas", "Anneau" }
local mesures = {}
-- (les bots des trois premiers duels n'ont pas de style)
F.requerirServeur(F.service("ServerScriptService").Serveur.Profil).fixer(J, "duels", 10)
for _, s in Styles.liste do mesures[s.id] = { duels = 0, d = 0, n = 0, air = 0, armes = {}, soin = 0 } end
local tous = table.clone(Styles.liste)
local voulus = string.split(process.args[3] or "fonceur,acrobate,tireur,malin", ",")
for i = 1, duels * #voulus do
	table.clear(Styles.liste) -- (un seul style à la fois)
	for _, s in tous do if s.id == voulus[(i - 1) % #voulus + 1] then table.insert(Styles.liste, s) end end
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", ARENES[(i - 1) // #voulus % #ARENES + 1])
	local t = F.horloge while not J:GetAttribute("Duel") and F.horloge - t < 10 do F.avancer(0.2) end
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel"))
	t = F.horloge while c:GetAttribute("Etat") ~= "EnCours" and F.horloge - t < 14 do F.avancer(0.2) end
	local bot for _, b in Combattants.bots() do if b:GetAttribute("Duel") == c.Name then bot = b end end
	local m = mesures[bot:GetAttribute("Style")]
	m.duels += 1
	t = F.horloge
	while c:GetAttribute("Etat") == "EnCours" and F.horloge - t < 28 do
		F.avancer(0.1)
		local p, moi = Combattants.personnage(bot), J.Character
		if not p or not moi or p.Humanoid.Health <= 0 then break end
		moi.Humanoid.Health = 100
		if F.horloge - t > 5 then
			local r = p.HumanoidRootPart
			m.n += 1 m.d += (r.Position - moi.HumanoidRootPart.Position).Magnitude
			if p.Humanoid.FloorMaterial.Name == "Air" or math.abs(r.AssemblyLinearVelocity.Y) > 8 then m.air += 1 end
			local a = Combat.arme(bot) m.armes[a] = (m.armes[a] or 0) + 1
		end
	end
	F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(1.5)
end
table.clear(Styles.liste) for _, s in tous do table.insert(Styles.liste, s) end
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
for _, s in Styles.liste do
	local m = mesures[s.id]
	if m.n > 0 then
		m.d /= m.n m.air /= m.n
		local armes = "" for nom, n in m.armes do armes ..= string.format(" %s %d %%", nom, n / m.n * 100) end
		print(string.format("  %-9s %d duels  distance %.0f  en l'air %.0f %%  %s", s.nom, m.duels, m.d, m.air * 100, armes))
	end
end
local f, a, t = mesures.fonceur, mesures.acrobate, mesures.tireur
if f.n > 0 and t.n > 0 then verifier(f.d < t.d - 6, "le fonceur se bat plus près que le tireur") end
if a.n > 0 and t.n > 0 then verifier(a.air > t.air, "l'acrobate est plus souvent en l'air que le tireur") end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
