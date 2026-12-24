--!nocheck
-- ChickenWalk: the yard chickens' walking and pecking.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

return function(t, Env)
	local expect = t.expect

	t:describe("ChickenWalk", function()
		local Walk, random
		t:beforeEach(function()
			Walk = Env.new():require("shared/ChickenWalk")
			local seed = 7
			random = function()
				seed = (seed * 16807) % 2147483647
				return seed / 2147483647
			end
		end)

		local function yes()
			return true
		end

		t:it("walks and pecks, never past its radius and never faster than its speed", function()
			for _, kind in Walk.KINDS do
				local bird = Walk.new(kind, 100, -40, 1, random)
				local seen, far, fast = {}, 0, 0
				for _ = 1, 60 * 120 do
					local x, z = bird.x, bird.z
					Walk.step(bird, 1 / 60, random, yes)
					seen[bird.mode] = true
					far = math.max(far, math.sqrt((bird.x - 100) ^ 2 + (bird.z + 40) ^ 2))
					fast = math.max(fast, math.sqrt((bird.x - x) ^ 2 + (bird.z - z) ^ 2) * 60)
				end
				expect(seen.walk and seen.peck and seen.stand):toBe(true)
				expect(far <= kind.radius + 1e-6):toBe(true)
				expect(far > kind.radius / 2):toBe(true)
				expect(fast <= kind.speed + 1e-6):toBe(true)
			end
		end)

		t:it("looks where it walks", function()
			local bird = Walk.new(Walk.KINDS.ayam_betina, 0, 0, 0, random)
			for _ = 1, 60 * 60 do
				local x, z = bird.x, bird.z
				Walk.step(bird, 1 / 60, random, yes)
				local dx, dz = bird.x - x, bird.z - z
				local moved = math.sqrt(dx * dx + dz * dz)
				if moved > 1e-3 then
					expect((dx * math.sin(bird.yaw) + dz * math.cos(bird.yaw)) / moved > 0.98):toBe(true)
				end
			end
		end)

		t:it("stays put when every way is blocked", function()
			local bird = Walk.new(Walk.KINDS.ayam_jago, 5, 5, 0, random)
			for _ = 1, 60 * 30 do
				Walk.step(bird, 1 / 60, random, function()
					return false
				end)
			end
			expect(bird.x):toBe(5)
			expect(bird.z):toBe(5)
		end)

		t:it("brings chicks after a hen that has moved off", function()
			local kind = Walk.KINDS.anak_ayam
			local bird = Walk.new(kind, 0, 0, 0, random)
			bird.homeX = 12
			for _ = 1, 60 * 12 do
				Walk.step(bird, 1 / 60, random, yes)
			end
			expect(math.sqrt((bird.x - 12) ^ 2 + bird.z ^ 2) <= kind.radius + 1e-6):toBe(true)
		end)

		t:it("puts the beak down only while pecking", function()
			local bird = Walk.new(Walk.KINDS.ayam_betina, 0, 0, 0, random)
			for _ = 1, 60 * 60 do
				Walk.step(bird, 1 / 60, random, yes)
				local pose = Walk.pose(bird)
				expect(pose.pitch >= 0 and (pose.pitch == 0 or bird.mode == "peck")):toBe(true)
				expect(pose.lift >= 0):toBe(true)
			end
		end)

		t:it("swings both legs while walking and rests them when it stops, without a jump", function()
			local bird = Walk.new(Walk.KINDS.ayam_betina, 0, 0, 0, random)
			local last, low, high = 0, 0, 0
			for _ = 1, 60 * 60 do
				Walk.step(bird, 1 / 60, random, yes)
				local pose = Walk.pose(bird)
				expect(math.abs(pose.swing - last) < 0.2):toBe(true)
				last, low, high = pose.swing, math.min(low, pose.swing), math.max(high, pose.swing)
				if bird.gait == 0 then
					expect(pose.swing):toBe(0)
				end
			end
			expect(low < -0.5 and high > 0.5):toBe(true)
		end)

		t:it("crows with the head back, but never in the middle of a walk", function()
			local bird = Walk.new(Walk.KINDS.ayam_jago, 0, 0, 0, random)
			expect(Walk.crow(bird, 3)):toBe(true)
			local back = 0
			for _ = 1, 60 * 2 do
				Walk.step(bird, 1 / 60, random, yes)
				expect(bird.x):toBe(0)
				back = math.min(back, Walk.pose(bird).pitch)
			end
			expect(bird.mode):toBe("crow")
			expect(back < -0.3):toBe(true)
			while bird.mode ~= "walk" do
				Walk.step(bird, 1 / 60, random, yes)
			end
			expect(Walk.crow(bird, 3)):toBe(false)
			expect(bird.mode):toBe("walk")
		end)

		t:it("crows soon after the player comes near, then waits, and never while they are away", function()
			local rooster = Env.new():require("shared/Config/Audio").rooster
			local voice = { left = 0, near = false }
			local function run(seconds, near)
				local times = {}
				for i = 1, seconds * 60 do
					if Walk.crowDue(voice, 1 / 60, near, rooster, random) then
						table.insert(times, i / 60)
						Walk.crowed(voice, rooster, random)
					end
				end
				return times
			end
			expect(#run(60, false)):toBe(0)
			local times = run(120, true)
			expect(times[1] >= rooster.firstWait[1] and times[1] <= rooster.firstWait[2] + 0.1):toBe(true)
			for i = 2, #times do
				local gap = times[i] - times[i - 1]
				expect(gap >= rooster.wait[1] - 0.1 and gap <= rooster.wait[2] + 0.1):toBe(true)
			end
			expect(#times >= 5):toBe(true)
			for _, region in rooster.crows do
				expect(region[1] < region[2] and region[2] - region[1] < rooster.wait[1]):toBe(true)
			end
		end)

		t:it("places the body and legs where the Blender build says", function()
			local built = serde.decode("json", fs.readFile("assets/ayam_jalan/parts.json"))
			expect(Env.new():require("shared/ChickenParts")):toEqual(built)
		end)
	end)
end
