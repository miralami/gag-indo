--!strict
-- VillageLife: villagers who stand about or walk the footpaths, and an angkot going round the village. Scenery
-- on this client only: nothing here is a target, a prompt or saved, and nothing collides.
--
-- The place supplies it all in ReplicatedStorage.VillageLife (tools/studio/village_build.luau, step "life"):
--   Templates   rigs and vehicles by name
--   Routes      one Configuration per traveller: Template, Kind "walk" | "idle" | "sit" | "drive" | "pose", Points (JSON list of
--               { x, z }), Closed, Speed, Lane, Start (0 to 1 along the line), Yaw, Floor, StopAt (studs along the line), StopFor (seconds)
--               A "pose" also has Pose (Shared/World/Pose), Shirt and Pants (names of templates whose clothes it wears) and, on a
--               swing, Swing: the height its ropes hang from.
-- A place without the folder has no villagers and no error.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AngkotConfig = require(Shared.Config.Angkot)
local PathLine = require(Shared.PathLine)
local Ukuran = require(Shared.Config.Ukuran)
local Pose = require(Shared.World.Pose)
local PoseBody = require(script.Parent.PoseBody)

local VillageLife = {}

local GROUND = 0.5
local WALK_ANIMATION = "rbxassetid://507777826" -- Roblox's own R15 walk and idle
local IDLE_ANIMATION = "rbxassetid://507766388"
local SIT_ANIMATION = "rbxassetid://2506281703"
local STRIDE = 0.45 -- Roblox's walk is close to a run: blended with the idle pose it becomes a stroll
local SIT_DROP = 1.6 -- a sitting figure's hips are this much lower than when it stands
local SEEN_WITHIN = 260 -- studs from the camera: further away a walker is not moved until it comes near again
local SEEN_DRIVING = 900 -- a vehicle shows from much further, so it never stands frozen on the road
local GIVE_WAY = 15 -- the angkot waits for a player this close in front of it

-- Posed figures: they move only near the camera, and are taken out of the world far from it. Fewer on a weak phone.
local POSE_MOVES = { Rendah = 45, Sedang = 80, Tinggi = 120 }
local POSE_SHOWS = { Rendah = 130, Sedang = 210, Tinggi = 280 }

type Posed = { body: PoseBody.Body, at: CFrame, swing: Vector3?, shown: boolean }

type Traveller = {
	model: Model,
	line: PathLine.Line,
	kind: string,
	speed: number,
	travelled: number,
	floor: number,
	height: number,
	yaw: number,
	stopAt: number?,
	stopFor: number,
	waiting: number,
	stopped: boolean,
	track: AnimationTrack?,
	wheels: { Wheel },
}

type Wheel = { part: BasePart, at: CFrame, lies: CFrame, radius: number }

local function lowest(model: Model): number
	local low = math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and not part:FindFirstAncestorWhichIsA("Accessory") then
			low = math.min(low, part.Position.Y - part.Size.Y / 2)
		end
	end
	return low
end

local function animate(model: Model, id: string, speed: number): AnimationTrack?
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	-- the root holds the figure in place; the limbs must be free for the animation to move them
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = part == root
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	humanoid.EvaluateStateMachine = false
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function play(animationId: string, weight: number, rate: number): AnimationTrack?
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if not ok or not track then
			return nil
		end
		track.Priority = Enum.AnimationPriority.Movement
		track.Looped = true
		track:Play(0, weight, rate)
		return track
	end
	if id == WALK_ANIMATION then
		play(IDLE_ANIMATION, 1 - STRIDE, 1)
		return play(id, STRIDE, speed)
	end
	return play(id, 1, speed)
end

-- A vehicle's own wheel meshes: the parts called "Roda" directly in the model.
local function wheelsOf(model: Model): { Wheel }
	local wheels, base = {}, model:GetPivot()
	for _, part in model:GetChildren() do
		if part.Name == "Roda" and part:IsA("BasePart") then
			local at = base:ToObjectSpace(part.CFrame)
			table.insert(wheels, {
				part = part,
				at = CFrame.new(at.Position),
				lies = at.Rotation,
				radius = part.Size.Y / 2,
			})
		end
	end
	return wheels
end

