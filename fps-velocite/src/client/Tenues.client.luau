--!strict
-- 🪖 Tous les combattants qu'on voit tiennent leur arme à deux mains (le calcul est dans Tenue.luau).
-- et prennent la posture de leur mouvement : couchés en glissade, penchés sur un mur, tendus au bout du grappin.
-- Le nôtre aussi : on ne le voit pas en jouant, mais son ombre, l'action finale et l'écran de victoire le montrent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Assembleur = require(ReplicatedStorage.Shared.Assembleur)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Etat = require(script.Parent.Etat)
local Tenue = require(script.Parent.Tenue)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local PORTEE = 170 -- plus loin, on ne verrait pas la différence
local PENCHE_MAX = 0.5 -- radians
local APRES_TIR = 1.2 -- secondes : ensuite, il redresse son arme
local RECUL: { [string]: number } = { Pulsar = 0.05, Eventail = 0.16, Comete = 0.18, Aiguille = 0.2 }

-- où en est chacun, d'après ce que le serveur nous dit : l'heure du dernier « glisse », du dernier « mur », et s'il est au bout d'un grappin
type Mouvement = { glisseA: number, murA: number, vol: boolean }
local mouvements: { [Instance]: Mouvement } = setmetatable({}, { __mode = "k" }) :: any
local function mouvementDe(c: Instance): Mouvement
	local m = mouvements[c]
	if not m then
		m = { glisseA = -10, murA = -10, vol = false }
		mouvements[c] = m
	end
	return m
end

type Suivi = { c: Instance, racine: BasePart, posture: Tenue.Posture, cote: number, outil: Instance, carrure: Vector3, tenue: Tenue.Tenue?, hum: Humanoid, buste: BasePart, vise: number, viseA: number, penche: number, recul: number }
local suivis: { [Model]: Suivi } = {}

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include

-- De quel côté est le mur ? 1 à sa droite, -1 à sa gauche, 0 s'il n'y en a plus
local function coteDuMur(racine: BasePart): number
	local droite = racine.CFrame.RightVector * 3.8
	local a, b = workspace:Raycast(racine.Position, droite, rayon), workspace:Raycast(racine.Position, -droite, rayon)
	if a and b then
		return if a.Distance < b.Distance then 1 else -1
	end
	return if a then 1 elseif b then -1 else 0
end

