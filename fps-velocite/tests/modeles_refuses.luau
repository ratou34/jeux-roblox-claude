-- 📥 Les modèles 3D : Roblox qui a des ratés, ou qui refuse (mauvais compte dans Studio).
--   lune run tests/modeles_refuses.luau build/Hookshot.rbxlx pieces.json
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local function lancer(o)
	local F = Faux.creer(process.args[1])
	for k, v in o do F[k] = v end
	F.pieces = serde.decode("json", fs.readFile(process.args[2]))
	local ids = F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).ARMES_3D.ID_SKINS
	for k = 2, 8 do F.pieces[tostring(ids[k])] = F.pieces[tostring(k)] end
	F.demarrerServeur() F.connecter() F.avancer(22, 0.1)
	return F, table.concat(F.textes(), "|"), F.service("ReplicatedStorage")
end
do -- mauvais compte
	local F, textes, RS = lancer({ refusModele = "User is not authorized to access Asset.", createur = { CreatorType = "User", CreatorTargetId = 999, Name = "LeProprio" } })
	verifier(RS:GetAttribute("EtatArmes") == "probleme", "le refus est vu")
	verifier(textes:find("au compte LeProprio, mais Studio est connecté avec " .. F.joueur.Name, 1, true) ~= nil, "le menu dit quel compte il faut : " .. tostring(RS:GetAttribute("MessageArmes")))
	verifier(RS:GetAttribute("MessageDecors"):find("LeProprio", 1, true) ~= nil, "pareil pour les décors")
	verifier(F.essaisModele <= 12, `on n'insiste pas pour rien ({F.essaisModele} essais)`)
	verifier(F.joueur.PlayerGui:FindFirstChild("MenuHookshot") ~= nil and textes:find("1V1", 1, true) ~= nil, "le jeu marche quand même")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
do -- bon compte, autre refus
	local F, _, RS = lancer({ refusModele = "HTTP 500", createur = { CreatorType = "User", CreatorTargetId = 0, Name = "X" } })
	verifier(RS:GetAttribute("MessageDecors") ~= "" and F.essaisModele > 12, `panne de Roblox : plusieurs essais ({F.essaisModele})`)
end
do -- un raté passager
	local F, _, RS = lancer({ ratesModele = 5 })
	verifier(RS:GetAttribute("EtatArmes") == "ok" and RS:GetAttribute("MessageDecors") == "", "ratés passagers : tout finit par arriver")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
