--!nocheck
-- What the small earners are worth beside the farm, at each rank: lune run tools/economy/harga.luau
--
-- The farm's income per minute comes from sim_tycoon.luau ("biasa", halfway through the rank). A market day is 24 minutes.

local Env = require("../../tests/lib/Env")
local env = Env.new()
local Crops = env:require("shared/Config/Crops")
local Game = env:require("shared/Config/Game")
local Lapak = env:require("shared/Config/Lapak")
local Makanan = env:require("shared/Config/Makanan")
local Mancing = env:require("shared/Config/Mancing")
local Tiers = env:require("shared/Config/Tiers")

local STAGES = {
	{ rank = "gurem", tiles = 9, income = 150, sold = 20 },
	{ rank = "petani", tiles = 24, income = 1200, sold = 40 },
	{ rank = "juragan", tiles = 60, income = 10000, sold = 110 },
	{ rank = "tuanTanah", tiles = 72, income = 38000, sold = 170 },
	{ rank = "sultan", tiles = 120, income = 55000, sold = 200 },
}

-- average worth of a common harvest
local worth, chances = 0, 0
for _, id in Tiers.order do
	worth += Tiers.list[id].chance * Tiers.multiplier(id)
	chances += Tiers.list[id].chance
end
worth /= chances

local fish, weights = 0, 0
for _, id in Mancing.order do
	local item = Mancing.list[id]
	weights += item.weight
	fish += item.weight * (if item.junk then 0 else (item.price or 0) * (if item.rare then Lapak.ikan.rarePay else 1))
end
local perCatch = fish / weights
local seconds = (Mancing.wait[1] + Mancing.wait[2]) / 2 + 3
print(string.format("mancing: Rp %.0f per tarikan, %.0f/menit", perCatch, perCatch * 60 / seconds))

for _, stage in STAGES do
	local extra, count = 0, 0
	for _, id in Lapak.order do
		local stall = Lapak.list[id]
		if stall.kind == "beli" then
			local pay = Lapak.buyerPay(stall, stage.rank)
			local value, kinds = 0, 0
			for _, cropId in stall.crops or Crops.order do
				local crop = Crops.list[cropId]
				if Game.rankIndex[stage.rank] >= Game.rankIndex[crop.rank] then
					local amount = math.clamp(
						math.floor(stage.tiles / 2 * Lapak.daily.workSeconds / crop.growSeconds + 0.5),
						Lapak.daily.min,
						Lapak.daily.max
					) * (if stall.hours then Lapak.borong.scale else 1) * Lapak.byRank("jumlah", stage.rank)
					value += amount * crop.sellPrice * worth * (pay - 1)
					kinds += 1
				end
			end
			if kinds > 0 then
				local open = if stall.hours then 1 else Lapak.open / 3
				extra += value / kinds * open
				count += open
			end
		end
	end
	print(
		string.format(
			"%-10s kebun %6d/menit | pembeli harian +%7.0f per hari pasar = %4.1f menit kerja | mancing %4.1f%% dari kebun",
			stage.rank,
			stage.income,
			extra,
			extra / stage.income,
			perCatch * 60 / seconds / stage.income * 100 * Lapak.byRank("ikan", stage.rank)
		)
	)
	local line = {}
	local foods = {}
	for id in Makanan.list do
		table.insert(foods, id)
	end
	table.sort(foods)
	for _, id in foods do
		local food = Makanan.list[id]
		if food.bonus.jual then
			-- a meal is eaten for one visit to the Pasar with five minutes of harvest
			table.insert(
				line,
				string.format(
					"%s %+d (Rp %d)",
					id,
					stage.income * 5 * (food.bonus.jual - 1) - Makanan.price(id, stage.rank),
					Makanan.price(id, stage.rank)
				)
			)
		end
	end
	print("           makan lalu jual panen 5 menit: " .. table.concat(line, ", "))
end
