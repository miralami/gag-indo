--!nocheck
-- Clothes (Config/Cosmetics, shared/Pakaian): every thing for sale has a place on the body, a look, a picture and words.

return function(t, Env)
	local expect = t.expect

	t:describe("Pakaian", function()
		local env, Cosmetics, Pakaian, Strings, IconMap
		t:beforeEach(function()
			env = Env.new()
			Cosmetics = env:require("shared/Config/Cosmetics")
			Pakaian = env:require("shared/Pakaian")
			Strings = env:require("shared/Strings")
			IconMap = env:require("shared/IconMap")
		end)

		t:it("can show everything it sells, and has an icon, a name, a remark and a slot for it", function()
			for _, itemId in Cosmetics.order do
				local item = Cosmetics.list[itemId]
				expect(table.find(Cosmetics.slots, item.slot) ~= nil):toBe(true)
				expect(item.template ~= nil or Pakaian.exists(itemId)):toBe(true)
				expect(IconMap.hud[Cosmetics.icon(itemId)] ~= nil):toBe(true)
				expect(Strings.raw["cosmetic_" .. itemId] ~= nil):toBe(true)
				expect(Strings.raw["cosmetic_note_" .. itemId] ~= nil):toBe(true)
			end
			for _, slot in Cosmetics.slots do
				expect(Strings.raw["tas_slot_" .. slot] ~= nil):toBe(true)
			end
		end)

		t:it("keeps only known things in their own slot", function()
			local bare = { kepala = "", muka = "", badan = "", pinggang = "" }
			for _, odd in { {}, 7, "peci", { kepala = 3 }, { kepala = "batik" }, { muka = "gone", saku = "peci" } } do
				expect(Cosmetics.worn(odd)):toEqual(bare)
			end
			expect(Cosmetics.worn(nil)):toEqual(bare)
			expect(Cosmetics.worn({ kepala = "peci", badan = "jas" }).badan):toBe("jas")
		end)
	end)
end
