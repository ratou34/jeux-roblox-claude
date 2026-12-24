--!strict
-- 📳 LES VIBRATIONS DE LA MANETTE : au tir, quand on est touché, à l'élimination, au dash.
-- Seulement si on joue à la manette, et si le réglage « Vibrations » est allumé.

local HapticService = game:GetService("HapticService")
local RunService = game:GetService("RunService")

local Entrees = require(script.Parent.Entrees)
local Reglages = require(script.Parent.Reglages)

local Vibrations = {}

local MANETTE = Enum.UserInputType.Gamepad1
type Choc = { lourd: number, leger: number, fin: number, senti: boolean }
local chocs: { Choc } = {}
local connexion: RBXScriptConnection? = nil

local function regler(lourd: number, leger: number)
	pcall(function() -- (une manette peut ne pas savoir vibrer)
		HapticService:SetMotor(MANETTE, Enum.VibrationMotor.Large, lourd)
		HapticService:SetMotor(MANETTE, Enum.VibrationMotor.Small, leger)
	end)
end

-- `lourd` : le gros moteur, grave ; `leger` : le petit, nerveux (0 à 1)
function Vibrations.choc(lourd: number, leger: number, duree: number)
	if Entrees.genre() ~= "Manette" or not Reglages.valeurs.vibrations then
		return
	end
	table.insert(chocs, { lourd = math.clamp(lourd, 0, 1), leger = math.clamp(leger, 0, 1), fin = os.clock() + duree, senti = false })
	if connexion then
		return
	end
	connexion = RunService.Heartbeat:Connect(function()
		local t = os.clock()
		local fort = 0
		local vif = 0
		for i = #chocs, 1, -1 do
			local c = chocs[i]
			if t >= c.fin and c.senti then -- (toujours au moins une image, même si elle dure longtemps)
				table.remove(chocs, i)
			else -- plusieurs chocs à la fois : le plus fort l'emporte
				fort = math.max(fort, c.lourd)
				vif = math.max(vif, c.leger)
				c.senti = true
			end
		end
		regler(fort, vif)
		local c = connexion
		if #chocs == 0 and c then
			c:Disconnect()
			connexion = nil
		end
	end)
end

return Vibrations