local function place(traveller: Traveller)
	local x, z, dx, dz = PathLine.at(traveller.line, traveller.travelled)
	local yaw = if traveller.speed <= 0 then math.rad(traveller.yaw) else math.atan2(dx, dz)
	-- rigs look along -Z, the vehicle's front is +Z
	local turn = if traveller.kind == "drive" then yaw else yaw + math.pi
	traveller.model:PivotTo(CFrame.new(x, traveller.floor + traveller.height, z) * CFrame.Angles(0, turn, 0))
	local base = traveller.model:GetPivot()
	for _, wheel in traveller.wheels do
		wheel.part.CFrame = base
			* wheel.at
			* CFrame.Angles(traveller.travelled / wheel.radius % (2 * math.pi), 0, 0)
			* wheel.lies
	end
end

local function build(route: Instance, templates: Instance, parent: Instance): Traveller?
	local template = templates:FindFirstChild(tostring(route:GetAttribute("Template")))
	if not template or not template:IsA("Model") then
		return nil
	end
	local ok, points = pcall(function()
		return HttpService:JSONDecode(route:GetAttribute("Points") :: string)
	end)
	if not ok or type(points) ~= "table" or #points < 1 then
		return nil
	end
	local kind = tostring(route:GetAttribute("Kind"))
	local line = PathLine.new(points, route:GetAttribute("Closed") == true)
	local lane = route:GetAttribute("Lane")
	if type(lane) == "number" and lane ~= 0 then
		line = PathLine.offset(line, lane)
	end
	local model = template:Clone()
	model.Name = route.Name
	local size = if kind == "drive" then 1 else Ukuran.PERSON
	if size ~= 1 then
		model:ScaleTo(model:GetScale() * size)
	end
	local height = if kind == "drive" then 0 else model:GetPivot().Position.Y - lowest(model)
	if kind == "sit" then
		height -= SIT_DROP * size
	end
	local speed = tonumber(route:GetAttribute("Speed")) or 5
	model.Parent = parent
	local track = nil
	if kind ~= "drive" then
		track = animate(
			model,
			if kind == "walk" then WALK_ANIMATION elseif kind == "sit" then SIT_ANIMATION else IDLE_ANIMATION,
			if kind == "walk" then speed / 8 else 1
		)
	end
	local traveller: Traveller = {
		model = model,
		line = line,
		kind = kind,
		speed = if kind == "idle" or kind == "sit" then 0 else speed,
		travelled = (tonumber(route:GetAttribute("Start")) or 0) * line.length,
		floor = tonumber(route:GetAttribute("Floor")) or GROUND,
		height = height,
		yaw = tonumber(route:GetAttribute("Yaw")) or 0,
		stopAt = tonumber(route:GetAttribute("StopAt")),
		stopFor = tonumber(route:GetAttribute("StopFor")) or 6,
		waiting = 0,
		stopped = false,
		track = track,
		wheels = if kind == "drive" then wheelsOf(model) else {},
	}
	place(traveller)
	return traveller
end

-- A figure in a pose of its own, dressed from the other villagers' wardrobe so that a crowd is not all twins.
local function buildPosed(route: Instance, templates: Instance, parent: Instance, seed: number): Posed?
	local template = templates:FindFirstChild(tostring(route:GetAttribute("Template")))
	local ok, points = pcall(function()
		return HttpService:JSONDecode(route:GetAttribute("Points") :: string)
	end)
	if not template or not template:IsA("Model") or not ok then
		return nil
	end
	local model = template:Clone()
	model.Name = route.Name
	for _, kind in { "Shirt", "Pants" } do
		local other = templates:FindFirstChild(tostring(route:GetAttribute(kind)))
		local wear = other and other:FindFirstChildWhichIsA(kind)
		if wear then
			local old = model:FindFirstChildWhichIsA(kind)
			if old then
				old:Destroy()
			end
			wear:Clone().Parent = model
		end
	end
	model:ScaleTo(model:GetScale() * Ukuran.PERSON)
	local body = PoseBody.new(model, tostring(route:GetAttribute("Pose")), seed)
	if not body then
		model:Destroy()
		return nil
	end
	local floor, hang = tonumber(route:GetAttribute("Floor")) or GROUND, tonumber(route:GetAttribute("Swing"))
	local at = CFrame.new(points[1][1], floor, points[1][2])
		* CFrame.Angles(0, math.rad(tonumber(route:GetAttribute("Yaw")) or 0) + math.pi, 0)
	if hang then
		body.seed = 0 -- the legs go with the swing, not with a clock of their own
	end
	PoseBody.place(body, at, 0)
	model.Parent = parent
	return { body = body, at = at, swing = if hang then Vector3.new(0, hang - floor, 0) else nil, shown = true }
