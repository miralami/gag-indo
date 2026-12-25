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
				expect(pose.pitch < 0.1 or bird.mode == "peck"):toBe(true)
				expect(pose.lift >= 0):toBe(true)
			end
		end)

		t:it("keeps a standing foot still on the ground and always has one down", function()
			local hip, ankle, stride = 0.73, 0.07, 0.8
			local walked, last = 0, {}
			for _ = 1, 400 do
				walked += 0.01
				local down = 0
				for _, side in { -1, 1 } do
					local leg = Walk.leg(walked / stride * math.pi, 1, side, hip, ankle, stride)
					if leg.up == 0 then
						down += 1
						if last[side] then
							expect(walked + leg.ahead):toBeNear(last[side], 1e-6)
						end
						last[side] = walked + leg.ahead
					else
						last[side] = nil
					end
				end
				expect(down >= 1):toBe(true)
			end
		end)

		t:it("bends each leg backwards and reaches the foot with both bones", function()
			local parts = Env.new():require("shared/ChickenParts")
			local scales = { ayam_jago = 2.8 / 2.0864, ayam_betina = 2.2 / 1.5842, anak_ayam = 1 }
			for name, kind in Walk.KINDS do
				local hip, ankle = parts[name].pinggul[1].at[2] * scales[name], parts[name].mata_kaki * scales[name]
				for i = 0, 100 do
					local leg = Walk.leg(i / 100 * 2 * math.pi, 1, 1, hip, ankle, kind.stride)
					expect(leg.upper <= leg.lower):toBe(true)
					expect(leg.bone * (math.sin(leg.upper) + math.sin(leg.lower))):toBeNear(leg.ahead, 0.01)
					expect(leg.bone * (math.cos(leg.upper) + math.cos(leg.lower))):toBeNear(hip - ankle - leg.up, 0.01)
				end
				local rest = Walk.leg(1.3, 0, 1, hip, ankle, kind.stride)
				expect(rest.ahead):toBe(0)
				expect(rest.up):toBe(0)
			end
		end)

		t:it("has a whole mesh for every piece, as big as ChickenParts says", function()
			local env = Env.new()
			local parts, meshes = env:require("shared/ChickenParts"), env:require("shared/ChickenMesh")
			local sizes = { ayam_tulang = { 1, 1, 1 } }
			for name, part in parts do
				sizes[name .. "_badan"], sizes[name .. "_telapak"] = part.badan.size, part.telapak.size
			end
			local function numbers(text)
				local list = {}
				for word in text:gmatch("%S+") do
					table.insert(list, tonumber(word))
				end
				return list
			end
			for name, size in sizes do
				local points, uvs = numbers(meshes[name].points), numbers(meshes[name].uvs)
				local corners = numbers(meshes[name].corners)
				expect(#corners % 6):toBe(0)
				for i = 1, #corners, 2 do
					expect(corners[i] >= 1 and corners[i] <= #points / 3):toBe(true)
					expect(corners[i + 1] >= 1 and corners[i + 1] <= #uvs / 2):toBe(true)
				end
				for axis = 1, 3 do
					local low, high = math.huge, -math.huge
					for i = axis, #points, 3 do
						low, high = math.min(low, points[i]), math.max(high, points[i])
					end
					expect((high - low) / 10000):toBeNear(size[axis], 0.001)
					expect(high + low):toBeNear(0, 3)
				end
			end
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
