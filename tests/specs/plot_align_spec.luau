--!nocheck
-- BUG-032: plot fences, ditches and crops stood 18 or 36 degrees off their beds on 8 of 10 plots.

return function(t, Env)
	local expect = t.expect

	-- The same rotation CFrame.Angles(0, yaw, 0) applies to a point.
	local function turn(x, z, yaw)
		return x * math.cos(yaw) + z * math.sin(yaw), -x * math.sin(yaw) + z * math.cos(yaw)
	end

	t:describe("PlotAlign", function()
		local PlotAlign
		t:beforeEach(function()
			PlotAlign = Env.new():require("shared/PlotAlign")
		end)

		t:it("brings a turned gate back to the front (-Z)", function()
			for _, degrees in { 18, 36, -18, -36, 90, -90, 180 } do
				local x, z = turn(0, -19, math.rad(degrees))
				local fx, fz = turn(x, z, PlotAlign.yaw(x, z))
				expect(math.abs(fx) < 1e-6):toBe(true)
				expect(math.abs(fz + 19) < 1e-6):toBe(true)
			end
		end)

		t:it("leaves an aligned gate alone, so the tool can be rerun", function()
			expect(PlotAlign.yaw(0, -19)):toBe(0)
		end)

		t:it("reads the gate measured on plot 1 as 18 degrees off", function()
			expect(math.floor(math.deg(PlotAlign.yaw(6.2, -19.0)) + 0.5)):toBe(18)
		end)
	end)
end
