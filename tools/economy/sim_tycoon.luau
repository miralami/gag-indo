--!nocheck
-- How fast a farm grows, from the real config: lune run tools/economy/sim_tycoon.luau [hours] [--quiet]
--
-- Not a playthrough but a flow model, one minute per step: what the slots can grow, what the hands and machines can
-- plant and harvest, what the seed shelf holds and what the Pasar still pays give an income per minute; the player then
-- buys whatever pays itself back first. Three players differ in how much of a minute they really work. Orders, raids,
-- loans, events, stalls and the drying floor are left out, so a real player who uses them is faster. How the harvest gets to the
-- Pasar counts: trips on foot, on an own vehicle, or a hired driver.

local process = require("@lune/process")
local Env = require("../../tests/lib/Env")
local env = Env.new()
local Crops = env:require("shared/Config/Crops")
local Game = env:require("shared/Config/Game")
local Garasi = env:require("shared/Config/Garasi")
local Lahan = env:require("shared/Config/Lahan")
local Market = env:require("shared/Config/Market")
local Mesin = env:require("shared/Config/Mesin")
local Shop = env:require("shared/Config/Shop")
local ShopStock = env:require("shared/ShopStock")
local Tiers = env:require("shared/Config/Tiers")
local Tools = env:require("shared/Config/Tools")
local Traits = env:require("shared/Config/Traits")

local SWING = 5 -- seconds for three plants by hand, one after another (a guess), or one swing of a machine
-- seconds to sell once, there and back: on foot with the sack, on an own motorbike, in an own pickup (Config/Garasi)
local TRIP = { sack = 80, motor = 45, pikap = 55 }
local MOST = 0.6 -- of the working time goes into selling; what does not fit is left in the barn
local MUSIM = "pancaroba"

local PLAYERS = {
	{ name = "santai", work = 0.35 },
	{ name = "biasa", work = 0.6 },
	{ name = "cepat", work = 0.85 },
}

-- average worth of a harvest at the quality of Auto
local function averageTier()
	local total, value = 0, 0
	for _, id in Tiers.order do
		local weight = Tiers.list[id].chance
			* (if Tiers.isRare(id) then 1 + Game.autoQuality * Game.rarityQualityBoost else 1)
		total += weight
		value += weight * Tiers.multiplier(id)
	end
	return value / total
end
local TIER = averageTier()

local function newState()
	return {
		cash = Game.startCash,
		earned = 0,
		slots = Game.startTiles,
		land = 0,
		flow = 0,
		rank = "gurem",
		tools = {},
		mesin = { owned = {} },
		garasi = { punya = {}, pakai = "", muatan = {} },
	}
end

local function hasRank(state, rank)
	return Game.rankIndex[state.rank] >= Game.rankIndex[rank]
end

local function slotsOf(state)
	local total = state.slots
	for index = 1, state.land do
		total += Lahan.parcels[index].last - Lahan.parcels[index].first + 1
	end
	return total
end

-- Rp per minute when `selling` of every minute's seconds go into trips, what limits it, how long it takes to grow, and goods.
local function plan(state, work, selling, way)
	local slots = slotsOf(state)
	local value = function(effect)
		return Mesin.value(state, effect)
	end
	local grow = (value("grow") or 1) * (state.tools.gembor and Tools.tier("gembor", state.tools.gembor).grow or 1)
	local seconds = math.max(5, 60 * work - selling)
	local swings = seconds / SWING
	local plantReach, harvestReach = if value("plantBed") then 12 else 3, if value("harvestBed") then 12 else 3
	local autoPlant = (value("plantAuto") or 0) * 60 / Mesin.passSeconds
	local autoHarvest = (value("harvestAuto") or 0) * 60 / Mesin.passSeconds
	-- hands do what the machines leave, half planting and half harvesting
	local plantMax, harvestMax = swings / 2 * plantReach + autoPlant, swings / 2 * harvestReach + autoHarvest

	local rows = {}
	for _, cropId in Crops.order do
		local crop = Crops.list[cropId]
		if hasRank(state, crop.rank) then
			local cuts = crop.maxHarvests or 1
			local minutes = (crop.growSeconds + (crop.regrowSeconds or 0) * (cuts - 1)) / 60 / grow
			local stock = ShopStock.chance(cropId, MUSIM)
				* (Shop.amountMin + ShopStock.maxAmount(cropId))
				/ 2
				* (value("shelf") or 1)
				/ (Shop.restockSeconds / 60)
			table.insert(rows, {
				cuts = cuts,
				minutes = minutes,
				seeds = stock,
				first = crop.growSeconds / 60 / grow,
				cost = crop.seedCost,
				price = crop.sellPrice * TIER,
				perSlot = (crop.sellPrice * TIER * cuts - crop.seedCost) / minutes,
			})
		end
	end
	table.sort(rows, function(a, b)
		return a.perSlot > b.perSlot
	end)
	local left, planted, cut, total, carried = slots, 0, 0, 0, 0
	local cook = (value("cook") or 0) * 60 / Mesin.passSeconds * Mesin.batch
	local limit = "slots"
	for _, row in rows do
		local perMinute = math.min(row.seeds, left / row.minutes, plantMax - planted, (harvestMax - cut) / row.cuts)
		if perMinute <= 0 then
			continue
		end
		if perMinute < left / row.minutes - 1e-6 then
			limit = if perMinute == row.seeds then limit elseif perMinute == plantMax - planted then "tanam" else "panen"
		end
		local goods = perMinute * row.cuts
		left -= perMinute * row.minutes
		row.used = perMinute * row.minutes
		planted += perMinute
		cut += goods
		local cooked = math.min(goods, cook)
		cook -= cooked
		-- steady pressure on the price: what is sold in the time it takes to fade
		local sold = goods - cooked + cooked / Mesin.batch
		local market = math.clamp(
			1 - sold * way.pressure * Market.pressurePerItem * Market.decaySeconds / 60 / 2,
			Market.minMultiplier,
			1
		)
		local worth = (goods - cooked) + cooked / Mesin.batch * Traits.multiplier({ "olahan" })
		carried += sold
		total += worth * row.price * market * way.pay - perMinute * row.cost
	end
	if left > slots * 0.15 and limit == "slots" then
		limit = "bibit"
	end
	local run = math.min(planted, autoPlant) * (Mesin.owned(state, "tanam") and Mesin.owned(state, "tanam").run or 0)
		+ math.min(cut, autoHarvest) * (Mesin.owned(state, "panen") and Mesin.owned(state, "panen").run or 0)
	local growing = 0 -- how long the crops of this plan take to their first harvest, by slot
	for _, row in rows do
		growing += (row.used or 0) * row.first / math.max(1, slots - left)
	end
	return math.max(1, total - run), limit, math.max(1, growing), carried
