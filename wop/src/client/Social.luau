--!strict
-- Позвать друга и купить: оба окна рисует сам Roblox.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local State = require("./State")

local Social = {}
function Social.can(): boolean
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
	end)
	return ok and can == true
end
function Social.invite()
	task.spawn(function()
		if Social.can() then
			local options = Instance.new("ExperienceInviteOptions")
			options.PromptMessage = State.tr("Позови друга: придумает слова смешнее твоих?")
			options.LaunchData = `duel={Players.LocalPlayer.UserId}` -- друг попадёт сразу в бой со мной
			pcall(function()
				SocialService:PromptGameInvite(Players.LocalPlayer, options)
			end)
		else
			State.told("say", State.tr("Roblox не даёт звать друзей с этого аккаунта"))
		end
	end)
end
return Social
