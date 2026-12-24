--!nocheck
-- Land for sale (Config/Lahan): bought in order, once, for the right price, by the right rank; beds that do not overlap.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Lahan", function()
		local env, Lahan, Layout, Game
		t:beforeEach(function()
			env = Env.new()
			Lahan = env:require("shared/Config/Lahan")
			Layout = env:require("shared/PetakLayout")
			Game = env:require("shared/Config/Game")
		end)

		t:it("numbers its beds right after the garden, without a hole", function()
			local nextBed = Game.maxTilesWithPass + 1
			for _, parcel in Lahan.parcels do
				expect(parcel.first):toBe(nextBed)
				nextBed = parcel.last + 1
			end
			expect(nextBed - 1):toBe(Game.tilesBuilt)
			expect(#Layout.beds):toBe(Game.tilesBuilt)
		end)

		t:it("opens only the beds of the pieces that were bought", function()
			expect(Lahan.owns(0, 17)):toBe(false)
			expect(Lahan.owns(1, 17) and Lahan.owns(1, 22)):toBe(true)
			expect(Lahan.owns(1, 23) or Lahan.owns(2, 16)):toBe(false)
			expect(Lahan.owns(2, 28)):toBe(true)
		end)

		t:it("reads a damaged save as no land, and never more than there is", function()
			for _, bad in { "x", 0 / 0, -3, {} } do
				expect(Lahan.count(bad)):toBe(0)
			end
			expect(Lahan.count(nil)):toBe(0)
			expect(Lahan.count(math.huge)):toBe(#Lahan.parcels)
			expect(Lahan.nextParcel(99)):toBeNil()
		end)

		t:it("lays the beds out apart from each other", function()
			for i, a in Layout.beds do
				for j = i + 1, #Layout.beds do
					local b = Layout.beds[j]
					local apart = math.abs(a.x - b.x) > (a.w + b.w) / 2 - 1.5
						or math.abs(a.z - b.z) > (a.d + b.d) / 2 - 1.5
					expect(apart):toBe(true)
				end
			end
		end)
	end)

	t:describe("LahanService.buy", function()
		local env, Service, notify, player, data, rank, refreshed
		t:beforeEach(function()
			env = Env.new()
			env.services.CollectionService = {}
			notify, rank, refreshed = Fakes.notify(), true, {}
			env.globals.CFrame = {
				new = function()
					return {}
				end,
			}
			env:mock("server/Data/PlayerData", Fakes.playerData())
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/World/Props", {})
			env:mock("server/Farm/PlotService", {})
			env:mock("server/Farm/FarmService", {
				refreshBeds = function(_, first, last)
					table.insert(refreshed, { first, last })
				end,
			})
			env:mock("server/Economy/EconomyService", {
				hasRank = function()
					return rank
				end,
				trySpend = function(_, amount)
					if data.cash < amount then
						return false
					end
					data.cash -= amount
					return true
				end,
			})
			Service = env:require("server/Farm/LahanService")
			player = Fakes.player(env)
			data = { cash = 100000, landOwned = 0 }
		end)

		t:it("sells both pieces in order, then nothing more", function()
			local Lahan = env:require("shared/Config/Lahan")
			Service.buy(player, data)
			expect(data.landOwned):toBe(1)
			Service.buy(player, data)
			expect(data.landOwned):toBe(2)
			local left = data.cash
			expect(left):toBe(100000 - Lahan.parcels[1].price - Lahan.parcels[2].price)
			expect(Service.buy(player, data)):toBeNil()
			expect(data.cash):toBe(left)
			expect(refreshed):toEqual({ { 17, 22 }, { 23, 28 } })
		end)

		t:it("sells nothing without the money or the rank", function()
			data.cash = 10
			expect(Service.buy(player, data)):toBeNil()
			data.cash, rank = 100000, false
			expect(Service.buy(player, data)):toBeNil()
			expect(data.landOwned):toBe(0)
			expect(data.cash):toBe(100000)
		end)
	end)
end
