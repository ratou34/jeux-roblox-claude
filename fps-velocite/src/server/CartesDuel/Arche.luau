--!strict
-- 🧊 L'ARCHE (duel) : une arche de glace géante enjambe l'arène. On passe dessous, on court sur ses pieds,
-- ou on monte dessus par les plateaux : de là-haut on voit tout, mais tout le monde te voit.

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
local LAC = S(112, 190, 232, M.Ice, 0, 0.28)
local LAC_BORD = S(196, 226, 244, M.Glacier)
local ORANGE_MAT = S(244, 116, 32, M.SmoothPlastic)
local ORANGE = S(255, 132, 36, M.Neon)
local CYAN = S(90, 220, 255, M.Neon)

local X, Z, HAUT = 38, 48, 34
local PLATEAU = 12
local ARCHE = 0.82 -- sa hauteur, par rapport au modèle
local SOMMET = 35.4 * ARCHE

return {
	demi = Vector2.new(X, Z),
	haut = 78,
	vide = -14,
	departs = { V(-8, 0, 41), V(8, 0, 41) },
	construire = function(k: Kit.Kit)
		k.accent = ORANGE.couleur -- des trampolines orange : ils se voient sur la neige
		k.couleurs = { A = ORANGE.couleur, B = CYAN.couleur }
		k:bloc(V(X * 2 + 4, 6, Z * 2 + 4), CFrame.new(0, -3, 0), NEIGE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, HAUT, {
			modeles = { "GlacierFalaiseA", "GlacierFalaiseB" }, cote = Vector2.new(38, HAUT), style = FALAISE, recul = 0.6,
		})
		-- le lac gelé, sous l'arche : une glace lisse qui brille, à ras de la neige (il ne glisse pas)
		k:decor(function()
			k:cylindre(19, 0.16, CFrame.new(0, 0.08, 0), LAC_BORD)
			k:cylindre(17.6, 0.22, CFrame.new(0, 0.11, 0), LAC)
		end)
		-- l'arche, d'un mur à l'autre
		local cf = CFrame.Angles(0, math.pi / 2, 0)
		k:habiller("GlacierArche", cf, { ech = V(0.8, ARCHE, 1) }, function()
			k:dans(cf, function()
				local avant: Vector3? = nil
				for q = 0, 8 do -- une voûte en huit blocs
					local a = math.pi * (0.02 + 0.96 * q / 8)
					local p = V(0, (31 * math.sin(a) ^ 0.62 - 1) * ARCHE, -26.5 * math.cos(a))
					if avant then
						k:bloc(V(9, 7.4, (p - avant).Magnitude + 1.5), CFrame.lookAt((p + avant) / 2, p), GLACE)
					end
					avant = p
				end
			end)
		end)
		-- dessous : un rocher de glace, le soin posé dessus
		Chantier.boite(k, "GlacierBlocB", CFrame.new(), V(11, 5, 8), GLACE_2)
		k:soin(V(0, 5, 0))
		k:grappin(V(0, 46, 0))

		Chantier.symetrique(k, function(_cote: number)
			-- le plateau : un bloc de banquise, plat dessus
			local c = V(28, 0, 23)
			k:bloc(V(16, PLATEAU - 0.4, 18), CFrame.new(c + V(0, (PLATEAU - 0.4) / 2, 0)), BANQUISE)
			k:bloc(V(16.4, 0.8, 18.4), CFrame.new(c + V(0, PLATEAU - 0.4, 0)), NEIGE)
			for _, f in { { 0, -9, math.pi, 16 }, { -8, 0, -math.pi / 2, 18 }, { 0, 9, 0, 16 } } do
				k:tapisser({ "GlacierFalaiseB", "GlacierFalaiseA" }, CFrame.new(c + V(f[1], 0, f[2])) * CFrame.Angles(0, f[3], 0), f[4], PLATEAU - 0.6, Vector2.new(18, PLATEAU), { ech = V(1, 1, 0.35), ombre = false })
			end
			-- on y monte : le tremplin ou les séracs ; et du plateau, un autre tremplin mène en haut de l'arche
			Chantier.rebond(k, V(13, 0.05, 29), V(25, PLATEAU, 24), 9)
			Chantier.boite(k, "GlacierSeracA", CFrame.new(29, 0, 36) * CFrame.Angles(0, 0.3, 0), V(8, 7, 8), GLACE_2)
			Chantier.rebond(k, V(25, PLATEAU + 0.05, 20), V(4, SOMMET, 0), 7)
			-- les lames de glace : de longs murs où courir, qui coupent la vue
			Chantier.boite(k, "GlacierLame", CFrame.new(-12, 0, 18) * CFrame.Angles(0, 1.1, 0), V(24, 16, 4.5), GLACE)
			Chantier.boite(k, "GlacierLame", CFrame.new(-31, 0, 14) * CFrame.Angles(0, math.pi / 2, 0), V(15, 9, 4), GLACE_2)
			-- à couvert
			Chantier.boite(k, "GlacierLame", CFrame.new(0, 0, 32), V(18, 7.5, 4.5), GLACE_2)
			Chantier.boite(k, "GlacierBlocA", CFrame.new(28, PLATEAU, 16.5), V(7, 3.6, 4), GLACE)
			Chantier.boite(k, "GlacierBlocA", CFrame.new(11, 0, 12), V(7, 5, 5.4), GLACE)
			Chantier.boite(k, "OrbiteCaisse", CFrame.new(-26, 0, 34) * CFrame.Angles(0, 0.5, 0), V(5.4, 5, 5), ORANGE_MAT, { A = ORANGE.couleur })
			k:grappin(V(-22, 34, 24))
			-- des fissures claires dans la glace du lac
			k:decor(function()
				for _, f in { { 6, 9, 0.5, 9 }, { -5, 11.5, -0.9, 7 }, { 11, 4, 1.4, 8 }, { -11.5, 6, 0.2, 6 } } do
					k:bloc(V(0.16, 0.06, f[4]), CFrame.new(f[1], 0.23, f[2]) * CFrame.Angles(0, f[3], 0), LAC_BORD)
				end
			end)
			-- cristaux, balise, motoneige et manchots : la vie de la banquise
			k:modele("GlacierCristaux", CFrame.new(-34, 0, 44) * CFrame.Angles(0, 1, 0), { ech = Vector3.one * 1.2 })
			k:modele("GlacierCristaux", CFrame.new(34.5, 0, 5) * CFrame.Angles(0, 2, 0), { ech = Vector3.one * 0.8 })
			k:modele("GlacierBalise", CFrame.new(34, PLATEAU, 30))
			k:modele("GlacierManchot", CFrame.new(33, PLATEAU, 25) * CFrame.Angles(0, 1.2, 0))
			k:modele("GlacierManchot", CFrame.new(34.5, PLATEAU, 22.6) * CFrame.Angles(0, 1.7, 0), { ech = Vector3.one * 0.8 })
			k:modele("GlacierLampe", CFrame.new(-35, 0, 27) * CFrame.Angles(0, math.pi / 2, 0))
			k:lumiere(V(-30, 11, 27), ORANGE.couleur, 36, 1.4)
			k:lumiere(V(10, 9, 6), CYAN.couleur, 38, 1.3)
			k:lumiere(V(0, 12, 40), CYAN.couleur, 38, 1)
			k:decor(function()
				for i = 0, 3 do
					k:modele(if i % 2 == 0 then "GlacierCreteA" else "GlacierCreteB", CFrame.new(X + 8, HAUT - 3, -44 + i * 30) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(1.15, 0.7, 1), ombre = false })
				end
				for i, t in { { 100, 40, 6 }, { 30, 140, 7 }, { -84, 110, 6 } } do
					k:habiller(if i % 2 == 0 then "GlacierMontagneA" else "GlacierMontagneB", CFrame.new(t[1], -10, t[2]) * CFrame.Angles(0, i * 2, 0), { ech = V(t[3] * 0.6, t[3] * 0.62, t[3] * 0.6), ombre = false }, function()
						k:coin(V(90, 90, 60), CFrame.new(t[1], 30, t[2]) * CFrame.Angles(0, i * 2, 0), NEIGE)
					end)
				end
			end)
		end)
	end,
}
