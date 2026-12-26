--!nocheck
-- Stalls, food and fishing (Config/Lapak, Makanan, Mancing): what is offered, what is paid, what cannot be done twice.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Lapak, Makan and Mancing", function()
		local env, Lapak, Makanan, Mancing, Produce, Crops, Strings, Inventory
		local Stalls, Meals, Fishing, notify, player, data, busy, near, clock, shelf, sus, states
		local function setup()
			env = Env.new()
			Lapak = env:require("shared/Config/Lapak")
			Makanan = env:require("shared/Config/Makanan")
			Mancing = env:require("shared/Config/Mancing")
			Produce = env:require("shared/Produce")
			Crops = env:require("shared/Config/Crops")
			Strings = env:require("shared/Strings")
			Inventory = env:require("shared/Inventory")
			local Game = env:require("shared/Config/Game")
			local playerData = Fakes.playerData()
			notify = Fakes.notify()
			busy, near, shelf, sus, states = false, true, {}, 0, {}
			local remotes = Fakes.remotes(env)
			remotes.Mancing_State.FireClient = function(_, _, phase)
				table.insert(states, phase)
			end
			env:mock("shared/Remotes", remotes)
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Law/RaidService", {
				isBusy = function()
					return busy
				end,
			})
			env:mock("server/Law/SusService", {
				reduce = function(_, amount)
					sus += amount
				end,
			})
			env:mock("server/Progression/RankService", {
				addNamaBaik = function() end,
			})
			env:mock("server/World/Genggam", {
				hold = function() end,
				drop = function() end,
			})
			env:mock("server/World/Props", {})
			env:mock("server/Economy/ShopService", {
				stock = function()
					return shelf
				end,
			})
			local economy = {}
			function economy.near()
				return near
			end
			function economy.sync() end
			function economy.hasRank(d, rank)
				return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
			end
			function economy.addCash(p, amount)
				playerData.get(p).cash += amount
			end
			function economy.trySpend(p, amount)
				local d = playerData.get(p)
				if d.cash < amount then
					return false
				end
				d.cash -= amount
				return true
			end
			function economy.countMatching(p, match)
				local count = 0
				for _, stack in playerData.get(p).produce do
					if match(stack) then
						count += stack.count
					end
				end
				return count
			end
			function economy.sellMatching(p, match, limit, pay)
				local d, sold, value = playerData.get(p), 0, 0
				for key, stack in table.clone(d.produce) do
					local amount = if match(stack) then math.min(stack.count, limit - sold) else 0
					if amount > 0 then
						stack.count -= amount
						sold += amount
						value += amount * Crops.list[stack.crop].sellPrice * pay
						if stack.count <= 0 then
							d.produce[key] = nil
						end
					end
				end
				d.cash += value
				return sold, value
			end
			env:mock("server/Economy/EconomyService", economy)
			Meals = env:require("server/World/MakanService")
			Fishing = env:require("server/World/MancingService")
			Stalls = env:require("server/Economy/LapakService")
			clock = 12
			Stalls.clock = function()
				return clock
			end
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			data.rank, data.cash, data.tilesOwned = "petani", 1000, 24
			for id in Lapak.list do
				Stalls.place(id, env.Vector3.new(0, 0, 0))
			end
		end
		t:beforeEach(setup)

		local function give(cropId, count, tier)
			for _ = 1, count do
				Produce.add(data.produce, cropId, 1, { tier = tier })
			end
		end
		local function daily()
			for id in Lapak.wanting(Lapak.day(env.wallTime)) do
				local cropId = Stalls.wanted(data, id, Lapak.day(env.wallTime))
				if cropId then
					return id, cropId
				end
			end
			error("nobody wants anything")
		end

		t:it("names every stall, food, fish and talk in both languages", function()
			for id, stall in Lapak.list do
				expect(table.find(Lapak.order, id) ~= nil):toBe(true)
				for _, key in { "lapak_" .. id, "prompt_lapak_" .. stall.kind, "lapak_talk_" .. stall.kind } do
					expect(Strings.raw[key] ~= nil):toBe(true)
				end
				for _, foodId in stall.menu or {} do
					expect(Makanan.list[foodId] ~= nil):toBe(true)
				end
				for _, cropId in stall.crops or {} do
					expect(Crops.list[cropId] ~= nil):toBe(true)
				end
			end
			expect(#Lapak.order):toBe(25)
			for id in Makanan.list do
				expect(Strings.raw["food_" .. id] ~= nil):toBe(true)
			end
			for id, fish in Mancing.list do
				expect(table.find(Mancing.order, id) ~= nil):toBe(true)
				expect(Strings.raw[if fish.junk then "n_mancing_" .. id else "ikan_" .. id] ~= nil):toBe(true)
			end
		end)

		t:it("keeps every bonus small, and the market price under its ceiling", function()
			for _, food in Makanan.list do
				for kind, value in food.bonus do
					expect(table.find(Makanan.kinds, kind) ~= nil):toBe(true)
					expect(value > 1 and value <= 1.4):toBe(true)
				end
				expect((food.bonus.jual or 1) <= Makanan.MAX_JUAL):toBe(true)
			end
		end)

		t:it("lets the same two buyers want something all day, and others the next days", function()
			local seen = {}
			for day = 100, 130 do
				local count = 0
				for id in Lapak.wanting(day) do
					seen[id] = true
					count += 1
				end
				expect(count):toBe(Lapak.open)
			end
			expect(seen.sayur and seen.bumbu and seen.kelontong):toBe(true)
		end)

		t:it("buys the wanted crop up to today's amount, and not again until tomorrow", function()
			local id, cropId = daily()
			expect(Stalls.view(player, id).rows[1].icon):toBe("crop_" .. cropId) -- the name UI/Icons knows; it showed a "?"
			local limit = Stalls.amount(data, id, cropId)
			give(cropId, limit + 10)
			expect(Stalls.act(player, id, "jual")):toBe(true)
			expect(Produce.count(data.produce)):toBe(10)
			expect(data.cash):toBe(1000 + limit * Crops.list[cropId].sellPrice * Lapak.daily.pay)
			expect(Stalls.act(player, id, "jual")):toBe(false)
			env.wallTime += Lapak.daySeconds * 60
			local later = Stalls.view(player, id)
			expect(later ~= nil):toBe(true)
			expect(data.lapak.day):toBe(Lapak.day(env.wallTime))
		end)

		t:it("only asks for what the rank can grow", function()
			data.rank = "gurem"
			for day = 1, 60 do
				for _, id in { "sayur", "bumbu", "kelontong", "borong" } do
					local cropId = Stalls.wanted(data, id, day)
					expect(cropId == nil or Crops.list[cropId].rank == "gurem"):toBe(true)
				end
			end
		end)

		t:it("takes only good produce at the fruit shop", function()
			give("padi", 5)
			expect(Stalls.act(player, "buah", "jual")):toBe(false)
			give("padi", 3, "super")
			expect(Stalls.act(player, "buah", "jual")):toBe(true)
			expect(Produce.count(data.produce)):toBe(5)
		end)

		t:it("opens the night market at night only", function()
			give("padi", 40)
			expect(Stalls.act(player, "malam_1", "es_degan")):toBe(false)
			clock = 21
			expect(Stalls.act(player, "malam_1", "es_degan")):toBe(true)
			expect(Lapak.isOpen({ hours = { 22, 2 } }, 1)):toBe(true)
			expect(Lapak.isOpen({ hours = { 22, 2 } }, 12)):toBe(false)
		end)

		t:it("refuses from afar, in a raid, and rows that are not on the panel", function()
			near = false
			expect(Stalls.act(player, "warkop", "kopi")):toBe(false)
			near, busy = true, true
			expect(Stalls.act(player, "warkop", "kopi")):toBe(false)
			busy = false
			expect(Stalls.act(player, "warkop", "sate")):toBe(false)
			expect(Stalls.act(player, "nowhere", "kopi")):toBe(false)
			expect(Stalls.act(player, "warkop", 5)):toBe(false)
			expect(data.cash):toBe(1000)
		end)

		t:it("gives one meal's bonus at a time and ends it", function()
			local humanoid = { WalkSpeed = 16 }
			player.Character.Humanoid = humanoid
			expect(Stalls.act(player, "warkop", "kopi")):toBe(true)
			expect(data.cash):toBe(1000 - Makanan.list.kopi.price)
			expect(humanoid.WalkSpeed):toBe(env:require("shared/Config/Tenaga").jalan * 1.15)
			humanoid.WalkSpeed = 0 -- in jail: coffee does not break anybody out
			Meals.tick(env.wallTime)
			expect(humanoid.WalkSpeed):toBe(0)
			humanoid.WalkSpeed = 16
			expect(Makanan.of(player, "jalan")):toBe(1.15)
			expect(Stalls.act(player, "warkop", "mi")):toBe(false) -- still chewing
			env:advance(10)
			expect(Stalls.act(player, "warkop", "mi")):toBe(true)
			expect(Makanan.of(player, "jalan")):toBe(1)
			expect(Makanan.of(player, "jual")):toBe(1.03)
			Meals.tick(env.wallTime + Makanan.list.mi.seconds + 1)
			expect(Makanan.of(player, "jual")):toBe(1)
			expect(Meals.current(player)):toBe(nil)
			expect(humanoid.WalkSpeed):toBe(env:require("shared/Config/Tenaga").jalan)
		end)

		t:it("does not trust a bonus that is too big", function()
			player:SetAttribute("Bonus_jual", 50)
			expect(Makanan.of(player, "jual")):toBe(Makanan.MAX_JUAL)
			player:SetAttribute("Bonus_jual", 0 / 0)
			expect(Makanan.of(player, "jual")):toBe(1)
		end)

		t:it("grills the plainest fish you bring, and never a rare one", function()
			Inventory.add(data, "ikan_koi", 1)
			expect(Stalls.act(player, "angkringan", "ikan_bakar")):toBe(false)
			Inventory.add(data, "ikan_gurame", 1)
			Inventory.add(data, "ikan_mujair", 1)
			expect(Stalls.act(player, "angkringan", "ikan_bakar")):toBe(true)
			expect(Inventory.get(data, "ikan_mujair")):toBe(0)
			expect(Inventory.get(data, "ikan_gurame")):toBe(1)
		end)

		t:it("sells seeds the shop has not got, dearer, ten a day", function()
			shelf = {}
			for _, cropId in Crops.order do
				shelf[cropId] = 5
			end
			expect(#Stalls.view(player, "bibit_1").rows):toBe(0)
			shelf.padi, shelf.jagung = nil, 0
			local first = Stalls.seed(player, data, "bibit_1", 1)
			local IconMap = env:require("shared/IconMap")
			for _, row in Stalls.view(player, "bibit_1").rows do
				expect(IconMap.crops[string.sub(row.icon, 6)] ~= nil and string.sub(row.icon, 1, 5) == "crop_"):toBe(true)
			end
			expect(first ~= Stalls.seed(player, data, "bibit_2", 1)):toBe(true)
			data.cash = 100000
			expect(Stalls.act(player, "bibit_1", "5")):toBe(true)
			expect(Stalls.act(player, "bibit_1", "5")):toBe(true)
			expect(Stalls.act(player, "bibit_1", "1")):toBe(false)
			expect(Stalls.act(player, "bibit_1", "-5")):toBe(false)
		end)

		t:it("takes security money once a day", function()
			expect(Stalls.act(player, "aman", "bayar")):toBe(true)
			expect(sus):toBe(Lapak.aman.sus)
			expect(data.cash):toBe(1000 - Lapak.aman.min)
			expect(Stalls.act(player, "aman", "bayar")):toBe(false)
		end)

		t:it("lands a fish only while it bites", function()
			local function half()
				return 0
			end
			expect(Fishing.cast(player, 1, 100, half)):toBe(true)
			expect(Fishing.pull(player, 101, half)):toBe(nil) -- too soon
			expect(Fishing.phase(player)):toBe("idle")
			Fishing.cast(player, 1, 200, half)
			Fishing.tick(200 + Mancing.wait[1] + 0.05)
			expect(Fishing.phase(player)):toBe("bite")
			expect(Fishing.pull(player, 200 + Mancing.wait[1] + 0.5, half)):toBe("mujair")
			expect(Inventory.get(data, "ikan_mujair")):toBe(1)
			expect(data.mancing.caught.mujair):toBe(1)
			Fishing.cast(player, 1, 300, half)
			expect(Fishing.pull(player, 300 + Mancing.wait[1] + 9, half)):toBe(nil) -- too late
			expect(Inventory.get(data, "ikan_mujair")):toBe(1)
			near = false
			Fishing.cast(player, 1, 400, half)
			Fishing.tick(401)
			expect(Fishing.phase(player)):toBe(nil)
			expect(states[#states]):toBe("off")
		end)

		t:it("sells fish, the rare ones dearer at the other shop, and junk nowhere", function()
			Inventory.add(data, "ikan_lele", 3)
			Inventory.add(data, "ikan_koi", 1)
			expect(Stalls.act(player, "daging", "lele")):toBe(false)
			expect(Stalls.act(player, "daging", "koi")):toBe(true)
			local times = Lapak.byRank("ikan", data.rank)
			expect(data.cash):toBe(1000 + 240 * times)
			expect(Stalls.act(player, "ikan", "semua")):toBe(true)
			expect(data.cash):toBe(1000 + (240 + 30) * times)
			expect(Stalls.act(player, "ikan", "semua")):toBe(false)
		end)

		t:it("pays less for fishing than the smallest farm earns", function()
			local weight, worth = 0, 0
			for _, fish in Mancing.list do
				weight += fish.weight
				worth += fish.weight * fish.price
			end
			local seconds = (Mancing.wait[1] + Mancing.wait[2]) / 2 + 2 -- a bite, a press, a new cast
			local perMinute = worth / weight * 60 / seconds
			local Game = env:require("shared/Config/Game")
			local farm = Game.startTiles * Crops.list.padi.sellPrice * 60 / Crops.list.padi.growSeconds
			expect(perMinute < farm):toBe(true)
			expect(perMinute > farm / 4):toBe(true)
		end)
	end)
end
