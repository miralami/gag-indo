-- SeasonService: turns the global LiveConfig runtime into farming numbers and client hints.
--
-- Ownership: LiveConfig owns the season/weather document and resolves it (override -> calendar);
-- this service owns nothing but the mapping from that state to growth seconds and attribute
-- mirrors. FarmService asks for growth at plant time; the client reads the attributes and the
-- shared Config/Seasons presets for sky and labels.
--
-- Start order: after LiveConfig, before FarmService's first plant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Seasons = require(Shared.Config.Seasons)
local Tanah = require(Shared.Config.Tanah)
local DayCycle = require(Shared.World.DayCycle)

local LiveConfig = require(script.Parent.Parent.Live.LiveConfig)

local SeasonService = {}

function SeasonService.runtime(): any
	return LiveConfig.getRuntime()
end

function SeasonService.musim(): string
	return SeasonService.runtime().musim
end

function SeasonService.cuaca(): string
	return SeasonService.runtime().cuaca
end

function SeasonService.anomali(): string
	return SeasonService.runtime().anomali
end

-- Seconds since this server's clock read 16:00 (D19); 0 while the day cycle is off.
function SeasonService.dayElapsed(): number
	local start = ReplicatedStorage:GetAttribute(DayCycle.START_ATTRIBUTE)
	if not DayCycle.ENABLED or type(start) ~= "number" then
		return 0
	end
	return math.max(0, Workspace:GetServerTimeNow() - start)
end

-- Do the plants need watering now (Config/Tanah)?
function SeasonService.dry(): boolean
	local runtime = SeasonService.runtime()
	return Tanah.kering(runtime.musim, runtime.anomali)
end

-- Somebody set the season by hand in Studio (F2) to look at it: then it holds for a newcomer too.
function SeasonService.trying(): boolean
	local runtime = SeasonService.runtime()
	return RunService:IsStudio() and (runtime.seasonSource == "override" or runtime.anomali == "elNino")
end

local function growthIn(runtime: any, family: string?, watered: boolean?): number
	local season = Seasons.growth(runtime.musim, family, runtime.anomali)
	return if Tanah.kering(runtime.musim, runtime.anomali) then Tanah.tumbuh(season, watered == true) else season
end

-- Growth multiplier for one family today (season + anomaly); `watered` only matters in the dry.
function SeasonService.growth(family: string?, watered: boolean?): number
	return growthIn(SeasonService.runtime(), family, watered)
end

-- Real growing time for a crop: the config seconds divided by today's growth multiplier.
-- Never below 5 s, so a stacked buff can't make crops instant.
function SeasonService.growSeconds(baseSeconds: number, family: string?, watered: boolean?): number
	return math.max(5, math.floor(baseSeconds / SeasonService.growth(family, watered) + 0.5))
end

local function publish(runtime)
	for _, familyId in Crops.familyOrder do
		ReplicatedStorage:SetAttribute("Growth_" .. familyId, growthIn(runtime, familyId))
	end
end

function SeasonService.start()
	publish(LiveConfig.getRuntime())
	-- The day of this server starts now, at 16:00 (D19); every client reads the same clock from it.
	ReplicatedStorage:SetAttribute(DayCycle.START_ATTRIBUTE, Workspace:GetServerTimeNow())
	LiveConfig.onChanged(function(_, runtime)
		publish(runtime)
	end)
end

return SeasonService
