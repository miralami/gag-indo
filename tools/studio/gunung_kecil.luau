--!nocheck
-- Edit-time tool, run once on 2026-12-26 (paste, with the source of village_horizon.luau in front as `Horizon`): lowers the three near
-- volcanoes in the saved map to the sizes that village_horizon.luau has now, without building the land again. What stood on
-- their slopes comes down with the ground. Only ever lowers, and only outside the village.

return function(Horizon, extent, from, to)
	local T, M, C, N, Y0, NY = workspace.Terrain, Enum.Material, 64, 16, -40, 130
	local OLD = { { -300, -1080, 700 }, { 760, -980, 570 }, { -1080, -260, 520 } } -- the ground they stood on
	local WATERFALL = { -604.81, -346, 140 }
	local plan = { extent = extent, water = { river = { width = 1, points = { { -9e4, 9e4 }, { 9e4, 9e4 } } } } }
	local land = Horizon.new(plan, function()
		return 0
	end)
	local function within(x, z, list)
		for _, c in list do
			if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < c[3] ^ 2 then
				return true
			end
		end
		return false
	end
	local changed = 0
	for cx = from, to - C, C do
		for cz = -1600, 256 - C, C do
			if within(cx + 32, cz + 32, { { -300, -1080, 750 }, { 760, -980, 620 }, { -1080, -260, 570 } }) then
				local region = Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(cx + C, Y0 + NY * 4, cz + C))
				local mats, occ = T:ReadVoxels(region, 4)
				local touched = false
				for i = 1, N do
					for k = 1, N do
						local x, z = cx + i * 4 - 2, cz + k * 4 - 2
						local d = land.outsideDistance(x, z)
						local top, skin = nil, nil
						for j = NY, 1, -1 do
							if occ[i][j][k] > 0 and mats[i][j][k] ~= M.Air and mats[i][j][k] ~= M.Water then
								top, skin = Y0 + (j - 1) * 4 + occ[i][j][k] * 4 + 2, mats[i][j][k]
								break
							end
						end
						if top and d > 10 and within(x, z, OLD) and not within(x, z, { WATERFALL }) then
							local a = math.clamp((d - 10) / 130, 0, 1)
							a = a * a * (3 - 2 * a)
							local want = top + (math.min(top, land.hillAt(x, z)) - top) * a
							if want < top - 0.5 then
								touched = true
								local mat = if land.bare(x, z) then M.Rock elseif skin == M.Rock then M.Grass else skin
								for j = 1, NY do
									local o = math.clamp((want - 2 - (Y0 + (j - 1) * 4)) / 4, 0, 1)
									if o > 0 then
										mats[i][j][k], occ[i][j][k] = mat, math.max(o, 0.02)
									else
										mats[i][j][k], occ[i][j][k] = M.Air, 0
									end
								end
							end
						end
					end
				end
				if touched then
					T:WriteVoxels(region, 4, mats, occ)
					changed += 1
				end
				task.wait()
			end
		end
	end
	return changed
end
