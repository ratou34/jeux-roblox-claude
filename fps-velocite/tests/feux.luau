-- 🎆 Les feux d'artifice du Nouvel An : du 27 décembre au 3 janvier seulement, au-dessus des murs, à l'accueil aussi ; jamais sur téléphone.
--   [TACTILE=1 ECRAN=667x375] lune run tests/feux.luau build/Hookshot.rbxlx [pieces.json]
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local Faux = require("./faux_roblox")
local rate = 0
local tactile = process.env.TACTILE == "1"
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function essai(quand, attendu, nom)
	local F = Faux.creer(process.args[1])
	if process.args[2] then F.pieces = serde.decode("json", fs.readFile(process.args[2])) end
	F.magasin, F.studio = {}, false
	F.temps = quand - 1766400000
	F.demarrerServeur() F.connecter() F.avancer(3)
	local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
	if not tactile then local R = F.requerirClient(F.client.Reglages) R.changer(R.cleQualite, "Haute") end
	local function fusees() local l = {} for _, d in WS:GetDescendants() do if d.Name == "Fusee" then table.insert(l, d) end end return l end
	F.avancer(2)
	if F.pieces and not tactile then verifier((#fusees() > 0) == attendu, `{nom} : {#fusees()} fusées derrière la ville de l'accueil`) end
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Ruelle") F.avancer(8)
	local c = RS.Duels:FindFirstChild(J:GetAttribute("Duel")):GetAttribute("Centre")
	local l = {}
	for _, x in fusees() do if x.Parent.Parent == WS then table.insert(l, x) end end
	verifier(#l == (if attendu and not tactile then 5 else 0), `{nom} : {#l} fusées au-dessus de l'arène`)
	if #l > 0 then
		local haut, dedans, monte = 0, 0, 0
		for _ = 1, 100 do
			F.avancer(0.1)
			for _, x in l do
				local v = x.Position - c
				haut = math.max(haut, v.Y)
				if x.ParticleEmitter.Enabled then monte += 1 end
				if v.Magnitude > 1 and (v * Vector3_XZ()).Magnitude < 80 and v.Y > 0 and x.Position.Magnitude > 1 then dedans += 1 end
			end
		end
		verifier(monte > 10 and haut > 85 and haut < 135, string.format("elles montent (%d mesures) et éclatent à %.0f studs au plus", monte, haut))
		verifier(dedans == 0, "aucune ne passe dans l'arène")
		F.dire(J, RS.Remotes.Duel, "quitter") F.avancer(3)
		local reste = 0 for _, x in fusees() do if x.Parent.Parent == WS then reste += 1 end end
		verifier(reste == 0, "au menu : celles de l'arène sont rangées")
	end
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
function Vector3_XZ() return require("@lune/roblox").Vector3.new(1, 0, 1) end
essai(1798329600 - 3600, false, "26 décembre")
essai(1798329600 + 4 * 86400, true, "31 décembre")
essai(1799020800 + 60, false, "4 janvier")
print(if rate == 0 then "OK" else `{rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
