-- 🎆 Joue tous les effets de tir et toutes les auras de chaque skin, et cherche les erreurs :
--   pièces placées n'importe où, couleurs manquantes, trop d'objets à la fois, effets qui ne disparaissent pas.
--   lune run tests/effets_skins.luau build/Velocite.rbxlx
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Faux = require("./faux_roblox")
local F = Faux.creer(process.args[1])
local RS, WS = F.service("ReplicatedStorage"), F.service("Workspace")
local client = F.service("StarterPlayer").StarterPlayerScripts:FindFirstChild("EffetsSkins", true).Parent -- sans lancer la partie : bien plus rapide
local Effets, Auras = F.requerirClient(client.EffetsSkins), F.requerirClient(client.Auras)
local Armes3D = F.requerirClient(RS.Shared.Armes3D)
local function avancer(duree) F.avancer(duree, duree) Effets.majAnims() end
local soucis = 0
local function souci(texte) soucis += 1 print("❌ " .. texte) end

-- les pièces visibles d'un dossier : combien, et sont-elles à une place normale ?
local function regarder(dossier, centre, loin, ou)
	local n = 0
	if not dossier then return 0 end
	for _, p in dossier:GetDescendants() do
		if p:IsA("BasePart") and p.Position.Y < 5000 then
			n += 1
			local d = (p.Position - centre).Magnitude
			if d ~= d or d > loin then souci(`{ou} : pièce à {d} studs`) return n end
			local t = p.Size
			if t.X ~= t.X or t.Magnitude > 400 or p.Transparency ~= p.Transparency then souci(`{ou} : taille {t}`) return n end
		end
	end
	return n
end
local O = Vector3.new(0, 300, 0)
local cf = CFrame.new(O)
local r = function() return cf end
for _, skin in Armes3D.skins do
	local id = skin.id
	local ok, erreur = pcall(function()
		local maxi = 0
		local function voir(ou, loin)
			for _ = 1, 4 do avancer(0.06) maxi = math.max(maxi, regarder(WS:FindFirstChild("EffetsLocaux"), O, loin, `{id} {ou}`)) end
			avancer(1.6)
		end
		for _, arme in { "Pulsar", "Comete" } do
			Effets.tir(id, arme, r, "essai") Effets.balle(id, arme, O, O + Vector3.new(6, 2, -60)) Effets.impact(id, arme, O + Vector3.new(0, 0, -8), Vector3.zAxis)
			voir(`tir {arme}`, 140)
		end
		Effets.explosion(id, O, 14) voir("explosion", 260)
		Effets.eliminer(id, O) voir("élimination", 120)
		for _, etape in { "apparition", "insertion", "fin" } do Effets.recharge(id, r, etape) end voir("recharge", 60)
		for t = 0, 1.2, 0.1 do
			local m = Effets.mouvement(id, t, 1, 1)
			if m.Position.Magnitude > 0.3 or m.Position.X ~= m.Position.X then souci(`{id} : l'arme bouge de {m.Position}`) end
			local c = Effets.lumieres(id, skin.neon, t * 7, t)
			if c.R ~= c.R or c.R < -0.01 or c.R > 1.01 then souci(`{id} : lumière {c}`) end
		end
		avancer(2)
		local reste = regarder(WS:FindFirstChild("EffetsLocaux"), O, 400, id .. " à la fin")
		if reste > 0 then souci(`{id} : {reste} pièces d'effet jamais rangées`) end
		if maxi < 6 then souci(`{id} : presque aucun effet ({maxi} pièces)`) end
		-- l'aura, en vue à la première personne et sur les autres joueurs
		local nb = {}
		for _, vue in { true, false } do
			local aura = Auras.creer(id, { centre = Vector3.new(0, 0.2, -0.8), taille = Vector3.new(0.4, 0.9, 2.8) }, { vue = vue })
			if aura then
				for k = 1, 30 do aura:maj(cf, 1) avancer(0.03) end
				aura:tir()
				local dossier
				for _, d in WS:GetDescendants() do if d.Name == "Aura_" .. id then dossier = d end end
				table.insert(nb, regarder(dossier, O, 6, id .. " aura"))
				aura:detruire()
			elseif skin.paquet >= 5 then souci(id .. " : pas d'aura") end
		end
		print(`{id} : {maxi} pièces d'effet au plus fort, aura {table.concat(nb, " / ")} pièces`)
	end)
	if not ok then souci(`{id} : {erreur}`) end
end
for _, e in F.erreurs or {} do souci(tostring(e)) end
print(if soucis == 0 then `✅ {#Armes3D.skins} skins : tous les effets marchent` else `💥 {soucis} soucis`)
process.exit(if soucis == 0 then 0 else 1)
