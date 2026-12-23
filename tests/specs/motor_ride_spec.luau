--!nocheck
-- MotorRide: the rideable motorbike's arithmetic, and that the feature ships switched off.

return function(t, Env)
	local expect = t.expect

	t:describe("MotorRide", function()
		local MotorRide, Config, drive, balance
		t:beforeEach(function()
			local env = Env.new()
			MotorRide = env:require("shared/MotorRide")
			Config = env:require("shared/Config/Motor")
			drive = Config.kinds.motor_bebek.drive
			balance = Config.kinds.motor_bebek.balance
		end)

		local function run(speed, throttle, seconds)
			for _ = 1, math.floor(seconds * 60 + 0.5) do
				speed = MotorRide.speed(speed, throttle, 1 / 60, drive)
			end
			return speed
		end

		t:it("ships on (D26), and with the switch off the Studio preview never counts in a published server", function()
			expect(Config.enabled):toBe(true)
			expect(MotorRide.allowed(Config.enabled, false, nil)):toBe(true)
			expect(MotorRide.allowed(false, true, nil)):toBe(false)
			expect(MotorRide.allowed(false, true, true)):toBe(true)
			expect(MotorRide.allowed(false, false, true)):toBe(false)
			expect(MotorRide.allowed(false, true, "true")):toBe(false)
			expect(MotorRide.allowed(true, false, nil)):toBe(true)
		end)

		t:it("speeds up to the limit and no further, slower in reverse", function()
			expect(run(0, 1, 1)):toBeNear(drive.acceleration, 1e-6)
			expect(run(0, 1, 10)):toBeNear(drive.maxSpeed, 1e-9)
			expect(run(0, 5, 10)):toBeNear(drive.maxSpeed, 1e-9)
			expect(run(0, -1, 10)):toBeNear(-drive.reverseSpeed, 1e-9)
		end)

		t:it("rolls out without throttle and brakes to a stop before it reverses", function()
			expect(run(20, 0, 10)):toBe(0)
			expect(run(20, 0, 0.5) > run(20, -1, 0.3)):toBe(true)
			expect(MotorRide.speed(0.1, -1, 1 / 60, drive)):toBe(0)
		end)

		t:it("does not turn standing still, turns right for steer +1 and mirrors in reverse", function()
			expect(math.abs(MotorRide.turn(0, 1, 1 / 60, drive))):toBe(0)
			expect(MotorRide.turn(15, 1, 1 / 60, drive) < 0):toBe(true)
			expect(MotorRide.turn(15, -1, 1 / 60, drive) > 0):toBe(true)
			expect(MotorRide.turn(-8, 1, 1 / 60, drive) > 0):toBe(true)
		end)

		t:it("turns less sharply at top speed", function()
			local slow = math.abs(MotorRide.turn(drive.turnFullAt, 1, 1, drive))
			local fast = math.abs(MotorRide.turn(drive.maxSpeed, 1, 1, drive))
			expect(fast):toBeNear(slow * drive.turnAtMax, 1e-6)
		end)

		t:it("loses its speed against a wall but not to small differences", function()
			expect(MotorRide.afterCollision(40, 0)):toBe(0)
			expect(MotorRide.afterCollision(40, 12)):toBe(12)
			expect(MotorRide.afterCollision(40, -5)):toBe(0)
			expect(MotorRide.afterCollision(40, 38)):toBe(40)
		end)

		t:it("leans into the corner, further when faster, upright when straight or standing", function()
			local function lean(speed, steer)
				return MotorRide.lean(speed, MotorRide.turn(speed, steer, 1 / 60, drive) * 60, balance)
			end
			expect(math.abs(lean(0, 1))):toBeNear(0, 1e-9)
			expect(math.abs(lean(drive.maxSpeed, 0))):toBeNear(0, 1e-9)
			expect(lean(20, 1) > 0):toBe(true)
			expect(lean(20, -1)):toBeNear(-lean(20, 1), 1e-9)
			expect(lean(drive.maxSpeed, 1) > lean(12, 1)):toBe(true)
			expect(lean(drive.maxSpeed, 1) > math.rad(25)):toBe(true) -- enough to see
			expect(MotorRide.lean(500, -5, balance)):toBeNear(math.rad(balance.maxLean), 1e-9)
		end)

		t:it("dips the nose under braking and lifts it under throttle, within limits", function()
			expect(MotorRide.dive(-drive.braking, balance) > 0):toBe(true)
			expect(MotorRide.dive(drive.acceleration, balance) < 0):toBe(true)
			expect(MotorRide.dive(-1e6, balance)):toBeNear(math.rad(balance.maxDive), 1e-9)
		end)

		t:it("springs settle on the goal with a small overshoot, also at a low frame rate", function()
			for _, tuning in
				{ { balance.leanStiffness, balance.leanDamping }, { balance.diveStiffness, balance.diveDamping } }
			do
				for _, rate in { 240, 60, 10 } do
					local value, velocity, highest = 0, 0, 0
					for _ = 1, rate * 3 do
						value, velocity = MotorRide.spring(value, velocity, 1, tuning[1], tuning[2], 1 / rate)
						highest = math.max(highest, value)
					end
					expect(value):toBeNear(1, 1e-3)
					expect(highest < 1.25):toBe(true)
				end
			end
		end)

		t:it("keeps the collider off the road at full lean", function()
			for _, kind in Config.kinds do
				local angle, size = math.rad(kind.balance.maxLean), kind.body.size
				local lowest = kind.body.centreHeight * math.cos(angle)
					- size.Y / 2 * math.cos(angle)
					- size.X / 2 * math.sin(angle)
				expect(lowest > 0.2):toBe(true)
			end
		end)

		t:it("the engine climbs through every gear and drops back at each change", function()
			local engine = Config.kinds.motor_bebek.engine
			expect(MotorRide.enginePitch(0, engine)):toBeNear(engine.idle, 1e-9)
			expect(MotorRide.enginePitch(drive.maxSpeed, engine)):toBeNear(engine.high, 1e-9)
			expect(MotorRide.enginePitch(500, engine)):toBeNear(engine.high, 1e-9)
			expect(MotorRide.enginePitch(-5, engine)):toBeNear(MotorRide.enginePitch(5, engine), 1e-9)
			for gear = 1, #engine.gears - 1 do
				local change = engine.gears[gear]
				expect(MotorRide.enginePitch(change - 0.01, engine) > engine.high - 0.01):toBe(true)
				expect(MotorRide.enginePitch(change, engine)):toBeNear(engine.low, 1e-9)
			end
			expect(engine.gears[#engine.gears]):toBe(drive.maxSpeed)
		end)

		t:it("the becak is slower than the motorbike but faster than walking, and rolls out of the corner", function()
			local becak = Config.kinds.becak
			expect(becak.drive.maxSpeed > 16 and becak.drive.maxSpeed < drive.maxSpeed):toBe(true)
			local rate = MotorRide.turn(20, 1, 1 / 60, becak.drive) * 60
			local lean = MotorRide.lean(20, rate, becak.balance)
			expect(lean < 0):toBe(true)
			expect(math.abs(lean) <= math.rad(becak.balance.maxLean)):toBe(true)
		end)

		t:it("folds the stand while ridden and puts it back down after", function()
			local folded = 0
			for _ = 1, 10 do
				folded = MotorRide.fold(folded, true, 0.05, 0.35)
			end
			expect(folded):toBe(1)
			folded = MotorRide.fold(folded, false, 0.175, 0.35)
			expect(math.abs(folded - 0.5) < 1e-6):toBe(true)
			expect(MotorRide.fold(folded, false, 5, 0.35)):toBe(0)
			expect(MotorRide.fold(0, true, 0.1, 0)):toBe(1)
		end)

		t:it("shows the sack as baskets, biggest crop first, and never more than fit", function()
			local function names(produce)
				return table.concat(MotorRide.baskets(produce, 10, 6), ",")
			end
			expect(names(nil)):toBe("")
			expect(names({})):toBe("")
			expect(names({ a = { crop = "padi", count = 1 } })):toBe("padi")
			expect(names({ a = { crop = "padi", count = 8 }, b = { crop = "padi", count = 3 } })):toBe("padi,padi")
			expect(names({ a = { crop = "cabai", count = 5 }, b = { crop = "padi", count = 21 } })):toBe(
				"padi,padi,padi,cabai"
			)
			expect(#MotorRide.baskets({ a = { crop = "padi", count = 1e9 } }, 10, 6)):toBe(6)
		end)

		t:it("ignores damaged stacks instead of filling the becak", function()
			local bad =
				{ "x", { crop = "padi" }, { crop = "padi", count = 0 / 0 }, { crop = "padi", count = math.huge } }
			table.insert(bad, { crop = 5, count = 5 })
			table.insert(bad, { crop = "padi", count = -4 })
			expect(#MotorRide.baskets(bad, 10, 6)):toBe(0)
		end)

		t:it("keeps the feet on opposite sides of the pedal circle", function()
			for _, angle in { 0, 1, 2.5, 6 } do
				local up, ahead = MotorRide.pedal(angle, 1, 0.5)
				local otherUp, otherAhead = MotorRide.pedal(angle, -1, 0.5)
				expect(up):toBeNear(-otherUp, 1e-9)
				expect(ahead):toBeNear(-otherAhead, 1e-9)
				expect(math.sqrt(up * up + ahead * ahead)):toBeNear(0.5, 1e-9)
			end
			local _, ahead = MotorRide.pedal(0.1, 1, 0.5)
			expect(ahead > 0):toBe(true) -- a foot at the top moves forward
		end)

		t:it("lifts the nose uphill, within limits", function()
			expect(MotorRide.pitch(1, 0, 5) < 0):toBe(true)
			expect(MotorRide.pitch(0, 1, 5) > 0):toBe(true)
			expect(MotorRide.pitch(0, 0, 5)):toBeNear(0, 1e-9)
			expect(MotorRide.pitch(100, 0, 5)):toBeNear(-math.rad(35), 1e-9)
		end)
	end)
end
