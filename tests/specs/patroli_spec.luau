--!nocheck
-- The village guard (Config/Patroli): what he can see, how sure he gets, whom he visits, and what coffee does.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Patroli rules", function()
		local Patroli
		t:beforeEach(function()
			Patroli = Env.new():require("shared/Config/Patroli")
		end)

		local function at(x, z)
			return { X = x, Z = z }
		end

		t:it("sees ahead of him within reach, not behind him and not far away", function()
			local eye, ahead = at(0, 0), at(0, -1)
			expect(Patroli.sees(eye, ahead, at(0, -20), 46)):toBe(true)
			expect(Patroli.sees(eye, ahead, at(10, -20), 46)):toBe(true)
			expect(Patroli.sees(eye, ahead, at(0, 20), 46)):toBe(false)
			expect(Patroli.sees(eye, ahead, at(30, -2), 46)):toBe(false)
			expect(Patroli.sees(eye, ahead, at(0, -60), 46)):toBe(false)
			expect(Patroli.sees(eye, ahead, at(0, 2), 46)):toBe(true) -- at his elbow
		end)

		t:it("grows sure in the set time, sooner with more plants, and forgets", function()
			expect(Patroli.suspicion(0, 1, Patroli.spotSeconds)):toBeNear(100, 1e-6)
			expect(Patroli.suspicion(0, 12, 1) > Patroli.suspicion(0, 1, 1)):toBe(true)
			expect(Patroli.suspicion(100, 0, Patroli.forgetSeconds)):toBeNear(0, 1e-6)
			expect(Patroli.suspicion(0, 0, 5)):toBe(0)
			expect(Patroli.suspicion(99, 144, 60)):toBe(100)
		end)

		t:it("comes to a big or cheating farm more often", function()
			expect(Patroli.weight(10, 144, 0) > Patroli.weight(0, 8, 0)):toBe(true)
			expect(Patroli.weight(0, 8, 6) > Patroli.weight(0, 8, 0)):toBe(true)
			expect(Patroli.pick({ 1, 3 }, 0.2)):toBe(1)
			expect(Patroli.pick({ 1, 3 }, 0.3)):toBe(2)
			expect(Patroli.pick({ 1, 3 }, 0.999999)):toBe(2)
			expect(Patroli.pick({}, 0.5)):toBe(0)
		end)

		t:it("prices coffee by the pocket, within limits", function()
			expect(Patroli.coffee(0)):toBe(Patroli.coffeeMin)
			expect(Patroli.coffee(10000)):toBe(300)
			expect(Patroli.coffee(1e12)):toBe(Patroli.coffeeMax)
			expect(Patroli.coffee(0 / 0)):toBe(Patroli.coffeeMin)
		end)
	end)

	t:describe("PatroliService", function()
		local env, Service, Law, notify, playerData, plots, sus, busy, night
		t:beforeEach(function()
			env = Env.new()
			env.services.CollectionService = {}
			Law = env:require("shared/Config/Law")
			local Game = env:require("shared/Config/Game")
			playerData, notify = Fakes.playerData(), Fakes.notify()
			plots, sus, busy, night = {}, {}, {}, false
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Analytics/Analytics", Fakes.analytics())
			env:mock("server/Economy/EconomyService", {
				hasRank = function(d, rank)
					return Game.rankIndex[d.rank] >= Game.rankIndex[rank]
				end,
				trySpend = function(player, amount)
					local data = playerData.get(player)
					if data.cash < amount then
						return false
					end
					data.cash -= amount
					return true
				end,
			})
			env:mock("server/Farm/PlotService", {
				getPlotOf = function(player)
					return plots[player]
				end,
			})
			env:mock("server/Season/SeasonService", {
				dayElapsed = function()
					return if night then 15 * 60 else 0 -- 22:00, 07:00
				end,
			})
			for _, path in { "NpcFactory", "Props", "Village" } do
				env:mock("server/World/" .. path, {})
			end
			env:mock("server/Law/CheatService", {})
			env:mock("server/Law/RaidService", {
				isBusy = function(player)
					return busy[player] == true
				end,
			})
			env:mock("server/Law/SusService", {
				add = function(player, amount)
					sus[player] = (sus[player] or 0) + amount
				end,
			})
			Service = env:require("server/Law/PatroliService")
		end)

		local function farmer(rank, hotAt)
			local player = Fakes.player(env)
			local data = playerData.set(player, Fakes.newData(env))
			data.rank, data.cash = rank, 1000
			local tiles = {}
			for index, z in hotAt or {} do
				tiles[index] = {
					Position = env.Vector3.new(0, 0, z),
					GetAttribute = function(_, name)
						return name == "Hot"
					end,
				}
			end
			plots[player] = { tiles = tiles }
			return player, data
		end
		local function watch(player, seconds)
			for _ = 1, seconds * 2 do
				Service.look(player, env.Vector3.new(0, 0, 0), env.Vector3.new(0, 0, -1), 0.5)
			end
		end

		t:it("fills the meter while he looks at oplosan, and then it is a raid", function()
			local player = farmer("petani", { -20 })
			watch(player, 6)
			expect(player:GetAttribute("Curiga") > 40):toBe(true)
			expect(sus[player]):toBeNil()
			watch(player, 7)
			expect(sus[player]):toBe(Law.susMax)
			expect(notify.keys(player)):toContain("n_patroli_caught")
		end)

		t:it("finds nothing on an honest farm, behind his back, or too far off at night", function()
			for _, spots in { {}, { 20 }, { -40 } } do
				night = spots[1] == -40
				local player = farmer("petani", spots)
				watch(player, 30)
				expect(player:GetAttribute("Curiga")):toBe(0)
			end
			expect(next(sus)):toBeNil()
		end)

		t:it("leaves a yard alone during a raid and right after one", function()
			local player, data = farmer("petani", { -20 })
			busy[player] = true
			watch(player, 20)
			expect(Service.choose(0)):toBeNil()
			busy[player] = nil
			data.cooldowns.raidSafeUntil = env.wallTime + 60
			watch(player, 20)
			expect(Service.choose(0)):toBeNil()
			expect(sus[player]):toBeNil()
		end)

		t:it("gives a yard some quiet minutes after a visit, also when its farmer is alone in the village", function()
			local player = farmer("petani")
			expect(Service.choose(0.5)):toBe(player)
			Service.visited(player)
			expect(Service.choose(0.5)):toBeNil()
			env:advance(env:require("shared/Config/Patroli").againSeconds + 1)
			expect(Service.choose(0.5)):toBe(player)
		end)

		t:it("walks only to farmers of the rank", function()
			farmer("gurem", { -20 })
			expect(Service.choose(0.5)):toBeNil()
			local player = farmer("petani")
			expect(Service.choose(0.5)):toBe(player)
		end)

		t:it("catches a cheat in front of him, not one behind him", function()
			local player = farmer("petani")
			local eye = env.Vector3.new(0, 0, 10)
			expect(Service.witness(player, eye, env.Vector3.new(0, 0, 1))):toBe(false)
			expect(Service.witness(player, eye, env.Vector3.new(0, 0, -1))):toBe(true)
			expect(sus[player]):toBe(Law.susMax)
		end)

		t:it("sees nothing over his coffee, which is paid once", function()
			local player, data = farmer("petani", { -20 })
			watch(player, 5)
			data.cash = 10
			expect(Service.coffee(player)):toBe(false)
			data.cash = 1000
			expect(Service.coffee(player)):toBe(true)
			expect(data.cash):toBe(940)
			expect(player:GetAttribute("Curiga")):toBe(0)
			expect(Service.coffee(player)):toBe(false)
			expect(Service.witness(player, env.Vector3.new(0, 0, 10), env.Vector3.new(0, 0, -1))):toBe(false)
		end)
	end)
end
