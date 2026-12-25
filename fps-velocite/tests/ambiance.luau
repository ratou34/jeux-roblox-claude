-- 🌧️ L'ambiance des arènes : ombres au pied des murs, pluie et neige, traces de balles, ombres rondes, et le mode téléphone.
--   [TACTILE=1 ECRAN=667x375] lune run tests/ambiance.luau build/Hookshot.rbxlx [arène, 1, 2 ou -] [pieces.json ou -] [fichier.json : la vue 3D]
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local F = require("./faux_roblox").creer(process.args[1])
if process.args[3] and process.args[3] ~= "-" then F.pieces = serde.decode("json", fs.readFile(process.args[3])) end
local photo, ecrire = require("./photo")(F, process.args[4] or "-")
local V3 = require("@lune/roblox").Vector3
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local tactile = process.env.TACTILE == "1"
local Reglages = F.requerirClient(F.client.Reglages)
if not tactile then Reglages.changer(Reglages.cleQualite, "Haute") end -- (le test avance à 30 images par seconde : « Auto » baisserait la qualité)
local arenes = F.requerirServeur(RS.Shared.ArenesDuel).ORDRE
if process.args[2] and process.args[2] ~= "-" then arenes = { process.args[2] } end
local Lighting = F.service("Lighting")
local function compter(classe, nom) local n = 0 for _, d in WS.Ambiance:GetDescendants() do if d:IsA(classe) and (not nom or d.Name == nom) then n += 1 end end return n end
if process.args[2] and tonumber(process.args[2]) then local moitie = {} for i, a in F.requerirServeur(RS.Shared.ArenesDuel).ORDRE do if i % 2 == tonumber(process.args[2]) % 2 then table.insert(moitie, a) end end arenes = moitie end -- (1 ou 2 : une arène sur deux)
for _, arene in arenes do
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(6)
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel") or "?")
	if not c then verifier(false, arene .. " : pas de duel") continue end
	local n, jet = compter("Beam"), WS.Ambiance.Temps.ParticleEmitter
	if tactile then
		verifier(n == 0 and not jet.Enabled and compter("Part", "OmbreRonde") >= 2, `{arene}, téléphone : ni ombres de murs ni pluie, mais {compter("Part", "OmbreRonde") / 2} ronds sous les pieds`)
	else
		-- chaque ombre est couchée sur le sol, part du mur et s'éloigne de lui
		local mal, pire = 0, 0
		local filtre = { FilterDescendantsInstances = { WS.Duels }, FilterType = "Include" }
		for _, d in WS.Ambiance:GetDescendants() do
			if d:IsA("Beam") then
				local a, b = d.Attachment0.WorldCFrame, d.Attachment1.WorldCFrame
				local sens = b.Position - a.Position
				local sol = WS:Raycast((a.Position + b.Position) / 2 + V3.new(0, 1, 0), V3.new(0, -3, 0), filtre)
				if math.abs(sens.Y) > 0.01 or math.abs(a.UpVector.Y) > 0.01 or math.abs(a.UpVector:Dot(sens.Unit)) > 0.01 or a.LookVector:Dot(sens.Unit) < 0.99 then mal += 1 end
				if not sol or math.abs(sol.Position.Y - a.Position.Y) > 0.3 then pire += 1 end
			end
		end
		verifier(n >= 20 and n <= 520 and mal == 0 and pire <= n * 0.1, `{arene} : {n} ombres au pied des murs, couchées au sol ({pire} au-dessus du vide)`)
		verifier(jet.Rate > 0 and compter("Part", "OmbreRonde") == 0, `{arene} : {jet.Rate} particules par seconde autour de la caméra`)
	end
	photo(arene)
	if arene ~= arenes[#arenes] then F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9) end
end
local ombres = 0 for _, d in WS.Duels:GetDescendants() do if d:IsA("Light") and d.Shadows then ombres += 1 end end
verifier(if tactile then ombres == 0 else ombres >= 1 and ombres <= 8, `{ombres} lampes font des ombres`)
-- une balle dans un mur
local Traces = F.requerirClient(F.client.Traces)
local r = J.Character.HumanoidRootPart
local sol = WS:Raycast(r.Position, V3.new(0, -10, 0), { FilterDescendantsInstances = { WS.Duels }, FilterType = "Include" })
local function marques() local n = 0 for _, p in WS.Traces:GetChildren() do if p.Position.Y < 5000 and p.Transparency < 1 then n += 1 end end return n end
for _ = 1, 60 do Traces.poser(sol.Position, V3.new(0.2, 1, 0)) end F.avancer(0.1)
verifier(#WS.Traces:GetChildren() == (if tactile then 0 else 96), `60 balles : {#WS.Traces:GetChildren() / 2} traces au maximum`)
Traces.poser(sol.Position + V3.new(0, 30, 0), V3.new(0, 1, 0)) F.avancer(10)
verifier(marques() == 0, "les traces s'effacent")
-- la qualité
if not tactile then
	local haute = Lighting.EnvironmentSpecularScale
	Reglages.changer(Reglages.cleQualite, "Basse") F.avancer(2)
	verifier(compter("Beam") == 0 and not WS.Ambiance.Temps.ParticleEmitter.Enabled and compter("Part", "OmbreRonde") >= 2 and Lighting.EnvironmentSpecularScale < haute, "en Basse : plus d'ombres de murs ni de pluie, des ronds sous les pieds")
	Reglages.changer(Reglages.cleQualite, "Moyenne") F.avancer(3)
	verifier(compter("Beam") > 10, `en Moyenne : {compter("Beam")} ombres`)
else
	Reglages.changer(Reglages.cleQualite, "Haute") F.avancer(3)
	verifier(compter("Beam") > 20 and compter("Part", "OmbreRonde") == 0 and not Reglages.telephone(), "Haute choisie sur un bon téléphone : la même image que sur ordinateur")
end
F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(9)
verifier(not WS.Ambiance.Temps.ParticleEmitter.Enabled and compter("Part", "OmbreRonde") == 0, "au menu : plus rien ne tourne")
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
ecrire()
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
