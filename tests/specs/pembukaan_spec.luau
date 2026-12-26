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

		-- every set of keys in the film, with the shot it belongs to
		local function eachKeys(visit)
			for _, shot in Film.shots do
				visit(shot, shot.keys)
				for _, line in shot.lines or {} do
					if line.keys then
						visit(shot, line.keys)
					end
				end
			end
		end

		t:it("has every word in both languages, somebody to say it, and a place on the road for every drive", function()
			local total = 0
			for _, shot in Film.shots do
				local words = 0
				for _, line in shot.lines or {} do
					local said = Strings.raw[line.key]
					expect(said ~= nil and #said.id > 0 and #said.en > 0):toBe(true)
					expect(#said.id <= 100 and #said.en <= 105):toBe(true) -- two lines on a phone
					if line.who then
						expect(Strings.raw["buka_who_" .. line.who] ~= nil):toBe(true)
					end
					words += Film.readSeconds(said.id)
				end
				total += math.max(shot.seconds or 0, (shot.wait or 0) + words)
				if shot.car and not shot.car.keep then
					expect(shot.car.anchor == "gerbang" or Film.anchors[shot.car.anchor] ~= nil):toBe(true)
				end
				for name in shot.people or {} do
					expect(Film.cast[name] ~= nil):toBe(true)
				end
			end
			expect(total):toBeLessThan(170) -- and a tap goes on at any moment
			for _, role in Film.cast do
				expect(Pose.parse(role.pose) ~= nil and Pose.parse(role.talk or role.pose) ~= nil):toBe(true)
				expect(Pose.sits(role.pose)):toBe(role.at ~= nil)
			end
		end)

		t:it("gives every camera a beginning, a place that exists and keys in the order of time", function()
			local names = { kerb = true, aku = true }
			for name in Film.cast do
				names[name] = true
			end
			eachKeys(function(_, keys)
				expect(keys[1].from ~= nil and keys[1].look ~= nil and (keys[1].s or keys[1].t)):toBe(0)
				local before = -1
				for _, key in keys do
					expect((key.s ~= nil) ~= (key.t ~= nil)):toBe(true)
					expect((key.s or key.t) > before):toBe(true)
					before = key.s or key.t
					for _, at in { key.from or { 0, 0, 0 }, key.look or { 0, 0, 0 } } do
						expect(if type(at) == "string" then names[at] == true else #at == 3):toBe(true)
					end
				end
			end)
		end)

		-- the inside of assets/kendaraan/build_kendaraan.py: a camera may be in the room or outside, not in the wall or in a head
		t:it("keeps the cameras of the angkot out of its walls and out of the people", function()
			eachKeys(function(shot, keys)
				if shot.at ~= "angkot" then
					return
				end
				for _, key in keys do
					local at = key.from
					if type(at) == "table" then
						local x, y, z = math.abs(at[1]), at[2], at[3]
						local inside = x < 3.1 and y > 2 and y < 8.2 and z > -7.8 and z < 6.6
						local outside = x > 4.1 or z > 9 or z < -9 or y > 9.6
						expect(inside or outside):toBe(true)
						for _, role in Film.cast do
							if role.at and inside then
								local dx, dz = at[1] - role.at[1], z - role.at[3]
								expect(math.sqrt(dx * dx + dz * dz + (y - 5.6) ^ 2) > 1):toBe(true)
							end
						end
					end
				end
			end)
		end)

		t:it("runs the camera from key to key, follows a head, and holds a face while the room stretches", function()
			local Rel = env:require("shared/RelKamera")
			local function where(at)
				return if at == "sopir" then { 9, 9, 9 } else at
			end
			local keys = {
				{ t = 0, from = { 0, 0, 0 }, look = { 0, 0, -10 }, fov = 40 },
				{ t = 0.5, from = { 10, 0, 0 }, roll = 10 },
				{ t = 1, look = "sopir", fov = 20 },
			}
			local first, half, last = Rel.at(keys, 0, 4, false, where), Rel.at(keys, 2, 4, false, where), nil
			last = Rel.at(keys, 99, 4, false, where)
			expect(first.from[1]):toBe(0)
			expect(first.fov):toBe(40)
			expect(half.from[1]):toBe(10)
			expect(half.roll):toBe(10)
			expect(last.look[2]):toBe(9)
			expect(last.from[1]):toBe(10) -- what a key leaves out stays
			expect(last.fov):toBe(20)
			local quarter = Rel.at(keys, 1, 4, true, where)
			expect(quarter.from[1] > 3 and quarter.from[1] < 8):toBe(true)
			local near, far = Rel.hold(9, 9), Rel.hold(9, 38)
			expect(math.abs(math.tan(math.rad(near / 2)) * 9 - math.tan(math.rad(far / 2)) * 38) < 1e-6):toBe(true)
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
