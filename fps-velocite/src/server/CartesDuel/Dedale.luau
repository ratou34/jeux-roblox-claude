--!strict
-- 🌀 DÉDALE (duel) : un labyrinthe de vieux murs. En bas on se cherche, on se surprend au coin ; en haut,
-- on court sur les murs, plus vite, mais on se fait voir. Le soin est sur la place, au milieu.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local PIERRE = S(158, 148, 124, M.Cobblestone)
local PIERRE_2 = S(130, 122, 104, M.Slate)
local PIERRE_3 = S(184, 172, 142, M.Sandstone)
local ECORCE = S(88, 64, 44, M.Wood)
local FEUILLE = S(58, 118, 48, M.LeafyGrass)
local OR = S(255, 196, 70, M.Neon)
local JADE = Color3.fromRGB(40, 230, 160)

local X, Z = 34, 48
local EPAIS = 4.6 -- (gravures comprises)

-- { milieu en x, milieu en z, longueur, hauteur, le long de Z ? }
local MURS: { { any } } = {
	{ -4, 13, 20, 10, false },
	{ 14, 12.5, 19, 13, true },
	{ -25.5, 21, 17, 10, false },
	{ -24, 2, 18, 13, true },
	{ 4, 26, 21, 10, false },
	{ 24.5, 30, 17, 11, true },
	{ -14, 33, 13, 10, true },
}

return {
	demi = Vector2.new(X, Z),
	haut = 70,
	vide = -14,
	departs = { V(-6, 0, 42), V(8, 0, 42) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = OR.couleur, B = JADE }
		Chantier.sol(k, "TempleSol", 0, X * 2, Z * 2, PIERRE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 28, {
			modeles = { "TempleFacade" }, cote = Vector2.new(20, 14), style = PIERRE_2, options = { A = OR.couleur, B = JADE },
		})
		k:soin(V(0, 0, 0))
		k:grappin(V(0, 34, 0))

		Chantier.symetrique(k, function(_cote: number)
			for _, m in MURS do
				local cf = CFrame.new(m[1], 0, m[2]) * CFrame.Angles(0, if m[5] then math.pi / 2 else 0, 0)
				Chantier.boite(k, "TempleMur", cf, V(m[3], m[4], EPAIS), PIERRE_2, { A = OR.couleur })
				-- un filet de lumière sous le chaperon : on voit de loin où passent les murs
				k:decor(function()
					for _, c in { -1, 1 } do
						k:bloc(V(m[3] - 0.6, 0.14, 0.14), cf * CFrame.new(0, m[4] - 0.5, c * EPAIS * 0.5), OR)
					end
				end)
			end
			-- la place : quatre obélisques
			Chantier.boite(k, "TempleObelisque", CFrame.new(7.5, 0, 6), V(3.6, 15, 3.6), PIERRE_3, { A = JADE })
			-- la tour de guet, dans le coin
			Chantier.immeuble(k, CFrame.new(-28, 0, 40), V(12, 16, 12), {
				modeles = { "TempleFacade" }, cote = Vector2.new(12, 8), style = PIERRE, neon = OR, options = { A = OR.couleur, B = JADE },
			}, "TempleSol")
			Chantier.boite(k, "TempleBloc", CFrame.new(-24.4, 16, 36.8), V(4, 3.6, 4), PIERRE_3)
			-- de quoi monter : sur les murs, ou sur la tour
			Chantier.rebond(k, V(-28.5, 0.05, 28.2), V(-28.5, 16, 40.5))
			Chantier.rebond(k, V(-6, 0.05, 19.4), V(-6, 10, 13), 8)
			Chantier.rebond(k, V(19.2, 0.05, 16), V(24.5, 11, 25), 8)
			-- des ruines dans les couloirs
			Chantier.boite(k, "TempleRuine", CFrame.new(29, 0, 14), V(5, 7, 5), PIERRE_3)
			Chantier.boite(k, "TempleSerpent", CFrame.new(16, 0, 41) * CFrame.Angles(0, 3.4, 0), V(8, 5, 5), PIERRE_3, { A = OR.couleur, B = JADE })
			k:grappin(V(-14, 30, 20))
			k:modele("TempleGueule", CFrame.new(1, 13, Z - 1.4) * CFrame.Angles(0, math.pi, 0), { ech = V(1, 0.85, 1), A = OR.couleur, B = JADE })
			Chantier.cascade(k, V(1, 0, Z - 3), 17.5, 0, PIERRE, 2.8) -- entre les deux points de départ
			for i, p in { V(-31, 0, 17), V(31, 0, 22), V(30.5, 0, 45), V(-9.5, 0, 8.5), V(-30, 16, 44), V(10.5, 0, 22) } do
				k:modele("TempleFougere", CFrame.new(p) * CFrame.Angles(0, i, 0), { ech = Vector3.one * (0.6 + i % 3 * 0.15), B = OR.couleur, ombre = false })
			end
			k:lumiere(V(-6, 8, 36), OR.couleur, 34, 1.2)
			k:lumiere(V(20, 8, 8), JADE, 32, 1.1)
			k:lumiere(V(-18, 9, 12), OR.couleur, 34, 1.1)
			k:decor(function()
				for i, t in { { 60, 26, 0.9 }, { 48, 78, 1.1 }, { -28, 84, 1 }, { -62, 54, 0.85 } } do
					k:habiller("TempleArbre", CFrame.new(t[1], -6, t[2]) * CFrame.Angles(0, i * 1.7, 0), { ech = Vector3.one * t[3], ombre = false }, function()
						k:cylindre(3, 50, CFrame.new(t[1], 19, t[2]), ECORCE)
						k:boule(20 * t[3], CFrame.new(t[1], 48, t[2]), FEUILLE)
					end)
				end
				k:habiller("TempleTete", CFrame.new(-14, 10, 92) * CFrame.Angles(0, math.pi, 0), { ech = Vector3.one * 1.3, A = OR.couleur, B = JADE, ombre = false }, function()
					k:bloc(V(36, 40, 30), CFrame.new(-14, 30, 92), PIERRE_2)
				end)
			end)
		end)
	end,
}
