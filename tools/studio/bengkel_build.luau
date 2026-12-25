--!nocheck
-- UBENGKEL, the pickup and what vehicles carry (assets/bengkel, assets/kendaraan), and the loading dock behind the Pasar. Run in Edit.
--   import()   the uploaded files -> templates in ServerStorage.VillageSet
--   field()    the sack race track in the lobby
--   build()    the workshop at Shared/Bengkel.SPOT, and a marked bay in front of the market's dock (safe to run again)
-- Then grass_paint: clear() and paint(plan). Data: bengkel_tool.py. Studs; x right, y up, front +Z.

local ServerStorage = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")
local Data = require(script.Parent.BengkelData)

local B = {}

B.ASSETS = { bengkel = 95802007754483, pikap = 117502043229340 }
local HALF = CFrame.Angles(0, math.pi, 0) -- an imported mesh lies half a circle against its data
local SPOT = { x = -300, z = -105, yaw = -70.19 }
local WHEEL = 1.42
local WORDS = {
	{ "UBENGKEL", Color3.fromRGB(255, 205, 60) },
	{ "KASBON? BESOK AJA", Color3.fromRGB(178, 44, 34) },
	{ "BENSIN ECERAN", Color3.fromRGB(255, 244, 220) },
	{ "TAMBAL BAN", Color3.fromRGB(38, 34, 32) },
	{ "24 JAM (KALAU BANGUN)", Color3.fromRGB(178, 44, 34) },
}

local function map()
	return assert(workspace:FindFirstChild("JuraganMap"), "no JuraganMap in this place")
end

local function mesh(found, name, at)
	local d = Data.meshes[name]
	local source = assert(found[name], "missing in the file: " .. name)
	local want = Vector3.new(d.size[1], d.size[2], d.size[3])
	if (source.Size / want - Vector3.one).Magnitude > 0.05 then
		warn("[bengkel] size of " .. name, source.Size, want)
	end
	local copy = source:Clone()
	copy.Name = name
	copy.Anchored = true
	copy.CanCollide, copy.CanQuery, copy.CanTouch = false, false, false
	copy.CollisionFidelity = Enum.CollisionFidelity.Box
	copy.Size = want
	copy.CFrame = (at or CFrame.new(d.centre[1], d.centre[2], d.centre[3])) * HALF
	return copy
end

local function box(parent, size, at)
	local part = Instance.new("Part")
	part.Name = "Tabrak"
	part.Anchored, part.Transparency, part.CastShadow = true, 1, false
	part.Size, part.CFrame = size, at
	part.Parent = parent
end

local function board(parent, s, words)
	local face = Instance.new("Part")
	face.Name = "PapanTulisan"
	face.Anchored, face.CanCollide, face.CanQuery, face.CanTouch, face.CastShadow = true, false, false, false, false
	face.Transparency = 1
	face.Size = Vector3.new(s[4], s[5], 0.05)
	face.CFrame = CFrame.new(s[1], s[2], s[3])
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.LightInfluence = 0.75
	gui.MaxDistance = 260
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Font = Enum.Font.FredokaOne
	label.Text, label.TextScaled, label.TextColor3 = words[1], true, words[2]
	label.Parent = gui
	gui.Parent = face
	face.Parent = parent
end

