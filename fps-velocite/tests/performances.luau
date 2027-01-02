-- ⚡ Ce que coûte le jeu : objets par carte, et travail du joueur à chaque image (12 s de combat dans le faux Roblox)
--   lune run tests/performances.luau build/Hookshot.rbxlx Carte pieces.json
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
if process.args[3] then F.pieces = serde.decode("json", fs.readFile(process.args[3])) local ids = F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).ARMES_3D.ID_SKINS for k = 2, 8 do if ids[k] then F.pieces[tostring(ids[k])] = F.pieces[tostring(k)] end end end
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
F.requerirServeur(RS.Shared.Config).CARTE_DEPART = process.args[2]
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(6)
local n = { parts = 0, ombres = 0, transparentes = 0, neon = 0, lumieres = 0, lumieresOmbre = 0, emetteurs = 0, collisions = 0 }
for _, d in WS.Arene:GetDescendants() do
	if d:IsA("BasePart") then
		n.parts += 1
		if d.CastShadow then n.ombres += 1 end
		if d.Transparency > 0.02 and d.Transparency < 0.98 then n.transparentes += 1 end
		if d.Material.Name == "Neon" then n.neon += 1 end
		if d.CanCollide then n.collisions += 1 end
	elseif d:IsA("Light") then n.lumieres += 1 if d.Shadows then n.lumieresOmbre += 1 end
	elseif d:IsA("ParticleEmitter") then n.emetteurs += 1 end
end
print(process.args[2], serde.encode("json", n))
-- combat
F.compteurs = { crees = 0, ecrits = 0 }
F.rayons = 0
F.souris = true F.action("HookshotTir", true)
local t0 = os.clock()
F.avancer(12, 1 / 60)
local images = 12 * 60
print(string.format("   par image : %.1f rayons (serveur + joueur), %.1f objets créés, %.0f propriétés écrites, %.2f ms dans le simulateur", F.rayons / images, F.compteurs.crees / images, F.compteurs.ecrits / images, (os.clock() - t0) / images * 1000))
local par = {}
for k, v in F.compteurs do if type(v) == "number" and string.find(k, "[.:]") then table.insert(par, { k, v / images }) end end
table.sort(par, function(a, b) return a[2] > b[2] end)
for i = 1, 14 do if par[i] then print(string.format("     %-34s %.1f", par[i][1], par[i][2])) end end
for _, e in F.erreurs do print(e) end
