--!nonstrict
-- Pembukaan: the film a new player sees once (owner, 2026-12-26, D45; the long version from the storyboard they approved the same
-- day). The village wakes up, a ride in the angkot with people who know everything about you, a policeman who drinks coffee, and
-- you are put down at your own farm, where the tutorial begins. This is the script and the cameras; client/World/Bioskop plays it,
-- shared/RelKamera moves the camera. Words: Shared/Strings, `buka_*`.
--
-- A shot: `at` is the frame its numbers are counted in.
--   dunia    studs in the world
--   angkot   the angkot, driving or not: x to the left, y up, z ahead; its middle is 0, its nose at 8.8
--   jalan    the same frame, but standing still on the road at the car's `anchor`
--   kamu     the player at their farm: x to the right, z behind them, y from the ground
-- `keys`: the camera (RelKamera). A line may have `keys` of its own: a cut to another angle while the shot goes on.
-- and a `pose` for who says it. `from` and `look` are three numbers, or a name: the head of somebody in `cast`, "aku" (your real self at the farm) or "kerb"
--   (a clear place beside the road).
-- `car`: `anchor` on the road, `from` studs before it, `speed`; `stop` it brakes for the anchor; `keep` it drives on as it was;
--   `go` it leaves at the last line. `people`: who else is there, and where. `hidden`: who is not to be seen.
-- `hold`: studs that always fill the picture, whatever the distance (the dolly zoom). `shake`: how much the hand holds the camera.
-- `sharp`: the lens blurs what is before and behind what it looks at. `black`: it begins from black; otherwise a hard cut.
-- `wait`: seconds before the first words. `seconds`: the least it stays.

local RelKamera = require(script.Parent.Parent.RelKamera)

export type Place = { number }
export type Role = { template: string?, village: string?, pose: string, talk: string?, at: Place?, turn: number? }
export type Line = { who: string?, key: string, keys: { RelKamera.Key }?, pose: string? }
export type Shot = {
	id: string,
	at: string,
	keys: { RelKamera.Key },
	flow: boolean?,
	lines: { Line }?,
	car: { anchor: string?, from: number?, speed: number?, stop: boolean?, keep: boolean?, go: boolean? }?,
	people: { [string]: { at: Place, turn: number, pose: string? } }?,
	hidden: { string }?,
	hold: number?,
	shake: number?,
	sharp: boolean?,
	black: boolean?,
	phone: boolean?,
	logo: number?,
	wait: number?,
	seconds: number?,
}

local Pembukaan = {}

Pembukaan.enabled = true
Pembukaan.FLAG = "pembukaan" -- in the save: story.flags
Pembukaan.ATTRIBUTE = "Pembukaan" -- on the player: true while the film is still to be seen
Pembukaan.clock = 6.6 -- the hour of the film, on this player's screen only

-- The music, made by the owner: one piece under the whole film, another one for the title. 0: not there yet, the film is silent.
Pembukaan.music = { film = 93549557624039, title = 0, volume = 0.5 }

-- Everybody in it. `at`: seat in the angkot, on the bench; `turn`: which way they look, 180 is ahead. `village`: a copy of
-- somebody who stands in the map; they are only there in shots that name them in `people`.
Pembukaan.cast = {
	sopir = {
		template = "R8_bapak_ojek",
		pose = "duduk+setir",
		talk = "duduk+setir",
		at = { -1.85, 3.2, 3.9 },
		turn = 180,
	},
	ibu = {
		template = "R8_ibu_warung",
		pose = "duduk+diam",
		talk = "duduk+ngobrol",
		at = { 2.4, 3.2, -2.5 },
		turn = 90,
	},
	bapak = { template = "R7_petani", pose = "duduk+diam", talk = "duduk+ngobrol", at = { 2.4, 3.2, -5.1 }, turn = 90 },
	kamu = { pose = "duduk+diam", at = { -2.4, 3.2, -3.8 }, turn = -90 },
	polisi = { village = "R7_polisi", pose = "berdiri+diam", talk = "berdiri+ngobrol" },
	rt = { village = "R7_pak_rt", pose = "berdiri+diam", talk = "berdiri+ngobrol" },
} :: { [string]: Role }

