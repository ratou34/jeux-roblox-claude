--!strict
-- 🏬 ATRIUM (duel) : le cœur d'un centre commercial de nuit. Petit au sol, mais trois étages de haut :
-- on se bat de balcon en balcon, et le soin est tout en haut, sur la passerelle.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local OR = S(255, 190, 70, M.Neon)
local ROUGE = S(255, 62, 92, M.Neon)
local TURQUOISE = S(60, 230, 220, M.Neon)
local FACADE = S(96, 72, 104, M.SmoothPlastic, 0, 0.12)
local MARBRE = S(82, 74, 98, M.Marble, 0, 0.08)
local METAL = S(112, 98, 128, M.Metal, 0, 0.1)
local ROSE_PIECE = Color3.fromRGB(255, 170, 130)
local BLEU_PIECE = Color3.fromRGB(150, 140, 226)

local CHAUD = Color3.fromRGB(255, 228, 206) -- la lumière des vitrines

local X, Z = 24, 32
local E1, E2 = 13, 27 -- le dessus des deux étages
local HAUT = 46

-- Un plancher d'étage : `cf` au milieu du dessus
local function plancher(k: Kit.Kit, cf: CFrame, large: number, long: number, a: Kit.Style, b: Kit.Style)
	Chantier.boite(k, "NeonRoute", cf * CFrame.new(0, -1.6, 0), V(large, 1.6, long), METAL, { A = a.couleur, B = b.couleur })
end

