--!nocheck
-- Tani (Config/Tani): planting without a game, and "Cabut!", the pull that harvests. The server half through FarmService is
-- in farm_failure_spec, "Cabut".
return function(t, Env)
	local expect = t.expect

	t:describe("Tani rules", function()
		local env, Tani, Game
		t:beforeEach(function()
			env = Env.new()
			Tani = env:require("shared/Config/Tani")
			Game = env:require("shared/Config/Game")
		end)

		t:it("counts only a hand that lets go while the plant stands still", function()
			expect(Tani.nilai(0.1, 0.6)):toBe(0)
			expect(Tani.nilai(0.59, 0.6)):toBe(0)
			expect(Tani.nilai(0.6, 0.6)):toBe(1)
			expect(Tani.nilai(0.6 + Tani.cabut.pas, 0.6)):toBe(1)
			expect(Tani.nilai(1.1, 0.6)):toBe(0)
			expect(Tani.nilai(math.huge, 0.6)):toBe(0) -- held on
		end)

		t:it("believes every honest perfect pull, and none that is too fast or too late", function()
			local cabut = Tani.cabut
			for _, still in cabut.tarik do
				expect(Tani.percaya(1, still)):toBe(1)
				expect(Tani.percaya(1, still + cabut.pas)):toBe(1)
			end
			expect(Tani.percaya(1, 0.05)):toBe(0)
			expect(Tani.percaya(1, 20)):toBe(0)
			expect(Tani.percaya(99, 0.8)):toBe(1)
			expect(Tani.percaya(-5, 0.8)):toBe(0)
			for _, bad in { "1", {}, 0 / 0 } do
				expect(Tani.percaya(bad, 0.8)):toBe(0)
			end
		end)

		t:it("gives a miss exactly what Auto gives, and a perfect pull the whole lift", function()
			local Rarity = env:require("server/Farm/RarityService")
			local function always()
				return 0
			end
			local miss = Tani.mutuPanen(0, Game.autoQuality, Game.handLiftFull)
			local full = Tani.mutuPanen(1, Game.autoQuality, Game.handLiftFull)
			expect(miss):toBe(Game.autoQuality)
			expect(Rarity.lift("langka", miss, always)):toBe("langka")
			expect(Rarity.lift("langka", full, always)):toBe("sultan")
			expect(math.abs(full - Game.handLiftFull) < 1e-9):toBe(true)
		end)

		t:it("shakes harder towards the end and then stands still", function()
			local function widest(from, to)
				local most = 0
				for i = 0, 200 do
					most = math.max(most, math.abs(Tani.goyang(from + (to - from) * i / 200, 0.7)))
				end
				return most
			end
			expect(widest(0.45, 0.69) > widest(0, 0.2)):toBe(true)
			expect(widest(0, 0.69) <= 1):toBe(true)
			expect(widest(0.7, 1.1)):toBe(0)
		end)

		t:it("bends the body only while it works", function()
			local TaniFeel = env:require("client/Feel/TaniFeel")
			for _, action in { "plant", "harvest" } do
				local ends = if action == "plant" then TaniFeel.PLANT_SECONDS else 1
				local bend, reach = TaniFeel.pose(action, 0.3, 0.6, ends)
				expect(bend > 0.5 and reach > 0.5):toBe(true)
				expect((TaniFeel.pose(action, 5, 0.6, ends))):toBe(0)
			end
		end)

		t:it("has its words in both languages and its sound", function()
			local Strings = env:require("shared/Strings")
			local Audio = env:require("shared/Config/Audio")
			for _, key in { "prompt_cabut", "cabut_now", "n_tier_up" } do
				expect(Strings.raw[key] ~= nil):toBe(true)
			end
			expect(Audio.exists(Tani.cabut.bunyi)):toBe(true)
			local said = Strings.get("id", "n_tier_up", "@crop_padi", "@tier_langka", "@tier_sultan", "sultan")
			expect(string.find(said, "Langka jadi Sultan!", 1, true) ~= nil):toBe(true)
		end)
	end)
end
