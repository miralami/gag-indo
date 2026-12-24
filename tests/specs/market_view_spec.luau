--!nocheck
-- How much of the market is drawn from afar (issue #13, PR 4): the levels, and that its light version stays light.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

return function(t)
	local expect = t.expect

	t:describe("Market from afar", function()
		local View
		t:beforeEach(function()
			View = View or luau.load(fs.readFile("src/shared/World/MarketView.luau"))()
		end)

		t:it("draws everything for who is inside, in the yard or at the gate", function()
			for _, p in { { 0, 5, 0 }, { 64, 5, 0 }, { 0, 5, -60 }, { 0, 5, 80 } } do
				expect(View.level(View.distance(p[1], p[2], p[3]), nil, "Rendah")):toEqual("dekat")
			end
		end)

		t:it("measures from the walls, and upwards from the roof", function()
			expect(View.distance(0, 5, 0)):toEqual(0)
			expect(View.distance(165, 5, 0)):toEqual(100)
			expect(View.distance(0, 138, 0)):toEqual(100)
		end)

		t:it("goes to the light version later on a stronger device, and never skips the middle", function()
			for _, tier in { "Rendah", "Sedang", "Tinggi" } do
				local seen, last = {}, nil
				for d = 0, 400 do
					local now = View.level(d, last, tier)
					if now ~= last then
						table.insert(seen, now)
						last = now
					end
				end
				expect(table.concat(seen, " ")):toEqual("dekat sedang jauh")
			end
			expect(View.level(150, nil, "Rendah")):toEqual("jauh")
			expect(View.level(150, nil, "Tinggi")):toEqual("dekat")
			expect(View.level(150, nil, nil)):toEqual(View.level(150, nil, "Sedang"))
		end)

		t:it("does not flicker for somebody who stands on the line", function()
			local now, changes = "sedang", 0
			for i = 1, 40 do
				local new = View.level(170 + (i % 2 == 0 and 4 or -4), now, "Sedang")
				changes += new ~= now and 1 or 0
				now = new
			end
			expect(changes <= 1):toEqual(true)
		end)

		t:it("keeps the light version light and as big as the market", function()
			local far = serde.decode("json", fs.readFile("assets/pasar_jauh/boxes.json")).stats.pasar_jauh
			expect(far.tris < 600):toEqual(true)
			expect(math.abs(far.size_xyz[1] - 130) < 2):toEqual(true)
			local shops = 0
			for _, s in serde.decode("json", fs.readFile("assets/ruko_samping/boxes.json")).stats do
				shops += s.tris
			end
			expect(far.tris * 20 < shops):toEqual(true)
		end)
	end)
end
