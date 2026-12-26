--!strict
-- 🏀 REBOND (duel) : un terrain de jeu sur un toit, avec des trampolines partout. Une piste ronde au milieu,
-- posée sur un pilier ; deux tours et deux abris autour. On passe de l'un à l'autre en rebondissant.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local TOIT = S(150, 136, 128, M.Slate)
local FACADE = S(178, 106, 80, M.Brick)
local BETON = S(158, 148, 142, M.Concrete)
local ACIER = S(92, 88, 98, M.Metal)
local ROSE = S(255, 80, 170, M.Neon)
local JAUNE = S(255, 206, 60, M.Neon)
local FENETRE = Color3.fromRGB(255, 214, 150)

local X, Z = 36, 48
local PISTE, TOUR, ABRI = 14, 21, 8.5 -- le dessus de la piste, des tours et des abris

return {
	demi = Vector2.new(X, Z),
	haut = 78,
	vide = -14,
	departs = { V(-8, 0, 41), V(8, 0, 41) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = ROSE.couleur, B = JAUNE.couleur }
		Chantier.sol(k, "ToitsSol", 0, X * 2, Z * 2, TOIT)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 34, {
			modeles = { "ToitsFacadeB", "ToitsFacadeA" }, cote = Vector2.new(24, 17), style = FACADE, neon = ROSE,
			options = { A = ROSE.couleur, B = JAUNE.couleur, C = FENETRE },
		})
		-- la piste ronde, sur son pilier ; le soin est dessus
		Chantier.immeuble(k, CFrame.new(), V(9, PISTE - 1.2, 9), {
			modeles = { "ToitsFacadeA" }, cote = Vector2.new(9, 6.4), style = FACADE, options = { A = JAUNE.couleur, C = FENETRE },
		})
		k:habiller("ToitsHeliport", CFrame.new(0, PISTE - 1.2, 0), { ech = V(0.75, 0.74, 0.75) }, function()
			k:cylindre(11.4, 1.2, CFrame.new(0, PISTE - 0.6, 0), BETON)
		end)
		k:soin(V(0, PISTE, 0))
		k:grappin(V(0, 46, 0))

		Chantier.symetrique(k, function(cote: number)
			local n1, n2 = if cote == 1 then ROSE else JAUNE, if cote == 1 then JAUNE else ROSE
			-- la tour : le point le plus haut
			Chantier.immeuble(k, CFrame.new(-27, 0, 13), V(13, TOUR, 13), {
				modeles = { "ToitsFacadeB" }, cote = Vector2.new(13, 10.5), style = FACADE, neon = n2, options = { A = n2.couleur, B = n1.couleur, C = FENETRE },
			}, "ToitsSol")
			Chantier.boite(k, "ToitsMuret", CFrame.new(-27, TOUR, 17.6), V(9, 3.6, 2.6), BETON)
			-- l'abri : à mi-hauteur
			Chantier.immeuble(k, CFrame.new(27, 0, 25), V(14, ABRI, 13), {
				modeles = { "ToitsFacadeA" }, cote = Vector2.new(14, ABRI), style = FACADE, neon = n1, options = { A = n1.couleur, C = FENETRE },
			}, "ToitsSol")
			Chantier.boite(k, "ToitsClim", CFrame.new(29.6, ABRI, 27.5) * CFrame.Angles(0, math.pi / 2, 0), V(6, 3.8, 4), ACIER)
			Chantier.ventilos(k, CFrame.new(29.6, ABRI + 3.8, 27.5) * CFrame.Angles(0, math.pi / 2, 0), V(6, 3.8, 4))
			-- les trampolines : sol → tour, sol → abri, sol → piste, abri → piste
			Chantier.rebond(k, V(-13.5, 0.05, 21), V(-26, TOUR, 13))
			Chantier.rebond(k, V(13.5, 0.05, 25), V(25, ABRI, 25))
			Chantier.rebond(k, V(3, 0.05, 20), V(3, PISTE, 6))
			Chantier.rebond(k, V(24.5, ABRI + 0.05, 23), V(5, PISTE, 4))
			-- à couvert au départ
			Chantier.boite(k, "ToitsMuret", CFrame.new(0, 0, 32.5), V(20, 8.2, 5.4), BETON)
			Chantier.boite(k, "ToitsBloc", CFrame.new(-20, 0, 33) * CFrame.Angles(0, 0.5, 0), V(5.4, 5.8, 5.4), BETON)
			Chantier.boite(k, "ToitsMuret", CFrame.new(18, 0, 7) * CFrame.Angles(0, math.pi / 2, 0), V(10, 4.6, 3), BETON)
			k:grappin(V(-12, 40, 26))
			-- au mur : un sauteur géant ; des lampadaires, et la ville derrière
			k:modele(if cote == 1 then "ToitsArtSaut" else "ToitsArtChat", CFrame.new(0, 19, Z - 1.6) * CFrame.Angles(0, math.pi, 0), { ech = V(1.05, 1.05, 1), A = n1.couleur, B = n2.couleur })
			k:modele("ToitsArtSoleil", CFrame.new(X - 1.6, 21, 4) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.7, 0.7, 1), A = n2.couleur, B = n1.couleur })
			k:modele("ToitsAntenne", CFrame.new(-31, TOUR, 9.5), { ech = V(0.9, 0.5, 0.9), A = Color3.fromRGB(255, 70, 50) })
			k:modele("ToitsJardin", CFrame.new(32.5, 0, 41) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(0.6, 0.6, 0.6), ombre = false })
			k:lumiere(V(-10, 10, 36), n1.couleur, 38, 1)
			k:lumiere(V(8, 9, 12), n2.couleur, 34, 1.1)
			k:lumiere(V(20, 20, 18), FENETRE, 40, 1.1)
			k:decor(function()
				for i, t in { { 84, 34, 0.85 }, { 60, 104, 1 }, { -26, 116, 0.9 }, { -88, 70, 1.05 } } do
					k:habiller("ToitsTour", CFrame.new(t[1], -70, t[2]) * CFrame.Angles(0, i * 0.7, 0), { ech = V(1, t[3], 1), A = n1.couleur, B = n2.couleur, C = FENETRE, ombre = false }, function()
						k:bloc(V(32, 140 * t[3], 32), CFrame.new(t[1], -70 + 70 * t[3], t[2]) * CFrame.Angles(0, i * 0.7, 0), FACADE)
					end)
				end
			end)
		end)
	end,
}
