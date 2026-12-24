--!nocheck
-- POJOK SANTAI: it stays on its round ground, everybody can sit, and both ways in are open.

-- Names that exist in Enum.Material; any other name errors in Studio and stops the server while it starts.
local MATERIALS = {}
for _, name in { "Cobblestone", "Sand", "Slate", "Fabric", "Wood", "WoodPlanks", "Metal", "Concrete", "Neon" } do
	MATERIALS[name] = true
end

-- Width and depth of the models that block the way (measured in ServerStorage.VillageSet); a tree counts its trunk.
local FOOTPRINT = {
	saung = { 13.6, 12.4 },
	bangku = { 7, 2.2 },
	meja_warung = { 6, 4.4 },
	gerobak_bakso = { 7.2, 4.1 },
	gentong = { 2.9, 2.8 },
	drum_biru = { 2, 2 },
	beringin_kecil = { 4, 4 },
	pohon_kamboja = { 1.5, 1.5 },
	lampu_jalan = { 1, 1 },
	obor = { 1, 1 },
	pagar_bambu = { 8, 0.6 },
}

return function(t, Env)
	local expect = t.expect

	t:describe("Nongkrong", function()
		local Nongkrong, Duduk, parts
		t:beforeEach(function()
			local env = Env.new()
			Nongkrong = env:require("shared/Nongkrong")
			Duduk = env:require("shared/Duduk")
			parts = Nongkrong.parts()
		end)

		-- half the space a thing takes along x and z, turned by its yaw
		local function half(w, d, yaw)
			local c, s = math.abs(math.cos(math.rad(yaw))), math.abs(math.sin(math.rad(yaw)))
			return (w * c + d * s) / 2, (w * s + d * c) / 2
		end

		t:it("has only real sizes, colours and materials, and few enough parts for a phone", function()
			for _, part in parts do
				for axis = 1, 3 do
					expect(part.size[axis] > 0):toBe(true)
					expect(part.at[axis] == part.at[axis] and part.rot[axis] == part.rot[axis]):toBe(true)
				end
				expect(string.match(part.color, "^%x%x%x%x%x%x$") ~= nil):toBe(true)
				expect(MATERIALS[part.material]):toBe(true)
				expect((part.text == nil) == (part.textColor == nil)):toBe(true)
			end
			expect(#parts <= 260):toBe(true)
		end)

		t:it("stays on its own ground, apart from the stepping stones", function()
			for _, part in parts do
				if part.name ~= "BatuPijak" then
					expect(math.sqrt(part.at[1] ^ 2 + part.at[3] ^ 2) <= Nongkrong.RADIUS):toBe(true)
				end
			end
			for _, item in Nongkrong.MODELS do
				expect(math.sqrt(item.x ^ 2 + item.z ^ 2) <= Nongkrong.RADIUS):toBe(true)
			end
		end)

		t:it("keeps both ways to the fire open, 6 studs wide", function()
			local function check(name, x, z, hx, hz)
				if math.abs(x) - hx < 3 and math.abs(z) + hz > 9 then
					error(`{name} at {x}, {z} is in the way`)
				end
			end
			for _, part in parts do
				local low = part.at[2] - part.size[2] / 2
				local flat = part.name == "Paving" or part.name == "Pasir" or part.name == "BatuPijak"
				if part.solid and not flat and low < 6 then
					local upright = part.rot[3] == 90
					local hx, hz = half(if upright then part.size[2] else part.size[1], part.size[3], part.rot[2])
					check(part.name, part.at[1], part.at[3], hx, hz)
				end
			end
			for _, item in Nongkrong.MODELS do
				local size = FOOTPRINT[item.name]
				if size then
					local hx, hz = half(size[1], size[2], item.yaw)
					check(item.name, item.x, item.z, hx, hz)
				end
			end
		end)

		t:it("puts no two big things in the same place", function()
			local models = Nongkrong.MODELS
			for i = 1, #models do
				for j = i + 1, #models do
					local a, b = models[i], models[j]
					local p, q = FOOTPRINT[a.name], FOOTPRINT[b.name]
					if p and q then
						local ax, az = half(p[1], p[2], a.yaw)
						local bx, bz = half(q[1], q[2], b.yaw)
						if math.abs(a.x - b.x) < ax + bx and math.abs(a.z - b.z) < az + bz then
							error(`{a.name} and {b.name} overlap`)
						end
					end
				end
			end
		end)

		t:it("seats at least twenty, and those round the fire look at it", function()
			local spots = Duduk.SPOTS[Nongkrong.MODEL]
			local count = #spots
			for _, item in Nongkrong.MODELS do
				count += #(Duduk.SPOTS[item.name] or {})
			end
			expect(count >= 20):toBe(true)
			for _, spot in spots do
				if not spot.floor then
					local x, z, yaw = spot.at[1], spot.at[3], math.rad(spot.yaw)
					local away = math.sqrt(x * x + z * z)
					expect(-(x * math.sin(yaw) + z * math.cos(yaw)) / away > 0.95):toBe(true)
				end
			end
		end)

		t:it("carries its name to the south and the north", function()
			local turns = {}
			for _, part in parts do
				if part.text == "POJOK SANTAI" then
					turns[part.rot[2]] = true
				end
			end
			expect(turns[0] and turns[180]):toBe(true)
		end)
	end)
end
