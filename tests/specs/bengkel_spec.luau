--!nocheck
-- UBENGKEL: the workshop stays on its plot of ground, the places in it are where a vehicle fits, and its data matches the model.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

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

		t:it("puts the prompt at the counter and nobody inside a wall", function()
			local counter = Bengkel.COUNTER
			expect(math.abs(counter.x) < Bengkel.WIDTH / 2 and math.abs(counter.z) < Bengkel.DEPTH / 2):toBe(true)
			for _, person in Bengkel.PEOPLE do
				expect(hits(person, { X = 1, Z = 1 }, Bengkel.FLOOR)):toBe(false)
			end
		end)
	end)
end
