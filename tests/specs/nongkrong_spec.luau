--!nocheck
-- The lobby: its cinema always has something to show, players arrive where they should, and its seats are well formed.

return function(t, Env)
	local expect = t.expect

	t:describe("Nongkrong", function()
		local Nongkrong, Duduk, seats
		t:beforeEach(function()
			local env = Env.new()
			Nongkrong = env:require("shared/Nongkrong")
			Duduk = env:require("shared/Duduk")
			seats = env:require("shared/LobbySeats")
		end)

		t:it("sends a player to the lobby once a visit, after the tutorial", function()
			Nongkrong.ARRIVE = "tutorial"
			expect(Nongkrong.arrives("", true)):toBe(true)
			expect(Nongkrong.arrives("", false)):toBe(false)
			expect(Nongkrong.arrives("plant", true)):toBe(false)
			expect(Nongkrong.arrives(nil, true)):toBe(false) -- the save is not read yet
		end)

		t:it("can take everybody or nobody", function()
			Nongkrong.ARRIVE = "all"
			expect(Nongkrong.arrives("plant", true)):toBe(true)
			Nongkrong.ARRIVE = "off"
			expect(Nongkrong.arrives("", true)):toBe(false)
			Nongkrong.ARRIVE, Nongkrong.ENABLED = "all", false
			expect(Nongkrong.arrives("", true)):toBe(false)
		end)

		t:it("skips news about nobody and comes round to every other slide", function()
			local seen, index, text = {}, 0, nil
			for _ = 1, #Nongkrong.SLIDES do
				index, text = Nongkrong.after(index, {})
				expect(string.find(text, "[{}]") == nil):toBe(true)
				seen[index] = true
			end
			local count = 0
			for i, slide in Nongkrong.SLIDES do
				local needs = string.find(slide.line, "{") ~= nil
				expect(seen[i] == nil):toBe(needs)
				count += if needs then 0 else 1
			end
			expect(count >= 4):toBe(true)
		end)

		t:it("fills in names, whatever characters they hold", function()
			local text = Nongkrong.fill({ line = "{kena} kena razia" }, { kena = "100%_Budi" })
			expect(text):toBe("100%_Budi kena razia")
		end)

		t:it("has real colours", function()
			for _, slide in Nongkrong.SLIDES do
				expect(string.match(slide.back, "^%x%x%x%x%x%x$") ~= nil):toBe(true)
			end
		end)

		t:it("gives every sitting place of the lobby to the seats", function()
			local count = 0
			for name, spots in seats do
				expect(Duduk.SPOTS[name] == spots):toBe(true)
				count += #spots
			end
			expect(count > 30):toBe(true)
		end)
	end)
end
