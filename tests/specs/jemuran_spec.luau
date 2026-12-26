--!nocheck
-- Drying floor (Config/Jemuran): only daylight without rain counts, nothing is lost, hot goods stay out, dry goods pay.

return function(t, Env, Fakes)
	local expect = t.expect
	local env, Config, Produce, Traits, Service, playerData, notify, player, data, weather, elapsed, plot

	local function add(cropId, count, traits)
		for _ = 1, count do
			Produce.add(data.produce, cropId, 0.8, { tier = "bagus", traits = traits })
		end
	end

	t:describe("JemuranService", function()
		t:beforeEach(function()
			env = Env.new()
			env.services.CollectionService = {}
			Config = env:require("shared/Config/Jemuran")
			Produce = env:require("shared/Produce")
			Traits = env:require("shared/Config/Traits")
			playerData = Fakes.playerData()
			notify = Fakes.notify()
			weather, elapsed = "cerah", 0
			plot = { index = 3 }
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/World/Props", {})
			env:mock("server/Farm/PlotService", {
				getPlotOf = function()
					return plot
				end,
			})
			env:mock("server/Season/SeasonService", {
				dayElapsed = function()
					return elapsed
				end,
				cuaca = function()
					return weather
				end,
			})
			env:mock("server/Economy/EconomyService", {
				sync = function() end,
				hasRank = function(d, rank)
					return d.rank == rank or d.rank == "juragan"
				end,
			})
			Service = env:require("server/Farm/JemuranService")
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			data.produce = {}
			data.rank = "petani"
		end)

		local function sun(seconds)
			for second = 1, seconds do
				Service.step(player, data, Service.isSunny(), second)
			end
		end

		t:it("dries a batch in the sun and hands it back with the trait that pays", function()
			add("padi", 3, { "basah" })
			Service.use(player, 3)
			expect(Produce.count(data.produce)):toBe(0)
			expect(Service.state(data)):toBe("drying")
			sun(Config.sunSeconds)
			expect(Service.state(data)):toBe("dry")
			Service.use(player, 3)
			expect(Produce.count(data.produce)):toBe(3)
			local _, stack = next(data.produce)
			expect(stack.traits):toEqual({ "jemuran" })
			expect(stack.tier):toBe("bagus")
			expect(stack.qualitySum / stack.count):toBeNear(0.8, 1e-9)
			expect(Traits.multiplier(stack.traits)):toBeGreaterThan(1)
		end)

		t:it("does not dry at night or in rain, and gives the goods back undried", function()
			add("jagung", 2)
			Service.use(player, 3)
			weather = "hujan"
			sun(Config.sunSeconds * 2)
			weather, elapsed = "cerah", 14 * 60 -- 21:00
			sun(Config.sunSeconds * 2)
			expect(Service.state(data)):toBe("drying")
			Service.use(player, 3)
			expect(Produce.count(data.produce)):toBe(2)
			local _, stack = next(data.produce)
			expect(Produce.hasTrait(stack, "jemuran")):toBe(false)
		end)

		t:it("keeps goods on the floor while the sun is out", function()
			add("padi", 1)
			Service.use(player, 3)
			Service.use(player, 3)
			expect(Service.state(data)):toBe("drying")
			expect(table.find(notify.keys(player), "n_jemuran_wait") ~= nil):toBe(true)
		end)

		t:it("takes no more than the floor holds, and no hot, fresh-only or already dry goods", function()
			add("durian", 2)
			add("padi", 2, { "oplosan" })
			add("padi", 2, { "jemuran" })
			Service.use(player, 3)
			expect(Service.state(data)):toBe("empty")
			add("kopi", Config.capacity + 5)
			Service.use(player, 3)
			expect(Produce.count(data.jemuran.stacks)):toBe(Config.capacity)
			expect(Produce.count(data.produce)):toBe(6 + 5)
		end)

		t:it("refuses another player's floor and a rank below Petani", function()
			add("padi", 2)
			Service.use(player, 4)
			data.rank = "gurem"
			Service.use(player, 3)
			expect(Produce.count(data.produce)):toBe(2)
		end)

		t:it("survives a damaged save without inventing goods", function()
			data.jemuran =
				{ stacks = { bad = { crop = "padi", count = math.huge, qualitySum = 1 }, worse = 7 }, sun = "x" }
			expect(Service.take(data)):toBe(0)
			data.jemuran = "broken"
			expect(Service.state(data)):toBe("empty")
		end)
	end)
end
