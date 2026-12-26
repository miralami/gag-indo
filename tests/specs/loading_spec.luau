--!nocheck
-- The loading screen (src/first): the bar follows real steps, never goes back, and nobody waits for ever.

return function(t, Env)
	local expect = t.expect

	t:describe("Loading", function()
		local Tahap, Isi
		t:beforeEach(function()
			local env = Env.new()
			Tahap = env:require("first/Tahap")
			Isi = env:require("first/Isi")
		end)

		t:it("shares the whole bar between its steps", function()
			local sum = 0
			for _, step in Tahap.steps do
				sum += step.share
			end
			expect(sum):toBeNear(1, 1e-9)
			expect(Tahap.total({}, 0)):toBe(0)
			expect(Tahap.total({ desa = 1, gambar = 1, simpanan = 1, siap = 1 }, 0)):toBeNear(1, 1e-9)
		end)

		t:it("names the first thing that is not done", function()
			expect(Tahap.current({}, 0)):toBe("desa")
			expect(Tahap.current({ desa = 1, gambar = 0.4, simpanan = 1 }, 1)):toBe("gambar")
			expect(Tahap.current({ desa = 1, gambar = 1, simpanan = 1, siap = 1 }, 1)):toBeNil()
		end)

		t:it("lets everybody in at last, also when a picture or a save never comes", function()
			expect(Tahap.done({}, 10)):toBe(false)
			expect(Tahap.done({}, 45)):toBe(true)
			expect(Tahap.done({ desa = 0 / 0 }, 45)):toBe(true)
			expect(Tahap.done({ desa = 1, gambar = 1, simpanan = 1, siap = 1 }, 1)):toBe(false) -- no flash
		end)

		t:it("allows a tap past slow pictures, but not into a game without a save", function()
			expect(Tahap.maySkip({ desa = 1, simpanan = 1 }, 13)):toBe(true)
			expect(Tahap.maySkip({ desa = 1, simpanan = 1 }, 5)):toBe(false)
			expect(Tahap.maySkip({ desa = 1 }, 30)):toBe(false)
		end)

		t:it("moves the bar forward only, and gets there", function()
			local shown = 0
			for _ = 1, 600 do
				local nextShown = Tahap.follow(shown, 0.6, 1 / 60)
				expect(nextShown >= shown and nextShown <= 0.6):toBe(true)
				shown = nextShown
			end
			expect(shown):toBe(0.6)
			expect(Tahap.follow(0.6, 0.2, 1)):toBe(0.6)
		end)

		t:it("has words for every step and every tip in both languages", function()
			for _, lang in { "id", "en" } do
				for _, step in Tahap.steps do
					expect(type(Isi.WORDS[lang][step.id])):toBe("string")
				end
				for _, tip in Isi.TIPS do
					expect(#tip[lang] > 0 and #tip[lang] < 90):toBe(true)
				end
			end
			expect(Isi.lang("id-id")):toBe("id")
			expect(Isi.lang("en-us")):toBe("en")
		end)
	end)
end