local function bouger(s: Suivi, t: number, dt: number)
	local glisse, mur, vol = false, false, false
	if s.c == joueur then
		glisse, mur, vol = Etat.mode == "Glissade", Etat.mode == "Mur", Etat.mode == "Grappin"
	else
		local m = mouvementDe(s.c)
		local v = s.racine.AssemblyLinearVelocity
		vol = m.vol
		mur = t - m.murA < 4
		-- (un bot qui glisse a déjà son animation, jouée par le serveur)
		glisse = t - m.glisseA < 2.5 and not Combattants.estBot(s.c) and Vector3.new(v.X, 0, v.Z).Magnitude > 20 and math.abs(v.Y) < 16
		if t - m.glisseA > 0.2 and not glisse then
			m.glisseA = -10 -- (finie : il ne se recouche pas s'il reprend de la vitesse)
		end
	end
	s.cote = if mur then coteDuMur(s.racine) else 0
	if s.cote == 0 and s.c ~= joueur and mur and t - mouvementDe(s.c).murA > 0.2 then
		mouvementDe(s.c).murA = -10
	end
	local p, q = s.posture, 1 - math.exp(-13 * dt)
	p.glisse += ((if glisse then 1 else 0) - p.glisse) * q
	p.mur += (s.cote - p.mur) * q
	p.vol += ((if vol then 1 else 0) - p.vol) * q
end

local function recenser()
	local decors: { Instance } = {}
	for _, nom in { "Arene", "Duels", "Entrainement" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(decors, d)
		end
	end
	rayon.FilterDescendantsInstances = decors
	local oeil = camera.CFrame.Position
	local vus: { [Model]: boolean } = {}
	for _, c in Combattants.dans(Combattants.vu(joueur)) do
		local perso = Combattants.personnage(c)
		local buste = perso and perso:FindFirstChild("UpperTorso") -- (absent : un corps R6, on n'y touche pas)
		local main = perso and perso:FindFirstChild("RightHand")
		local racine = perso and perso:FindFirstChild("HumanoidRootPart")
		local hum = perso and perso:FindFirstChildOfClass("Humanoid")
		local outil = perso and perso:FindFirstChild("ArmeVisible")
		if not perso or not buste or not buste:IsA("BasePart") or not racine or not racine:IsA("BasePart") or not main or not hum or not outil or not outil:IsA("Tool") or hum.Health <= 0 then
			continue
		end
		if (buste.Position - oeil).Magnitude > PORTEE then
			continue
		end
		vus[perso] = true
		local connu = suivis[perso]
		if connu and connu.outil == outil and connu.carrure == buste.Size and connu.tenue then
			continue
		end
		-- une nouvelle arme (ou un corps qui vient de changer de taille)
		if connu and connu.tenue then
			Tenue.lacher(connu.tenue) -- (sinon le buste tournerait une deuxième fois)
		end
		local attache = main:FindFirstChild("RightGripAttachment")
		local nom = tostring(outil:GetAttribute("Arme") or "")
		local gauche = Assembleur.point(nom, "MainGauche")
		local tenue = if attache and attache:IsA("Attachment") and gauche then Tenue.creer(perso, nom, attache.CFrame * outil.Grip:Inverse(), gauche) else nil
		suivis[perso] = { c = c, racine = racine, posture = { glisse = 0, mur = 0, vol = 0 }, cote = 0, outil = outil, carrure = buste.Size, tenue = tenue, hum = hum, buste = buste, vise = 0, viseA = 0, penche = 0, recul = 0 }
	end
	for perso, s in suivis do
		if not vus[perso] then
			if s.tenue and perso.Parent and s.hum.Health > 0 then
				Tenue.lacher(s.tenue)
			end
			suivis[perso] = nil
		end
	end
end

-- il tire : son buste suit son tir, et son arme recule
Remotes.EffetTir.OnClientEvent:Connect(function(tireur: Instance?, nomArme: string, origine: Vector3, fins: { Vector3 })
	local perso = if typeof(tireur) == "Instance" then Combattants.personnage(tireur) else nil
	local s = perso and suivis[perso]
	if not s then
		return
	end
	local fin = if typeof(fins) == "table" then fins[1] else nil -- (rien pour une roquette : elle n'a encore rien touché)
	if fin and (fin - origine).Magnitude > 1 then
		s.vise = math.clamp(math.asin(math.clamp((fin - origine).Unit.Y, -1, 1)), -PENCHE_MAX, PENCHE_MAX)
		s.viseA = os.clock()
	end
	s.recul = math.min(0.3, s.recul + (RECUL[nomArme] or 0.05))
end)

Remotes.MouvementAutre.OnClientEvent:Connect(function(autre: Instance?, nom: string)
	if autre then
		local m = mouvementDe(autre)
		-- (tout autre mouvement met fin à celui d'avant)
		m.glisseA = if nom == "glisse" then os.clock() else -10
		m.murA = if nom == "mur" then os.clock() else -10
	end
end)
Remotes.GrappinAutre.OnClientEvent:Connect(function(autre: Instance?, point: Vector3?)
	if autre then
		mouvementDe(autre).vol = point ~= nil
	end
end)

local prochain = 0
RunService.PreSimulation:Connect(function(dt: number)
	local t = os.clock()
	if t >= prochain then
		prochain = t + 0.25
		recenser()
	end
	for _, s in suivis do
		if s.tenue and s.hum.Health > 0 and s.outil.Parent then
			s.penche += ((if t - s.viseA < APRES_TIR then s.vise else 0) - s.penche) * (1 - math.exp(-14 * dt))
			s.recul *= math.exp(-13 * dt)
			bouger(s, t, dt)
			Tenue.appliquer(s.tenue, s.penche + s.recul, s.posture)
		end
	end
end)
