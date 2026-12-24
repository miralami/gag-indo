--!strict
-- ChickenBody: gives a chicken of the map a body and legs that move apart. The map's chicken is one mesh; the pieces
-- are assets/ayam_jalan, imported anywhere in ReplicatedStorage. A place without them keeps the whole chicken, which
-- then only hops and waddles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChickenParts = require(Shared.ChickenParts)
local ChickenWalk = require(Shared.ChickenWalk)

local ChickenBody = {}

local HALF = CFrame.Angles(0, math.pi, 0) -- an imported mesh lies half a circle against its data

type Leg = { part: MeshPart, hip: CFrame, side: number }
export type Body = { torso: MeshPart, torsoAt: CFrame, hip: CFrame, hipHeight: number, legs: { Leg }, legAt: CFrame }

local function vector(v: { number }, scale: number): Vector3
	return Vector3.new(v[1], v[2], v[3]) * scale
end

local function template(name: string): MeshPart?
	local found = ReplicatedStorage:FindFirstChild(name, true)
	if found and not found:IsA("MeshPart") then
		found = found:FindFirstChildWhichIsA("MeshPart", true)
	end
	return found :: MeshPart?
end

-- A copy of the imported mesh in the paint of the map's own chicken: both use the same texture layout.
local function piece(source: MeshPart, old: MeshPart, size: Vector3, parent: Instance): MeshPart
	local new = source:Clone()
	new:ClearAllChildren()
	new.Size = size
	new.Anchored = true
	new.CanCollide, new.CanTouch, new.CanQuery = false, false, false
	new.Color, new.Material, new.TextureID = old.Color, old.Material, old.TextureID
	new.CastShadow = old.CastShadow
	for _, child in old:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Clone().Parent = new
		end
	end
	new.Parent = parent
	return new
end

function ChickenBody.new(model: Model): Body?
	local parts = ChickenParts[model.Name]
	local old = model:FindFirstChildWhichIsA("MeshPart", true)
	local torso, leg = template(model.Name .. "_badan"), template(model.Name .. "_kaki")
	if not parts or not old or not torso or not leg then
		return nil
	end
	local scale = model:GetScale()
	local legs: { Leg } = {}
	local back = 0
	for _, hip in parts.pinggul do
		back += hip.at[3] / #parts.pinggul
		table.insert(legs, {
			part = piece(leg, old, vector(parts.kaki.size, scale), model),
			hip = CFrame.new(vector(hip.at, scale)) * CFrame.Angles(0, hip.yaw, 0),
			side = hip.side,
		})
	end
	local hipHeight = parts.pinggul[1].at[2] * scale
	local body: Body = {
		torso = piece(torso, old, vector(parts.badan.size, scale), model),
		torsoAt = CFrame.new(vector(parts.badan.centre, scale)) * HALF,
		hip = CFrame.new(0, hipHeight, back * scale),
		hipHeight = hipHeight,
		legs = legs,
		legAt = CFrame.new(vector(parts.kaki.centre, scale)) * HALF,
	}
	old:Destroy()
	return body
end

-- `stand` is the ground under the chicken, turned the way it looks. The torso tilts about the hips, so the legs stay on.
function ChickenBody.pose(body: Body, stand: CFrame, pose: ChickenWalk.Pose)
	-- legs apart reach less far down: let the body sink by as much, so the feet stay on the ground
	local base = stand * CFrame.new(0, body.hipHeight * (math.cos(pose.swing) - 1), 0)
	body.torso.CFrame = base * body.hip * CFrame.Angles(pose.pitch, 0, pose.roll) * body.hip:Inverse() * body.torsoAt
	for _, leg in body.legs do
		local lifted = math.max(0, leg.side * pose.step) * 0.25 * body.hipHeight
		leg.part.CFrame = base
			* CFrame.new(0, lifted, 0)
			* leg.hip
			* CFrame.Angles(-leg.side * pose.swing, 0, 0)
			* body.legAt
	end
end

return ChickenBody
