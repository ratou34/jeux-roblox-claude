--!strict
-- 🏛️ SANCTUAIRE (duel) : une pyramide à trois marches, le soin au sommet entre quatre colonnes.
-- De grands murs en ruine sur les côtés, et une arche devant chaque départ.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local PIERRE = S(158, 148, 124, M.Cobblestone)
local PIERRE_2 = S(130, 122, 104, M.Slate)
local PIERRE_3 = S(184, 172, 142, M.Sandstone)
local FALAISE = S(112, 104, 92, M.Rock)
local ECORCE = S(88, 64, 44, M.Wood)
local FEUILLE = S(58, 118, 48, M.LeafyGrass)
local JADE = S(40, 230, 160, M.Neon)
local OR = Color3.fromRGB(255, 214, 110)

local X, Z = 36, 52

return {
	demi = Vector2.new(X, Z),
	haut = 74,
	vide = -14,
	departs = { V(-8, 0, 46), V(8, 0, 46) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = JADE.couleur, B = OR }
		Chantier.sol(k, "TempleSol", 0, X * 2, Z * 2, PIERRE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 32, {
			modeles = { "TempleFacade" }, cote = Vector2.new(24, 16), style = PIERRE_2, options = { A = JADE.couleur, B = OR },
		})
		-- la pyramide
		for i, m in { { 32, 5 }, { 22, 5 }, { 12, 5 } } do
			local y = (i - 1) * 5
			local ok = k:murer({ "TempleFacade" }, CFrame.new(0, y, 0), m[1], m[2], m[1], Vector2.new(11, 5), { A = JADE.couleur, B = OR })
			k:carreler("TempleSol", CFrame.new(0, y + m[2] + 0.04, 0), m[1], m[1], 16)
			k:cacher(ok, function()
				k:bloc(V(m[1], m[2], m[1]), CFrame.new(0, y + m[2] / 2, 0), if i % 2 == 0 then PIERRE_3 else PIERRE)
			end)
			k:decor(function()
				for q = 0, 3 do
					k:bloc(V(m[1] + 0.4, 0.3, 0.3), CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(0, y + m[2] - 0.1, m[1] / 2 + 0.1), JADE)
				end
			end)
		end
		k:soin(V(0, 15, 0))
		k:grappin(V(0, 40, 0))

		Chantier.symetrique(k, function(cote: number)
			-- quatre colonnes au bord de la première marche : on tourne autour, on s'y accroche
			for _, sx in { -1, 1 } do
				Chantier.boite(k, "TempleColonne", CFrame.new(sx * 13.4, 5, 13.4), V(4.6, 19, 4.6), PIERRE_3, { A = JADE.couleur })
			end
			-- le grand mur : un couloir derrière, une piste de course de chaque côté
			Chantier.boite(k, "TempleMur", CFrame.new(-25, 0, 9) * CFrame.Angles(0, math.pi / 2, 0), V(30, 17, 5), PIERRE_2, { A = JADE.couleur })
			-- la terrasse et sa rampe
			Chantier.immeuble(k, CFrame.new(29.5, 0, 24), V(13, 11, 20), {
				modeles = { "TempleFacade" }, cote = Vector2.new(16, 11), style = PIERRE, neon = JADE, options = { A = JADE.couleur, B = OR },
			}, "TempleSol")
			Chantier.rampe(k, "TempleRampe", CFrame.new(29.5, 0, 3.5), V(12, 11, 21), PIERRE_3)
			Chantier.boite(k, "TempleBloc", CFrame.new(25.5, 11, 30), V(4.5, 3.6, 6), PIERRE_3)
			-- à couvert au départ : des ruines
			Chantier.boite(k, "TempleBloc", CFrame.new(0, 0, 35), V(16, 7.5, 6), PIERRE_3)
			Chantier.boite(k, "TempleRuine", CFrame.new(-17, 0, 33), V(6.5, 11, 6.5), PIERRE_3)
			Chantier.boite(k, "TempleSerpent", CFrame.new(-29, 0, 41) * CFrame.Angles(0, 2.6, 0), V(9, 6, 6), PIERRE_3, { A = JADE.couleur, B = OR })
			k:remonter(V(-31, 0.05, 28), V(0, 0, -1), 17, 10)
			k:grappin(V(20, 34, -22))
			k:modele("TempleGueule", CFrame.new(0, 14, Z - 1.4) * CFrame.Angles(0, math.pi, 0), { ech = V(1, 0.95, 1), A = JADE.couleur, B = OR })
			Chantier.cascade(k, V(0, 0, Z - 4), 19.5, Z - 7 - 16, PIERRE_3) -- l'eau sort de la gueule et file jusqu'à la pyramide
			for i, p in { V(-33, 0, 24), V(33, 0, 45), V(20, 0, 46), V(-20, 0, 22), V(33, 11, 32) } do
				k:modele("TempleFougere", CFrame.new(p) * CFrame.Angles(0, i, 0), { ech = Vector3.one * (0.7 + i % 3 * 0.2), B = OR, ombre = false })
			end
			k:lumiere(V(-28, 12, 22), JADE.couleur, 36, 1.1)
			k:lumiere(V(10, 12, 36), OR, 40, 0.9)
			k:decor(function()
				for i, t in { { 62, 30, 0.9 }, { 50, 84, 1.1 }, { -30, 88, 1 }, { -66, 58, 0.85 } } do
					k:habiller("TempleArbre", CFrame.new(t[1], -6, t[2]) * CFrame.Angles(0, i * 1.7, 0), { ech = Vector3.one * t[3], ombre = false }, function()
						k:cylindre(3, 50, CFrame.new(t[1], 19, t[2]), ECORCE)
						k:boule(20 * t[3], CFrame.new(t[1], 48, t[2]), FEUILLE)
					end)
				end
				k:habiller("TempleFalaise", CFrame.new(20, -10, 120) * CFrame.Angles(0, math.pi, 0), { ech = V(4, 1.2, 1.4), ombre = false }, function()
					k:bloc(V(140, 84, 20), CFrame.new(20, 32, 120), FALAISE)
				end)
			end)
		end)
	end,
}