function B.import()
	local set = assert(ServerStorage:FindFirstChild("VillageSet"), "no VillageSet")
	local found, files = {}, {}
	for _, id in B.ASSETS do
		local file = InsertService:LoadAsset(id)
		table.insert(files, file)
		for _, p in file:GetDescendants() do
			if p:IsA("MeshPart") and Data.meshes[p.Name] then
				found[p.Name] = p
			end
		end
	end
	local function template(name)
		local old = set:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = set
		return m
	end
	for _, name in { "bronjong", "karung_muat", "bak_kayu", "knalpot_brong" } do
		local m = template(name)
		mesh(found, name).Parent = m
		m.WorldPivot = CFrame.new()
	end
	local pikap = template("pikap")
	mesh(found, "pikap_badan").Parent = pikap
	for name, at in
		{
			RodaDepanKiri = CFrame.new(3.085, WHEEL, 5.2),
			RodaBelakangKiri = CFrame.new(3.085, WHEEL, -4.75),
			RodaDepanKanan = CFrame.new(-3.085, WHEEL, 5.2) * HALF,
			RodaBelakangKanan = CFrame.new(-3.085, WHEEL, -4.75) * HALF,
		}
	do
		local wheel = mesh(found, "pikap_roda", at)
		wheel.Name = name
		wheel.Parent = pikap
	end
	box(pikap, Vector3.new(7.4, 5.6, 17), CFrame.new(0, 2.8, 0))
	pikap.WorldPivot = CFrame.new()
	local shop = template("ubengkel")
	mesh(found, "ubengkel").Parent = shop
	for _, b in Data.boxes do
		box(shop, Vector3.new(b[1], b[2], b[3]), CFrame.new(b[4], b[5], b[6]))
	end
	for i, s in Data.signs do
		board(shop, s, WORDS[i])
	end
	local lamps = table.clone(Data.lamps)
	table.insert(lamps, { -3, 9.3, 9.4 }) -- under the edge of the canopy, for what stands in front
	for _, at in lamps do
		local bulb = Instance.new("Part")
		bulb.Name = "Bohlam"
		bulb:SetAttribute("Jenis", "stall")
		bulb.Anchored, bulb.CanCollide, bulb.CanQuery, bulb.CanTouch, bulb.CastShadow = true, false, false, false, false
		bulb.Size = Vector3.new(4.2, 0.18, 0.26)
		bulb.CFrame = CFrame.new(at[1], at[2] + 0.1, at[3])
		bulb.Color, bulb.Material = Color3.fromRGB(255, 244, 214), Enum.Material.SmoothPlastic
		bulb.Parent = shop
	end
	shop.WorldPivot = CFrame.new()
	for _, file in files do
		file:Destroy()
	end
	return "templates ready"
end

local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), params)
	return hit and hit.Position.Y or 0
end

