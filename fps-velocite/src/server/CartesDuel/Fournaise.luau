--!strict
-- 🔥 FOURNAISE (duel) : une enclume sur son socle au centre, un cercle de colonnes autour,
-- deux longues stèles pour courir, et des corniches au-dessus de la lave.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BASALTE = S(112, 98, 96, M.Basalt)
local PIERRE = S(142, 122, 112, M.Slate)
local OBSIDIENNE = S(52, 45, 58, M.Slate)
local FER = S(88, 82, 84, M.CorrodedMetal)
local LAVE = S(255, 92, 10, M.Neon)
local LAVE_CLAIRE = S(255, 176, 50, M.Neon)

local X, Z = 38, 50

return {
	demi = Vector2.new(X, Z),
	haut = 72,
	vide = -14,
	departs = { V(-8, 0, 43), V(8, 0, 43) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = LAVE.couleur, B = LAVE_CLAIRE.couleur, C = LAVE_CLAIRE.couleur }
		Chantier.sol(k, "ForgeSol", 0, X * 2, Z * 2, BASALTE)
		k:carreler("ForgeBraises", CFrame.new(0, 0.12, 0), X * 2, Z * 2, 32, nil, 2)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 34, {
			modeles = { "ForgeMur" }, cote = Vector2.new(22, 17), style = PIERRE, neon = LAVE, options = { A = LAVE.couleur, B = LAVE_CLAIRE.couleur },
		})
		-- le socle rond et l'enclume ; le soin est de l'autre côté de l'enclume, quel que soit ton côté
		k:habiller("ForgeDisque", CFrame.identity, { ech = V(0.55, 0.6, 0.55) }, function()
			k:cylindre(15, 2.98, CFrame.new(0, 1.49, 0), OBSIDIENNE)
			k:cylindre(6.4, 1.8, CFrame.new(0, 3.88, 0), OBSIDIENNE)
		end)
		Chantier.boite(k, "ForgeEnclume", CFrame.new(17 * 0.13, 4.8, 0), V(17, 8, 6.4), FER)
		k:soin(V(0, 11.6, 0))
		-- le marteau géant, pendu à ses chaînes, monte et descend doucement au-dessus de l'enclume
		k:animer(k:groupe("Marteau", CFrame.new(0, 34, 0), function()
			k:modele("ForgeMarteau", CFrame.new(0, 34, 0), { ech = V(0.62, 0.62, 0.62) })
		end), "Flotte", { Hauteur = 0.7, Vitesse = 0.9 })
		k:grappin(V(0, 32, 0))

		Chantier.symetrique(k, function(cote: number)
			-- quatre colonnes de basalte autour du centre
			for _, sx in { -1, 1 } do
				Chantier.boite(k, "ForgeOrgue", CFrame.new(sx * 14, 0, 20), V(7.6, if sx == 1 then 24 else 17, 7.6), BASALTE)
			end
			-- la stèle : un long mur entre le centre et le couloir
			-- (ses pieds sont sous le sol)
			local stele = CFrame.new(23.5, 8.5, 6) * CFrame.Angles(0, -math.pi / 2, 0)
			k:habiller("ForgeStele", stele, { ech = V(26 / 40, 17 / 18, 1.3) }, function()
				k:bloc(V(26, 17, 3.2), stele, PIERRE)
				k:bloc(V(27, 1.9, 5.4), stele * CFrame.new(0, -8.5, 0), PIERRE)
			end)
			-- la corniche : contre le mur, en hauteur
			Chantier.immeuble(k, CFrame.new(-31, 0, 26), V(14, 13, 24), {
				modeles = { "ForgeMur" }, cote = Vector2.new(20, 13), style = PIERRE, neon = LAVE, options = { A = LAVE.couleur, B = LAVE_CLAIRE.couleur },
			}, "ForgePaveSol")
			Chantier.rampe(k, "ForgeRampe", CFrame.new(-31, 0, 2.5), V(12, 13, 23), PIERRE)
			Chantier.boite(k, "ForgeMuret", CFrame.new(-26.5, 13, 32), V(4, 3.4, 9), PIERRE)
			-- à couvert au départ
			Chantier.boite(k, "ForgeMuret", CFrame.new(0, 0, 33), V(16, 6.5, 4), PIERRE)
			Chantier.boite(k, "ForgeWagonnet", CFrame.new(27, 0, 33) * CFrame.Angles(0, 0.4, 0), V(5.6, 5.4, 8.2), FER)
			k:remonter(V(31, 0.05, 20), V(0, 0, -1), 17, 10)
			k:grappin(V(-24, 30, -14))
			-- braseros, chaînes, falaises derrière
			for _, p in { V(-33, 13, 36), V(17, 0, 45), V(-19, 0, 45) } do
				k:habiller("ForgeBrasero", CFrame.new(p), { C = LAVE_CLAIRE.couleur }, function()
					k:cylindre(1.8, 4, CFrame.new(p + V(0, 2, 0)), FER)
				end)
				k:lumiere(p + V(0, 8, 0), LAVE_CLAIRE.couleur, 30, 1.6)
			end
			k:lumiere(V(8, 14, 12), LAVE.couleur, 38, 1.4)
			k:modele("ForgeCrane", CFrame.new(0, 21, Z - 1) * CFrame.Angles(0, math.pi, 0), { ech = V(1.5, 1.5, 0.9) })
			k:repeter("ForgeChaine", CFrame.lookAt(V(16, 32, 10), V(0, 38, 0)), 32, 10, 10)
			k:decor(function()
				for i, t in { { 66, 24, -1.57 }, { 60, 76, -2.3 }, { 12, 84, math.pi }, { -40, 84, math.pi }, { -68, 50, 1.9 } } do
					k:habiller("ForgeFalaise", CFrame.new(t[1], -20, t[2]) * CFrame.Angles(0, t[3], 0), { ech = V(1.7, 0.9 + i % 2 * 0.25, 1), ombre = false }, function()
						k:bloc(V(44, 74, 14), CFrame.new(t[1], 17, t[2]) * CFrame.Angles(0, t[3], 0), BASALTE)
					end)
				end
			end)
		end)
	end,
}
