--!nocheck
-- The opening film (D45): who sees it, that everybody in it exists, that every word is there twice, and that it is remembered.

return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Pembukaan", function()
		local env, Film, Strings, Pose
		t:beforeEach(function()
			env = Env.new()
			Film = env:require("shared/Config/Pembukaan")
			Strings = env:require("shared/Strings")
			Pose = env:require("shared/World/Pose")
		end)

		local function newcomer()
			return { tutorial = { step = 1, done = {} }, story = { chapter = 0, flags = {} }, lifetimeEarned = 0 }
		end

		t:it("is for somebody new, once", function()
			expect(Film.due(newcomer())):toBe(true)
			local seen, busy, old = newcomer(), newcomer(), newcomer()
			seen.story.flags.pembukaan = true
			busy.tutorial.step = 2
			old.lifetimeEarned = 90
			expect(Film.due(seen)):toBe(false)
			expect(Film.due(busy)):toBe(false)
			expect(Film.due(old)):toBe(false)
			expect(Film.due(nil)):toBe(false)
			local damaged = newcomer()
			damaged.story = "broken"
			expect(Film.due(damaged)):toBe(true)
			Film.enabled = false
			expect(Film.due(newcomer())):toBe(false)
		end)

		t:it("has every word in both languages, a cast that can sit, and cameras for every shot", function()
			local total = 0
			for _, shot in Film.shots do
				if shot.kind == "desa" then
					expect(#shot.from + #shot.to + #shot.look):toBe(9)
				elseif shot.kind == "dalam" then
					expect(#shot.from + #shot.look):toBe(6)
					expect(math.abs(shot.from[1]) < 3.8 and shot.from[2] < 7.6 and math.abs(shot.from[3]) < 7.8):toBe(
						true
					)
				end
				for _, line in shot.lines or {} do
					local words = Strings.raw[line.key]
					expect(words ~= nil and #words.id > 0 and #words.en > 0):toBe(true)
					expect(#words.id <= 100 and #words.en <= 105):toBe(true) -- two lines on a phone
					if line.who then
						expect(Film.cast[line.who] ~= nil):toBe(true)
						expect(Strings.raw["buka_who_" .. line.who] ~= nil):toBe(true)
					end
					total += Film.readSeconds(words.id)
				end
			end
			expect(total):toBeLessThan(110) -- nobody has to sit still for longer
			for _, role in Film.cast do
				expect(Pose.sits(role.pose)):toBe(true)
			end
		end)

		t:it("keeps the cameras inside the angkot clear of its walls and people", function()
			local Dalam = env:require("shared/AngkotDalam")
			for _, shot in Film.shots do
				if shot.kind == "dalam" then
					for _, def in Dalam.parts() do
						local hit = not def.turn
						for axis = 1, 3 do
							hit = hit and math.abs(shot.from[axis] - def.at[axis]) < def.size[axis] / 2 + 0.1
						end
						expect(hit):toBe(false)
					end
				end
			end
		end)

		t:it("remembers in the save that it was seen, and only when it was due", function()
			local playerData = Fakes.playerData()
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			local remotes = Fakes.remotes(env)
			env:mock("shared/Remotes", remotes)
			local Service = env:require("server/Progression/PembukaanService")
			local player = Fakes.player(env)
			local data = playerData.set(player, Fakes.newData(env))
			data.tutorial, data.story, data.lifetimeEarned = { step = 1, done = {} }, { chapter = 0, flags = {} }, 0
			Service.start()
			remotes.Pembukaan_Done.OnServerEvent:Fire(player)
			expect(data.story.flags.pembukaan):toBeNil()
			playerData.fireLoaded(player, data)
			expect(player:GetAttribute("Pembukaan")):toBe(true)
			remotes.Pembukaan_Done.OnServerEvent:Fire(player)
			expect(data.story.flags.pembukaan):toBe(true)
			expect(player:GetAttribute("Pembukaan")):toBeNil()
			expect(Film.due(data)):toBe(false)
		end)
	end)
end
