--!nocheck
-- The top strip (shared/HudLayout): short money that never says more than there is, and what goes first when a phone is narrow. And
-- the rule of one design system (D44): one close button, no window that forgets Roblox's own buttons.

local fs = require("@lune/fs")

return function(t, Env)
	local expect = t.expect

	t:describe("HudLayout", function()
		local Layout
		t:beforeEach(function()
			Layout = Env.new():require("shared/HudLayout")
		end)

		t:it("shortens only from a million, and rounds down", function()
			expect(Layout.short(999999, "id")):toBeNil()
			expect(Layout.short(1000000, "id")):toBe("1,00 jt")
			expect(Layout.short(1239999, "en")):toBe("1.23M")
			expect(Layout.short(45690000, "id")):toBe("45,6 jt")
			expect(Layout.short(999999999, "en")):toBe("999M")
			expect(Layout.short(2500000000, "id")):toBe("2,50 M")
			expect(Layout.short(0 / 0, "id")):toBeNil()
			expect(Layout.short(math.huge, "id")):toBeNil()
		end)

		t:it("drops the least important first, and never the money or the buttons", function()
			local strip = { { width = 140 }, { width = 84 }, { width = 84, drop = 2 }, { width = 94 }, { width = 74 } }
			expect(Layout.fit(strip, 8, 560)):toEqual({ true, true, true, true, true })
			expect(Layout.fit(strip, 8, 450)):toEqual({ true, true, false, true, true })
			expect(Layout.fit(strip, 8, 10)):toEqual({ true, true, false, true, true })
			expect(Layout.fit({}, 8, 10)):toEqual({})
		end)
	end)

	t:describe("one design system", function()
		local function sources()
			local out = {}
			for _, name in fs.readDir("src/client/UI") do
				out[name] = fs.readFile("src/client/UI/" .. name)
			end
			return out
		end

		t:it("closes every window with Kit.closeButton", function()
			for name, source in sources() do
				if name ~= "Kit.luau" and name ~= "Admin.luau" then
					expect(string.find(source, 'Name = "Close"', 1, true)):toBeNil()
					expect(string.find(source, 'Text = "X"', 1, true)):toBeNil()
				end
			end
		end)

		t:it("keeps every screen that ignores the inset clear of Roblox's buttons by measuring them", function()
			for name, source in sources() do
				if
					string.find(source, "IgnoreGuiInset = true", 1, true)
					and name ~= "Admin.luau"
					and name ~= "Kabar.luau"
				then
					expect(string.find(source, "GetGuiInset()", 1, true) ~= nil):toBe(true)
				end
			end
			expect(string.find(sources()["Topbar.luau"], "TopbarSafeInsets", 1, true) ~= nil):toBe(true)
			expect(string.find(sources()["Hud.luau"], "CoreUISafeInsets", 1, true) ~= nil):toBe(true)
		end)
	end)
end