end

-- The ways this save can sell: { load, seconds, pay, pressure }.
local function ways(state)
	local sack = Tools.tier("karung", state.tools.karung)
	local list =
		{ { load = Game.sackBaseCapacity + (sack and sack.sack or 0), seconds = TRIP.sack, pay = 1, pressure = 1 } }
	for _, id in Garasi.order do
		local own = Garasi.own(state, id)
		if own then
			local load = Garasi.capacity(id, own)
			table.insert(list, {
				load = load,
				seconds = TRIP[id] / (0.4 + 0.6 * Garasi.speed(id, own)), -- loading and unloading take their time too
				pay = Garasi.pay(load),
				pressure = Garasi.pressure,
			})
		end
	end
	local driver = Mesin.owned(state, "angkut")
	if driver and driver.sell then
		table.insert(
			list,
			{
				load = math.huge,
				most = driver.sell * 60 / Mesin.passSeconds,
				seconds = 0,
				pay = 1 - driver.sellCut,
				pressure = 1,
			}
		)
	end
	return list
end

-- Rp per minute with the best way to sell, and which part of the farm holds it back.
local function income(state, work)
	local best, limit, growing, used
	for _, way in ways(state) do
		local goods, total, why, slow, share = 0, 0, "slots", 1, 1
		for _ = 1, 4 do -- more goods, more trips, less time to grow them
			local selling = math.min(60 * work * MOST, goods / way.load * way.seconds)
			total, why, slow, goods = plan(state, work, selling, way)
			local can = if way.most
				then way.most
				elseif way.seconds > 0 then 60 * work * MOST / way.seconds * way.load
				else goods
			share = math.min(1, can / math.max(goods, 1e-6))
			goods *= share
		end
		total *= share
		if not best or total > best then
			best, limit, growing, used = total, if share < 0.99 then "angkut" else why, slow, way
		end
	end
	return best, limit, growing, used
end

