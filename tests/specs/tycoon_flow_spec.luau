--!nocheck
-- The whole farm running by itself for half an hour, with the real services wired together (D33): farm, gudang, shop,
-- economy, machines, farm hands and the order board. Looks for what no single spec can see: goods or money that appear
-- or vanish between two services, and a chain that stalls.

return function(t, Env, Fakes)
	local expect = t.expect

	local function makeFarm(slots, owned)
		local env = Env.new()
		env.globals.task.spawn = function() end
		env.services.CollectionService = {}
		local cf = setmetatable({}, {
			__mul = function(self)
				return self
			end,
		})
		local function node(name)
			local self = { Name = name, _children = {}, _attributes = {}, CFrame = cf, Size = env.Vector3.new(3, 1, 3) }
			self.Position = env.Vector3.new(0, 0, 0)
			function self:SetAttribute(key, value)
				self._attributes[key] = value
			end
			function self:GetAttribute(key)
				return self._attributes[key]
			end
			function self:FindFirstChild(child)
				return self._children[child]
			end
			function self:Destroy() end
			function self:Emit() end
			return self
		end
		env.globals.Instance = { new = node }
		env.globals.CFrame = {
			new = function()
				return cf
			end,
			Angles = function()
				return cf
			end,
		}
		env.globals.Color3.fromHex = function()
			return {}
		end
		for _, name in { "NumberRange", "NumberSequence", "ColorSequence", "Vector2" } do
			env.globals[name] = {
				new = function()
					return {}
				end,
			}
		end
		getmetatable(env.Vector3.new(0, 0, 0)).__mul = function(a, b)
			return env.Vector3.new(a.X * b, a.Y * b, a.Z * b)
		end

		local playerData, notify = Fakes.playerData(), Fakes.notify()
		local tiles = {}
		for index = 1, slots do
			tiles[index] = node("Tile_" .. index)
			tiles[index]._children.Prompt = { Enabled = false }
		end
		local plot = { index = 1, tiles = tiles }
		env:mock("shared/Remotes", Fakes.remotes(env))
		env:mock("server/Data/PlayerData", playerData)
		env:mock("server/Net/Notify", notify)
		env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
		env:mock("server/Net/State", { touch = function() end })
		env:mock("server/Analytics/Analytics", Fakes.analytics())
		env:mock("server/Events/CabaiEvent", {
			multiplier = function()
				return 1
			end,
		})
		env:mock("server/World/Village", {
			getPosition = function()
				return env.Vector3.new(0, 0, 0)
			end,
			onPasar = function() end,
		})
		env:mock("server/Live/LiveConfig", {
			getRuntime = function()
				return { musim = "kemarau", anomali = "none", cuaca = "cerah" }
			end,
		})
		env:mock("server/Season/SeasonService", {
			musim = function()
				return "kemarau"
			end,
			growSeconds = function(seconds)
				return seconds
			end,
			dry = function()
				return false
			end,
		})
		env:mock("server/Progression/BadgeService", { award = function() end })
		env:mock("server/Progression/OnboardingService", { advance = function() end })
		env:mock("server/Progression/QuestService", { progress = function() end })
		env:mock("server/Farm/PlotService", {
			getPlotOf = function()
				return plot
			end,
			onTilePrompt = function() end,
		})

		local player = Fakes.player(env)
		local data = playerData.set(player, Fakes.newData(env))
		data.tilesOwned, data.rank, data.cash = slots, "tuanTanah", 50000
		data.stats.harvests = 9
		data.mesin = { owned = owned or {}, off = {} }
		return {
			env = env,
			player = player,
			data = data,
			tiles = tiles,
			Produce = env:require("shared/Produce"),
			Farm = env:require("server/Farm/FarmService"),
			Storage = env:require("server/Farm/StorageService"),
			Shop = env:require("server/Economy/ShopService"),
			Market = env:require("server/Economy/MarketService"),
			Mesin = env:require("server/Farm/MesinService"),
			Orders = env:require("server/Economy/PesananService"),
			Worker = env:require("server/Farm/WorkerService"),
		}
	end

	local function run(farm, minutes, each)
		for pass = 1, minutes * 6 do
			farm.env:advance(10)
			farm.Shop.tick(farm.player)
			farm.Farm.tick()
			farm.Market.tick(farm.env.wallTime)
			farm.Mesin.step(farm.player)
			if each then
				each(pass)
			end
		end
	end

	local FULL = {
		lumbung = "lumbung_besar",
		tanam = "traktor_besar",
		panen = "mesin_panen_besar",
		air = "pompa",
		bibit = "agen_bibit",
		angkut = "pikap",
		dapur = "tungku",
	}

	t:describe("Tycoon flow", function()
		t:it("a full set of machines runs a farm for an hour without the player, and earns steadily", function()
			local farm = makeFarm(48, FULL)
			local start, half = farm.data.lifetimeEarned, 0
			run(farm, 60, function(pass)
				local data = farm.data
				expect(data.cash >= 0 and data.cash == math.floor(data.cash)):toBe(true)
				expect(farm.Storage.used(data) <= farm.Storage.capacity(farm.player, data)):toBe(true)
				for _, stack in data.gudang.stacks do
					expect(stack.count > 0 and stack.count == math.floor(stack.count)):toBe(true)
				end
				if pass == 180 then
					half = data.lifetimeEarned
				end
			end)
			local first, second = half - start, farm.data.lifetimeEarned - half
			if first < 2000 or second < first * 0.5 then
				error(`earned {first}, then {second}; barn {farm.Storage.used(farm.data)}`)
			end
		end)

		t:it("keeps what the pickup may not sell: rare goods wait in the barn for the player", function()
			local farm = makeFarm(24, FULL)
			farm.data.tiles.t1 = { crop = "padi", plantedAt = 0, growSeconds = 1, quality = 1, fate = "sultan" }
			run(farm, 5)
			local kept = 0
			for _, stack in farm.data.gudang.stacks do
				kept += if stack.tier == "sultan" then stack.count else 0
			end
			expect(kept >= 1):toBe(true)
		end)

		t:it("stops without fuel money and goes on when there is some", function()
			local farm = makeFarm(12, { tanam = "traktor" })
			farm.data.items.seed_padi, farm.data.cash = 12, 5
			expect(farm.Mesin.step(farm.player).planted):toBe(2)
			expect(farm.data.cash):toBe(1)
			expect(farm.Mesin.step(farm.player).planted):toBe(0)
			farm.data.cash = 100
			expect(farm.Mesin.step(farm.player).planted):toBe(6)
		end)

		t:it("four farm hands do the round without a machine", function()
			local farm = makeFarm(12)
			farm.data.items.seed_padi, farm.data.cash = 60, 2000
			farm.data.tanah = { b1 = { ["1"] = -1 } }
			for _, job in { "panen", "bajak", "tanam", "angkut" } do
				expect(farm.Worker.hire(farm.player, job)):toBe(true)
			end
			for _ = 1, 14 do
				farm.env:advance(20)
				farm.Worker.tick(farm.player)
				farm.Worker.tickHelpers(farm.player)
			end
			expect(farm.Storage.used(farm.data) > 12):toBe(true)
			expect(farm.data.items.seed_padi < 60 - 12):toBe(true)
			expect(farm.data.tanah.b1 == nil or farm.data.tanah.b1["1"] ~= -1):toBe(true)
		end)

		t:it("an order can be filled from what the machines put in the barn", function()
			local farm =
				makeFarm(24, { lumbung = "lumbung_besar", tanam = "traktor_besar", panen = "mesin_panen_besar" })
			farm.data.items.seed_padi = 200
			run(farm, 6)
			farm.data.pesanan = {
				list = {
					{
						id = 1,
						crop = "padi",
						count = 20,
						sent = 0,
						olahan = false,
						from = "warteg",
						reward = 900,
						endsAt = farm.env.wallTime + 60,
					},
				},
				nextAt = 0,
				serial = 5,
			}
			local cash, stock = farm.data.cash, farm.Storage.used(farm.data)
			expect(farm.Orders.send(farm.player, 1)):toBe(true)
			expect(farm.data.cash - cash):toBe(900)
			expect(stock - farm.Storage.used(farm.data)):toBe(20)
		end)
	end)
end
