--!nocheck
-- PathLine: how the walking villagers and the angkot follow the roads.

return function(t, Env)
	local expect = t.expect

	t:describe("PathLine", function()
		local PathLine
		t:beforeEach(function()
			PathLine = Env.new():require("shared/PathLine")
		end)

		local square = { { 0, 0 }, { 10, 0 }, { 10, 10 }, { 0, 10 } }

		t:it("walks an open line there and back", function()
			local line = PathLine.new({ { 0, 0 }, { 10, 0 } })
			local x, z, dx = PathLine.at(line, 4)
			expect(x):toBeNear(4, 1e-9)
			expect(z):toBeNear(0, 1e-9)
			expect(dx):toBeNear(1, 1e-9)
			x, z, dx = PathLine.at(line, 14)
			expect(x):toBeNear(6, 1e-9)
			expect(dx):toBeNear(-1, 1e-9)
			x = PathLine.at(line, 23)
			expect(x):toBeNear(3, 1e-9)
		end)

		t:it("goes round a closed line without a gap", function()
			local line = PathLine.new(square, true)
			expect(line.length):toBeNear(40, 1e-9)
			local x, z, dx, dz = PathLine.at(line, 35)
			expect(x):toBeNear(0, 1e-9)
			expect(z):toBeNear(5, 1e-9)
			expect(dz):toBeNear(-1, 1e-9)
			x, z = PathLine.at(line, 40 + 5)
			expect(x):toBeNear(5, 1e-9)
			expect(z):toBeNear(0, 1e-9)
			expect(dx):toBeNear(0, 1e-9)
		end)

		t:it("keeps left: heading east (+x) the lane is on the north (-z) side", function()
			local line = PathLine.offset(PathLine.new({ { 0, 0 }, { 10, 0 } }), 3)
			local _, z = PathLine.at(line, 5)
			expect(z):toBeNear(-3, 1e-9)
		end)

		t:it("survives a line with one point or none", function()
			local x, z = PathLine.at(PathLine.new({ { 3, 4 } }), 9)
			expect(x):toBe(3)
			expect(z):toBe(4)
			expect((PathLine.at(PathLine.new({}), 9))):toBe(0)
		end)
	end)
end
