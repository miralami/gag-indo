--!strict
-- Chickens: the chickens standing in the map walk about and peck, and a rooster near the player crows. Scenery on this client only. The models are placed by
-- tools/studio/village_build.luau; this finds them by name, so the map needs no rebuild. Off: ChickenWalk.ENABLED.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local AudioConfig = require(Shared.Config.Audio)
local ChickenWalk = require(Shared.ChickenWalk)
local ChickenBody = require(script.Parent.ChickenBody)

local Chickens = {}

local SEEN_WITHIN = 160 -- studs from the camera: further away a chicken rests
local HEN_WITHIN = 10 -- chicks follow a hen that starts this close
local BODY = 0.8 -- radius kept free around the walk
local STEP_UP = 0.4 -- a kerb or bank higher than this turns it back
local MAX_DT = 0.1

type Chicken = {
	model: Model,
	body: ChickenBody.Body?, -- nil: the map's chicken in one piece
	bird: ChickenWalk.Bird,
	floor: number, -- pivot height now
	nextFloor: number, -- and at the end of this walk
	sunk: number, -- pivot height above the ground it was placed on
	hen: ChickenWalk.Bird?,
	clear: (number, number) -> boolean,
}

local random = Random.new()
local function roll(): number
	return random:NextNumber()
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- Height of dry ground at x, z, near height `y`.
local function groundAt(x: number, z: number, y: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, y + 2, z), Vector3.new(0, -4, 0), params)
	if not hit or hit.Material == Enum.Material.Water then
		return nil
	end
	return hit.Position.Y
end

local function canWalk(chicken: Chicken, x: number, z: number): boolean
	local from = Vector3.new(chicken.bird.x, chicken.floor, chicken.bird.z)
	local way = Vector3.new(x, chicken.floor, z) - from
	local length = way.Magnitude
	local up = Vector3.new(0, BODY + STEP_UP + 0.1, 0)
	if Workspace:Spherecast(from + up, BODY, way + way.Unit * BODY, params) then
		return false
	end
	local last = chicken.floor - chicken.sunk
	local steps = math.max(1, math.ceil(length))
	for i = 1, steps do
		local p = from + way * (i / steps)
		local ground = groundAt(p.X, p.Z, last)
		if not ground or math.abs(ground - last) > STEP_UP then
			return false
		end
		last = ground
	end
	chicken.nextFloor = last + chicken.sunk
	return true
end

local function build(model: Model, kind: ChickenWalk.Kind): Chicken
	local pivot = model:GetPivot()
	local front = pivot:VectorToWorldSpace(Vector3.zAxis)
	local ground = groundAt(pivot.X, pivot.Z, pivot.Y)
	local chicken: Chicken
	chicken = {
		model = model,
		body = ChickenBody.new(model, kind.stride),
		bird = ChickenWalk.new(kind, pivot.X, pivot.Z, math.atan2(front.X, front.Z), roll),
		floor = pivot.Y,
		nextFloor = pivot.Y,
		sunk = if ground then pivot.Y - ground else 0,
		hen = nil,
		clear = function(x, z)
			return canWalk(chicken, x, z)
		end,
	}
	return chicken
end

local function draw(chicken: Chicken)
	local bird, pose = chicken.bird, ChickenWalk.pose(chicken.bird)
	local stand = CFrame.new(bird.x, chicken.floor, bird.z) * CFrame.Angles(0, bird.yaw, 0)
	if chicken.body then
		ChickenBody.pose(chicken.body, stand, pose)
	else
		chicken.model:PivotTo(stand * CFrame.new(0, pose.lift, 0) * CFrame.Angles(pose.pitch, 0, pose.roll))
	end
end

local rooster = AudioConfig.rooster
local voice: ChickenWalk.Voice = { left = 0, near = false }
local crowSound: Sound? = nil

