--!strict
-- 📱 LE TIR AUTOMATIQUE (téléphone et tablette, bouton AUTO) : on vise, l'arme tire toute seule.
-- Au doigt, le viseur tremble et arrive en retard. Alors :
--   • la zone qui déclenche est plus large que le corps, et les balles parties d'ici touchent (Armes.client.luau) ;
--   • le premier tir part presque tout de suite ; ensuite, si l'adversaire sort un instant du viseur,
--     on reprend sans attendre ;
--   • la vue accompagne doucement l'adversaire déjà visé (ViseeAir.luau).
-- Il faut toujours l'avoir vraiment en face : jamais à travers un mur, jamais sur un joueur encore protégé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armes = require(ReplicatedStorage.Shared.Armes)
local Combattants = require(ReplicatedStorage.Shared.Combattants)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Entrees = require(script.Parent.Entrees)
local Etat = require(script.Parent.Etat)
local Reglages = require(script.Parent.Reglages)

local TirAuto = {}

-- Le temps avant le tout premier tir sur quelqu'un (réglable)
local ATTENTES: { [string]: number } = { Lent = 0.25, Normal = 0.08, Rapide = 0 }
local MEMOIRE = 0.9 -- secondes : perdu de vue moins longtemps que ça, on reprend sans attendre
local RECHARGE_CALME = 1.3 -- personne depuis ce temps : l'arme se recharge si elle est à moitié vide

-- studs : autour du corps ; degres : en plus, avec la distance ; maxi : jamais plus large ; portee : au-delà, on gâcherait
type Zone = { studs: number, degres: number, maxi: number, portee: number }
local ZONES: { [string]: Zone } = {
	Pulsar = { studs = 2.6, degres = 1.1, maxi = 4.4, portee = 220 },
	Eventail = { studs = 2.2, degres = 0.6, maxi = 2.6, portee = 42 },
	Comete = { studs = 2.8, degres = 1.6, maxi = 5, portee = 110 },
	Aiguille = { studs = 1.8, degres = 0.5, maxi = 2.6, portee = 500 },
}
local HAUTEURS = { 0.6, 1.5, -0.6, -1.8 }

local joueur: Instance = Players.LocalPlayer
local murs = RaycastParams.new()
murs.FilterType = Enum.RaycastFilterType.Include
local tout = RaycastParams.new()
tout.FilterType = Enum.RaycastFilterType.Exclude

local prochain = 0
local vueA = -10 -- la dernière fois qu'il était dans le viseur
local depuis = 0 -- depuis quand on l'y voit
local sort = true -- hors du viseur au dernier regard
local cible: Model? = nil

function TirAuto.actif(): boolean
	return Reglages.valeurs.tirAuto and Entrees.genre() == "Tactile"
end

-- L'adversaire le plus proche du viseur dans la zone de l'arme : la partie de son corps et le point visé
function TirAuto.chercher(a: Armes.Arme, origine: Vector3, direction: Vector3): (Model?, Vector3?)
	local z = ZONES[a.nom]
	if not z then
		return nil, nil
	end
	murs.FilterDescendantsInstances = Lieux.solides()
	local choisi: Model?, point: Vector3?, meilleur = nil, nil, 1
	for _, autre in Combattants.autour(joueur) do
		local corps = if autre ~= joueur and not Combattants.allies(joueur, autre) then Combattants.personnage(autre) else nil
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		if corps and h and r and h.Health > 0 and not corps:FindFirstChildOfClass("ForceField") then
			for _, hauteur in HAUTEURS do
				local p = r.Position + Vector3.new(0, hauteur, 0)
				local vers = p - origine
				local loin = vers:Dot(direction)
				if loin > 1 and loin < z.portee then
					local ecart = (vers - direction * loin).Magnitude / math.min(z.studs + loin * math.tan(math.rad(z.degres)), z.maxi)
					if ecart < meilleur and not workspace:Raycast(origine, vers, murs) then
						choisi, point, meilleur = corps, p, ecart
					end
				end
			end
		end
	end
	return choisi, point
end

-- Une cible du stand de tir ou du tutoriel, pile dans le viseur
local function cibleEntrainement(a: Armes.Arme, regard: CFrame): boolean
	if not Etat.entrainement then
		return false
	end
	local exclus: { Instance } = { workspace.CurrentCamera }
	table.insert(exclus, (joueur :: Player).Character :: Model)
	tout.FilterDescendantsInstances = exclus
	local touche = workspace:Raycast(regard.Position, regard.LookVector * a.portee, tout)
	if touche then
		for _, f in Etat.surCible do
			if f(touche.Instance) then
				return true
			end
		end
	end
	return false
end

-- Faut-il tirer à cet instant ? (`pret` : l'arme est épaulée, pour la lunette)
function TirAuto.tire(a: Armes.Arme, regard: CFrame, t: number, pret: boolean): boolean
	if not TirAuto.actif() or not pret then
		return false
	end
	if t >= prochain then
		prochain = t + 0.033
		local c = TirAuto.chercher(a, regard.Position, regard.LookVector)
		if c or cibleEntrainement(a, regard) then
			-- quelqu'un d'autre, ou quelqu'un qu'on avait perdu depuis longtemps : c'est une nouvelle cible
			if (c ~= cible and c ~= nil and cible ~= nil) or t - vueA > MEMOIRE then
				depuis = t
			end
			cible, vueA, sort = c, t, false
		else
			sort = true
		end
	end
	return not sort and t - vueA < 0.1 and t - depuis >= (ATTENTES[Reglages.valeurs.vitesseTirAuto] or ATTENTES.Normal)
end

-- Personne en vue et l'arme est à moitié vide : c'est le moment de recharger (le bouton est loin du pouce)
function TirAuto.recharge(a: Armes.Arme, balles: number, t: number): boolean
	return TirAuto.actif() and balles <= a.chargeur / 2 and t - vueA > RECHARGE_CALME and t - Etat.dernierTir > RECHARGE_CALME
end

-- La roquette met du temps à arriver : on la lance là où il sera, à ses pieds si on voit le sol (5 degrés au plus)
function TirAuto.viserRoquette(a: Armes.Arme, origine: Vector3, direction: Vector3): Vector3
	local c = if TirAuto.actif() then TirAuto.chercher(a, origine, direction) else nil
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return direction
	end
	local v = r.AssemblyLinearVelocity
	local ou = r.Position + v * ((r.Position - origine).Magnitude / (a.vitesseRoquette or 190))
	if math.abs(v.Y) < 4 then
		-- à ses pieds, seulement s'il y a un sol là-bas et si on le voit d'ici : au bord d'un toit, la roquette
		-- passerait dessous ; sur une marche plus haute que nous, elle taperait le rebord. Sinon : en plein corps.
		murs.FilterDescendantsInstances = Lieux.solides()
		local sol = workspace:Raycast(ou, Vector3.new(0, -5, 0), murs)
		local pieds = sol and sol.Position + Vector3.new(0, 0.3, 0)
		if pieds and not workspace:Raycast(origine, pieds - origine, murs) then
			ou = pieds
		end
	end
	local voulue = (ou - origine).Unit
	local angle = math.acos(math.clamp(voulue:Dot(direction), -1, 1))
	return if angle < 1e-3 then direction else direction:Lerp(voulue, math.min(1, math.rad(5) / angle)).Unit
end

return TirAuto
