--!strict
-- 🌟 EFFETS DES AUTRES COMBATTANTS (joueurs et bots)
-- Leurs tirs, leurs grappins, leurs traînées, les auras de leurs armes, les explosions et les éliminations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Sons = require(ReplicatedStorage.Shared.Sons)
local Effets = require(script.Parent.EffetsVisuels)
local Animations = require(script.Parent.AnimationsArmes)
local Auras = require(script.Parent.Auras)
local Eliminations = require(script.Parent.Eliminations)
local EffetsSkins = require(script.Parent.EffetsSkins)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local ALLIE = Color3.fromRGB(80, 150, 255)

-- Une balle ennemie nous frôle : on l'entend passer, du bon côté. (Si elle nous touche, ou s'arrête avant nous : rien.)
local FROLE = 6
local dernierSifflement = 0
local function siffler(tireur: Instance, depart: Vector3, fins: { Vector3 })
	local t = os.clock()
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if t - dernierSifflement < 0.06 or not h or h.Health <= 0 or Combattants.allies(tireur, joueur) then
		return
	end
	local oreille = camera.CFrame.Position
	local proche, ecart = nil :: Vector3?, FROLE
	for _, fin in fins do
		local trajet = fin - depart
		local long = trajet.Magnitude
		if long > 1 then
			local avance = (oreille - depart):Dot(trajet / long)
			if avance > 10 and avance < long - 3 then
				local point = depart + trajet / long * avance
				local d = (point - oreille).Magnitude
				if d < ecart then
					proche, ecart = point, d
				end
			end
		end
	end
	if proche then
		dernierSifflement = t
		Sons.jouer("sifflement", { position = proche, volume = 1 - 0.5 * ecart / FROLE, variation = 0.03, portee = 60 })
	end
end

