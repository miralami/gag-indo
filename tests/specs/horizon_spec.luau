--!nocheck
-- The land around the village (tools/studio/village_horizon.luau, issue #30): nobody standing in the village may see where the terrain ends.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local CELL, X0, X1, Z0, Z1 = 16, -1280, 1280, -1600, 1216

return function(t)
	local expect = t.expect

	t:describe("Horizon", function()
		local Horizon, land, plan
		t:beforeEach(function()
			plan = plan or luau.load(fs.readFile("tools/studio/village_plan_d.luau"))()
			Horizon = Horizon or luau.load(fs.readFile("tools/studio/village_horizon.luau"))()
			land = land or Horizon.new(plan, function()
				return 0
			end)
		end)

		t:it("closes the view in every direction from everywhere in the village", function()
			local grid = {}
			for x = X0, X1, CELL do
				local row = {}
				for z = Z0, Z1, CELL do
					row[z] = if land.outsideDistance(x, z) > 0 then land.hillAt(x, z) else 0.5
				end
				grid[x] = row
			end
			local E, open = plan.extent, 0
			for x = E.x0 + 50, E.x1 - 50, 150 do
				for z = E.z0 + 40, E.z1 - 40, 130 do
					for a = 0, 355, 5 do
						local dx, dz, closed = math.sin(math.rad(a)), math.cos(math.rad(a)), false
						for d = 40, 2400, CELL do
							local row = grid[math.round((x + dx * d) / CELL) * CELL]
							local h = row and row[math.round((z + dz * d) / CELL) * CELL]
							if not h then
								break
							elseif h > 8 then -- above a player's eye, 7.5 studs up
								closed = true
								break
							end
						end
						open += if closed then 0 else 1
					end
				end
			end
			expect(open):toEqual(0)
		end)

		t:it("keeps the river whole and takes it off the map south of the village", function()
			local line = land.riverLine
			for i = 2, #line do
				local step = math.sqrt((line[i][1] - line[i - 1][1]) ^ 2 + (line[i][2] - line[i - 1][2]) ^ 2)
				expect(step > 0 and step < 260):toEqual(true)
			end
			for _, last in { line[1], line[#line] } do
				expect(math.abs(last[1]) > X1):toEqual(true)
				expect(last[2] > plan.extent.z1):toEqual(true)
			end
		end)

		t:it("leaves the volcanoes higher than every hill in front of them", function()
			local ridge = Horizon.LAYERS[#Horizon.LAYERS]
			for _, v in Horizon.VOLCANOES do
				local top = -math.huge
				for x = v.x - 60, v.x + 60, 20 do
					for z = v.z - 60, v.z + 60, 20 do
						top = math.max(top, land.hillAt(x, z))
					end
				end
				expect(top > ridge.h + ridge.vary):toEqual(true)
			end
		end)

		t:it("gives every tree its shapes near the village and the light one on the hills", function()
			for kind, tree in Horizon.TREES do
				local seen = {}
				for i = 0, 20 do
					local name, height = Horizon.tree(kind, i / 20, 0)
					seen[name] = true
					expect(height > 0):toEqual(true)
				end
				for _, shape in tree.shapes do
					expect(seen[shape[1]]):toEqual(true)
				end
				expect((Horizon.tree(kind, 0.5, Horizon.FAR + 1)) == tree.far):toEqual(tree.far ~= nil)
			end
			expect((Horizon.tree("beringin", 0.9, 500))):toEqual("beringin")
		end)

		t:it("knows only trees that a model file really holds", function()
			local files = ""
			for _, f in { "village_set", "village_set2", "village_set3", "alam_desa", "pohon_variasi" } do
				files ..= fs.readFile("assets/" .. f .. "/" .. f .. ".glb"):sub(1, 60000)
			end
			for _, tree in Horizon.TREES do
				for _, shape in tree.shapes do
					expect(files:find('"' .. shape[1] .. '"', 1, true) ~= nil):toEqual(true)
				end
				expect(tree.far == nil or files:find('"' .. tree.far .. '"', 1, true) ~= nil):toEqual(true)
			end
		end)
	end)
end
