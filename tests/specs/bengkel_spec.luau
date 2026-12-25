--!nocheck
-- The two workshops, UBENGKEL by the ring road and the tin shed in the kampung: parts stay on their ground, and a player
-- can walk in.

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

-- lane: the x and the depth a player 2 wide and 5.3 tall walks in along, from the road
local SHOPS = {
	{ module = "Bengkel", board = "UBENGKEL", lane = -1.2, deep = -1, front = 13, step = "Tanjakan" },
	{ module = "BengkelJadul", board = "BENGKEL", lane = 2.5, deep = -4, front = 9 },
}

return function(t, Env)
	local expect = t.expect

	for _, case in SHOPS do
		t:describe(case.module, function()
			local shop, parts
			t:beforeEach(function()
				shop = Env.new():require("shared/" .. case.module)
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
				expect(names[1]):toBe(case.board)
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
					expect(part.at[3] >= -shop.DEPTH / 2 - 0.1 and part.at[3] <= case.front):toBe(true)
				end
			end)

			t:it("leaves the way in open", function()
				for _, part in parts do
					if part.solid and part.name ~= case.step and part.rot[2] == 0 then
						local upright = part.rot[3] == 90
						local w = if upright then part.size[2] else part.size[1]
						local h = if upright then part.size[1] else part.size[2]
						local inWay = math.abs(part.at[1] - case.lane) < w / 2 + 1
							and part.at[3] + part.size[3] / 2 > case.deep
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

	t:describe("The two workshops", function()
		t:it("are two models in two places", function()
			local env = Env.new()
			local new, old = env:require("shared/Bengkel"), env:require("shared/BengkelJadul")
			expect(new.MODEL ~= old.MODEL):toBe(true)
			expect(math.abs(new.SPOT.x - old.SPOT.x) > 100):toBe(true)
		end)
	end)
end
