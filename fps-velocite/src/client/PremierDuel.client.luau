--!strict
-- 🚀 LE PREMIER DUEL : un tout nouveau joueur ne sait pas où cliquer. Dès que le chargement est fini, on lui propose
-- son premier duel, contre un bot facile, qui part tout seul après quelques secondes. Il peut aussi rester au menu.
-- Au doigt, il choisit aussi son tir : à la main (au départ) ou automatique.
-- Une seule fois : dès qu'il a joué (ou choisi le menu), on ne le lui propose plus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Reseau)
local Sons = require(ReplicatedStorage.Shared.Sons)
local DuelLocal = require(script.Parent.DuelLocal)
local Etat = require(script.Parent.Etat)
local Entrees = require(script.Parent.Entrees)
local Manette = require(script.Parent.Manette)
local ProfilLocal = require(script.Parent.ProfilLocal)
local Reglages = require(script.Parent.Reglages)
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

local debut = 0 -- le départ du compte à rebours

-- au doigt : comment tirer ? (le bouton AUTO, en jeu, change la même chose)
local TIRS = { { auto = false, nom = "À LA MAIN", texte = "Tu appuies sur TIR" }, { auto = true, nom = "AUTOMATIQUE", texte = "Vise, l'arme tire toute seule" } }
local blocTir = UI.boite({ Size = UDim2.new(1, -80, 0, 118), Position = UDim2.fromOffset(40, 180), Visible = false }, carte)
UI.texte({ Size = UDim2.new(1, 0, 0, 26), Text = "Ton tir", TextSize = 20, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, blocTir)
local choixTir: { { fond: TextButton, contour: UIStroke, auto: boolean } } = {}
local function majTir()
	for _, c in choixTir do
		local oui = c.auto == Reglages.valeurs.tirAuto
		c.fond.BackgroundColor3 = if oui then UI.CLAIR else UI.FOND
		c.contour.Color, c.contour.Transparency = if oui then UI.ACCENT else UI.BLANC, if oui then 0 else 0.8
	end
end
for i, tir in TIRS do
	local fond = UI.creer("TextButton", { Name = "Tir" .. i, Size = UDim2.new(0.5, -8, 0, 82), Position = UDim2.new((i - 1) * 0.5, (i - 1) * 8, 0, 32), Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, blocTir) :: TextButton
	UI.arrondi(fond)
	UI.texte({ Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 13), Text = tir.nom, TextSize = 24, TextXAlignment = CENTRE }, fond)
	UI.texte({ Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 45), Text = tir.texte, Font = UI.TEXTE, TextSize = 17, TextColor3 = UI.GRIS, TextXAlignment = CENTRE }, fond)
	choixTir[i] = { fond = fond, contour = UI.contour(fond, UI.BLANC, 0.8, 3), auto = tir.auto }
	fond.Activated:Connect(function()
		Sons.jouer("menu_clic", { groupe = "Interface" })
		Reglages.changer("tirAuto", tir.auto)
		majTir()
		debut = os.clock() -- (il est en train de lire : on lui rend tout son temps)
	end)
end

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
local menu = UI.bouton("VOIR LE MENU", UDim2.fromOffset(224, 72), UDim2.fromOffset(356, 248), carte, { taille = 21, clic = fermer })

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

-- avec le choix du tir, la carte est plus haute
local function placer()
	local doigt = Entrees.genre() == "Tactile"
	local plus = if doigt then 124 else 0
	carte.Size = UDim2.fromOffset(620, 356 + plus)
	blocTir.Visible = doigt
	compte.Position, jauge.fond.Position = UDim2.fromOffset(0, 180 + plus), UDim2.fromOffset(40, 216 + plus)
	jouer.objet.Position, menu.objet.Position = UDim2.fromOffset(40, 248 + plus), UDim2.fromOffset(356, 248 + plus)
	majTir()
end

local function proposer()
	if not nouveau() or occupe() then
		return
	end
	placer()
	gui.Enabled = true
	Sons.jouer("serie", { groupe = "Interface", volume = 0.6 })
	debut = os.clock()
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
