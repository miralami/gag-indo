--!strict
-- Lamps: the street lamps, plot torches, house windows and hubs of the village come on one by one at dusk and go out in
-- the morning (D19, docs/v2/visual/DAY_CYCLE.md). Only on this client, and only looks: nothing in the map is saved.
-- Every lit lamp glows; the nearest few also cast light, as many as the graphics tier allows, never with shadows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayCycle = require(Shared.World.DayCycle)
local LampPlan = require(Shared.World.LampPlan)
local DayClock = require(script.Parent.DayClock)

local Lamps = {}

local TICK = 0.5
local GLOW = {
	street = Color3.fromRGB(255, 214, 150),
	window = Color3.fromRGB(214, 150, 72),
	hall = Color3.fromRGB(255, 214, 150),
	stall = Color3.fromRGB(250, 200, 124),
	pasar = Color3.fromRGB(255, 220, 160),
	sorot = Color3.fromRGB(244, 186, 104),
	glow = Color3.fromRGB(255, 200, 112),
}
local LIGHT = Color3.fromRGB(255, 196, 124)

-- Under the market's front roof and in its hall, then one by each service (docs/v2: hubs of the option D map).
local HUBS = {
	Vector3.new(-14, 9, -12),
	Vector3.new(14, 9, -12),
	Vector3.new(-32, 9, -10),
	Vector3.new(32, 9, -10),
	Vector3.new(0, 12, 12),
	Vector3.new(0, 12, 45),
	Vector3.new(101, 9, 22), -- warung
	Vector3.new(-74, 9, 130), -- Tengkulak Gelap
	Vector3.new(54, 9, -166), -- Pak RT
	Vector3.new(-48, 9, -148), -- balai desa
	Vector3.new(93, 9, -62), -- polsek
	Vector3.new(-57, 8, 254), -- pos ronda
}

type Lamp = {
	kind: LampPlan.Kind,
	position: Vector3,
	threshold: number,
	light: PointLight,
	part: BasePart?, -- its glowing part
	fire: Fire?,
	material: Enum.Material?,
	color: Color3?,
	lit: boolean?,
}

local lamps: { Lamp } = {}

local function add(kind: LampPlan.Kind, position: Vector3, holder: Instance, part: BasePart?, fire: Fire?)
	local look = LampPlan.LIGHT[kind]
	local light = Instance.new("PointLight")
	light.Name = "MalamLight"
	light.Color = LIGHT
	light.Range = look.range
	light.Brightness = look.brightness
	light.Shadows = false
	light.Enabled = false
	light.Parent = holder
	table.insert(lamps, {
		kind = kind,
		position = position,
		threshold = LampPlan.threshold(kind, position.X, position.Z),
		light = light,
		part = part,
		fire = fire,
		material = part and part.Material,
		color = part and part.Color,
	})
end

local function collect()
	local map = Workspace:FindFirstChild("JuraganMap")
	if not map then
		return
	end
	for _, item in map:GetDescendants() do
		if item:IsA("Fire") and item.Parent and item.Parent:IsA("BasePart") then
			add(
				if item.Parent:GetAttribute("Selalu") then "campfire" else "torch",
				item.Parent.Position,
				item.Parent,
				nil,
				item
			)
		elseif item:IsA("BasePart") and item.Name == "Bohlam" then
			local kind: LampPlan.Kind = if item:GetAttribute("Selalu")
				then "hall"
				elseif item:GetAttribute("Jenis") == "stall" then "stall"
				elseif item:GetAttribute("Jenis") == "sorot" then "sorot"
				elseif item:FindFirstAncestor("RukoPasar") then "pasar"
				else "street"
			add(kind, item.Position, item, item)
		elseif item:IsA("BasePart") and (item.Name == "NyalaLampion" or item.Name == "NyalaKabel") then
			add("glow", item.Position, item, item)
		elseif item:IsA("BasePart") and string.match(item.Name, "^RumahWarga%a_Kaca$") then
			add("window", item.Position, item, item)
		end
	end
	local holder = Instance.new("Part")
	holder.Name = "HubLamps"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new()
	for _, position in HUBS do
		local spot = Instance.new("Attachment")
		spot.Position = position
		spot.Parent = holder
		add("hub", position, spot)
	end
	holder.Parent = Workspace
end

local function glow(lamp: Lamp, lit: boolean)
	if lamp.lit == lit then
		return
	end
	lamp.lit = lit
	if lamp.fire then
		lamp.fire.Enabled = lit
	end
	local part = lamp.part
	if part then
		part.Material = if lit then Enum.Material.Neon else lamp.material :: Enum.Material
		part.Color = if lit then (GLOW :: any)[lamp.kind] else lamp.color :: Color3
	end
end

local function step()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local tier = Players.LocalPlayer:GetAttribute("FidelityTier")
	local preset = DayCycle.presetFor(DayClock.elapsed(), nil, tier)
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	local lit, distances = {}, {}
	for index, lamp in lamps do
		lit[index] = preset.lampLevel >= lamp.threshold
		local away = lamp.position - eye
		local distance = away.Magnitude
		distances[index] =
			LampPlan.behind(LampPlan.weigh(lamp.kind, distance), distance, away:Dot(look) + lamp.light.Range / 2)
		glow(lamp, lit[index])
	end
	local casting = LampPlan.nearest(distances, lit, preset.maxLights)
	for index, lamp in lamps do
		lamp.light.Enabled = casting[index] == true and lamp.kind ~= "glow"
	end
end

function Lamps.mount()
	task.spawn(function()
		Workspace:WaitForChild("JuraganMap", 30) -- the greybox fallback has no lamps
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		collect()
		while #lamps > 0 do
			step()
			task.wait(TICK)
		end
	end)
end

return Lamps
