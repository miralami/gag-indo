--!strict
-- How far a plot's baked decor is turned off the plot's front (BUG-032): the layout tool moved it from
-- the old ring slots to the new ones without turning it. Used by tools/studio/map_layout_v1.luau.

local PlotAlign = {}

-- (gateX, gateZ) is the gate in the plot's local space, whose front is -Z. Returns the yaw in radians
-- that, applied about the plot centre, brings the gate back to the front.
function PlotAlign.yaw(gateX: number, gateZ: number): number
	return math.atan2(gateX, -gateZ)
end

return PlotAlign
