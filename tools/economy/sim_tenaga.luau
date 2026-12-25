--!nocheck
-- How much of the bar one day of farming by hand takes, per rank: lune run tools/economy/sim_tenaga.luau
--
-- A flow model like sim_tycoon, not a playthrough: every slot is replanted as soon as it is ripe, as far as the hands get in
-- the time spent working. No machines, no Auto-perfect discount, no rest and no food, some running between the beds. A
-- real player rests while selling or on a bench, so the bar lasts longer than it says here. Target (Ragun): about 80%.

local Env = require("../../tests/lib/Env")
local env = Env.new()
local Crops = env:require("shared/Config/Crops")
local Game = env:require("shared/Config/Game")
local DayCycle = env:require("shared/World/DayCycle")
local PetakLayout = env:require("shared/PetakLayout")
local Tenaga = env:require("shared/Config/Tenaga")

local SWING = 5 -- seconds for one swing with its walk to the next ridge, as in sim_tycoon
local WORK = 0.6 -- of the day spent on the beds, the "biasa" player of sim_tycoon
local RUN = 0.03 -- of the day spent running
-- beds of 12 slots a player of this rank usually works by hand; later ranks leave more and more to machines
local BEDS = { gurem = 1, petani = 2, juragan = 4, tuanTanah = 6, sultan = 8 }

local day = DayCycle.DAY_SECONDS
print(string.format("%-10s %5s %9s %9s %7s %7s %6s", "pangkat", "slot", "ayunan", "maksimal", "tenaga", "bar", "habis"))
for _, rank in Game.rankOrder do
	local slots = BEDS[rank] * PetakLayout.PER_BED
	-- the average crop this rank can grow: swings per slot and second
	local rate, count = 0, 0
	for _, id in Crops.order do
		local crop = Crops.list[id]
		if Game.rankIndex[crop.rank] <= Game.rankIndex[rank] then
			local cuts = crop.maxHarvests or 1
			rate += (1 + cuts) / (crop.growSeconds + (crop.regrowSeconds or 0) * (cuts - 1))
			count += 1
		end
	end
	local wanted = slots / PetakLayout.PER_ROW * rate / count * day
	local most = day * WORK / SWING
	local swings = math.min(wanted, most)
	local used = swings * Tenaga.biaya.plant + day * RUN * Tenaga.lari.biaya
	local bar = Tenaga.max(rank)
	print(
		string.format(
			"%-10s %5d %9d %9d %7d %6d%% %6s",
			rank,
			slots,
			wanted,
			most,
			used,
			used / bar * 100,
			if used >= bar then "ya" else "-"
		)
	)
end
