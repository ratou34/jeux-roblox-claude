--!strict
-- 🌇 TERRASSE (duel) : deux toits séparés par une rue en contrebas. Un grand panneau publicitaire
-- coupe le vide en deux : on le longe en courant dessus. Tomber n'est pas grave : ça remonte vite.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local TOIT = S(150, 136, 128, M.Slate)
local FACADE = S(178, 106, 80, M.Brick)
local BETON = S(158, 148, 142, M.Concrete)
local METAL = S(150, 118, 88, M.DiamondPlate)
local ACIER = S(92, 88, 98, M.Metal)
local CYAN = S(36, 214, 196, M.Neon)
local ORANGE = S(255, 120, 30, M.Neon)
local FENETRE = Color3.fromRGB(255, 214, 150)

local X, Z, RUE, BORD = 34, 54, -13, 14

return {
	demi = Vector2.new(X, Z),
	haut = 70,
	vide = -28,
	departs = { V(-8, 0, 47), V(8, 0, 47) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = ORANGE.couleur, B = CYAN.couleur }
		Chantier.sol(k, "ToitsRueSol", RUE, X * 2, BORD * 2 + 2, BETON)
		Chantier.enceinte(k, Vector2.new(X, Z), RUE, 28, {
			modeles = { "ToitsFacadeA", "ToitsFacadeB" }, cote = Vector2.new(22, 14), style = FACADE, neon = ORANGE,
			options = { A = ORANGE.couleur, B = CYAN.couleur, C = FENETRE },
		})
		-- le panneau : un mur au milieu du vide, le soin tout en haut
		Chantier.immeuble(k, CFrame.new(0, RUE, 0), V(5, 29, 22), {
			modeles = { "ToitsFacadeB" }, cote = Vector2.new(22, 14.5), style = ACIER, neon = CYAN,
			options = { A = ORANGE.couleur, B = CYAN.couleur, C = FENETRE },
		})
		k:soin(V(0, RUE + 29, 0))
		for _, c in { -1, 1 } do
			k:modele(if c == 1 then "ToitsArtChat" else "ToitsArtSaut", CFrame.new(c * 3.3, 6, 0) * CFrame.Angles(0, c * math.pi / 2, 0), { ech = V(0.62, 0.62, 1), A = CYAN.couleur, B = ORANGE.couleur })
		end

		Chantier.symetrique(k, function(cote: number)
			local n1, n2 = if cote == 1 then ORANGE else CYAN, if cote == 1 then CYAN else ORANGE
			-- le toit
			Chantier.sol(k, "ToitsSol", 0, X * 2, Z - BORD, TOIT, (Z + BORD) / 2)
			local mur = k:tapisser({ "ToitsFacadeB", "ToitsFacadeA" }, CFrame.new(0, RUE, BORD) * CFrame.Angles(0, math.pi, 0), X * 2, -RUE, Vector2.new(20, 13), { A = n1.couleur, C = FENETRE })
			k:cacher(mur, function()
				k:bloc(V(X * 2, -RUE, 4), CFrame.new(0, RUE / 2, BORD + 2), FACADE)
			end)
			k:decor(function()
				k:bloc(V(X * 2, 0.4, 0.5), CFrame.new(0, 0.1, BORD), n1)
			end)
			-- une passerelle de chaque côté
			k:cacher(k:repeter("ToitsPasserelle", CFrame.new(24, 0, 0), BORD * 2, 9, 8), function()
				k:bloc(V(7, 1, BORD * 2 + 1), CFrame.new(24, -0.5, 0), METAL)
			end)
			-- sur le toit : de quoi se cacher et de quoi grimper
			Chantier.boite(k, "ToitsAbri", CFrame.new(-20, 0, 32), V(11, 11, 9), BETON, { A = n2.couleur, C = FENETRE })
			Chantier.boite(k, "ToitsClim", CFrame.new(3, 0, 34), V(12, 6.5, 5.5), ACIER)
			Chantier.ventilos(k, CFrame.new(3, 6.5, 34), V(12, 6.5, 5.5))
			Chantier.boite(k, "ToitsCiterne", CFrame.new(25, 0, 40), V(9, 15, 9), ACIER)
			Chantier.boite(k, "ToitsMuret", CFrame.new(-7, 0, 18.5), V(11, 3.8, 3), BETON)
			Chantier.boite(k, "ToitsBloc", CFrame.new(14, 0, 22), V(5, 5.5, 5), BETON)
			-- un étage en plus, contre le mur : on y monte en courant dessus ou au grappin
			Chantier.immeuble(k, CFrame.new(-28.5, 0, 48), V(11, 16, 12), {
				modeles = { "ToitsFacadeA" }, cote = Vector2.new(12, 8), style = FACADE, neon = n2, options = { A = n1.couleur, C = FENETRE },
			}, "ToitsSol")
			-- dans la rue : deux tremplins vers les toits
			k:remonter(V(-20, RUE + 0.05, 4), V(0, 0, 1), -RUE, 10)
			k:remonter(V(10, RUE + 0.05, 4), V(0, 0, 1), -RUE, 10)
			Chantier.boite(k, "ToitsVoiture", CFrame.new(-11, RUE, -3) * CFrame.Angles(0, 1.2, 0), V(5.7, 5, 12.3), ACIER, { A = Color3.fromRGB(255, 70, 50), C = Color3.fromRGB(255, 240, 210) })
			k:grappin(V(-14, 30, 12))
			k:modele("ToitsAntenne", CFrame.new(-28, 16, 48), { ech = V(1, 0.6, 1), A = Color3.fromRGB(255, 70, 50) })
			k:modele("ToitsArtSoleil", CFrame.new(0, 17, Z - 1.6) * CFrame.Angles(0, math.pi, 0), { ech = V(0.9, 0.9, 1), A = n1.couleur, B = n2.couleur })
			k:lumiere(V(-6, 9, 30), n1.couleur, 40, 1)
			k:lumiere(V(16, RUE + 8, 4), FENETRE, 34, 1.4)
			k:decor(function()
				for i, t in { { 82, 40, 0.8 }, { 58, 112, 1 }, { -24, 122, 0.9 }, { -88, 84, 1.1 } } do
					k:habiller("ToitsTour", CFrame.new(t[1], -70, t[2]) * CFrame.Angles(0, i * 0.7, 0), { ech = V(1, t[3], 1), A = n1.couleur, B = n2.couleur, C = FENETRE, ombre = false }, function()
						k:bloc(V(32, 140 * t[3], 32), CFrame.new(t[1], -70 + 70 * t[3], t[2]) * CFrame.Angles(0, i * 0.7, 0), FACADE)
					end)
				end
			end)
		end)
	end,
}
