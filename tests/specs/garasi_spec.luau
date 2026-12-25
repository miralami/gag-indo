--!nocheck
-- Own vehicles (Config/Garasi): buying, tuning, loading and selling by the load, and that nothing is paid or lost twice.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Garasi", function()
		local env, Garasi, Motor, MotorRide, Produce, Strings, Game
		local Service, notify, player, data
		local function setup()
			env = Env.new()
			Garasi = env:require("shared/Config/Garasi")
			Motor = env:require("shared/Config/Motor")
			MotorRide = env:require("shared/MotorRide")
			Produce = env:require("shared/Produce")
			Strings = env:require("shared/Strings")
			Game = env:require("shared/Config/Game")
			local playerData = Fakes.playerData()
			notify = Fakes.notify()
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Law/SusService", { add = function() end })
			env:mock("server/World/Props", {})
			env:mock("server/World/BengkelService", {
				at = function()
					return nil
				end,
				work = function() end,
			})
			env:mock("server/Vehicle/MotorService", {})
			env:mock("server/Vehicle/GarasiVisual", {})
			env:mock("server/Farm/PlotService", {
				getPlotOf = function()
					return nil
				end,
			})
			env:mock("server/Economy/LapakService", { register = function() end, refresh = function() end })
			env:mock("server/Economy/EconomyService", {
				sync = function() end,
				hasRank = function(d, rank)
					return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
				end,
				trySpend = function(p, amount)
					local d = playerData.get(p)
					if d.cash < amount then
						return false
					end
					d.cash -= amount
					return true
				end,
			})
			player = Fakes.player(env)
			data = Fakes.newData(env)
			data.rank, data.cash = "sultan", 10_000_000
			playerData.set(player, data)
			Service = env:require("server/Vehicle/GarasiService")
		end
		t:beforeEach(setup)

		local function fill(sack, count, tier, traits)
			sack[Produce.key("padi", tier, traits)] =
				{ crop = "padi", tier = tier or "biasa", traits = traits or {}, count = count, qualitySum = count }
		end

		t:it("has a vehicle, prices that climb, paints and words for everything", function()
			for _, id in Garasi.order do
				local vehicle = Garasi.list[id]
				expect(Motor.kinds[vehicle.kind] ~= nil):toBe(true)
				expect(Game.rankIndex[vehicle.rank] ~= nil):toBe(true)
				expect(Strings.raw["garasi_" .. id] ~= nil):toBe(true)
				for _, part in Garasi.parts do
					local cost, value = 0, if part == "bak" then vehicle.load else 1
					for _, tier in vehicle.parts[part] do
						expect(tier.cost > cost and tier.value > value):toBe(true)
						cost, value = tier.cost, tier.value
					end
				end
				for _, paint in Garasi.paints do
					expect(vehicle.paints[paint] ~= nil):toBe(true)
					expect(Strings.raw["cat_" .. paint] ~= nil):toBe(true)
				end
			end
			expect(Garasi.list.pikap.load > Garasi.capacity("motor", { mesin = 0, ban = 0, bak = 2 })):toBe(true)
		end)

		t:it("pays more for a bigger load, a little", function()
			expect(Garasi.pay(0)):toBe(1)
			local pay = 1
			for _, step in Garasi.bulk do
				expect(Garasi.pay(step.count) > pay):toBe(true)
				expect(Garasi.pay(step.count - 1)):toBe(pay)
				pay = Garasi.pay(step.count)
			end
			expect(pay <= 1.15):toBe(true)
		end)

		t:it("drives faster and grips better, and stays the shape a bike needs", function()
			local drive = Motor.kinds.motor_bebek.drive
			local best = Garasi.tune(drive, 1.36 * Garasi.brong.speed, 1.3)
			expect(best.maxSpeed > drive.maxSpeed and best.maxSpeed < 65):toBe(true)
			expect(best.turnAtMax <= 1):toBe(true)
			local gears = MotorRide.gearing(Motor.kinds.motor_bebek.engine, 1.36).gears
			expect(gears[#gears]):toBeNear(drive.maxSpeed * 1.36, 1e-6)
		end)

		t:it("reads a damaged save as a plain vehicle or none", function()
			expect(Garasi.own({}, "motor")):toBe(nil)
			expect(Garasi.own({ garasi = { punya = { motor = 4 } } }, "motor")):toBe(nil)
			expect(Garasi.own({ garasi = { punya = {} } }, "helikopter")):toBe(nil)
			local own =
				Garasi.own({ garasi = { punya = { motor = { mesin = 99, ban = 0 / 0, cat = "emas" } } } }, "motor")
			expect(own):toEqual({ mesin = 3, ban = 0, bak = 0, knalpot = false, cat = "merah" })
			expect(Garasi.current({ garasi = { punya = { pikap = {} }, pakai = "motor" } })):toBe("pikap")
		end)

		t:it("sells a vehicle once, to the right rank, for its price", function()
			data.rank = "gurem"
			Service._counter(player, data, "beli_motor")
			expect(Garasi.own(data, "motor")):toBe(nil)
			data.rank, data.cash = "petani", Garasi.list.motor.cost - 1
			Service._counter(player, data, "beli_motor")
			expect(Garasi.own(data, "motor")):toBe(nil)
			data.cash = Garasi.list.motor.cost * 2
			Service._counter(player, data, "beli_motor")
			Service._counter(player, data, "beli_motor")
			expect(data.cash):toBe(Garasi.list.motor.cost)
			expect(Garasi.current(data)):toBe("motor")
			expect(player:GetAttribute("Punya_motor")):toBe(true)
			Service._counter(player, data, "beli_pikap")
			expect(Garasi.own(data, "pikap")):toBe(nil) -- a petani
		end)

		t:it("fits parts one after another and takes the pipe off for nothing", function()
			Service._counter(player, data, "mesin")
			expect(data.cash):toBe(10_000_000) -- no vehicle to put it in
			Service._counter(player, data, "beli_motor")
			local before = data.cash
			Service._counter(player, data, "bak")
			expect(Garasi.own(data, "motor").bak):toBe(1)
			expect(data.cash):toBe(before - Garasi.list.motor.parts.bak[1].cost)
			Service._counter(player, data, "bak") -- the mechanic is still busy
			expect(Garasi.own(data, "motor").bak):toBe(1)
			env:advance(Garasi.installSeconds + 1)
			Service._counter(player, data, "knalpot")
			env:advance(Garasi.installSeconds + 1)
			local paid = data.cash
			expect(Garasi.own(data, "motor").knalpot):toBe(true)
			Service._counter(player, data, "knalpot")
			env:advance(Garasi.installSeconds + 1)
			expect(Garasi.own(data, "motor").knalpot):toBe(false)
			expect(data.cash):toBe(paid)
			Service._counter(player, data, "cat_emas")
			expect(data.cash):toBe(paid)
			Service._counter(player, data, "cat_ungu")
			expect(Garasi.own(data, "motor").cat):toBe("ungu")
		end)

		t:it("carries clean goods up to its limit and gives every one back", function()
			Service._counter(player, data, "beli_motor")
			fill(data.produce, 50)
			fill(data.produce, 30, "langka")
			fill(data.produce, 9, "biasa", { "oplosan" })
			Service._load(player, data, "karung")
			local muatan = data.garasi.muatan
			expect(Produce.count(muatan)):toBe(Garasi.list.motor.load)
			expect(muatan[Produce.key("padi", "biasa", {})].count):toBe(50) -- the plain ones first
			expect(Produce.count(data.produce)):toBe(20 + 9)
			Service._load(player, data, "gudang") -- not at the farm
			expect(Produce.count(muatan)):toBe(Garasi.list.motor.load)
			Service._load(player, data, "turun")
			expect(Produce.count(muatan)):toBe(0)
			expect(Produce.count(data.produce)):toBe(89)
		end)

		t:it("does not change to a vehicle the load does not fit on", function()
			Service._counter(player, data, "beli_motor")
			Service._counter(player, data, "beli_pikap")
			expect(Garasi.current(data)):toBe("pikap")
			fill(data.garasi.muatan, Garasi.list.motor.load + 1)
			Service._counter(player, data, "pakai_motor")
			expect(Garasi.current(data)):toBe("pikap")
			fill(data.garasi.muatan, Garasi.list.motor.load)
			Service._counter(player, data, "pakai_motor")
			expect(Garasi.current(data)):toBe("motor")
		end)

		t:it("shows a row of words for every state of the counter", function()
			local function check()
				local talk, rows = Service._counterRows(player, data)
				local texts = { talk }
				for _, row in rows do
					for _, text in { row.title, row.sub or row.title, row.button or row.title } do
						table.insert(texts, text)
					end
				end
				for _, text in texts do
					local words = Strings.get("id", text.key, table.unpack(text.args or {}))
					expect(Strings.raw[text.key] ~= nil):toBe(true)
					expect(string.find(words, "%%s") == nil):toBe(true)
				end
				return #rows
			end
			expect(check()):toBe(2)
			Service._counter(player, data, "beli_motor")
			Service._counter(player, data, "beli_pikap")
			expect(check() >= 6):toBe(true)
			Service._counter(player, data, "cat")
			expect(check()):toBe(#Garasi.paints + 1)
		end)
	end)
end
