-- 🛡️ Un tricheur envoie n'importe quoi au serveur : rien ne doit faire de dégâts, ni planter.
--   lune run tests/triche.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Faux = require("./faux_roblox")
local V = roblox.Vector3
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local F = Faux.creer(process.args[1])
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(2) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(7)
local J, R = F.joueur, RS.Remotes
local Combattants = F.requerirServeur(RS.Shared.Combattants)
local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
local Armes = F.requerirServeur(RS.Shared.Armes)
local NAN, INF = 0 / 0, math.huge
local nan3 = V.new(NAN, NAN, NAN)
F.dire(J, R.ChangerArme, "Pulsar") F.avancer(1)

local function victime()
	for _, c in Combattants.bots() do
		local p = Combattants.personnage(c)
		if p and p.Humanoid.Health > 0 then
			for _, e in p:GetChildren() do if e:IsA("ForceField") then e:Destroy() end end
			return p
		end
	end
	return nil
end
-- tire une fois sur un bot tenu à `ecart` du joueur ; rend les dégâts reçus
local function essai(faire, ecart)
	local p = victime()
	if not p then error("aucun bot vivant") end
	J.Character.Humanoid.Health = 100
	p.Humanoid.Health = 100
	local tete = J.Character.Head.Position
	p.HumanoidRootPart.CFrame = roblox.CFrame.new(tete + (ecart or V.new(0, 30, 0)))
	F.dire(J, R.Recharger, "Pulsar") F.avancer(2.5)
	p.Humanoid.Health = 100
	p.HumanoidRootPart.CFrame = roblox.CFrame.new(tete + (ecart or V.new(0, 30, 0)))
	faire(J.Character.Head.Position, p.HumanoidRootPart, p)
	local perdu = 100 - p.Humanoid.Health
	F.avancer(0.2)
	return perdu
end

