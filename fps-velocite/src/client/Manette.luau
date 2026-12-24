--!strict
-- 🎮 LES MENUS À LA MANETTE : il faut toujours un bouton choisi, et jamais un bouton caché derrière un autre écran.
-- Chaque écran s'inscrit ici. Celui du dessus garde le choix ; quand il se ferme, on revient à celui d'en dessous.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Entrees = require(script.Parent.Entrees)

local Manette = {}

type Ecran = {
	ordre: number,
	ouvert: () -> boolean,
	racine: () -> Instance?,
	premier: (() -> GuiObject?)?,
}

local ATTENTE = 0.5 -- secondes : celui qui sautait encore (A) ne doit pas valider un écran qui vient d'arriver

local ecransJoueur = Players.LocalPlayer:WaitForChild("PlayerGui")
local ecrans: { Ecran } = {}
local partout: { Instance } = {}
local actuel: Ecran? = nil
local depuis = 0
local prochain = 0

-- Le bouton se voit-il vraiment ? (lui, tout ce qui le contient, et son écran)
local function visible(o: Instance): boolean
	local i: Instance? = o
	while i do
		if i:IsA("ScreenGui") then
			return i.Enabled
		elseif i:IsA("GuiObject") and not i.Visible then
			return false
		end
		i = i.Parent
	end
	return false
end

local function permis(o: Instance, racine: Instance): boolean
	if not visible(o) then
		return false
	end
	for _, p in partout do
		if o:IsDescendantOf(p) then
			return true
		end
	end
	return o:IsDescendantOf(racine)
end

-- `premier` : le bouton choisi en arrivant (sinon, le premier qui se voit dans `racine`)
function Manette.ecran(ordre: number, ouvert: () -> boolean, racine: () -> Instance?, premier: (() -> GuiObject?)?)
	table.insert(ecrans, { ordre = ordre, ouvert = ouvert, racine = racine, premier = premier })
	table.sort(ecrans, function(a: Ecran, b: Ecran)
		return a.ordre > b.ordre
	end)
end

-- Ce qui reste accessible par-dessus tous les écrans (les invitations)
function Manette.partout(racine: Instance)
	table.insert(partout, racine)
end

local function choisir(o: GuiObject?)
	GuiService.SelectedObject = o
end

RunService.Heartbeat:Connect(function()
	local t = os.clock()
	if t < prochain then
		return
	end
	prochain = t + 0.1
	local dessus: Ecran? = nil
	-- (l'écran de chargement choisit lui-même son bouton PASSER)
	if Entrees.genre() == "Manette" and not ecransJoueur:FindFirstChild("Chargement") then
		for _, e in ecrans do
			if e.ouvert() then
				dessus = e
				break
			end
		end
	end
	if dessus ~= actuel then
		actuel, depuis = dessus, t
		choisir(nil)
	end
	local racine = if dessus then dessus.racine() else nil
	if not dessus or not racine or t - depuis < ATTENTE then
		return
	end
	local choisi = GuiService.SelectedObject
	if choisi and permis(choisi, racine) then
		return
	end
	local premier = if dessus.premier then dessus.premier() else nil
	if premier and visible(premier) then
		choisir(premier)
		return
	end
	for _, o in racine:GetDescendants() do
		if o:IsA("GuiButton") and o.Selectable and visible(o) then
			choisir(o)
			return
		end
	end
	choisir(nil)
end)

return Manette