local function makeCrow(): Sound?
	local def = AudioConfig.sounds[rooster.sound]
	if not rooster.enabled or not def or def.id <= 0 then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "Kokok"
	sound.SoundId = "rbxassetid://" .. def.id
	sound.Volume = rooster.volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = rooster.fullWithin
	sound.RollOffMaxDistance = rooster.silentAt
	sound.PlaybackRegionsEnabled = true
	sound.SoundGroup = SoundService:FindFirstChild("JD_" .. def.group) :: SoundGroup?
	return sound
end

-- The rooster nearest to the player's character, when it is near enough to crow at them.
local function nearRooster(chickens: { Chicken }): Chicken?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local best, nearest = rooster.within, nil
	for _, chicken in chickens do
		if chicken.model.Name == "ayam_jago" then
			local away = (Vector3.new(chicken.bird.x, chicken.floor, chicken.bird.z) - root.Position).Magnitude
			if away < best then
				best, nearest = away, chicken
			end
		end
	end
	return nearest
end

local function crow(chickens: { Chicken }, sound: Sound, dt: number)
	local near = nearRooster(chickens)
	if not ChickenWalk.crowDue(voice, dt, near ~= nil, rooster, roll) or not near then
		return
	end
	local part = if near.body then near.body.torso else near.model:FindFirstChildWhichIsA("BasePart", true)
	local region = rooster.crows[random:NextInteger(1, #rooster.crows)]
	if not part or not sound.IsLoaded or not ChickenWalk.crow(near.bird, region[2] - region[1]) then
		return
	end
	sound.Parent = part
	sound.PlaybackRegion = NumberRange.new(region[1], region[2])
	sound:Play()
	ChickenWalk.crowed(voice, rooster, roll)
end

local function ignored(map: Instance, models: { Instance }): { Instance }
	local list = table.clone(models)
	local anchors = map:FindFirstChild("LogicAnchors") -- invisible markers
	if anchors then
		table.insert(list, anchors)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

local function run(map: Instance)
	local models: { Instance } = {}
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and ChickenWalk.KINDS[d.Name] then
			table.insert(models, d)
			for _, part in d:GetDescendants() do
				if part:IsA("BasePart") then
					-- a moving anchored part would shove the player
					part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
				end
			end
		end
	end
	if #models == 0 then
		return
	end
	params.FilterDescendantsInstances = ignored(map, models)
	local chickens: { Chicken } = {}
	for _, model in models do
		local chicken = build(model :: Model, ChickenWalk.KINDS[model.Name])
		draw(chicken) -- its new pieces start at the world's origin, and a far chicken is not drawn again until it is near
		table.insert(chickens, chicken)
	end
	for _, chick in chickens do
		if chick.model.Name == "anak_ayam" then
			local best = HEN_WITHIN
			for _, other in chickens do
				local away = math.sqrt((other.bird.x - chick.bird.x) ^ 2 + (other.bird.z - chick.bird.z) ^ 2)
				if other.model.Name == "ayam_betina" and away < best then
					best, chick.hen = away, other.bird
				end
			end
		end
	end
	crowSound = makeCrow()
	if crowSound then
		crowSound.Parent = SoundService -- so it loads before the first crow
	end
	local sinceFilter = 0
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, MAX_DT)
		sinceFilter += dt
		if sinceFilter > 5 then -- characters come and go
			sinceFilter = 0
			params.FilterDescendantsInstances = ignored(map, models)
		end
		if crowSound then
			crow(chickens, crowSound, dt)
		end
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for _, chicken in chickens do
			local bird = chicken.bird
			if (Vector3.new(bird.x, chicken.floor, bird.z) - eye).Magnitude < SEEN_WITHIN then
				local hen = chicken.hen
				if hen then
					bird.homeX, bird.homeZ = hen.x, hen.z
				end
				ChickenWalk.step(bird, dt, roll, chicken.clear)
				chicken.floor += math.clamp(chicken.nextFloor - chicken.floor, -dt, dt)
				draw(chicken)
			end
		end
	end)
end

function Chickens.start()
	if not ChickenWalk.ENABLED then
		return
	end
	task.spawn(function()
		local map = Workspace:WaitForChild("JuraganMap", 30) -- the greybox fallback has no chickens
		if not map then
			return
		end
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		run(map)
	end)
end

return Chickens
