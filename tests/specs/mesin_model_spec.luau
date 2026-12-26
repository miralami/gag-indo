--!nocheck
-- The machines in the yard: every tier has a look, stands on the ground inside the room it was given, and the rooms stay
-- clear of each other, of the beds, of the path and of what the map already put there (tools/studio/village_build.luau).

return function(t, Env)
	local expect = t.expect

	t:describe("MesinModel", function()
		local env, Mesin, Model
		t:beforeEach(function()
			env = Env.new()
			Mesin = env:require("shared/Config/Mesin")
			Model = env:require("shared/MesinModel")
		end)

		-- the reach of a turned box along each axis
		local function reach(def)
			local size = def.size
			local x, y, z = math.rad(def.rot[1]), math.rad(def.rot[2]), math.rad(def.rot[3])
			local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
			local rows = {
				{ cy * cz, -cy * sz, sy },
				{ cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, -sx * cy },
				{ sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy },
			}
			local out = {}
			for axis, row in rows do
				out[axis] = (math.abs(row[1]) * size[1] + math.abs(row[2]) * size[2] + math.abs(row[3]) * size[3]) / 2
			end
			return out
		end

		t:it("draws every tier with few parts, on the ground and inside its room", function()
			for _, lineId in Mesin.order do
				local room = Model.spots[lineId].room
				for _, tier in Mesin.list[lineId].tiers do
					local parts = Model.parts(tier.id)
					expect(#parts > 2 and #parts <= 26):toBe(true)
					local lowest, highest = math.huge, 0
					for _, def in parts do
						local r = reach(def)
						local inside = math.abs(def.at[1]) + r[1] <= room[1] / 2 + 0.7
							and math.abs(def.at[3]) + r[3] <= room[2] / 2 + 0.7
						if not inside then
							error(`{tier.id}: {def.name} sticks out of its room`)
						end
						lowest = math.min(lowest, def.at[2] - r[2])
						highest = math.max(highest, def.at[2] + r[2])
					end
					expect(math.abs(lowest) < 0.35):toBe(true)
					expect(highest < 17):toBe(true)
				end
			end
		end)

		t:it("keeps the rooms apart and off the beds, the path, the motorbike's way out and the buildings", function()
			local taken = {
				{ "beds", -64, 4, 2, 88 },
				{ "path", 4, -46, 14, 90 },
				{ "camera behind a player who arrives", 14, 63, 26, 76.5 },
				{ "motorbike", 14, 76.5, 46, 81.5 },
				{ "parking roof", 34, 70, 46, 88 },
				{ "packing table", 52, 50, 58, 64 },
				{ "drying floor", 16, 30, 64, 44 },
				{ "compost", -21, -43, 1, -25 },
				{ "banana", -20, -16, -16.5, -12 },
			}
			for _, lineId in Mesin.order do
				local s = Model.spots[lineId]
				local turned = math.abs(s.yaw) == 90
				local w, d = if turned then s.room[2] else s.room[1], if turned then s.room[1] else s.room[2]
				local box = { lineId, s.x - w / 2, s.z - d / 2, s.x + w / 2, s.z + d / 2 }
				expect(box[2] >= -66 and box[4] <= 66 and box[3] >= -46 and box[5] <= 90):toBe(true)
				for _, other in taken do
					if box[2] < other[4] and other[2] < box[4] and box[3] < other[5] and other[3] < box[5] then
						error(`{lineId} stands in the {other[1]}`)
					end
				end
				table.insert(taken, box)
			end
		end)
	end)
end
