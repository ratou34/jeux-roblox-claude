--!strict
-- 🖼️ LES VIGNETTES : la petite image d'un objet (arme en 3D, coffre en 3D ou icône dessinée)
-- et la carte complète d'un objet (vignette, nom, rareté, état).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Coffres3D = require(script.Parent.Coffres3D)
local UI = require(script.Parent.UI)

local Vignettes = {}

local function vue3D(parent: Instance, accent: Color3): (ViewportFrame, Camera, WorldModel)
	local v = UI.creer("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(130, 130, 142),
		LightColor = Color3.fromRGB(255, 248, 235):Lerp(accent, 0.15),
		LightDirection = Vector3.new(-0.5, -1, -0.6),
	}, parent) :: ViewportFrame
	local cam = Instance.new("Camera")
	cam.FieldOfView = 28
	cam.Parent = v
	v.CurrentCamera = cam
	local monde = Instance.new("WorldModel")
	monde.Parent = v
	return v, cam, monde
end

-- Les armes en 3D sont fabriquées une par une, pour que l'ouverture d'une page ne fige pas l'écran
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
					warn("[Velocite] vignette : " .. tostring(err))
				end
			end
			task.wait()
		end
		occupe = false
	end)
end

function Vignettes.arme(parent: Instance, nomArme: string, skin: string, accent: Color3)
	local vue, cam, monde = vue3D(parent, accent)
	plusTard(function()
		if not vue.Parent then
			return
		end
		local m = Assembleur.construire(nomArme, { ancre = true, collisions = false, skin = skin })
		local def = Armes3D.armes[nomArme]
		local centre = if def then def.pieces.Corps.centre else Vector3.zero
		local taille = if def then def.pieces.Corps.taille else Vector3.new(1, 1, 3)
		local distance = math.max(taille.Z, taille.Y * 1.9) * 1.42 + 0.5
		m:PivotTo(CFrame.Angles(math.rad(8), 0, 0) * CFrame.Angles(0, math.rad(90 + 22), math.rad(0)) * CFrame.new(-centre))
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.15, distance), Vector3.new(0, -0.05, 0))
		m.Parent = monde
	end)
end

function Vignettes.coffre(parent: Instance, id: string)
	local def = Economie.coffre(id)
	local _, cam, monde = vue3D(parent, if def then def.couleur else UI.BLANC)
	local c = Coffres3D.creer(id)
	c:poser(CFrame.Angles(0, math.rad(-28), 0), 0)
	c.modele.Parent = monde
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 3.4, 10), Vector3.new(0, 0.95, 0))
end

