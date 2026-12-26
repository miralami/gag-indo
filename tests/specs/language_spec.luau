--!nocheck
-- BUG-043: the ID/EN switch changed only the HUD and phone.

local fs = require("@lune/fs")

return function(t, Env)
	local expect = t.expect

	t:describe("Phone rail", function()
		t:it("shrinks the five tabs to fit a phone, so they stay off the balance (BUG-044)", function()
			local Visuals = Env.new():require("shared/Config/Visuals")
			local size, gap, words = Visuals.fitRail(266, 5, 4, 54)
			expect(5 * (size + 4) + 4 * gap <= 266):toBe(true)
			expect(size >= 44 and words):toBe(true)
			expect((Visuals.fitRail(600, 5, 12, 64))):toBe(64)
		end)

		t:it("fits every height a window can have, also the owner's short one (BUG-063)", function()
			local Visuals = Env.new():require("shared/Config/Visuals")
			for height = 130, 700 do
				for _, gap in { 4, 12 } do
					local size, between, words = Visuals.fitRail(height, 5, gap, 60)
					expect(5 * (size + 4) + 4 * between <= height):toBe(true)
					expect(words):toBe(size >= 44) -- no word on a tab too small to hold it
				end
			end
		end)
	end)

	t:describe("Language", function()
		t:it("re-applies bound text after a switch (BUG-043)", function()
			local Language = Env.new():require("client/Language")
			local seen = {}
			Language.bind(function()
				table.insert(seen, Language.current())
			end)
			Language.set("en")
			Language.set("fr")
			expect(table.concat(seen, ",")):toBe("id,en,id")
		end)

		t:it("is what every screen reads, not the language it was mounted with (BUG-043)", function()
			for _, path in
				{
					"UI/Tiles",
					"UI/Minigame",
					"UI/RaidOverlay",
					"UI/Evidence",
					"UI/Leaderboard",
					"UI/Admin",
					"Chat/Tags",
					"Feel/ActionFeel",
				}
			do
				local source = fs.readFile("src/client/" .. path .. ".luau")
				expect(source:find("Strings.get(lang,", 1, true)):toBeNil()
				expect(source:find("Language.current()", 1, true)):toBeTruthy()
			end
		end)
	end)
end
