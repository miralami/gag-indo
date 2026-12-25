--!nocheck
-- Villagers held in a pose (Shared/World/Pose), the places they take on a bench, and the lobby builder's list of them.

local fs = require("@lune/fs")

return function(t, Env)
	local expect = t.expect

	t:describe("Pose", function()
		local Pose, Duduk, LampPlan
		t:beforeEach(function()
			local env = Env.new()
			Pose = env:require("shared/World/Pose")
			Duduk = env:require("shared/Duduk")
			LampPlan = env:require("shared/World/LampPlan")
		end)

		t:it("knows legs and arms, and nothing else", function()
			expect((Pose.parse("lesehan+makan"))):toBe("lesehan")
			expect((Pose.parse("lesehan"))):toBe(nil)
			expect((Pose.parse("terbang+makan"))):toBe(nil)
			expect(Pose.sits("duduk+diam")):toBe(true)
			expect(Pose.sits("joget+joget")):toBe(false)
		end)

		t:it("every pose and seat in the lobby exists", function()
			local source = fs.readFile("tools/studio/lobby_build.luau")
			local poses, seats = 0, 0
			for pose in string.gmatch(source, '[":](%l+%+%l+)[";]') do
				if not Pose.parse(pose) then
					error("no pose " .. pose)
				end
				poses += 1
			end
			for name, text in string.gmatch(source, '{%s*"([%w_]+)",[^{}"]-"(%d+:R[^"]+)"%s*,?%s*}') do
				for index in Duduk.taken(text) do
					if not Duduk.SPOTS[name] or not Duduk.SPOTS[name][index] then
						error(`{name} has no seat {index}`)
					end
					seats += 1
				end
			end
			expect(poses > 30):toBe(true)
			expect(seats > 20):toBe(true)
		end)

		t:it("leaves places for players at every spot", function()
			local source = fs.readFile("tools/studio/lobby_build.luau")
			for name, text in string.gmatch(source, '{%s*"([%w_]+)",[^{}"]-"(%d+:R[^"]+)"%s*,?%s*}') do
				local taken = 0
				for _ in Duduk.taken(text) do
					taken += 1
				end
				if name ~= "ayunan_papan" and taken >= #Duduk.SPOTS[name] then
					error(name .. " is full of villagers")
				end
			end
		end)

		t:it("reads who sits where", function()
			local taken = Duduk.taken("1:R7_petani:lesehan+makan;3:R8_anak_anak:ayun+pegang")
			expect(taken[1].rig):toBe("R7_petani")
			expect(taken[3].pose):toBe("ayun+pegang")
			expect(taken[2]):toBe(nil)
			expect(next(Duduk.taken(nil))):toBe(nil)
		end)

		t:it("a free swing only stirs", function()
			local free, busy = 0, 0
			for i = 0, 200 do
				free = math.max(free, math.abs(Pose.swing(112, -40, i / 20, 0)))
				busy = math.max(busy, math.abs(Pose.swing(112, -40, i / 20, 1)))
			end
			expect(free <= Pose.SWING.breeze + 1e-6):toBe(true)
			expect(busy > Pose.SWING.full * 0.95 and busy <= Pose.SWING.full + 1e-6):toBe(true)
		end)

		t:it("lights the hangout spots first, but only in the lobby", function()
			expect(LampPlan.weigh("sorot", 100) < LampPlan.weigh("stall", 60)):toBe(true)
			expect(LampPlan.weigh("sorot", 250)):toBe(250)
			expect(LampPlan.behind(10, 100, -5) > LampPlan.behind(10, 100, 5)):toBe(true)
			expect(LampPlan.behind(10, 20, -5)):toBe(10)
		end)
	end)
end
