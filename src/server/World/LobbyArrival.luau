--!strict
-- LobbyArrival: who joins again appears at the gate of the lobby (Shared/Nongkrong.ARRIVE). Apart from NongkrongService, so
-- that FarmService can ask it without a circle of requires.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Nongkrong = require(Shared.Nongkrong)

local LobbyArrival = {}

local arrived: { [Player]: boolean } = {}

-- Puts a player at the gate on their first character of this visit. False: they belong on their own land.
function LobbyArrival.arrive(player: Player): boolean
	local first = not arrived[player]
	arrived[player] = true
	local character = player.Character
	if not character or not Nongkrong.arrives(player:GetAttribute("TutorialStep"), first) then
		return false
	end
	local map = Workspace:FindFirstChild("JuraganMap")
	if not map or not map:FindFirstChild(Nongkrong.FOLDER) then
		return false
	end
	local spot, look = Nongkrong.ARRIVAL, Nongkrong.LOOK
	local at =
		Vector3.new(spot.x + (math.random() - 0.5) * 2 * spot.spread, 4.5, spot.z + (math.random() - 0.5) * spot.spread)
	pcall(function()
		player:RequestStreamAroundAsync(at, 5)
	end)
	if character.Parent then
		character:PivotTo(CFrame.lookAt(at, Vector3.new(look.x, at.Y, look.z)))
		player:SetAttribute(Nongkrong.ARRIVED, true) -- client World/Arrival turns the camera
	end
	return true
end

Players.PlayerRemoving:Connect(function(player)
	arrived[player] = nil
end)

return LobbyArrival