print("Tirs")
verifier(Combat.enCours(J), "la partie est en cours")
-- d'abord un vrai tir : sinon ce test ne prouverait rien
local vrai = essai(function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = (r.Position - o).Unit, p = r, x = r.Position } }) end)
verifier(vrai > 0, string.format("un tir honnête fait des dégâts (%.0f)", vrai))
local TRICHES = {
	["impact NaN"] = function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = (r.Position - o).Unit, p = r, x = nan3 } }) end,
	["direction NaN"] = function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = nan3, p = r, x = r.Position } }) end,
	["direction et impact NaN"] = function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = nan3, p = r, x = nan3 } }) end,
	["départ NaN"] = function(_, r) F.dire(J, R.Tirer, "Pulsar", nan3, { { d = V.new(0, 1, 0), p = r, x = r.Position } }) end,
	["tout NaN"] = function(_, r) F.dire(J, R.Tirer, "Pulsar", nan3, { { d = nan3, p = r, x = nan3 } }) end,
	["impact infini"] = function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = V.new(0, 1, 0), p = r, x = V.new(INF, INF, INF) } }) end,
	["départ collé à la cible"] = function(_, r) F.dire(J, R.Tirer, "Pulsar", r.Position - V.new(0, 2, 0), { { d = V.new(0, 1, 0), p = r, x = r.Position } }) end,
	["départ loin, en annonçant une vitesse énorme"] = function(_, r)
		local corps = J.Character.HumanoidRootPart
		corps.AssemblyLinearVelocity = V.new(9000, 0, 0)
		F.dire(J, R.Tirer, "Pulsar", r.Position - V.new(0, 2, 0), { { d = V.new(0, 1, 0), p = r, x = r.Position } })
		corps.AssemblyLinearVelocity = V.zero
	end,
	["tir dans le dos"] = function(o, r) F.dire(J, R.Tirer, "Pulsar", o, { { d = -(r.Position - o).Unit, p = r, x = r.Position } }) end,
	["arme qu'on ne tient pas"] = function(o, r) F.dire(J, R.Tirer, "Aiguille", o, { { d = (r.Position - o).Unit, p = r, x = r.Position } }) end,
	["n'importe quoi"] = function(o, r) for _, x in { 1, "x", true, {}, { 1 }, { { d = 1, p = 2, x = 3 } }, { { p = r } } } do F.dire(J, R.Tirer, "Pulsar", o, x) F.dire(J, R.Tirer, x, x, x) end end,
}
for nom, f in TRICHES do verifier(essai(f, V.new(0, 45, 0)) == 0, nom .. " : aucun dégât") end
local dix = essai(function(o, r)
	local x = { d = (r.Position - o).Unit, p = r, x = r.Position }
	F.dire(J, R.Tirer, "Pulsar", o, { x, x, x, x, x, x, x, x, x, x })
end)
verifier(dix <= vrai + 0.01, string.format("dix impacts pour une balle : un seul compte (%.0f)", dix))
local rafale = essai(function(o, r) for _ = 1, 20 do F.dire(J, R.Tirer, "Pulsar", o, { { d = (r.Position - o).Unit, p = r, x = r.Position } }) end end)
-- (une connexion irrégulière livre parfois deux ou trois balles honnêtes d'un coup : voir connexion_lente.luau)
verifier(rafale <= vrai * 3 + 0.01, string.format("vingt tirs au même instant : trois au plus comptent (%.0f)", rafale))
-- cette avance ne se cumule pas : en tirant à chaque image, on ne dépasse pas la vraie cadence
for _, nom in Armes.ORDRE do
	local arme = Armes.liste[nom]
	J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 1e6, 1e6
	F.dire(J, R.ChangerArme, nom) F.avancer(0.5) F.dire(J, R.Recharger) F.avancer(4)
	Combat.remettreVisee(J)
	local duree = math.min(2.6, (arme.chargeur - 1) / arme.cadence)
	for _ = 1, math.floor(duree * 60) do
		local o = J.Character.Head.Position
		F.dire(J, R.Tirer, nom, o, if arme.type == "Roquette" then V.new(0, 1, 0) else { { d = V.new(0, 1, 0) } })
		F.avancer(1 / 60, 1 / 60)
	end
	local tirs, permis = Combat.visee(J).tirs, 1 + (duree + 0.2) * arme.cadence * 1.035
	verifier(tirs >= 2 and tirs <= permis, string.format("%s, un tir par image pendant %.1f s : %d comptent (au plus %.1f)", nom, duree, tirs, permis))
end
-- et recharger ne va pas plus vite non plus
F.dire(J, R.ChangerArme, "Pulsar") F.avancer(1)
local function vider() for _ = 1, 400 do F.dire(J, R.Tirer, "Pulsar", J.Character.Head.Position, { { d = V.new(0, 1, 0) } }) F.avancer(1 / 60, 1 / 60) end end
vider() Combat.remettreVisee(J) F.dire(J, R.Recharger)
local attente = 0
while Combat.visee(J).tirs == 0 and attente < 5 do
	F.dire(J, R.Tirer, "Pulsar", J.Character.Head.Position, { { d = V.new(0, 1, 0) } }) F.avancer(1 / 60, 1 / 60) attente += 1 / 60
end
verifier(attente > Armes.liste.Pulsar.rechargement - 0.25 and attente < 5, string.format("rechargement : %.2f s avant de pouvoir retirer (réglage %.1f)", attente, Armes.liste.Pulsar.rechargement))
J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 100, 100

print("Roquettes, grappin, mouvements, signaux")
F.dire(J, R.ChangerArme, "Comete") F.avancer(1)
F.dire(J, R.Tirer, "Comete", J.Character.Head.Position, nan3) F.avancer(1.5)
F.dire(J, R.Tirer, "Comete", nan3, V.new(0, 1, 0)) F.avancer(1.5)
F.dire(J, R.Grappin, nan3) F.dire(J, R.Grappin, "x")
for _, x in { NAN, "triche", {}, true } do F.dire(J, R.Mouvement, x) F.dire(J, R.Signal, x) F.dire(J, R.ChangerArme, x) F.dire(J, R.Recharger, x) F.dire(J, R.Vote, x, x) end
F.avancer(1)
verifier(true, "aucune demande absurde ne plante")

print("Duels et entraînement")
local eclats, trophees = J:GetAttribute("Eclats"), J:GetAttribute("Trophees")
for _, quoi in { "chercher", "annuler", "defier", "repondre", "revanche", "quitter", "victoire", NAN, {}, true } do
	for _, a in { NAN, INF, -1, "x", {}, true, J, nan3 } do F.dire(J, R.Duel, quoi, a, a, a, a) end
	F.avancer(0.1)
end
F.dire(J, R.Duel, "annuler") F.dire(J, R.Duel, "quitter") F.avancer(3)
F.dire(J, R.Entrainement, "entrer", "Stand") F.avancer(2)
for _, x in { NAN, INF, -5, 0.5, 1e9, "x" } do F.dire(J, R.Entrainement, "debut") F.dire(J, R.Entrainement, "fini", x) end
F.avancer(1)
F.dire(J, R.Entrainement, "quitter") F.avancer(2)
verifier(J:GetAttribute("Eclats") == eclats and J:GetAttribute("Trophees") == trophees, `ni Éclats ni trophées gagnés ({J:GetAttribute("Eclats")}, {J:GetAttribute("Trophees")})`)

for _, e in F.erreurs do print("  💥 " .. e) rate += 1 end
if rate > 0 then print(rate .. " problèmes") process.exit(1) end
print("OK")
