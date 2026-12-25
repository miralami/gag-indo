--!strict
-- LayarHalte: the timetable screen at a stop of the angkot (Config/Angkot): a cabinet on two posts with the stop's name and a clock,
-- one row per angkot on its way, and a line of running LED text. Drawn on both sides; it stands still when nobody is near.

local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Angkot)
local PathLine = require(Shared.PathLine)
local Strings = require(Shared.Strings)

local Language = require(script.Parent.Parent.Language)

local LayarHalte = {}

local FAR = 150 -- studs: beyond this nobody can read it
local WIDTH, HEIGHT = 11, 6.2 -- studs
local DOTS = 50 -- pixels per stud
local BEHIND = 13 -- studs from the middle of the road, on the pavement side
local ALONG = 7 -- studs past where the door stops, unless the stop says otherwise
local PACE = 90 -- pixels a second of the running text

local rgb = Color3.fromRGB
local BLACK, STEEL, HEAD, AMBER, WHITE, GREEN =
	rgb(12, 16, 22), rgb(62, 70, 80), rgb(20, 92, 158), rgb(255, 176, 32), rgb(238, 244, 250), rgb(110, 240, 120)
local SANS = Font.fromEnum(Enum.Font.GothamBold)
local LED = Font.fromEnum(Enum.Font.Arcade)

type Row = { car: TextLabel, to: TextLabel, wait: TextLabel }
type Face = { title: TextLabel, clock: TextLabel, heads: { TextLabel }, rows: { Row }, running: TextLabel }
type Screen = { stop: string, at: Vector3, faces: { Face } }

local screens: { Screen } = {}

local function text(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	face: Font
)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position, label.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	label.TextSize, label.TextColor3, label.FontFace = size, color, face
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = ""
	label.Parent = parent
	return label
end

local function box(parent: Instance, y: number, h: number, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Position, frame.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
	frame.BackgroundColor3, frame.BorderSizePixel = color, 0
	frame.ClipsDescendants = true
	frame.Parent = parent
	return frame
end

local function face(panel: BasePart, side: Enum.NormalId): Face
	local gui = Instance.new("SurfaceGui")
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = DOTS
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.MaxDistance = FAR
	gui.ClipsDescendants = true
	gui.Parent = panel
	local wide = WIDTH * DOTS
	box(gui, 0, HEIGHT * DOTS, BLACK)
	local head = box(gui, 0, 62, HEAD)
	local title = text(head, 18, 0, wide - 170, 62, 36, WHITE, SANS)
	local clock = text(head, wide - 150, 0, 132, 62, 34, WHITE, LED)
	clock.TextXAlignment = Enum.TextXAlignment.Right
	local heads, rows = {}, {}
	local COLUMNS = { { 18, 90 }, { 118, 260 }, { wide - 170, 152 } }
	for index, column in COLUMNS do
		heads[index] = text(gui, column[1], 66, column[2], 28, 20, rgb(140, 170, 200), SANS)
	end
	heads[3].TextXAlignment = Enum.TextXAlignment.Right
	for index = 1, Config.cars do
		local line = box(gui, 96 + (index - 1) * 50, 48, if index % 2 == 1 then rgb(24, 32, 42) else BLACK)
		local wait = text(line, COLUMNS[3][1], 0, COLUMNS[3][2], 48, 30, AMBER, LED)
		wait.TextXAlignment = Enum.TextXAlignment.Right
		rows[index] = {
			car = text(line, COLUMNS[1][1], 0, COLUMNS[1][2], 48, 33, WHITE, SANS),
			to = text(line, COLUMNS[2][1], 0, COLUMNS[2][2], 48, 33, WHITE, SANS),
			wait = wait,
		}
	end
	local belt = box(gui, HEIGHT * DOTS - 58, 58, rgb(30, 14, 4))
	local running = text(belt, 0, 0, 4000, 58, 32, AMBER, LED)
	running.TextTruncate = Enum.TextTruncate.None
	return { title = title, clock = clock, heads = heads, rows = rows, running = running }
end

local function part(size: Vector3, at: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanTouch, p.CanQuery = true, false, false
	p.Size, p.CFrame, p.Color = size, at, color
	p.Material = Enum.Material.Metal
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function LayarHalte.build(timeline: Config.Timeline, parent: Instance)
	for _, leg in timeline.legs do
		local along = ALONG
		for _, stop in Config.stops do
			if stop.id == leg.stop then
				along = stop.screen or ALONG
			end
		end
		-- left of the way it drives, looking at the road
		local x, z, dx, dz = PathLine.at(timeline.line, (leg.from + along) % timeline.line.length)
		local spot = Vector3.new(x + dz * BEHIND, 0.5, z - dx * BEHIND)
		local frame = CFrame.lookAt(spot, spot - Vector3.new(dz, 0, -dx))
		local model = Instance.new("Model")
		model.Name = "Halte_" .. leg.stop
		for _, side in { -1, 1 } do
			part(Vector3.new(0.4, 9.6, 0.4), frame * CFrame.new(side * (WIDTH / 2 - 1), 4.8, 0), STEEL, model)
		end
		part(Vector3.new(WIDTH + 0.7, HEIGHT + 0.7, 0.7), frame * CFrame.new(0, 8.2, 0), STEEL, model)
		part(Vector3.new(WIDTH + 1.4, 0.3, 1.9), frame * CFrame.new(0, 11.8, 0), rgb(168, 69, 47), model)
		local panel = part(Vector3.new(WIDTH, HEIGHT, 0.8), frame * CFrame.new(0, 8.2, 0), BLACK, model)
		table.insert(screens, {
			stop = leg.stop,
			at = panel.Position,
			faces = { face(panel, Enum.NormalId.Front), face(panel, Enum.NormalId.Back) },
		})
		model.Parent = parent
	end
end

-- Four times a second: the rows. `clock` is the time of the village.
function LayarHalte.refresh(timeline: Config.Timeline, now: number, clock: string)
	local camera, lang = Workspace.CurrentCamera, Language.current()
	for _, screen in screens do
		if camera and (camera.CFrame.Position - screen.at).Magnitude < FAR then
			local list = Config.arrivals(timeline, screen.stop, now)
			for _, side in screen.faces do
				side.title.Text = Strings.get(lang, "layar_title", "@angkot_" .. screen.stop)
				side.clock.Text = clock
				for index, key in { "layar_car", "layar_to", "layar_wait" } do
					side.heads[index].Text = Strings.get(lang, key)
				end
				for index, row in side.rows do
					local arrival = list[index]
					row.car.Text = Strings.get(lang, "layar_plate", arrival.car)
					row.to.Text = Strings.get(lang, "angkot_" .. arrival.to)
					row.wait.Text = if arrival.seconds < 1
						then Strings.get(lang, "layar_now")
						else Strings.get(lang, "layar_seconds", math.ceil(arrival.seconds))
					row.wait.TextColor3 = if arrival.seconds < 1 then GREEN else AMBER
				end
				side.running.Text = Strings.get(lang, "layar_running")
			end
		end
	end
end

-- Every frame: the running text of the screens nearby.
function LayarHalte.run()
	local camera = Workspace.CurrentCamera
	local wide = WIDTH * DOTS
	for _, screen in screens do
		if camera and (camera.CFrame.Position - screen.at).Magnitude < FAR then
			for _, side in screen.faces do
				local whole = math.max(1, side.running.TextBounds.X) + wide
				side.running.Position = UDim2.fromOffset(wide - (os.clock() * PACE) % whole, 0)
			end
		end
	end
end

return LayarHalte
