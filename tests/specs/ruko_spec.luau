--!nocheck
-- The shops on the sides of the Pasar (assets/ruko_samping, issue #13): complete, side by side, nothing in their way.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

return function(t)
	local expect = t.expect

	t:describe("Market shops", function()
		local plan, boxes
		t:beforeEach(function()
			plan = plan or luau.load(fs.readFile("tools/studio/village_plan_d.luau"))()
			boxes = boxes or serde.decode("json", fs.readFile("assets/ruko_samping/boxes.json"))
		end)

		t:it("has a building, goods, a name and, when closed, a door for every shop", function()
			expect(#plan.shops):toEqual(6)
			local open = 0
			for _, s in plan.shops do
				expect(boxes.stats["ruko_" .. s.name] ~= nil and boxes.stats["isi_" .. s.name] ~= nil):toEqual(true)
				expect(#s.sign > 0):toEqual(true)
				if s.door == "" then
					open += 1
				else
					expect(boxes.stats[s.door] ~= nil):toEqual(true)
				end
			end
			expect(open):toEqual(3)
		end)

		t:it("stands the posts of the roof clear of every stall", function()
			local layout = serde.decode("json", fs.readFile("assets/pasar_dalam/denah/tata_letak.json"))
			local r = plan.market_roof
			local posts = 0
			for _, b in boxes.colliders.atap_los do
				posts += 1
				local x, z = r.x + b.centre[1], r.z + b.centre[3]
				for _, q in layout.barang do
					expect(#plan.market_stalls > 20):toEqual(true)
					-- stalls and carts are at most 11 wide; tables and small things 7
					local reach = q[1]:find("^lapak") and 5.6 or 3.6
					local clear = math.abs(x - q[2]) > reach or math.abs(z + q[3]) > reach
					expect(clear):toEqual(true)
				end
				-- and of the pendopo
				expect(math.abs(x - 2) > 22.2 or z > -14.7 or z < -36.8):toEqual(true)
			end
			expect(posts):toEqual(12)
		end)

		t:it("keeps every ware behind the door line, so the veranda is free to walk", function()
			for name, face in boxes.faces do
				for _, b in boxes.colliders["ruko_" .. name] do
					-- z runs to the front: only the floor, the piers and the veranda posts pass the door line
					local front = b.centre[3] + b.size[3] / 2
					local ware = b.name ~= "lantai" and b.name ~= "pilar" and b.name ~= "tiang" and b.name ~= "dinding"
					expect(not ware or front <= -face):toEqual(true)
				end
				expect(boxes.front["isi_" .. name] <= -face):toEqual(true)
			end
		end)

		t:it("closes the front of the market, with the goods of its four shops inside", function()
			local front = serde.decode("json", fs.readFile("assets/pasar_muka/boxes.json"))
			-- is this spot, at chest height, inside something solid?
			local function solid(x, z)
				for _, b in front.colliders do
					local inside = math.abs(x - b.centre[1]) <= b.size[1] / 2
						and math.abs(z - b.centre[3]) <= b.size[3] / 2
					if inside and math.abs(4 - b.centre[2]) <= b.size[2] / 2 then
						return true
					end
				end
				return false
			end
			for x = 12, 50 do
				expect(solid(x, 40.5) and solid(-x, 40.5)):toEqual(true)
			end
			for x = -11, 11 do -- the gate stays open
				expect(solid(x, 40.5) or solid(x, 50.5)):toEqual(false)
			end
			local goods = 0
			for _, b in front.colliders do
				if b.name == "goods" then
					goods += 1
					expect(b.centre[3] + b.size[3] / 2 < 50.3 and b.centre[3] - b.size[3] / 2 > 40):toEqual(true)
				end
			end
			expect(goods >= 4):toEqual(true)
		end)

		t:it("hangs the lamps over people's heads and under the roof", function()
			expect(#plan.market_roof.lamps > 8):toEqual(true)
			for _, l in plan.market_roof.lamps do
				local x, y, z = l[1], l[2], l[3]
				expect(y > 12.5 and y < 22):toEqual(true) -- the roof is lowest, 23.9, at the shops
				expect(math.abs(x) <= 40 and math.abs(z) < 36):toEqual(true)
			end
		end)

		t:it("lets nobody and nothing stand inside a shop", function()
			local h = plan.hubs.pasar
			local a = math.rad(h.yaw)
			local function clear(x, z, r)
				local dx, dz = x - h.x, z - h.z
				local lx = dx * math.cos(a) - dz * math.sin(a)
				local lz = dx * math.sin(a) + dz * math.cos(a)
				local ex, ez = math.max(math.abs(lx) - 65, 0), math.max(math.abs(lz) - 40, 0)
				return math.abs(lx) < 48 or math.sqrt(ex * ex + ez * ez) > (r or 0)
			end
			for _, list in { plan.props, plan.trees, plan.people, plan.grass, plan.signs, plan.yards } do
				for _, q in list do
					expect(clear(q.x, q.z)):toEqual(true)
				end
			end
			for _, l in plan.lamps do
				expect(clear(l[1], l[2])):toEqual(true)
			end
			for _, r in plan.roads do
				for i = 1, #r.points - 1 do
					local p, q = r.points[i], r.points[i + 1]
					for k = 0, 10 do
						expect(clear(p[1] + (q[1] - p[1]) * k / 10, p[2] + (q[2] - p[2]) * k / 10, r.width / 2)):toEqual(
							true
						)
					end
				end
			end
		end)
	end)
end
