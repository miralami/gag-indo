-- MotorEffects: what a moving motorbike looks and sounds like, on every client and for every rider. It only
-- watches how far each tagged bike moved since the last frame, so it needs nothing from the server or the driver.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
local MotorRide = require(Shared.MotorRide)

local MotorEffects = {}

local JUMP = 20 -- moved further than this in one frame: put somewhere else, not driven

type Look = {
	root: BasePart,
	wheels: { { weld: Weld, home: CFrame } },
	angle: number,
	last: Vector3,
	speed: number,
	sound: Sound?,
}

local looks: { [Model]: Look } = {}

local function gather(model: Model): Look?
	local root = model:FindFirstChild("Rangka")
	if not root or not root:IsA("BasePart") then
		return nil -- not streamed in yet
	end
	local wheels = {}
	for _, child in model:GetChildren() do
		local weld = child.Name == "Roda" and child:FindFirstChild("Putar")
		if weld and weld:IsA("Weld") then
			table.insert(wheels, { weld = weld, home = weld.C0 })
		end
	end
	if #wheels < 2 then
		return nil
	end
	return { root = root, wheels = wheels, angle = 0, last = root.Position, speed = 0, sound = nil }
end

local function engine(look: Look): Sound
	local sound = Instance.new("Sound")
	sound.Name = "Mesin"
	sound.SoundId = "rbxassetid://" .. Config.engine.soundId
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = Config.engine.idle
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 110
	sound.SoundGroup = SoundService:FindFirstChild("JD_ambience") :: SoundGroup?
	sound.Parent = look.root
	return sound
end

local function hear(look: Look, ridden: boolean, dt: number)
	local sound = look.sound
	if ridden and not sound then
		sound = engine(look)
		look.sound = sound
		sound:Play()
	end
	if not sound then
		return
	end
	local ease = math.min(1, dt * 9)
	local loud = if ridden then Config.engine.volume else 0
	sound.Volume += (loud - sound.Volume) * ease
	local pitch = if ridden then MotorRide.enginePitch(look.speed, Config.engine) else Config.engine.idle * 0.6
	sound.PlaybackSpeed += (pitch - sound.PlaybackSpeed) * ease
	if not ridden and sound.Volume < 0.01 then
		sound:Destroy()
		look.sound = nil
	end
end

local function update(model: Model, look: Look, dt: number)
	local root = look.root
	local moved = root.Position - look.last
	look.last = root.Position
	local along = if moved.Magnitude > JUMP then 0 else moved:Dot(root.CFrame:VectorToWorldSpace(Vector3.zAxis))
	look.speed += (math.abs(along) / dt - look.speed) * math.min(1, dt * 12)
	if math.abs(along) > 1e-3 then
		local scale = model:GetAttribute("MotorScale")
		local radius = Config.wheels.radius * (if type(scale) == "number" then scale else 1)
		look.angle = (look.angle + along / radius) % (2 * math.pi)
		for _, wheel in look.wheels do
			wheel.weld.C0 = wheel.home * CFrame.Angles(look.angle, 0, 0)
		end
	end
	local seat = model:FindFirstChild("Jok")
	hear(look, seat ~= nil and seat:IsA("VehicleSeat") and seat.Occupant ~= nil, dt)
end

function MotorEffects.start()
	RunService.PreRender:Connect(function(dt)
		if dt <= 0 then
			return
		end
		for _, model in CollectionService:GetTagged("Motor") do
			local look = looks[model]
			if look and not look.root:IsDescendantOf(model) then
				looks[model] = nil -- streamed out: start over when it is back
				look = nil
			end
			if not look then
				look = gather(model)
				looks[model] = look
			end
			if look then
				update(model, look, dt)
			end
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Motor"):Connect(function(model)
		looks[model] = nil
	end)
end

return MotorEffects
