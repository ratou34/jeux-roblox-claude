-- 📉 LA QUALITÉ : ce qui reste allumé ou visible à chaque niveau, et la baisse automatique quand le jeu rame
--   TACTILE=1 lune run tests/qualite.luau build/Hookshot.rbxlx Carte pieces.json   (TACTILE=1 : un téléphone)
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local F = require("./faux_roblox").creer(process.args[1])
if process.args[3] then F.pieces = serde.decode("json", fs.readFile(process.args[3])) end
local ratees = 0
local function verifier(ok, texte) print(`  {if ok then "✅" else "❌"} {texte}`) if not ok then ratees += 1 end end
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
if process.args[2] then F.requerirServeur(RS.Shared.Config).CARTE_DEPART = process.args[2] end
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(4)
local Reglages = F.requerirClient(F.client.Reglages)
local tactile = process.env.TACTILE == "1"

verifier(Reglages.niveau() == (if tactile then 1 else 0), `au départ : qualité {if tactile then "moyenne sur un téléphone" else "haute sur un ordinateur"}`)

local function compter()
	local n = { lampes = 0, caches = 0, solides = 0, particules = 0 }
	for _, d in WS.Arene:GetDescendants() do
		if d:IsA("Light") then if d.Enabled then n.lampes += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then n.particules += 1 end
		elseif d:IsA("BasePart") and (d.LocalTransparencyModifier or 0) > 0.5 then
			n.caches += 1
			if d.CanCollide then n.solides += 1 end
		end
	end
	return n
end
local mesures = {}
for i, nom in { "Haute", "Moyenne", "Basse" } do
	Reglages.changer(Reglages.cleQualite, nom) F.avancer(4)
	local n = compter() mesures[i] = n
	print(`     {nom} : {n.lampes} lumières allumées, {n.particules} jets de particules, {n.caches} petits objets lointains cachés`)
	verifier(Reglages.niveau() == i - 1 and n.solides == 0, `{nom} : rien de solide n'est caché`)
	verifier(F.service("Lighting").GlobalShadows == (i == 1), `{nom} : ombres du soleil {if i == 1 then "allumées" else "éteintes"}`)
end
verifier(mesures[2].lampes <= mesures[1].lampes and mesures[2].lampes <= 24 and mesures[3].lampes <= 10, "de moins en moins de lumières")
verifier(mesures[3].caches >= mesures[2].caches and mesures[2].caches >= mesures[1].caches and mesures[3].particules == 0, "de moins en moins de petits décors")
Reglages.changer(Reglages.cleQualite, "Haute") F.avancer(5)
local retour = compter()
verifier(retour.lampes >= mesures[1].lampes * 0.8 and retour.particules >= mesures[1].particules * 0.8, `retour en Haute : tout se rallume ({retour.lampes} lumières, {retour.particules} jets)`)

-- en « Auto », un appareil qui rame descend d'un cran à la fois, jusqu'à Basse ; choisie à la main, la qualité ne bouge pas
F.avancer(16, 1 / 15) verifier(Reglages.niveau() == 0, "Haute choisie à la main : on n'y touche pas")
Reglages.changer(Reglages.cleQualite, "Auto") F.avancer(0.2) local depart = Reglages.niveau()
F.avancer(14, 1 / 60) verifier(Reglages.niveau() == depart, "à 60 images par seconde, rien ne change")
if tactile then F.avancer(14, 1 / 30) verifier(Reglages.niveau() == depart, "un téléphone bloqué à 30 images par seconde ne rame pas") end
local unPeu = if tactile then 24 else 34
F.avancer(16, 1 / unPeu) verifier(Reglages.niveau() == depart + 1, `à {unPeu} images par seconde, la qualité baisse d'un cran`)
F.avancer(12, 1 / 60)
if Reglages.niveau() < 2 then F.avancer(7, 1 / 15) verifier(Reglages.niveau() == depart + 2, "à 15 images par seconde, elle baisse dès la première période") end
F.avancer(20, 1 / 15) verifier(Reglages.niveau() == 2, "et elle s'arrête à Basse")
-- une deuxième chance, au calme, une seule fois
local Etat = F.requerirClient(F.client.Etat)
F.avancer(50, 1 / 60) verifier(Reglages.niveau() == 2, "redevenu fluide : rien ne change en pleine action")
Etat.menuOuvert = true F.avancer(0.2) Etat.menuOuvert = false
verifier(Reglages.niveau() == 1, "au menu, la qualité remonte d'un cran")
F.avancer(50, 1 / 60) Etat.menuOuvert = true F.avancer(0.2) Etat.menuOuvert = false
verifier(Reglages.niveau() == 1, "une seule fois")
for _, e in F.erreurs do print("  💥 " .. e) end
verifier(#F.erreurs == 0, "aucune erreur")
process.exit(if ratees > 0 then 1 else 0)
