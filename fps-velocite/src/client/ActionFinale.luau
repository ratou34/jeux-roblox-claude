--!strict
-- 🎬 L'ACTION FINALE : à la fin d'un duel, on revoit la dernière élimination, la fin au ralenti.
-- Pendant les manches, on note où est chaque morceau de chaque combattant (3 secondes, pas plus).
-- Pour la revoir, des copies des corps refont ces mouvements ; les vrais corps sont cachés pendant ce temps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Eliminations = require(script.Parent.Eliminations)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)
local UI = require(script.Parent.UI)

local ActionFinale = {}

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera

local PAS = 1 / 30 -- une image notée tous les…
local GARDE = 3 -- secondes gardées
local AVANT = 1.7 -- on commence à ce moment avant l'élimination
local RALENTI = 0.45 -- au ralenti à partir de là
local APRES = 0.35 -- et jusqu'à ce moment après
local LENTEUR = 0.33
local CHAMP, CHAMP_RALENTI = 62, 50 -- l'image se resserre doucement pendant le ralenti

type Image = { t: number, poses: { [BasePart]: CFrame } }
type Acteur = { perso: Model, parts: { BasePart }, releverA: number }
type Elimination = { t: number, tueur: Instance, victime: Instance, persoTueur: Model, persoVictime: Model, arme: string, skin: string?, effet: any }

