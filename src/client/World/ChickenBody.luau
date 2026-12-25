--!strict
-- ChickenBody: gives a chicken of the map a body and legs that move apart. The map's chicken is one mesh; the pieces are
-- drawn from the numbers in Shared.ChickenMesh, so nothing has to be imported. A published game allows that only with
-- "Allow Mesh / Image APIs" on in its settings; without it, assets/ayam_jalan/ayam_jalan.glb can be imported anywhere in
-- ReplicatedStorage instead. With neither the chicken stays whole, and only hops and waddles.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChickenMesh = require(Shared.ChickenMesh)
local ChickenParts = require(Shared.ChickenParts)
local ChickenWalk = require(Shared.ChickenWalk)

local ChickenBody = {}

local HALF = CFrame.Angles(0, math.pi, 0) -- an imported mesh lies half a circle against its data
local BONE = "ayam_tulang"
local BOB = 0.05 -- of the hip's height

type Leg = { hip: CFrame, side: number, upper: MeshPart, lower: MeshPart, foot: MeshPart }
export type Body = {
	torso: MeshPart,
	torsoAt: CFrame,
	hip: CFrame,
	hipHeight: number,
	ankle: number,
	stride: number,
	legs: { Leg },
	footAt: CFrame,
	turned: CFrame,
}

local function vector(v: { number }, scale: number): Vector3
	return Vector3.new(v[1], v[2], v[3]) * scale
end

local function numbers(text: string): { number }
	local list = {}
	for word in text:gmatch("%S+") do
		table.insert(list, tonumber(word) :: number)
	end
	return list
end

local function draw(name: string): EditableMesh
	local data = ChickenMesh[name]
	local p, t, corners = numbers(data.points), numbers(data.uvs), numbers(data.corners)
	local mesh = assert(AssetService:CreateEditableMesh(), "no memory left for editable meshes")
	local uvs = {}
	for i = 1, #t, 2 do
		table.insert(uvs, mesh:AddUV(Vector2.new(t[i], t[i + 1]) / 10000))
	end
	local function point(i: number): Vector3
		local at = (corners[i] - 1) * 3
		return Vector3.new(p[at + 1], p[at + 2], p[at + 3]) / 10000
	end
	for i = 1, #corners, 6 do
		local a, b, c = point(i), point(i + 2), point(i + 4)
		local across = (b - a):Cross(c - a)
		if across.Magnitude > 1e-9 then
			-- corners of its own and one normal: the faces stay flat, as in Blender
			local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
			local normal = mesh:AddNormal(across.Unit)
			mesh:SetFaceNormals(face, { normal, normal, normal })
			mesh:SetFaceUVs(face, { uvs[corners[i + 1]], uvs[corners[i + 3]], uvs[corners[i + 5]] })
		end
	end
	return mesh
end

local drawn: { [string]: EditableMesh } = {} -- one for every chicken of a kind, and kept: the parts show it
local refused = false

local function imported(name: string): MeshPart?
	local found = ReplicatedStorage:FindFirstChild(name, true)
	if found and not found:IsA("MeshPart") then
		found = found:FindFirstChildWhichIsA("MeshPart", true)
	end
	return found :: MeshPart?
end

local function meshPart(name: string, isImported: boolean): MeshPart
	if isImported then
		local new = (imported(name) :: MeshPart):Clone()
		new:ClearAllChildren()
		return new
	end
	local mesh = drawn[name]
	if not mesh then
		mesh = draw(name)
		drawn[name] = mesh
	end
	-- selene: allow(undefined_variable) -- its Roblox library is older than Content
	return AssetService:CreateMeshPartAsync(
		Content.fromObject(mesh),
		{ CollisionFidelity = Enum.CollisionFidelity.Box }
	)
end

-- Put a piece in the paint of the map's own chicken: both use the same texture layout.
local function dress(new: MeshPart, name: string, old: MeshPart, size: Vector3): MeshPart
	new.Name = name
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
	return new
