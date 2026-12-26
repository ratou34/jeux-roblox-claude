--!strict
-- 🌀 L'ANNEAU (duel) : une centrifugeuse à douze côtés. Le mur extérieur n'a pas de coin où s'arrêter :
-- on peut en faire le tour sans jamais toucher le sol. Au centre, un tambour et le soin.

local CollectionService = game:GetService("CollectionService")
local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local COQUE = S(198, 202, 222, M.SmoothPlastic, 0, 0.05)
local COQUE_2 = S(142, 146, 172, M.Metal)
local SOL = S(92, 96, 120, M.DiamondPlate)
local VIOLET = S(176, 96, 255, M.Neon)
local VERT = S(70, 255, 190, M.Neon)
local VERRE = Color3.fromRGB(190, 170, 255)

local R = 40 -- du centre au milieu d'un côté
local HAUT, PLAFOND = 30, 72
local COTES = 12
local LARGE = 2 * R * math.tan(math.pi / COTES)
local TAMBOUR, DESSUS = 11, 14

return {
	demi = Vector2.new(R + 1, R + 1),
	haut = PLAFOND,
	vide = -14,
	departs = { V(-6, 0, 33), V(6, 0, 33) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = VIOLET.couleur, B = VERT.couleur }
		k:cacher(k:carreler("OrbiteSol", CFrame.new(0, 0.04, 0), R * 2 + 6, R * 2 + 6), function()
			k:cylindre(R + 3, 6, CFrame.new(0, -3, 0), SOL)
		end)
		-- le mur extérieur, fait de douze côtés
		k:autour(COTES, function(i: number)
			local ok = k:tapisser({ "OrbiteMur" }, CFrame.new(0, 0, R + 1.2) * CFrame.Angles(0, math.pi, 0), LARGE, HAUT, Vector2.new(LARGE, 15), { A = if i % 2 == 0 then VIOLET.couleur else VERT.couleur, V = VERRE })
			k:cacher(ok, function()
				k:bloc(V(LARGE + 4, HAUT, 4), CFrame.new(0, HAUT / 2, R + 2), COQUE)
			end)
			k:decor(function()
				k:bloc(V(LARGE + 3, HAUT - 0.5, 1), CFrame.new(0, HAUT / 2 - 0.25, R + 3.8), COQUE_2)
				k:bloc(V(LARGE, 0.5, 0.5), CFrame.new(0, HAUT - 0.2, R - 0.1), if i % 2 == 0 then VIOLET else VERT)
			end)
			-- au-dessus, une limite invisible de la même forme
			local limite = k:bloc(V(LARGE + 4, PLAFOND - HAUT, 4), CFrame.new(0, (PLAFOND + HAUT) / 2, R + 2), S(0, 0, 0, M.SmoothPlastic, 1))
			limite.Name = "Limite"
			limite.CanQuery = false
			CollectionService:AddTag(limite, "Limite")
		end)
		-- le tambour, et le soin dessus
		k:habiller("OrbiteMoyeu", CFrame.new(0, DESSUS, 0), { ech = V(TAMBOUR * 2 / 51.6, DESSUS / 28.2, TAMBOUR * 2 / 51.6), A = VIOLET.couleur, B = VERT.couleur, V = VERRE }, function()
			-- (une forme de bol : on passe un peu dessous)
			k:cylindre(TAMBOUR, 4.4, CFrame.new(0, DESSUS - 2.2, 0), COQUE)
			k:cylindre(8, 2.6, CFrame.new(0, DESSUS - 5.7, 0), COQUE)
			k:cylindre(4.5, DESSUS - 7, CFrame.new(0, (DESSUS - 7) / 2, 0), COQUE_2)
			k:decor(function()
				k:cylindre(TAMBOUR + 0.15, 0.4, CFrame.new(0, DESSUS - 0.4, 0), VIOLET)
			end)
		end)
		k:soin(V(0, DESSUS, 0))
		k:grappin(V(0, 38, 0))

		Chantier.symetrique(k, function(cote: number)
			local n1 = if cote == 1 then VIOLET else VERT
			-- la passerelle : du tambour au balcon, au-dessus de la piste
			k:cacher(k:repeter("OrbiteBras", CFrame.new((TAMBOUR + 31) / 2, DESSUS - 0.6, 0) * CFrame.Angles(0, math.pi / 2, 0), 31 - TAMBOUR + 1, 8, 8, { A = n1.couleur, ech = V(0.6, 0.4, 1) }), function()
				k:bloc(V(31 - TAMBOUR + 1, 1.2, 7), CFrame.new((TAMBOUR + 31) / 2, DESSUS - 0.6, 0), COQUE_2)
			end)
			-- le balcon : un quart de tour, collé au mur
			for i = -1, 1 do
				k:dans(CFrame.Angles(0, math.pi / 2 + i * math.pi / 6, 0), function()
					local l = 2 * (R - 0.4) * math.tan(math.pi / COTES)
					k:cacher(k:repeter("OrbiteBras", CFrame.new(0, DESSUS - 0.6, R - 4.6) * CFrame.Angles(0, math.pi / 2, 0), l, 10, 8, { A = n1.couleur, ech = V(0.76, 0.4, 1) }), function()
						k:bloc(V(l, 1.2, 9), CFrame.new(0, DESSUS - 0.6, R - 4.5), COQUE_2)
						k:decor(function()
							k:bloc(V(l - 2, 0.4, 0.3), CFrame.new(0, DESSUS - 0.2, R - 9), n1)
						end)
					end)
				end)
			end
			-- y monter : une marche de conteneurs d'un côté, un trampoline de l'autre
			k:dans(CFrame.Angles(0, math.rad(28), 0), function()
				Chantier.boite(k, if cote == 1 then "OrbiteConteneurA" else "OrbiteConteneurB", CFrame.new(0, 0, 33) * CFrame.Angles(0, math.pi / 2, 0), V(8.4, 7.4, 15), COQUE_2)
			end)
			k:dans(CFrame.Angles(0, math.rad(120), 0), function()
				k:remonter(V(0, 0.05, 23), V(0, 0, 1), DESSUS, 8)
			end)
			-- à couvert : devant le départ, puis le long de la piste
			Chantier.boite(k, "OrbiteAile", CFrame.new(0, 0, 23.5), V(17, 9, 1.6), COQUE_2, { A = n1.couleur })
			k:dans(CFrame.Angles(0, math.rad(-52), 0), function()
				Chantier.boite(k, if cote == 1 then "OrbiteConteneurB" else "OrbiteConteneurA", CFrame.new(0, 0, 24), V(8.4, 8.2, 15), COQUE_2)
				Chantier.boite(k, "OrbiteCaisse", CFrame.new(-8, 0, 29) * CFrame.Angles(0, 0.4, 0), V(4.6, 4.4, 4.4), COQUE, { A = n1.couleur })
			end)
			k:dans(CFrame.Angles(0, math.rad(95), 0), function()
				Chantier.boite(k, "OrbiteCaisse", CFrame.new(3, 0, 22) * CFrame.Angles(0, 0.2, 0), V(4.6, 4.4, 4.4), COQUE, { A = n1.couleur })
			end)
			k:grappin(V(-24, 34, 14))
			k:lumiere(V(-20, 18, 24), n1.couleur, 44, 1.4)
			k:lumiere(V(24, 22, 8), Color3.fromRGB(226, 222, 255), 42, 1.3)
			k:lumiere(V(14, 8, 22), n1.couleur, 30, 0.9)
			k:decor(function()
				for i, t in { { 104, 44, 40, 1.8 }, { 10, -26, 118, 2.2 }, { -88, 62, 66, 1.4 } } do
					k:habiller("OrbiteAsteroide", CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(i, i * 2, 0), { ech = Vector3.one * t[4], ombre = false }, function()
						k:boule(10 * t[4], CFrame.new(t[1], t[2], t[3]), S(92, 82, 78, M.Slate))
					end)
				end
			end)
		end)
		-- les anneaux de la centrifugeuse tournent autour de l'arène, très lentement
		for i = 1, 2 do
			local h, sens = 46 + i * 18, if i == 1 then 1 else -1
			local anneau = k:groupe("Centrifugeuse", CFrame.new(0, h, 0), function()
				k:decor(function()
					k:anneau(R + 14 + i * 8, 2.4, 1.6, CFrame.new(0, h, 0), COQUE_2, 24)
					k:anneau(R + 12.6 + i * 8, 0.5, 0.5, CFrame.new(0, h, 0), if i == 1 then VIOLET else VERT, 24)
					for q = 0, 3 do
						k:bloc(V(8, 5, 11), CFrame.new(0, h, 0) * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(R + 14 + i * 8, 0, 0), COQUE)
					end
				end)
			end)
			k:animer(anneau, "Tourne", { Vitesse = 0.12 * sens })
		end
	end,
}
