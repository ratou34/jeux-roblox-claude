--!strict
-- 🎮 AVEC QUOI JOUE-T-ON ? Clavier, Manette ou Tactile : ça peut changer pendant la partie.
-- Sert à afficher les bons boutons partout (HUD, aide, tutoriel) et les commandes tactiles.

local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UI)

export type Genre = "Clavier" | "Manette" | "Tactile"

local Entrees = {}

local genre: Genre = "Clavier"
local ecouteurs: { (Genre) -> () } = {}

local function deviner(): Genre
	local ok, prefere = pcall(function()
		return (UserInputService :: any).PreferredInput.Name
	end)
	if ok then
		if prefere == "Touch" then
			return "Tactile"
		elseif prefere == "Gamepad" then
			return "Manette"
		elseif prefere == "KeyboardAndMouse" then
			return "Clavier"
		end
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Tactile"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Manette"
	end
	return "Clavier"
end

local function changer(g: Genre)
	if g ~= genre then
		genre = g
		for _, f in ecouteurs do
			task.spawn(f, g)
		end
	end
end

function Entrees.genre(): Genre
	return genre
end

function Entrees.surChangement(f: (Genre) -> ())
	table.insert(ecouteurs, f)
end

-- Le bouton de chaque action, tel que le joueur le voit
local MANETTE: { [string]: string } = {
	courir = "Stick gauche", regarder = "Stick droit", saut = "A", glisser = "B", dash = "X", grappin = "Y",
	tirer = "RT", viser = "LT", recharger = "Croix gauche", armes = "LB / RB", scores = "Select", menu = "Start", signaler = "Stick droit (appui)",
}
local TACTILE: { [string]: string } = {
	courir = "Pouce gauche", regarder = "Pouce droit", saut = "SAUT", glisser = "GLISSE", dash = "DASH", grappin = "GRAPPIN",
	tirer = "TIR", viser = "VISER", recharger = "RECHARGE", armes = "ARMES", scores = "SCORES", menu = "MENU", signaler = "MONTRER", auto = "AUTO",
}
-- Au doigt, les boutons montrent une icône : la même, pour l'écrire à côté de leur nom
local ICONES: { [string]: string } = {
	saut = "air", glisser = "glisse", dash = "dash", grappin = "grappin", tirer = "tir", viser = "arsenal", recharger = "recharge", armes = "Pulsar", scores = "scores", menu = "menu", signaler = "arsenal", auto = "tir",
}
function Entrees.icone(action: string): string?
	return if genre == "Tactile" then ICONES[action] else nil
end

function Entrees.touche(action: string): string
	if genre == "Manette" then
		return MANETTE[action] or action
	elseif genre == "Tactile" then
		return TACTILE[action] or action
	end
	local K = Enum.KeyCode
	local T = UI.touche
	if action == "courir" then
		return T(K.W) .. T(K.A) .. T(K.S) .. T(K.D)
	elseif action == "regarder" then
		return "Souris"
	elseif action == "saut" then
		return "Espace"
	elseif action == "glisser" then
		return T(K.C)
	elseif action == "dash" then
		return T(K.Q)
	elseif action == "grappin" then
		return T(K.E)
	elseif action == "tirer" then
		return "Clic gauche"
	elseif action == "viser" then
		return "Clic droit"
	elseif action == "recharger" then
		return T(K.R)
	elseif action == "armes" then
		return "1 2 3 4"
	elseif action == "signaler" then
		return T(K.F)
	elseif action == "scores" then
		return "Tab"
	elseif action == "menu" then
		return "M"
	end
	return action
end

genre = deviner()
pcall(function()
	(UserInputService :: any):GetPropertyChangedSignal("PreferredInput"):Connect(function()
		changer(deviner())
	end)
end)
-- secours si PreferredInput n'existe pas : la dernière chose utilisée
UserInputService.LastInputTypeChanged:Connect(function(e: Enum.UserInputType)
	if e == Enum.UserInputType.Touch then
		changer("Tactile")
	elseif string.sub(e.Name, 1, 7) == "Gamepad" then
		changer("Manette")
	elseif e == Enum.UserInputType.Keyboard or e == Enum.UserInputType.MouseButton1 then
		changer("Clavier")
	end
end)

return Entrees
