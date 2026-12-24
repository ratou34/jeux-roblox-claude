--!strict
-- 💌 INVITER UN AMI : la fenêtre de Roblox où l'on choisit à qui envoyer l'invitation.
-- Roblox décide si le joueur a le droit d'inviter (âge, réglages du compte) : sinon, le bouton n'existe pas.

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local joueur = Players.LocalPlayer
local Invitation = { possible = false }

local ecouteurs: { () -> () } = {}
function Invitation.surChangement(f: () -> ())
	table.insert(ecouteurs, f)
	if Invitation.possible then
		f()
	end
end

function Invitation.ouvrir()
	pcall(function()
		SocialService:PromptGameInvite(joueur)
	end)
end

function Invitation.estAmi(autre: Player): boolean
	local ok, oui = pcall(function(): boolean
		return joueur:IsFriendsWithAsync(autre.UserId)
	end)
	return ok and oui
end

task.spawn(function()
	for essai = 1, 3 do
		local ok, oui = pcall(function(): boolean
			return SocialService:CanSendGameInviteAsync(joueur)
		end)
		if ok then
			Invitation.possible = oui
			break
		end
		task.wait(5 * essai)
	end
	if Invitation.possible then
		for _, f in ecouteurs do
			task.spawn(f)
		end
	end
end)

return Invitation
