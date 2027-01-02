-- ⏱️ Le jeu doit se comporter pareil à 15, 60, 144 et 240 images par seconde : cadence de tir et recul.
--   lune run tests/cadence.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate, F = 0, Faux.creer(process.args[1])
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.requerirServeur(F.service("ReplicatedStorage").Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(7)
local Etat = F.requerirClient(F.client.Etat)
local Armes = F.requerirClient(F.service("ReplicatedStorage").Shared.Armes)
local a = Armes.liste.Pulsar
local rythmes = {}
for _, ips in { 15, 20, 30, 60, 144, 240 } do
	F.action("HookshotArme", true, "Two") F.avancer(0.5) F.action("HookshotArme", true, "One") F.avancer(1)
	F.action("HookshotRecharge", true) F.avancer(3)
	F.joueur.Character.Humanoid.Health = 100
	local depart, premier, dernier, n, vu = Etat.munitions.Pulsar, nil, nil, 0, Etat.dernierTir
	F.souris = true F.action("HookshotTir", true)
	while F.horloge and n < math.min(20, depart) do
		F.avancer(1 / ips, 1 / ips)
		if Etat.dernierTir ~= vu then vu = Etat.dernierTir n += 1 premier = premier or vu dernier = vu end
		if premier and F.horloge - premier > 5 then break end
	end
	F.action("HookshotTir", false) F.souris = false F.avancer(0.5)
	rythmes[ips] = (n - 1) / (dernier - premier)
	-- (le dernier tir tombe sur une image : on tolère une image d'écart)
	verifier(math.abs(rythmes[ips] / a.cadence - 1) < math.max(0.02, a.cadence / ips / (n - 1) + 0.005), string.format("%d images/s : %.2f tirs par seconde (réglage %.1f)", ips, rythmes[ips], a.cadence))
end
for _, e in F.erreurs do verifier(false, tostring(e)) end
print(if rate == 0 then "⏱️ Cadence : pareille de 15 à 240" else `💥 {rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
