-- 🎡 Le décor qui bouge dans les arènes de duel : il avance quand on y est, et ne coûte rien quand on est loin (l'arène des autres).
--   [TACTILE=1 ECRAN=667x375] lune run tests/decor_anime.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local F = require("./faux_roblox").creer(process.args[1])
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end
F.magasin, F.studio = {}, false
F.demarrerServeur() F.connecter() F.avancer(3)
local RS, J, WS = F.service("ReplicatedStorage"), F.joueur, F.service("Workspace")
local CS = F.service("CollectionService")
local autre = F.ajouterJoueur("Voisin")
local tactile = process.env.TACTILE == "1"
if not tactile then local R = F.requerirClient(F.client.Reglages) R.changer(R.cleQualite, "Haute") end
-- combien d'objets animés bougent, à moins de 300 studs du centre
local function bougent(centre)
	local l, n = {}, 0
	for _, genre in { "Decor_Defile", "Decor_Flotte", "Decor_Tourne" } do
		for _, i in CS:GetTagged(genre) do
			if i:IsDescendantOf(WS.Duels) and (i:GetPivot().Position - centre).Magnitude < 300 then table.insert(l, { i, i:GetPivot() }) end
		end
	end
	F.avancer(0.5)
	for _, x in l do if x[1].Parent and x[1]:GetPivot() ~= x[2] then n += 1 end end
	return n, #l
end
local function centre(j) return RS.Duels:FindFirstChild(j:GetAttribute("Duel")):GetAttribute("Centre") end
for _, arene in { "Sanctuaire", "Atrium", "Sas", "Terrasse", "Fournaise", "Fonderie", "Ruelle" } do
	F.dire(autre, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(9)
	F.dire(J, RS.Remotes.Duel, "chercher", "1V1", arene) F.avancer(9)
	verifier((centre(J) - centre(autre)).Magnitude > 500, `{arene} : deux duels, chacun son arène`)
	local n, total = bougent(centre(J))
	verifier(total > 0 and (n == total or tactile and n > 0), `{arene} : {n} sur {total} bougent dans la mienne`)
	n, total = bougent(centre(autre))
	verifier(n == 0, `{arene} : rien ne bouge pour rien dans celle du voisin ({n} sur {total})`) -- (elle est rangée par Mondes.client.luau)
	if tactile then -- le mode téléphone : fumée et vapeur seulement juste à côté
		local loin, oeil = 0, WS.CurrentCamera.CFrame.Position
		for _, e in WS.Duels:GetDescendants() do if e:IsA("ParticleEmitter") and e.Enabled and e.Parent:IsA("BasePart") and e.Parent.Name == "Particules" and (e.Parent.Position - oeil).Magnitude > 60 then loin += 1 end end
		verifier(loin == 0, `{arene} : aucune fumée allumée au loin ({loin})`)
	end
	local eau, forte = 0, 0
	for _, s in WS:GetDescendants() do if s:IsA("Sound") and s.Name == "ambiance_eau" then eau += 1 forte = math.max(forte, s.Volume) end end
	verifier((eau > 0) == (arene == "Sanctuaire" and not tactile), `{arene} : {eau} cascade(s) qu'on entend`)
	if eau > 0 then verifier(eau == 1 and forte > 0 and forte < 1, `seulement la plus proche, doucement ({string.format("%.2f", forte)})`) end
	F.dire(J, RS.Remotes.Duel, "quitter") F.dire(autre, RS.Remotes.Duel, "quitter") F.avancer(3)
end
do
	local reste = 0
	for _, s in WS:GetDescendants() do if s:IsA("Sound") and s.Name == "ambiance_eau" then reste += 1 end end
	verifier(reste == 0, "au menu : plus aucun bruit d'eau")
end
for i, e in F.erreurs do if type(i) == "number" then print("💥", e) rate += 1 end end
print(if rate == 0 then "OK" else `{rate} problème(s)`)
process.exit(if rate == 0 then 0 else 1)
