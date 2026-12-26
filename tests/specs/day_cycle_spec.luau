--!nocheck
-- Day and night (D19): the clock starts in the morning, 16:00 has the season's own light, night stays readable, lamps come on in turn,
-- and rain is still heard at night.

return function(t, Env)
	local expect = t.expect
	local env, DayCycle, Seasons, LampPlan, AudioConfig

	local function at(clock) -- seconds since the server opened
		return ((clock - DayCycle.START_CLOCK) % 24) * 60
	end
	local function luminance(c)
		return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
	end

	t:describe("day cycle", function()
		t:beforeEach(function()
			env = Env.new()
			DayCycle = env:require("shared/World/DayCycle")
			Seasons = env:require("shared/Config/Seasons")
			LampPlan = env:require("shared/World/LampPlan")
			AudioConfig = env:require("shared/Config/Audio")
		end)

		t:it("gives a new server at least ten minutes before the lamps come on", function()
			local base = Seasons.skyFor("hujan", "cerah")
			for minute = 0, 10 do
				expect(DayCycle.presetFor(minute * 60, base, "Sedang").lampLevel):toBe(0)
			end
		end)

		t:it("stays at 16:00 while the cycle is off", function()
			DayCycle.ENABLED = false
			expect(DayCycle.clockAt(0)):toBe(16)
			expect(DayCycle.clockAt(5000)):toBe(16)
		end)

		t:it("is at 16:00 as bright as the season preset, with the lamps off", function()
			for _, musim in Seasons.musimOrder do
				local base = Seasons.skyFor(musim, "cerah")
				local preset = DayCycle.presetFor(at(16), base, "Sedang")
				expect(preset.clockTime):toBe(16)
				expect(preset.brightness):toBeNear(base.brightness, 1e-9)
				expect(math.abs(luminance(preset.outdoorAmbient) - luminance(base.outdoorAmbient)) < 0.03):toBe(true)
				expect(preset.exposureDelta):toBe(0)
				expect(preset.lampLevel):toBe(0)
			end
		end)

		-- D29 (owner, 2026-12-24): a warmer day, and a darker night that a torch helps with.
		t:it("warms the day and leaves the night out of it", function()
			local base = Seasons.skyFor("hujan", "cerah")
			local day = DayCycle.presetFor(at(16), base, "Sedang")
			expect(day.colorShiftTop.B):toBeLessThan(base.colorShiftTop.B)
			expect(day.contrast):toBeNear(base.contrast + 0.02, 1e-9)
			expect(day.saturation):toBeLessThan(base.saturation)
			local night = DayCycle.presetFor(at(21), base, "Sedang")
			expect(night.contrast):toBeNear(base.contrast, 1e-9)
			expect(night.exposureDelta):toBeNear(0.32, 1e-9)
		end)

		t:it("darkens the clouds at night and greys them in rain", function()
			local fair = Seasons.skyFor("hujan", "cerah")
			local noon = DayCycle.presetFor(at(13), fair, "Sedang").cloudColor
			local night = DayCycle.presetFor(at(21), fair, "Sedang").cloudColor
			local rainy = DayCycle.presetFor(at(21), Seasons.skyFor("hujan", "hujan"), "Sedang").cloudColor
			expect(luminance(night)):toBeLessThan(luminance(noon) * 0.5)
			expect(luminance(rainy)):toBeLessThan(luminance(night))
			expect(rainy.B - rainy.R):toBeLessThan(night.B - night.R)
		end)

		t:it("keeps the ground readable all night: more fill light and exposure than by day", function()
			local day = DayCycle.presetFor(at(13), Seasons.skyFor("hujan", "cerah"), "Sedang")
			for _, clock in { 19, 21, 23.5, 0.5, 2, 3.5 } do
				local night = DayCycle.presetFor(at(clock), Seasons.skyFor("hujan", "cerah"), "Sedang")
				expect(night.exposureDelta):toBeAtLeast(0.3)
				expect(luminance(night.outdoorAmbient)):toBeAtLeast(luminance(day.outdoorAmbient) * 0.8)
				expect(night.brightness):toBeLessThan(day.brightness)
			end
		end)

		t:it("never snaps: a quarter of a second changes no colour or number visibly", function()
			local base = Seasons.skyFor("pancaroba", "cerah")
			local before = DayCycle.presetFor(0, base, "Sedang")
			for elapsed = 0.25, DayCycle.DAY_SECONDS, 0.25 do
				local now = DayCycle.presetFor(elapsed, base, "Sedang")
				if
					math.abs(now.outdoorAmbient.R - before.outdoorAmbient.R) > 0.02
					or math.abs(now.atmosphereColor.R - before.atmosphereColor.R) > 0.02
					or math.abs(now.exposureDelta - before.exposureDelta) > 0.02
					or math.abs(now.brightness - before.brightness) > 0.05
				then
					error("jump at " .. elapsed)
				end
				before = now
			end
		end)

		t:it("does not change the season's own table", function()
			local base = Seasons.skyFor("hujan", "cerah")
			local copy = table.clone(base)
			DayCycle.presetFor(at(21), base, "Sedang")
			for key, value in copy do
				expect(base[key]):toBe(value)
			end
		end)
	end)

	t:describe("weather you can see", function()
		t:it("greys the air in fog and rain at any hour, and leaves a clear day its colours", function()
			local function spread(c)
				return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B)
			end
			for _, clock in { 8, 13, 16, 21 } do
				local clear = DayCycle.presetFor(at(clock), Seasons.skyFor("hujan", "cerah"), "Sedang")
				for _, cuaca in { "hujan", "badai", "kabut" } do
					local grey = DayCycle.presetFor(at(clock), Seasons.skyFor("hujan", cuaca), "Sedang")
					expect(spread(grey.atmosphereColor)):toBeLessThan(spread(clear.atmosphereColor))
				end
			end
		end)
	end)

	t:describe("lamp plan", function()
		t:it("has every street lamp, torch and hub on by maghrib, and windows only later", function()
			for x = -400, 400, 37 do
				for z = -300, 300, 41 do
					for _, kind in { "street", "torch", "hub" } do
						local level = LampPlan.threshold(kind, x, z)
						expect(level > 0 and level <= 0.5):toBe(true)
					end
					local window = LampPlan.threshold("window", x, z)
					expect(window > 0.5 and window < 1):toBe(true)
				end
			end
		end)

		t:it("keeps the lamps of the roofed market on by day", function()
			expect(LampPlan.threshold("hall", 36, 13)):toBe(0)
		end)

		t:it("lights a food stall before a street lamp as far away, and never a lantern that only glows", function()
			expect(LampPlan.weigh("stall", 60) < LampPlan.weigh("street", 40)):toBe(true)
			expect(LampPlan.weigh("street", 40)):toBe(40)
			expect(LampPlan.weigh("glow", 1)):toBe(math.huge)
		end)

		t:it("gives real light to the nearest lit lamps only", function()
			local chosen = LampPlan.nearest({ 50, 10, 30, 5 }, { true, true, true, false }, 2)
			expect(chosen[2]):toBe(true)
			expect(chosen[3]):toBe(true)
			expect(chosen[1]):toBeNil()
			expect(chosen[4]):toBeNil()
		end)
	end)

	t:describe("ambience by hour", function()
		t:it("plays crickets on a dry night, roosters at dawn, and rain at any hour", function()
			expect(AudioConfig.ambienceFor("cerah", "malam")):toBe("jangkrik")
			expect(AudioConfig.ambienceFor("kabut", "subuh")):toBe("ayam")
			expect(AudioConfig.ambienceFor("cerah", "sore")):toBe("ambience_cerah")
			expect(AudioConfig.ambienceFor("hujan", "malam")):toBe("ambience_hujan")
			expect(AudioConfig.ambienceFor("badai", "subuh")):toBe("ambience_badai")
			expect(AudioConfig.ambienceFor(nil, "sore")):toBeNil()
		end)
	end)
end
