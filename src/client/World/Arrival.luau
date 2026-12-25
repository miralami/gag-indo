--!strict
-- Arrival: who joins in the lobby looks at it. The server turns the character round (server World/LobbyArrival), but the
-- camera may have settled behind it before that and would then show the gate, so it is turned here, once a visit.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Nongkrong = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Nongkrong)

local Arrival = {}

local BEHIND, ABOVE = 12, 4

local function look(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local spot = Nongkrong.ARRIVAL
	local deadline = os.clock() + 5
	while root and root:IsA("BasePart") and os.clock() < deadline do
		local at = root.Position
		if math.abs(at.X - spot.x) < 12 and math.abs(at.Z - spot.z) < 12 then
			local camera = Workspace.CurrentCamera
			local ahead = Vector3.new(Nongkrong.LOOK.x - at.X, 0, Nongkrong.LOOK.z - at.Z).Unit
			if camera and camera.CameraType == Enum.CameraType.Custom then
				local head = at + Vector3.new(0, 1.5, 0)
				camera.CFrame = CFrame.lookAt(head - ahead * BEHIND + Vector3.new(0, ABOVE, 0), head)
			end
			return
		end
		RunService.RenderStepped:Wait()
	end
end

function Arrival.mount()
	local player = Players.LocalPlayer
	task.spawn(function()
		if not player:GetAttribute(Nongkrong.ARRIVED) then
			player:GetAttributeChangedSignal(Nongkrong.ARRIVED):Wait()
		end
		look(player)
	end)
end

return Arrival
