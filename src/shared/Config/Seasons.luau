--!strict
-- Seasons and weather (v2 PLAN §3.3). One global state, read by every server.
-- M0 ships the calendar fallback and the pure helpers; growth/shop effects arrive in M2,
-- and LiveConfig supplies the admin override.
--
-- Source priority: admin override -> live value -> this calendar.
-- (The live weather API hook is a later, optional change behind the same interface.)

local WorldConstants = require(script.Parent.WorldConstants)

local Seasons = {}

Seasons.musimOrder = WorldConstants.SEASON_PRESETS
Seasons.anomaliOrder = { "none", "elNino", "laNina" }
Seasons.cuacaOrder = { "cerah", "hujan", "badai", "kabut" }

-- Growth multipliers per family; used by FarmService (M2). `growth` is the season's base
-- multiplier; `growthByFamily` overrides it per crop family (PLAN §3.3).
Seasons.list = {
	hujan = {
		growth = 1.1,
		growthByFamily = { palawija = 1.25, kebun = 1.1, perkebunan = 1.05 },
		labelKey = "season_hujan",
		rain = true,
	},
	kemarau = {
		growth = 0.9,
		growthByFamily = { palawija = 0.75, kebun = 0.95, perkebunan = 1.0 },
		labelKey = "season_kemarau",
		dry = true,
	},
	pancaroba = {
		growth = 1.0,
		growthByFamily = { palawija = 1.0, kebun = 1.0, perkebunan = 1.0 },
		labelKey = "season_pancaroba",
	},
}

-- Anomalies bend growth on top of the season (El Nino dries, La Nina soaks).
Seasons.anomaliGrowth = {
	none = 1.0,
	elNino = 0.85,
	laNina = 1.1,
}

-- Seasonal risk events (v2 PLAN §3.3). Checked on harvest.
Seasons.risks = {
	banjirChance = 0.08, -- in musim hujan + weather badai/hujan, palawija can drown
	hamaChance = 0.06, -- in musim pancaroba, any crop can get pest-damaged
	elNinoFailChance = 0.08, -- in anomali elNino, crops can fail from drought
}

-- Sky presets (v2 PLAN §3.3, ART.md §5). The client merges the season preset with the weather
-- overlay and tweens Lighting towards it; nothing on the server reads these.
-- D21, toned down on 2026-12-23 ("the world is too bright"): clear, homey daylight with a mid-afternoon sun, so
-- there are real shadows and full colours. The seasons differ in softness, cloud and colour strength, not the hour.
Seasons.sky = {
	hujan = {
		clockTime = 16.1,
		brightness = 2.45,
		fogEnd = 1800,
		fogColor = Color3.fromRGB(190, 208, 228),
		ambient = Color3.fromRGB(88, 84, 86),
		outdoorAmbient = Color3.fromRGB(124, 120, 120),
		colorShiftTop = Color3.fromRGB(255, 234, 204),
		colorShiftBottom = Color3.fromRGB(110, 112, 108),
		atmosphereDensity = 0.26,
		atmosphereHaze = 1,
		atmosphereColor = Color3.fromRGB(190, 208, 228),
		atmosphereDecay = Color3.fromRGB(110, 140, 180),
		cloudCover = 0.35,
		tint = Color3.fromRGB(255, 243, 226),
		saturation = 0.06,
		contrast = 0.1,
		bloom = 0.15,
		sunRays = 0.02,
	},
	kemarau = {
		clockTime = 15.9,
		brightness = 2.6,
		fogEnd = 3500,
		fogColor = Color3.fromRGB(216, 224, 236),
		ambient = Color3.fromRGB(96, 87, 80),
		outdoorAmbient = Color3.fromRGB(134, 124, 114),
		colorShiftTop = Color3.fromRGB(255, 230, 190),
		colorShiftBottom = Color3.fromRGB(128, 112, 96),
		atmosphereDensity = 0.2,
		atmosphereHaze = 0.6,
		atmosphereColor = Color3.fromRGB(206, 220, 240),
		atmosphereDecay = Color3.fromRGB(120, 160, 215),
		cloudCover = 0.35,
		tint = Color3.fromRGB(255, 240, 218),
		saturation = 0.08,
		contrast = 0.1,
		bloom = 0.15,
		sunRays = 0.06,
	},
	pancaroba = {
		clockTime = 16,
		brightness = 2.5,
		fogEnd = 3500,
		fogStart = 200,
		fogColor = Color3.fromRGB(202, 220, 242),
		ambient = Color3.fromRGB(92, 86, 83),
		outdoorAmbient = Color3.fromRGB(129, 122, 117),
		colorShiftTop = Color3.fromRGB(255, 232, 197),
		colorShiftBottom = Color3.fromRGB(120, 112, 100),
		atmosphereDensity = 0.24,
		atmosphereHaze = 0.8,
		atmosphereColor = Color3.fromRGB(196, 218, 244),
		atmosphereDecay = Color3.fromRGB(106, 156, 224),
		atmosphereGlare = 0.3,
		cloudCover = 0.35,
		tint = Color3.fromRGB(255, 242, 222),
		saturation = 0.07,
		contrast = 0.1,
		bloom = 0.15,
		sunRays = 0.05,
	},
}

