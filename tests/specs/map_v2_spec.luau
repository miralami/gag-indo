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

		t:it("agrees with the game about who is whose neighbour, both ways", function()
			for index = 1, Game.plotCount do
				local mine = Game.plotNeighbors[index]
				expect(#mine > 0):toBe(true)
				for _, other in mine do
					expect(table.find(Game.plotNeighbors[other], index) ~= nil):toBe(true)
					expect(table.find(plan.neighbors[index], other) ~= nil):toBe(true)
					local a, b = plan.plots[index], plan.plots[other]
					expect(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) < 110):toBe(true)
				end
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
end
