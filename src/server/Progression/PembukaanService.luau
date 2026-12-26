--!strict
-- PembukaanService: who still has to see the opening film (Config/Pembukaan). The client plays it; the save remembers that it was
-- seen or skipped (story.flags, a table that was in every save already). Nothing in the game waits for it.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Film = require(Shared.Config.Pembukaan)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)

local PembukaanService = {}

function PembukaanService.seen(player: Player): boolean
	local data = PlayerData.get(player)
	if not data or player:GetAttribute(Film.ATTRIBUTE) ~= true then
		return false
	end
	if type(data.story) ~= "table" then
		data.story = { chapter = 0, flags = {} }
	end
	if type(data.story.flags) ~= "table" then
		data.story.flags = {}
	end
	data.story.flags[Film.FLAG] = true
	player:SetAttribute(Film.ATTRIBUTE, nil)
	return true
end

function PembukaanService.start()
	PlayerData.onLoaded(function(player, data)
		if Film.due(data) then
			player:SetAttribute(Film.ATTRIBUTE, true)
		end
	end)
	Remotes.Pembukaan_Done.OnServerEvent:Connect(function(player)
		if RateLimit.allow(player, "Pembukaan_Done", 1) then
			PembukaanService.seen(player)
		end
	end)
end

return PembukaanService
