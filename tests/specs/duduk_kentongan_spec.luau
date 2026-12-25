--!nocheck
-- Seats and the kentongan: every place is well formed, nobody sits inside somebody else, and a knock is one short cut.

return function(t, Env)
	local expect = t.expect

	t:describe("Duduk", function()
		local Duduk
		t:beforeEach(function()
			Duduk = Env.new():require("shared/Duduk")
		end)

		t:it("has full places above the ground", function()
			for name, spots in Duduk.SPOTS do
				expect(#spots > 0):toBe(true)
				for _, spot in spots do
					expect(#spot.at):toBe(3)
					if name == "ayunan_papan" then
						expect(spot.at[2] < -5):toBe(true) -- it hangs from its beam
						continue
					end
					expect(spot.at[2] > 0.1 and spot.at[2] < 5):toBe(true) -- the lowest is a mat on the ground
					expect(type(spot.yaw)):toBe("number")
				end
			end
		end)

		t:it("keeps neighbours apart", function()
			for name, spots in Duduk.SPOTS do
				for i = 1, #spots do
					for j = i + 1, #spots do
						local a, b = spots[i].at, spots[j].at
						if math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2) < 1.8 then
							error(`{name}: seats {i} and {j} overlap`)
						end
					end
				end
			end
		end)

		t:it("leaves the villagers' places in the saung free", function()
			-- tools/studio/village_plan_d.luau, people with sit = true, in the saung's own frame
			for _, spot in Duduk.SPOTS.saung do
				for _, villager in { { -1.6, 0 }, { 0, 2.6 } } do
					local away = math.sqrt((spot.at[1] - villager[1]) ^ 2 + (spot.at[3] - villager[2]) ^ 2)
					expect(away >= 2.4):toBe(true)
				end
			end
		end)
	end)

	t:describe("Kentongan", function()
		local Kentongan, Audio
		t:beforeEach(function()
			local env = Env.new()
			Kentongan = env:require("shared/Kentongan")
			Audio = env:require("shared/Config/Audio")
		end)

		t:it("uses a sound that exists, and only one short piece of it per hit", function()
			expect(Audio.exists(Kentongan.SOUND)):toBe(true)
			for count = 0, 9 do
				local from, to = Kentongan.knock(count)
				expect(from >= 0 and to <= 24):toBe(true)
				expect(to - from > 0.2 and to - from < 0.5):toBe(true)
			end
		end)

		t:it("does not repeat the same knock twice in a row", function()
			for count = 0, 9 do
				expect(Kentongan.knock(count) ~= Kentongan.knock(count + 1)):toBe(true)
			end
		end)
	end)
end