function B.build()
	local desa = map()
	local old = desa:FindFirstChild("Ubengkel", true)
	if old then
		old:Destroy()
	end
	local shop = ServerStorage.VillageSet.ubengkel:Clone()
	shop.Name = "Ubengkel"
	shop:PivotTo(CFrame.new(SPOT.x, groundAt(SPOT.x, SPOT.z), SPOT.z) * CFrame.Angles(0, math.rad(SPOT.yaw), 0))
	shop.Parent = desa.Desa.Hub
	-- where vehicles stand and drive in: grass_paint makes earth of it
	local yardOld = desa.Desa.Halaman:FindFirstChild("ParkirBengkel")
	if yardOld then
		yardOld:Destroy()
	end
	local apron = Instance.new("Model")
	apron.Name = "ParkirBengkel"
	for _, a in { { -3, 21, 26, 17 }, { -3, 38, 11, 20 } } do
		local part = Instance.new("Part")
		part.Name = "Alas"
		part.Anchored, part.Transparency, part.CanCollide, part.CanTouch, part.CastShadow = true, 1, false, false, false
		part.Size = Vector3.new(a[3], 5, a[4])
		part.CFrame = shop:GetPivot() * CFrame.new(a[1], 2, a[2])
		part.Parent = apron
	end
	apron.Parent = desa.Desa.Halaman

	-- the dock: the old truck makes room, a bay is painted on the paving
	local yard = desa.Desa.RukoPasar
	local truck, cart = yard:FindFirstChild("truk_sayur"), yard:FindFirstChild("gerobak_dorong")
	if truck then
		truck:PivotTo(CFrame.new(B.TRUCK.x, truck:GetPivot().Y, B.TRUCK.z) * CFrame.Angles(0, math.rad(B.TRUCK.yaw), 0))
		for _, d in yard:GetDescendants() do -- its name is a board of its own
			if d:IsA("TextLabel") and d.Text == "DOA IBU" then
				d:FindFirstAncestorWhichIsA("BasePart").Position = truck:GetPivot() * Vector3.new(0.5, 6.4, 7.38)
			end
		end
	end
	if cart then
		cart:PivotTo(CFrame.new(B.CART.x, cart:GetPivot().Y, B.CART.z) * CFrame.Angles(0, math.rad(B.CART.yaw), 0))
	end
	local bay = yard:FindFirstChild("GarisMuat")
	if bay then
		bay:Destroy()
	end
	bay = Instance.new("Model")
	bay.Name = "GarisMuat"
	local q = B.BAY
	local y = groundAt(q.x, q.z)
	for _, line in
		{
			{ -q.w / 2, 0, 0.5, q.d },
			{ q.w / 2, 0, 0.5, q.d },
			{ 0, -q.d / 2, q.w + 0.5, 0.5 },
		}
	do
		local part = Instance.new("Part")
		part.Name = "Garis"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size = Vector3.new(line[3], 0.1, line[4])
		part.CFrame = CFrame.new(q.x + line[1], y + 0.52, q.z + line[2])
		part.Color, part.Material = Color3.fromRGB(236, 178, 40), Enum.Material.Concrete
		part.Parent = bay
	end
	-- the word on the paving, read by who drives in
	local word = Instance.new("Part")
	word.Name = "Tulisan"
	word.Anchored, word.CanCollide, word.CanQuery, word.CanTouch, word.CastShadow = true, false, false, false, false
	word.Transparency = 1
	word.Size = Vector3.new(4, 0.05, q.w - 1.5) -- on a top face text runs along Z
	word.CFrame = CFrame.new(q.x, y + 0.56, q.z + q.d / 2 - 2.6) * CFrame.Angles(0, math.rad(-90), 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 1
	gui.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Font = Enum.Font.FredokaOne
	label.Text, label.TextScaled, label.TextColor3 = "MUATAN", true, Color3.fromRGB(236, 178, 40)
	label.Parent = gui
	gui.Parent = word
	word.Parent = bay
	bay.Parent = yard
	return "built"
end

-- The sack race track of the lobby (Shared/Config/Lomba, `track`): chalk, two gates with a lamp, and earth instead of grass.
B.TRACK = { x = -32, z = 167.5, lane = 3, lanes = 4, goal = 46 }

function B.field()
	local home = map().Desa.Halaman
	local old = home:FindFirstChild("LapanganLomba")
	if old then
		old:Destroy()
	end
	local track, field = B.TRACK, Instance.new("Model")
	field.Name = "LapanganLomba"
	local wide = track.lane * track.lanes
	local middle = track.z + track.lane * (track.lanes - 1) / 2
	local function part(name, size, at, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = size, at, Color3.fromHex(color), material
		p.Parent = field
		return p
	end
	local function chalk(x, z, sx, sz)
		part("GarisLomba", Vector3.new(sx, 0.08, sz), CFrame.new(x, 0.56, z), "f1eee4", Enum.Material.SmoothPlastic).CastShadow =
			false
	end
	for index = 0, track.lanes do
		chalk(track.x - track.goal / 2, track.z + (index - 0.5) * track.lane, track.goal, 0.18)
	end
	for _, gate in { { track.x, "BALAP KARUNG" }, { track.x - track.goal, "FINIS" } } do
		chalk(gate[1], middle, 0.35, wide)
		for _, side in { -1, 1 } do
			local pole = part(
				"TiangLomba",
				Vector3.new(10, 0.5, 0.5),
				CFrame.new(gate[1], 5, middle + side * (wide / 2 + 0.6)) * CFrame.Angles(0, 0, math.pi / 2),
				"c49e54",
				Enum.Material.Wood
			)
			pole.Shape = Enum.PartType.Cylinder
			pole.CanCollide = true
		end
		local cloth = part(
			"KainLomba",
			Vector3.new(0.12, 2, wide + 1.2),
			CFrame.new(gate[1], 8.6, middle),
			"c8322a",
			Enum.Material.Fabric
		)
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.MaxDistance = 120
			local label = Instance.new("TextLabel")
			label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
			label.Font = Enum.Font.FredokaOne
			label.Text, label.TextScaled, label.TextColor3 = gate[2], true, Color3.fromHex("fff4dc")
			label.Parent = gui
			gui.Parent = cloth
		end
		local bulb =
			part("Bohlam", Vector3.one * 0.8, CFrame.new(gate[1], 10, middle), "ffecbe", Enum.Material.SmoothPlastic)
		bulb.Shape = Enum.PartType.Ball
		bulb:SetAttribute("Jenis", "stall")
	end
	local ground = part(
		"Alas",
		Vector3.new(track.goal + 12, 5, wide + 1),
		CFrame.new(track.x - track.goal / 2, 2.5, middle),
		"ffffff",
		Enum.Material.SmoothPlastic
	)
	ground.Transparency, ground.CanQuery, ground.CastShadow = 1, true, false -- grass_paint makes earth of it
	field.Parent = home
	return "field"
end

B.TRUCK = { x = 24, z = 101, yaw = 0 }
B.CART = { x = 57, z = 95, yaw = 25 }
B.BAY = { x = 40, z = 102, w = 11, d = 19 }

return B
