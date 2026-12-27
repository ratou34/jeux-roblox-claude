-- 📷 Les photos des maps dans les menus : la bonne photo pour chaque carte, le plan dessiné tant qu'elle n'est pas là,
-- et les deux sortes d'ID que donne Roblox (image ou décalque).
--   lune run tests/photos_cartes.luau build/Hookshot.rbxlx
local process = require("@lune/process")
local Faux = require("./faux_roblox")
local rate = 0
local function verifier(ok, quoi) print((if ok then "  ✅ " else "  ❌ ") .. quoi) if not ok then rate += 1 end end

local function partie(duels, grandes, decalque, lentes)
	local F = Faux.creer(process.args[1])
	F.magasin, F.decalques, F.imagesLentes = {}, decalque, lentes
	local RS = F.service("ReplicatedStorage")
	local ids = F.requerirServeur(RS.Shared.Config).PHOTOS_CARTES
	ids.DUELS, ids.GRANDES = duels, grandes
	F.demarrerServeur() F.connecter() F.avancer(3)
	local J = F.joueur
	J:SetAttribute("Charge", true) F.avancer(6)
	local photos, plans = {}, 0
	for _, o in J.PlayerGui.MenuHookshot:GetDescendants() do
		if o.Name == "Photo" and o.Visible and o.Image ~= "" then table.insert(photos, o) elseif o.Name == "Plan" and o.Visible then plans += 1 end
	end
	for i, e in F.erreurs do if type(i) == "number" then print("  💥 " .. e) rate += 1 end end
	return photos, plans, F, RS
end

local photos, plans, F, RS = partie(111, 222, nil)
local Photos, Arenes = F.requerirServeur(RS.Shared.PhotosCartes), F.requerirServeur(RS.Shared.ArenesDuel)
local grandes = string.split(RS:GetAttribute("Cartes"), ",")
verifier(#photos == #Arenes.ORDRE + #grandes and plans == 0, `{#photos} photos, plus aucun plan dessiné`)
local vus, bien = {}, true
for _, p in photos do
	local cle = `{p.Image} {p.ImageRectOffset}`
	if vus[cle] or p.ImageRectOffset.X + p.ImageRectSize.X > 1024 or p.ImageRectOffset.Y + p.ImageRectSize.Y > 1024 then bien = false end
	vus[cle] = true
end
verifier(bien, "chacune a sa photo, et aucune ne sort de la grande image")
local manque = {}
for _, id in table.move(grandes, 1, #grandes, #Arenes.ORDRE + 1, table.clone(Arenes.ORDRE)) do if not Photos.trouver(id) then table.insert(manque, id) end end
local dessous = photos[1].Parent:FindFirstChild("Miniature")
verifier(dessous and dessous.Image == "rbxthumb://type=Asset&id=111&w=420&h=420" and not dessous.Visible and dessous.ImageRectSize.X < 140, "la miniature publique attend dessous, au cas où")
verifier(#manque == 0, "toutes les cartes ont une photo " .. table.concat(manque, " "))

photos, plans = partie(0, 0, nil)
verifier(#photos == 0 and plans == #Arenes.ORDRE + #grandes, "pas encore d'ID : les plans dessinés")
photos, plans = partie(111, 0, { [111] = "rbxassetid://999" })
verifier(#photos == #Arenes.ORDRE and photos[1].Image == "rbxassetid://999" and plans == #grandes, "l'ID d'un décalque marche aussi (et une seule image sur deux)")
photos, plans = partie(111, 222, nil, true)
verifier(#photos == #Arenes.ORDRE + #grandes and plans == #photos, "images pas encore arrivées : elles sont affichées (sinon Roblox ne les charge pas), avec le plan dessous")
print(if rate == 0 then "Tout est bon." else `{rate} problème(s)`)
if rate > 0 then process.exit(1) end