end

local function build(model: Model, old: MeshPart, parts: ChickenParts.Parts, stride: number): Body
	local kind, scale = model.Name, model:GetScale()
	local isImported = imported(BONE) ~= nil
		and imported(kind .. "_badan") ~= nil
		and imported(kind .. "_telapak") ~= nil
	local made: { MeshPart } = {}
	local function piece(name: string, size: Vector3): MeshPart
		local new = dress(meshPart(name, isImported), name, old, size)
		table.insert(made, new)
		return new
	end
	local hipHeight, ankle = parts.pinggul[1].at[2] * scale, parts.mata_kaki * scale
	local width = parts.tulang * scale
	local bone = ChickenWalk.leg(0, 0, 1, hipHeight, ankle, stride).bone
	local boneSize = Vector3.new(width, bone + width * 0.6, width) -- a little over, to close the joint
	local legs: { Leg } = {}
	local back = 0
	for _, hip in parts.pinggul do
		back += hip.at[3] / #parts.pinggul
		table.insert(legs, {
			hip = CFrame.new(vector(hip.at, scale)) * CFrame.Angles(0, hip.yaw, 0),
			side = hip.side,
			upper = piece(BONE, boneSize),
			lower = piece(BONE, boneSize),
			foot = piece(kind .. "_telapak", vector(parts.telapak.size, scale)),
		})
	end
	local turned = if isImported then HALF else CFrame.identity
	local body: Body = {
		torso = piece(kind .. "_badan", vector(parts.badan.size, scale)),
		torsoAt = CFrame.new(vector(parts.badan.centre, scale)) * turned,
		hip = CFrame.new(0, hipHeight, back * scale),
		hipHeight = hipHeight,
		ankle = ankle,
		stride = stride,
		legs = legs,
		footAt = CFrame.new(vector(parts.telapak.centre, scale)) * turned,
		turned = turned,
	}
	for _, part in made do
		part.Parent = model
	end
	old:Destroy()
	return body
end

-- Yields. nil: this game cannot make the pieces, and the chicken is untouched.
function ChickenBody.new(model: Model, stride: number): Body?
	local parts = ChickenParts[model.Name]
	local old = model:FindFirstChildWhichIsA("MeshPart", true)
	if refused or not parts or not old then
		return nil
	end
	local ok, body = pcall(build, model, old, parts, stride)
	if not ok then
		refused = true
		warn(`[ChickenBody] chickens stay in one piece: {tostring(body)}`)
		return nil
	end
	return body :: Body
end

-- `stand` is the ground under the chicken, turned the way it looks. The torso tilts about the hips; the feet go where the
-- walk puts them, and the bones reach from one to the other.
function ChickenBody.pose(body: Body, stand: CFrame, pose: ChickenWalk.Pose)
	local bob = CFrame.new(0, pose.bob * BOB * body.hipHeight, 0)
	body.torso.CFrame = stand
		* bob
		* body.hip
		* CFrame.Angles(pose.pitch, 0, pose.roll)
		* body.hip:Inverse()
		* body.torsoAt
	for _, leg in body.legs do
		local l = ChickenWalk.leg(pose.phase, pose.gait, leg.side, body.hipHeight, body.ankle, body.stride)
		local hip = stand * leg.hip
		local half = CFrame.new(0, -l.bone / 2, 0)
		local upper = hip * CFrame.Angles(-l.upper, 0, 0)
		local joint = hip * CFrame.new(0, -math.cos(l.upper) * l.bone, math.sin(l.upper) * l.bone)
		leg.upper.CFrame = upper * half
		leg.lower.CFrame = joint * CFrame.Angles(-l.lower, 0, 0) * half
		leg.foot.CFrame = hip
			* CFrame.new(0, body.ankle + l.up - body.hipHeight, l.ahead)
			* CFrame.Angles(l.droop, 0, 0)
			* body.footAt
	end
end

return ChickenBody
