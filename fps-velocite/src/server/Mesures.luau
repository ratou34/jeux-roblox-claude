--!strict
-- 📊 OÙ LES NOUVEAUX JOUEURS S'ARRÊTENT : quelques étapes envoyées aux Analyses de Roblox
-- (create.roblox.com > le jeu > Analyses > Entonnoirs). On n'y met que l'étape et le mode joué, rien de personnel.
-- Seulement dans le jeu publié ; si le service ne répond pas, le jeu continue comme si de rien n'était.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Mesures = {}

Mesures.ETAPES = { "Arrive", "Voit le menu", "Choisit un mode", "Joue sa première manche", "Finit son premier duel", "Commence un deuxième duel", "Finit trois duels" }

local avancement: { [Player]: number } = {} -- seulement ceux dont c'est la première visite
local duels: { [Player]: number } = {}
local arrive: { [Player]: number } = {} -- quand (os.clock) ; effacé dès que son écran de chargement est parti
local fini: { [Player]: number } = {} -- quand il a fini son premier duel (effacé quand le deuxième commence)
local auMenu: { [Player]: boolean } = {} -- … et il a choisi MENU ensuite
local manches: { [Player]: number } = {} -- commencées dans le duel en cours (nil : pas en duel)

local function envoyer(f: () -> ())
	if not RunService:IsStudio() then
		task.spawn(function()
			pcall(f)
		end)
	end
end

-- Un tout nouveau joueur (aucune sauvegarde)
function Mesures.nouveau(joueur: Player)
	avancement[joueur] = 0
	arrive[joueur] = os.clock()
	Mesures.etape(joueur, 1)
end

function Mesures.etape(joueur: Player, n: number)
	local avant = avancement[joueur]
	if avant and n > avant then
		avancement[joueur] = n
		envoyer(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(joueur, n, Mesures.ETAPES[n])
		end)
	end
end

-- Un chiffre de plus sur les nouveaux joueurs (Analyses > Explorer > événements personnalisés)
local function noter(joueur: Player, nom: string, valeur: number)
	if avancement[joueur] then
		envoyer(function()
			AnalyticsService:LogCustomEvent(joueur, nom, valeur)
		end)
	end
end

-- Un chiffre sur n'importe quel joueur (il revient, la forge…)
function Mesures.compter(joueur: Player, nom: string, valeur: number)
	envoyer(function()
		AnalyticsService:LogCustomEvent(joueur, nom, valeur)
	end)
end

-- Son tout premier choix : un duel (et lequel), la grande arène, l'entraînement ? (l'étape 3 de l'entonnoir les mélange)
local choisi: { [Player]: boolean } = {}
function Mesures.choix(joueur: Player, quoi: string)
	Mesures.etape(joueur, 3)
	if avancement[joueur] and not choisi[joueur] then
		choisi[joueur] = true
		noter(joueur, `Premier choix : {quoi}`, 1)
	end
end

-- Pendant son tout premier duel : a-t-il bougé, tiré, touché ? (0 ou 1 ; sépare ceux qui ne sont pas là de ceux pour qui c'est trop dur)
function Mesures.premierDuel(joueur: Player, bouge: boolean, tire: boolean, touche: boolean)
	if (duels[joueur] or 0) == 0 then
		noter(joueur, "Premier duel : bouge", if bouge then 1 else 0)
		noter(joueur, "Premier duel : tire", if tire then 1 else 0)
		noter(joueur, "Premier duel : touche", if touche then 1 else 0)
	end
end

-- Son écran de chargement est parti : il voit vraiment le menu
function Mesures.charge(joueur: Player)
	local debut = arrive[joueur]
	if debut then
		arrive[joueur] = nil
		noter(joueur, "Chargement en secondes", math.floor(os.clock() - debut + 0.5))
		Mesures.etape(joueur, 2)
	end
end

function Mesures.manche(joueur: Player)
	manches[joueur] = (manches[joueur] or 0) + 1
	fini[joueur] = nil
	Mesures.etape(joueur, if (duels[joueur] or 0) >= 1 then 6 else 4)
end

function Mesures.duelFini(joueur: Player, mode: string, victoire: boolean)
	local n = (duels[joueur] or 0) + 1
	duels[joueur] = n
	manches[joueur] = nil
	if n == 1 then
		fini[joueur] = os.clock()
	end
	Mesures.etape(joueur, if n >= 3 then 7 else 5)
	if n >= 2 and n <= 8 then -- (l'entonnoir s'arrête à trois et ne montre pas qui part entre deux)
		noter(joueur, `Première visite : {n} duels finis`, 1)
	end
	envoyer(function()
		AnalyticsService:LogCustomEvent(joueur, `Duel fini {mode}`, if victoire then 1 else 0)
	end)
end

-- Après son premier duel, il a choisi MENU au lieu du duel suivant
function Mesures.menu(joueur: Player)
	if fini[joueur] and not auMenu[joueur] then
		auMenu[joueur] = true
		noter(joueur, "Après le premier duel : MENU", 1)
	end
end

-- Il quitte un duel avant la fin (par le menu, ou en fermant le jeu) : à quelle manche ?
function Mesures.abandon(joueur: Player)
	local n = manches[joueur]
	if n then
		manches[joueur] = nil
		noter(joueur, if (duels[joueur] or 0) == 0 then "Quitte son premier duel" else "Quitte un duel suivant", n)
	end
end

-- Des Éclats dépensés
function Mesures.depense(joueur: Player, prix: number, reste: number, quoi: string)
	envoyer(function()
		AnalyticsService:LogEconomyEvent(joueur, Enum.AnalyticsEconomyFlowType.Sink, "Eclats", prix, reste, "Shop", quoi)
	end)
end

Players.PlayerRemoving:Connect(function(joueur: Player)
	local debut = arrive[joueur]
	if debut then
		noter(joueur, "Part pendant le chargement", math.floor(os.clock() - debut + 0.5))
	end
	Mesures.abandon(joueur)
	local depuis = fini[joueur]
	if depuis then
		-- (la valeur : combien de secondes après la fin de son premier duel)
		noter(joueur, if auMenu[joueur] then "Part après un duel : menu" else "Part après un duel : écran de fin", math.floor(os.clock() - depuis + 0.5))
	end
	fini[joueur], auMenu[joueur] = nil, nil
	avancement[joueur], duels[joueur], arrive[joueur], manches[joueur], choisi[joueur] = nil, nil, nil, nil, nil
end)

return Mesures
