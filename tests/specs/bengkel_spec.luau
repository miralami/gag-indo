--!nocheck
-- UBENGKEL: the workshop stays on its plot of ground, the places in it are where a vehicle fits, and its data matches the model.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Plan = require("../../tools/studio/village_plan_d")

-- Names that exist in Enum.Material; any other name errors in Studio and stops the server while it starts.
local MATERIALS = {
	SmoothPlastic = true,
	Metal = true,
	CorrodedMetal = true,
	Concrete = true,
	Wood = true,
	WoodPlanks = true,
	Neon = true,
	Fabric = true,
	Ground = true,
	Slate = true,
}

return function(t, Env)
	local expect = t.expect

	t:describe("Bengkel", function()
		local Bengkel, Motor, boxes
		t:beforeEach(function()
			local env = Env.new()
			Bengkel = env:require("shared/Bengkel")
			Motor = env:require("shared/Config/Motor")
			boxes = serde.decode("json", fs.readFile("assets/bengkel/boxes.json")).colliders.ubengkel
		end)

		-- Does a box of this size, standing with its base at a place, run into the building? Only what is above the floor counts.
		local function hits(place, size, floor)
			local turned = math.abs(math.sin(math.rad(place.yaw or 0))) > 0.7
			local w, d = if turned then size.Z else size.X, if turned then size.X else size.Z
			for _, box in boxes do
				local low, high = box.centre[2] - box.size[2] / 2, box.centre[2] + box.size[2] / 2
				if high > floor + 0.05 and low < floor + 4 then
					if
						math.abs(box.centre[1] - place.x) < (box.size[1] + w) / 2
						and math.abs(box.centre[3] - place.z) < (box.size[3] + d) / 2
					then
						return true
					end
				end
			end
			return false
		end

		t:it("has room for a motorbike on the lift", function()
			local size = Motor.kinds.motor_bebek.body.size
			expect(hits(Bengkel.LIFT, size, Bengkel.LIFT.y)):toBe(false)
		end)

		t:it("lets a pickup stand in front without touching the building", function()
			local size = Motor.kinds.pikap.body.size
			expect(hits(Bengkel.BAY, size, 0)):toBe(false)
			expect(hits(Bengkel.OUT, size, 0)):toBe(false)
		end)

		t:it("keeps the vehicles in front off the ring road", function()
			local spot, size = Bengkel.SPOT, Motor.kinds.pikap.body.size
			local yaw = math.rad(spot.yaw)
			for _, place in { Bengkel.BAY, Bengkel.OUT } do
				local turned = math.abs(math.sin(math.rad(place.yaw))) > 0.7
				local w, d = if turned then size.Z else size.X, if turned then size.X else size.Z
				for _, cx in { -0.5, 0.5 } do
					for _, cz in { -0.5, 0.5 } do
						local lx, lz = place.x + cx * w, place.z + cz * d
						local x = spot.x + lx * math.cos(yaw) + lz * math.sin(yaw)
						local z = spot.z - lx * math.sin(yaw) + lz * math.cos(yaw)
						for _, road in Plan.roads do
							local points = road.points
							for i = 1, #points - 1 do
								local a, b = points[i], points[i + 1]
								local dx, dz = b[1] - a[1], b[2] - a[2]
								local t01 = math.clamp(
									((x - a[1]) * dx + (z - a[2]) * dz) / math.max(1e-6, dx * dx + dz * dz),
									0,
									1
								)
								local gap = math.sqrt((x - a[1] - dx * t01) ^ 2 + (z - a[2] - dz * t01) ^ 2)
								expect(gap > road.width / 2 + 1):toBe(true)
							end
						end
					end
				end
			end
		end)

		t:it("puts the prompt at the counter and nobody inside a wall", function()
			local counter = Bengkel.COUNTER
			expect(math.abs(counter.x) < Bengkel.WIDTH / 2 and math.abs(counter.z) < Bengkel.DEPTH / 2):toBe(true)
			for _, person in Bengkel.PEOPLE do
				expect(hits(person, { X = 1, Z = 1 }, Bengkel.FLOOR)):toBe(false)
			end
		end)
	end)

	t:describe("BengkelJadul", function()
		local shop, parts
		t:beforeEach(function()
			shop = Env.new():require("shared/BengkelJadul")
			parts = shop.parts()
		end)

		t:it("carries its name on one board", function()
			local names = {}
			for _, part in parts do
				if part.name == "PapanNama" then
					table.insert(names, part.text)
				end
			end
			expect(#names):toBe(1)
			expect(names[1]):toBe("BENGKEL")
		end)

		t:it("has only real sizes, colours and materials, and few enough parts for a phone", function()
			for _, part in parts do
				for axis = 1, 3 do
					expect(part.size[axis] > 0):toBe(true)
				end
				expect(string.match(part.color, "^%x%x%x%x%x%x$") ~= nil):toBe(true)
				expect(MATERIALS[part.material]):toBe(true)
				expect((part.text == nil) == (part.textColor == nil)):toBe(true)
			end
			expect(#parts <= 240):toBe(true)
		end)

		t:it("stands on its own ground", function()
			for _, part in parts do
				expect(math.abs(part.at[1]) <= shop.WIDTH / 2):toBe(true)
				expect(part.at[3] >= -shop.DEPTH / 2 - 0.1 and part.at[3] <= 9):toBe(true)
			end
		end)

		t:it("leaves the way in open", function()
			for _, part in parts do
				if part.solid and part.rot[2] == 0 then
					local upright = part.rot[3] == 90
					local w = if upright then part.size[2] else part.size[1]
					local h = if upright then part.size[1] else part.size[2]
					local inWay = math.abs(part.at[1] - 2.5) < w / 2 + 1
						and part.at[3] + part.size[3] / 2 > -4
						and part.at[2] + h / 2 > 0.7
						and part.at[2] - h / 2 < 6
					if inWay then
						error(part.name .. " is in the way")
					end
				end
			end
		end)

		t:it("waits while UBENGKEL stands on its ground, and not once that has moved", function()
			local spot = Env.new():require("shared/Bengkel").SPOT
			expect(shop.free(-300, -105)):toBe(false) -- its old place
			expect(shop.free(spot.x, spot.z)):toBe(true)
		end)
	end)
end
