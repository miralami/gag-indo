--!nocheck
-- Every template that takes arguments must survive string.format: Strings.get falls back to the raw
-- template on a format error, so a stray "%" showed "Rp %s (75%)" on the raid envelope button
-- (found in Studio, T3 2026-12-10). A literal percent sign is written "%%".

return function(t, Env)
	local expect = t.expect

	t:describe("Strings format templates", function()
		t:it("formats every id and en template that has placeholders", function()
			local env = Env.new()
			local Strings = env:require("shared/Strings")
			local broken = {}
			for key, entry in Strings.raw do
				if type(entry) == "table" then
					for _, lang in { "id", "en" } do
						local template = entry[lang]
						if type(template) == "string" then
							local clean = string.gsub(template, "%%%%", "")
							local _, count = string.gsub(clean, "%%[-0-9.]*[sdifxq]", "")
							if count > 0 then
								local args = table.create(count, "1")
								local ok = pcall(string.format, template, table.unpack(args))
								if not ok then
									table.insert(broken, key .. "." .. lang)
								end
							end
						end
					end
				end
			end
			table.sort(broken)
			expect(table.concat(broken, ", ")):toBe("")
		end)
	end)
end