-- Tirs des autres joueurs : traînées depuis le canon de leur arme.
Remotes.EffetTir.OnClientEvent:Connect(function(tireur: Instance?, nomArme: string, origine: Vector3, fins: { Vector3 })
	if not tireur or tireur == joueur or typeof(fins) ~= "table" then
		return
	end
	local arme = Armes.liste[nomArme]
	if not arme then
		return
	end
	local depart = origine
	local perso = Combattants.personnage(tireur)
	local outil = perso and perso:FindFirstChild("ArmeVisible")
	local poignee = outil and outil:FindFirstChild("Handle") :: BasePart?
	local bouche = Assembleur.point(nomArme, "Bouche")
	if poignee and bouche then
		depart = (poignee.CFrame * CFrame.new(bouche)).Position
	end
	local skin = Assembleur.skinValide(tireur:GetAttribute("Skin_" .. nomArme))
	-- de loin, version simple : on ne verrait pas les détails et le jeu reste fluide
	local loin = (camera.CFrame.Position - depart).Magnitude > 140
	if not loin then
		EffetsSkins.tir(skin, nomArme, function(): CFrame?
			if poignee and poignee.Parent and bouche then
				return poignee.CFrame * CFrame.new(bouche)
			end
			return if fins[1] then CFrame.lookAt(depart, fins[1]) else CFrame.new(depart)
		end, tireur)
	end
	Sons.jouer(string.lower(nomArme) .. "_tir", { position = depart, vitesse = EffetsSkins.hauteurSon(skin), variation = 0.06, portee = 500 })
	local mecanique = Animations.SONS_TIR[nomArme]
	if mecanique and not loin then
		task.delay(mecanique.retard, function()
			Sons.jouer(mecanique.son, { position = depart, volume = 0.6, portee = 90 })
		end)
	end
	siffler(tireur, depart, fins)
	local premier = fins[1]
	if typeof(premier) == "Vector3" then
		Sons.jouer("impact", { position = premier, variation = 0.15, volume = 0.6, portee = 120 })
	end
	for _, fin in fins do
		if typeof(fin) == "Vector3" then
			EffetsSkins.balle(skin, nomArme, depart, fin, loin or #fins > 1)
			if (fin - depart).Magnitude < arme.portee * 0.95 and (fin - depart).Magnitude > 1 then
				EffetsSkins.impact(skin, nomArme, fin, depart - fin, loin or #fins > 1)
			end
		end
	end
end)

Remotes.Explosion.OnClientEvent:Connect(function(centre: Vector3, rayon: number, skin: string?)
	EffetsSkins.explosion(skin, centre, rayon)
	Sons.jouer("explosion", { position = centre, variation = 0.06, portee = 700 })
	local distance = (camera.CFrame.Position - centre).Magnitude
	if distance < rayon * 5 then
		local force = (1 - distance / (rayon * 5)) * 3
		Etat.secousse += Vector2.new(-force, (math.random() - 0.5) * force)
	end
end)

-- Le sifflement des roquettes en vol
local function surEffetAjoute(e: Instance)
	if e.Name == "Roquette" and e:IsA("Model") then
		local corps = e.PrimaryPart or e:FindFirstChildWhichIsA("BasePart")
		if corps then
			local b = Sons.boucle("roquette_vol", corps, { portee = 300 })
			b:volume(1)
			local skin = e:GetAttribute("Skin")
			EffetsSkins.roquette(if typeof(skin) == "string" then skin else nil, corps)
		end
	end
end
task.spawn(function()
	local dossierEffets = workspace:WaitForChild("Effets", 30)
	if dossierEffets then
		dossierEffets.ChildAdded:Connect(surEffetAjoute)
	end
end)

-- Plonger et frapper le sol : une onde de choc à ras du sol, de la poussière et quelques éclats
local PIERRE = { Color3.fromRGB(150, 146, 140), Color3.fromRGB(104, 101, 98) }
local function frapperSol(racine: BasePart)
	local solides = RaycastParams.new()
	solides.FilterType = Enum.RaycastFilterType.Include
	solides.FilterDescendantsInstances = Lieux.solides()
	local sol = workspace:Raycast(racine.Position, Vector3.new(0, -8, 0), solides)
	if not sol then
		return
	end
	local n = sol.Normal
	local place = CFrame.lookAt(sol.Position + n * 0.12, sol.Position + n * 1.12, if math.abs(n.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
	local function ici(): CFrame?
		return place
	end
	local o, leger = EffetsSkins.outils, Reglages.niveau() >= 2 or Reglages.telephone()
	o.anneau(ici, Color3.fromRGB(255, 236, 206), 1, 9, 0.24, 0.4, if leger then 12 else 22)
	if not leger then
		o.anneau(ici, Color3.fromRGB(255, 178, 96), 0.6, 5.5, 0.15, 0.3, 16)
		o.eclats(place, PIERRE, 9, 0.34, 17, 0.6, 1.1, { cube = true, gravite = 60 })
		o.emettre("sable", place, 12)
	end
end

-- Le crochet mord le mur : des étincelles et un petit cercle
local function mordre(point: Vector3, normale: Vector3)
	local place = CFrame.lookAt(point + normale * 0.15, point + normale * 1.15, if math.abs(normale.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
	local o = EffetsSkins.outils
	o.emettre("etincelles", place, 9)
	if Reglages.niveau() < 2 and not Reglages.telephone() then
		o.anneau(function(): CFrame?
			return place
		end, Color3.fromRGB(255, 214, 110), 0.2, 1.7, 0.09, 0.24, 10)
	end
end

-- Un trampoline lance quelqu'un : un cercle monte avec lui
local function propulser(racine: BasePart)
	local pied = racine.Position - Vector3.new(0, 2.7, 0)
	local place = CFrame.lookAt(pied, pied + Vector3.yAxis, Vector3.xAxis)
	EffetsSkins.outils.anneau(function(): CFrame?
		return place
	end, Color3.fromRGB(190, 240, 255), 1.4, 3.6, 0.16, 0.38, if Reglages.niveau() >= 2 or Reglages.telephone() then 10 else 18, 5)
end

local frappesVues, accrochesVues, trampolineVu = Etat.frappes, Etat.accroches, Etat.dernierTrampoline
RunService.Heartbeat:Connect(function()
	if Etat.accroches ~= accrochesVues then
		accrochesVues = Etat.accroches
		if Etat.pointAccroche and Etat.normaleAccroche then -- (rien sur un point jaune, dans le vide)
			mordre(Etat.pointAccroche, Etat.normaleAccroche)
		end
	end
	if Etat.dernierTrampoline ~= trampolineVu then
		trampolineVu = Etat.dernierTrampoline
		local racine = joueur.Character and (joueur.Character :: Model):FindFirstChild("HumanoidRootPart")
		if racine and racine:IsA("BasePart") then
			propulser(racine)
		end
	end
	if Etat.frappes ~= frappesVues then -- les nôtres
		frappesVues = Etat.frappes
		local racine = joueur.Character and (joueur.Character :: Model):FindFirstChild("HumanoidRootPart")
		if racine and racine:IsA("BasePart") then
			frapperSol(racine)
		end
	end
end)

-- Les sauts, dashs, glissades… des autres joueurs
local SONS_MOUVEMENT: { [string]: string } = {
	double_saut = "double_saut",
	saut_mural = "saut_mural",
	dash = "dash",
	glisse = "glissade",
	mur = "course_murale",
	frappe = "frappe_sol",
	trampoline = "trampoline",
	escalade = "escalade",
}
Remotes.MouvementAutre.OnClientEvent:Connect(function(autre: Instance?, nom: string)
	local son = SONS_MOUVEMENT[nom]
	local perso = Combattants.personnage(autre)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if son and racine then
		Sons.jouer(son, { parent = racine, variation = 0.06, portee = 220 })
	end
	-- on le voit aussi : le sillage d'un dash, un petit anneau sous un double saut
	if autre and racine and racine:IsA("BasePart") and (racine.Position - camera.CFrame.Position).Magnitude < 160 then
		if nom == "dash" then
			Effets.sillage(racine, if Combattants.allies(autre, joueur) then ALLIE else Etat.couleurEnnemis or Color3.fromRGB(255, 56, 44))
		elseif nom == "frappe" then
			frapperSol(racine)
		elseif nom == "trampoline" then
			propulser(racine)
		elseif nom == "double_saut" and Reglages.niveau() < 2 then
			local place = CFrame.new(racine.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(math.pi / 2, 0, 0)
			EffetsSkins.outils.anneau(function()
				return place
			end, Color3.fromRGB(225, 236, 255), 0.5, 2.3, 0.1, 0.26, 10)
		end
	end
end)

-- Les pas des autres joueurs (on entend arriver les ennemis), à la place des pas par défaut
local distancesPas: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.Heartbeat:Connect(function(dt)
	if Sons.etat() ~= "ok" then
		return
	end
	for _, autre in Combattants.dans(Combattants.vu(joueur)) do
		local perso = Combattants.personnage(autre)
		if autre == joueur or not perso then
			continue
		end
		local h = perso:FindFirstChildOfClass("Humanoid")
		local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not h or not racine or h.Health <= 0 then
			continue
		end
		local course = racine:FindFirstChild("Running")
		if course and course:IsA("Sound") and course.Volume > 0 then
			course.Volume = 0
		end
		local v = racine.AssemblyLinearVelocity
		local vitesse = Vector3.new(v.X, 0, v.Z).Magnitude
		if h.FloorMaterial ~= Enum.Material.Air and vitesse > 6 and vitesse < 45 then
			local d = (distancesPas[perso] or 0) + vitesse * dt
			if d >= 8 then
				d = 0
				Sons.jouer("pas", { parent = racine :: Instance, variation = 0.08, volume = math.clamp(vitesse / 31, 0.5, 1.1), portee = 110 })
			end
			distancesPas[perso] = d
		end
	end
end)

-- Grappins des autres
type Lien = { corde: Effets.Corde, bout: Attachment }
local cordes: { [Instance]: Lien } = {}
local function couperCorde(autre: Instance)
	local c = cordes[autre]
	if c then
		c.corde:detruire()
		c.bout:Destroy()
		cordes[autre] = nil
	end
end
Remotes.GrappinAutre.OnClientEvent:Connect(function(autre: Instance?, point: Vector3?)
	if not autre then
		return
	end
	couperCorde(autre)
	local perso = Combattants.personnage(autre)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if point and racine then
		local existante = racine:FindFirstChild("AttacheCordeAutre")
		local depart: Attachment
		if existante and existante:IsA("Attachment") then
			depart = existante
		else
			depart = Instance.new("Attachment")
			depart.Name = "AttacheCordeAutre"
			depart.Position = Vector3.new(-0.8, 0.6, -0.6)
			depart.Parent = racine
		end
		local bout = Instance.new("Attachment")
		bout.Name = "BoutGrappinAutre"
		bout.WorldPosition = point
		bout.Parent = workspace.Terrain
		cordes[autre] = { corde = Effets.corde(autre:GetAttribute("Cosmetique_corde"), depart, bout), bout = bout }
		Sons.jouer("grappin_tir", { parent = racine, variation = 0.05, portee = 200 })
		if racine:IsA("BasePart") and (point - camera.CFrame.Position).Magnitude < 130 then
			local solides = RaycastParams.new()
			solides.FilterType = Enum.RaycastFilterType.Include
			solides.FilterDescendantsInstances = Lieux.solides()
			local vers = point - racine.Position
			local mur = if vers.Magnitude > 1 then workspace:Raycast(racine.Position, vers + vers.Unit * 1.5, solides) else nil
			if mur and (mur.Position - point).Magnitude < 2 then -- (un point jaune flotte dans le vide)
				mordre(mur.Position, mur.Normal)
			end
		end
	end
end)

-- Mode sangsue : des gouttes rouges sortent de la victime et viennent jusqu'à toi
local function volerVie(depart: Vector3)
	local o = EffetsSkins.outils
	for i = 1, 16 do
		local cote = Vector3.new(o.hasard(-1, 1), o.hasard(-0.2, 1), o.hasard(-1, 1)).Unit * o.hasard(4, 9)
		local retard = i * 0.018
		local taille = o.hasard(0.22, 0.5)
		o.ajouter("Boule", Color3.fromRGB(214, 22, 34), 0.62 + retard, function(): CFrame?
			return CFrame.new(depart)
		end, function(t: number, _: number): (CFrame, Vector3, number)
			local q = math.clamp((t - retard) / 0.6, 0, 1)
			-- elles s'écartent, puis foncent vers le bas de l'écran du joueur
			local arrivee = (camera.CFrame * CFrame.new(0, -1.4, -1)).Position
			local p = depart:Lerp(arrivee, q * q) + cote * math.sin(q * math.pi)
			return CFrame.new(p - depart), Vector3.one * taille * (1 - q * 0.6), if q <= 0 or q >= 1 then 1 else 0.05
		end)
	end
	Sons.jouer("soin", { groupe = "Interface", volume = 0.55, vitesse = 0.8 })
end

-- Éliminations : l'effet choisi par le tueur, sinon celui du skin de son arme
Remotes.Elimination.OnClientEvent:Connect(function(info: any)
	if typeof(info) ~= "table" or typeof(info.position) ~= "Vector3" then
		return
	end
	if info.victime then
		couperCorde(info.victime)
	end
	if info.tueur == joueur and (tonumber(info.vol) or 0) > 0 then
		volerVie(info.position)
	end
	if info.victime == joueur or not info.tueur or (camera.CFrame.Position - info.position).Magnitude > 260 then
		return
	end
	local victime = info.victime
	local perso = if typeof(victime) == "Instance" then Combattants.personnage(victime) else nil
	Eliminations.jouer(info.effet, info.skin, perso, info.position)
end)

--------------------------------------------------------------------------------
-- Ce qui suit les autres combattants : aura de leur arme et traînée
--------------------------------------------------------------------------------

type Suivi = { outil: Instance?, poignee: BasePart?, skin: string, aura: Auras.Aura?, trainee: Effets.Trainee?, cleTrainee: string, racine: BasePart? }
local suivis: { [Instance]: Suivi } = {}
local MAX_AURAS = 5 -- seulement les plus proches

local function oublier(c: Instance)
	couperCorde(c)
	local s = suivis[c]
	if s then
		if s.aura then
			s.aura:detruire()
		end
		if s.trainee then
			s.trainee:detruire()
		end
		suivis[c] = nil
	end
end

local function actualiser()
	local oeil = camera.CFrame.Position
	local proches: { { c: Instance, d: number, racine: BasePart, perso: Model } } = {}
	local presents: { [Instance]: boolean } = {}
	for _, c in Combattants.dans(Combattants.vu(joueur)) do
		if c == joueur then
			continue
		end
		local perso = Combattants.personnage(c)
		local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = perso and perso:FindFirstChildOfClass("Humanoid")
		if perso and racine and h and h.Health > 0 then
			presents[c] = true
			table.insert(proches, { c = c, d = (racine.Position - oeil).Magnitude, racine = racine, perso = perso })
		end
	end
	for c in suivis do
		if not presents[c] then
			oublier(c)
		end
	end
	table.sort(proches, function(a: { d: number }, b: { d: number })
		return a.d < b.d
	end)
	for rang, x in proches do
		local connu = suivis[x.c]
		local s: Suivi = connu or { outil = nil, poignee = nil, skin = "", aura = nil, trainee = nil, cleTrainee = "", racine = nil }
		suivis[x.c] = s
		-- la traînée
		local cle = tostring(x.c:GetAttribute("Cosmetique_trainee") or "")
		if s.racine ~= x.racine or s.cleTrainee ~= cle then
			if s.trainee then
				s.trainee:detruire()
			end
			s.racine, s.cleTrainee = x.racine, cle
			s.trainee = Effets.trainee(cle, x.racine)
		end
		-- l'aura
		local outil = x.perso:FindFirstChild("ArmeVisible")
		local poignee = outil and outil:FindFirstChild("Handle") :: BasePart?
		local voulue = Reglages.valeurs.auras and rang <= MAX_AURAS and x.d < 110 and poignee ~= nil
		if s.aura and (not voulue or s.outil ~= outil) then
			s.aura:detruire()
			s.aura = nil
		end
		if voulue and not s.aura and outil and poignee then
			local nomArme = tostring(outil:GetAttribute("Arme") or x.perso:GetAttribute("Arme") or "")
			local skin = tostring(outil:GetAttribute("Skin") or x.c:GetAttribute("Skin_" .. nomArme) or "")
			s.outil, s.poignee, s.skin = outil, poignee, skin
			if Auras.existe(skin) then
				s.aura = Auras.creer(skin, Auras.mesurer(outil, poignee.CFrame), { reduit = Reglages.reduits() or x.d > 60 }, outil)
			end
		end
	end
end

local prochain = 0
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if t >= prochain then
		prochain = t + 0.4
		actualiser()
	end
	local visible = if Etat.ralenti then 0 else 1 -- (l'action finale cache les vrais corps)
	for _, s in suivis do
		if s.aura and s.poignee and s.poignee.Parent then
			s.aura:maj(s.poignee.CFrame, visible)
		end
		if s.trainee and s.racine and s.racine.Parent then
			s.trainee:regler(visible * math.clamp((s.racine.AssemblyLinearVelocity.Magnitude - 26) / 20, 0, 1))
		end
	end
end)
Players.PlayerRemoving:Connect(oublier)