-- Where on its road the angkot is: the point of the road nearest to these. `gerbang` is the player's own gate.
Pembukaan.anchors = { lewat = { -364, -34 }, desa = { -340, -150 }, cegat = { -365, -104 } } :: { [string]: Place }

local shots: { Shot } = {
	-- The village wakes up ------------------------------------------------------------------------------------------------------
	{ -- from between the grass, up and over the fields
		id = "jalan",
		at = "dunia",
		black = true,
		flow = true,
		sharp = true,
		keys = {
			{ t = 0, from = { -349, 3.3, 4 }, look = { -343, 5.2, -40 }, fov = 34 },
			{ t = 0.4, from = { -350, 4.6, 7 }, look = { -338, 8, -60 }, fov = 44 },
			{ t = 1, from = { -352, 21, 16 }, look = { -326, 22, -100 }, fov = 58 },
		},
		lines = { { key = "buka_jalan" } },
	},
	{ -- a bird that is late for the market: down from the sky and through the gate
		id = "pasar",
		at = "dunia",
		flow = true,
		keys = {
			{ t = 0, from = { -62, 40, -148 }, look = { 0, 10, -40 }, fov = 62, roll = -14 },
			{ t = 0.45, from = { -28, 23, -90 }, look = { 0, 7, -30 }, fov = 74, roll = 9 },
			{ t = 0.7, from = { 0, 6, -44 }, look = { 0, 6.5, 0 }, fov = 84, roll = 0 },
			{ t = 1, from = { -2, 6.4, -22 }, look = { -5, 8.5, 24 }, fov = 66, roll = 3 },
		},
		lines = { { key = "buka_pasar" } },
	},
	{ -- dolly zoom: he stays as he is, the world behind him comes closer
		id = "polsek",
		at = "dunia",
		hold = 9,
		keys = {
			{ t = 0, from = { 138.5, 5.6, 157 }, look = { 129.5, 5.4, 157 } },
			{ t = 1, from = { 168, 7, 157.6 }, look = { 129.5, 5.4, 157 } },
		},
		lines = { { key = "buka_polsek" } },
	},
	{ -- nothing moves, because nothing moves here; then the lens jumps to the year
		id = "proyek",
		at = "dunia",
		seconds = 5.4,
		keys = {
			{ t = 0, from = { 37, 6.2, -241 }, look = { 42, 13, -289 }, fov = 40 },
			{ t = 0.72, fov = 38 },
			{ t = 0.76, look = { 42, 7.1, -289 }, fov = 11 },
			{ t = 1, fov = 10.4 },
		},
		lines = { { key = "buka_proyek" } },
	},
	-- In the angkot -------------------------------------------------------------------------------------------------------------
	{ -- the camera lies on the road and the angkot drives over it
		id = "lewat",
		at = "jalan",
		black = true,
		car = { anchor = "lewat", from = -62, speed = 27 },
		seconds = 4.6,
		shake = 0.5,
		keys = {
			{ s = 0, from = { 0.3, 0.75, 0 }, look = { 0, 3.4, -30 }, fov = 72 },
			{ s = 2.2, fov = 84 },
			{ s = 2.55, look = { 0, 4.6, 30 }, fov = 66, roll = 5 },
			{ s = 4.6, look = { 0, 5.4, 40 }, fov = 44, roll = 0 },
		},
		lines = { { who = "sopir", key = "buka_kiri" } },
	},
	{ -- beside it, in through the open door and down to the last bench, in one go
		id = "kabin",
		at = "angkot",
		car = { anchor = "lewat", from = 40, speed = 22 },
		flow = true,
		shake = 0.8,
		wait = 1.5,
		keys = {
			{ s = 0, from = { 17, 3.4, 13 }, look = { 0, 5, 1 }, fov = 56, roll = -5 },
			{ s = 1.3, from = { 9.5, 5, 3.4 }, look = { -1.5, 5.4, -1.5 }, fov = 66, roll = -3 },
			{ s = 2.2, from = { 2.6, 5.9, 0.9 }, look = { -2.4, 5.6, -2.5 }, fov = 76 },
			{ s = 3.2, from = { 0.1, 6.9, -4.4 }, look = { -1.6, 5.4, 2.5 }, fov = 72 },
			{ s = 4.4, from = { 0.2, 7, -6.9 }, look = { -0.7, 5.3, 4 }, fov = 64 },
			{ s = 9, from = { 0.1, 6.9, -6.2 }, look = { -0.7, 5.3, 4 }, fov = 60 },
		},
		lines = {
			{ who = "sopir", key = "buka_baru" },
			{
				who = "ibu",
				key = "buka_warisan",
				keys = {
					{ t = 0, from = { -1.1, 5.6, 0.6 }, look = "ibu", fov = 46 },
					{ t = 1, from = { -0.7, 5.6, 0.1 }, look = "ibu", fov = 40 },
				},
			},
		},
	},
	{ -- a whip from one face to the other
		id = "gosip",
		at = "angkot",
		car = { keep = true },
		shake = 0.8,
		sharp = true,
		keys = {
			{ t = 0, from = { -1.2, 5.5, -4.4 }, look = "bapak", fov = 42 },
			{ t = 1, fov = 36 },
		},
		lines = {
			{ who = "bapak", key = "buka_utang" },
			{
				who = "ibu",
				key = "buka_paket",
				keys = {
					{ s = 0, from = { -1.2, 5.5, -4.4 }, look = "bapak", fov = 36 },
					{ s = 0.22, look = "ibu", fov = 40, roll = -6 },
					{ s = 2.6, fov = 28, roll = -8 },
				},
			},
		},
	},
	{ -- everybody waits for an answer: closer and closer; then what you see
		id = "kamu",
		at = "angkot",
		car = { keep = true },
		shake = 0.5,
		sharp = true,
		seconds = 3,
		keys = {
			{ t = 0, from = { 1.5, 5.9, -3.7 }, look = "kamu", fov = 44 },
			{ t = 1, from = { 0.4, 5.8, -3.8 }, look = "kamu", fov = 30 },
		},
		lines = {
			{ who = "kamu", key = "buka_diam" },
			{
				who = "ibu",
				key = "buka_omong",
				keys = {
					{ t = 0, from = { -1.3, 5.8, -3.8 }, look = { 2.4, 5.6, -3.8 }, fov = 78, roll = 4 },
					{ t = 1, from = { -0.7, 5.6, -3.8 }, look = { 2.4, 5.6, -3.8 }, fov = 88, roll = -4 },
				},
			},
		},
	},
	{ -- what the phone sees
		id = "hp",
		at = "angkot",
		car = { keep = true },
		phone = true,
		shake = 1,
		keys = {
			{ t = 0, from = { 0.5, 4.1, -5.1 }, look = "bapak", fov = 62, roll = 7 },
			{ t = 1, from = { 0.8, 4.2, -5.1 }, look = "bapak", fov = 54, roll = 3 },
		},
		lines = {
			{ who = "pinjol", key = "buka_terpilih" },
			{ who = "bapak", key = "buka_tiaphari" },
			{
				who = "ibu",
				key = "buka_puasa",
				keys = {
					{ t = 0, from = { -1.4, 6.6, -2.6 }, look = { 2.4, 5.5, -3.8 }, fov = 50 },
					{ t = 1, from = { -1.1, 6.4, -2.9 }, look = { 2.4, 5.5, -3.6 }, fov = 44 },
				},
			},
			{
				who = "bapak",
				key = "buka_bunga",
				keys = {
					{ t = 0, from = { 0.6, 4.4, -5.6 }, look = "bapak", fov = 40, roll = -5 },
					{ t = 1, fov = 27, roll = -2 },
				},
			},
		},
	},
	-- Operation public order -----------------------------------------------------------------------------------------------------
	{ -- between a policeman's boots
		id = "cegat",
		at = "jalan",
		black = true,
		car = { anchor = "cegat", from = -74, speed = 34, stop = true },
		people = { polisi = { at = { 0.6, -0.12, 14 }, turn = 0, pose = "kangkang+setop" } },
		shake = 0.3,
		wait = 3.4,
		keys = {
			{ s = 0, from = { 0.6, 0.75, 17.4 }, look = { 0.4, 2.6, -10 }, fov = 62, roll = 0 },
			{ s = 3.2, from = { 0.6, 0.8, 16.6 }, look = { 0.4, 3, 0 }, fov = 76, roll = 5 },
		},
		lines = {
			{
				who = "polisi",
				key = "buka_operasi",
				keys = {
					{ t = 0, from = { -2.4, 2, 10 }, look = "polisi", fov = 50, roll = 11 },
					{ t = 1, from = { -1.9, 2.2, 10.4 }, look = "polisi", fov = 42, roll = 14 },
				},
			},
		},
	},
	{ -- through the driver's window, in and out
		id = "jendela",
		at = "angkot",
		car = { anchor = "cegat", from = 0, speed = 0 },
		people = { polisi = { at = { -5.3, 0.95, 4.1 }, turn = -90 } },
		sharp = true,
		shake = 0.25,
		keys = {
			{ t = 0, from = { 2.5, 6, 4.9 }, look = { -3, 5.8, 4 }, fov = 42 },
			{ t = 1, from = { 1.7, 5.9, 4.7 }, look = { -3, 5.8, 4 }, fov = 38 },
		},
		lines = {
			{ who = "sopir", key = "buka_kopi" },
			{
				who = "polisi",
				key = "buka_gelas",
				keys = {
					{ t = 0, from = { -0.9, 6.3, 5.9 }, look = "polisi", fov = 36, roll = 10 },
					{ t = 1, fov = 24, roll = 14 },
				},
			},
			{
				who = "sopir",
				key = "buka_tambah",
				keys = {
					{ t = 0, from = { -7.6, 6.9, 5.8 }, look = "sopir", fov = 36 },
					{ t = 1, from = { -7.4, 6.8, 5.5 }, look = "sopir", fov = 30 },
				},
			},
		},
	},
	{ -- through both windows; the angkot drives away and wipes him clean
		id = "tertib",
		at = "jalan",
		car = { anchor = "cegat", from = 0, speed = 0, go = true },
		people = { polisi = { at = { -5.3, 0.95, 4.1 }, turn = -90 } },
		seconds = 3.4,
		keys = {
			{ t = 0, from = { 13, 6.4, 4.4 }, look = { -5.3, 5.9, 4.1 }, fov = 22 },
			{ t = 1, fov = 15 },
		},
		lines = { { who = "polisi", key = "buka_tertib" } },
	},
	{ -- on the bonnet, on the dashboard, and out through the rear window
		id = "sopir",
		at = "angkot",
		car = { anchor = "cegat", from = 60, speed = 24 },
		shake = 1,
		wait = 2,
		keys = {
			{ t = 0, from = { 0.9, 5.4, 15 }, look = { -0.4, 5.7, 2 }, fov = 36 },
			{ t = 1, from = { 0.3, 5.6, 12.6 }, look = { -0.4, 5.7, 0 }, fov = 34 },
		},
		lines = {
			{
				who = "bapak",
				key = "buka_amplop",
				keys = {
					{ t = 0, from = { -1.2, 6.1, -1.7 }, look = "bapak", fov = 46, roll = -3 },
					{ t = 1, from = { -0.6, 5.9, -2.4 }, look = "bapak", fov = 38 },
				},
			},
			{
				who = "sopir",
				key = "buka_resep",
				keys = {
					{ t = 0, from = { 0.9, 5.3, 6.3 }, look = "sopir", fov = 48, roll = 4 },
					{ t = 1, from = { 0.5, 5.4, 6 }, look = "sopir", fov = 38 },
				},
			},
			{
				who = "bapak",
				key = "buka_polisi",
				keys = {
					{ t = 0, from = { 0, 6.3, -5.4 }, look = { -0.3, 5.6, 6 }, fov = 62 },
					{ t = 0.35, from = { 0, 6.4, -9.4 }, look = { -0.3, 5.6, 6 }, fov = 60 },
					{ t = 1, from = { 0, 13, -38 }, look = { 0, 4, 10 }, fov = 46 },
				},
			},
		},
	},
	-- Home ----------------------------------------------------------------------------------------------------------------------
	{ -- from straight above, spiralling down to you; then past your shoes
		id = "turun",
		at = "jalan",
		black = true,
		car = { anchor = "gerbang", from = 0, speed = 0, go = true },
		people = { kamu = { at = { 7.5, -0.12, 2 }, turn = 130, pose = "berdiri+diam" } },
		keys = {
			{ s = 0, from = { 3, 52, -1 }, look = { 3, 0, 1 }, fov = 40, roll = -70 },
			{ s = 3.4, from = "kerb", look = { 4.5, 3.6, 1 }, fov = 56, roll = 0 },
		},
		lines = {
			{ who = "sopir", key = "buka_sampai" },
			{
				who = "ibu",
				key = "buka_titip",
				keys = {
					{ t = 0, from = { 4.9, 1.2, -6.5 }, look = { 5, 3.4, 4 }, fov = 70, roll = 4 },
					{ t = 1, from = { 4.4, 1.3, -5.5 }, look = { 3.4, 3.6, 20 }, fov = 52, roll = 0 },
				},
			},
		},
	},
	{ -- nobody there. Nobody there. Pak RT
		id = "rt",
		at = "kamu",
		people = { rt = { at = { 5.4, 0, 1.6 }, turn = 90 } },
		wait = 2.1,
		keys = {
			{ s = 0, from = { -1.6, 5.4, 5 }, look = { -3, 4.4, -20 }, fov = 46 },
			{ s = 1.7, from = { -1.6, 5.3, 4.6 }, look = { -3, 4.4, -20 }, fov = 44 },
			{ s = 1.92, look = "rt", fov = 40, roll = 5 },
			{ s = 2.1, fov = 24, roll = 0 },
			{ s = 6, fov = 22 },
		},
		lines = {
			{ who = "rt", key = "buka_rt" },
			{
				who = "kamu",
				key = "buka_diam",
				keys = {
					{ t = 0, from = { 3.9, 5, 0 }, look = "aku", fov = 40 },
					{ t = 1, fov = 28 },
				},
			},
			{
				who = "rt",
				key = "buka_daftar",
				keys = {
					{ t = 0, from = { -1.7, 5.7, 1.5 }, look = "rt", fov = 40, roll = 0 },
					{ t = 1, from = { -1.5, 5.6, 1.4 }, look = "rt", fov = 32, roll = 11 },
				},
			},
			{
				who = "rt",
				key = "buka_catat",
				pose = "berdiri+lepas",
				keys = {
					{ t = 0, from = { 0.9, 2.7, 0.4 }, look = "rt", fov = 50, roll = -8 },
					{ t = 1, from = { 1.2, 2.9, 0.6 }, look = "rt", fov = 42, roll = -4 },
				},
			},
		},
	},
	{ -- from your heels to the whole farm
		id = "kebun",
		at = "kamu",
		black = true,
		flow = true,
		keys = {
			{ t = 0, from = { 1.6, 0.9, 3.4 }, look = { -0.6, 3.4, -8 }, fov = 62, roll = 4 },
			{ t = 0.5, from = { 3.6, 4, 9 }, look = { -0.4, 3.4, -14 }, fov = 58 },
			{ t = 1, from = { 0, 9, 20 }, look = { 0, 4, -20 }, fov = 60 },
		},
		lines = { { key = "buka_kebun" } },
	},
	{ -- up to the mountain, the name of the game, and down again behind your own back
		id = "judul",
		at = "kamu",
		flow = true,
		logo = 1.1,
		seconds = 6.4,
		keys = {
			{ s = 0, from = { 0, 9, 20 }, look = { 0, 4, -20 }, fov = 60 },
			{ s = 1.6, from = { 0, 30, 32 }, look = { 0, 32, -90 }, fov = 62 },
			{ s = 4.4, from = { 0, 36, 36 }, look = { 0, 40, -90 }, fov = 58 },
			{ s = 6.4, from = { 0, 5, 13 }, look = { 0, 1.8, 0 }, fov = 70 },
		},
	},
}
Pembukaan.shots = shots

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
