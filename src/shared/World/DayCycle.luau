--!strict
-- Pure day-cycle data (DAY_CYCLE.md, V-D2/D19). A server starts at 07:00 (D42), one
-- in-game hour lasts one real minute, and a full day is 24 real minutes. The eight phases layer
-- a time-of-day grade over the season x weather sky preset from Config/Seasons.luau; season and
-- weather keep fog, atmosphere, cloud cover and their other fields.
--
-- Nothing here touches Roblox services, so the whole cycle runs under Lune. The live wiring is client/World/DayClock
-- (what time is it), Sky (Lighting), Lamps (street lamps, torches, windows) and Audio (night and morning ambience).

local DayCycle = {}

DayCycle.ENABLED = true -- false: it is always 16:00, the look the game had before the cycle
DayCycle.START_ATTRIBUTE = "DayStart" -- on ReplicatedStorage: server time at which this server's clock read START_CLOCK
DayCycle.DAY_SECONDS = 1440
DayCycle.SECONDS_PER_GAME_HOUR = 60
DayCycle.START_CLOCK = 7 -- eleven bright minutes before dusk for a new player (D42; was 16)
DayCycle.OFF_CLOCK = 16 -- the hour it always is while the cycle is off
DayCycle.ADZAN_SETTING_KEY = "setting_adzan"

