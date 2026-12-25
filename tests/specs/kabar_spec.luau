-- Kabar: every notice named in the urgency list exists, sits in one level only, and has an icon that can be drawn.
return function(t, Env)
	local expect = t.expect

	t:describe("Kabar", function()
		t:it("knows only real notices, levels and icons", function()
			local env = Env.new()
			local Config = env:require("shared/Config/Kabar")
			local Strings = env:require("shared/Strings")
			local IconMap = env:require("shared/IconMap")
			local icons = env:require("shared/Config/Visuals").icons
			IconMap.apply({ icons = icons })
			local function drawn(name: string): boolean
				return icons[name] ~= nil and icons[name].id > 0
			end
			local wrong = {}
			for key, level in Config.levelOf do
				if Strings.get("id", key) == key or Config.order[level] == nil or Config.seconds[level] == nil then
					table.insert(wrong, key)
				end
				if not drawn(Config.icon(key)) then
					table.insert(wrong, "icon " .. Config.icon(key))
				end
			end
			for key, icon in Config.iconOf do
				if Strings.get("id", key) == key or not drawn(icon) then
					table.insert(wrong, "icon of " .. key .. " = " .. icon)
				end
			end
			table.sort(wrong)
			expect(table.concat(wrong, ", ")):toBe("")
		end)

		t:it("puts danger first and calls an unknown notice plain news", function()
			local Config = Env.new():require("shared/Config/Kabar")
			expect(Config.level("n_patroli_caught")):toBe("bahaya")
			expect(Config.level("something_else")):toBe("kabar")
			expect(Config.order.bahaya < Config.order.penting):toBe(true)
		end)
	end)
end
