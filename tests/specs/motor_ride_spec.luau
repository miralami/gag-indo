--!nocheck
-- MotorRide: the rideable motorbike's arithmetic, and that the feature ships switched off.

return function(t, Env)
	local expect = t.expect

	t:describe("MotorRide", function()
		local MotorRide, Config, drive
		t:beforeEach(function()
			local env = Env.new()
			MotorRide = env:require("shared/MotorRide")
			Config = env:require("shared/Config/Motor")
			drive = Config.drive
		end)

		local function run(speed, throttle, seconds)
			for _ = 1, math.floor(seconds * 60 + 0.5) do
				speed = MotorRide.speed(speed, throttle, 1 / 60, drive)
			end
			return speed
		end

		t:it("ships off, and the Studio preview never counts in a published server", function()
			expect(Config.enabled):toBe(false)
			expect(MotorRide.allowed(Config.enabled, true, nil)):toBe(false)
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

		t:it("lifts the nose uphill, within limits", function()
			expect(MotorRide.pitch(1, 0, 5) < 0):toBe(true)
			expect(MotorRide.pitch(0, 1, 5) > 0):toBe(true)
			expect(MotorRide.pitch(0, 0, 5)):toBeNear(0, 1e-9)
			expect(MotorRide.pitch(100, 0, 5)):toBeNear(-math.rad(35), 1e-9)
		end)
	end)
end
