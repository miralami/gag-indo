--!nocheck
-- Machines (Config/Mesin, D33): the ladder, what a save owns, buying, and one pass of every automatic machine.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Mesin config", function()
		local env, Mesin, Strings, Game
		t:beforeEach(function()
			env = Env.new()
			Mesin = env:require("shared/Config/Mesin")
			Strings = env:require("shared/Strings")
			Game = env:require("shared/Config/Game")
		end)

		t:it("lists every line once, dearer at every step, with text and a rank that exists", function()
			local seen = {}
			for _, lineId in Mesin.order do
				local line = Mesin.list[lineId]
				expect(Strings.raw[line.label]):toBeTruthy()
				local cost = 0
				for _, tier in line.tiers do
					expect(seen[tier.id]):toBeNil()
					seen[tier.id] = true
					expect(tier.cost > cost):toBe(true)
					cost = tier.cost
					expect(Game.rankIndex[tier.rank]):toBeTruthy()
					expect(Strings.raw["mesin_tier_" .. tier.id]):toBeTruthy()
					expect(Strings.raw["mesin_info_" .. tier.id]):toBeTruthy()
				end
			end
			for lineId in Mesin.list do
				expect(table.find(Mesin.order, lineId) ~= nil):toBe(true)
			end
		end)

		t:it("never takes an effect away with the next tier", function()
			for _, lineId in Mesin.order do
				local tiers = Mesin.list[lineId].tiers
				for index = 2, #tiers do
					for key in tiers[index - 1] do
						if key ~= "run" and key ~= "vehicle" then
							expect(tiers[index][key] ~= nil):toBe(true)
						end
					end
				end
			end
		end)

		t:it("reads effects from the save, and a damaged save as nothing", function()
			expect(Mesin.value({ mesin = { owned = { air = "pintu_air" } } }, "grow")):toBe(1.1)
			for _, bad in { {}, { mesin = 3 }, { mesin = { owned = "x" } }, { mesin = { owned = { air = "ufo" } } } } do
				expect(Mesin.value(bad, "grow")):toBeNil()
				expect(Mesin.count(bad)):toBe(0)
			end
		end)

		t:it("does nothing while the feature is off", function()
			Mesin.enabled = false
			expect(Mesin.value({ mesin = { owned = { air = "pompa" } } }, "grow")):toBeNil()
		end)
	end)

	t:describe("MesinService", function()
		local env, Mesin, Service, Produce, playerData, notify, player, data, ready, calls, stock
		t:beforeEach(function()
			env = Env.new()
			Mesin = env:require("shared/Config/Mesin")
			Produce = env:require("shared/Produce")
			playerData = Fakes.playerData()
			notify = Fakes.notify()
			ready, calls, stock = {}, { sold = 0, planted = 0, seeds = 0, hauled = 0 }, { padi = 100 }
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Economy/EconomyService", {
				hasRank = function(d, rank)
					local Game = env:require("shared/Config/Game")
					return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
				end,
				trySpend = function(_, amount)
					if data.cash < amount then
						return false
					end
					data.cash -= amount
					return true
				end,
				sellFromStore = function(_, limit)
					calls.sold = limit
					return limit, 0
				end,
			})
			env:mock("server/Economy/ShopService", {
				stock = function()
					return stock
				end,
				buyFor = function(_, _, _, amount)
					calls.seeds += amount
					return true
				end,
			})
			env:mock("server/Farm/StorageService", {
				publish = function() end,
				used = function(d)
					return Produce.count(d.gudang.stacks)
				end,
				capacity = function()
					return 40
				end,
				haul = function(_, limit)
					calls.hauled = limit
					return limit
				end,
			})
			env:mock("server/Farm/FarmService", {
				readyForHelp = function()
					return table.clone(ready)
				end,
				harvestToStorage = function(_, index)
					table.remove(ready, table.find(ready, index))
					Produce.add(data.gudang.stacks, "padi", 0.9)
					return true
				end,
				selectedSeed = function()
					return "padi"
				end,
				seedCount = function()
					return 2
				end,
				wantedSeeds = function()
					return { padi = 10 }
				end,
				plantAuto = function(_, limit)
					calls.planted = limit
					return limit
				end,
			})
			Service = env:require("server/Farm/MesinService")
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			data.rank = "tuanTanah"
			data.cash = 1000000
			data.mesin = { owned = {}, off = {} }
		end)

		local function own(lineId, tierId)
			data.mesin.owned[lineId] = tierId
		end

		t:it("sells the tiers in order for their price and stops at the last", function()
			local line = Mesin.list.tanam
			data.cash = 1e7
			for _, tier in line.tiers do
				local cash = data.cash
				expect(Service.buy(player, "tanam")):toBe(true)
				expect(data.mesin.owned.tanam):toBe(tier.id)
				expect(player:GetAttribute("Mesin_tanam")):toBe(tier.id)
				expect(cash - data.cash):toBe(tier.cost)
			end
			expect(Service.buy(player, "tanam")):toBe(false)
			expect(notify.keys(player)):toContain("n_mesin_maxed")
		end)

		t:it("refuses an unknown line, a low rank and an empty wallet", function()
			expect(Service.buy(player, "roket")):toBe(false)
			data.rank = "gurem"
			expect(Service.buy(player, "tanam")):toBe(false)
			data.rank, data.cash = "petani", 5
			expect(Service.buy(player, "tanam")):toBe(false)
			expect(next(data.mesin.owned)):toBeNil()
		end)

		t:it("repairs a damaged save instead of throwing", function()
			data.mesin = "rusak"
			expect(Service.buy(player, "air")):toBe(true)
			data.mesin = nil
			expect(Service.step(player).harvested):toBe(0)
		end)

		t:it("does nothing by itself with hand tools only", function()
			own("tanam", "bajak")
			own("panen", "sabit_besar")
			ready = { 1, 2 }
			local report = Service.step(player)
			expect(report.harvested + report.planted):toBe(0)
			expect(Service.toggle(player, "tanam")):toBe(false)
		end)

		t:it("harvests up to its speed and burns fuel for every item", function()
			own("panen", "mesin_panen")
			ready = { 1, 2, 3, 4, 5, 6, 7, 8 }
			local tier = Mesin.list.panen.tiers[2]
			expect(Service.step(player).harvested):toBe(tier.harvestAuto)
			expect(data.cash):toBe(1000000 - tier.harvestAuto * tier.run)
		end)

		t:it("waits without fuel money, without room, in jail and when switched off", function()
			own("panen", "mesin_panen")
			ready = { 1, 2 }
			data.cash = 0
			expect(Service.step(player).harvested):toBe(0)
			data.cash = 100
			player:SetAttribute("InJail", true)
			expect(Service.step(player).harvested):toBe(0)
			player:SetAttribute("InJail", nil)
			expect(Service.toggle(player, "panen")):toBe(true)
			expect(Service.step(player).harvested):toBe(0)
			expect(Service.toggle(player, "panen")):toBe(true)
			for _ = 1, 40 do
				Produce.add(data.gudang.stacks, "padi", 1)
			end
			expect(Service.step(player).harvested):toBe(0)
		end)

		t:it(
			"cooks three common goods into one, the dearest crop first, and never a rare, hot or cooked one",
			function()
				own("dapur", "tungku")
				local store = data.gudang.stacks
				for _ = 1, 4 do
					Produce.add(store, "padi", 1)
					Produce.add(store, "kopi", 1)
					Produce.add(store, "durian", 1, { tier = "sultan" })
					Produce.add(store, "sawit", 1, { traits = { "oplosan" } })
				end
				expect(Service.step(player).cooked):toBe(1)
				expect(store["kopi|biasa|olahan"].count):toBe(1)
				expect(store["kopi|biasa|"].count):toBe(1)
				expect(Service.step(player).cooked):toBe(1)
				expect(store["padi|biasa|olahan"].count):toBe(1)
				expect(Service.step(player).cooked):toBe(0)
				expect(store["durian|sultan|"].count):toBe(4)
			end
		)

		t:it("buys only the seeds the tractor lacks, and only with an agent", function()
			own("tanam", "traktor")
			Service.step(player)
			expect(calls.seeds):toBe(0)
			own("bibit", "agen_bibit")
			Service.step(player)
			expect(calls.seeds):toBe(8)
			expect(calls.planted):toBe(6)
		end)

		t:it("hauls with a cart and sells only with a pickup", function()
			own("angkut", "gerobak_angkut")
			Service.step(player)
			expect(calls.hauled):toBe(10)
			expect(calls.sold):toBe(0)
			own("angkut", "pikap")
			Service.step(player)
			expect(calls.sold):toBe(15)
		end)
	end)
end
