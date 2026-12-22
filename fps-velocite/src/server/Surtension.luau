--!strict
-- ⚡ LE MODE SURTENSION
-- Un noyau d'énergie attend quelque part sur la carte. On le prend en le touchant ; tant qu'on le porte,
-- on marque des points chaque seconde, selon sa vitesse. Éliminé, on le lâche sur place.
-- Le serveur ne garde que l'état (où est le noyau, qui le porte) ; l'affichage est dans client/Surtension.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Modes = require(ReplicatedStorage.Shared.Modes)
local Bots = require(script.Parent.Bots)

local Surtension = {}

local PRISE = 7 -- distance pour ramasser le noyau
local ABANDON = 14 -- secondes au sol avant qu'il change d'endroit
local REPRISE = 1.2 -- secondes avant que l'ancien porteur puisse le reprendre

local actif = false
local position: Vector3? = nil
local auSolDepuis = 0
local porteur: Instance? = nil
local dernierPorteur: Instance? = nil
local lacheA = 0
local charge = 0
local avant: Vector3? = nil
local vitesse = 0

local valeurPorteur = Instance.new("ObjectValue")
valeurPorteur.Name = "NoyauPorteur"
valeurPorteur.Parent = ReplicatedStorage

local function publier()
	valeurPorteur.Value = porteur
	ReplicatedStorage:SetAttribute("NoyauPosition", if actif and not porteur then position else nil)
end

local function poser(p: Vector3)
	position, porteur, auSolDepuis = p, nil, os.clock()
	charge, avant, vitesse = 0, nil, 0
	publier()
end

local function racineDe(c: Instance): BasePart?
	local perso = Combattants.personnage(c)
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	return if perso and hum and hum.Health > 0 then perso:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

function Surtension.porteur(): Instance?
	return porteur
end

function Surtension.demarrerPartie()
	actif = true
	dernierPorteur = nil
	poser(Bots.endroit(120))
end

function Surtension.arreter()
	actif, porteur, position = false, nil, nil
	publier()
end

-- Le porteur est éliminé (ou parti) : le noyau reste là où il était
function Surtension.lacher(c: Instance)
	if actif and porteur == c then
		dernierPorteur, lacheA = c, os.clock()
		local p = avant
		local sol = if p then Bots.solSous(p) else nil
		poser(sol or Bots.endroit(120))
	end
end

-- `marquer` : (qui, points) ; appelé quand le porteur gagne des points
function Surtension.demarrer(marquer: (Instance, number) -> ())
	-- les bots chassent le porteur, vont chercher le noyau, et s'enfuient quand ils l'ont
	Bots.consigne = function(bot: Instance): (string?, Vector3?)
		if not actif then
			return nil, nil
		elseif porteur == bot then
			return "fuir", nil
		elseif porteur then
			return "chasser", nil
		end
		return "prendre", position
	end
	Bots.porteur = Surtension.porteur
	local accumulateur = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulateur += dt
		if not actif or accumulateur < 0.1 then
			return
		end
		local pas = accumulateur
		accumulateur = 0
		local t = os.clock()
		local p = porteur
		if p then
			local racine = racineDe(p)
			if not racine or not p.Parent or p:GetAttribute("Entrainement") then
				Surtension.lacher(p)
				return
			end
			local ici = racine.Position
			local derniere = avant or ici
			avant = ici
			local pousse = (ici - derniere).Magnitude
			if pousse > 25 then
				return -- déplacé d'un coup (retour en jeu) : ça ne compte pas comme de la vitesse
			end
			vitesse += (math.min(pousse / pas, 130) - vitesse) * 0.45
			local gain = Modes.gain(vitesse)
			if ReplicatedStorage:GetAttribute("NoyauGain") ~= gain then
				ReplicatedStorage:SetAttribute("NoyauGain", gain)
			end
			charge += gain * pas
			if charge >= 1 then
				local n = math.floor(charge)
				charge -= n
				marquer(p, n)
			end
			return
		end
		local noyau = position
		if not noyau then
			return
		end
		for _, c in Combattants.tous() do
			local racine = racineDe(c)
			if racine and (racine.Position - noyau).Magnitude < PRISE and not (c == dernierPorteur and t - lacheA < REPRISE) then
				porteur, position = c, nil
				charge, avant, vitesse = 0, racine.Position, 0
				publier()
				return
			end
		end
		if t - auSolDepuis > ABANDON and dernierPorteur then
			dernierPorteur = nil
			poser(Bots.endroit(120)) -- personne n'en veut ici
		end
	end)
end

return Surtension
