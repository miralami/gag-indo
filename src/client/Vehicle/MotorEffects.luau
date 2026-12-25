-- MotorEffects: what a moving motorbike or becak looks and sounds like, on every client and for every rider. It only
-- watches how far each tagged bike moved since the last frame, so it needs nothing from the server or the driver.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
local Garasi = require(Shared.Config.Garasi)
local MotorRide = require(Shared.MotorRide)

local MotorEffects = {}

local JUMP = 20 -- moved further than this in one frame: put somewhere else, not driven

type Look = {
	kind: Config.Kind,
	model: Model,
	root: BasePart,
	wheels: { { weld: Weld, home: CFrame, radius: number, angle: number } },
	feet: { { spot: Attachment, home: Vector3, side: number } },
	crank: { weld: Weld, home: CFrame }?,
	plates: { { weld: Weld, home: CFrame, side: number } },
	stand: { weld: Weld, down: CFrame, up: CFrame, folded: number }?,
	pedalling: number,
	last: Vector3,
	speed: number,
	sound: Sound?,
}

local looks: { [Model]: Look } = {}

local function gather(model: Model): Look?
	local kind = Config.kinds[model.Name]
	local root = model:FindFirstChild("Rangka")
	if not kind or not root or not root:IsA("BasePart") then
		return nil -- not streamed in yet
	end
	local wheels = {}
	for _, child in model:GetChildren() do
		local weld = child.Name == "Roda" and child:FindFirstChild("Putar")
		if weld and weld:IsA("Weld") and child:IsA("BasePart") then
			table.insert(wheels, { weld = weld, home = weld.C0, radius = child.Size.Y / 2, angle = 0 })
		end
	end
	if #wheels < #kind.wheels then
		return nil
	end
	local feet = {}
	for name, side in { PedalLeft = 1, PedalRight = -1 } do
		local spot = root:FindFirstChild(name)
		if spot and spot:IsA("Attachment") then
			table.insert(feet, { spot = spot, home = spot.Position, side = side })
		end
	end
	local function joint(name: string): Weld?
		local part = model:FindFirstChild(name)
		local weld = part and part:FindFirstChild("Putar")
		return if weld and weld:IsA("Weld") then weld else nil
	end
	local crank, plates = joint("Engkol"), {}
	for name, side in { PijakLeft = 1, PijakRight = -1 } do
		local weld = joint(name)
		if weld then
			table.insert(plates, { weld = weld, home = weld.C0, side = side })
		end
	end
	local moving = model:GetAttribute("Bergerak")
	if moving and kind.pedals and (not crank or #plates < 2 or #feet < 2) then
		return nil
	end
	local leg = joint("Standar")
	if moving and kind.stand and not leg then
		return nil
	end
	return {
		kind = kind,
		model = model,
		root = root,
		wheels = wheels,
		feet = feet,
		crank = if crank then { weld = crank, home = crank.C0 } else nil,
		plates = plates,
		stand = if leg and kind.stand
			then {
				weld = leg,
				down = leg.C0,
				up = CFrame.lookAlong(leg.C0.Position, kind.stand.folded),
				folded = 0,
			}
			else nil,
		pedalling = 0,
		last = root.Position,
		speed = 0,
		sound = nil,
	}
end

local function makeSound(look: Look, name: string, id: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. id
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 110
	sound.SoundGroup = SoundService:FindFirstChild("JD_ambience") :: SoundGroup?
	sound.Parent = look.root
	return sound
end

-- What the sound should be now: an engine idles and climbs through its gears, a becak only rattles as it rolls.
local function wanted(look: Look, ridden: boolean): (number, number)
	local full, engine = look.kind.sound.volume, look.kind.engine
	if engine then
		if ridden then
			local faster = look.model:GetAttribute("Laju")
			if type(faster) == "number" then
				engine = MotorRide.gearing(engine, faster)
			end
			local pitch = MotorRide.enginePitch(look.speed, engine)
			if look.model:GetAttribute("Brong") then
				return full * Garasi.brong.volume, pitch * Garasi.brong.pitch
			end
			return full, pitch
		end
		return 0, engine.idle * 0.6
	end
	local pace = math.clamp(look.speed / look.kind.drive.maxSpeed, 0, 1)
	return if ridden then full * math.min(1, pace * 2) else 0, 0.75 + 0.45 * pace
end

local function hear(look: Look, ridden: boolean, dt: number)
	local volume, pitch = wanted(look, ridden)
	local sound = look.sound
	if ridden and not sound then
		sound = makeSound(look, "Mesin", look.kind.sound.id)
		look.sound = sound
		sound.Looped = true
		sound.Volume = 0
		sound.PlaybackSpeed = pitch
		sound:Play()
		if look.kind.sound.bell then
			local bell = makeSound(look, "Bel", look.kind.sound.bell)
			bell.Volume = look.kind.sound.volume
			bell:Play()
			Debris:AddItem(bell, 6)
		end
	end
	if not sound then
		return
	end
	local ease = math.min(1, dt * 9)
	sound.Volume += (volume - sound.Volume) * ease
	sound.PlaybackSpeed += (pitch - sound.PlaybackSpeed) * ease
	if not ridden and sound.Volume < 0.01 then
		sound:Destroy()
		look.sound = nil
	end
end

local function roll(look: Look, along: number, scale: number)
	for _, wheel in look.wheels do
		wheel.angle = (wheel.angle + along / wheel.radius) % (2 * math.pi)
		wheel.weld.C0 = wheel.home * CFrame.Angles(wheel.angle, 0, 0)
	end
	local pedals = look.kind.pedals
	if pedals then
		look.pedalling = (look.pedalling + along / look.wheels[1].radius * pedals.ratio) % (2 * math.pi)
		local crank = look.crank
		if crank then
			crank.weld.C0 = crank.home * CFrame.Angles(look.pedalling, 0, 0)
		end
		for _, plate in look.plates do
			local up, ahead = MotorRide.pedal(look.pedalling, plate.side, pedals.radius * scale)
			local rest = pedals.radius * scale * plate.side -- home is where the plate stands at angle 0
			plate.weld.C0 = plate.home * CFrame.new(0, up - rest, ahead)
		end
		for _, foot in look.feet do
			local up, ahead = MotorRide.pedal(look.pedalling, foot.side, pedals.radius * scale)
			foot.spot.Position = foot.home + Vector3.new(0, up, ahead)
		end
	end
end

local function foldStand(look: Look, ridden: boolean, dt: number)
	local stand, shape = look.stand, look.kind.stand
	if not stand or not shape then
		return
	end
	local folded = MotorRide.fold(stand.folded, ridden, dt, shape.seconds)
	if folded ~= stand.folded then
		stand.folded = folded
		stand.weld.C0 = stand.down:Lerp(stand.up, folded * folded * (3 - 2 * folded))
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
		roll(look, along, if type(scale) == "number" then scale else 1)
	end
	local seat = model:FindFirstChild("Jok")
	local ridden = seat ~= nil and seat:IsA("VehicleSeat") and seat.Occupant ~= nil
	foldStand(look, ridden, dt)
	hear(look, ridden, dt)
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
