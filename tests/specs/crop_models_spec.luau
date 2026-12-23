--!nocheck
-- CropModels: the ripe-crop mesh is optional and never replaces a growing or oplosan crop's own look.

return function(t, Env)
	local expect = t.expect

	t:describe("CropModels", function()
		local CropModels
		t:beforeEach(function()
			CropModels = Env.new():require("server/Farm/CropModels")
		end)

		t:it("is only for ripe, honest crops", function()
			expect(CropModels.usable("siap", false)):toBe(true)
			expect(CropModels.usable("siap", true)):toBe(false)
			expect(CropModels.usable("bibit", false)):toBe(false)
			expect(CropModels.usable("tumbuh", false)):toBe(false)
		end)

		t:it("falls back to CropShapes when the place has no model folder", function()
			expect(CropModels.template("padi", "siap", false)):toBeNil()
		end)

		t:it("keeps every clump on the 6-stud tile", function()
			for _, clump in CropModels.CLUMPS do
				expect(math.abs(clump[1]) <= 2.2 and math.abs(clump[2]) <= 2.2):toBe(true)
			end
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
