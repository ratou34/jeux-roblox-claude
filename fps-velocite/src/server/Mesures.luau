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

function Mesures.manche(joueur: Player)
	Mesures.etape(joueur, if (duels[joueur] or 0) >= 1 then 6 else 4)
end

function Mesures.duelFini(joueur: Player, mode: string, victoire: boolean)
	local n = (duels[joueur] or 0) + 1
	duels[joueur] = n
	Mesures.etape(joueur, if n >= 3 then 7 else 5)
	envoyer(function()
		AnalyticsService:LogCustomEvent(joueur, `Duel fini {mode}`, if victoire then 1 else 0)
	end)
end

-- Des Éclats dépensés
function Mesures.depense(joueur: Player, prix: number, reste: number, quoi: string)
	envoyer(function()
		AnalyticsService:LogEconomyEvent(joueur, Enum.AnalyticsEconomyFlowType.Sink, "Eclats", prix, reste, "Shop", quoi)
	end)
end

Players.PlayerRemoving:Connect(function(joueur: Player)
	avancement[joueur], duels[joueur] = nil, nil
end)

return Mesures
