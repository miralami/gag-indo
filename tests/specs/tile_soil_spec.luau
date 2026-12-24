--!nocheck
-- TileSoil: which ground a garden tile shows, and that a place without the meshes keeps its plain slab.

return function(t, Env)
	local expect = t.expect

	t:describe("TileSoil", function()
		local env, TileSoil, Props
		t:beforeEach(function()
			env = Env.new()
			TileSoil = env:require("server/Farm/TileSoil")
		end)

		t:it("is wild until a slot in the bed is owned, tilled afterwards", function()
			expect(TileSoil.meshFor(false)):toBe("liar")
			expect(TileSoil.meshFor(true)):toBe("petak")
		end)

		t:it("reports false without meshes, so the slab stays visible", function()
			expect(TileSoil.dress({ GetAttribute = function() end }, 1, true)):toBe(false)
		end)
	end)

	t:describe("Props.shortName", function()
		t:it("drops the subtitle and keeps a plain name", function()
			local env = Env.new()
			env.globals.Color3.fromHex = function()
				return {}
			end
			local Props = env:require("server/World/Props")
			expect(Props.shortName("Pak RT · Ketua RT 01")):toBe("Pak RT")
			expect(Props.shortName("Polisi Desa")):toBe("Polisi Desa")
		end)
	end)
end
