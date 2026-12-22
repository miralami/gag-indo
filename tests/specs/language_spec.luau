--!nocheck
-- BUG-043: the ID/EN switch changed only the HUD and phone.

local fs = require("@lune/fs")

return function(t, Env)
	local expect = t.expect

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
