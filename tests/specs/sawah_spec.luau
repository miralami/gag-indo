--!nocheck
-- Rice, channels and the waterfall (tools/studio/village_sawah.luau and village_horizon.luau, issue #30).

local fs = require("@lune/fs")
local luau = require("@lune/luau")

return function(t)
	local expect = t.expect

	local function load(name)
		return luau.load(fs.readFile("tools/studio/" .. name .. ".luau"))()
	end

	local function toLine(x, z, points)
		local best = math.huge
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local k = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
			best = math.min(best, (x - a[1] - dx * k) ^ 2 + (z - a[2] - dz * k) ^ 2)
		end
		return math.sqrt(best)
	end

	t:describe("Rice and water", function()
		local plan, land, fields, patches
		t:beforeEach(function()
			if not plan then
				plan = load("village_plan_d")
				land = load("village_horizon").new(plan, function()
					return 0
				end)
				fields = load("village_sawah").new(plan, land.riverLine)
				patches = fields.patches()
			end
		end)

		t:it("grows rice of three ages, and no more patches than the 912 of one age before it", function()
			local count = { muda = 0, hijau = 0, kuning = 0 }
			for _, q in patches do
				count[q.age] += 1
			end
			for _, n in count do
				expect(n > #patches * 0.2):toEqual(true)
			end
			expect(#patches > 450 and #patches <= 912):toEqual(true)
		end)

		t:it("keeps one age in a bed", function()
			-- patches of one field and band that touch have the same age
			for i, a in patches do
				for j = i + 1, math.min(#patches, i + 12) do
					local b = patches[j]
					if a.field == b.field and a.band == b.band and (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < 13 ^ 2 then
						expect(a.age):toEqual(b.age)
					end
				end
			end
		end)

		t:it("leaves roads free of rice, channels, pools and stones", function()
			local fall = plan.water.waterfall
			for _, r in plan.roads do
				for _, q in patches do
					expect(toLine(q.x, q.z, r.points) > r.width / 2 + 5):toEqual(true)
				end
				for _, c in plan.water.channels do
					for _, p in c.points do
						expect(toLine(p[1], p[2], r.points) > (r.width + c.width) / 2):toEqual(true)
					end
				end
				for i = 1, #r.points - 1 do
					for k = 0, 1, 0.05 do
						local x = r.points[i][1] + (r.points[i + 1][1] - r.points[i][1]) * k
						local z = r.points[i][2] + (r.points[i + 1][2] - r.points[i][2]) * k
						expect(land.springAt(x, z) == nil):toEqual(true)
					end
				end
			end
			-- and the footpath does lead to the waterfall
			local best = math.huge
			for _, r in plan.roads do
				if r.name == "gang_air_terjun" then
					best = toLine(fall.x, fall.z, r.points)
				end
			end
			expect(best < 45):toEqual(true)
		end)

		t:it("puts each footbridge across a channel, long enough to reach both banks, and no gate on it", function()
			for _, b in plan.small_bridges do
				local best, width = math.huge, 0
				for _, c in plan.water.channels do
					local d = toLine(b.x, b.z, c.points)
					if d < best then
						best, width = d, c.width
					end
				end
				expect(best < 1 and width + 6 < (b.length or 20)):toEqual(true)
				local a = math.rad(b.yaw)
				for _, side in { -1, 1 } do
					local ex, ez = b.x + math.sin(a) * 10 * side, b.z + math.cos(a) * 10 * side
					for _, c in plan.water.channels do
						expect(toLine(ex, ez, c.points) > c.width / 2 + 2):toEqual(true)
					end
				end
				for _, g in plan.water.gates do
					expect((g.x - b.x) ^ 2 + (g.z - b.z) ^ 2 > 15 ^ 2):toEqual(true)
				end
			end
		end)

		t:it("lets no water stand on the open rock face of the waterfall", function()
			local fall, wet = plan.water.waterfall, 0
			for x = fall.x - 60, fall.x + 60, 2 do
				for z = fall.z - 60, fall.z + 60, 2 do
					local h, material, level = land.springAt(x, z)
					if level and material ~= "Sand" then
						wet += 1
						expect(level - h < 5):toEqual(true)
					end
				end
			end
			expect(wet > 20):toEqual(true)
		end)

		t:it("stands the spring hill clear of every house, plot and hub", function()
			for _, list in { plan.houses, plan.plots, plan.hubs, plan.props } do
				for _, q in list do
					expect(land.springAt(q.x, q.z) == nil):toEqual(true)
				end
			end
		end)

		t:it("sets stones only at the river, away from the bridge", function()
			local stones = fields.stones()
			expect(#stones > 10 and #stones < 40):toEqual(true)
			for _, s in stones do
				expect(toLine(s.x, s.z, plan.water.river.points) < plan.water.river.width / 2 + 3):toEqual(true)
				expect(math.abs(s.x - plan.bridge.x) > 25):toEqual(true)
			end
		end)
	end)
end
