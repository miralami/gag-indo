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

		t:it("lets each bed speak once: a ripe plant first, else the soonest", function()
			local said = TileLabel.speakers({
				a = { group = "1:1", state = "growing", readyAt = 50, order = 1 },
				b = { group = "1:1", state = "ready", order = 3 },
				c = { group = "1:1", state = "ready", order = 2 },
				d = { group = "1:2", state = "growing", readyAt = 90, order = 13 },
				e = { group = "1:2", state = "growing", readyAt = 40, order = 14 },
				f = { group = "1:3", state = "empty", order = 25 },
			})
			expect(said):toEqual({ c = 2, e = 0 })
		end)

		t:it("picks one tile within reach, or none", function()
			expect(TileLabel.nearest({ a = 5, b = 3, c = 4 })):toBe("b")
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
