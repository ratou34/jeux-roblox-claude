--!strict
-- 🦾 L'ÉQUIPEMENT DES BRAS à la première personne : plaques, sangles, coque de la main, petit écran au poignet gauche.
-- Les lumières prennent la couleur du skin et battent avec celles de l'arme (Armes.client.luau).

local Bras = {}

local V = Vector3.new
local METAL, PLAQUE, SANGLE = Color3.fromRGB(100, 108, 126), Color3.fromRGB(64, 70, 85), Color3.fromRGB(20, 21, 26)
local TISSU = Color3.fromRGB(44, 52, 70)

-- La place des deux manches (blender/generer_modeles.py, « bras ») : leur Z va du poignet (-0,65) au coude (0,65)
local MANCHES: { [number]: CFrame } = {
	[1] = CFrame.new(0.1731, -0.3532, 0.8506, 0.98, 0, 0.1988, 0.077, 0.922, -0.3795, -0.1833, 0.3872, 0.9036),
	[-1] = CFrame.new(-0.2724, -0.3096, 0.8379, 0.9416, 0, -0.3367, -0.114, 0.9409, -0.3189, 0.3168, 0.3387, 0.886),
}

-- cote : 1 le bras droit, -1 le gauche. detail : faux = seulement la manche (téléphone, qualité basse). Renvoie les lumières.
function Bras.habiller(bras: Model, cote: number, neon: Color3, detail: boolean): { BasePart }
	local lumieres: { BasePart } = {}
	local repere = bras:GetPivot()
	local manche = repere * MANCHES[cote]
	local function poser(classe: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material): BasePart
		local p = Instance.new(classe) :: BasePart
		p.Name = "Equipement"
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.CanTouch = false
		p.Parent = bras
		return p
	end
	local function lampe(taille: Vector3, cf: CFrame)
		table.insert(lumieres, poser("Part", taille, cf, neon, Enum.Material.Neon))
	end

	-- la manche continue hors de l'écran, même quand le bras se tend loin (recharge)
	poser("Part", V(0.355, 0.355, 2), manche * CFrame.new(0, 0, 1.6), TISSU, Enum.Material.Fabric).Name = "Rallonge"
	-- (la bande de lumière du poignet, faite dans Blender)
	for _, p in bras:GetDescendants() do
		if p:IsA("BasePart") and string.find(p.Name, "Neon") then
			p.Color = neon
			table.insert(lumieres, p)
		end
	end
	if not detail then
		return lumieres
	end

	local metal, lisse = Enum.Material.Metal, Enum.Material.SmoothPlastic
	-- la plaque de l'avant-bras, ses deux bouts en pente
	poser("Part", V(0.28, 0.06, 0.6), manche * CFrame.new(0, 0.2, -0.08), METAL, metal)
	poser("WedgePart", V(0.28, 0.06, 0.12), manche * CFrame.new(0, 0.2, -0.44), METAL, metal)
	poser("WedgePart", V(0.28, 0.06, 0.12), manche * CFrame.new(0, 0.2, 0.28) * CFrame.Angles(0, math.pi, 0), METAL, metal)
	-- la plaque du côté extérieur
	poser("Part", V(0.05, 0.22, 0.52), manche * CFrame.new(0.195 * cote, 0, -0.02), PLAQUE, metal)
	lampe(V(0.02, 0.025, 0.34), manche * CFrame.new(0.222 * cote, 0.03, -0.02))
	-- les sangles, et la coudière
	for _, z in { -0.28, 0.36, 0.52 } do
		poser("Part", V(0.375, 0.375, 0.05), manche * CFrame.new(0, 0, z), SANGLE, Enum.Material.Fabric)
	end
	poser("Part", V(0.42, 0.42, 0.42), manche * CFrame.new(0, 0, 1.05), PLAQUE, metal)
	-- la coque sur le dos de la main, et ses trois jointures
	poser("Part", V(0.05, 0.2, 0.24), repere * CFrame.new(0.185 * cote, -0.02, 0.02), PLAQUE, metal)
	for i = -1, 1 do
		poser("Part", V(0.05, 0.05, 0.09), repere * CFrame.new(0.18 * cote, -0.02 + i * 0.07, -0.17), METAL, metal)
	end
	if cote < 0 then
		-- le petit écran : trois barres
		poser("Part", V(0.2, 0.03, 0.3), manche * CFrame.new(0, 0.24, -0.08), Color3.fromRGB(10, 12, 18), lisse)
		for i, longueur in { 0.15, 0.09, 0.12 } do
			lampe(V(longueur, 0.012, 0.028), manche * CFrame.new((longueur - 0.15) / 2, 0.258, -0.25 + i * 0.085))
		end
	else
		lampe(V(0.035, 0.02, 0.46), manche * CFrame.new(0.07, 0.232, -0.08))
	end
	return lumieres
end

return Bras
