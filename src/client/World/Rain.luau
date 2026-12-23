--!strict
-- Rain: streaks falling round the camera while the weather is `hujan` or `badai`. Client only. It uses an engine
-- texture, so it has no asset of its own. It stops under a roof, where the player only hears it (Audio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Rain = {}

local RATE: { [string]: number } = { Rendah = 260, Sedang = 420, Tinggi = 600 }
local STORM = 1.6 -- times as much in a storm
local AREA = 56 -- studs across
local ABOVE = 20 -- studs over the camera
local ROOF = 30 -- a roof this close overhead keeps the camera dry
local ROOF_TICK = 0.4

local function rate(cuaca: any, tier: any): number
	if cuaca ~= "hujan" and cuaca ~= "badai" then
		return 0
	end
	local base = RATE[if type(tier) == "string" then tier else "Sedang"] or RATE.Sedang
	return if cuaca == "badai" then base * STORM else base
end
Rain.rate = rate -- for the spec

function Rain.mount()
	local cloud = Instance.new("Part")
	cloud.Name = "Hujan"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.CastShadow = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(AREA, 1, AREA)

	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Speed = NumberRange.new(70, 85)
	drops.Lifetime = NumberRange.new(0.4, 0.5)
	drops.SpreadAngle = Vector2.new(2, 2)
	drops.Size = NumberSequence.new(0.5)
	drops.Squash = NumberSequence.new(-2.8) -- negative: long along the fall, and thin
	drops.Transparency = NumberSequence.new(0.2)
	drops.Color = ColorSequence.new(Color3.fromRGB(206, 220, 236))
	drops.LightInfluence = 0.7
	drops.Rate = 0
	drops.Parent = cloud
	cloud.Parent = Workspace

	local player = Players.LocalPlayer
	local waited, covered = ROOF_TICK, false
	RunService.Heartbeat:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		local wanted = rate(ReplicatedStorage:GetAttribute("Cuaca"), player:GetAttribute("FidelityTier"))
		if not camera or wanted == 0 then
			drops.Rate = 0
			return
		end
		local eye = camera.CFrame.Position
		waited += dt
		if waited >= ROOF_TICK then
			waited = 0
			covered = Workspace:Raycast(eye, Vector3.new(0, ROOF, 0)) ~= nil
		end
		drops.Rate = if covered then 0 else wanted
		-- a little ahead, so most of the drops fall where the camera looks
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1) * (AREA * 0.35)
		cloud.CFrame = CFrame.new(eye + ahead + Vector3.new(0, ABOVE, 0))
	end)
end

return Rain
