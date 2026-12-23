--!nocheck
-- Regressions from the village tidy (2026-12-23), pinned on the source because both live in engine wiring:
-- BUG-049 the greybox road overlay on the designer map, BUG-050 the gamepad frame shown to touch players.

local fs = require("@lune/fs")

return function(t, _Env)
	local expect = t.expect

	t:describe("Village tidy regressions", function()
		t:it("BUG-049: the shipping look stops before the greybox ground on a designer map", function()
			local source = fs.readFile("src/server/World/ShippingLookR7.luau")
			local run = source:match("local function run%(%)(.-)\nend")
			expect(type(run)):toBe("string")
			local guard = run:find("if Map.isDesignerWorld() then%s+return")
				or run:find("Map.isDesignerWorld()", 1, true)
			local ground = run:find("applyGround()", 1, true)
			expect(guard ~= nil and ground ~= nil and guard < ground):toBe(true)
		end)

		t:it("BUG-050: only a gamepad player gets a selected object", function()
			local source = fs.readFile("src/client/UI/NavBridge.luau")
			local body = source:match("local function setSelected(.-)\nend")
			expect(type(body)):toBe("string")
			expect(body:find("not usesGamepad()", 1, true) ~= nil):toBe(true)
			local _, writes = source:gsub("GuiService%.SelectedObject = ", "")
			expect(writes):toBe(1)
		end)
	end)
end