type Phase = {
	id: string,
	labelKey: string,
	start: number,
	finish: number,
	brightnessMultiplier: number,
	fogEndMultiplier: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	colorShiftBottom: Color3,
	tint: Color3,
	air: Color3, -- Atmosphere colour, and the fog
	airDecay: Color3,
	clouds: Color3, -- Terrain clouds: left white they glow as pale sheets in the dark
	seasonShare: number, -- 0 to 1: how much of the season's own colours shows through
	saturationDelta: number,
	exposureDelta: number, -- on top of the daytime exposure: night is dark blue, but the ground stays readable
	sunRaysDelta: number,
	lampLevel: number,
	soundBed: string,
	transitionSeconds: number,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- D29, the warm day: added after the season's colours are mixed in, so every season gets the same shift. Colours are
-- in 0-255 steps. It applies in full to the four day phases and fades out into dawn and dusk.
local DAY_LOOK = {
	colors = {
		ambient = { 6, 3, 1 },
		outdoorAmbient = { 6, 6, 10 },
		colorShiftTop = { 0, -20, -62 },
		tint = { 0, -3, -14 },
		atmosphereColor = { 9, 1, -25 },
		fogColor = { 9, 1, -25 },
		atmosphereDecay = { 8, 14, 6 },
	},
	numbers = { saturation = -0.06, contrast = 0.02, atmosphereDensity = 0.01, bloom = -0.03 },
}
local DAY_PHASES = { pagi = true, dhuha = true, siang_bolong = true, sore = true }

-- Ordered by game hour. Gaps between `finish` and the next `start` blend; malam wraps to
-- dini_hari across midnight. Night keeps a floor on brightness/fogEnd so paths stay readable.
local PHASES: { Phase } = {
	{
		id = "dini_hari",
		labelKey = "phase_dini_hari",
		start = 1.0,
		finish = 3.5,
		brightnessMultiplier = 0.6,
		fogEndMultiplier = 0.55,
		ambient = rgb(70, 80, 122),
		outdoorAmbient = rgb(97, 113, 162),
		colorShiftTop = rgb(109, 138, 208),
		colorShiftBottom = rgb(58, 62, 86),
		tint = rgb(205, 216, 244),
		air = rgb(38, 50, 92),
		airDecay = rgb(22, 30, 62),
		clouds = rgb(70, 80, 112),
		seasonShare = 0.1,
		saturationDelta = -0.1,
		exposureDelta = 0.32,
		sunRaysDelta = -0.02,
		lampLevel = 0.6,
		soundBed = "bed_dini_hari",
		transitionSeconds = 30,
	},
	{
		id = "subuh",
		labelKey = "phase_subuh",
		start = 4.0,
		finish = 5.5,
		brightnessMultiplier = 0.75,
		fogEndMultiplier = 0.6,
		ambient = rgb(94, 98, 132),
		outdoorAmbient = rgb(148, 142, 176),
		colorShiftTop = rgb(170, 150, 190),
		colorShiftBottom = rgb(92, 80, 96),
		tint = rgb(228, 222, 240),
		air = rgb(150, 132, 160),
		airDecay = rgb(214, 140, 110),
		clouds = rgb(170, 160, 190),
		seasonShare = 0.15,
		saturationDelta = -0.05,
		exposureDelta = 0.5,
		sunRaysDelta = 0,
		lampLevel = 0.4,
		soundBed = "bed_subuh",
		transitionSeconds = 30,
	},
	{
		id = "pagi",
		labelKey = "phase_pagi",
		start = 6.0,
		finish = 9.5,
		brightnessMultiplier = 0.92,
		fogEndMultiplier = 0.85,
		ambient = rgb(92, 90, 92),
		outdoorAmbient = rgb(128, 124, 122),
		colorShiftTop = rgb(255, 226, 186),
		colorShiftBottom = rgb(112, 104, 96),
		tint = rgb(252, 243, 228),
		air = rgb(214, 216, 224),
		airDecay = rgb(180, 170, 170),
		clouds = rgb(252, 242, 232),
		seasonShare = 0.4,
		saturationDelta = 0.02,
		exposureDelta = 0.05,
		sunRaysDelta = 0.02,
		lampLevel = 0,
		soundBed = "bed_pagi",
		transitionSeconds = 25,
	},
	{
		id = "dhuha",
		labelKey = "phase_dhuha",
		start = 10.0,
		finish = 11.5,
		brightnessMultiplier = 1.0,
		fogEndMultiplier = 1.0,
		ambient = rgb(94, 92, 92),
		outdoorAmbient = rgb(132, 130, 130),
		colorShiftTop = rgb(255, 246, 226),
		colorShiftBottom = rgb(122, 116, 108),
		tint = rgb(255, 250, 240),
		air = rgb(196, 218, 244),
		airDecay = rgb(106, 156, 224),
		clouds = rgb(255, 255, 255),
		seasonShare = 0.5,
		saturationDelta = 0,
		exposureDelta = 0,
		sunRaysDelta = 0.02,
		lampLevel = 0,
		soundBed = "bed_dhuha",
		transitionSeconds = 25,
	},
	{
		id = "siang_bolong",
		labelKey = "phase_siang_bolong",
		start = 12.0,
		finish = 14.5,
		brightnessMultiplier = 1.05,
		fogEndMultiplier = 1.05,
		ambient = rgb(98, 96, 94),
		outdoorAmbient = rgb(138, 136, 134),
		colorShiftTop = rgb(255, 250, 238),
		colorShiftBottom = rgb(128, 122, 114),
		tint = rgb(253, 250, 242),
		air = rgb(200, 220, 244),
		airDecay = rgb(116, 162, 224),
		clouds = rgb(255, 255, 255),
		seasonShare = 0.4,
		saturationDelta = -0.08,
		exposureDelta = 0,
		sunRaysDelta = -0.02,
		lampLevel = 0,
		soundBed = "bed_siang",
		transitionSeconds = 35,
	},
	{
		id = "sore",
		labelKey = "phase_sore",
		start = 15.0,
		finish = 17.5,
		brightnessMultiplier = 1.0,
		fogEndMultiplier = 0.95,
		ambient = rgb(96, 86, 82),
		outdoorAmbient = rgb(132, 120, 112),
		colorShiftTop = rgb(255, 220, 164),
		colorShiftBottom = rgb(120, 106, 94),
		tint = rgb(255, 238, 212),
		air = rgb(214, 206, 206),
		airDecay = rgb(150, 140, 160),
		clouds = rgb(255, 244, 228),
		seasonShare = 0.7,
		saturationDelta = 0.02,
		exposureDelta = 0,
		sunRaysDelta = 0.04,
		lampLevel = 0,
		soundBed = "bed_sore",
		transitionSeconds = 30,
	},
	{
		id = "maghrib",
		labelKey = "phase_maghrib",
		start = 17.75,
		finish = 18.5,
		brightnessMultiplier = 0.7,
		fogEndMultiplier = 0.7,
		ambient = rgb(97, 82, 113),
		outdoorAmbient = rgb(133, 109, 138),
		colorShiftTop = rgb(255, 132, 96),
		colorShiftBottom = rgb(112, 78, 98),
		tint = rgb(250, 214, 204),
		air = rgb(196, 128, 136),
		airDecay = rgb(220, 104, 72),
		clouds = rgb(170, 125, 140),
		seasonShare = 0.1,
		saturationDelta = 0.04,
		exposureDelta = 0.15,
		sunRaysDelta = 0.02,
		lampLevel = 0.5,
		soundBed = "bed_maghrib",
		transitionSeconds = 20,
	},
	{
		id = "malam",
		labelKey = "phase_malam",
		start = 19.0,
		finish = 23.5,
		brightnessMultiplier = 0.68,
		fogEndMultiplier = 0.6,
		ambient = rgb(70, 80, 122),
		outdoorAmbient = rgb(97, 113, 162),
		colorShiftTop = rgb(109, 138, 208),
		colorShiftBottom = rgb(64, 68, 94),
		tint = rgb(210, 220, 246),
		air = rgb(72, 92, 146),
		airDecay = rgb(44, 58, 104),
		clouds = rgb(70, 80, 112),
		seasonShare = 0.1,
		saturationDelta = -0.12,
		exposureDelta = 0.32,
		sunRaysDelta = -0.02,
		lampLevel = 1,
		soundBed = "bed_malam",
		transitionSeconds = 30,
	},
}

DayCycle.PHASES = PHASES

local BY_ID: { [string]: Phase } = {}
for _, phase in ipairs(DayCycle.PHASES) do
	BY_ID[phase.id] = phase
end

local NIGHT = {
	dini_hari = true,
	subuh = true,
	maghrib = true,
	malam = true,
}

local LIGHT_BUDGET = {
	Rendah = { maxLights = 6, shadowLights = 0 },
	Sedang = { maxLights = 12, shadowLights = 2 },
	Tinggi = { maxLights = 24, shadowLights = 6 },
}

local DEFAULT_BASE = {
	clockTime = DayCycle.OFF_CLOCK,
	brightness = 2,
	fogEnd = 2000,
	fogColor = rgb(240, 220, 200),
	atmosphereDensity = 0.12,
	atmosphereHaze = 0.5,
	cloudCover = 0.5,
	contrast = 0.05,
	bloom = 0.2,
	saturation = 0.1,
	sunRays = 0.05,
}

-- phase field -> preset field(s) it grades
local COLOR_FIELDS = {
	ambient = { "ambient" },
	outdoorAmbient = { "outdoorAmbient" },
	colorShiftTop = { "colorShiftTop" },
	colorShiftBottom = { "colorShiftBottom" },
	tint = { "tint" },
	air = { "atmosphereColor", "fogColor" },
	airDecay = { "atmosphereDecay" },
	clouds = { "cloudColor" },
}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function numberOr(value: any, fallback: number): number
	return if finite(value) then value else fallback
end

local function cleanElapsed(value: any): number
	return if finite(value) and value >= 0 then value else 0
end

local function lerp(a: number, b: number, alpha: number): number
	return a + (b - a) * alpha
end

-- Component-wise so this works with the Roblox Color3 and the Lune test double alike.
local function lerpColor(a: Color3, b: Color3, alpha: number): Color3
	return Color3.new(lerp(a.R, b.R, alpha), lerp(a.G, b.G, alpha), lerp(a.B, b.B, alpha))
end

-- 0..24 game hours; nil/junk/negative values degrade to START_CLOCK.
function DayCycle.clockAt(elapsedSeconds: any): number
	if not DayCycle.ENABLED then
		return DayCycle.OFF_CLOCK
	end
	return (DayCycle.START_CLOCK + cleanElapsed(elapsedSeconds) / DayCycle.SECONDS_PER_GAME_HOUR) % 24
end

-- The phase containing this instant, or the gap to the next one. `phase` picks the nearer
-- neighbour, which is the one callers should use for lamps, sound and labels.
function DayCycle.segmentAt(elapsedSeconds: any): { from: string, to: string, alpha: number, phase: string }
	local clock = DayCycle.clockAt(elapsedSeconds)
	for _, phase in ipairs(DayCycle.PHASES) do
		if clock >= phase.start and clock <= phase.finish then
			return { from = phase.id, to = phase.id, alpha = 0, phase = phase.id }
		end
	end

	local nextIndex = 1
	for index, phase in ipairs(DayCycle.PHASES) do
		if clock < phase.start then
			nextIndex = index
			break
		end
	end

	local to = DayCycle.PHASES[nextIndex]
	local from = DayCycle.PHASES[if nextIndex == 1 then #DayCycle.PHASES else nextIndex - 1]
	local gapStart = from.finish
	local gapEnd = to.start
	local span = if gapEnd > gapStart then gapEnd - gapStart else gapEnd + 24 - gapStart
	local travelled = if clock >= gapStart then clock - gapStart else clock + 24 - gapStart
	local alpha = math.clamp(span > 0 and travelled / span or 0, 0, 1)
	return {
		from = from.id,
		to = to.id,
		alpha = alpha,
		phase = if alpha < 0.5 then from.id else to.id,
	}
end

function DayCycle.phaseInfo(elapsedSeconds: any): {
	id: string,
	labelKey: string,
	soundBed: string,
	lampLevel: number,
	transitionSeconds: number,
}
	local phase = BY_ID[DayCycle.segmentAt(elapsedSeconds).phase] or DayCycle.PHASES[6]
	return {
		id = phase.id,
		labelKey = phase.labelKey,
		soundBed = phase.soundBed,
		lampLevel = phase.lampLevel,
		transitionSeconds = phase.transitionSeconds,
	}
end

function DayCycle.isNight(elapsedSeconds: any): boolean
	return NIGHT[DayCycle.segmentAt(elapsedSeconds).phase] == true
end

-- Fresh preset: clones the season/weather table, then grades clock, light, colour and lamps.
-- `seasonPreset` is never mutated; a nil/junk preset falls back to a neutral sky.
function DayCycle.presetFor(elapsedSeconds: any, seasonPreset: any, tier: any): any
	local base = if type(seasonPreset) == "table" then seasonPreset else DEFAULT_BASE
	local out = table.clone(base)
	local segment = DayCycle.segmentAt(elapsedSeconds)
	local from = BY_ID[segment.from] or DayCycle.PHASES[6]
	local to = BY_ID[segment.to] or from
	local alpha = segment.alpha
	local nearest = BY_ID[segment.phase] or from

	out.clockTime = DayCycle.clockAt(elapsedSeconds)
	out.brightness = numberOr(base.brightness, DEFAULT_BASE.brightness)
		* lerp(from.brightnessMultiplier, to.brightnessMultiplier, alpha)
	out.fogEnd = math.max(
		40,
		numberOr(base.fogEnd, DEFAULT_BASE.fogEnd) * lerp(from.fogEndMultiplier, to.fogEndMultiplier, alpha)
	)
	out.saturation =
		math.clamp(numberOr(base.saturation, 0) + lerp(from.saturationDelta, to.saturationDelta, alpha), -1, 1)
	out.sunRays = math.clamp(numberOr(base.sunRays, 0) + lerp(from.sunRaysDelta, to.sunRaysDelta, alpha), 0, 1)
	local share = lerp(from.seasonShare, to.seasonShare, alpha)
	for field, targets in COLOR_FIELDS do
		local graded = lerpColor((from :: any)[field], (to :: any)[field], alpha)
		for _, target in targets do
			local own = base[target]
			out[target] = if own then lerpColor(graded, own, share) else graded
		end
	end

	local day = lerp(if DAY_PHASES[from.id] then 1 else 0, if DAY_PHASES[to.id] then 1 else 0, alpha)
	for field, shift in DAY_LOOK.colors do
		local c = out[field]
		out[field] = Color3.new(
			math.clamp(c.R + shift[1] / 255 * day, 0, 1),
			math.clamp(c.G + shift[2] / 255 * day, 0, 1),
			math.clamp(c.B + shift[3] / 255 * day, 0, 1)
		)
	end
	for field, shift in DAY_LOOK.numbers do
		out[field] = numberOr(out[field], (DEFAULT_BASE :: any)[field]) + shift * day
	end

	local mist = math.clamp(numberOr(base.mist, 0), 0, 1)
	if mist > 0 then
		for _, field in { "atmosphereColor", "fogColor", "atmosphereDecay" } do
			local c = out[field]
			local grey = 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
			out[field] = lerpColor(c, Color3.new(grey, grey, grey), mist)
		end
		-- Rain clouds are grey and darker than fair-weather ones.
		local c = out.cloudColor
		local grey = 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
		local shade = 1 - 0.4 * mist
		local wet = lerpColor(c, Color3.new(grey, grey, grey), mist)
		out.cloudColor = Color3.new(wet.R * shade, wet.G * shade, wet.B * shade)
	end

	out.exposureDelta = lerp(from.exposureDelta, to.exposureDelta, alpha)
	out.lampLevel = math.clamp(lerp(from.lampLevel, to.lampLevel, alpha), 0, 1)
	out.soundBed = nearest.soundBed
	out.phaseId = nearest.id
	out.transitionSeconds = nearest.transitionSeconds

	local budget = if type(tier) == "string" then LIGHT_BUDGET[tier] or LIGHT_BUDGET.Sedang else LIGHT_BUDGET.Sedang
	out.maxLights = budget.maxLights
	out.shadowLights = budget.shadowLights
	return out
end

return DayCycle
