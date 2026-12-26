--!strict
-- 🧊 CREVASSE (duel) : un couloir de glace étroit et profond. Deux lames de glace le découpent en
-- trois, des corniches le bordent, et un pont suspendu passe au milieu, tout en haut.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local NEIGE = S(222, 231, 242, M.Snow)
local BANQUISE = S(164, 194, 218, M.Glacier)
local GLACE = S(122, 182, 222, M.Ice, 0, 0.12)
local GLACE_2 = S(92, 150, 200, M.Ice, 0, 0.15)
local FALAISE = S(140, 180, 212, M.Glacier)
local BOIS = S(140, 100, 66, M.WoodPlanks)
local ORANGE_MAT = S(244, 116, 32, M.SmoothPlastic)
local ORANGE = S(255, 132, 36, M.Neon)
local CYAN = S(90, 220, 255, M.Neon)

local X, Z, HAUT = 28, 58, 36

return {
	demi = Vector2.new(X, Z),
	haut = 76,
	vide = -14,
	departs = { V(-7, 0, 51), V(7, 0, 51) },
	construire = function(k: Kit.Kit)
		k.accent = ORANGE.couleur -- des trampolines orange : ils se voient sur la neige
		k.couleurs = { A = ORANGE.couleur, B = CYAN.couleur }
		k:bloc(V(X * 2 + 4, 6, Z * 2 + 4), CFrame.new(0, -3, 0), NEIGE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, HAUT, {
			modeles = { "GlacierFalaiseA", "GlacierFalaiseB" }, cote = Vector2.new(38, HAUT), style = FALAISE, recul = 0.6,
		})
		k:soin(V(0, 0, 0))
		-- le pont suspendu, d'une corniche à l'autre
		k:cacher(k:repeter("GlacierPont", CFrame.new(0, 18.4, 0) * CFrame.Angles(0, math.pi / 2, 0), 40, 8, 8, { ech = V(0.75, 1, 1) }), function()
			k:bloc(V(40, 1, 7), CFrame.new(0, 17.9, 0), BOIS)
		end)
		k:grappin(V(0, 44, 0))

		Chantier.symetrique(k, function(cote: number)
			-- la lame : un long mur de glace qui coupe le couloir
			Chantier.boite(k, "GlacierLame", CFrame.new(-8.5, 0, 17) * CFrame.Angles(0, math.pi / 2, 0), V(26, 19, 4.5), GLACE)
			-- la corniche, au niveau du pont
			k:bloc(V(9, 18, 44), CFrame.new(23.5, 9, 10), BANQUISE)
			k:bloc(V(9.4, 0.8, 44.4), CFrame.new(23.5, 18.1, 10), NEIGE)
			k:tapisser({ "GlacierFalaiseB", "GlacierFalaiseA" }, CFrame.new(19, 0, 10) * CFrame.Angles(0, -math.pi / 2, 0), 44, 18, Vector2.new(22, 18), { ech = V(1, 1, 0.45), ombre = false })
			-- ses deux bouts : la même glace que le long, sinon on voit un gros cube tout lisse
			for _, bout in { { 32, 0 }, { -12, math.pi } } do
				k:tapisser({ "GlacierFalaiseA" }, CFrame.new(23.5, 0, bout[1]) * CFrame.Angles(0, bout[2], 0), 9, 18, Vector2.new(9, 18), { ech = V(1, 1, 0.45), ombre = false })
			end
			-- un peu de neige tombe du bord, comme poussée par le vent
			k:particules(V(0.6, 0.4, 40), CFrame.new(18.6, 18, 10), {
				Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 9, Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(0.5, 2),
				Acceleration = V(0, -7, 0), Size = NumberSequence.new(0.7, 2.2), Transparency = NumberSequence.new(0.72, 1),
				EmissionDirection = Enum.NormalId.Left, Color = ColorSequence.new(Color3.fromRGB(240, 247, 255)),
			})
			-- on y monte : le tremplin, le séracs en escalier, ou le mur
			k:remonter(V(10.5, 0.05, 25), V(1, 0, 0), 18.5, 9)
			Chantier.boite(k, "GlacierSeracA", CFrame.new(20.5, 0, 39) * CFrame.Angles(0, 0.3, 0), V(8, 12, 8), GLACE_2)
			Chantier.boite(k, "GlacierBlocA", CFrame.new(12, 0, 42), V(7, 6, 6), GLACE)
			-- à couvert au départ
			Chantier.boite(k, "GlacierLame", CFrame.new(0, 0, 38), V(17, 7.5, 4.5), GLACE_2)
			Chantier.boite(k, "OrbiteCaisse", CFrame.new(-19, 0, 35) * CFrame.Angles(0, 0.4, 0), V(5, 4.6, 4.6), ORANGE_MAT, { A = ORANGE.couleur })
			Chantier.boite(k, "GlacierBlocA", CFrame.new(-22, 0, 9), V(8, 5, 6), GLACE)
			Chantier.boite(k, "GlacierBlocA", CFrame.new(23, 18.5, 20), V(6.5, 3.8, 4), GLACE)
			k:grappin(V(-16, 34, 26))
			-- cristaux, balises, crêtes enneigées au-dessus
			k:modele("GlacierCristaux", CFrame.new(-24.5, 0, 48) * CFrame.Angles(0, 1, 0), { ech = Vector3.one * 1.1 })
			k:modele("GlacierCristaux", CFrame.new(16.5, 0, -8) * CFrame.Angles(0, 2, 0), { ech = Vector3.one * 0.7 })
			k:modele("GlacierBalise", CFrame.new(25.5, 18.5, 30))
			k:modele("GlacierLampe", CFrame.new(-25, 0, 26) * CFrame.Angles(0, math.pi / 2, 0))
			k:lumiere(V(-20, 11, 26), ORANGE.couleur, 34, 1.4)
			k:lumiere(V(6, 8, 6), CYAN.couleur, 36, 1.2)
			k:lumiere(V(0, 12, 46), CYAN.couleur, 38, 1)
			k:decor(function()
				for i = 0, 3 do
					k:modele(if i % 2 == 0 then "GlacierCreteA" else "GlacierCreteB", CFrame.new(X + 8, HAUT - 3, -44 + i * 30) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(1.15, 0.7, 1), ombre = false })
				end
				for i, t in { { 90, 40, 6 }, { 30, 150, 7 }, { -80, 120, 6 } } do
					k:habiller(if i % 2 == 0 then "GlacierMontagneA" else "GlacierMontagneB", CFrame.new(t[1], -10, t[2]) * CFrame.Angles(0, i * 2, 0), { ech = V(t[3] * 0.6, t[3] * 0.62, t[3] * 0.6), ombre = false }, function()
						k:coin(V(90, 90, 60), CFrame.new(t[1], 30, t[2]) * CFrame.Angles(0, i * 2, 0), NEIGE)
					end)
				end
			end)
		end)
	end,
}
