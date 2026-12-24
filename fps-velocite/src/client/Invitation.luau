--!strict
-- 💌 INVITER UN AMI : la fenêtre de Roblox où l'on choisit à qui envoyer l'invitation.
-- Et, une seule fois, la fenêtre de Roblox pour mettre le jeu en favori.
-- Roblox décide si le joueur a le droit d'inviter (âge, réglages du compte) : sinon, le bouton n'existe pas.

local AvatarEditorService = game:GetService("AvatarEditorService")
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

-- À sa 3e victoire en duel, de retour au menu : jamais avant, jamais deux fois
local avant: number? = nil -- ses victoires quand il est arrivé (il en avait déjà 3 : on lui a déjà proposé)
function Invitation.favori(victoires: number)
	avant = avant or victoires
	if (avant :: number) >= 3 or victoires < 3 or game.PlaceId == 0 then
		return
	end
	avant = victoires
	task.delay(1.5, function()
		pcall(function()
			AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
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
