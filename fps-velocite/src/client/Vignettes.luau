--!strict
-- 🖼️ LES VIGNETTES : la petite image d'un objet (arme, coffre ou cosmétique, toujours en 3D)
-- et la carte complète d'un objet (vignette, nom, rareté, état).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Armes3D = require(ReplicatedStorage.Shared.Armes3D)
local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Economie = require(ReplicatedStorage.Shared.Economie)
local VentesRobux = require(ReplicatedStorage.Shared.VentesRobux)
local Coffres3D = require(script.Parent.Coffres3D)
local ProfilLocal = require(script.Parent.ProfilLocal)
local ScenesObjets = require(script.Parent.ScenesObjets)
local Tenue = require(script.Parent.Tenue)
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
					warn("[Hookshot] vignette : " .. tostring(err))
				end
			end
			task.wait()
		end
		occupe = false
	end)
end

-- Le buste d'un personnage, de trois quarts. Renvoie faux s'il n'a pas de tête à montrer.
local BUSTE = { Head = true, UpperTorso = true, Torso = true, LeftUpperArm = true, RightUpperArm = true, ["Left Arm"] = true, ["Right Arm"] = true, Armure = true }
function Vignettes.buste(parent: Instance, perso: Model, versLaDroite: boolean, plan: number): boolean
	local tete = perso:FindFirstChild("Head")
	local torse = perso:FindFirstChild("UpperTorso") or perso:FindFirstChild("Torso")
	if not tete or not torse or not tete:IsA("BasePart") or not torse:IsA("BasePart") then
		return false
	end
	local vue, cam, monde = vue3D(parent, UI.BLANC)
	vue.ZIndex = plan
	local repere = torse.CFrame:Inverse()
	-- la tête et les bras au repos (en jeu, ils tiennent l'arme : coupés au coude, ce serait laid)
	local repos: { [Instance]: CFrame } = {}
	for nom: string, joint: string in { Head = "Neck", LeftUpperArm = "LeftShoulder", RightUpperArm = "RightShoulder" } :: { [string]: string } do
		local p, place = perso:FindFirstChild(nom), Tenue.repos(perso, joint)
		if p and place and perso:FindFirstChild("UpperTorso") then
			repos[p] = place
		end
	end
	local function placeDe(p: BasePart): CFrame
		return repos[p] or repere * p.CFrame
	end
	for _, p in perso:GetChildren() do
		if p:IsA("BasePart") and BUSTE[p.Name] and p.Transparency < 1 then
			local soudure = p:FindFirstChildOfClass("WeldConstraint") -- (une plaque d'armure suit la pièce qui la porte)
			local porteur = if soudure then soudure.Part0 else nil
			if porteur and (string.find(porteur.Name, "LowerArm") or string.find(porteur.Name, "Hand")) then
				continue
			end
			local place = if porteur and porteur ~= p then placeDe(porteur) * porteur.CFrame:ToObjectSpace(p.CFrame) else placeDe(p)
			if place.Y > -1.3 then -- (les jambes ne se voient pas d'ici)
				local c = p:Clone()
				for _, e in c:GetChildren() do
					if e:IsA("JointInstance") or e:IsA("WeldConstraint") or e:IsA("Attachment") or e:IsA("Constraint") then
						e:Destroy()
					end
				end
				c.Anchored = true
				c.CFrame = place
				c.Parent = monde
			end
		end
	end
	local cible = Vector3.new(0, placeDe(tete).Y - 0.35, 0)
	local cote = if versLaDroite then 1 else -1
	cam.CFrame = CFrame.lookAt(cible + Vector3.new(2 * cote, 0.35, -6.6), cible)
	cam.FieldOfView = 25
	return true
end

-- Une copie immobile d'un personnage, dans la pose qu'il a maintenant, avec ses habits et son arme.
-- Rien s'il est éliminé (son corps est caché).
function Vignettes.figer(perso: Model): Model?
	local tete = perso:FindFirstChild("Head")
	if not tete or not tete:IsA("BasePart") or tete.Transparency >= 1 then
		return nil
	end
	local avant = perso.Archivable
	perso.Archivable = true -- (Roblox refuse de copier un personnage sans ça)
	local copie = perso:Clone()
	perso.Archivable = avant
	local h = copie:FindFirstChildOfClass("Humanoid") -- gardé : sans lui, Roblox n'affiche pas les vêtements
	if h then
		h.RequiresNeck = false
		h.BreakJointsOnDeath = false
		h.EvaluateStateMachine = false
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	for _, d in copie:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0 -- (en vue à la première personne, notre corps est caché)
		elseif d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	return copie
end

-- Un combattant en grand : cette copie, de trois quarts, son arme bien visible. La largeur doit faire environ deux fois la hauteur.
-- `versLaGauche` : vu de l'autre côté, son arme pointe à gauche (à droite d'habitude) ; `plan` : son ZIndex ; `champ` : l'angle de vue
function Vignettes.heros(parent: Instance, copie: Model, accent: Color3, versLaGauche: boolean?, plan: number?, champ: number?): boolean
	local tete = copie:FindFirstChild("Head")
	local racine = copie:FindFirstChild("HumanoidRootPart")
	if not tete or not racine or not tete:IsA("BasePart") or not racine:IsA("BasePart") then
		return false
	end
	local vue, cam, monde = vue3D(parent, accent)
	vue.ZIndex = plan or 1
	local sens = if versLaGauche then -1 else 1
	local devant = racine.CFrame.LookVector
	local plat = Vector3.new(devant.X, 0, devant.Z)
	local base = CFrame.lookAt(tete.Position, tete.Position + (if plat.Magnitude > 0.05 then plat.Unit else Vector3.new(0, 0, -1)))
	copie.Parent = monde
	cam.FieldOfView = champ or 23.5
	local cible = Vector3.new(0.1 * sens, -0.85, -1.25) -- (assez haut pour garder les cheveux et les chapeaux)
	-- la caméra tourne autour de lui : `tour` en degrés, `loin` : 1 à sa place
	local function oeil(tour: number, loin: number): CFrame
		local bras = CFrame.Angles(0, math.rad(tour * sens), 0):VectorToWorldSpace(Vector3.new(7.3 * sens, 1.45, -4.35))
		return base * CFrame.lookAt(cible + bras * loin, cible)
	end
	-- elle arrive de près, puis se balance tout doucement
	cam.CFrame = oeil(24, 0.85)
	local arrivee = UI.anim(cam, 1.3, { CFrame = oeil(0, 1) }, Enum.EasingStyle.Quint)
	local balance: Tween? = nil
	arrivee.Completed:Once(function(etat)
		if etat == Enum.PlaybackState.Completed and vue.Parent then
			balance = TweenService:Create(cam, TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = oeil(-9, 1) });
			(balance :: Tween):Play()
		end
	end)
	vue.Destroying:Once(function()
		arrivee:Cancel()
		if balance then
			balance:Cancel()
		end
	end)
	vue.LightDirection = base:VectorToWorldSpace(Vector3.new(-0.75 * sens, -0.8, 0.55)) -- (de face, un peu au-dessus)
	vue.Ambient = Color3.fromRGB(150, 150, 162)
	return true
end

-- `versLaDroite` : dans quel sens elle est tournée (vers la gauche d'habitude)
function Vignettes.arme(parent: Instance, nomArme: string, skin: string, accent: Color3, versLaDroite: boolean?)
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
		m:PivotTo(CFrame.Angles(math.rad(8), 0, 0) * CFrame.Angles(0, math.rad(if versLaDroite then -90 - 22 else 90 + 22), 0) * CFrame.new(-centre))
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

-- Les cosmétiques : une petite scène 3D qui montre l'effet
local function scene(parent: Instance, objet: Economie.Objet)
	local vue, cam, monde = vue3D(parent, objet.couleur)
	plusTard(function()
		if not vue.Parent then
			return
		end
		local m, oeil = ScenesObjets.creer(objet.type, objet.cle, objet.couleur, objet.couleur2)
		-- de face pour les éliminations : la lumière vient du côté de la caméra
		if objet.type == "elim" then
			vue.LightDirection = Vector3.new(-0.4, -0.8, 1)
		end
		cam.CFrame = oeil
		m.Parent = monde
	end)
end

-- Le cosmétique « Aucun » : l'effet normal du jeu, sans décoration
function Vignettes.vide(parent: Instance, sorte: string)
	local _, cam, monde = vue3D(parent, UI.BLANC)
	local m, oeil = ScenesObjets.creer(sorte, "", UI.GRIS, UI.LIGNE)
	cam.CFrame = oeil
	m.Parent = monde
end

-- L'image d'un objet
function Vignettes.image(parent: Instance, objet: Economie.Objet)
	if objet.type == "skin" and objet.arme then
		Vignettes.arme(parent, objet.arme, objet.cle, objet.couleur)
	else
		scene(parent, objet)
	end
end

export type Carte = { cadre: Frame, choisir: (self: Carte, oui: boolean) -> (), etat: (self: Carte, texte: string, couleur: Color3) -> (), prix: (self: Carte, objet: Economie.Objet) -> () }

function Vignettes.carte(parent: Instance, objet: Economie.Objet, taille: UDim2, ordre: number, clic: () -> (), sousTitre: string?): Carte
	local r = Economie.rarete(objet.rarete)
	local c = UI.cadre({ Size = taille, LayoutOrder = ordre, BackgroundColor3 = UI.CLAIR, ClipsDescendants = true }, parent)
	UI.arrondi(c)
	local image = UI.boite({ Size = UDim2.new(1, -8, 1, -58), Position = UDim2.fromOffset(4, 4) }, c)
	Vignettes.image(image, objet)
	-- une lueur de la couleur de la rareté derrière l'objet
	local lueur = UI.cadre({ Size = UDim2.new(1, 0, 1, -54), BackgroundColor3 = r.couleur, ZIndex = 0 }, c)
	UI.fondu(lueur, 1, 0.78, 90)
	-- la rareté : une simple barre de couleur au bord de la carte
	UI.cadre({ Size = UDim2.new(0, 4, 0, 40), Position = UDim2.new(0, 0, 1, -48), BackgroundColor3 = r.couleur }, c)
	local nom = UI.texte({ Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 14, 1, -50), Text = objet.nom, TextSize = 18, TextTruncate = Enum.TextTruncate.AtEnd }, c)
	UI.texte({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 14, 1, -28), Text = sousTitre or objet.rarete, TextSize = 15, Font = UI.TEXTE, TextColor3 = r.couleur:Lerp(UI.BLANC, 0.25) }, c)
	local etat = UI.riche({ Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 1, -28), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right }, c)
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
			etat:texte(t)
			etat:couleur(couleur)
		end,
		-- pas encore à lui : son prix en Robux (ou « Coffres » s'il n'est pas en vente)
		prix = function(self: Carte, o: Economie.Objet)
			if not VentesRobux.vendable(o) then
				self:etat("Coffres", UI.GRIS)
				return
			end
			ProfilLocal.ecrirePrix(o.rarete, function(t)
				if c.Parent and not ProfilLocal.possede(o.id) then
					self:etat(t, UI.GRIS)
				end
			end)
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
