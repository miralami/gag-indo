--!nocheck
-- The games in the lobby (Config/Lomba): the marker, what a press is worth, places and prizes, and that nobody wins twice.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Lomba", function()
		local env, Lomba, Strings, Service, player, data, busy, playerData
		t:beforeEach(function()
			env = Env.new()
			Lomba = env:require("shared/Config/Lomba")
			Strings = env:require("shared/Strings")
			busy = false
			playerData = Fakes.playerData()
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", Fakes.notify())
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Net/State", { touch = function() end })
			env:mock("server/Law/RaidService", {
				isBusy = function()
					return busy
				end,
			})
			env:mock("server/World/Props", {})
			env:mock("server/Economy/EconomyService", {
				addCash = function(p, amount)
					playerData.get(p).cash += amount
				end,
			})
			env.services.ServerStorage.FindFirstChild = function()
				return nil
			end
			Service = env:require("server/World/LombaService")
		end)

		local function racer()
			local p = Fakes.player(env)
			p.Character = {
				FindFirstChildOfClass = function()
					return { Health = 100 }
				end,
				FindFirstChild = function()
					return nil
				end,
			}
			p.Parent = true
			local d = Fakes.newData(env)
			d.cash, d.rank = 0, "gurem"
			playerData.set(p, d)
			return p, d
		end

		-- a moment after `from` when a press is right in the middle, or as far off as it gets
		local function moment(game, share, from, good)
			for i = 0, 4000 do
				local now = from + i / 500
				local off = math.abs(Lomba.marker(game, share, now) - 0.5)
				if (good and off < 0.01) or (not good and off > 0.47) then
					return now
				end
			end
			error("no such moment")
		end

		local function play(p, name, now, presses)
			local game, progress = Lomba.games[name], 0
			for _ = 1, presses do
				now = moment(game, progress / game.goal, now + Lomba.pause + 0.01, true)
				if Service.press(p, now, now, function()
					return 0
				end) == nil then
					return now, progress
				end
				progress = math.min(game.goal, progress + game.best)
			end
			return now, progress
		end

		t:it("swings over the whole bar, faster near the goal, and judges the middle best", function()
			local game = Lomba.games.panjat
			local low, high = 1, 0
			for i = 0, 400 do
				local at = Lomba.marker(game, 0, i / 100)
				low, high = math.min(low, at), math.max(high, at)
			end
			expect(low < 0.02 and high > 0.98):toBe(true)
			expect(Lomba.judge(0.5, 0.2)):toBe("best")
			expect(Lomba.judge(0.59, 0.2)):toBe("good")
			expect(Lomba.judge(0.62, 0.2)):toBe("miss")
			expect(Lomba.width(game, 2) > Lomba.width(game, 0)):toBe(true)
			expect(Lomba.width(game, 99)):toBe(Lomba.widest)
		end)

		t:it("has a name for every gift, and gives them by weight", function()
			for _, gift in Lomba.gifts do
				expect(Strings.raw[gift.id] ~= nil):toBe(true)
			end
			expect(Lomba.gift(0)):toBe(Lomba.gifts[1].id)
			expect(Lomba.gift(1)):toBe(Lomba.gifts[#Lomba.gifts].id)
		end)

		t:it("climbs to the top once, slides on a bad press, and pays one prize", function()
			player, data = racer()
			expect(Service.join(player, "terjun", 100)):toBe(false)
			busy = true
			expect(Service.join(player, "panjat", 100)):toBe(false)
			busy = false
			expect(Service.join(player, "panjat", 100)):toBe(true)
			expect(Service.join(player, "panjat", 100)):toBe(false)
			local game = Lomba.games.panjat
			local now = play(player, "panjat", 100, 3)
			expect(player:GetAttribute("LombaMaju")):toBeNear(game.best * 3, 1e-6)
			local bad = moment(game, game.best * 3 / game.goal, now + 1, false)
			expect(Service.press(player, bad, bad)):toBe("miss")
			expect(player:GetAttribute("LombaMaju")):toBeNear(game.best * 3 - game.slip, 1e-6)
			expect(Service.press(player, bad + 0.3, bad + 0.3)):toBe(nil) -- still sliding
			for i = 1, 40 do
				local share = player:GetAttribute("LombaMaju") / game.goal
				now = moment(game, share, bad + game.stun + i, true)
				Service.press(player, now, now, function()
					return 0
				end)
			end
			expect(player:GetAttribute("LombaMaju")):toBe(game.goal)
			expect(data.cash):toBe(game.prize)
			expect(data.items[Lomba.gifts[1].id]):toBe(1)
			Service.tick(now + 60)
			expect(player:GetAttribute("Lomba")):toBe(nil)
		end)

		t:it("does not believe a stamp that is far off", function()
			player = racer()
			Service.join(player, "panjat", 100)
			local game = Lomba.games.panjat
			local bad = moment(game, 0, 101, false)
			local good = moment(game, 0, bad + 5, true)
			expect(Service.press(player, good, bad)):toBe("miss")
			expect(Service.press(player, 0 / 0, good)):toBe("best")
		end)

		t:it("waits for others, runs everybody at once and pays by place", function()
			local one, first = racer()
			local two, second = racer()
			local three = racer()
			expect(Service.join(one, "balap", 100)):toBe(true)
			expect(Service.join(two, "balap", 103)):toBe(true)
			expect(one:GetAttribute("Lomba") ~= two:GetAttribute("Lomba")):toBe(true)
			expect(one:GetAttribute("LombaMulai")):toBe(two:GetAttribute("LombaMulai"))
			expect(Service.press(one, 104, 104)):toBe(nil) -- a false start does nothing
			expect(Service.join(three, "balap", 100 + Lomba.gather + 1)):toBe(false)
			play(one, "balap", 100 + Lomba.gather, 12)
			play(two, "balap", 100 + Lomba.gather + 20, 12)
			expect(first.cash):toBe(Lomba.games.balap.prize)
			expect(second.cash):toBe(math.floor(Lomba.games.balap.prize * Lomba.shares[2] + 0.5))
		end)

		t:it("ends by itself when the time is up", function()
			player, data = racer()
			Service.join(player, "panjat", 100)
			Service.tick(100 + Lomba.games.panjat.seconds + 1)
			expect(player:GetAttribute("Lomba")):toBe(nil)
			expect(data.cash):toBe(0)
		end)
	end)
end
