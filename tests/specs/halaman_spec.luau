--!nocheck
-- Yard and roadside packs (tools/studio/village_halaman.py writes them into village_plan_d.luau, issue #30).
-- Whether a roadside is still empty is checked by that script itself; here: nothing stands in anybody's way.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

return function(t)
	local expect = t.expect

	local function toLine(x, z, points, closed)
		local best = math.huge
		for i = 1, #points - (closed and 0 or 1) do
			local a, b = points[i], points[i % #points + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local k = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
			best = math.min(best, (x - a[1] - dx * k) ^ 2 + (z - a[2] - dz * k) ^ 2)
		end
		return math.sqrt(best)
	end

	t:describe("Yard packs", function()
		local plan, things
		t:beforeEach(function()
			if plan then
				return
			end
			plan = luau.load(fs.readFile("tools/studio/village_plan_d.luau"))()
			things = {}
			for _, y in plan.yards do
				local a = math.rad(y.yaw)
				for _, q in plan.packs[y.pack] do
					table.insert(things, {
						model = q.model,
						house = y.house,
						x = y.x + q.x * math.cos(a) + q.z * math.sin(a),
						z = y.z - q.x * math.sin(a) + q.z * math.cos(a),
					})
				end
			end
		end)

		t:it("fills house yards and roadsides without crowding them", function()
			expect(#plan.yards > 60 and #plan.yards < 125):toEqual(true)
			for i, a in plan.yards do
				for j = i + 1, #plan.yards do
					local b = plan.yards[j]
					expect((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 > 8 ^ 2):toEqual(true)
				end
			end
		end)

		t:it("keeps every road, drive and gate free", function()
			for _, q in things do
				for _, r in plan.roads do
					expect(toLine(q.x, q.z, r.points, r.closed) > r.width / 2 + 1.5):toEqual(true)
				end
			end
		end)

		t:it("puts nothing inside a player's plot: its empty zones are not decided yet", function()
			local half = plan.plot.size / 2
			for _, p in plan.plots do
				local a = math.rad(p.yaw)
				for _, q in things do
					local dx, dz = q.x - p.x, q.z - p.z
					local lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
					expect(math.abs(lx) > half + 1 or math.abs(lz) > half + 1):toEqual(true)
				end
			end
		end)

		t:it("leaves the front door path of every house and the people of the village alone", function()
			for _, h in plan.houses do
				local a = math.rad(h.yaw)
				for _, q in things do
					local dx, dz = q.x - h.x, q.z - h.z
					local lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
					expect(math.abs(lx) < 5 and lz > 0 and lz < 26):toEqual(false)
				end
			end
			for _, m in plan.people do
				for _, q in things do
					expect((q.x - m.x) ^ 2 + (q.z - m.z) ^ 2 > 3 ^ 2):toEqual(true)
				end
			end
		end)

		t:it("keeps wild grass in groups and off the roads", function()
			expect(#plan.grass > 300 and #plan.grass < 600):toEqual(true)
			for i, q in plan.grass do
				local friends = 0
				for j, o in plan.grass do
					if i ~= j and (q.x - o.x) ^ 2 + (q.z - o.z) ^ 2 < 9.5 ^ 2 then
						friends += 1
					end
				end
				expect(friends >= 2):toEqual(true)
				for _, r in plan.roads do
					expect(toLine(q.x, q.z, r.points, r.closed) > r.width / 2 + 1):toEqual(true)
				end
			end
		end)

		t:it("has no loose fences along the roads", function()
			for _, q in things do
				expect(q.model ~= "pagar_bambu"):toEqual(true)
			end
			for _, q in plan.props do
				expect(q.kind ~= "pagar_bambu"):toEqual(true)
				if q.kind == "gentong" then -- a water jar stands by a house or a village building
					local near = math.huge
					for _, group in { plan.houses, plan.hubs } do
						for _, h in group do
							near = math.min(near, math.sqrt((q.x - h.x) ^ 2 + (q.z - h.z) ^ 2))
						end
					end
					expect(near <= 40):toEqual(true)
				end
			end
		end)

		t:it("knows only models that a file holds, and keeps coops, washing and vegetables at houses", function()
			local files = ""
			for _, f in { "village_set", "village_set2", "village_set3", "pohon_variasi", "alam_desa", "halaman" } do
				files ..= fs.readFile("assets/" .. f .. "/" .. f .. ".glb"):sub(1, 60000)
			end
			for _, q in things do
				expect(files:find('"' .. q.model .. '"', 1, true) ~= nil):toEqual(true)
				if table.find({ "kandang", "jemuran_baju", "kebun_kecil", "pot_kaleng" }, q.model) then
					expect(q.house ~= nil):toEqual(true)
				end
			end
		end)
	end)
end
