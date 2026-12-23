--!nocheck
-- Fixed terms of the game text (docs/v2/plan/PEDOMAN_SUARA.md): one word per thing, in both languages.

return function(t, Env)
	local expect = t.expect

	-- Lua patterns on lower-case text, and what to write instead.
	local BANNED = {
		id = {
			{ "restock", "restok" },
			{ "debt collector", "penagih utang" },
			{ "kolektor", "penagih" },
			{ "hutang", "utang" },
			{ "ladang", "kebun" },
			{ "lahan", "kebun" },
			{ "terrain", "medan" },
			{ "cooldown", "belum bisa dipakai" },
			{ "bu siti", "Bu Tini" },
			{ "pos polisi", "Polsek" },
			{ "%f[%a]anda%f[%A]", "kamu" },
		},
		en = {
			{ "neighbour", "neighbor" },
			{ "reputation", "Nama Baik" },
			{ "bu siti", "Bu Tini" },
			{ "padi", "rice" },
		},
	}

	t:describe("Strings voice", function()
		local Strings
		t:beforeEach(function()
			Strings = Env.new():require("shared/Strings")
		end)

		t:it("uses the fixed term for each thing", function()
			local wrong = {}
			for key, entry in Strings.raw do
				for lang, rules in BANNED do
					for _, rule in rules do
						if string.find(string.lower(entry[lang]), rule[1]) then
							table.insert(wrong, `{key}.{lang}: write "{rule[2]}"`)
						end
					end
				end
			end
			table.sort(wrong)
			expect(table.concat(wrong, "; ")):toBe("")
		end)

		t:it("has at least five lines for the warung and for Pak RT, all in the table", function()
			for prefix, first in { warung_rumor = 1, n_gossip = 2 } do
				local n = if first == 2 and Strings.raw[prefix] then 1 else 0
				while Strings.raw[`{prefix}_{first}`] do
					n += 1
					first += 1
				end
				expect(n >= 5):toBe(true)
			end
		end)
	end)
end
