--!nocheck
-- The angkot (Config/Angkot): a round of the village from the clock alone, and seats and fares on the server.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Angkot", function()
		local env, Angkot, PathLine, Strings, timeline
		t:beforeEach(function()
			env = Env.new()
			Angkot = env:require("shared/Config/Angkot")
			PathLine = env:require("shared/PathLine")
			Strings = env:require("shared/Strings")
			timeline = Angkot.timeline()
		end)

		t:it("stops everywhere it says, within a few steps of the place, and has a name for it", function()
			expect(#timeline.legs):toBe(#Angkot.stops)
			local total = 0
			for _, leg in timeline.legs do
				total += leg.length
				expect(Strings.raw["angkot_" .. leg.stop] ~= nil):toBe(true)
				local x, z = PathLine.at(timeline.line, leg.from)
				for _, stop in Angkot.stops do
					if stop.id == leg.stop then
						expect(math.sqrt((x - stop.x) ^ 2 + (z - stop.z) ^ 2) < 12):toBe(true)
					end
				end
			end
			expect(total):toBeNear(timeline.line.length, 1e-6)
		end)

		t:it("has few stops, far apart, and is quicker than a walk", function()
			for _, leg in timeline.legs do
				expect(leg.length > 200):toBe(true)
			end
			expect(Angkot.speed > 2 * 16):toBe(true)
			expect(timeline.period / Angkot.cars < 45):toBe(true)
		end)

		t:it("lists every car once on the screen of a stop, the soonest first", function()
			for _, stop in Angkot.stops do
				local list, seen = Angkot.arrivals(timeline, stop.id, 321), {}
				expect(#list):toBe(Angkot.cars)
				for index, arrival in list do
					seen[arrival.car] = true
					expect(arrival.to ~= stop.id):toBe(true)
					expect(index == 1 or arrival.seconds >= list[index - 1].seconds):toBe(true)
				end
				expect(#seen):toBe(Angkot.cars)
			end
		end)

		t:it("never jumps and never speeds, round the whole village and over the start of a new round", function()
			local last = Angkot.where(timeline, 1, 0)
			for step = 1, math.ceil(timeline.period * 10) + 20 do
				local studs, speed = Angkot.where(timeline, 1, step / 10)
				local moved = (studs - last) % timeline.line.length
				expect(moved <= Angkot.speed * 0.1 + 1e-6):toBe(true)
				expect(speed >= 0 and speed <= Angkot.speed + 1e-6):toBe(true)
				last = studs
			end
		end)

		t:it("says when the next one comes, and is right", function()
			for _, stop in Angkot.stops do
				local eta = Angkot.eta(timeline, stop.id, 1000)
				expect(eta <= timeline.period / Angkot.cars):toBe(true)
				local there = false
				for index = 1, Angkot.cars do
					local _, _, at = Angkot.where(timeline, index, 1000 + eta + 0.5)
					there = there or at == stop.id
				end
				expect(there):toBe(true)
			end
		end)

		t:describe("on the server", function()
			local Service, player, data, near, busy, notify, character
			t:beforeEach(function()
				near, busy = true, false
				local playerData = Fakes.playerData()
				notify = Fakes.notify()
				env:mock("shared/Remotes", Fakes.remotes(env))
				env:mock("server/Data/PlayerData", playerData)
				env:mock("server/Net/Notify", notify)
				env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
				env:mock("server/Law/RaidService", {
					isBusy = function()
						return busy
					end,
				})
				env:mock("server/Economy/EconomyService", {
					near = function()
						return near
					end,
					trySpend = function(p, amount)
						playerData.get(p).cash -= amount
						return true
					end,
				})
				player = Fakes.player(env)
				character = player.Character or {}
				character.FindFirstChildOfClass = function()
					return { Health = 100 }
				end
				player.Character = character
				env.services.Players.GetPlayers = function()
					return { player }
				end
				data = Fakes.newData(env)
				data.cash, data.rank = 100, "petani"
				playerData.set(player, data)
				Service = env:require("server/World/AngkotService")
				Service.open()
			end)

			t:it("takes a player who stands beside it, once, and asks the fare at the end", function()
				near = false
				expect(Service.board(player, 1, 10)):toBe(false)
				near = true
				expect(Service.board(player, 9, 10)):toBe(false)
				expect(Service.board(player, 1.5, 10)):toBe(false)
				busy = true
				expect(Service.board(player, 1, 10)):toBe(false)
				busy = false
				expect(Service.board(player, 1, 10)):toBe(true)
				expect(player:GetAttribute("Angkot")):toBe("1:1")
				expect(Service.board(player, 2, 10)):toBe(false)
				expect(data.cash):toBe(100)
				expect(Service.leave(player)):toBe(true)
				expect(data.cash):toBe(100 - Service.fare(data))
				expect(Service.leave(player)):toBe(false)
				expect(data.cash):toBe(100 - Service.fare(data))
			end)

			t:it("lets somebody without money go", function()
				data.cash = 0
				Service.board(player, 1, 10)
				expect(Service.leave(player)):toBe(true)
				expect(data.cash):toBe(0)
			end)
		end)
	end)
end
