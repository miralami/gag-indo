--!nocheck
-- Order board (Config/Pesanan): what is asked, what may be sent, what is paid, and what a damaged save does.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("PesananService", function()
		local env, Config, Service, Produce, Crops, Strings, notify, player, data, earned, good
		t:beforeEach(function()
			env = Env.new()
			Config = env:require("shared/Config/Pesanan")
			Produce = env:require("shared/Produce")
			Crops = env:require("shared/Config/Crops")
			Strings = env:require("shared/Strings")
			local Game = env:require("shared/Config/Game")
			local playerData = Fakes.playerData()
			notify = Fakes.notify()
			earned, good = 0, 0
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Progression/RankService", {
				addNamaBaik = function(_, amount)
					good += amount
				end,
			})
			env:mock("server/Farm/StorageService", { publish = function() end })
			env:mock("server/Economy/EconomyService", {
				sync = function() end,
				hasRank = function(d, rank)
					return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
				end,
				addCash = function(_, amount)
					earned += amount
				end,
			})
			Service = env:require("server/Economy/PesananService")
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			data.rank = "petani"
		end)

		local function order(fields)
			local new = { id = 7, crop = "padi", count = 5, sent = 0, olahan = false, from = "warteg", reward = 500 }
			new.endsAt = env.wallTime + 100
			for key, value in fields or {} do
				new[key] = value
			end
			data.pesanan = { list = { new }, nextAt = env.wallTime + 50, serial = 9 }
			return new
		end
		local function add(sack, count, options)
			for _ = 1, count do
				Produce.add(sack, "padi", 1, options)
			end
		end

		t:it("fills a new board at once with different crops the rank can grow", function()
			Service.step(player)
			expect(#data.pesanan.list):toBe(Config.slots)
			local seen = {}
			for _, item in data.pesanan.list do
				expect(seen[item.crop]):toBeNil()
				seen[item.crop] = true
				expect(Crops.list[item.crop].rank ~= "juragan"):toBe(true)
				expect(item.reward):toBe(math.floor(Crops.list[item.crop].sellPrice * item.count * Config.bonus))
				expect(item.olahan):toBe(false) -- no kitchen
			end
			expect(Service.step(player)):toBe(false)
		end)

		t:it("has text for every customer", function()
			for _, name in Config.customers do
				expect(Strings.raw["pesanan_" .. name]):toBeTruthy()
			end
		end)

		t:it("asks more of a big farm and less of a slow crop", function()
			expect(Service.amount(100, "padi", false) > Service.amount(20, "padi", false)):toBe(true)
			expect(Service.amount(60, "padi", false) > Service.amount(60, "kopi", false)):toBe(true)
			expect(Service.amount(1, "sawit", true)):toBe(Config.minCount)
			expect(Service.amount(1e9, "padi", false)):toBe(Config.maxCount)
		end)

		t:it("takes common goods from the gudang first, keeps the rare and hot ones, and pays when full", function()
			order()
			add(data.gudang.stacks, 3)
			add(data.produce, 4)
			add(data.produce, 2, { tier = "sultan" })
			add(data.produce, 2, { traits = { "oplosan" } })
			expect(Service.send(player, 7)):toBe(true)
			expect(earned):toBe(500)
			expect(good):toBe(Config.namaBaik)
			expect(#data.pesanan.list):toBe(0)
			expect(Produce.count(data.gudang.stacks)):toBe(0)
			expect(Produce.count(data.produce)):toBe(2 + 2 + 2)
		end)

		t:it("remembers a part delivery and refuses to drop such an order", function()
			local item = order()
			add(data.produce, 2)
			expect(Service.send(player, 7)):toBe(true)
			expect(item.sent):toBe(2)
			expect(earned):toBe(0)
			expect(Service.reject(player, 7)):toBe(false)
			expect(Service.send(player, 7)):toBe(false)
			expect(notify.keys(player)):toContain("n_pesanan_nothing")
		end)

		t:it("wants processed goods when it says so", function()
			order({ olahan = true, count = 1 })
			add(data.produce, 3)
			expect(Service.send(player, 7)):toBe(false)
			add(data.produce, 1, { traits = { "olahan" } })
			expect(Service.send(player, 7)):toBe(true)
			expect(Produce.count(data.produce)):toBe(3)
		end)

		t:it("pays part when the time is up, and hangs the next order only after a while", function()
			order({ sent = 2 })
			env:advance(101)
			data.pesanan.nextAt = env.wallTime + 10
			Service.step(player)
			expect(earned):toBe(math.floor(Crops.list.padi.sellPrice * 2 * Config.partial))
			expect(#data.pesanan.list):toBe(0)
			env:advance(11)
			Service.step(player)
			expect(#data.pesanan.list):toBe(1)
		end)

		t:it("lets go of an untouched order", function()
			order()
			expect(Service.reject(player, 7)):toBe(true)
			expect(#data.pesanan.list):toBe(0)
			expect(Service.reject(player, "x")):toBe(false)
		end)

		t:it("throws out damaged orders and stays shut below Petani", function()
			data.pesanan =
				{ list = { 5, { crop = "emas", count = 1 }, { crop = "padi", count = 0 / 0 } }, nextAt = "x" }
			expect(Service.send(player, 1)):toBe(false)
			expect(#data.pesanan.list):toBe(0)
			data.pesanan = "rusak"
			expect(Service.step(player)):toBe(true)
			data.rank = "gurem"
			expect(Service.step(player)):toBe(false)
		end)
	end)
end
