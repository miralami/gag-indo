--!nocheck
-- CropModels: crop meshes are optional and never replace an oplosan crop's own look.

return function(t, Env)
	local expect = t.expect

	t:describe("CropModels", function()
		local CropModels
		t:beforeEach(function()
			CropModels = Env.new():require("server/Farm/CropModels")
		end)

		t:it("has a mesh name for every honest stage and none for an oplosan crop", function()
			expect(CropModels.lookName("singkong", "siap", false)):toBe("singkong")
			expect(CropModels.lookName("singkong", "tumbuh", false)):toBe("singkong_tumbuh")
			expect(CropModels.lookName("singkong", "bibit", false)):toBe("bibit")
			expect(CropModels.lookName("singkong", "siap", true)):toBeNil()
			expect(CropModels.lookName("singkong", "layu", false)):toBeNil()
		end)

		t:it("falls back to CropShapes when the place has no model folder", function()
			expect(CropModels.template("padi", "siap", false)):toBeNil()
		end)

		t:it("gives every seedling family a real crop", function()
			local Crops = Env.new():require("shared/Config/Crops")
			for cropId, look in CropModels.SEEDLING do
				expect(Crops.list[cropId] ~= nil):toBe(true)
				expect(string.sub(look, 1, 6)):toBe("bibit_")
			end
		end)

		t:it("draws only the small first set of young plants larger", function()
			for look, height in { bibit = 0.9, padi_tumbuh = 1.92, bawang_tumbuh = 1.44, cabai_tumbuh = 2.04 } do
				expect(CropModels.scaleFor(look, height).Y > 1.1):toBe(true)
			end
			for look, height in { bibit = 1.5, padi_tumbuh = 2.7, bawang_tumbuh = 2.2, cabai_tumbuh = 2.5 } do
				expect(CropModels.scaleFor(look, height).Y):toBe(1)
			end
			expect(CropModels.scaleFor("durian", 8).Y):toBe(1)
		end)

		t:it("turns neighbouring tiles differently, in quarter turns", function()
			for index = 1, 12 do
				expect(CropModels.turn(index) % 90):toBe(0)
				expect(CropModels.turn(index) ~= CropModels.turn(index + 1)):toBe(true)
			end
			expect(CropModels.turn(nil)):toBe(0)
		end)
	end)

	t:describe("RaidCutscene.endOf", function()
		t:it("adds up the shots up to and including the named one", function()
			local RaidCutscene = Env.new():require("shared/Config/RaidCutscene")
			expect(RaidCutscene.endOf("establish")):toBeNear(1.6, 1e-9)
			expect(RaidCutscene.endOf("zoom3")):toBeNear(4, 1e-9)
			expect(RaidCutscene.endOf("nothing")):toBeNear(RaidCutscene.totalDuration(), 1e-9)
		end)
	end)
end
