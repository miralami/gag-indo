-- Sky: the client half of seasons/weather (v2 PLAN §3.3). Reads the Musim/Cuaca attributes
-- LiveConfig publishes on ReplicatedStorage, lays the time of day over them (shared/World/DayCycle, D19) and moves
-- Lighting, Atmosphere and Clouds there. Purely visual: the server owns the season, the clock and the growth numbers.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Seasons = require(Shared.Config.Seasons)
local SkyMapR6 = require(Shared.SkyMapR6)
local DayCycle = require(Shared.World.DayCycle)
local DayClock = require(script.Parent.DayClock)

local Sky = {}

local TWEEN = TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

-- WORK_QUEUE item 55: the approved round-6 pick (sky_r6_e) and its shared humid
-- atmosphere stack are the shipping default. Data only; no asset literal here.
local DEFAULT_SKY = SkyMapR6.shipping
local SHIPPING_ATMOSPHERE = SkyMapR6.atmosphere
local SHIPPING_EFFECTS = SkyMapR6.effects
-- Item 242 reversible default; lives in shared data so the data-only spec can guard it.
local HORIZON_HAZE_FLOOR = SkyMapR6.HORIZON_HAZE_FLOOR

local function atmosphere(): Atmosphere
	local found = Lighting:FindFirstChildOfClass("Atmosphere")
	if not found then
		found = Instance.new("Atmosphere")
		found.Parent = Lighting
	end
	return found :: Atmosphere
end

-- Roblox only renders Clouds parented under workspace.Terrain. Migrate any legacy Clouds
-- left under Lighting and wait briefly for Terrain to replicate; return nil if it never does.
local function clouds(): Clouds?
	local terrain = Workspace:FindFirstChildOfClass("Terrain") or Workspace:WaitForChild("Terrain", 10)
	if not terrain then
		return nil
	end

	local found = terrain:FindFirstChildOfClass("Clouds")
	if not found then
		local legacy = Lighting:FindFirstChildOfClass("Clouds")
		if legacy then
			legacy.Parent = terrain
			found = legacy
		end
	end
	if not found then
		found = Instance.new("Clouds")
		found.Parent = terrain
	end
	return found :: Clouds
end

-- Post-processing the golden-hour look needs (ART.md §5). Created once, tweened per preset.
local function effect(className: string): any
	local found = Lighting:FindFirstChildOfClass(className)
	if not found then
		found = Instance.new(className)
		found.Parent = Lighting
	end
	return found
end

local function skyInstance(): Sky
	local found = Lighting:FindFirstChildOfClass("Sky")
	if not found then
		found = Instance.new("Sky")
		found.Parent = Lighting
	end
	local ids = SkyMapR6.sets[DEFAULT_SKY].ids
	for _, face in ipairs(SkyMapR6.faceKeys) do
		found[face] = "rbxassetid://" .. tostring(ids[face])
	end
	found.SkyboxOrientation = Vector3.zero
	found.CelestialBodiesShown = SHIPPING_EFFECTS.celestialBodiesShown
	return found :: Sky
end

-- Below zero on purpose: at +0.15 the whole village looked overexposed (owner, 2026-12-23).
local EXPOSURE = -0.2

-- Fixed look values. Lighting.Technology (Future) cannot be set from a script: it is saved in the
-- place file (Studio > Lighting > Technology), see docs/v2/plan/TECH.md.
local function configureStatic()
	skyInstance()
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.ExposureCompensation = EXPOSURE

	-- LookDevSkyR6 atmosphere stack, applied with no enable call. grade() writes
	-- these same properties below, so the preset wins once it runs. The item-242 haze floor
	-- keeps the far fill fading into the sky at every season.
	local atmo = atmosphere()
	atmo.Density = SHIPPING_ATMOSPHERE.Density
	atmo.Haze = math.max(SHIPPING_ATMOSPHERE.Haze, HORIZON_HAZE_FLOOR)
	atmo.Color =
		Color3.fromRGB(SHIPPING_ATMOSPHERE.Color[1], SHIPPING_ATMOSPHERE.Color[2], SHIPPING_ATMOSPHERE.Color[3])
	atmo.Decay =
		Color3.fromRGB(SHIPPING_ATMOSPHERE.Decay[1], SHIPPING_ATMOSPHERE.Decay[2], SHIPPING_ATMOSPHERE.Decay[3])
	atmo.Offset = SHIPPING_ATMOSPHERE.Offset
	atmo.Glare = SHIPPING_ATMOSPHERE.Glare

	-- Non-blocking: Terrain/Clouds may not have replicated yet; applyWeather() tweens Cover later.
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	local cloud = terrain and terrain:FindFirstChildOfClass("Clouds")
	if cloud then
		cloud.Cover = SkyMapR6.cloudCover
	end

	local bloom = effect("BloomEffect")
	bloom.Intensity = SHIPPING_EFFECTS.bloom.Intensity
	bloom.Threshold = SHIPPING_EFFECTS.bloom.Threshold
	bloom.Size = SHIPPING_EFFECTS.bloom.Size
	bloom.Enabled = SHIPPING_EFFECTS.bloom.Enabled

	local sunRays = effect("SunRaysEffect")
	sunRays.Intensity = SHIPPING_EFFECTS.sunRays.Intensity
	sunRays.Spread = SHIPPING_EFFECTS.sunRays.Spread
	sunRays.Enabled = SHIPPING_EFFECTS.sunRays.Enabled

	local correction = effect("ColorCorrectionEffect")
	local tint = SHIPPING_EFFECTS.colorCorrection.TintColor
	correction.Saturation = SHIPPING_EFFECTS.colorCorrection.Saturation
	correction.Contrast = SHIPPING_EFFECTS.colorCorrection.Contrast
	correction.TintColor = Color3.new(tint[1], tint[2], tint[3])
	correction.Brightness = SHIPPING_EFFECTS.colorCorrection.Brightness
	correction.Enabled = SHIPPING_EFFECTS.colorCorrection.Enabled
