-- 🏃 Un tir bien visé sur quelqu'un de très rapide compte, même vu avec le retard d'internet ; et un tricheur
-- ne peut pas toucher à côté de là où la cible est vraiment passée.
--   lune run tests/cible_rapide.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local F = require("./faux_roblox").creer(process.args[1])
local V = roblox.Vector3
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
local RS = F.service("ReplicatedStorage")
F.requerirServeur(RS.Shared.Config).BOTS.DEGATS = 0
F.demarrerServeur() F.connecter() F.avancer(3) F.cliquer("AUTRES MODES") F.cliquer("GRANDE ARÈNE") F.avancer(9)
local J, R = F.joueur, RS.Remotes
local Combattants = F.requerirServeur(RS.Shared.Combattants)
F.dire(J, R.ChangerArme, "Pulsar") F.avancer(1)
local DT = 1 / 60
-- la vitesse de la cible au cours du temps (t = 0 : le tir arrive au serveur)
local GESTES = {
	{ "course", function() return 31 end },
	{ "fin de dash", function(t) return if t < -0.17 then 31 elseif t < -0.04 then 100 else 44 end },
	{ "dash puis arrêt net", function(t) return if t < -0.17 then 31 elseif t < -0.04 then 100 else 0 end },
	{ "grappin", function() return 110 end },
	{ "arrivée de grappin", function(t) return if t < -0.05 then 110 else 0 end },
}
-- Le joueur apparaît au hasard sur la carte : la cible passe là où aucun décor ne la cache (sinon la balle s'arrête dessus, et c'est normal)
local solides = { FilterType = "Include", FilterDescendantsInstances = F.requerirServeur(RS.Shared.Lieux).solides() }
local function degage(oeil, vitesse)
	for _, h in { 60, 75, 90, 45, 110 } do
		for _, z in { 0, 18, -18, 36, -36 } do
			local depart, x, libre = oeil + V.new(-60, h, z), 0, true
			for i = -72, 0 do
				x += vitesse(i * DT) * DT
				if i >= -24 and i % 3 == 0 then
					for _, haut in { -2, 2 } do
						local vers = depart + V.new(x, haut, 0) - oeil
						libre = libre and F.service("Workspace"):Raycast(oeil, vers, solides) == nil
					end
				end
			end
			if libre then return depart end
		end
	end
	error("aucun endroit dégagé")
end
-- `vue` : de combien de secondes la cible est vue en retard ; `ecart` : où l'on tire à côté
local function essai(vitesse, vue, ecart)
	local p
	for _, c in Combattants.bots() do
		local x = Combattants.personnage(c)
		if x and x.Humanoid.Health > 0 then p = x break end
	end
	for _, e in p:GetChildren() do if e:IsA("ForceField") then e:Destroy() end end
	F.dire(J, R.Recharger) F.avancer(2.5)
	local hum, racine = p.Humanoid, p.HumanoidRootPart
	hum.MaxHealth, hum.Health = 1000, 1000
	J.Character.Humanoid.MaxHealth, J.Character.Humanoid.Health = 1e6, 1e6
	local depart, x, passe = degage(J.Character.Head.Position, vitesse), 0, {}
	for i = -72, 0 do
		local t = i * DT
		x += vitesse(t) * DT
		racine.CFrame = roblox.CFrame.new(depart + V.new(x, 0, 0))
		racine.AssemblyLinearVelocity = V.new(vitesse(t), 0, 0)
		passe[i] = racine.Position
		if i < 0 then F.avancer(DT, DT) end
	end
	local vise = passe[-math.floor(vue / DT + 0.5)] + (ecart or V.zero)
	local o = J.Character.Head.Position
	hum.Health = 1000
	F.dire(J, R.Tirer, "Pulsar", o, { { d = (vise - o).Unit, p = racine, x = vise } })
	local perdu = 1000 - hum.Health
	F.avancer(0.3)
	return perdu
end
for _, g in GESTES do
	for _, vue in { 0, 0.15, 0.25, 0.35 } do
		verifier(essai(g[2], vue) > 0, string.format("%s, vue avec %d ms de retard : le tir compte", g[1], vue * 1000))
	end
end
print("Triche")
for _, g in GESTES do
	verifier(essai(g[2], 0, V.new(0, 0, 26)) == 0, g[1] .. " : tirer 26 studs à côté ne touche pas")
end
verifier(essai(GESTES[1][2], 1) == 0, "tirer là où il était il y a une seconde ne touche pas")
verifier(essai(GESTES[5][2], 0, V.new(30, 0, 0)) == 0, "tirer loin devant lui ne touche pas")
for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problèmes`)
process.exit(if rate == 0 then 0 else 1)
