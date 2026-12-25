--!strict
-- Garasi: a player's own motorbike and pickup, bought and tuned at UBENGKEL, and what they are for: carrying the harvest from
-- the farm to the loading dock behind the Pasar. BEYOND MVP (idea: Ragun, docs/improvements/TEMPAT_DESA.md row 1); switch
-- everything off with `enabled = false`: what a player bought and loaded stays in the save.
--
-- `data.garasi = { punya = { [id] = { mesin, ban, bak, knalpot, cat } }, pakai = id, muatan = produce stacks }`: one load, on
-- the vehicle in use. All prices are set against tools/economy/sim_tycoon.luau.

local MotorRide = require(script.Parent.Parent.MotorRide)

export type Tier = { cost: number, value: number }
export type Vehicle = {
	kind: string, -- Config/Motor
	rank: string,
	cost: number,
	load: number, -- items it carries as bought
	parts: { [string]: { Tier } }, -- value: mesin = times the speed, ban = times the grip, bak = items in all
	knalpot: number,
	paint: number,
	paints: { [string]: string },
	sacks: { { number } }, -- where sacks lie, first to last: x to the left, y up, z ahead of the middle of its base
	pipe: { number },
	tail: { number }, -- the prompt for the load
}
export type Own = { mesin: number, ban: number, bak: number, knalpot: boolean, cat: string }

local Garasi = {}

Garasi.enabled = true
Garasi.order = { "motor", "pikap" }
Garasi.parts = { "mesin", "ban", "bak" }
Garasi.paints = { "merah", "biru", "hijau", "kuning", "putih", "ungu" }
Garasi.paint = "merah"

local function asset(id: number): string
	return "rbxassetid://" .. id
end

local function bed(): { { number } }
	local list = {}
	for layer = 0, 1 do
		for row = 0, 3 - layer do
			for column = -1, 1 do
				table.insert(list, { column * 2.05, 3.15 + layer * 1.75, 0.1 - row * 2.2 - layer * 1.1 })
			end
		end
	end
	return list
end

Garasi.list = {
	motor = {
		kind = "motor_bebek",
		rank = "petani",
		cost = 5000,
		load = 60,
		parts = {
			mesin = { { cost = 4000, value = 1.12 }, { cost = 20000, value = 1.24 }, { cost = 80000, value = 1.36 } },
			ban = { { cost = 2500, value = 1.15 }, { cost = 20000, value = 1.3 } },
			bak = { { cost = 5000, value = 100 }, { cost = 35000, value = 160 } },
		},
		knalpot = 3000,
		paint = 1500,
		paints = {
			merah = asset(120663861809693),
			biru = asset(88414968106140),
			hijau = asset(106078639876919),
			kuning = asset(136959239397899),
			putih = asset(131104959416996),
			ungu = asset(86807222024766),
		},
		sacks = { { 0, 3.25, -2.6 }, { 1.35, 2.75, -2.3 }, { -1.35, 2.75, -2.3 }, { 0, 4.75, -2.6 } },
		pipe = { -0.62, 1.35, -1.6 },
		tail = { 0, 3, -3.4 },
	},
	pikap = {
		kind = "pikap",
		rank = "juragan",
		cost = 75000,
		load = 250,
		parts = {
			mesin = {
				{ cost = 25000, value = 1.12 },
				{ cost = 90000, value = 1.24 },
				{ cost = 300000, value = 1.36 },
			},
			ban = { { cost = 20000, value = 1.15 }, { cost = 80000, value = 1.3 } },
			bak = { { cost = 60000, value = 400 }, { cost = 300000, value = 600 } },
		},
		knalpot = 15000,
		paint = 8000,
		paints = {
			merah = "", -- the texture it comes with
			biru = asset(115944586489731),
			hijau = asset(91130025376120),
			kuning = asset(109557159774731),
			putih = asset(89176470320331),
			ungu = asset(125054928800030),
		},
		sacks = bed(),
		pipe = { -1, 1.75, -7.6 },
		tail = { 0, 4, -8.9 },
	},
} :: { [string]: Vehicle }

