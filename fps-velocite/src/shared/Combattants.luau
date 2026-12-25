--!strict
-- 🤺 LES COMBATTANTS : les joueurs et les bots, vus de la même façon.
-- Un bot est un petit dossier dans ReplicatedStorage.Bots (attributs « Nom », « Skin_… », ses scores
-- dans « leaderstats », et une valeur « Personnage » qui montre son corps dans l'arène).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combattants = {}

export type Combattant = Instance

function Combattants.dossierBots(): Instance?
	return ReplicatedStorage:FindFirstChild("Bots")
end

function Combattants.bots(): { Combattant }
	local dossier = Combattants.dossierBots()
	return if dossier then dossier:GetChildren() else {}
end

function Combattants.tous(): { Combattant }
	local liste: { Combattant } = {}
	for _, j in Players:GetPlayers() do
		table.insert(liste, j)
	end
	for _, b in Combattants.bots() do
		table.insert(liste, b)
	end
	return liste
end

function Combattants.estBot(c: Combattant): boolean
	return not c:IsA("Player")
end

function Combattants.personnage(c: Combattant?): Model?
	if not c then
		return nil
	elseif c:IsA("Player") then
		return c.Character
	end
	local valeur = c:FindFirstChild("Personnage")
	return if valeur and valeur:IsA("ObjectValue") then valeur.Value :: Model? else nil
end

function Combattants.duPersonnage(perso: Instance): Combattant?
	local joueur = Players:GetPlayerFromCharacter(perso :: Model)
	if joueur then
		return joueur
	end
	local id = perso:GetAttribute("Bot")
	local dossier = Combattants.dossierBots()
	return if typeof(id) == "string" and dossier then dossier:FindFirstChild(id) else nil
end

function Combattants.nom(c: Combattant): string
	if c:IsA("Player") then
		return c.DisplayName
	end
	return tostring(c:GetAttribute("Nom") or c.Name)
end

function Combattants.valeur(c: Combattant, nom: string): IntValue?
	local dossier = c:FindFirstChild("leaderstats")
	return dossier and dossier:FindFirstChild(nom) :: IntValue?
end

function Combattants.score(c: Combattant, nom: string): number
	local v = Combattants.valeur(c, nom)
	return if v then v.Value else 0
end

-- Ce qui fait gagner la partie : les éliminations, ou les points du mode Surtension
function Combattants.points(c: Combattant): number
	if ReplicatedStorage:GetAttribute("Mode") == "Surtension" then
		return (c:GetAttribute("Points") :: number?) or 0
	end
	return Combattants.score(c, "Élims")
end

-- Où joue-t-il ? "" = la grande arène, "Entrainement", ou le nom de son duel (« Duel_3 »).
-- Tout ce qui se passe dans un monde (tirs, dégâts, scores) reste dans ce monde.
function Combattants.monde(c: Combattant): string
	local duel = c:GetAttribute("Duel")
	if typeof(duel) == "string" then
		return duel
	end
	return if c:GetAttribute("Entrainement") then "Entrainement" else ""
end

-- Le monde qu'il a sous les yeux : le sien, ou depuis le menu, le duel d'un autre qu'il regarde (« Regarde »)
function Combattants.vu(c: Combattant): string
	local regarde = c:GetAttribute("Regarde")
	return if typeof(regarde) == "string" and c:GetAttribute("Duel") == nil then regarde else Combattants.monde(c)
end

-- Tous ceux qui jouent dans le même monde que lui (lui compris)
function Combattants.autour(c: Combattant): { Combattant }
	return Combattants.dans(Combattants.monde(c))
end

function Combattants.dans(monde: string): { Combattant }
	local liste: { Combattant } = {}
	for _, autre in Combattants.tous() do
		if Combattants.monde(autre) == monde then
			table.insert(liste, autre)
		end
	end
	return liste
end

-- Coéquipiers d'un duel
function Combattants.allies(a: Combattant, b: Combattant): boolean
	local duel, equipe = a:GetAttribute("Duel"), a:GetAttribute("Equipe")
	return duel ~= nil and duel == b:GetAttribute("Duel") and equipe ~= nil and equipe == b:GetAttribute("Equipe")
end

-- Du meilleur au moins bon (dans la grande arène si on ne précise pas)
function Combattants.classement(monde: string?): { Combattant }
	local liste: { Combattant } = {}
	for _, c in Combattants.tous() do
		-- celui qui s'entraîne garde sa place dans la partie
		if c:GetAttribute("Duel") == (if monde and monde ~= "" then monde else nil) then
			table.insert(liste, c)
		end
	end
	table.sort(liste, function(a, b)
		local pa, pb = Combattants.points(a), Combattants.points(b)
		if pa ~= pb then
			return pa > pb
		end
		local ea, eb = Combattants.score(a, "Élims"), Combattants.score(b, "Élims")
		if ea ~= eb then
			return ea > eb
		end
		local ma, mb = Combattants.score(a, "Morts"), Combattants.score(b, "Morts")
		if ma ~= mb then
			return ma < mb
		end
		return Combattants.nom(a) < Combattants.nom(b)
	end)
	return liste
end

return Combattants
