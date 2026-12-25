--!strict
-- 🚀 LE PREMIER DUEL : un tout nouveau joueur ne sait pas où cliquer. Dès que le chargement est fini, on lui propose
-- son premier duel, contre un bot facile, qui part tout seul après quelques secondes. Il peut aussi rester au menu.
-- Une seule fois : dès qu'il a joué (ou choisi le menu), on ne le lui propose plus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local DuelLocal = require(script.Parent.DuelLocal)
local Etat = require(script.Parent.Etat)
local Manette = require(script.Parent.Manette)
local ProfilLocal = require(script.Parent.ProfilLocal)
local UI = require(script.Parent.UI)

local DUREE = 6 -- secondes avant le départ

local joueur = Players.LocalPlayer
local CENTRE = Enum.TextXAlignment.Center

local gui, racine = UI.ecran("PremierDuel", 17)
gui.Enabled = false
UI.cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.FOND, BackgroundTransparency = 0.25, Active = true }, racine)
local carte = UI.panneau({ Size = UDim2.fromOffset(620, 356), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0 }, racine)
UI.texte({ Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, 34), Text = "TON PREMIER DUEL", Font = UI.TITRE, TextSize = 58, TextXAlignment = CENTRE }, carte)
UI.texte({ Size = UDim2.new(1, -80, 0, 60), Position = UDim2.fromOffset(40, 106), Text = "Un 1V1 contre un bot facile. Les touches s'affichent pendant le combat.", Font = UI.TEXTE, TextSize = 21, TextColor3 = UI.GRIS, TextWrapped = true, TextXAlignment = CENTRE }, carte)
local compte = UI.texte({ Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 180), TextSize = 22, TextXAlignment = CENTRE }, carte)
local jauge = UI.jauge(UDim2.new(1, -80, 0, 6), UDim2.fromOffset(40, 216), carte, UI.ACCENT)

local function fermer()
	gui.Enabled = false
end
local function partir()
	if gui.Enabled then
		fermer()
		DuelLocal.premier()
	end
end
local jouer = UI.bouton("JOUER", UDim2.fromOffset(300, 72), UDim2.fromOffset(40, 248), carte, { plein = true, couleur = UI.ACCENT, taille = 32, icone = "jouer", clic = partir })
UI.bouton("VOIR LE MENU", UDim2.fromOffset(224, 72), UDim2.fromOffset(356, 248), carte, { taille = 21, clic = fermer })

Manette.ecran(17, function()
	return gui.Enabled
end, function()
	return racine
end, function()
	return jouer.objet
end)

-- Jamais joué, et son profil est bien le sien (si la sauvegarde ne répond pas, un habitué aurait l'air nouveau)
local function nouveau(): boolean
	local d = ProfilLocal.donnees
	return ProfilLocal.recu and d.sauvegarde and (d.stats.duels or 0) == 0 and (d.stats.elims or 0) == 0
end
local function occupe(): boolean
	return DuelLocal.enDuel() or DuelLocal.recherche ~= nil or Etat.entrainement ~= nil or not Etat.menuPrincipal
end

local function proposer()
	if not nouveau() or occupe() then
		return
	end
	gui.Enabled = true
	Sons.jouer("serie", { groupe = "Interface", volume = 0.6 })
	local debut = os.clock()
	while gui.Enabled do
		local reste = DUREE - (os.clock() - debut)
		if occupe() then
			fermer() -- (un défi accepté, par exemple)
		elseif reste <= 0 then
			partir()
		else
			compte.Text = `Départ dans {math.ceil(reste)}`
			jauge:regler(1 - reste / DUREE)
			task.wait(0.05)
		end
	end
end
local function pret()
	Remotes.Profil:FireServer("charge") -- (pour savoir combien de temps les nouveaux attendent : server/Mesures.luau)
	proposer()
end
if joueur:GetAttribute("Charge") == true then
	pret()
else
	joueur:GetAttributeChangedSignal("Charge"):Once(pret)
end
