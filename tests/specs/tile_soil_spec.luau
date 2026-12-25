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

		t:it("takes the hard ground off the slots that were bought, all of it when the bed closes", function()
			local slab: any = { left = {} }
			for place = 1, 12 do
				slab.left["Keras_" .. place] = {
					Destroy = function()
						slab.left["Keras_" .. place] = nil
					end,
				}
			end
			function slab:FindFirstChild(name)
				return self.left[name]
			end
			TileSoil.fallow(slab, 2, 3)
			expect(slab.left.Keras_3):toBeNil()
			expect(slab.left.Keras_4 ~= nil and slab.left.Keras_12 ~= nil):toBe(true)
			TileSoil.fallow(slab, 2, nil)
			expect(next(slab.left)):toBeNil()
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
