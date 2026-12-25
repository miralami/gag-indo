--!nocheck
-- Tanah (Config/Tanah): tired ground and watering. The server half through FarmService is in farm_failure_spec, "Tanah".
return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Tanah rules", function()
		local env, Tanah
		t:beforeEach(function()
			env = Env.new()
			Tanah = env:require("shared/Config/Tanah")
		end)

		t:it("counts per ridge: 15 plants of a whole one, 5 where only one slot is owned", function()
			local data = {}
			for _ = 1, 5 do
				Tanah.catat(data, 5)
			end
			expect(Tanah.lelah(data, 4, 1)):toBe(true)
			expect(Tanah.lelah(data, 4, 3)):toBe(false)
			expect(Tanah.lelah(data, 1, 1)):toBe(false) -- the ridge beside it
			for _ = 1, 100 do
				Tanah.catat(data, 6)
			end
			expect(Tanah.panen(data, 5)):toBe(15) -- it does not run away
			Tanah.gemburkan(data, 4)
			expect(next(data.tanah)):toBeNil()
		end)

		t:it("keeps a new bed new until it is hoed, ridge by ridge", function()
			local data = { tanah = {} }
			Tanah.buka(data, 2)
			Tanah.catat(data, 13)
			for _, slot in { 13, 16, 19, 22 } do
				expect(Tanah.lelah(data, slot, 3)):toBe(true)
			end
			Tanah.gemburkan(data, 13)
			expect(Tanah.lelah(data, 14, 3)):toBe(false)
			expect(Tanah.lelah(data, 16, 3)):toBe(true)
		end)

		t:it("survives a damaged save", function()
			for _, tanah in { 5, "x", { b1 = 3 }, { b1 = { ["1"] = "x" } }, { b1 = { ["1"] = 0 / 0 } } } do
				local data = { tanah = tanah }
				expect(Tanah.lelah(data, 1, 3)):toBe(false)
				Tanah.catat(data, 1)
				expect(Tanah.panen(data, 1)):toBe(1)
			end
			for _, haus in { "x", 0 / 0, {} } do
				expect(Tanah.disiram(100, 40, haus)):toBe(100)
			end
		end)

		t:it("is off with either switch", function()
			local data = {}
			Tanah.buka(data, 1)
			Tanah.cangkul.enabled = false
			expect(Tanah.lelah(data, 1, 3)):toBe(false)
			expect(Tanah.kering("kemarau", "none")):toBe(true)
			Tanah.enabled = false
			expect(Tanah.kering("kemarau", "none")):toBe(false)
		end)

		t:it("is dry only in kemarau or an El Nino", function()
			expect(Tanah.kering("kemarau", "none")):toBe(true)
			expect(Tanah.kering("hujan", "elNino")):toBe(true)
			expect(Tanah.kering("hujan", "none")):toBe(false)
			expect(Tanah.kering("pancaroba", "laNina")):toBe(false)
		end)

		t:it("never adds to a season's penalty, and speeds up only what is left", function()
			expect(Tanah.tumbuh(0.75, false)):toBe(0.75)
			expect(Tanah.tumbuh(0.6, false)):toBe(0.6)
			expect(Tanah.tumbuh(0.6, true)):toBe(1)
			expect(Tanah.disiram(100, 0, 0.75)):toBe(75)
			expect(Tanah.disiram(100, 60, 0.75)):toBe(90)
			expect(Tanah.disiram(100, 500, 0.75)):toBe(100)
		end)

		t:it("makes Super and up rarer on tired ground, never impossible", function()
			local Rarity = env:require("server/Farm/RarityService")
			for _, tier in { "super", "langka", "sultan" } do
				local good, bad = Rarity.weight(tier, 1), Rarity.weight(tier, 1, Tanah.cangkul.langka)
				expect(bad > 0 and bad < good):toBe(true)
			end
			expect(Rarity.weight("biasa", 1, 0.5)):toBe(Rarity.weight("biasa", 1))
		end)
	end)

	t:describe("Tanah in the save (v13)", function()
		t:it("starts an old save on hoed ground and keeps its farm hands", function()
			local env = Env.new()
			env:mock("server/Packages/ProfileStore", {
				New = function()
					return {}
				end,
			})
			local PlayerData = env:require("server/Data/PlayerData")
			local Tanah = env:require("shared/Config/Tanah")
			local old = {
				version = 12,
				tilesOwned = 30,
				landOwned = 1,
				tiles = { t3 = { crop = "padi", plantedAt = 5, growSeconds = 9 } },
				worker = { hiredUntil = 7, tanamUntil = 8, angkutUntil = 9 },
			}
			PlayerData.migrate(old)
			expect(old.version):toBe(PlayerData.CURRENT_VERSION)
			for slot = 1, 336 do
				expect(Tanah.lelah(old, slot, 3)):toBe(false)
			end
			expect(old.tiles.t3.crop):toBe("padi")
			expect(old.worker.tanamUntil):toBe(8)
			expect(old.worker.bajakUntil):toBe(0)
			local kept = { version = 13, tanah = { b2 = { ["1"] = 4 } } }
			PlayerData.migrate(kept)
			expect(kept.tanah.b2["1"]):toBe(4)
		end)
	end)

	t:describe("Hoe and bucket in the hands", function()
		t:it("goes up and comes down within its own time", function()
			local env = Env.new()
			env.services.RunService = env.services.RunService or {}
			local TaniFeel = env:require("client/Feel/TaniFeel")
			for action, seconds in { hoe = TaniFeel.HOE_SECONDS, water = TaniFeel.WATER_SECONDS } do
				local _, high = TaniFeel.pose(action, seconds * 0.35, 0, seconds)
				local bend, low = TaniFeel.pose(action, seconds * TaniFeel.HIT, 0, seconds)
				expect(high > low):toBe(true)
				expect(bend > 0):toBe(true)
				expect((TaniFeel.pose(action, seconds, 0, seconds))):toBe(0)
			end
		end)
	end)
end
