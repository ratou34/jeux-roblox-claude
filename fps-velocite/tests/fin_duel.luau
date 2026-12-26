-- 🏁 L'écran de fin, perdu puis gagné : le vainqueur en 3D (l'adversaire, ou soi), et la teinte du fond
--   [TACTILE=1 ECRAN=667x375] lune run tests/fin_duel.luau build/Hookshot.rbxlx [ecrans.json] [pieces.json]
local process = require("@lune/process")
local tactile, rate = process.env.TACTILE == "1", 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
for _, gagner in { false, true } do
	local F = require("./faux_roblox").creer(process.args[1])
	if process.args[3] then F.pieces = require("@lune/serde").decode("json", require("@lune/fs").readFile(process.args[3])) end
	local photo, ecrire = require("./photo")(F, if process.args[2] then process.args[2] .. (if gagner then ".gagne" else ".perdu") else "-")
	F.magasin, F.studio = {}, false
	F.demarrerServeur() F.connecter() F.avancer(3)
	local RS, J, Etat = F.service("ReplicatedStorage"), F.joueur, F.requerirClient(F.client.Etat)
	local C = F.requerirServeur(RS.Shared.Combattants)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", "Ruelle")
	local t = 0
	while not Etat.resultatOuvert and t < 500 do
		F.avancer(0.5) t += 0.5
		for _, b in C.dans(tostring(J:GetAttribute("Duel"))) do
			local p = C.personnage(if gagner then b else J)
			local h = p and p:FindFirstChildOfClass("Humanoid")
			if b ~= J and h and t % 6 == 0 then h:TakeDamage(500) end
		end
	end
	F.avancer(3.5) photo("fin") ecrire()
	local gui = J.PlayerGui.ResultatDuel
	local bloc, teinte = gui:FindFirstChild("Heros", true), gui:FindFirstChild("Teinte", true).BackgroundColor3
	local tete = bloc.Visible and bloc:FindFirstChild("Head", true)
	verifier(Etat.resultatOuvert and (tete ~= false and tete ~= nil) == not tactile, `{if gagner then "victoire" else "défaite"} : le vainqueur est montré ({if tete then "oui" else "non"})`)
	if tete then verifier((tete.Parent:FindFirstChild("Armure", true) ~= nil) == not gagner, if gagner then "c'est le joueur" else "c'est l'adversaire, avec son armure") end
	verifier((teinte.R > teinte.B) == not gagner, "le fond est teinté comme il faut")
	for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
end
print(if rate == 0 then "OK" else `{rate} problèmes`)
if rate > 0 then process.exit(1) end
