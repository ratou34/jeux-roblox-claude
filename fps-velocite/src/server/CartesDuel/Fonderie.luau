--!strict
-- 🏭 FONDERIE (duel) : un pont traverse la salle et relie deux galeries. En haut, on va vite mais on est vu ;
-- en dessous, on passe à couvert entre les piliers. Le soin est au milieu du pont : il faut s'y montrer.

local Chantier = require(script.Parent.Parent.ChantierDuel)
local Kit = require(script.Parent.Parent.Cartes.Kit)
local M = Enum.Material
local S = Kit.style
local V = Vector3.new

local BASALTE = S(134, 120, 114, M.Basalt)
local PIERRE = S(150, 128, 114, M.Slate)
local FER = S(96, 88, 88, M.CorrodedMetal)
local LAVE = S(255, 110, 16, M.Neon)
local OR = S(255, 190, 64, M.Neon)
local JOUR = Color3.fromRGB(255, 222, 184)

local X, Z = 38, 50
local GALERIE = 12 -- le dessus des galeries et du pont

return {
	demi = Vector2.new(X, Z),
	haut = 74,
	vide = -14,
	departs = { V(-9, 0, 43), V(9, 0, 43) },
	construire = function(k: Kit.Kit)
		k.couleurs = { A = OR.couleur, B = LAVE.couleur, C = OR.couleur }
		local MUR: Chantier.Mur = { modeles = { "ForgeMur" }, cote = Vector2.new(19, GALERIE), style = PIERRE, neon = OR, options = { A = OR.couleur, B = LAVE.couleur } }
		Chantier.sol(k, "ForgeSol", 0, X * 2, Z * 2, BASALTE)
		Chantier.enceinte(k, Vector2.new(X, Z), 0, 34, {
			modeles = { "ForgeMur" }, cote = Vector2.new(22, 17), style = PIERRE, neon = LAVE, options = { A = LAVE.couleur, B = OR.couleur },
		})
		-- le pont, d'une galerie à l'autre ; le soin est au milieu
		k:habiller("ForgePont", CFrame.new(0, GALERIE, 0) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(37 / 28, 1, 0.92) }, function()
			k:bloc(V(8.6, 1.6, 37), CFrame.new(0, GALERIE - 0.8, 0), PIERRE)
		end)
		k:soin(V(0, GALERIE, 0))
		k:modele("ForgeMarteau", CFrame.new(0, 40, 0) * CFrame.Angles(0, math.pi / 2, 0), { ech = V(0.6, 0.55, 0.6) })
		k:grappin(V(0, 38, 0))

		Chantier.symetrique(k, function(_cote: number)
			-- la galerie : deux gros piliers, et un passage dessous
			for _, sx in { -1, 1 } do
				Chantier.immeuble(k, CFrame.new(sx * 12.5, 0, 24), V(13, GALERIE, 11), MUR, "ForgePaveSol")
			end
			k:habiller("ForgePont", CFrame.new(0, GALERIE, 24), { ech = V(12.4 / 28, 1, 11 / 9.8) }, function()
				k:bloc(V(12, 1.6, 11), CFrame.new(0, GALERIE - 0.8, 24), PIERRE)
			end)
			-- on y monte : la rampe d'un côté, le trampoline de l'autre
			Chantier.rampe(k, "ForgeRampe", CFrame.new(-29, 0, 24) * CFrame.Angles(0, math.pi / 2, 0), V(9, GALERIE, 20), PIERRE)
			Chantier.rebond(k, V(29, 0.05, 27), V(14, GALERIE, 24), 9)
			-- sous le pont : deux colonnes, on se cache derrière
			Chantier.boite(k, "ForgeOrgue", CFrame.new(0, 0, 9.5), V(5.4, GALERIE - 1.8, 5.4), BASALTE)
			-- les longs murs où courir, entre le centre et les côtés
			local stele = CFrame.new(20.5, 8, 2) * CFrame.Angles(0, -math.pi / 2, 0)
			k:habiller("ForgeStele", stele, { ech = V(22 / 40, 16 / 18, 1.2) }, function()
				k:bloc(V(22, 16, 3), stele, PIERRE)
			end)
			Chantier.boite(k, "ForgeOrgue", CFrame.new(-30, 0, 5), V(7, 19, 7), BASALTE)
			-- à couvert : au départ, sur la galerie, dans les couloirs
			Chantier.boite(k, "ForgeMuret", CFrame.new(0, 0, 34.5), V(17, 6.6, 4), PIERRE)
			Chantier.boite(k, "ForgeMuret", CFrame.new(12.5, GALERIE, 20), V(8, 3.4, 2.8), PIERRE)
			Chantier.boite(k, "ForgeWagonnet", CFrame.new(29.5, 0, 12) * CFrame.Angles(0, 0.3, 0), V(5.6, 5.4, 8.2), FER)
			Chantier.boite(k, "ForgeEnclume", CFrame.new(-27, 0, 38) * CFrame.Angles(0, 0.5, 0), V(10, 4.8, 4), FER)
			k:grappin(V(-24, 32, 14))
			-- la fonderie : les fourneaux allumés au fond, des chaînes, des braseros
			k:modele("ForgeFoyer", CFrame.new(X - 5, 0, 43) * CFrame.Angles(0, -math.pi / 2, 0), { ech = V(0.7, 0.8, 0.7) })
			k:modele("ForgeCrane", CFrame.new(0, 21, Z - 1) * CFrame.Angles(0, math.pi, 0), { ech = V(1.5, 1.5, 0.9) })
			-- le métal en fusion : il tombe de la gueule du crâne dans un bassin, puis file jusqu'au centre dans une rigole
			-- grillagée, à ras du sol (on marche dessus, il ne blesse personne)
			k:decor(function()
				k:bloc(V(2.6, 17, 0.8), CFrame.new(0, 8.5, Z - 2.2), LAVE)
				k:bloc(V(1.1, 16.6, 1), CFrame.new(0.2, 8.4, Z - 2.3), OR)
				k:cylindre(3.4, 0.5, CFrame.new(0, 0.25, Z - 3.6), FER)
				k:cylindre(2.8, 0.56, CFrame.new(0, 0.28, Z - 3.6), OR)
				k:bloc(V(3.2, 0.16, Z - 6), CFrame.new(0, 0.08, (Z - 6) / 2), FER)
				k:bloc(V(2, 0.2, Z - 6), CFrame.new(0, 0.1, (Z - 6) / 2), LAVE)
				for i = 0, 10 do
					k:bloc(V(2.6, 0.12, 0.4), CFrame.new(0, 0.24, 2 + i * 4), FER)
				end
				for i = 1, 3 do -- des coulées plus claires, qui avancent vers le centre
					k:animer(k:bloc(V(1.2, 0.22, 4.5), CFrame.new(0, 0.11, Z - 4), OR), "Defile", { Vers = (k.repere * CFrame.new(0, 0.11, 3)).Position, Duree = 9 + i * 1.7 })
				end
			end)
			k:particules(V(3, 0.4, 2), CFrame.new(0, 0.8, Z - 3.6), {
				Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(6, 13),
				SpreadAngle = Vector2.new(38, 38), Acceleration = V(0, -24, 0), Size = NumberSequence.new(0.3, 0), LightEmission = 1,
				Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 80, 0)),
			})
			k:repeter("ForgeChaine", CFrame.lookAt(V(-14, 33, 6), V(0, 40, 0)), 32, 10, 10)
			local p = V(-34, 0, 45)
			k:habiller("ForgeBrasero", CFrame.new(p), { C = OR.couleur }, function()
				k:cylindre(1.8, 4, CFrame.new(p + V(0, 2, 0)), FER)
			end)
			k:lumiere(p + V(0, 8, 0), OR.couleur, 32, 1.6)
			k:lumiere(V(X - 8, 8, 40), LAVE.couleur, 32, 1.5)
			k:lumiere(V(8, 7, 14), OR.couleur, 32, 1.2) -- sous le pont : on y voit clair
			k:lumiere(V(-24, 18, 10), JOUR, 46, 1.3)
			k:lumiere(V(0, 16, 40), JOUR, 46, 1.5) -- les départs et les couloirs : jamais dans le noir
			k:lumiere(V(30, 15, 16), JOUR, 40, 1.3)
			k:decor(function()
				for i, t in { { 66, 24, -1.57 }, { 60, 76, -2.3 }, { 12, 84, math.pi }, { -40, 84, math.pi }, { -68, 50, 1.9 } } do
					k:habiller("ForgeFalaise", CFrame.new(t[1], -20, t[2]) * CFrame.Angles(0, t[3], 0), { ech = V(1.7, 0.95 + i % 2 * 0.2, 1), ombre = false }, function()
						k:bloc(V(44, 74, 14), CFrame.new(t[1], 17, t[2]) * CFrame.Angles(0, t[3], 0), BASALTE)
					end)
				end
			end)
		end)
	end,
}
