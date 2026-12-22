--!nocheck
-- Crops looked identical (a pole and a ball). Every crop now has its own shape at three stages.

return function(t, Env)
	local expect = t.expect

	t:describe("CropShapes", function()
		local env, Shapes, Crops
		t:beforeEach(function()
			env = Env.new()
			Shapes = env:require("shared/CropShapes")
			Crops = env:require("shared/Config/Crops")
		end)

		t:it("gives every crop a distinct, phone-sized ripe shape", function()
			local seen = {}
			for _, cropId in Crops.order do
				local ripe = Shapes.parts(cropId, "siap")
				local growing = Shapes.parts(cropId, "tumbuh")
				expect(#ripe >= 4 and #ripe <= 16):toBe(true)
				expect(#growing <= #ripe):toBe(true)
				local signature = {}
				for _, part in ripe do
					expect(part.size[1] > 0 and part.size[2] > 0 and part.size[3] > 0):toBe(true)
					expect(part.pos[2] <= 8 and math.abs(part.pos[1]) <= 3 and math.abs(part.pos[3]) <= 3):toBe(true)
					table.insert(signature, table.concat(part.size, ",") .. ":" .. table.concat(part.color, ","))
				end
				local key = table.concat(signature, ";")
				expect(seen[key]):toBeNil()
				seen[key] = cropId
			end
		end)

		t:it("starts every crop as a small seedling", function()
			for _, cropId in Crops.order do
				for _, part in Shapes.parts(cropId, "bibit") do
					expect(part.pos[2] < 1):toBe(true)
				end
			end
		end)
	end)
end
