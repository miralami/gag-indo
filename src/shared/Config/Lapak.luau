--!strict
-- What the stalls and shops do (Ragun's plan of the Pasar, assets/pasar_dalam/denah; issues #13 and #39). BEYOND MVP: switch
-- all of it off with `enabled = false`, one stall with `off = true`.
--
-- kind:  makan   sells food (Config/Makanan)
--        beli    wants one crop a day, a limited amount, and pays more than the Pasar
--        pilih   buys only good produce, any crop
--        ikan    buys fish (Config/Mancing); `rare`: only the rare ones, for more
--        bibit   sells a seed that is not on the Toko's shelf today
--        buka    opens a page of the phone's Toko
--        aman    "security money": once a day, a little less suspicion
--        bisik   somebody who knows somebody
-- A stall is found in the map by folder, model and the spot it stands nearest to. `front` and `seller` are studs in front of
-- the model's middle; `hours` is the village clock, for the night market.

local Lapak = {}

Lapak.enabled = true
Lapak.daySeconds = 1440 -- a market day, the same on every server
Lapak.open = 2 -- how many of the daily buyers want something today
Lapak.reach = 14 -- studs; also closes the panel

Lapak.daily = { pay = 1.4, workSeconds = 300, min = 6, max = 200 }
Lapak.borong = { pay = 1.25, scale = 2 } -- the night buyer: less per piece, twice as many
Lapak.pilih = { pay = 1.2, tiers = { "bagus", "super", "langka", "sultan" }, count = 15 } -- `count` times `rank`
Lapak.ikan = { pay = 1, rarePay = 1.5 } -- times `rank`
Lapak.bibit = { price = 1.5, count = 10 }
Lapak.aman = { share = 0.02, min = 25, max = 25000, sus = 5 }
-- The sellers look at your shoes: fish and food stay a small thing beside the farm at every rank instead of nothing at all
-- (tools/economy/harga.luau).
Lapak.rank = {
	jumlah = { gurem = 1, petani = 1, juragan = 1.5, tuanTanah = 2, sultan = 2.5 }, -- how many the daily buyers take
	untung = { gurem = 1, petani = 1, juragan = 1.25, tuanTanah = 1.75, sultan = 2 }, -- what they pay above the base price
	ikan = { gurem = 1, petani = 2.5, juragan = 8, tuanTanah = 20, sultan = 30 },
	pilih = { gurem = 1, petani = 2, juragan = 4, tuanTanah = 7, sultan = 10 },
} :: { [string]: { [string]: number } }

export type Stall = {
	kind: string,
	folder: string, -- "Pasar", "Lobby" or "Anchor"
	model: string,
	near: { number }?,
	at: { number }?, -- instead of a model: x, y, z
	front: number,
	seller: { template: string, x: number?, z: number, y: number, turn: number? }?,
	menu: { string }?,
	crops: { string }?,
	page: string?,
	hours: { number }?,
	rare: boolean?,
	door: string?, -- the rolling door nearest to it, taken away while the stall works
	sign: string?, -- painted on the cart's blank board, like every board in the village
	off: boolean?,
}

local SELLER = { "R7_pedagang", "R8_ibu_warung", "R7_petani_wanita", "R7_petani" }

Lapak.order = {
	"warkop",
	"rumbia",
	"angkringan",
	"warung",
	"warteg",
	"pojok_1",
	"pojok_2",
	"sayur",
	"bumbu",
	"kelontong",
	"ikan",
	"bibit_1",
	"bibit_2",
	"borong",
	"buah",
	"daging",
	"tani",
	"alat",
	"pakaian",
	"malam_1",
	"malam_2",
	"malam_3",
	"malam_4",
	"aman",
	"bisik",
}
Lapak.list = {
	-- the lobby (its sellers stand there already: tools/studio/lobby_build.luau)
	warkop = {
		kind = "makan",
		folder = "Lobby",
		model = "warkop",
		front = 6.5,
		menu = { "kopi", "es_teh", "mi", "gorengan" },
	},
	rumbia = {
		kind = "makan",
		folder = "Lobby",
		model = "lapak_rumbia",
		front = 6.5,
		menu = { "soto", "pecel", "es_degan" },
	},
	angkringan = {
		kind = "makan",
		folder = "Lobby",
		model = "angkringan",
		front = 5,
		menu = { "kopi", "es_teh", "nasi_kucing", "gorengan", "ikan_bakar" },
	},
	-- Bu Tini: her gossip comes with the menu (server World/WarungService)
	warung = {
		kind = "makan",
		folder = "Anchor",
		model = "Prompt_warung",
		front = 0,
		menu = { "kopi", "es_teh", "mi", "pecel" },
	},
	-- the food corner of the Pasar
	warteg = {
		kind = "makan",
		folder = "Pasar",
		model = "ruko_warteg",
		front = 11.5,
		menu = { "nasi_rames", "gorengan", "es_teh", "kopi" },
		seller = { template = SELLER[2], z = 7, y = 0.9 },
		door = "pintu_kiri",
	},
	pojok_1 = {
		sign = "BAKSO",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { 44, 12 },
		front = 3.5,
		menu = { "bakso", "es_degan" },
		seller = { template = SELLER[1], x = 4.5, z = 0.4, y = 1 },
	},
	pojok_2 = {
		sign = "MI REBUS",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { 44, 24 },
		front = 3.5,
		menu = { "mi", "es_degan" },
		seller = { template = SELLER[4], x = 4.5, z = 0.4, y = 1 },
	},
	-- the daily buyers
	sayur = {
		kind = "beli",
		folder = "Pasar",
		model = "lapak_sayur",
		near = { 12, 11 },
		front = 5,
		crops = { "jagung", "singkong", "bawang" },
		seller = { template = SELLER[2], z = -1, y = 1.7 },
	},
	bumbu = {
		kind = "beli",
		folder = "Pasar",
		model = "lapak_bumbu",
		front = 5,
		crops = { "cabai", "bawang", "cengkeh" },
		seller = { template = SELLER[3], z = -1, y = 1.7 },
	},
	kelontong = {
		kind = "beli",
		folder = "Pasar",
		model = "lapak_kelontong",
		front = 5,
		crops = { "padi", "kopi", "tembakau", "tebu", "kakao", "sawit" },
		seller = { template = SELLER[1], z = -1, y = 1.7 },
	},
	borong = {
		kind = "beli",
		folder = "Pasar",
		model = "lapak_sayur",
		near = { -35, 47 },
		front = 5,
		hours = { 18, 24 },
		seller = { template = SELLER[4], z = -1, y = 1.7 },
	},
	buah = {
		kind = "pilih",
		folder = "Pasar",
		model = "ruko_buah",
		front = 11.5,
		seller = { template = SELLER[3], z = 7, y = 0.9 },
		door = "pintu_kanan",
	},
	ikan = {
		kind = "ikan",
		folder = "Pasar",
		model = "lapak_ikan",
		front = 5,
		seller = { template = SELLER[4], z = -1, y = 1.7 },
	},
	daging = {
		kind = "ikan",
		rare = true,
		folder = "Pasar",
		model = "ruko_daging",
		front = 11.5,
		seller = { template = SELLER[1], z = 7, y = 0.9 },
		door = "pintu_kanan",
	},
	bibit_1 = {
		kind = "bibit",
		folder = "Pasar",
		model = "lapak_bibit",
		near = { -14, 23 },
		front = 5,
		seller = { template = SELLER[4], z = -1, y = 1.7 },
	},
	bibit_2 = {
		kind = "bibit",
		folder = "Pasar",
		model = "lapak_bibit",
		near = { -14, 34 },
		front = 5,
		seller = { template = SELLER[2], z = -1, y = 1.7 },
	},
	-- shops whose goods the phone sells already
	tani = {
		kind = "buka",
		page = "bibit",
		folder = "Pasar",
		model = "ruko_tani",
		front = 11.5,
		seller = { template = SELLER[4], z = 7, y = 0.9 },
	},
	alat = {
		kind = "buka",
		page = "alat",
		folder = "Pasar",
		model = "ruko_alat",
		front = 11.5,
		seller = { template = SELLER[1], z = 7, y = 0.9 },
	},
	pakaian = {
		kind = "buka",
		page = "dekor",
		folder = "Pasar",
		model = "ruko_pakaian",
		front = 11.5,
		seller = { template = SELLER[3], z = 7, y = 0.9 },
	},
	-- the night market
	malam_1 = {
		sign = "SATE",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { -31, 7 },
		front = 3.5,
		hours = { 18, 24 },
		menu = { "sate", "es_degan" },
		seller = { template = SELLER[1], x = 4.5, z = 0.4, y = 1 },
	},
	malam_2 = {
		sign = "BAKSO MALAM",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { -40, 7 },
		front = 3.5,
		hours = { 18, 24 },
		menu = { "bakso", "kopi" },
		seller = { template = SELLER[3], x = 4.5, z = 0.4, y = 1 },
	},
	malam_3 = {
		sign = "IKAN BAKAR",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { -44, 20 },
		front = 3.5,
		hours = { 18, 24 },
		menu = { "ikan_bakar", "gorengan" },
		seller = { template = SELLER[4], x = 4.5, z = 0.4, y = 1 },
	},
	malam_4 = {
		sign = "MI & SOTO",
		kind = "makan",
		folder = "Pasar",
		model = "gerobak_bakso",
		near = { -44, 32 },
		front = 3.5,
		hours = { 18, 24 },
		menu = { "mi", "soto" },
		seller = { template = SELLER[2], x = 4.5, z = 0.4, y = 1 },
	},
	-- the people one does not talk about
	aman = {
		kind = "aman",
		folder = "Pasar",
		model = "",
		at = { -6, 1.7, 7 },
		front = 0,
		seller = { template = "R8_debt_collector", z = 0, y = 0 },
	},
	bisik = {
		kind = "bisik",
		folder = "Pasar",
		model = "",
		at = { 32, 1.7, 57 },
		front = 0,
		seller = { template = SELLER[1], z = 0, y = 0 },
	},
} :: { [string]: Stall }

-- Is a stall with hours open at this time of the village clock? The night runs past midnight.
function Lapak.isOpen(stall: Stall, clock: number): boolean
	local hours = stall.hours
	if not hours then
		return true
	end
	local from, to = hours[1], hours[2]
	return if from <= to then clock >= from and clock < to else clock >= from or clock < to
end

function Lapak.day(now: number): number
	return math.floor(now / Lapak.daySeconds)
end

-- The same number for the same day and words on every server.
function Lapak.seed(day: number, word: string): number
	local value = day * 7919 % 1000003
	for i = 1, #word do
		value = (value * 31 + string.byte(word, i)) % 1000003
	end
	return value
end

-- Which of the daily buyers want something today.
function Lapak.wanting(day: number): { [string]: boolean }
	local ids = {}
	for _, id in Lapak.order do
		local stall = Lapak.list[id]
		if stall.kind == "beli" and not stall.hours then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return Lapak.seed(day, a) < Lapak.seed(day, b)
	end)
	local out = {}
	for i = 1, math.min(Lapak.open, #ids) do
		out[ids[i]] = true
	end
	return out
end

-- What a daily buyer (or the night buyer) pays a player of this rank, times the base price.
function Lapak.buyerPay(stall: any, rank: any): number
	local pay = if stall.hours then Lapak.borong.pay else Lapak.daily.pay
	return 1 + (pay - 1) * Lapak.byRank("untung", rank)
end

function Lapak.byRank(what: string, rank: any): number
	return Lapak.rank[what][rank] or 1
end

return Lapak