local images: { Image } = {}
local acteurs: { [Instance]: Acteur } = {}
local transparences: { [BasePart]: number } = {} -- d'avant l'élimination : son effet cache le corps
local corpsDe: { [BasePart]: Model } = {} -- à qui est ce morceau (il peut avoir disparu quand on revoit l'action)
-- l'armure d'un bot est soudée à son corps : on ne note que sa place sur le morceau qui la porte (moitié moins à noter)
type Plaque = { part: BasePart, place: CFrame }
local plaques: { [BasePart]: { Plaque } } = {}
local porteurs: { [BasePart]: BasePart } = {}
local derniere: Elimination? = nil
local prochaine = 0
local enCours = false
local passer = false

--------------------------------------------------------------------------------
-- Noter les mouvements
--------------------------------------------------------------------------------

local function relever(a: Acteur)
	table.clear(a.parts)
	for _, d in a.perso:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and (d.Transparency < 1 or transparences[d]) then
			local soudure = if d.Name == "Armure" then d:FindFirstChildOfClass("WeldConstraint") else nil
			local porteur = if soudure then soudure.Part0 else nil
			if not porteur then
				table.insert(a.parts, d)
			elseif not porteurs[d] then
				porteurs[d] = porteur
				local liste = plaques[porteur] or {}
				plaques[porteur] = liste
				table.insert(liste, { part = d, place = porteur.CFrame:ToObjectSpace(d.CFrame) })
			end
			corpsDe[d] = a.perso
			if not transparences[d] then
				transparences[d] = d.Transparency
			end
		end
	end
end

function ActionFinale.oublier()
	table.clear(images)
	table.clear(acteurs)
	table.clear(transparences)
	table.clear(corpsDe)
	table.clear(plaques)
	table.clear(porteurs)
	derniere = nil
end

RunService:BindToRenderStep("HookshotActionFinale", Enum.RenderPriority.Last.Value, function()
	local duel = Etat.duel
	if not duel or enCours then
		return
	end
	local t = os.clock()
	if duel:GetAttribute("Etat") == "Depart" then
		if #images > 0 then
			ActionFinale.oublier() -- nouvelle manche, nouveaux corps
		end
		return
	elseif t < prochaine then
		return
	end
	prochaine = t + PAS
	local poses: { [BasePart]: CFrame } = {}
	for _, c in Combattants.autour(joueur) do
		local perso = Combattants.personnage(c)
		if perso then
			local a = acteurs[perso]
			if not a then
				a = { perso = perso, parts = {}, releverA = 0 }
				acteurs[perso] = a
			end
			if t >= a.releverA then
				a.releverA = t + 0.4 -- (l'arme en main change)
				relever(a)
			end
			for _, p in a.parts do
				poses[p] = p.CFrame
			end
			local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine then
				corpsDe[racine] = perso
				poses[racine] = racine.CFrame -- (jamais copiée : elle sert à placer la caméra)
			end
		end
	end
	table.insert(images, { t = t, poses = poses })
	while images[1] and t - images[1].t > GARDE do
		table.remove(images, 1)
	end
end)

Remotes.Elimination.OnClientEvent:Connect(function(info: any)
	if not Etat.duel or typeof(info) ~= "table" or not info.tueur or info.tueur == info.victime then
		return
	end
	local persoTueur, persoVictime = Combattants.personnage(info.tueur), Combattants.personnage(info.victime)
	if persoTueur and persoVictime then
		derniere = { t = os.clock(), tueur = info.tueur, victime = info.victime, persoTueur = persoTueur, persoVictime = persoVictime, arme = tostring(info.arme), skin = info.skin, effet = info.effet }
	end
end)

--------------------------------------------------------------------------------
-- L'écran : deux bandes noires, comme au cinéma
--------------------------------------------------------------------------------

local gui, racine = UI.ecran("ActionFinale", 18)
gui.Enabled = false
local bandeHaut = UI.cadre({ Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.new() }, racine)
local bandeBas = UI.cadre({ Size = UDim2.new(1, 0, 0, 96), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new() }, racine)
UI.texte({ Size = UDim2.fromOffset(700, 60), Position = UDim2.fromOffset(60, 18), Text = "ACTION FINALE", Font = UI.TITRE, TextSize = 58 }, bandeHaut)
local suite = UI.texte({ Size = UDim2.fromOffset(500, 30), Position = UDim2.new(1, -60, 0, 33), AnchorPoint = Vector2.new(1, 0), Font = UI.TEXTE, TextSize = 20, TextColor3 = UI.GRIS, TextXAlignment = Enum.TextXAlignment.Right }, bandeHaut)
local nomTexte = UI.texte({ Size = UDim2.fromOffset(900, 44), Position = UDim2.fromOffset(60, 26), TextSize = 36 }, bandeBas)
local armeTexte = UI.texte({ Size = UDim2.fromOffset(600, 30), Position = UDim2.new(1, -60, 0, 33), AnchorPoint = Vector2.new(1, 0), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right }, bandeBas)

UserInputService.InputBegan:Connect(function(e: InputObject)
	if enCours and (e.UserInputType == Enum.UserInputType.MouseButton1 or e.UserInputType == Enum.UserInputType.Touch or e.KeyCode == Enum.KeyCode.Space or e.KeyCode == Enum.KeyCode.ButtonA) then
		passer = true
	end
end)

--------------------------------------------------------------------------------
-- Revoir
--------------------------------------------------------------------------------

local function copier(p: BasePart, parent: Instance): BasePart
	local c = p:Clone()
	for _, e in c:GetDescendants() do
		if not (e:IsA("DataModelMesh") or e:IsA("Decal") or e:IsA("SurfaceAppearance")) then
			e:Destroy()
		end
	end
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.LocalTransparencyModifier = 0 -- (en vue à la première personne, notre corps est caché)
	c.Transparency = transparences[p] or 0
	c.Parent = parent
	return c
end

-- Roblox n'affiche les vêtements que sur un modèle qui a un Humanoid : on en met un, sans vie propre
local function habiller(corps: Model, perso: Model)
	local h = Instance.new("Humanoid")
	h.RequiresNeck = false
	h.BreakJointsOnDeath = false
	h.EvaluateStateMachine = false
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.Parent = corps
	for _, e in perso:GetChildren() do
		if e:IsA("Clothing") or e:IsA("ShirtGraphic") or e:IsA("BodyColors") then
			local c: Instance = (e :: Instance):Clone()
			c.Parent = corps
		end
	end
end

-- Où mettre la caméra autour de quelqu'un : { derrière, à droite, au-dessus }, du plus joli au moins joli
local PLACES = {
	Vector3.new(8, 3.2, 3.4), Vector3.new(8, -3.2, 3.4), Vector3.new(4.5, 6.5, 3), Vector3.new(4.5, -6.5, 3), Vector3.new(0, 8.5, 3), Vector3.new(0, -8.5, 3), Vector3.new(4, 1, 8),
}
local TETE = Vector3.new(0, 1.5, 0)

-- La position voulue, et la part du chemin libre (moins de 1 : il y a un mur, on s'arrête devant)
local function place(p: Vector3, centre: Vector3, avant: Vector3, droite: Vector3, mur: RaycastParams): (Vector3, number)
	local depart = centre + TETE
	local vers = -avant * p.X + droite * p.Y + Vector3.new(0, p.Z - TETE.Y, 0)
	local obstacle = workspace:Raycast(depart, vers, mur)
	if not obstacle then
		return depart + vers, 1
	end
	local libre = math.max(0, obstacle.Distance - 0.8)
	return depart + vers.Unit * libre, libre / vers.Magnitude
end

local function meilleurePlace(centre: Vector3, avant: Vector3, droite: Vector3, mur: RaycastParams): Vector3
	local choix, note = PLACES[1], -1
	for i, p in PLACES do
		local _, libre = place(p, centre, avant, droite, mur)
		local n = libre - i * 0.03
		if n > note then
			choix, note = p, n
		end
	end
	return choix
end

-- Y a-t-il de quoi montrer quelque chose ?
function ActionFinale.possible(): boolean
	local e = derniere
	return e ~= nil and #images > 10 and os.clock() - e.t < 2 and images[1].t < e.t - 0.6
end

-- Joue l'action et rend la main à la fin (ou dès qu'on clique).
function ActionFinale.jouer()
	local e = derniere
	if not e or enCours or not ActionFinale.possible() then
		return
	end
	enCours, passer = true, false
	Etat.ralenti, Etat.resultatOuvert, Etat.menuOuvert = true, true, true
	local film = table.clone(images)
	local rt: BasePart?, rv: BasePart? = nil, nil
	for p, perso in corpsDe do
		if p.Name == "HumanoidRootPart" then
			rt = if perso == e.persoTueur then p else rt
			rv = if perso == e.persoVictime then p else rv
		end
	end
	local scene = Instance.new("Folder")
	scene.Name = "ActionFinale"
	scene.Parent = workspace
	local corpsVictime = Instance.new("Model")
	corpsVictime.Name = "Victime"
	corpsVictime.Parent = scene
	local corpsTueur = Instance.new("Model") -- et son équipe, à l'arrière-plan
	corpsTueur.Name = "Tueur"
	corpsTueur.Parent = scene
	habiller(corpsVictime, e.persoVictime)
	habiller(corpsTueur, e.persoTueur)
	-- un contour et une lumière sur chacun : on les voit même dans un coin sombre
	local lumieres: { [string]: BasePart } = {}
	for _, qui in { { "Tueur", corpsTueur, UI.BLANC }, { "Victime", corpsVictime, UI.ROUGE } } :: { { any } } do
		local contour = Instance.new("Highlight")
		contour.FillTransparency = 1
		contour.OutlineColor = qui[3]
		contour.DepthMode = Enum.HighlightDepthMode.Occluded
		contour.Adornee = qui[2]
		contour.Parent = scene
		local support = Instance.new("Part")
		support.Anchored, support.CanCollide, support.CanQuery, support.CanTouch = true, false, false, false
		support.Transparency = 1
		support.Size = Vector3.one * 0.2
		local lampe = Instance.new("PointLight")
		lampe.Range, lampe.Brightness = 16, 1.6
		lampe.Parent = support
		support.Parent = scene
		lumieres[qui[1]] = support
	end
	-- l'image de cinéma : le décor flou derrière les joueurs, des couleurs plus denses (rien sur un appareil léger)
	local flou: DepthOfFieldEffect? = nil
	local couleurs: ColorCorrectionEffect? = nil
	if not Reglages.telephone() and Reglages.niveau() < 2 then
		local f = Instance.new("DepthOfFieldEffect")
		f.Name = "ActionFlou"
		f.NearIntensity, f.FarIntensity, f.InFocusRadius = 0, 0.55, 14
		f.Parent = camera
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "ActionCouleurs"
		c.Contrast, c.Saturation = 0.05, 0.05
		c.Parent = camera
		flou, couleurs = f, c
	end
	local champ = CHAMP
	local copies: { [BasePart]: BasePart } = {}
	local vrais: { Model } = {}
	for perso in acteurs do
		table.insert(vrais, perso :: Model)
	end

	nomTexte.Text = `{Combattants.nom(e.tueur)}  élimine  {Combattants.nom(e.victime)}`
	local skin = Assembleur.skin(e.skin)
	local arme = Armes.liste[e.arme]
	armeTexte.Text = if arme then `{arme.affichage}  –  {skin.nom}` else skin.nom
	armeTexte.TextColor3 = skin.couleurRarete:Lerp(UI.BLANC, 0.4)
	suite.Text = if Entrees.genre() == "Tactile" then "Touche l'écran pour passer" elseif Entrees.genre() == "Manette" then "A pour passer" else "Clic pour passer"
	bandeHaut.Position, bandeBas.Position = UDim2.fromOffset(0, -96), UDim2.new(0, 0, 1, 96)
	UI.anim(bandeHaut, 0.3, { Position = UDim2.new() })
	UI.anim(bandeBas, 0.3, { Position = UDim2.fromScale(0, 1) })
	gui.Enabled = true

	local mur = RaycastParams.new()
	mur.FilterType = Enum.RaycastFilterType.Include
	mur.FilterDescendantsInstances = Lieux.solides()
	local temps = math.max(film[1].t, e.t - AVANT) -- le moment du film qu'on regarde
	local fin = math.min(film[#film].t, e.t + APRES)
	local index = 1
	local tombe = false
	local oeil: Vector3? = nil
	local visee = Vector3.zero
	local placement: Vector3? = nil -- où est la caméra autour de celui qu'on suit
	local suivi: BasePart? = nil
	local changeA = 0
	local fini = false

	local function image(dt: number)
		local vitesse = if temps > e.t - RALENTI then LENTEUR else 1
		temps += math.min(dt, 0.1) * vitesse
		if temps >= fin or passer then
			fini = true
			return
		end
		while index < #film - 1 and film[index + 1].t < temps do
			index += 1
		end
		local a, b = film[index], film[index + 1]
		local part = math.clamp((temps - a.t) / math.max(1e-3, b.t - a.t), 0, 1)
		for p, cf in a.poses do
			if p.Name == "HumanoidRootPart" then
				continue
			end
			local victime = corpsDe[p] == e.persoVictime
			if victime and tombe then
				continue -- son effet d'élimination s'en occupe
			end
			local parent: Instance = if victime then corpsVictime elseif corpsDe[p] == e.persoTueur then corpsTueur else scene
			local copie = copies[p]
			if not copie then
				copie = copier(p, parent)
				copies[p] = copie
			end
			local cf2 = b.poses[p]
			local ici = if cf2 then cf:Lerp(cf2, part) else cf
			copie.CFrame = ici
			for _, x in plaques[p] or {} :: { Plaque } do
				local plaque = copies[x.part]
				if not plaque then
					plaque = copier(x.part, parent)
					copies[x.part] = plaque
				end
				plaque.CFrame = ici * x.place
			end
		end
		for p, copie in copies do -- l'arme rangée disparaît
			if not a.poses[porteurs[p] or p] then
				copie:Destroy()
				copies[p] = nil
			end
		end
		-- les vrais corps restent cachés (Roblox remet le nôtre tout seul)
		for _, perso in vrais do
			for _, d in perso:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
				end
			end
		end

		local pt = if rt and a.poses[rt] then a.poses[rt].Position else visee
		local pv = if rv and a.poses[rv] then a.poses[rv].Position else pt
		if not tombe and temps >= e.t then
			tombe = true
			Eliminations.jouer(e.effet, e.skin, corpsVictime, pv)
			corpsVictime:ClearAllChildren()
			Sons.jouer("elimination", { groupe = "Interface", vitesse = 0.7 })
			if couleurs then -- l'image encaisse le coup
				couleurs.Contrast, couleurs.Brightness = 0.32, 0.06
				UI.anim(couleurs, 0.55, { Contrast = 0.05, Brightness = 0 })
			end
			-- le trait du tir
			local trait = Instance.new("Part")
			local vers = pv - pt
			trait.Anchored, trait.CanCollide, trait.CanQuery, trait.CanTouch, trait.CastShadow = true, false, false, false, false
			trait.Material = Enum.Material.Neon
			trait.Color = skin.neon
			trait.Size = Vector3.new(0.12, 0.12, math.max(0.1, vers.Magnitude - 2))
			trait.CFrame = CFrame.lookAt(pt + vers / 2 + Vector3.new(0, 1, 0), pv + Vector3.new(0, 1.01, 0))
			trait.Parent = scene
			UI.anim(trait, 0.5, { Transparency = 1 })
		end

		-- la caméra : derrière l'épaule de celui qui tire ; de loin, on se rapproche de la victime au ralenti
		local vers = Vector3.new(pv.X - pt.X, 0, pv.Z - pt.Z)
		local avant = if vers.Magnitude > 1 then vers.Unit else Vector3.new(0, 0, -1)
		local droite = avant:Cross(Vector3.yAxis)
		lumieres.Tueur.CFrame = CFrame.new(pt - avant * 3 + droite * 3 + Vector3.new(0, 4, 0))
		lumieres.Victime.CFrame = CFrame.new(pv - avant * 3 + droite * 3 + Vector3.new(0, 4, 0))
		local gros = vers.Magnitude > 45 and temps > e.t - RALENTI * 0.6
		local centre = if gros then pv else pt
		local qui = if gros then rv else rt
		local actuel = placement
		local voulu, libre = centre, 0
		if actuel then
			voulu, libre = place(actuel, centre, avant, droite, mur)
		end
		local maintenant = os.clock()
		if not actuel or suivi ~= qui or (libre < 0.55 and maintenant > changeA) then
			local nouvelle = meilleurePlace(centre, avant, droite, mur)
			if nouvelle ~= actuel or suivi ~= qui then
				oeil = nil -- on coupe, comme au montage
			end
			placement, suivi, changeA = nouvelle, qui, maintenant + 0.7
			voulu = place(nouvelle, centre, avant, droite, mur)
		end
		local cible = if gros then pv else pt + (pv - pt) * math.min(0.7, 9 / math.max(1, (pv - pt).Magnitude)) + Vector3.new(0, 0.8, 0) -- (le tireur reste dans l'image)
		local avantOeil = oeil
		if not avantOeil or (avantOeil - voulu).Magnitude > 30 then
			oeil, visee = voulu, cible
		else
			local k = 1 - math.exp(-9 * dt)
			oeil, visee = avantOeil:Lerp(voulu, k), visee:Lerp(cible, k)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		champ += ((if temps > e.t - RALENTI then CHAMP_RALENTI else CHAMP) - champ) * (1 - math.exp(-3 * dt))
		camera.FieldOfView = champ
		camera.CFrame = CFrame.lookAt(oeil :: Vector3, visee)
		if flou then -- net du premier au dernier des deux, flou derrière
			local d1, d2 = (pt - camera.CFrame.Position).Magnitude, (pv - camera.CFrame.Position).Magnitude
			flou.FocusDistance = (d1 + d2) / 2
			flou.InFocusRadius = math.max(14, math.abs(d1 - d2) / 2 + 8)
		end
	end

	Sons.jouer("serie", { groupe = "Interface", volume = 0.7, vitesse = 0.7 })
	local ok, err = pcall(function()
		while not fini and joueur:GetAttribute("Duel") do
			image(RunService.RenderStepped:Wait())
		end
	end)
	if not ok then
		warn(`[Hookshot] Action finale interrompue : {err}`)
	end
	scene:Destroy()
	if flou then
		flou:Destroy()
	end
	if couleurs then
		couleurs:Destroy()
	end
	gui.Enabled = false
	camera.CameraType = Enum.CameraType.Custom
	for _, perso in vrais do
		for _, d in perso:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	Etat.ralenti = false
	enCours = false
	ActionFinale.oublier()
end

return ActionFinale
