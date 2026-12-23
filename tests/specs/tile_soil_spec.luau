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

		t:it("is wild until the tile is owned, tilled afterwards", function()
			for _, state in { "noowner", "locked", "buy" } do
				expect(TileSoil.meshFor(state)):toBe("petak_liar")
			end
			for _, state in { "empty", "growing", "ready" } do
				expect(TileSoil.meshFor(state)):toBe("petak")
			end
		end)

		t:it("reports false without meshes, so the slab stays visible", function()
			expect(TileSoil.dress({ GetAttribute = function() end }, "empty")):toBe(false)
		end)
	end)

	t:describe("Props.shortName", function()
		t:it("drops the subtitle and keeps a plain name", function()
			local Props = Env.new():require("server/World/Props")
			expect(Props.shortName("Pak RT · Ketua RT 01")):toBe("Pak RT")
			expect(Props.shortName("Polisi Desa")):toBe("Polisi Desa")
		end)
	end)
end