return {
	demi = Vector2.new(X, Z),
	haut = 76,
	vide = -12,
	departs = { V(-11, 0, 26), V(-3, 0, 27) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = OR.couleur, B = ROUGE.couleur }
		Chantier.sol(k, "NeonSol", 0, X * 2, Z * 2, MARBRE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, HAUT, {
			modeles = { "NeonFacadeC", "NeonFacadeA", "NeonFacadeB" }, cote = Vector2.new(20, 15.4), style = FACADE, neon = OR,
			options = { A = OR.couleur, B = ROUGE.couleur, C = BLEU_PIECE },
		})
		-- le pilier central porte la passerelle du haut
		Chantier.boite(k, "NeonPilier", CFrame.new(0, 0, 0), V(7, E2 - 1.6, 7), METAL, { A = OR.couleur, B = TURQUOISE.couleur })
		plancher(k, CFrame.new(0, E2, 0), 7, (Z - 9) * 2, OR, ROUGE)
		-- de la lumière monte sans arrêt le long de ses quatre faces, comme un ascenseur
		k:decor(function()
			for q = 0, 3 do
				local face = CFrame.Angles(0, q * math.pi / 2, 0)
				for i = 1, 2 do
					local trait = k:bloc(V(2.4, 0.35, 0.25), face * CFrame.new(0, 0.6, 3.7), if q % 2 == 0 then OR else TURQUOISE)
					k:animer(trait, "Defile", { Vers = (k.repere * face * CFrame.new(0, E2 - 3.6, 3.7)).Position, Duree = 3 + q * 0.35 + i * 0.6 })
				end
			end
		end)
		k:soin(V(0, E2, 0))
		k:grappin(V(0, 50, 0))

		Chantier.symetrique(k, function(cote: number)
			local n1, n2 = if cote == 1 then OR else ROUGE, if cote == 1 then ROUGE else OR
			-- étage 1 : un balcon sur toute la longueur, et un pont vers le pilier
			plancher(k, CFrame.new(X - 4.5, E1, 0), 9, Z * 2, n1, n2)
			plancher(k, CFrame.new(9.5, E1, -4), 12, 8, n1, n2)
			-- la rampe : du sol au premier étage
			Chantier.rampe(k, "NeonRampe", CFrame.new(10.5, 0, 11.5) * CFrame.Angles(0, math.pi, 0), V(9, E1, 23), METAL, { B = n1.couleur, C = n2.couleur })
			-- étage 2 : un balcon au-dessus du départ
			plancher(k, CFrame.new(0, E2, Z - 4.5), X * 2, 9, n2, n1)
			-- d'un étage à l'autre en un rebond
			k:remonter(V(-10.5, 0.05, 11.2), V(-1, 0, 0), E1, 4.6)
			k:remonter(V(X - 5, E1 + 0.05, 17), V(0, 0, 1), E2 - E1, 6)
			-- à couvert : au départ, sur le balcon, en haut
			Chantier.boite(k, "NeonBloc", CFrame.new(-7, 0, 17), V(16, 7.5, 5), METAL, { A = n1.couleur, B = n2.couleur, C = ROSE_PIECE })
			Chantier.boite(k, "NeonCaisse", CFrame.new(-19, 0, 12) * CFrame.Angles(0, 0.3, 0), V(5.4, 5.4, 5.4), METAL, { A = n2.couleur })
			Chantier.boite(k, "NeonBarriere", CFrame.new(X - 5, E1, 8), V(7, 4, 1.8), METAL, { A = n1.couleur })
			Chantier.boite(k, "NeonBarriere", CFrame.new(X - 4, E1, -14), V(7, 4, 1.8), METAL, { A = n2.couleur })
			Chantier.boite(k, "NeonBarriere", CFrame.new(-10, E2, Z - 8), V(9, 4, 1.8), METAL, { A = n2.couleur })
			k:grappin(V(14, 42, 12))
			-- enseignes et grands dessins
			k:modele("NeonEnseigne", CFrame.new(X - 1.6, 24, 4) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.8, 0.8, 0.8), A = n1.couleur, B = n2.couleur })
			k:modele(if cote == 1 then "NeonArtDragon" else "NeonArtOni", CFrame.new(0, 37, Z - 1.6) * CFrame.Angles(0, math.pi, 0), { ech = V(0.85, 0.85, 1), A = n1.couleur, B = n2.couleur })
			k:modele("NeonArtFleches", CFrame.new(X - 1.6, 37, 10) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.7, 0.7, 1), A = TURQUOISE.couleur, B = n2.couleur })
			k:lumiere(V(-14, 9, 22), n1.couleur:Lerp(CHAUD, 0.6), 40, 2)
			k:lumiere(V(17, 9, -6), n2.couleur:Lerp(CHAUD, 0.6), 40, 2)
			k:lumiere(V(-7, 10, 6), CHAUD, 34, 1.5)
			k:lumiere(V(15, 22, 12), n1.couleur:Lerp(CHAUD, 0.5), 42, 2)
			k:lumiere(V(-12, 38, 18), CHAUD, 52, 1.9)
			-- des lanternes pendues dans le vide, et la ville derrière
			k:decor(function()
				for i, p in { V(-9, 41, 4), V(9, 45, 16), V(-6, 47, 20) } do
					k:barre(p, p + V(0, 12, 0), 0.12, METAL)
					k:boule(1.5, CFrame.new(p), if i == 2 then TURQUOISE else n1)
				end
				for i, t in { { 66, 24, 1.15 }, { 48, 92, 1 }, { -30, 104, 1.25 } } do
					k:habiller(if i % 2 == 0 then "NeonTourA" else "NeonTourB", CFrame.new(t[1], -40, t[2]) * CFrame.Angles(0, i, 0), { ech = V(1, t[3], 1), A = n1.couleur, B = n2.couleur, C = ROSE_PIECE, ombre = false }, function()
						k:bloc(V(36, 145 * t[3], 36), CFrame.new(t[1], -40 + 72 * t[3], t[2]) * CFrame.Angles(0, i, 0), FACADE)
						k:bloc(V(36.6, 2, 36.6), CFrame.new(t[1], 60 * t[3], t[2]) * CFrame.Angles(0, i, 0), n1)
					end)
				end
			end)
		end)
	end,
}
