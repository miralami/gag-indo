--!nocheck
-- IconMap spec: shared icon slots for crops, currency, tiers and phone apps.

return function(t, Env)
	local expect = t.expect
	local env, IconMap

	t:describe("IconMap", function()
		t:beforeEach(function()
			env = Env.new()
			IconMap = env:require("shared/IconMap")
		end)

		t:it("maps every crop to a slot with a fallback and an uploaded v1 id", function()
			local crops = { "padi", "singkong", "jagung", "bawang", "cabai", "tembakau", "kopi", "tebu", "kakao", "cengkeh", "durian", "sawit" }
			for _, cropId in crops do
				local entry = IconMap.crops[cropId]
				expect(entry ~= nil):toBe(true)
				expect(type(entry.id) == "number" and entry.id > 0):toBe(true)
				expect(entry.slot):toBe("crop_" .. cropId)
				expect(type(entry.fallback) == "string" and #entry.fallback > 0):toBe(true)
				expect(IconMap.cropSlot(cropId)):toBe(entry.slot)
			end
		end)

		t:it("maps currency, tiers and phone apps to slots with uploaded v1 ids", function()
			expect(IconMap.currency.cash.id > 0):toBe(true)
			expect(IconMap.currencySlot("cash")):toBe("cash")
			expect(IconMap.currency.rupiah.slot):toBe("currency_rupiah")

			for _, tier in { "biasa", "bagus", "super", "langka", "sultan" } do
				expect(IconMap.tiers[tier].id > 0):toBe(true)
				expect(IconMap.tierSlot(tier)):toBe("tier_" .. tier)
			end

			local apps = {
				phone = "phone",
				kebun = "garden",
				pinjol = "debt",
				tugas = "quest",
				cheat = "cheat",
				dekor = "hat",
				shop = "shop",
				board = "trophy",
			}
			for appId, slot in apps do
				expect(IconMap.phoneApps[appId].id > 0):toBe(true)
				expect(IconMap.phoneApps[appId].slot):toBe(slot)
				expect(IconMap.phoneAppSlot(appId)):toBe(slot)
			end
		end)

		t:it("applies shipped ids and fallbacks into a visuals icon table", function()
			local visuals = {
				icons = {
					crop_padi = { id = 12345, text = "*", token = "padi" },
					cash = { id = 0, text = "Rp", token = "kunyit" },
				},
			}
			IconMap.apply(visuals)
			expect(visuals.icons.crop_padi.id):toBe(IconMap.crops.padi.id)
			expect(type(visuals.icons.crop_padi.text) == "string"):toBe(true)
			expect(visuals.icons.cash.text):toBe("Rp")
			expect(visuals.icons.tier_sultan.id):toBe(IconMap.tiers.sultan.id)
			expect(visuals.icons.phone.slot == nil):toBe(true) -- stored under slot key in icons table
			expect(visuals.icons.phone.id):toBe(IconMap.phoneApps.phone.id)
			expect(visuals.icons.phone.text):toBe("HP")
		end)

		t:it("candidate ids cover every IconMap slot and stay off by default", function()
			local slots = {}
			for _, entry in IconMap.crops do slots[#slots + 1] = entry.slot end
			for _, entry in IconMap.currency do slots[#slots + 1] = entry.slot end
			for _, entry in IconMap.tiers do slots[#slots + 1] = entry.slot end
			for _, entry in IconMap.phoneApps do slots[#slots + 1] = entry.slot end
			expect(#slots):toBe(27)
			for _, slot in slots do
				local id = IconMap.candidateIds[slot]
				expect(type(id) == "number" and id > 0):toBe(true)
			end
			expect(IconMap.usingCandidates()):toBe(false)
		end)

		t:it("turning the r3 candidates off restores the shipped v1 ids, not blanks", function()
			local visuals = { icons = {} }
			IconMap.apply(visuals)
			IconMap.applyCandidates(visuals, true)
			expect(visuals.icons.crop_padi.id):toBe(IconMap.candidateIds.crop_padi)
			IconMap.applyCandidates(visuals, false)
			expect(visuals.icons.crop_padi.id):toBe(IconMap.crops.padi.id)
			expect(visuals.icons.crop_padi.id > 0):toBe(true)
		end)

		t:it("applyCandidates swaps all slots on and restores the shipped ids off", function()
			local visuals = { icons = {} }
			IconMap.apply(visuals)
			IconMap.applyCandidates(visuals, true)
			expect(IconMap.usingCandidates()):toBe(true)
			local changed = 0
			for slot, id in IconMap.candidateIds do
				expect(visuals.icons[slot].id):toBe(id)
				expect(type(visuals.icons[slot].text) == "string"):toBe(true) -- letter kept
				changed += 1
			end
			expect(changed):toBe(27)
			IconMap.applyCandidates(visuals, false)
			expect(IconMap.usingCandidates()):toBe(false)
			for slot in IconMap.candidateIds do
				expect(visuals.icons[slot].id):toBe(IconMap.shippedId(slot))
			end
		end)

		t:it("gives the HUD chips and the Lapor tab drawn icons that apply() installs", function()
			local visuals = { icons = {} }
			IconMap.apply(visuals)
			for _, slot in { "sack", "sus", "reputation", "report" } do
				local entry = IconMap.hud[slot]
				expect(entry):toBeTruthy()
				expect(entry.id > 0):toBe(true)
				expect(visuals.icons[slot].id):toBe(entry.id)
				expect(IconMap.shippedId(slot)):toBe(entry.id)
			end
		end)
	end)
end
