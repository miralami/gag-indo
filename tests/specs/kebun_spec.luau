--!nocheck
-- Running the farm (Config/Kebun): the plan of the beds, locked goods, one stack in and out of the barn, income per minute, and
-- what the foreman says holds the farm back.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Kebun", function()
		local env, Kebun, Mesin, Tools, Produce, Strings, Game
		local Service, player, data, held
		t:beforeEach(function()
			env = Env.new()
			Kebun = env:require("shared/Config/Kebun")
			Mesin = env:require("shared/Config/Mesin")
			Tools = env:require("shared/Config/Tools")
			Produce = env:require("shared/Produce")
			Strings = env:require("shared/Strings")
			Game = env:require("shared/Config/Game")
			local playerData = Fakes.playerData()
			held = nil
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", Fakes.notify())
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Law/RaidService", {
				isBusy = function()
					return false
				end,
			})
			env:mock("server/World/Genggam", {
				crop = function(_, crop, tier)
					held = crop .. tier
					return {}
				end,
				drop = function()
					held = nil
				end,
			})
			env:mock("server/Farm/FarmService", { refreshBeds = function() end })
			env:mock("server/Farm/LahanService", {})
			env:mock("server/Farm/ToolService", {
				sackCapacity = function()
					return 40
				end,
			})
			env:mock("server/Economy/EconomyService", {
				sync = function() end,
				hasRank = function(d, rank)
					return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
				end,
			})
			player = Fakes.player(env)
			data = Fakes.newData(env)
			data.rank = "petani"
			playerData.set(player, data)
			Service = env:require("server/Farm/KebunService")
		end)

		local function stack(count, tier, traits)
			return { crop = "padi", tier = tier or "biasa", traits = traits or {}, count = count, qualitySum = count }
		end
		local KEY = "padi|biasa|"

		local function farm(changes)
			local f = { owned = 40, empty = 0, ready = 0, seeds = 20, sack = 0, sackMax = 40, store = 0, storeMax = 40 }
			for name, value in changes do
				f[name] = value
			end
			return Kebun.jam(f)
		end

		t:it("names the jam that is really there", function()
			expect(farm({ sack = 40, store = 40 })):toBe("jual")
			expect(farm({ sack = 40 })):toBe("karung")
			expect(farm({ ready = 30 })):toBe("panen")
			expect(farm({ empty = 30 })):toBe("tanam")
			expect(farm({ empty = 30, seeds = 2 })):toBe("bibit")
			expect(farm({})):toBe("lahan")
			expect(farm({ owned = 0 })):toBe("lahan")
		end)

		t:it("knows a real cure and has words for every jam", function()
			for _, jam in { "jual", "karung", "panen", "bibit", "tanam", "lahan" } do
				expect(Strings.raw["kelola_jam_" .. jam] ~= nil):toBe(true)
				expect(Strings.raw["kelola_cure_" .. jam] ~= nil):toBe(true)
				expect(#Kebun.cures[jam] > 0):toBe(true)
				for _, cure in Kebun.cures[jam] do
					if cure[1] == "mesin" then
						expect(Mesin.exists(cure[2])):toBe(true)
					elseif cure[1] == "alat" then
						expect(Tools.exists(cure[2])):toBe(true)
					else
						expect(cure[2] == "slot" or cure[2] == "tanah"):toBe(true)
					end
				end
			end
		end)

		t:it("plans a bed with a crop of the player's rank, and takes the plan away again", function()
			expect(Service.plan(player, 2, "jagung")):toBe(
				Game.rankIndex[data.rank] >= Game.rankIndex[env:require("shared/Config/Crops").list.jagung.rank]
			)
			expect(Service.plan(player, 2, "padi")):toBe(true)
			expect(Kebun.plan(data, 2)):toBe("padi")
			expect(Kebun.plan(data, 3)):toBe(nil)
			expect(Service.plan(player, 2, "durian")):toBe(false)
			expect(Service.plan(player, 99, "padi")):toBe(false)
			expect(Service.plan(player, 2, 7)):toBe(false)
			expect(Service.plan(player, 2, "")):toBe(true)
			expect(Kebun.plan(data, 2)):toBe(nil)
		end)

		t:it("moves one stack to the barn and back, never more than fits, never hot goods", function()
			data.produce = { [KEY] = stack(60), ["padi|biasa|oplosan"] = stack(5, "biasa", { "oplosan" }) }
			data.gudang = { capacity = 40, stacks = {} }
			expect(Service.bag(player, "simpan", "karung", KEY)):toBe(true)
			expect(data.gudang.stacks[KEY].count):toBe(40)
			expect(data.produce[KEY].count):toBe(20)
			expect(Service.bag(player, "simpan", "karung", KEY)):toBe(false) -- full
			expect(Service.bag(player, "simpan", "karung", "padi|biasa|oplosan")):toBe(false)
			expect(Service.bag(player, "ambil", "gudang", KEY)):toBe(true)
			expect(Produce.count(data.produce)):toBe(40) -- as much as the sack holds
			expect(Produce.count(data.produce) + Produce.count(data.gudang.stacks)):toBe(65)
			expect(Service.bag(player, "ambil", "karung", KEY)):toBe(false)
			expect(Service.bag(player, "simpan", "karung", "nonsense")):toBe(false)
			expect(Service.bag(player, "simpan", "atap", KEY)):toBe(false)
		end)

		t:it("locks and unlocks goods, and only real ones", function()
			expect(Service.bag(player, "kunci", "karung", KEY)):toBe(true)
			expect(Kebun.locked(data, KEY)):toBe(true)
			expect(Service.bag(player, "kunci", "karung", KEY)):toBe(true)
			expect(Kebun.locked(data, KEY)):toBe(false)
			expect(Service.bag(player, "kunci", "karung", "emas|sultan|")):toBe(false)
			expect(Service.bag(player, "kunci", "karung", string.rep("x", 200))):toBe(false)
		end)

		t:it("holds something up and puts it away", function()
			data.produce = { [KEY] = stack(3) }
			expect(Service.bag(player, "pegang", "karung", "padi|sultan|")):toBe(false) -- not theirs
			expect(Service.bag(player, "pegang", "karung", KEY)):toBe(true)
			expect(held):toBe("padibiasa")
			expect(Service.bag(player, "pegang", "karung", KEY)):toBe(true)
			expect(held):toBe(nil)
			expect(data.produce[KEY].count):toBe(3)
		end)

		t:it("measures the income of the last minutes", function()
			Service.earn(player, 600, 1000)
			Service.earn(player, 600, 1002)
			expect(Service.rate(player, 1002)):toBe(1200) -- a first sale is not multiplied up
			expect(Service.rate(player, 1120)):toBe(600)
			expect(Service.rate(player, 1000 + Kebun.earnWindow + 10)):toBe(0)
		end)
	end)
end
