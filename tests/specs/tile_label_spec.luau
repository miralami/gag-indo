--!nocheck
-- TileLabel: one tile speaks in full, the rest stay short, so labels do not run together (BUG-052).
-- Also guards BUG-051: no smeared TextStroke outlines anywhere in the game.

local fs = require("@lune/fs")

return function(t, Env)
	local expect = t.expect

	t:describe("TileLabel", function()
		local TileLabel
		t:beforeEach(function()
			TileLabel = Env.new():require("shared/TileLabel")
		end)

		local function kind(state, near, mine)
			return TileLabel.kind({ state = state, crop = "padi", near = near, mine = mine ~= false })
		end

		t:it("names the crop only at the nearest tile", function()
			expect(kind("growing", true)):toBe("cropTime")
			expect(kind("growing", false)):toBe("time")
			expect(kind("ready", true)):toBe("ready")
			expect(kind("ready", false)):toBe("readyShort")
		end)

		t:it("shows a price only at the nearest tile of your own plot", function()
			expect(kind("buy", true)):toBe("price")
			expect(kind("buy", false)):toBe("none")
			expect(kind("buy", true, false)):toBe("none")
			expect(kind("empty", true)):toBe("none")
			expect(TileLabel.kind({ state = "growing", near = true, mine = true })):toBe("none")
		end)

		t:it("picks one tile within reach, or none", function()
			expect(TileLabel.nearest({ a = 7, b = 3, c = 5 })):toBe("b")
			expect(TileLabel.nearest({ a = 40 })):toBeNil()
			expect(TileLabel.nearest({})):toBeNil()
		end)
	end)

	t:describe("Crisp text", function()
		t:it("never uses TextStroke, which smears small text", function()
			local offenders = {}
			local function scan(dir)
				for _, name in fs.readDir(dir) do
					local path = dir .. "/" .. name
					if fs.isDir(path) then
						scan(path)
					elseif
						string.match(name, "%.luau$")
						and string.find(fs.readFile(path), "TextStrokeTransparency%s*=%s*0")
					then
						table.insert(offenders, path)
					end
				end
			end
			scan("src")
			expect(table.concat(offenders, ", ")):toBe("")
		end)
	end)
end
