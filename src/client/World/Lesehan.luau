--!strict
-- Lesehan: whoever sits on a floor seat (Shared/Duduk) sits cross-legged. Roblox's sitting pose is for a chair, and on a
-- mat it would push the shins through the floor. Only the look on this client; R6 bodies keep their straight legs.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Duduk = require(Shared.Duduk)

local Lesehan = {}

-- joint = { the part it belongs to, its pose }: thighs forward and out, shins folded back in across each other
local POSE: { [string]: { part: string, turn: CFrame } } = {
	LeftHip = { part = "LeftUpperLeg", turn = CFrame.Angles(0, math.rad(52), 0) * CFrame.Angles(math.rad(86), 0, 0) },
	RightHip = { part = "RightUpperLeg", turn = CFrame.Angles(0, math.rad(-52), 0) * CFrame.Angles(math.rad(94), 0, 0) },
	LeftKnee = { part = "LeftLowerLeg", turn = CFrame.Angles(0, 0, math.rad(125)) },
	RightKnee = { part = "RightLowerLeg", turn = CFrame.Angles(0, 0, math.rad(-125)) },
}

function Lesehan.start()
	-- Stepped runs after the animations have set the joints, so this has the last word
	RunService.Stepped:Connect(function()
		for _, seat in CollectionService:GetTagged(Duduk.TAG) do
			local humanoid = (seat :: Seat).Occupant
			local character = humanoid and humanoid.Parent
			if character then
				for name, pose in POSE do
					local part = character:FindFirstChild(pose.part)
					local joint = part and part:FindFirstChild(name)
					if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
						(joint :: any).Transform = pose.turn
					end
				end
			end
		end
	end)
end

return Lesehan
