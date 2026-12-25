--!strict
-- Ayunan: the lobby's swings. The seat model hangs from its pivot; each client turns it by the server's clock, so everybody sees the
-- same swing. Whoever sits in it (server World/DudukService) goes with it. Only looks: the server's copy never moves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Pose = require(ReplicatedStorage:WaitForChild("Shared").World.Pose)

local Ayunan = {}

local NAME = "ayunan_papan"
local SEEN_WITHIN = 200
local SETTLE = 0.7 -- how fast a swing gets going or comes to rest

type Swing = { model: Model, rest: CFrame, taken: number, seat: Seat? }

function Ayunan.start()
	task.spawn(function()
		local map = Workspace:WaitForChild("JuraganMap", 30)
		local lobby = map and map:WaitForChild("Lobby", 30)
		if not lobby then
			return
		end
		local swings: { Swing } = {}
		for _, model in lobby:GetChildren() do
			if model:IsA("Model") and model.Name == NAME then
				table.insert(swings, {
					model = model,
					rest = model:GetPivot(),
					taken = if model:GetAttribute("Terisi") then 1 else 0,
					seat = nil,
				})
			end
		end
		RunService.PreSimulation:Connect(function(dt)
			local camera = Workspace.CurrentCamera
			local eye = if camera then camera.CFrame.Position else Vector3.zero
			local now = Workspace:GetServerTimeNow() % 86400
			for _, swing in swings do
				local at = swing.rest.Position
				if (at - eye).Magnitude > SEEN_WITHIN then
					continue
				end
				local seat = swing.seat or swing.model:FindFirstChildWhichIsA("Seat") :: Seat?
				swing.seat = seat
				local busy = swing.model:GetAttribute("Terisi") ~= nil or (seat ~= nil and seat.Occupant ~= nil)
				swing.taken += ((if busy then 1 else 0) - swing.taken) * math.min(1, dt * SETTLE)
				swing.model:PivotTo(swing.rest * CFrame.Angles(Pose.swing(at.X, at.Z, now, swing.taken), 0, 0))
			end
		end)
	end)
end

return Ayunan
