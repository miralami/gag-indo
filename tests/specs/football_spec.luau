--!nocheck
-- Football: kicking the ball on the village field, and when it is out.

return function(t, Env)
	local expect = t.expect

	t:describe("Football", function()
		local Football, field
		t:beforeEach(function()
			Football = Env.new():require("shared/Football")
			-- the chalk of village_build's fieldLines: 60 x 36 around (226, 160)
			field = Football.field({
				{ x = 226, z = 142, sizeX = 60, sizeZ = 0.5 },
				{ x = 226, z = 178, sizeX = 60, sizeZ = 0.5 },
				{ x = 196, z = 160, sizeX = 0.5, sizeZ = 36 },
				{ x = 226, z = 160, sizeX = 0.5, sizeZ = 36 },
				{ x = 256, z = 160, sizeX = 0.5, sizeZ = 36 },
			})
		end)

		t:it("reads the field from its chalk lines", function()
			expect(field.x0):toBe(195.75)
			expect(field.x1):toBe(256.25)
			expect(field.z0):toBe(141.75)
			expect(field.z1):toBe(178.25)
			expect(Football.field({})):toBe(nil)
		end)

		t:it("is out only when the whole ball is over a line, on every side", function()
			expect(Football.isOut(field, 226, 160, 0.75)):toBe(false)
			expect(Football.isOut(field, 195.2, 160, 0.75)):toBe(false)
			expect(Football.isOut(field, 194.9, 160, 0.75)):toBe(true)
			expect(Football.isOut(field, 257.1, 160, 0.75)):toBe(true)
			expect(Football.isOut(field, 226, 140.9, 0.75)):toBe(true)
			expect(Football.isOut(field, 226, 179.1, 0.75)):toBe(true)
		end)

		t:it("counts a ball resting in the net as out, so it comes back after a goal", function()
			local net = Football.GOAL_BOXES[4]
			local deepest = 196 + net.at[3] + net.size[3] / 2 + 0.75
			expect(Football.isOut(field, deepest, 160, 0.75)):toBe(true)
		end)

		t:it("flies up and away from the player who runs into it", function()
			local x, y, z = Football.kick(2, -2.3, 0, 16, 0)
			expect(x > 25 and y > 20):toBe(true)
			expect(math.abs(z) < 1e-6):toBe(true)
		end)

		t:it("goes to the side when it is hit off centre", function()
			local x, _, z = Football.kick(1.5, -2.3, 1.5, 16, 0)
			expect(x > z and z > 0):toBe(true)
		end)

		t:it("ignores a player who stands, is too far, runs away or jumps over it", function()
			expect((Football.kick(2, -2.3, 0, 0, 0))):toBe(nil)
			expect((Football.kick(3, -2.3, 0, 16, 0))):toBe(nil)
			expect((Football.kick(2, -2.3, 0, -16, 0))):toBe(nil)
			expect((Football.kick(2, -6, 0, 16, 0))):toBe(nil)
		end)

		t:it("does not kick harder for a player running impossibly fast", function()
			local fast = Football.kick(2, -2.3, 0, 40, 0)
			local cheat = Football.kick(2, -2.3, 0, 4000, 0)
			expect(cheat):toBe(fast)
		end)

		t:it("rolls to a stop inside the length of the field", function()
			local speed, rolled = (Football.kick(2, -2.3, 0, 16, 0)), 0
			local seconds = 0
			while speed > 0 and seconds < 60 do
				speed *= Football.roll(speed, 1 / 60)
				rolled += speed / 60
				seconds += 1 / 60
			end
			expect(speed):toBe(0)
			expect(rolled < 60):toBe(true)
		end)
	end)
end
