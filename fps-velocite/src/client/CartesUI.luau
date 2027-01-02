--!strict
-- 🗺️ LES CARTES DANS L'INTERFACE : leur vue 3D pour choisir une carte et pour le vote, et leur plan vu du dessus pour la mini-carte
-- (et à la place de la vue 3D, tant que le décor n'est pas arrivé).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenesDuel = require(ReplicatedStorage.Shared.ArenesDuel)
local Decors3D = require(ReplicatedStorage.Shared.Decors3D)
local Plans = require(ReplicatedStorage.Shared.PlansCartes)
local VuesCartes = require(ReplicatedStorage.Shared.VuesCartes)
local Icones = require(script.Parent.Icones)
local UI = require(script.Parent.UI)

local CartesUI = {}

CartesUI.DEMI = 262 -- le plan montre la carte de -262 à +262 studs
CartesUI.DEMI_DUEL = 60 -- pareil pour une arène de duel

export type Tuile = { cadre: Frame, dessiner: () -> (), marquer: (self: Tuile, active: boolean, texte: string) -> (), gagner: ((oui: boolean) -> ())? }

local milieu = Vector2.new(0.5, 0.5)

function CartesUI.liste(): { string }
	local t = ReplicatedStorage:GetAttribute("Cartes")
	return if typeof(t) == "string" and t ~= "" then string.split(t, ",") else {}
end

function CartesUI.nom(id: string): string
	local duel = ArenesDuel.liste[id]
	return if duel then duel.nom else tostring(ReplicatedStorage:GetAttribute("CarteNom_" .. id) or id)
end

function CartesUI.couleur(id: string): Color3
	local duel = ArenesDuel.liste[id]
	local c = if duel then duel.accent else ReplicatedStorage:GetAttribute("CarteCouleur_" .. id)
	return if typeof(c) == "Color3" then c else UI.ACCENT
end

-- Dessine le plan dans un carré de `cote` unités, entre deux teintes (sol → toits)
function CartesUI.plan(parent: Instance, id: string, cote: number, bas: Color3, haut: Color3, transparence: number?): Frame
	local toile = UI.boite({ Name = "Plan", Size = UDim2.fromOffset(cote, cote) }, parent)
	local demi = if ArenesDuel.liste[id] then CartesUI.DEMI_DUEL else CartesUI.DEMI
	local e = cote / (demi * 2)
	local formes: { { number } } = Plans[id] or {}
	for _, f in formes do
		local p = UI.cadre({
			Size = UDim2.fromOffset(f[3] * e, f[4] * e),
			Position = UDim2.fromOffset((f[1] + demi) * e, (f[2] + demi) * e),
			AnchorPoint = milieu,
			Rotation = -f[5],
			BackgroundColor3 = bas:Lerp(haut, f[6]),
			BackgroundTransparency = transparence or 0,
		}, toile)
		if f[7] == 1 then
			UI.arrondi(p, 400)
		end
	end
	return toile
end

-- LA VUE 3D D'UNE CARTE : les vrais morceaux du décor, vus d'un beau point de vue (shared/VuesCartes), comme les coffres et les armes.
-- Une par une, pour que l'ouverture d'une page ne fige pas l'écran.
local attente: { () -> () } = {}
local occupe = false
local function plusTard(f: () -> ())
	table.insert(attente, f)
	if occupe then
		return
	end
	occupe = true
	task.spawn(function()
		while #attente > 0 do
			local suivant = table.remove(attente, 1)
			if suivant then
				local ok, err = pcall(function(): any
					suivant()
					return nil
				end)
				if not ok then
					warn("[Hookshot] vue d'une carte : " .. tostring(err))
				end
			end
			task.wait()
		end
		occupe = false
	end)
end

local SOLEIL = Vector3.new(-0.5, -1, -0.6) -- (par rapport à la caméra de la vue)

-- Un morceau du décor, ou une forme simple. Rien si Roblox n'a pas (encore) donné ce modèle.
local function morceau(p: VuesCartes.Piece, reserve: Instance?): BasePart?
	local x: BasePart
	if string.sub(p.nom, 1, 2) == "D_" then
		local modele = if reserve then reserve:FindFirstChild(p.nom) else nil
		if not modele or not modele:IsA("MeshPart") then
			return nil
		end
		local m = modele:Clone()
		if p.matiere ~= "Plastic" then -- un néon ou une vitre : sans la peinture du modèle
			m:ClearAllChildren()
			pcall(function()
				m.TextureID = ""
			end)
			m.Material = (Enum.Material :: any)[p.matiere]
		end
		x = m
	else
		local m = Instance.new("Part")
		m.Shape = (Enum.PartType :: any)[p.nom]
		m.Material = (Enum.Material :: any)[p.matiere]
		x = m
	end
	x.Anchored = true
	x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = false, false, false, false
	x.Size, x.Color, x.Transparency = p.taille, p.couleur, p.transparence
	return x
end

-- Pose la vue 3D dans un cadre de `largeur` × `hauteur` unités, qui la rogne (ClipsDescendants). Renvoie faux si le décor n'est pas là.
local function poserVue(cadre: Frame, id: string, largeur: number, hauteur: number): boolean
	local vue = VuesCartes.trouver(id)
	local reserve = ReplicatedStorage:FindFirstChild("DecorsRanges")
	if not vue or not reserve then
		return false
	end
	local modele = Instance.new("Model")
	modele.Name = "Carte"
	modele:SetAttribute("Skin", id) -- (pour les images de test)
	local manque, total = 0, 0
	for _, p in VuesCartes.lire(vue.pieces) do
		local x = morceau(p, reserve)
		total += 1
		if x then
			-- (un import dans Studio peut avoir fait demi-tour aux modèles d'une carte)
			local def = if x:IsA("MeshPart") then Decors3D[string.match(p.nom, "^D_(.+)_%w+$") or ""] else nil
			x.CFrame = if def and reserve:GetAttribute("Inverse_" .. def.carte) then p.place * CFrame.Angles(0, math.pi, 0) else p.place
			x.Parent = modele
		else
			manque += 1
		end
	end
	if manque > total * 0.2 then
		modele:Destroy()
		return false
	end
	local rapport = if ArenesDuel.liste[id] then VuesCartes.RAPPORT_DUEL else VuesCartes.RAPPORT_GRANDE
	local l = math.max(largeur, hauteur * rapport) -- elle remplit le cadre, et ce qui dépasse est rogné
	-- (le ciel est un cadre à part : sur la vue elle-même, le dégradé teinterait aussi le décor)
	UI.degrade(UI.cadre({ Name = "Ciel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, cadre), vue.haut, vue.bas, 90)
	local v = UI.creer("ViewportFrame", {
		Name = "Vue", Size = UDim2.fromOffset(l, l / rapport), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = milieu,
		BackgroundTransparency = 1, Ambient = vue.ambiante, LightColor = vue.soleil, LightDirection = SOLEIL,
	}, cadre) :: ViewportFrame
	local cam = Instance.new("Camera")
	cam.FieldOfView = vue.champ
	cam.CFrame = CFrame.identity
	cam.Parent = v
	v.CurrentCamera = cam
	modele.Parent = v
	return true
end

-- Montre la vue 3D d'une carte dans un cadre, à la place de ce qu'il y avait dessous. La fonction renvoyée peut être rappelée :
-- elle ne fait rien si la vue est déjà là, et réessaie si le décor n'était pas encore arrivé.
function CartesUI.vue(cadre: Frame, id: string, largeur: number, hauteur: number, dessous: { GuiObject }): () -> ()
	local faite = false -- (ou en train de se faire)
	return function()
		if faite then
			return
		end
		faite = true
		plusTard(function()
			if not cadre.Parent then
				return
			end
			faite = poserVue(cadre, id, largeur, hauteur)
			if faite then
				for _, d in dessous do
					d.Visible = false
				end
			end
		end)
	end
end

-- Une teinte douce, de la couleur de l'arène, sur une tuile
local function teinter(tuile: Frame, accent: Color3, angle: number): Frame
	local teinte = UI.cadre({ Name = "Teinte", Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent }, tuile)
	UI.arrondi(teinte)
	UI.creer("UIGradient", { Rotation = angle, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.55, 0.88), NumberSequenceKeypoint.new(1, 1) }) }, teinte)
	return teinte
end

function CartesUI.tuile(parent: Instance, id: string, taille: UDim2, ordre: number, clic: () -> ()): Tuile
	local accent = CartesUI.couleur(id)
	local c = UI.cadre({ Size = taille, LayoutOrder = ordre, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local teinte = teinter(c, accent, 115)
	local cote = math.min(taille.X.Offset - 16, taille.Y.Offset - 56)
	local plan = CartesUI.plan(c, id, cote, UI.CLAIR, accent:Lerp(UI.BLANC, 0.35))
	plan.Position = UDim2.fromOffset((taille.X.Offset - cote) // 2, math.max(8, (taille.Y.Offset - 40 - cote) // 2))
	local dessiner = CartesUI.vue(UI.boite({ Size = UDim2.new(1, 0, 1, -40), ClipsDescendants = true }, c), id, taille.X.Offset, taille.Y.Offset - 40, { teinte, plan })
	local bas = UI.cadre({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = UI.PANNEAU, ZIndex = 2 }, c)
	local nom = UI.texte({ Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(10, 0), Text = CartesUI.nom(id), TextSize = if taille.X.Offset < 160 then 17 else 19, ZIndex = 3 }, bas)
	local etiquette = UI.texte({ Size = UDim2.fromOffset(104, 28), TextSize = 17, TextColor3 = UI.BLANC, BackgroundColor3 = UI.ACCENT, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 4 }, c)
	local active = false
	local function peindre(survol: boolean)
		bas.BackgroundColor3 = if active then UI.ACCENT elseif survol then UI.BLANC else UI.PANNEAU
		nom.TextColor3 = if survol and not active then UI.FOND else UI.BLANC
	end
	UI.zone(c, clic, peindre)
	return {
		cadre = c,
		dessiner = dessiner,
		marquer = function(_: Tuile, oui: boolean, texte: string)
			active = oui
			etiquette.Text = texte
			etiquette.Visible = texte ~= ""
			etiquette.BackgroundColor3 = if oui then UI.ACCENT else UI.CLAIR
			peindre(false)
		end,
	}
end

-- Une tuile couchée : la vue 3D, le nom en bas (pour les listes sur deux rangées)
function CartesUI.tuileCouchee(parent: Instance, id: string, taille: Vector2, position: UDim2, clic: () -> ()): Tuile
	local accent = CartesUI.couleur(id)
	local c = UI.cadre({ Size = UDim2.fromOffset(taille.X, taille.Y), Position = position, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local teinte = teinter(c, accent, 160)
	local cote = taille.Y - 6
	local plan = CartesUI.plan(c, id, cote, UI.CLAIR, accent:Lerp(UI.BLANC, 0.35))
	plan.Position = UDim2.fromOffset(taille.X - cote + 6, 3)
	local dessiner = CartesUI.vue(UI.boite({ Size = UDim2.fromScale(1, 1), ClipsDescendants = true }, c), id, taille.X, taille.Y, { teinte, plan })
	-- le nom reste lisible sur la vue ; l'arène choisie a un cadre et un bandeau bleus
	local voile = UI.cadre({ Name = "Voile", Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(), ZIndex = 2 }, c)
	UI.fondu(voile, 1, 0.12, 90)
	local bandeau = UI.cadre({ Name = "Choisie", Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = UI.ACCENT, ZIndex = 2, Visible = false }, c)
	local bord = UI.contour(c, UI.ACCENT, 0, 3)
	local nom = UI.texte({ Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 12, 1, -32), Text = CartesUI.nom(id), TextSize = 18, ZIndex = 3 }, c)
	UI.ombre(nom)
	-- en haut à gauche : « NOUVEAU », puis une coche verte une fois qu'on y a gagné (le tour des arènes)
	local badge: Frame? = nil
	if ArenesDuel.nouvelle(id) then
		local b = UI.cadre({ Name = "Nouveau", Size = UDim2.fromOffset(76, 22), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = UI.JAUNE, ZIndex = 3 }, c)
		UI.arrondi(b)
		UI.texte({ Size = UDim2.fromScale(1, 1), Text = "NOUVEAU", TextSize = 15, TextColor3 = UI.FOND, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, b)
		badge = b
	end
	local coche = UI.cadre({ Name = "Gagnee", Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = UI.VERT, ZIndex = 3, Visible = false }, c)
	UI.arrondi(coche)
	Icones.carre(coche, "coche", 18, UI.FOND, UDim2.fromScale(0.5, 0.5), milieu)
	local active = false
	local function peindre(survol: boolean)
		c.BackgroundColor3 = if survol then UI.CLAIR else UI.PANNEAU
		bandeau.Visible = active
		bord.Enabled = active or survol
		bord.Color = if active then UI.ACCENT else UI.BLANC
	end
	UI.zone(c, clic, peindre)
	peindre(false)
	return {
		cadre = c,
		dessiner = dessiner,
		marquer = function(_: Tuile, oui: boolean, _texte: string)
			active = oui
			peindre(false)
		end,
		gagner = function(oui: boolean)
			coche.Visible = oui
			if badge then
				badge.Visible = not oui
			end
		end,
	}
end

return CartesUI
