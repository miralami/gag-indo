--!nocheck
-- Designer map data (MapSpec.V1_*, map v2 numbers): the hub footprints, front points and NPC spawns that the
-- designer world (Workspace.JuraganMap) uses, kept apart from the greybox HUBS table so the fresh-place
-- fallback does not move. Also the facing-aware raid camera geometry that the v1 NPC spots need.

return function(t, Env)
	local expect = t.expect
	local env, MapSpec, RaidCutscene

	-- World footprint of a hub, turned by its yaw.
	local function inside(hub, x, z)
		local lx, lz = MapSpec.rotatePoint(0, 0, -hub.yaw, x - hub.x, z - hub.z)
		return math.abs(lx) <= hub.width / 2 and math.abs(lz) <= hub.depth / 2
	end

	t:describe("MapSpec v1 hubs", function()
		t:beforeEach(function()
			env = Env.new()
			MapSpec = env:require("server/World/MapSpec")
			RaidCutscene = env:require("shared/Config/RaidCutscene")
		end)

		t:it("has one v1 hub for every greybox hub key", function()
			for _, key in MapSpec.HUB_ORDER do
				local hub = MapSpec.v1Hub(key)
				expect(hub ~= nil):toBe(true)
				expect(hub.key):toBe(key)
			end
			expect(#MapSpec.V1_HUBS):toBe(#MapSpec.HUB_ORDER)
			expect(MapSpec.v1Hub("nope")):toBeNil()
		end)

		t:it("leaves the greybox hub table alone", function()
			expect(MapSpec.hub("pasar").x):toBe(-71)
			expect(MapSpec.hub("pasar").z):toBe(-86)
			expect(MapSpec.hub("pakrt").z):toBe(68)
			expect(MapSpec.NPC_SPOTS[1].x):toBe(68)
		end)

		t:it("puts the front point past the door side of each hub", function()
			for _, hub in MapSpec.V1_HUBS do
				local fx, fz = MapSpec.v1Facing(hub.key)
				expect(fx * fx + fz * fz):toBeNear(1, 1e-5)
				local x, z = MapSpec.v1Front(hub.key)
				expect((x - hub.x) * fx + (z - hub.z) * fz):toBeNear(hub.depth / 2 + MapSpec.V1_FRONT_GAP, 1e-3)
			end
			local x, z = MapSpec.v1Front("pasar") -- door north
			expect(x):toBeNear(0, 1e-9)
			expect(z):toBeNear(40 - (43.5 + 5), 1e-9)
			x, z = MapSpec.v1Front("ronda") -- door east
			expect(x):toBeNear(-52 + 11.5 + 5, 1e-9)
			expect(z):toBeNear(268, 1e-9)
		end)

		t:it("front points of the five street hubs stand outside every v1 footprint", function()
			-- The Gelap is excluded: its compound opens straight onto the footpath.
			for _, key in MapSpec.HUB_ORDER do
				if key ~= "gelap" then
					local x, z = MapSpec.v1Front(key)
					for _, hub in MapSpec.V1_HUBS do
						expect(inside(hub, x, z)):toBe(false)
					end
				end
			end
		end)
	end)

	t:describe("MapSpec v1 NPC spots", function()
		t:beforeEach(function()
			env = Env.new()
			MapSpec = env:require("server/World/MapSpec")
		end)

		t:it("lists pakrt, tengkulak and polisi once each", function()
			local seen = {}
			for _, spot in MapSpec.V1_NPC_SPOTS do
				seen[spot.npc] = (seen[spot.npc] or 0) + 1
			end
			expect(seen.pakrt):toBe(1)
			expect(seen.tengkulak):toBe(1)
			expect(seen.polisi):toBe(1)
			expect(MapSpec.v1NpcSpot("warga")):toBeNil()
		end)

		t:it("stands Pak RT and the police beside their lane, outside every hub", function()
			for _, role in { "pakrt", "polisi" } do
				local spot = MapSpec.v1NpcSpot(role)
				local fx, fz = MapSpec.v1Front(role)
				expect(math.sqrt((spot.x - fx) ^ 2 + (spot.z - fz) ^ 2)):toBeNear(MapSpec.V1_NPC_ALONG, 1e-9)
				for _, hub in MapSpec.V1_HUBS do
					expect(inside(hub, spot.x, spot.z)):toBe(false)
				end
			end
		end)

		t:it("keeps the tengkulak inside the Gelap compound", function()
			local spot = MapSpec.v1NpcSpot("tengkulak")
			expect(inside(MapSpec.v1Hub("gelap"), spot.x, spot.z)):toBe(true)
		end)
	end)

	t:describe("RaidCutscene.cameraFor facing", function()
		t:beforeEach(function()
			env = Env.new()
			RaidCutscene = env:require("shared/Config/RaidCutscene")
		end)

		t:it("defaults to the -z side for an anchor without facing", function()
			local f = RaidCutscene.cameraFor({ kind = "zoom", focus = "road" }, 0, 0)
			expect(f.eye.x):toBeNear(RaidCutscene.focusAnchors.road.x, 1e-9)
			expect(f.eye.z):toBeNear(RaidCutscene.focusAnchors.road.z - 14, 1e-9)
		end)

		t:it("stands on the +z side for a south-facing anchor and yaws around it", function()
			local k = { x = 30, y = 5, z = -40, facing = { x = 0, z = 1 } }
			RaidCutscene.focusAnchors.kades = k
			local f = RaidCutscene.cameraFor({ kind = "zoom", focus = "kades" }, 0, 0)
			expect(f.eye.x):toBeNear(k.x, 1e-9)
			expect(f.eye.z):toBeNear(k.z + 14, 1e-9)
			local turned = RaidCutscene.cameraFor({ kind = "zoom", focus = "kades" }, 0, 90)
			-- Y-rotation by 90 degrees turns +z into +x.
			expect(turned.eye.x):toBeNear(k.x + 14, 1e-9)
			expect(turned.eye.z):toBeNear(k.z, 1e-9)
		end)

		t:it("keeps the stand-off distance for any facing and yaw", function()
			RaidCutscene.focusAnchors.east = { x = 10, y = 5, z = 20, facing = { x = 1, z = 0 } }
			for _, yaw in { 0, 33, -18, 180 } do
				local f = RaidCutscene.cameraFor({ kind = "zoom", focus = "east" }, 0, yaw)
				local dx, dz = f.eye.x - 10, f.eye.z - 20
				expect(math.sqrt(dx * dx + dz * dz)):toBeNear(14, 1e-9)
			end
			local f = RaidCutscene.cameraFor({ kind = "zoom", focus = "east" }, 0, 0)
			expect(f.eye.x):toBeNear(24, 1e-9)
			RaidCutscene.focusAnchors.east = nil
		end)
	end)
end