end

-- What the day clock grades on every tick, and the preset field each property comes from.
local GRADED = {
	{ "Lighting", "Brightness", "brightness" },
	{ "Lighting", "FogEnd", "fogEnd" },
	{ "Lighting", "FogStart", "fogStart" },
	{ "Lighting", "FogColor", "fogColor" },
	{ "Lighting", "Ambient", "ambient" },
	{ "Lighting", "OutdoorAmbient", "outdoorAmbient" },
	{ "Lighting", "ColorShift_Top", "colorShiftTop" },
	{ "Lighting", "ColorShift_Bottom", "colorShiftBottom" },
	{ "Lighting", "ExposureCompensation", "exposure" },
	{ "Atmosphere", "Density", "atmosphereDensity" },
	{ "Atmosphere", "Haze", "atmosphereHaze" },
	{ "Atmosphere", "Color", "atmosphereColor" },
	{ "Atmosphere", "Decay", "atmosphereDecay" },
	{ "ColorCorrectionEffect", "TintColor", "tint" },
	{ "ColorCorrectionEffect", "Saturation", "saturation" },
	{ "ColorCorrectionEffect", "Contrast", "contrast" },
	{ "BloomEffect", "Intensity", "bloom" },
	{ "SunRaysEffect", "Intensity", "sunRays" },
}
local TICK = 0.25 -- seconds: the sun moves a sixteenth of a degree per tick
local EASE_SECONDS = 1.5 -- a change of weather settles over a few of these; the phases themselves are already gradual

local current: { [string]: any } = {} -- preset field -> the value on screen

local function mix(a: any, b: any, alpha: number): any
	if type(a) == "number" then
		return a + (b - a) * alpha
	end
	return Color3.new(a.R + (b.R - a.R) * alpha, a.G + (b.G - a.G) * alpha, a.B + (b.B - a.B) * alpha)
end

local function seasonPreset(): any
	return Seasons.skyFor(ReplicatedStorage:GetAttribute("Musim"), ReplicatedStorage:GetAttribute("Cuaca"))
end

-- One step towards the light of this moment. The first call lands on it at once.
local function grade(dt: number?)
	local preset = DayCycle.presetFor(DayClock.elapsed(), seasonPreset(), nil)
	preset.fogStart = preset.fogStart or math.min(40, preset.fogEnd * 0.1)
	preset.exposure = EXPOSURE + preset.exposureDelta
	preset.atmosphereDensity = preset.atmosphereDensity or 0.35
	preset.atmosphereHaze = math.max(preset.atmosphereHaze or 1, HORIZON_HAZE_FLOOR)

	local alpha = if dt then 1 - math.exp(-dt / EASE_SECONDS) else 1
	local targets = { Lighting = Lighting, Atmosphere = atmosphere() } :: { [string]: any }
	Lighting.ClockTime = preset.clockTime
	for _, entry in GRADED do
		local owner, property, field = entry[1], entry[2], entry[3]
		local target = targets[owner] or effect(owner)
		targets[owner] = target
		local before = current[field]
		local value = if before == nil or alpha >= 1 then preset[field] else mix(before, preset[field], alpha)
		current[field] = value
		target[property] = value
	end

	-- Clouds sit under Terrain, not Lighting, and may not have replicated yet.
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	local cloud = terrain and terrain:FindFirstChildOfClass("Clouds")
	if cloud then
		local before = current.cloudColor
		current.cloudColor = if before == nil or alpha >= 1
			then preset.cloudColor
			else mix(before, preset.cloudColor, alpha)
		cloud.Color = current.cloudColor
	end
end

-- The parts only the weather decides.
local function applyWeather()
	local preset = seasonPreset()
	TweenService:Create(atmosphere(), TWEEN, { Glare = preset.atmosphereGlare or 0.3 }):Play()
	local cloud = clouds()
	if cloud then
		TweenService:Create(cloud, TWEEN, {
			Cover = preset.cloudCover,
		}):Play()
	end
end

function Sky.mount()
	configureStatic()
	ReplicatedStorage:GetAttributeChangedSignal("Musim"):Connect(applyWeather)
	ReplicatedStorage:GetAttributeChangedSignal("Cuaca"):Connect(applyWeather)
	grade()
	applyWeather()
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited >= TICK then
			grade(waited)
			waited = 0
		end
	end)
end

return Sky