-- The loading dock buys by the load: the market's price, plus this for a big one. The buyers there send it on to town, so a
-- load weighs only partly on the price at the Pasar.
Garasi.bulk = {
	{ count = 40, pay = 1.03 },
	{ count = 100, pay = 1.06 },
	{ count = 250, pay = 1.1 },
	{ count = 500, pay = 1.15 },
}
Garasi.pressure = 0.75
Garasi.dock = { position = Vector3.new(40, 1, 101), reach = 30, stand = Vector3.new(47.5, 1, 92.5) }

-- Where it waits at a farm: outside the fence beside the gate, in the garden's own frame (server Farm/PlotService).
Garasi.farmSpot = { x = 16, z = 53, yaw = 90 }
Garasi.farmReach = 85 -- from the middle of the garden: near enough to load from the gudang
Garasi.installSeconds = 5 -- "sebentar lagi, Bos"
Garasi.callSeconds = 4 -- between two calls for the vehicle

-- Knalpot brong: faster and louder, and the whole village knows who it is.
Garasi.brong = { speed = 1.08, volume = 1.9, pitch = 0.72, sus = 2, every = 15, pace = 20 }

function Garasi.exists(id: any): boolean
	return type(id) == "string" and Garasi.list[id] ~= nil
end

local function level(value: any, tiers: { Tier }): number
	return if type(value) == "number" and value == value then math.clamp(math.floor(value), 0, #tiers) else 0
end

-- The vehicle as this save has it, or nil. Always a clean copy: numbers in range, a paint that exists.
function Garasi.own(data: any, id: any): Own?
	local garasi = if type(data) == "table" then data.garasi else nil
	local punya = if type(garasi) == "table" then garasi.punya else nil
	local saved = if type(punya) == "table" and Garasi.exists(id) then punya[id] else nil
	if type(saved) ~= "table" then
		return nil
	end
	local parts = Garasi.list[id].parts
	return {
		mesin = level(saved.mesin, parts.mesin),
		ban = level(saved.ban, parts.ban),
		bak = level(saved.bak, parts.bak),
		knalpot = saved.knalpot == true,
		cat = if type(saved.cat) == "string" and Garasi.list[id].paints[saved.cat] then saved.cat else Garasi.paint,
	}
end

-- The vehicle in use: the chosen one, else any owned.
function Garasi.current(data: any): string?
	local garasi = if type(data) == "table" then data.garasi else nil
	if type(garasi) == "table" and Garasi.own(data, garasi.pakai) then
		return garasi.pakai
	end
	for _, id in Garasi.order do
		if Garasi.own(data, id) then
			return id
		end
	end
	return nil
end

function Garasi.next(id: string, part: string, owned: number): Tier?
	return Garasi.list[id].parts[part][owned + 1]
end

function Garasi.value(id: string, part: string, owned: number): number
	local tier = Garasi.list[id].parts[part][owned]
	return if tier then tier.value elseif part == "bak" then Garasi.list[id].load else 1
end

function Garasi.capacity(id: string, own: Own): number
	return Garasi.value(id, "bak", own.bak)
end

-- How the vehicle drives with its parts. Better tyres also let it brake harder and turn at speed.
function Garasi.tune(drive: MotorRide.Drive, speed: number, grip: number): MotorRide.Drive
	return {
		maxSpeed = drive.maxSpeed * speed,
		reverseSpeed = drive.reverseSpeed,
		acceleration = drive.acceleration * speed,
		braking = drive.braking * grip,
		coasting = drive.coasting,
		turnRate = drive.turnRate * (1 + (grip - 1) * 0.5),
		turnFullAt = drive.turnFullAt,
		turnAtMax = math.min(1, drive.turnAtMax * grip),
	}
end

function Garasi.speed(id: string, own: Own): number
	return Garasi.value(id, "mesin", own.mesin) * (if own.knalpot then Garasi.brong.speed else 1)
end

-- What the dock pays for a load of this many items, as a share of the market's price.
function Garasi.pay(count: number): number
	local pay = 1
	for _, step in Garasi.bulk do
		if count >= step.count then
			pay = step.pay
		end
	end
	return pay
end

-- How many sacks lie on it for this load.
function Garasi.sacks(id: string, count: number, capacity: number): number
	if count <= 0 or capacity <= 0 then
		return 0
	end
	return math.clamp(math.ceil(count / capacity * #Garasi.list[id].sacks), 1, #Garasi.list[id].sacks)
end

return Garasi
