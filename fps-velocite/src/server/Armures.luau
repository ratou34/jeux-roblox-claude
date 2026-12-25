--!strict
-- 🤖 L'ARMURE DES BOTS : casque, plastron, épaulières, sac à dos… posés sur un corps ordinaire de Roblox.
-- Quatre modèles, un par façon de jouer (StylesBots) : on reconnaît de loin le fonceur du tireur.
-- Rien ici ne change la zone à toucher : les balles et les murs ignorent ces pièces.

local Armures = {}

local V = Vector3.new
local C = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB

-- Les pièces : { forme, taille, place, teinte }, mesurées sur le corps R15 standard (NORMES), puis étirées à la taille du vrai.
--   forme  B bloc, W coin (la pente descend vers l'avant), C cylindre (couché de gauche à droite), S boule
--   teinte N néon, A armure (la couleur du bot, assombrie), S sombre, G gris
type Piece = { any }
local NORMES: { [string]: Vector3 } = {
	Head = V(1.2, 1.2, 1.2), UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1),
	UpperArm = V(1, 1.17, 1), LowerArm = V(1, 1.05, 1), UpperLeg = V(1, 1.22, 1), LowerLeg = V(1, 1.19, 1), Foot = V(1, 0.3, 1),
}
-- (corps en blocs, quand Roblox ne donne pas d'avatar : seulement ce qui a une place dessus)
local SIMPLE: { [string]: string } = { Head = "Head", UpperTorso = "Torso", LeftUpperArm = "Left Arm", RightUpperArm = "Right Arm" }

local COUCHE_AVANT = A(0, math.rad(90), 0) -- un cylindre tourné vers l'avant

local CORPS: { [string]: { Piece } } = {
	Head = {
		{ "B", V(1.34, 0.5, 1.36), C(0, 0.44, 0.04), "A" }, -- la coque
		{ "W", V(1.2, 0.26, 0.3), C(0, 0.4, -0.78), "A" }, -- la visière descend sur le front
		{ "C", V(1.5, 0.5, 0.5), C(0, 0.02, 0.1), "S" }, -- les oreillettes
		{ "B", V(1.16, 0.4, 0.86), C(0, -0.4, -0.26), "S" }, -- la mâchoire
	},
	UpperTorso = {
		{ "B", V(0.94, 0.86, 0.36), C(-0.48, 0.24, -0.55) * A(0, math.rad(12), 0), "A" },
		{ "B", V(0.94, 0.86, 0.36), C(0.48, 0.24, -0.55) * A(0, math.rad(-12), 0), "A" },
		{ "C", V(0.14, 0.42, 0.42), C(0, 0.3, -0.84) * COUCHE_AVANT, "N" }, -- le cœur
		{ "B", V(1.36, 0.46, 0.3), C(0, -0.5, -0.46), "S" },
		{ "B", V(1.5, 0.28, 1.24), C(0, 0.86, 0), "S" }, -- le col
		{ "B", V(1.36, 1.14, 0.52), C(0, 0.12, 0.74), "A" }, -- le sac à dos
		{ "B", V(0.16, 0.8, 0.14), C(-0.38, 0.12, 1.02), "N" },
		{ "B", V(0.16, 0.8, 0.14), C(0.38, 0.12, 1.02), "N" },
	},
	LowerTorso = {
		{ "B", V(2.1, 0.32, 1.14), C(0, 0, 0), "S" },
		{ "B", V(0.46, 0.2, 0.1), C(0, 0, -0.6), "N" },
	},
	UpperArm = {
		{ "B", V(1.2, 0.5, 1.24), C(0.08, 0.42, 0), "A" }, -- (x positif : vers l'extérieur)
		{ "B", V(1.24, 0.07, 1.28), C(0.08, 0.14, 0), "N" },
	},
	LowerArm = { { "B", V(1.14, 0.66, 1.14), C(0, -0.06, 0), "S" } },
	UpperLeg = { { "B", V(0.84, 0.66, 0.26), C(0, -0.02, -0.52), "A" } },
	LowerLeg = {
		{ "B", V(1.12, 0.74, 1.14), C(0, -0.14, 0), "S" },
		{ "W", V(0.76, 0.4, 0.3), C(0, 0.46, -0.6) * A(math.rad(180), 0, math.rad(180)), "A" }, -- la genouillère
	},
	Foot = { { "B", V(1.1, 0.3, 1.24), C(0, 0, -0.1), "G" } },
}

local VISIERE: Piece = { "B", V(1.1, 0.24, 0.16), C(0, 0.1, -0.6), "N" }

-- ce que chaque façon de jouer ajoute
local MODELES: { [string]: { [string]: { Piece } } } = {
	fonceur = { -- massif : des cornes, de grosses épaules à pointe
		Head = { VISIERE,
			{ "W", V(0.2, 0.62, 0.42), C(-0.6, 0.86, -0.14) * A(math.rad(-16), 0, math.rad(14)), "G" },
			{ "W", V(0.2, 0.62, 0.42), C(0.6, 0.86, -0.14) * A(math.rad(-16), 0, math.rad(-14)), "G" },
		},
		UpperArm = { { "B", V(0.94, 0.42, 1.06), C(0.24, 0.78, 0) * A(0, 0, math.rad(-14)), "A" }, { "W", V(0.24, 0.5, 0.4), C(0.5, 1.12, 0), "G" } },
	},
	acrobate = { -- léger : deux ailerons lumineux et une écharpe
		Head = { VISIERE,
			{ "B", V(0.08, 0.3, 0.9), C(-0.76, 0.34, 0.5) * A(math.rad(24), math.rad(-8), 0), "N" },
			{ "B", V(0.08, 0.3, 0.9), C(0.76, 0.34, 0.5) * A(math.rad(24), math.rad(8), 0), "N" },
		},
		UpperTorso = { { "B", V(0.4, 1.3, 0.07), C(-0.4, 0.1, 1.3) * A(math.rad(-24), 0, math.rad(8)), "A" }, { "B", V(0.4, 1, 0.07), C(0.3, 0.24, 1.26) * A(math.rad(-30), 0, math.rad(-10)), "A" } },
	},
	tireur = { -- un seul œil, et une longue antenne, un capteur sur l'épaule
		Head = {
			{ "B", V(1.1, 0.34, 0.14), C(0, 0.1, -0.58), "S" },
			{ "C", V(0.24, 0.4, 0.4), C(0.2, 0.1, -0.7) * COUCHE_AVANT, "N" },
			{ "B", V(0.07, 1.1, 0.07), C(-0.72, 0.7, 0.3) * A(math.rad(-10), 0, 0), "G" },
		},
		UpperTorso = { { "C", V(1.1, 0.3, 0.3), C(-0.62, 1.12, 0.3) * COUCHE_AVANT, "G" }, { "C", V(0.08, 0.24, 0.24), C(-0.62, 1.12, -0.28) * COUCHE_AVANT, "N" } },
	},
	malin = { -- un masque aux yeux en amande et une crête
		Head = {
			{ "B", V(1.12, 0.36, 0.14), C(0, 0.08, -0.58), "S" },
			{ "B", V(0.42, 0.12, 0.12), C(-0.28, 0.1, -0.66) * A(0, 0, math.rad(-18)), "N" },
			{ "B", V(0.42, 0.12, 0.12), C(0.28, 0.1, -0.66) * A(0, 0, math.rad(18)), "N" },
			{ "B", V(0.14, 0.36, 1.24), C(0, 0.82, 0.12), "N" },
		},
	},
}
Armures.MODELES = { "fonceur", "acrobate", "tireur", "malin" }

local FORMES: { [string]: Enum.PartType } = { B = Enum.PartType.Block, W = Enum.PartType.Wedge, C = Enum.PartType.Cylinder, S = Enum.PartType.Ball }

-- `modele` : une des façons de jouer (nil : tirée du nom, toujours la même pour un même bot)
function Armures.poser(corps: Model, couleur: Color3, modele: string?, nom: string)
	local plus = MODELES[modele or ""]
	if not plus then
		local n = 0
		for i = 1, #nom do
			n += string.byte(nom, i)
		end
		plus = MODELES[Armures.MODELES[n % #Armures.MODELES + 1]]
	end
	local teintes = { N = couleur, A = couleur:Lerp(rgb(64, 68, 80), 0.3), S = rgb(30, 32, 40), G = rgb(104, 110, 124) }

	local function poserSur(nomPartie: string, liste: { Piece }, sens: number, norme: Vector3)
		local base = corps:FindFirstChild(nomPartie) :: BasePart?
		local r = Vector3.one
		if base and base:IsA("BasePart") then
			r = base.Size / norme
		else
			base = corps:FindFirstChild(SIMPLE[nomPartie] or "?") :: BasePart?
		end
		if not base then
			return
		end
		for _, d in liste do
			local taille: Vector3, place: CFrame = d[2], d[3]
			if sens < 0 then -- (le côté gauche est le miroir du droit)
				local x, y, z = place:ToEulerAnglesXYZ()
				place = C(-place.X, place.Y, place.Z) * A(x, -y, -z)
			end
			local p = Instance.new("Part")
			p.Name = "Armure"
			p.Shape = FORMES[d[1]]
			p.Size = taille * r
			p.CFrame = base.CFrame * (C(place.Position * r) * place.Rotation)
			p.Color = teintes[d[4]]
			p.Material = if d[4] == "N" then Enum.Material.Neon elseif d[4] == "A" then Enum.Material.SmoothPlastic else Enum.Material.Metal
			p.Reflectance = if d[4] == "A" then 0.08 else 0
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = base
			w.Part1 = p
			w.Parent = p
			p.Parent = corps
		end
	end

	for _, liste in { CORPS, plus } do
		for partie, pieces in liste do
			local norme = NORMES[partie]
			if string.find(partie, "Arm") or string.find(partie, "Leg") or partie == "Foot" then
				poserSur("Right" .. partie, pieces, 1, norme)
				poserSur("Left" .. partie, pieces, -1, norme)
			else
				poserSur(partie, pieces, 1, norme)
			end
		end
	end
end

return Armures
