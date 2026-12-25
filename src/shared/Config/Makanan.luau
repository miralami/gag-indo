--!strict
-- Food (owner, 2026-12-25: "not a stamina system, just bonuses"; Ragun, 2026-12-25: it also gives back tenaga, see
-- Config/Tenaga). BEYOND MVP: switch it off with `enabled = false`.
--
-- Eating is never needed: rest gives the tenaga back too, only slower. One meal at a time: it gives a small bonus for a few minutes, a new meal takes its place, and
-- leaving the game ends it, so nothing of it is saved. Bonuses, each a multiplier:
--   jalan    walking speed
--   jual     what the Pasar pays for the sack (never more than MAX_JUAL)
--   hoki     the chance that a good cut by hand lifts the rarity one tier
--   mancing  how soon a fish bites

local Makanan = {}

Makanan.enabled = true
Makanan.holdSeconds = 9 -- how long the food is seen in the hand
Makanan.MAX_JUAL = 1.05
-- "Harga menyesuaikan sepatu": the same plate costs a juragan more, or it would cost nothing (tools/economy/harga.luau).
Makanan.rank = { gurem = 0.4, petani = 1, juragan = 4, tuanTanah = 12, sultan = 18 } :: { [string]: number }

export type Food = {
	price: number,
	seconds: number,
	bonus: { [string]: number },
	look: string, -- gelas | mangkuk | piring | tusuk (server World/MakanService)
	color: string,
	fish: boolean?, -- the cook grills a fish you bring
}

Makanan.list = {
	kopi = { price = 20, seconds = 180, bonus = { jalan = 1.15 }, look = "gelas", color = "3a2417" },
	gorengan = { price = 15, seconds = 240, bonus = { jalan = 1.1 }, look = "tusuk", color = "d79a3c" },
	es_teh = { price = 10, seconds = 120, bonus = { mancing = 1.1 }, look = "gelas", color = "b5672e" },
	mi = { price = 45, seconds = 240, bonus = { jual = 1.03 }, look = "mangkuk", color = "e8b64a" },
	nasi_kucing = { price = 30, seconds = 300, bonus = { jual = 1.02 }, look = "piring", color = "efe6cf" },
	soto = { price = 70, seconds = 240, bonus = { hoki = 1.25 }, look = "mangkuk", color = "d8b13a" },
	pecel = { price = 80, seconds = 300, bonus = { jual = 1.04 }, look = "piring", color = "8a9a3c" },
	nasi_rames = { price = 110, seconds = 360, bonus = { jual = 1.05 }, look = "piring", color = "c9803a" },
	bakso = { price = 90, seconds = 300, bonus = { jalan = 1.1, jual = 1.03 }, look = "mangkuk", color = "9a6a48" },
	sate = { price = 150, seconds = 300, bonus = { hoki = 1.4 }, look = "tusuk", color = "7a4526" },
	es_degan = { price = 40, seconds = 300, bonus = { mancing = 1.3 }, look = "gelas", color = "dff0e2" },
	ikan_bakar = {
		price = 50,
		seconds = 360,
		bonus = { hoki = 1.3, mancing = 1.3 },
		look = "piring",
		color = "8c5a34",
		fish = true,
	},
} :: { [string]: Food }

Makanan.kinds = { "jalan", "jual", "hoki", "mancing" }

function Makanan.price(id: string, rank: any): number
	return math.max(1, math.floor(Makanan.list[id].price * (Makanan.rank[rank] or 1) / 5 + 0.5) * 5)
end

-- The player attribute that carries a bonus; the server writes it, everybody may read it.
function Makanan.attribute(kind: string): string
	return "Bonus_" .. kind
end

-- The bonus of a kind on a player or anything else with attributes: 1 when there is none.
function Makanan.of(player: any, kind: string): number
	local value = player:GetAttribute(Makanan.attribute(kind))
	if type(value) ~= "number" or value ~= value or value < 1 then
		return 1
	end
	return if kind == "jual" then math.min(value, Makanan.MAX_JUAL) else math.min(value, 2)
end

return Makanan
