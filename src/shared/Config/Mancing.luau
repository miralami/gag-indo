--!strict
-- Fishing in the lobby's pond (issue #39; Ragun's TEMPAT_DESA). BEYOND MVP: switch it off with `enabled = false`.
--
-- One thumb: cast, wait, press when the float goes under. The server decides when it bites and what it is. It pays less per
-- minute than the smallest farm: something to do while the rice grows. Fish live in the bag as `ikan_<id>`.

local Mancing = {}

Mancing.enabled = true
Mancing.wait = { 4, 10 } -- seconds until a bite
Mancing.window = 1.5 -- seconds to press
Mancing.grace = 0.4 -- for a slow connection; the client is not told
Mancing.reach = 14 -- studs from the spot; further away the line comes in
Mancing.prefix = "ikan_"

export type Catch = { weight: number, price: number, rare: boolean?, junk: boolean? }

Mancing.order =
	{ "mujair", "lele", "nila", "gurame", "patin", "belut", "koi", "arwana", "sandal", "kaleng", "hp_jadul" }
Mancing.list = {
	mujair = { weight = 26, price = 8 },
	lele = { weight = 24, price = 10 },
	nila = { weight = 18, price = 13 },
	gurame = { weight = 8, price = 28 },
	patin = { weight = 7, price = 24 },
	belut = { weight = 3, price = 40 },
	koi = { weight = 1.1, price = 160, rare = true },
	arwana = { weight = 0.25, price = 650, rare = true },
	sandal = { weight = 7, price = 0, junk = true },
	kaleng = { weight = 4.5, price = 0, junk = true },
	hp_jadul = { weight = 1.15, price = 0, junk = true },
} :: { [string]: Catch }

-- Where one can cast from, and where the float lands; x and z in studs, y over the water is the model's own.
Mancing.spots = {
	{ x = 115, y = 3, z = 191, float = { 126, 197 } },
	{ x = 92, y = 3, z = 191, float = { 92, 199 } },
	{ x = 95, y = 2, z = 203, float = { 103, 207 } },
	{ x = 123, y = 2, z = 178, float = { 128, 186 } },
}

function Mancing.itemId(id: string): string
	return Mancing.prefix .. id
end

-- `point` from 0 to 1 picks a catch by weight.
function Mancing.pick(point: number): string
	local total = 0
	for _, id in Mancing.order do
		total += Mancing.list[id].weight
	end
	local left = math.clamp(point, 0, 0.999999) * total
	for _, id in Mancing.order do
		left -= Mancing.list[id].weight
		if left < 0 then
			return id
		end
	end
	return Mancing.order[1]
end

return Mancing
