--!strict
-- 📣 DEUX PETITES ANNONCES : le début de l'heure dorée, et le nom des VIP en or dans la discussion

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Economie = require(ReplicatedStorage.Shared.Economie)
local Nouveautes = require(script.Parent.Nouveautes)
local UI = require(script.Parent.UI)

local joueur = Players.LocalPlayer

pcall(function()
	TextChatService.OnIncomingMessage = function(m: TextChatMessage): TextChatMessageProperties?
		local source = m.TextSource
		local auteur = if source then Players:GetPlayerByUserId(source.UserId) else nil
		if not auteur or not auteur:GetAttribute("VIP") then
			return nil
		end
		local p = Instance.new("TextChatMessageProperties")
		p.PrefixText = `<font color="#E8BC5C">[VIP]</font> {m.PrefixText}`
		return p
	end
end)

task.spawn(function()
	local avant = false
	while true do
		local maintenant, reste = Economie.heureDoree(os.time())
		-- (on attend que son écran de chargement soit parti)
		if joueur:GetAttribute("Charge") == true then
			if maintenant and not avant and reste > 120 then
				Nouveautes.dire("eclair", "HEURE DORÉE", `Éclats et points du pass ×{Economie.HEURE_DOREE} pendant {math.ceil(reste / 60)} min`, UI.JAUNE)
			end
			avant = maintenant
		end
		task.wait(5)
	end
end)