-- Icônes dessinées pour les cosmétiques
local function icone(parent: Instance, objet: Economie.Objet)
	local milieu = Vector2.new(0.5, 0.5)
	local c1, c2 = objet.couleur, objet.couleur2
	local b = UI.boite({ Size = UDim2.fromOffset(100, 84), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = milieu }, parent)
	if objet.type == "elim" then -- une explosion de rayons autour d'un cœur
		for k = 0, 11 do
			local ang = k / 12 * 2 * math.pi
			local long = if k % 2 == 0 then 24 else 13
			local r = 17 + long / 2
			local t = UI.cadre({ Size = UDim2.fromOffset(long, if k % 2 == 0 then 5 else 4), AnchorPoint = milieu, Position = UDim2.new(0.5, math.cos(ang) * r, 0.5, math.sin(ang) * r), Rotation = math.deg(ang), BackgroundColor3 = if k % 2 == 0 then c1 else c2 }, b)
			UI.arrondi(t, 3)
		end
		local coeur = UI.cadre({ Size = UDim2.fromOffset(26, 26), AnchorPoint = milieu, Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = c2 }, b)
		UI.arrondi(coeur, 13)
		UI.contour(coeur, c1, 0, 3)
	elseif objet.type == "trainee" then -- des lignes de vitesse derrière une silhouette
		for k = 0, 5 do
			local long = 64 - math.abs(k - 2.5) * 9
			local t = UI.cadre({ Size = UDim2.fromOffset(long, 6), Position = UDim2.fromOffset(70 - long, 12 + k * 11), BackgroundColor3 = c1:Lerp(c2, k / 5) }, b)
			UI.arrondi(t, 3)
			UI.fondu(t, 1, 0)
		end
		for _, m in { { 74, 8, 16, 16, 0, 8 }, { 70, 27, 15, 24, 14, 4 }, { 60, 50, 9, 24, 40, 4 }, { 78, 50, 9, 24, -28, 4 } } do
			local t = UI.cadre({ Size = UDim2.fromOffset(m[3], m[4]), Position = UDim2.fromOffset(m[1], m[2]), Rotation = m[5], BackgroundColor3 = UI.BLANC }, b)
			UI.arrondi(t, m[6])
		end
	else -- une corde tendue vers un crochet
		for k = 0, 8 do
			local q = k / 8
			local t = UI.cadre({ Size = UDim2.fromOffset(11, 5), AnchorPoint = milieu, Position = UDim2.fromOffset(12 + q * 62, 70 - q * 46 + math.sin(q * math.pi) * 9), Rotation = -36 + (k % 2) * 14, BackgroundColor3 = c1:Lerp(c2, (k % 3) / 2) }, b)
			UI.arrondi(t, 2)
		end
		local crochet = UI.cadre({ Size = UDim2.fromOffset(17, 17), AnchorPoint = milieu, Position = UDim2.fromOffset(83, 17), Rotation = 45, BackgroundColor3 = c2 }, b)
		UI.contour(crochet, c1, 0, 3)
	end
end

-- L'image d'un objet, avec un halo de sa couleur derrière
function Vignettes.image(parent: Instance, objet: Economie.Objet)
	if objet.type == "skin" and objet.arme then
		Vignettes.arme(parent, objet.arme, objet.cle, objet.couleur)
	else
		icone(parent, objet)
	end
end

export type Carte = { cadre: Frame, choisir: (self: Carte, oui: boolean) -> (), etat: (self: Carte, texte: string, couleur: Color3) -> () }

function Vignettes.carte(parent: Instance, objet: Economie.Objet, taille: UDim2, ordre: number, clic: () -> (), sousTitre: string?): Carte
	local r = Economie.rarete(objet.rarete)
	local c = UI.cadre({ Size = taille, LayoutOrder = ordre, BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local image = UI.boite({ Size = UDim2.new(1, -8, 1, -58), Position = UDim2.fromOffset(4, 4) }, c)
	Vignettes.image(image, objet)
	-- la rareté : une simple barre de couleur au bord de la carte
	UI.cadre({ Size = UDim2.new(0, 4, 0, 40), Position = UDim2.new(0, 0, 1, -48), BackgroundColor3 = r.couleur }, c)
	local nom = UI.texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 14, 1, -50), Text = objet.nom, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd }, c)
	UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 14, 1, -28), Text = sousTitre or objet.rarete, TextSize = 15, Font = UI.TEXTE, TextColor3 = r.couleur:Lerp(UI.BLANC, 0.25) }, c)
	local etat = UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 1, -28), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right }, c)
	local trait = UI.contour(c, UI.BLANC, 1, 2)
	local choisie = false
	local function peindre(survol: boolean)
		c.BackgroundColor3 = if choisie or survol then UI.LIGNE else UI.CLAIR
		trait.Transparency = if choisie then 0 else 1
		nom.TextColor3 = UI.BLANC
	end
	UI.zone(c, clic, peindre)
	return {
		cadre = c,
		choisir = function(_: Carte, oui: boolean)
			choisie = oui
			peindre(false)
		end,
		etat = function(_: Carte, t: string, couleur: Color3)
			etat.Text = t
			etat.TextColor3 = couleur
		end,
	}
end

-- « Skin · PULSAR », « Traînée »…
function Vignettes.genre(objet: Economie.Objet): string
	if objet.type == "skin" and objet.arme then
		return "Skin " .. Armes.liste[objet.arme].affichage
	end
	return Economie.NOMS_TYPES[objet.type] or objet.type
end

return Vignettes