-- Everything for sale now: { name, cost, apply }.
local function offers(state)
	local list = {}
	if state.slots < Game.maxTiles then
		local cost, count = 0, math.min(3, Game.maxTiles - state.slots)
		for extra = 0, count - 1 do
			cost += Game.tilePrice(state.slots + extra)
		end
		table.insert(list, {
			name = "slot",
			cost = cost,
			apply = function(s)
				s.slots += count
			end,
		})
	end
	local parcel = Lahan.nextParcel(state.land)
	if parcel and hasRank(state, Lahan.rank) then
		table.insert(list, {
			name = "tanah " .. state.land + 1,
			cost = parcel.price,
			apply = function(s)
				s.land += 1
			end,
		})
	end
	for _, lineId in { "gembor", "cangkul", "karung" } do
		local tier = Tools.next(lineId, state.tools[lineId])
		if tier and hasRank(state, Tools.list[lineId].rank) then
			table.insert(list, {
				name = tier.id,
				cost = tier.cost,
				apply = function(s)
					s.tools[lineId] = tier.id
				end,
			})
		end
	end
	for _, lineId in Mesin.order do
		local tier = Mesin.next(lineId, state.mesin.owned[lineId])
		if
			tier
			and hasRank(state, tier.rank)
			and lineId ~= "semprot"
			and not (tier.vehicle and not Garasi.own(state, tier.vehicle))
		then
			table.insert(list, {
				name = tier.id,
				cost = tier.cost,
				apply = function(s)
					s.mesin.owned[lineId] = tier.id
				end,
			})
		end
	end
	for _, id in if Garasi.enabled then Garasi.order else {} do
		local vehicle, own = Garasi.list[id], Garasi.own(state, id)
		if not own and hasRank(state, vehicle.rank) then
			table.insert(list, {
				name = id,
				cost = vehicle.cost,
				apply = function(s)
					s.garasi.punya[id] = { mesin = 0, ban = 0, bak = 0, knalpot = false, cat = "merah" }
				end,
			})
		elseif own then
			for _, part in { "mesin", "bak" } do
				local tier = Garasi.next(id, part, own[part])
				if tier then
					table.insert(list, {
						name = `{id} {part} {own[part] + 1}`,
						cost = tier.cost,
						apply = function(s)
							s.garasi.punya[id] = Garasi.own(s, id)
							s.garasi.punya[id][part] += 1
						end,
					})
				end
			end
		end
	end
	return list
end

local function clone(state)
	local copy = table.clone(state)
	copy.tools = table.clone(state.tools)
	copy.garasi = { punya = table.clone(state.garasi.punya), pakai = "", muatan = {} }
	copy.mesin = { owned = table.clone(state.mesin.owned) }
	return copy
end

local function run(who, hours, say)
	local state = newState()
	local report = { ranks = {}, bought = {}, longest = 0, longestAt = 0, last = 0 }
	for minute = 1, hours * 60 do
		-- the plan's income is only there once its crops have ripened, so the real one follows it with that delay
		local rate, limit, delay = income(state, who.work)
		state.flow += (rate - state.flow) * (if rate > state.flow then 1 - math.exp(-1 / delay) else 1)
		state.cash += state.flow
		state.earned += state.flow
		for index = Game.rankIndex[state.rank] + 1, #Game.rankOrder do
			local rank = Game.rankOrder[index]
			local need = Game.rankRequirements[rank]
			if state.earned < need.lifetimeEarned or state.slots < need.tilesOwned then
				break
			end
			state.rank = rank
			report.ranks[rank] = minute
			say(string.format("%4d  PANGKAT %s", minute, rank))
		end
		for _ = 1, 20 do
			rate, limit = income(state, who.work)
			local best, bestScore
			for _, offer in offers(state) do
				local after = clone(state)
				offer.apply(after)
				local gain = income(after, who.work) - rate
				-- a thing without a number in this model (sack, barn, kitchen room) is still bought once it is cheap
				local payback = if gain > 0.01 then offer.cost / gain else math.max(60, offer.cost / rate * 4)
				local nextRank = Game.rankOrder[Game.rankIndex[state.rank] + 1]
				if offer.name == "slot" and nextRank and state.slots < Game.rankRequirements[nextRank].tilesOwned then
					payback = math.min(payback, offer.cost / rate * 2)
				end
				if not bestScore or payback < bestScore then
					best, bestScore = offer, payback
				end
			end
			if not best or best.cost > state.cash then
				break
			end
			state.cash -= best.cost
			best.apply(state)
			if minute - report.last > report.longest then
				report.longest, report.longestAt = minute - report.last, report.last
			end
			report.last = minute
			if best.name ~= "slot" then
				report.bought[best.name] = minute
				say(
					string.format(
						"%4d  beli %-18s Rp %-8d (sebelumnya %d/menit, macet di %s)",
						minute,
						best.name,
						best.cost,
						rate,
						limit
					)
				)
			end
		end
		if minute % 30 == 0 then
			rate, limit = income(state, who.work)
			say(
				string.format(
					"%4d  -- %d/menit, %d slot, total Rp %d, macet di %s",
					minute,
					state.flow,
					slotsOf(state),
					state.earned,
					limit
				)
			)
		end
	end
	report.state = state
	report.finished = #offers(state) == 0
	return report
end

local hours, quiet = 5, false
for _, arg in process.args do
	hours = tonumber(arg) or hours
	quiet = quiet or arg == "--quiet"
end
for _, who in PLAYERS do
	print(`== {who.name}`)
	local report = run(who, hours, if quiet or who.name ~= "biasa" then function() end else print)
	local ranks = {}
	for _, rank in Game.rankOrder do
		if report.ranks[rank] then
			table.insert(ranks, `{rank} menit {report.ranks[rank]}`)
		end
	end
	print(table.concat(ranks, ", "))
	print(
		`jeda terlama tanpa beli apa pun: {report.longest} menit, mulai menit {report.longestAt}; pembelian terakhir menit {report.last}`
	)
end
