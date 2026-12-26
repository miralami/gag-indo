--!strict
-- PoseBody: a villager held in a pose of Shared/World/Pose. Every part is anchored and put in place from the rig's own joints, so the
-- figure costs nothing while it holds still, and a move is one call for the whole body.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Pose = require(ReplicatedStorage:WaitForChild("Shared").World.Pose)

local PoseBody = {}

type Joint = { name: string, from: BasePart, to: BasePart, before: CFrame, after: CFrame }
export type Body = {
	model: Model,
	pose: string,
	joints: { Joint }, -- from the hips outwards
	hips: BasePart,
	lift: number, -- hips over the seat or the ground
	parts: { BasePart },
	seed: number,
}

local function follow(body: Body, base: CFrame, time: number): { CFrame }
	local turns = Pose.turns(body.pose, time)
	local at: { [BasePart]: CFrame } = { [body.hips] = base }
	for _, joint in body.joints do
		local turned = turns[joint.name]
		local from = at[joint.from] * joint.before
		at[joint.to] = (if turned then from * turned else from) * joint.after
	end
	local frames = table.create(#body.parts)
	for i, part in body.parts do
		frames[i] = at[part]
	end
	return frames
end

function PoseBody.new(model: Model, pose: string, seed: number): Body?
	local hips = model:FindFirstChild("LowerTorso")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hips or not hips:IsA("BasePart") or not Pose.parse(pose) then
		return nil
	end
	local body: Body = { model = model, pose = pose, joints = {}, hips = hips, lift = 0, parts = { hips }, seed = seed }
	local waiting: { Joint } = {}
	for _, thing in model:GetDescendants() do
		if thing:IsA("AnimationConstraint") and thing.Name ~= "Root" then
			local a, b = thing.Attachment0, thing.Attachment1
			if a and b and a.Parent and b.Parent then
				table.insert(waiting, {
					name = thing.Name,
					from = a.Parent :: BasePart,
					to = b.Parent :: BasePart,
					before = a.CFrame,
					after = b.CFrame:Inverse(),
				})
			end
		elseif thing:IsA("Motor6D") and thing.Name ~= "Root" and thing.Part0 and thing.Part1 then -- a player's own body
			table.insert(waiting, {
				name = thing.Name,
				from = thing.Part0 :: BasePart,
				to = thing.Part1 :: BasePart,
				before = thing.C0,
				after = thing.C1:Inverse(),
			})
		elseif thing:IsA("Accessory") then
			local handle, head = thing:FindFirstChild("Handle"), model:FindFirstChild("Head")
			local weld = handle and handle:FindFirstChildWhichIsA("Weld")
			local holds = weld and weld.Part1 -- the limb it is worn on; the head when nothing says so
			local on = if holds and holds ~= handle and holds:IsDescendantOf(model) then holds else head
			if handle and handle:IsA("BasePart") and on and on:IsA("BasePart") then
				table.insert(waiting, {
					name = "Handle",
					from = on,
					to = handle,
					before = on.CFrame:ToObjectSpace(handle.CFrame),
					after = CFrame.new(),
				})
			end
		end
	end
	local known: { [Instance]: boolean } = { [hips] = true }
	local found = true
	while found do
		found = false
		for i = #waiting, 1, -1 do
			local joint = waiting[i]
			if known[joint.from] then
				known[joint.to], found = true, true
				table.insert(body.joints, joint)
				table.insert(body.parts, joint.to)
				table.remove(waiting, i)
			end
		end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		end
	end
	if root and root:IsA("BasePart") then
		root.CFrame = hips.CFrame
	end
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = false
	end
	-- sitting: the thighs rest on the seat; standing: the soles on the ground
	local names = if Pose.sits(pose)
		then { LeftUpperLeg = true, RightUpperLeg = true }
		else { LeftFoot = true, RightFoot = true }
	local low = math.huge
	for i, frame in follow(body, CFrame.new(), 0) do
		local part = body.parts[i]
		if names[part.Name] then
			low = math.min(low, frame.Y - (if Pose.sits(pose) then part.Size.Z else part.Size.Y) / 2)
		end
	end
	body.lift = if low < math.huge then -low else 0
	return body
end

-- `base`: on the seat or the ground, looking along -Z
function PoseBody.place(body: Body, base: CFrame, time: number)
	local frames = follow(body, base * CFrame.new(0, body.lift, 0), time + body.seed)
	Workspace:BulkMoveTo(body.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return PoseBody