-- Weather overlays on top of the season preset. brightness/fogEnd/sunRays are multipliers;
-- cloudCover/atmosphereDensity/atmosphereHaze/saturation are additive and clamped in skyFor.
Seasons.cuacaSky = {
	cerah = { brightness = 1.0, cloudCover = 0.15 },
	hujan = {
		brightness = 0.8,
		fogEnd = 0.7,
		cloudCover = 0.4,
		atmosphereDensity = 0.06,
		saturation = -0.08,
		sunRays = 0.1,
		mist = 0.45,
	},
	badai = {
		brightness = 0.55,
		fogEnd = 0.45,
		cloudCover = 1,
		atmosphereDensity = 0.2,
		saturation = -0.12,
		sunRays = 0,
		mist = 0.6,
	},
	kabut = {
		brightness = 0.85,
		fogEnd = 0.4,
		atmosphereDensity = 0.25,
		atmosphereHaze = 2,
		saturation = -0.08,
		sunRays = 0.5,
		mist = 0.85,
	},
}

Seasons.weatherSeconds = 360 -- how long one spell of weather lasts: about four in a game day
Seasons.openingSeconds = 420 -- a new server opens under a clear sky: the first look at the village is never fog (D21, D42)

-- Weighted weather table per season. `roll` is a number in [0, 1) — pass math.random()
-- in game, or a fixed value in tests.
Seasons.weatherWeights = {
	hujan = { cerah = 0.22, hujan = 0.58, badai = 0.12, kabut = 0.08 },
	kemarau = { cerah = 0.70, hujan = 0.06, badai = 0.02, kabut = 0.22 },
	pancaroba = { cerah = 0.38, hujan = 0.32, badai = 0.12, kabut = 0.18 },
}

function Seasons.isMusim(value: any): boolean
	return type(value) == "string" and Seasons.list[value] ~= nil
end

function Seasons.isAnomali(value: any): boolean
	return type(value) == "string" and table.find(Seasons.anomaliOrder, value) ~= nil
end

function Seasons.isCuaca(value: any): boolean
	return type(value) == "string" and table.find(Seasons.cuacaOrder, value) ~= nil
end

-- Roughly Nov-Mar hujan, May-Sep kemarau, the rest pancaroba (PLAN §3.3).
function Seasons.forMonth(month: number): string
	if month >= 11 or month <= 3 then
		return "hujan"
	elseif month >= 5 and month <= 9 then
		return "kemarau"
	end
	return "pancaroba"
end

function Seasons.fromUnix(timestamp: number): string
	local ok, date = pcall(function()
		return os.date("*t", timestamp)
	end)
	if ok and type(date) == "table" and type(date.month) == "number" then
		return Seasons.forMonth(date.month)
	end
	return "pancaroba"
end

-- Pure weighted pick: pass `math.random()` (or a fixture) as `roll`.
function Seasons.rollWeather(musim: string, roll: number?): string
	local weights = Seasons.weatherWeights[musim] or Seasons.weatherWeights.pancaroba
	local point = math.clamp(roll or math.random(), 0, 0.999999)
	local total = 0
	for _, cuaca in Seasons.cuacaOrder do
		total += weights[cuaca] or 0
		if point < total then
			return cuaca
		end
	end
	return "cerah"
end

-- Growth multiplier for one crop family. `anomaly` is optional (LiveConfig supplies it).
function Seasons.growth(musim: string?, family: string?, anomaly: string?): number
	local season = Seasons.list[musim or ""] or Seasons.list.pancaroba
	local byFamily = season.growthByFamily
	local base = (byFamily and family and byFamily[family]) or season.growth or 1
	local anomalyMultiplier = Seasons.anomaliGrowth[anomaly or "none"] or 1
	return math.clamp(base * anomalyMultiplier, 0.5, 2)
end

-- Season preset merged with the weather overlay, ready for the client's Lighting tween.
function Seasons.skyFor(musim: string?, cuaca: string?): any
	local base = Seasons.sky[musim or ""] or Seasons.sky.pancaroba
	local overlay = Seasons.cuacaSky[cuaca or ""] or Seasons.cuacaSky.cerah
	local out = table.clone(base)
	out.brightness = (base.brightness or 1) * (overlay.brightness or 1)
	out.fogEnd = math.max(40, (base.fogEnd or 500) * (overlay.fogEnd or 1))
	out.cloudCover = math.clamp((base.cloudCover or 0) + (overlay.cloudCover or 0), 0, 1)
	out.atmosphereDensity = math.clamp((base.atmosphereDensity or 0) + (overlay.atmosphereDensity or 0), 0, 1)
	out.atmosphereHaze = math.clamp((base.atmosphereHaze or 0) + (overlay.atmosphereHaze or 0), 0, 10)
	out.saturation = math.clamp((base.saturation or 0) + (overlay.saturation or 0), -1, 1)
	out.sunRays = math.clamp((base.sunRays or 0) * (overlay.sunRays or 1), 0, 1)
	out.mist = overlay.mist or 0 -- 0 to 1: how grey the air is (DayCycle), whatever colour the hour gives it
	return out
end

return Seasons
