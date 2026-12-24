--!nocheck
-- UBENGKEL: the workshop's parts stay on their plot of ground, and a player can walk in.

-- Names that exist in Enum.Material; any other name errors in Studio and stops the server while it starts.
local MATERIALS = { SmoothPlastic = true, Metal = true, Concrete = true, Wood = true, WoodPlanks = true, Neon = true }

return function(t, Env)
	local expect = t.expect

	t:describe("Bengkel", function()
		local Bengkel, parts
		t:beforeEach(function()
			Bengkel = Env.new():require("shared/Bengkel")
			parts = Bengkel.parts()
		end)

		t:it("carries its name on the board", function()
			local names = {}
			for _, part in parts do
				if part.name == "PapanNama" then
					table.insert(names, part.text)
				end
			end
			expect(#names):toBe(1)
			expect(names[1]):toBe("UBENGKEL")
		end)

		t:it("has only real sizes and six-digit colours, and few enough parts for a phone", function()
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

		t:it("stands on the ground the village plan keeps free", function()
			for _, part in parts do
				expect(math.abs(part.at[1]) <= Bengkel.WIDTH / 2):toBe(true)
				expect(math.abs(part.at[3]) <= Bengkel.DEPTH / 2 + 2):toBe(true)
			end
		end)

		t:it("leaves the way into the service bay open", function()
			-- a player 2 wide and 5.3 tall walking in at x -1.2, from the road to the back
			for _, part in parts do
				if part.solid and part.name ~= "Tanjakan" and part.rot[2] == 0 then
					local upright = part.rot[3] == 90
					local w = if upright then part.size[2] else part.size[1]
					local h = if upright then part.size[1] else part.size[2]
					local d = part.size[3]
					local inWay = math.abs(part.at[1] + 1.2) < w / 2 + 1
						and part.at[3] + d / 2 > -1
						and part.at[2] + h / 2 > 0.7
						and part.at[2] - h / 2 < 6
					if inWay then
						error(part.name .. " is in the way")
					end
				end
			end
		end)
	end)
end
