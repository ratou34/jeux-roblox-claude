--!strict
-- 🏮 RUELLE NÉON (duel) : deux immeubles en quinconce, une passerelle entre leurs toits,
-- un couloir de chaque côté. Au milieu, un passage étroit fait pour rebondir d'un mur à l'autre.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local CYAN = S(0, 225, 255, M.Neon)
local MAGENTA = S(255, 50, 190, M.Neon)
local JAUNE = S(255, 205, 60, M.Neon)
local FACADE = S(78, 73, 110, M.SmoothPlastic, 0, 0.12)
local BITUME = S(66, 63, 92, M.Asphalt)
local METAL = S(96, 94, 128, M.Metal, 0, 0.1)
local ROSE_PIECE = Color3.fromRGB(226, 128, 190)
local BLEU_PIECE = Color3.fromRGB(112, 176, 214)

local X, Z, HAUT = 33, 56, 32

return {
	demi = Vector2.new(X, Z),
	haut = 74,
	vide = -12,
	departs = { V(-7, 0, 49), V(7, 0, 49) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = CYAN.couleur, B = MAGENTA.couleur }
		Chantier.sol(k, "NeonSol", 0, X * 2, Z * 2, BITUME)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, HAUT, {
			modeles = { "NeonFacadeA", "NeonFacadeB", "NeonFacadeC" }, cote = Vector2.new(22, 16), style = FACADE, neon = MAGENTA,
			options = { A = CYAN.couleur, B = MAGENTA.couleur, C = BLEU_PIECE },
		})
		k:soin(V(0, 0, 0))
		k:grappin(V(0, 42, 0))
		-- la passerelle : de toit à toit, au-dessus du soin
		Chantier.boite(k, "NeonRoute", CFrame.new(0, 19, 0), V(26, 3, 9), METAL, { A = CYAN.couleur, B = MAGENTA.couleur })

		Chantier.symetrique(k, function(cote: number)
			local n1, n2 = if cote == 1 then CYAN else MAGENTA, if cote == 1 then MAGENTA else CYAN
			-- l'immeuble : ses faces servent de murs de course, son toit domine l'arène
			Chantier.immeuble(k, CFrame.new(-14, 0, 14), V(16, 22, 20), {
				modeles = { "NeonFacadeB", "NeonFacadeA" }, cote = Vector2.new(18, 11), style = FACADE, neon = n1,
				options = { A = n1.couleur, B = n2.couleur, C = ROSE_PIECE },
			}, "NeonSol")
			k:modele("NeonToiture", CFrame.new(-17, 22, 18) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(0.8, 0.8, 0.8), B = n1.couleur })
			k:cacher(true, function()
				k:bloc(V(6, 4, 9), CFrame.new(-17, 24, 18), METAL)
			end)
			-- la terrasse basse et sa rampe : le chemin à pied vers le haut
			Chantier.immeuble(k, CFrame.new(24, 0, 13), V(18, 10, 16), {
				modeles = { "NeonFacadeC" }, cote = Vector2.new(18, 10), style = FACADE, neon = n2,
				options = { A = n2.couleur, B = n1.couleur, C = BLEU_PIECE },
			}, "NeonSol")
			Chantier.rampe(k, "NeonRampe", CFrame.new(26, 0, 32) * CFrame.Angles(0, math.pi, 0), V(10, 10, 22), METAL, { B = n1.couleur, C = n2.couleur })
			Chantier.boite(k, "NeonBarriere", CFrame.new(20, 10, 6.5), V(8, 3.6, 2), METAL, { A = n2.couleur })
			-- du sol au toit en un rebond, dans le couloir
			k:remonter(V(-28, 0.05, 11), V(1, 0, 0), 22, 5)
			-- à couvert dès le départ
			Chantier.boite(k, "NeonBloc", CFrame.new(-1, 0, 37), V(15, 7.5, 6), METAL, { A = n1.couleur, B = n2.couleur, C = Color3.fromRGB(200, 200, 235) })
			Chantier.boite(k, "NeonCaisse", CFrame.new(11, 0, 24), V(6, 6, 6), METAL, { A = n2.couleur })
			Chantier.boite(k, "NeonVoiture", CFrame.new(-25, 0, 38) * CFrame.Angles(0, 0.35, 0), V(5.8, 4.5, 12.3), METAL, { A = Color3.fromRGB(255, 60, 90), B = n1.couleur, C = Color3.fromRGB(225, 235, 255) })
			k:grappin(V(20, 35, -26))
			-- enseignes et dessins de néon
			k:modele("NeonEnseigne", CFrame.new(-5.6, 13, 19) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(0.7, 0.7, 0.8), A = n2.couleur, B = n1.couleur })
			k:modele(if cote == 1 then "NeonArtOni" else "NeonArtDragon", CFrame.new(0, 23, Z - 1.6) * CFrame.Angles(0, math.pi, 0), { ech = V(0.95, 0.95, 1), A = n1.couleur, B = n2.couleur })
			k:modele("NeonArtFleches", CFrame.new(X - 1.6, 21, 16) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.8, 0.8, 1), A = JAUNE.couleur, B = n2.couleur })
			k:lumiere(V(-26, 12, 24), n1.couleur, 40, 1.5)
			k:lumiere(V(4, 13, 30), n2.couleur, 44, 1.4)
			k:lumiere(V(24, 18, 4), JAUNE.couleur, 34, 0.9)
			-- la vapeur des grilles d'égout, dans les couloirs (légère : on voit à travers)
			for _, p in { V(-27, 0.2, 25), V(8, 0.2, 13) } do
				k:decor(function()
					k:bloc(V(3.4, 0.14, 2.4), CFrame.new(p), METAL)
					for i = -2, 2 do
						k:bloc(V(0.35, 0.16, 2), CFrame.new(p + V(i * 0.62, 0.02, 0)), n2)
					end
				end)
				k:particules(V(2.6, 0.2, 1.8), CFrame.new(p + V(0, 0.3, 0)), {
					Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(1.6, 2.8), Speed = NumberRange.new(3, 6),
					SpreadAngle = Vector2.new(12, 12), Size = NumberSequence.new(1, 4), Transparency = NumberSequence.new(0.82, 1), LightEmission = 0.25,
					Color = ColorSequence.new(Color3.fromRGB(206, 196, 236)),
				})
			end
			-- un hologramme géant qui tourne au-dessus du mur, dans la ville
			k:decor(function()
				local holo = k:groupe("Hologramme", CFrame.new(18, 60, Z + 26), function()
					k:modele("NeonOni", CFrame.new(18, 58, Z + 26), { ech = Vector3.one * 3, A = n1.couleur, B = n2.couleur })
				end)
				k:animer(holo, "Tourne", { Vitesse = 0.45 })
			end)
			-- la ville derrière
			k:decor(function()
				for i, t in { { 74, 34, 1.1 }, { 64, 104, 1 }, { -8, 118, 1.25 }, { -84, 78, 1.05 } } do
					k:habiller(if i % 2 == 0 then "NeonTourA" else "NeonTourB", CFrame.new(t[1], -40, t[2]) * CFrame.Angles(0, i, 0), { ech = V(1, t[3], 1), A = n1.couleur, B = n2.couleur, C = ROSE_PIECE, ombre = false }, function()
						k:bloc(V(36, 145 * t[3], 36), CFrame.new(t[1], -40 + 72 * t[3], t[2]) * CFrame.Angles(0, i, 0), FACADE)
						k:bloc(V(36.6, 2, 36.6), CFrame.new(t[1], 60 * t[3], t[2]) * CFrame.Angles(0, i, 0), n1)
					end)
				end
			end)
		end)
	end,
}
