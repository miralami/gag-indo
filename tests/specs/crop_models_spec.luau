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

		t:it("turns neighbouring tiles differently, in quarter turns", function()
			for index = 1, 12 do
				expect(CropModels.turn(index) % 90):toBe(0)
				expect(CropModels.turn(index) ~= CropModels.turn(index + 1)):toBe(true)
			end
			expect(CropModels.turn(nil)):toBe(0)
		end)
	end)

	t:describe("CropModels.spots", function()
		t:it("fills every bed with a few plants that stay inside it, fewer when they are trees", function()
			local env = Env.new()
			local CropModels, Layout = env:require("server/Farm/CropModels"), env:require("shared/PetakLayout")
			for _, bed in Layout.beds do
				local rice, trees = CropModels.spots(bed.w, bed.d, "padi"), CropModels.spots(bed.w, bed.d, "durian")
				expect(#rice >= 3 and #rice <= 12):toBe(true)
				expect(#trees >= 1 and #trees <= #rice):toBe(true)
				for _, spot in rice do
					expect(math.abs(spot[1]) <= bed.w / 2 - 1.5 and math.abs(spot[2]) <= bed.d / 2 - 1.5):toBe(true)
				end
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
