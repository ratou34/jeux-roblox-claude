-- 🔄 Tirer, changer d'arme et tirer tout de suite : chaque tir vu à l'écran compte aussi pour le serveur.
-- Et changer d'arme ne permet pas de tirer plus vite avec la même.
--   lune run tests/changer_tirer.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(3) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
local J, Etat = F.joueur, F.requerirClient(F.client.Etat)
local Combat = F.requerirServeur(F.service("ServerScriptService").Serveur.Combat)
local Armes = F.requerirServeur(RS.Shared.Armes)
J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 1e6, 1e6
local DT = 1 / 60
local ecran, avant = 0, Etat.dernierTir
local function avancer(duree) for _ = 1, math.ceil(duree / DT) do F.avancer(DT, DT) if Etat.dernierTir ~= avant then avant = Etat.dernierTir ecran += 1 end end end
local function prendre(nom) Etat.commandes["Arme" .. table.find(Armes.ORDRE, nom)](true) end
-- (un joueur qui clique le plus vite possible, jusqu'à ce que ça parte)
local function tirer(duree)
	local n, fin = ecran, F.horloge + duree
	while F.horloge < fin and ecran == n do Etat.commandes.HookshotTir(true) avancer(DT) Etat.commandes.HookshotTir(false) end
end
for _, paire in { { "Pulsar", "Eventail" }, { "Pulsar", "Aiguille" }, { "Eventail", "Comete" }, { "Comete", "Eventail" }, { "Aiguille", "Pulsar" }, { "Pulsar", "Comete" } } do
	prendre(paire[1]) avancer(3) F.dire(J, RS.Remotes.Recharger) avancer(4)
	Combat.remettreVisee(J) ecran = 0
	tirer(0.2) avancer(0.04) prendre(paire[2]) tirer(0.45) avancer(0.3)
	local serveur = Combat.visee(J).tirs
	verifier(ecran == 2 and serveur == 2, `{paire[1]} puis {paire[2]} : {ecran} tirs à l'écran, {serveur} comptés par le serveur`)
end
-- aller-retour : la roquette ne se recharge pas plus vite
for _, nom in { "Comete", "Eventail", "Aiguille" } do
	prendre(nom) avancer(1) Etat.commandes.HookshotRecharge(true) avancer(5)
	local tirs, dernier, court, vu = 0, nil, math.huge, Etat.dernierTir
	Etat.commandes.HookshotTir(true)
	for _ = 1, 8 do
		for _, a in { "Pulsar", nom } do
			Etat.commandes.HookshotTir(false) prendre(a)
			for _ = 1, 21 do
				Etat.commandes.HookshotTir(a == nom)
				F.avancer(DT, DT)
				if Etat.dernierTir ~= vu then vu = Etat.dernierTir if a == nom then tirs += 1 if dernier then court = math.min(court, vu - dernier) end dernier = vu end end
			end
		end
	end
	Etat.commandes.HookshotTir(false)
	verifier(tirs >= 2 and court > 1 / Armes.liste[nom].cadence - 0.03, string.format("%s : jamais moins de %.2f s entre deux tirs, même en changeant d'arme (réglage %.2f)", nom, court, 1 / Armes.liste[nom].cadence))
end
-- un tricheur demande des centaines de changements : l'arme n'est refaite que quelques fois, et la dernière demandée est la bonne
prendre("Pulsar") avancer(1)
local faites = 0
J.Character.ChildAdded:Connect(function(o) if o.Name == "ArmeVisible" then faites += 1 end end)
for i = 1, 300 do F.dire(J, RS.Remotes.ChangerArme, Armes.ORDRE[i % 4 + 1]) if i % 10 == 0 then F.avancer(DT, DT) end end
F.dire(J, RS.Remotes.ChangerArme, "Eventail") F.avancer(0.4)
verifier(faites <= 8, `300 changements en une demi-seconde : l'arme refaite {faites} fois`)
local tenue = J.Character:FindFirstChild("ArmeVisible")
verifier(tenue ~= nil and tenue:GetAttribute("Arme") == "Eventail" and Combat.arme(J) == "Eventail", "et la dernière demandée est dans la main")
-- dans sa propre main, on ne voit jamais l'arme que voient les autres : ses pièces arrivent du serveur une par une, chacune est cachée tout de suite
do
	local vues, pieces = 0, 0
	for _, nom in Armes.ORDRE do
		F.dire(J, RS.Remotes.ChangerArme, nom)
		for _ = 1, 20 do
			F.avancer(DT, DT)
			local outil = J.Character:FindFirstChild("ArmeVisible")
			if outil then
				local retard = F.nouveau("Part", outil) -- une pièce en retard
				if retard.LocalTransparencyModifier ~= 1 then F.avancer(DT, DT) end
				for _, o in outil:GetDescendants() do if o:IsA("BasePart") then pieces += 1 if o.LocalTransparencyModifier ~= 1 then vues += 1 end end end
			end
		end
	end
	verifier(pieces > 100 and vues == 0, `aucune pièce en double à l'écran ({vues} sur {pieces})`)
end
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
