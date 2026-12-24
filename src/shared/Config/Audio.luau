--!strict
-- Sound registry (v2 PLAN §3.1). Every id stays `0` until a licensed asset exists.
--
-- `client/Audio.luau` reads this table, creates a Sound for every entry with `id > 0` and
-- silently skips the rest — so shipping with no audio is a data state, not a code change.
-- Licensing (D8): use Roblox's licensed catalogue, original recordings or generated music whose
-- terms allow commercial use. Do not upload commercial tracks.
--
--   group   music | ambience | ui | sting
--   looped  music and ambience loop; ui and stings play once
--   volume  0..1, multiplied by the group volume

local Audio = {}

-- One entry per sound id. `looped` is optional because ui/sting entries play once; strict mode
-- needs the optional marker so the heterogeneous rows all share one type.
type SoundDef = {
	group: string,
	id: number,
	looped: boolean?,
	volume: number,
}

Audio.groups = {
	music = 0.45,
	ambience = 0.5,
	ui = 0.7,
	sting = 0.85,
}

Audio.defaultMusic = "music_desa"

-- Music per hub. The client switches when the player enters a `MusicZone`-tagged part that
-- carries a `Music` attribute naming one of these keys.
Audio.areas = {
	desa = "music_desa",
	pasar = "music_pasar",
	sawah = "music_sawah",
	hutan = "music_hutan",
}

-- Ambience follows the `Cuaca` attribute published by SeasonService.
Audio.weather = {
	cerah = "ambience_cerah",
	hujan = "ambience_hujan",
	badai = "ambience_badai",
	kabut = "ambience_kabut",
}

-- Dry weather gives way to the hour: crickets at night, roosters at dawn (D19). Rain and storm always win. The adzan has
-- no player here yet: it needs its on/off setting first (DAY_CYCLE.md, Q2).
Audio.phaseAmbience = { malam = "jangkrik", dini_hari = "jangkrik", subuh = "ayam" }

-- A rooster near the player crows from where it stands (World/Chickens). It borrows the dawn bed: `crows` are the seconds
-- of the two crows inside that recording. Distances in studs, waits in seconds. `enabled = false` silences them.
Audio.rooster = {
	enabled = true,
	sound = "ayam",
	crows = { { 3.1, 6.1 }, { 16.6, 18.5 } },
	volume = 0.6,
	within = 40, -- of the player's character
	fullWithin = 8,
	silentAt = 70,
	firstWait = { 1, 3 }, -- after coming near
	wait = { 10, 22 }, -- between crows
}

function Audio.ambienceFor(cuaca: any, phase: any): string?
	local key = if type(cuaca) == "string" then Audio.weather[cuaca] else nil
	if cuaca == "hujan" or cuaca == "badai" then
		return key
	end
	return (if type(phase) == "string" then Audio.phaseAmbience[phase] else nil) or key
end

Audio.sounds = {
	-- music
	-- IDs below come from the Creator Store audio search, free, each loaded in Studio on 2026-11-14
	-- (IsLoaded true). Sources and licence notes: docs/v2/visual/art/ASSET_MANIFEST.md.
	music_desa = { group = "music", id = 83077123902599, looped = true, volume = 0.35 }, -- Gamelan Resonance Field
	music_pasar = { group = "music", id = 135973738646382, looped = true, volume = 0.35 }, -- Golden Gamelan
	music_sawah = { group = "music", id = 86852459187485, looped = true, volume = 0.3 },
	music_hutan = { group = "music", id = 117456584124631, looped = true, volume = 0.3 },

	-- ambience
	ambience_cerah = { group = "ambience", id = 9112748018, looped = true, volume = 0.25 }, -- Birds And Cicadas 2 (SFX)
	ambience_hujan = { group = "ambience", id = 9112853422, looped = true, volume = 0.35 },
	ambience_badai = { group = "ambience", id = 9112853563, looped = true, volume = 0.45 },
	ambience_kabut = { group = "ambience", id = 9112826489, looped = true, volume = 0.25 },

	-- day-cycle time-of-day beds (decision D19, not played yet). Built in REAPER from Wikimedia
	-- Commons recordings (tools/audio/sound_build.py, sources and licences in assets/audio/SOURCES.md)
	-- and uploaded on 2026-12-11. `adzan` is deliberately LOW and can be switched off via
	-- Shared.Settings.AdzanSetting.
	ayam = { group = "ambience", id = 73395801742780, looped = true, volume = 0.3 },
	bedug = { group = "ambience", id = 90019162712041, looped = true, volume = 0.3 },
	kentongan = { group = "ambience", id = 89066378329771, looped = true, volume = 0.25 },
	jangkrik = { group = "ambience", id = 114281460472147, looped = true, volume = 0.2 },
	adzan = { group = "ambience", id = 136824620490197, looped = true, volume = 0.12 },

	-- ui
	ui_click = { group = "ui", id = 88442833509532, volume = 0.5 },
	ui_open = { group = "ui", id = 17779566040, volume = 0.5 },
	ui_close = { group = "ui", id = 72264591133889, volume = 0.5 },
	ui_buy = { group = "ui", id = 133570405319995, volume = 0.6 },
	ui_sell = { group = "ui", id = 135483737426662, volume = 0.6 },

	-- stings
	sting_rare = { group = "sting", id = 4612374393, volume = 0.7 },
	sting_sultan = { group = "sting", id = 103516326607012, volume = 0.9 },
	sting_almanak = { group = "sting", id = 4612374495, volume = 0.7 },
	sting_rankup = { group = "sting", id = 3120909354, volume = 0.8 },
	sting_raid = { group = "sting", id = 127714289075929, volume = 1.0 },
	sting_jail = { group = "sting", id = 127714289075929, volume = 0.8 },
} :: { [string]: SoundDef }

function Audio.exists(key: any): boolean
	return type(key) == "string" and Audio.sounds[key] ~= nil
end

-- True when at least one entry has a real Roblox asset id.
function Audio.configured(): boolean
	for _, def in Audio.sounds do
		if type(def.id) == "number" and def.id > 0 then
			return true
		end
	end
	return false
end

return Audio
