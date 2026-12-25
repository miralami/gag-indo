--!nocheck
-- Map v2: the plan the village is built from (tools/studio/village_plan.luau) and the numbers the game keeps
-- about that map (MapSpec.V1_HUBS, Game.plotNeighbors, RaidCutscene anchors) must tell the same story.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

return function(t, Env)
	local expect = t.expect

	t:describe("Village plan (map v2)", function()
		local env, MapSpec, Game, plan
		t:beforeEach(function()
			env = Env.new()
			MapSpec = env:require("server/World/MapSpec")
			Game = env:require("shared/Config/Game")
			plan = luau.load(fs.readFile("tools/studio/village_plan.luau"))()
		end)

		local function front(yaw)
			local a = math.rad(yaw)
			return math.sin(a), math.cos(a)
		end

		t:it("has one plot anchor per game plot", function()
			expect(#plan.plots):toBe(Game.plotCount)
		end)

		t:it("keeps the game's hub table on the plan's spots", function()
			for _, hub in MapSpec.V1_HUBS do
				local p = plan.hubs[hub.key]
				expect(p ~= nil):toBe(true)
				expect(hub.x):toBeNear(p.x, 1e-6)
				expect(hub.z):toBeNear(p.z, 1e-6)
				expect(hub.yaw):toBeNear(p.yaw, 1e-6)
			end
		end)

		t:it("makes the market the biggest thing in the village and keeps every house the same size", function()
			local pasar = MapSpec.v1Hub("pasar")
			for _, hub in MapSpec.V1_HUBS do
				if hub.key ~= "pasar" then
					expect(hub.width * hub.depth < pasar.width * pasar.depth / 2):toBe(true)
				end
			end
			for _, house in plan.houses do
				expect(house.scale):toBeNil()
			end
		end)

		t:it("puts every plot gate within a short walk of the market counter", function()
			local pasar = plan.hubs.pasar
			local fx, fz = front(pasar.yaw)
			local cx, cz = pasar.x + fx * 46, pasar.z + fz * 46
			for _, p in plan.plots do
				local gx, gz = front(p.yaw)
				local x, z = p.x + gx * 27, p.z + gz * 27
				-- straight line; the checker script measures the walk along the paths
				expect(math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) / 16 < 16):toBe(true)
			end
		end)
	end)

	-- The big plots (tools/studio/village_plan_d.luau, drawn by village_lahan.py).
	t:describe("Village plan (big plots)", function()
		local env, MapSpec, Game, plan
		t:beforeEach(function()
			env = Env.new()
			MapSpec = env:require("server/World/MapSpec")
			Game = env:require("shared/Config/Game")
			plan = luau.load(fs.readFile("tools/studio/village_plan_d.luau"))()
		end)

		t:it("has one plot per game plot and leaves the hubs where the game expects them", function()
			expect(#plan.plots):toBe(Game.plotCount)
			for _, hub in MapSpec.V1_HUBS do
				local p = plan.hubs[hub.key]
				expect(hub.x):toBeNear(p.x, 1e-6)
				expect(hub.z):toBeNear(p.z, 1e-6)
				expect(hub.yaw):toBeNear(p.yaw, 1e-6)
			end
		end)

		t:it("agrees with the game about who is whose neighbour, both ways", function()
			for index = 1, Game.plotCount do
				local mine = Game.plotNeighbors[index]
				expect(#mine):toBe(#plan.neighbors[index])
				expect(#mine > 0):toBe(true)
				for _, other in mine do
					expect(table.find(Game.plotNeighbors[other], index) ~= nil):toBe(true)
					expect(table.find(plan.neighbors[index], other) ~= nil):toBe(true)
				end
			end
		end)

		t:it("gives every zone room inside the yard and the garden the size of its beds", function()
			local Layout = env:require("shared/PetakLayout")
			local bed, w, d = plan.plot.zones.kebun, plan.plot.width / 2, plan.plot.depth / 2
			expect(bed[3] - bed[1]):toBe(Layout.WIDTH)
			expect(bed[4] - bed[2]):toBe(Layout.DEPTH)
			for name, z in plan.plot.zones do
				expect(z[1] >= -w and z[3] <= w and z[2] >= -d and z[4] <= d):toBe(true)
				for other, q in plan.plot.zones do
					local apart = z[3] <= q[1] or q[3] <= z[1] or z[4] <= q[2] or q[4] <= z[2]
					expect(name == other or apart):toBe(true)
				end
			end
		end)

		t:it("puts the land for sale inside its zones, and the spawn on the yard's path", function()
			local Layout, Lahan = env:require("shared/PetakLayout"), env:require("shared/Config/Lahan")
			local zones = plan.plot.zones
			local mx, mz = (zones.kebun[1] + zones.kebun[3]) / 2, (zones.kebun[2] + zones.kebun[4]) / 2
			for number, parcel in Lahan.parcels do
				local z = zones["perluasan_" .. number]
				for index = parcel.first, parcel.last do
					local b = Layout.beds[(Layout.bedOf(index))]
					expect(mx + b.x - b.w / 2 >= z[1] and mx + b.x + b.w / 2 <= z[3]):toBe(true)
					expect(mz + b.z - b.d / 2 >= z[2] and mz + b.z + b.d / 2 <= z[4]):toBe(true)
				end
			end
			-- PlotService spawns at (40, 24) in the garden's frame
			expect(mx + 40 > zones.jalan[1] and mx + 40 < zones.jalan[3]):toBe(true)
		end)

		t:it("keeps the water of a garden out of its beds", function()
			local Layout = env:require("shared/PetakLayout")
			local kebun = plan.plot.zones.kebun
			local mx, mz = (kebun[1] + kebun[3]) / 2, (kebun[2] + kebun[4]) / 2
			for _, bed in Layout.beds do
				for _, slot in bed.slots do
					local x, z = mx + slot[1], mz + slot[2]
					for _, b in plan.plot.water do
						expect(x > b[1] and x < b[3] and z > b[2] and z < b[4]):toBe(false)
					end
				end
			end
		end)

		t:it("puts a shelter within three seconds' walk of every gate", function()
			for _, p in plan.plots do
				local a = math.rad(p.yaw)
				local gx = p.x + plan.plot.gate * math.cos(a) + plan.plot.depth / 2 * math.sin(a)
				local gz = p.z - plan.plot.gate * math.sin(a) + plan.plot.depth / 2 * math.cos(a)
				local best = math.huge
				for _, prop in plan.props do
					if prop.kind == "halte" then
						best = math.min(best, math.sqrt((prop.x - gx) ^ 2 + (prop.z - gz) ^ 2))
					end
				end
				expect(best / 16 < 3):toBe(true)
			end
		end)
	end)
end