end

local function movePosed(all: { Posed }, parent: Instance, eye: Vector3, now: number, beat: number)
	local tier = tostring(Players.LocalPlayer:GetAttribute("FidelityTier"))
	local moves, shows = POSE_MOVES[tier] or POSE_MOVES.Sedang, POSE_SHOWS[tier] or POSE_SHOWS.Sedang
	for index, posed in all do
		if index % 2 ~= beat and not posed.swing then
			continue -- each figure every other frame
		end
		local far = (posed.at.Position - eye).Magnitude
		local shown = far < shows + (if posed.shown then 10 else 0)
		if shown ~= posed.shown then
			posed.shown = shown
			posed.body.model.Parent = if shown then parent else nil
		end
		if not shown or far > moves then
			continue
		end
		local at = posed.at
		local hang = posed.swing
		if hang then -- the figure looks along -Z, the swing's seat along +Z: the same turn has the other sign
			at = at * CFrame.new(hang) * CFrame.Angles(-Pose.swing(at.X, at.Z, now, 1), 0, 0) * CFrame.new(-hang)
		end
		PoseBody.place(posed.body, at, now)
	end
end

-- Is this client's player standing just in front of the vehicle?
local function inTheWay(traveller: Traveller): boolean
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local x, z, dx, dz = PathLine.at(traveller.line, traveller.travelled)
	local rx, rz = root.Position.X - x, root.Position.Z - z
	local ahead = rx * dx + rz * dz
	local aside = math.abs(rx * dz - rz * dx)
	return ahead > 0 and ahead < GIVE_WAY and aside < 6
end

local function step(traveller: Traveller, dt: number)
	if traveller.speed <= 0 then
		return
	end
	if traveller.waiting > 0 then
		traveller.waiting -= dt
		return
	end
	if traveller.kind == "drive" and inTheWay(traveller) then
		return
	end
	local before = traveller.travelled % traveller.line.length
	traveller.travelled += traveller.speed * dt
	local stopAt = traveller.stopAt
	if stopAt then
		local after = traveller.travelled % traveller.line.length
		if before < stopAt and after >= stopAt then
			traveller.waiting = traveller.stopFor
		end
	end
end

function VillageLife.start()
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("VillageLife", 15)
		local templates = folder and folder:FindFirstChild("Templates")
		local routes = folder and folder:FindFirstChild("Routes")
		if not templates or not routes then
			return
		end
		local parent = Instance.new("Folder")
		parent.Name = "VillageLife"
		parent.Parent = workspace
		local travellers: { Traveller } = {}
		local posed: { Posed } = {}
		local people = 0
		for _, route in routes:GetChildren() do
			if AngkotConfig.enabled and route:GetAttribute("Kind") == "drive" then
				continue -- client/World/Angkot drives them
			end
			if route:GetAttribute("Kind") == "pose" then
				people += 1
				local fine, figure = pcall(buildPosed, route, templates, parent, people * 1.7)
				if fine and figure then
					table.insert(posed, figure)
				else
					warn(`[VillageLife] {route.Name}: {tostring(figure)}`)
				end
				task.wait()
				continue
			end
			local ok, traveller = pcall(build, route, templates, parent)
			if ok and traveller then
				table.insert(travellers, traveller)
			elseif not ok then
				warn(`[VillageLife] {route.Name}: {tostring(traveller)}`)
			end
			task.wait() -- one figure a frame, so joining does not hitch
		end
		local beat = 0
		RunService.Heartbeat:Connect(function(dt)
			local camera = workspace.CurrentCamera
			local eye = if camera then camera.CFrame.Position else Vector3.zero
			beat = 1 - beat
			movePosed(posed, parent, eye, workspace:GetServerTimeNow() % 86400, beat)
			for _, traveller in travellers do
				step(traveller, dt)
				if traveller.speed > 0 then
					local x, z = PathLine.at(traveller.line, traveller.travelled)
					local reach = if traveller.kind == "drive" then SEEN_DRIVING else SEEN_WITHIN
					if (Vector3.new(x, GROUND, z) - eye).Magnitude < reach then
						place(traveller)
					end
				end
			end
		end)
	end)
end

return VillageLife
