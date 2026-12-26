--!strict
-- Pembukaan: the film a new player sees once (owner, 2026-12-26, D45). Still pictures of the village, a ride in the angkot with
-- people who know everything about you, and you are put down at your own farm, where the tutorial begins.
-- This is the script and the cameras; client/World/Bioskop plays it. Words: Shared/Strings, `buka_*`.
--
-- A shot: `kind` says where the camera is.
--   desa     from `from` to `to`, looking at `look` (studs in the world): slow, almost still
--   lewat    beside the road; the angkot drives past
--   dalam    inside the angkot, in its own frame (z ahead, x to the left); the village goes by outside
--   turun    at the farm's gate, the angkot leaves
-- `lines`: who speaks (`who`, nil is the narrator) and the key of the words. `seconds` is for a shot without words.

export type Line = { who: string?, key: string }
export type Shot = {
	id: string,
	kind: string,
	from: { number }?,
	to: { number }?,
	look: { number }?,
	fov: number?,
	seconds: number?,
	lines: { Line }?,
}

local Pembukaan = {}

Pembukaan.enabled = true
Pembukaan.FLAG = "pembukaan" -- in the save: story.flags
Pembukaan.ATTRIBUTE = "Pembukaan" -- on the player: true while the film is still to be seen
Pembukaan.clock = 6.6 -- the hour of the film, on this player's screen only

-- Everybody in the angkot. `at`: seat in the angkot's frame, on the bench; `turn`: which way they look, 180 is ahead.
Pembukaan.cast = {
	sopir = { template = "R8_bapak_ojek", pose = "duduk+diam", at = { -1.9, 2.95, 4.2 }, turn = 180 },
	ibu = { template = "R8_ibu_warung", pose = "duduk+ngobrol", at = { 2.55, 2.95, -1.4 }, turn = 90 },
	bapak = { template = "R7_petani", pose = "duduk+diam", at = { 2.55, 2.95, -4.4 }, turn = 90 },
	kamu = { pose = "duduk+diam", at = { -2.55, 2.95, -2.8 }, turn = -90 },
} :: { [string]: { template: string?, pose: string, at: { number }, turn: number } }

Pembukaan.shots = {
	{
		id = "jalan",
		kind = "desa",
		from = { -358, 5.5, 2 },
		to = { -356, 6.5, -5 },
		look = { -338, 11, -80 },
		fov = 55,
		lines = { { key = "buka_jalan" } },
	},
	{
		id = "pasar",
		kind = "desa",
		from = { 16, 8, -64 },
		to = { 10, 8.6, -62 },
		look = { -6, 10, 20 },
		fov = 58,
		lines = { { key = "buka_pasar" } },
	},
	{
		id = "polsek",
		kind = "desa",
		from = { 166, 7.5, 160 },
		to = { 161, 6.5, 158 },
		look = { 131, 6, 156 },
		fov = 50,
		lines = { { key = "buka_polsek" } },
	},
	{ id = "lewat", kind = "lewat", fov = 60, lines = { { who = "sopir", key = "buka_kiri" } } },
	{
		id = "kabin",
		kind = "dalam",
		from = { 0.2, 6.4, -7.2 },
		look = { -0.4, 4.9, 3 },
		fov = 68,
		lines = { { who = "sopir", key = "buka_baru" }, { who = "ibu", key = "buka_warisan" } },
	},
	{
		id = "bapak",
		kind = "dalam",
		from = { -2.2, 5.6, 0.6 },
		look = { 2.4, 4.9, -3.6 },
		fov = 56,
		lines = {
			{ who = "bapak", key = "buka_utang" },
			{ who = "ibu", key = "buka_paket" },
		},
	},
	{
		id = "kamu",
		kind = "dalam",
		from = { 2.3, 5.7, -0.6 },
		look = { -2.4, 4.8, -3 },
		fov = 54,
		lines = { { who = "kamu", key = "buka_diam" } },
	},
	{
		id = "sopir",
		kind = "dalam",
		from = { 1.6, 6.1, 0.4 },
		look = { -1.6, 5.2, 4.6 },
		fov = 56,
		lines = { { who = "sopir", key = "buka_resep" }, { who = "bapak", key = "buka_polisi" } },
	},
	{
		id = "pinjol",
		kind = "dalam",
		from = { -2.2, 5.6, 0.6 },
		look = { 2.4, 4.9, -3.6 },
		fov = 52,
		lines = { { who = "ibu", key = "buka_puasa" }, { who = "bapak", key = "buka_bunga" } },
	},
	{
		id = "turun",
		kind = "turun",
		fov = 60,
		lines = { { who = "sopir", key = "buka_sampai" }, { who = "ibu", key = "buka_titip" } },
	},
	{ id = "kebun", kind = "kebun", fov = 62, lines = { { key = "buka_kebun" } } },
} :: { Shot }

-- Seconds a line stays when nobody taps: time to read it twice as fast as it is spoken.
function Pembukaan.readSeconds(text: string): number
	return math.clamp(1.4 + #text * 0.055, 2.2, 6.5)
end

-- Who gets to see it: somebody who has not planted anything yet and has not seen it.
function Pembukaan.due(data: any): boolean
	if not Pembukaan.enabled or type(data) ~= "table" then
		return false
	end
	local story, tutorial = data.story, data.tutorial
	local flags = type(story) == "table" and story.flags
	if type(flags) == "table" and flags[Pembukaan.FLAG] == true then
		return false
	end
	return type(tutorial) == "table" and tutorial.step == 1 and (tonumber(data.lifetimeEarned) or 0) == 0
end

return Pembukaan
