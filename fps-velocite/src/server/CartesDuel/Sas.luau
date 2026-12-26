--!strict
-- 🛰️ SAS 7 (duel) : le quai de chargement d'une station. Des conteneurs empilés à escalader,
-- une coursive de chaque côté, et le vide de l'espace au-dessus.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local COQUE = S(206, 212, 224, M.SmoothPlastic, 0, 0.05)
local COQUE_2 = S(150, 158, 174, M.Metal)
local SOL = S(98, 106, 122, M.DiamondPlate)
local ORANGE = S(255, 128, 30, M.Neon)
local BLEU = S(60, 170, 255, M.Neon)
local CONTENEUR_A = S(196, 104, 40, M.Metal)
local CONTENEUR_B = S(60, 104, 168, M.Metal)
local VERRE = Color3.fromRGB(150, 210, 255)

local X, Z = 32, 52

local function conteneur(k: Kit.Kit, cf: CFrame, orange: boolean, haut: number?)
	Chantier.boite(k, if orange then "OrbiteConteneurA" else "OrbiteConteneurB", cf, V(8.4, haut or 8.2, 18.4), if orange then CONTENEUR_A else CONTENEUR_B)
end

return {
	demi = Vector2.new(X, Z),
	haut = 72,
	vide = -14,
	departs = { V(-8, 0, 45), V(8, 0, 45) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = BLEU.couleur, B = ORANGE.couleur }
		Chantier.sol(k, "OrbiteSol", 0, X * 2, Z * 2, SOL)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 32, {
			modeles = { "OrbiteMur" }, cote = Vector2.new(36, 16), style = COQUE, neon = BLEU, recul = 1.2, options = { A = BLEU.couleur, V = VERRE },
		})
		-- au centre : deux conteneurs croisés, le soin posé dessus
		conteneur(k, CFrame.new(0, 0, 0), true)
		conteneur(k, CFrame.new(0, 8.2, 0) * CFrame.Angles(0, math.pi / 2, 0), false)
		k:soin(V(0, 16.4, 0))
		k:grappin(V(0, 40, 0))

		-- le rail du quai : des conteneurs passent au-dessus, d'un bout à l'autre, chacun dans son sens
		k:decor(function()
			for _, c in { -1, 1 } do
				k:bloc(V(1.1, 1.1, 190), CFrame.new(c * 21, 58, 0), COQUE_2)
				local charge = k:groupe("Charge", CFrame.new(c * 21, 50, -c * 92), function()
					k:modele(if c == 1 then "OrbiteConteneurA" else "OrbiteConteneurB", CFrame.new(c * 21, 48, -c * 92), { ech = V(0.75, 0.75, 0.75) })
					k:bloc(V(3, 1.4, 5), CFrame.new(c * 21, 57, -c * 92), COQUE)
					k:bloc(V(0.35, 3, 0.35), CFrame.new(c * 21, 55.4, -c * 92 - 1.6), COQUE_2)
					k:bloc(V(0.35, 3, 0.35), CFrame.new(c * 21, 55.4, -c * 92 + 1.6), COQUE_2)
					k:bloc(V(3.2, 0.3, 0.5), CFrame.new(c * 21, 56.2, -c * 92 + 2.5), if c == 1 then ORANGE else BLEU)
				end)
				k:animer(charge, "Defile", { Vers = (k.repere * CFrame.new(c * 21, 50, c * 92)).Position, Duree = 24 + c * 3 })
			end
		end)

		Chantier.symetrique(k, function(cote: number)
			local n1 = if cote == 1 then ORANGE else BLEU
			-- la pile du côté droit : un escalier de conteneurs
			conteneur(k, CFrame.new(15, 0, 21), cote == 1)
			conteneur(k, CFrame.new(15, 8.2, 24), cote == 2)
			conteneur(k, CFrame.new(-13, 0, 17) * CFrame.Angles(0, math.pi / 2, 0), cote == 2)
			-- la coursive : le long du mur, à mi-hauteur
			k:cacher(k:repeter("OrbiteBras", CFrame.new(-27.5, 15.4, 14), 40, 10, 8, { A = n1.couleur, ech = V(0.72, 0.5, 1) }), function()
				k:bloc(V(9, 1.2, 40), CFrame.new(-27.5, 15.4, 14), COQUE_2)
				k:decor(function()
					k:bloc(V(0.3, 0.4, 40), CFrame.new(-23, 16, 14), n1)
				end)
			end)
			for _, z in { -4, 32 } do
				Chantier.boite(k, "OrbiteColonne", CFrame.new(-28, 0, z), V(4.4, 14.8, 4.4), COQUE_2)
			end
			k:remonter(V(-15, 0.05, 30), V(-1, 0, 0), 16, 10)
			-- à couvert
			Chantier.boite(k, "OrbiteAile", CFrame.new(0, 0, 33), V(17, 9, 1.6), COQUE_2, { A = n1.couleur })
			for i, p in { V(22, 0, 38), V(26.5, 0, 38.5), V(24, 4.4, 38), V(-6, 0, 28) } do
				Chantier.boite(k, "OrbiteCaisse", CFrame.new(p) * CFrame.Angles(0, i * 0.3, 0), V(4.6, 4.4, 4.4), COQUE, { A = n1.couleur })
			end
			k:grappin(V(20, 36, -20))
			k:lumiere(V(-24, 24, 20), n1.couleur, 40, 1.3)
			k:lumiere(V(8, 14, 34), Color3.fromRGB(220, 235, 255), 42, 1.2)
			k:lumiere(V(22, 14, 4), BLEU.couleur, 36, 1.1)
			k:decor(function()
				-- une navette à quai, des rochers qui dérivent
				k:habiller("OrbiteNavette", CFrame.new(62, 14, 20) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(1.4, 1.4, 1.4), A = ORANGE.couleur, B = BLEU.couleur, ombre = false }, function()
					k:bloc(V(18, 10, 30), CFrame.new(62, 20, 20), COQUE)
				end)
				for i, t in { { 96, 50, 60, 1.6 }, { -20, 58, 120, 2.2 }, { -92, 34, 44, 1.3 }, { 40, -30, 110, 1.8 } } do
					k:habiller("OrbiteAsteroide", CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(i, i * 2, 0), { ech = Vector3.one * t[4], ombre = false }, function()
						k:boule(10 * t[4], CFrame.new(t[1], t[2], t[3]), S(92, 82, 78, M.Slate))
					end)
				end
			end)
		end)
		k:modele("OrbiteAnneaux", CFrame.new(0, 150, 0) * CFrame.Angles(0.5, 0, 0.3), { ech = V(4, 4, 4), A = ORANGE.couleur, C = VERRE, ombre = false })
	end,
}
