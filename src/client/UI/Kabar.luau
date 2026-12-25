--!strict
-- Kabar: the one place where the game tells the player something. A column on the right under the bag and the phone:
--   pin    what is going on now and stays until it is over (the guard in the yard); red ones beat like an alarm
--   news   the village television: somebody else's raid, with a running line; gone by itself
--   push   everything else, sorted by how urgent it is (Shared/Config/Kabar); a repeat counts up instead of piling up
-- UI/Hud passes every server notice here, and Theme.toast ends here too.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Kabar)

local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local ToastPolicy = require(script.Parent.ToastPolicy)

local Kabar = {}

export type Pin = {
	level: string,
	icon: string,
	title: string,
	text: string?,
	progress: number?, -- 0 to 1
}
type Entry = { holder: Frame, label: TextLabel, token: number, level: string }

local column: Frame? = nil
local top = 96
local notes: { ToastPolicy.Toast } = {}
local shown: { [ToastPolicy.Toast]: Entry } = {}
local pins: {
	[string]: { holder: Frame, card: Frame, title: TextLabel, text: TextLabel, fill: Frame, track: Frame, level: string },
} =
	{}
local serial = 0

local function width(): number
	return if Kit.mode() == "compact" then 244 else 306
end

-- fill, words, edge
local function look(level: string): (Color3, Color3, Color3)
	if level == "bahaya" then
		return Theme.merah, Theme.paper, Theme.kunyit
	elseif level == "penting" then
		return Kit.boldColor("take"), Theme.ink, Theme.ink
	elseif level == "untung" then
		return Kit.color("buy"), Theme.ink, Theme.ink
	elseif level == "gagal" then
		return Theme.paper, Theme.inkSoft, Theme.inkSoft
	end
	return Theme.paper, Theme.ink, Theme.ink
end

local function ensure(): Frame
	local existing = column
	if existing and existing.Parent then
		return existing
	end
	local gui = Theme.screenGui("Kabar", 60)
	local made = Theme.new("Frame", {
		Name = "Column",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, top),
		Size = UDim2.new(0, width(), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 6),
		}),
	})
	column = made
	return made
end

function Kabar.setTop(y: number)
	top = y
	if column then
		column.Position = UDim2.new(1, -10, 0, y)
	end
end

-- Slides in from the edge; the holder keeps its place in the column.
local function slideIn(card: Frame)
	card.Position = UDim2.new(1.15, 0, 0, 0)
	TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(),
	}):Play()
end

local function slideOut(holder: Frame)
	local card = holder:FindFirstChild("Card")
	if card and card:IsA("Frame") then
		TweenService:Create(card, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(1.15, 0, 0, 0),
		}):Play()
	end
	task.delay(0.17, function()
		holder:Destroy()
	end)
end

local function shell(level: string, height: number, order: number, fill: Color3, edge: Color3): (Frame, Frame)
	local holder = Theme.new("Frame", {
		Name = "Note_" .. level,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		Parent = ensure(),
	})
	local card = Theme.new("Frame", {
		Name = "Card",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = fill,
		BorderSizePixel = 0,
		Parent = holder,
	}, {
		Theme.corner(nil, 12),
		Theme.new("UIStroke", { Name = "Edge", Color = edge, Thickness = if level == "bahaya" then 3 else 2 }),
	})
	return holder, card
end

local function sort(level: string): number
	serial += 1
	return (Config.order[level] or 5) * 10000 - serial % 10000 -- urgent first, then the newest
end

local function drop(note: ToastPolicy.Toast)
	local entry = shown[note]
	shown[note] = nil
	local index = table.find(notes, note)
	if index then
		table.remove(notes, index)
	end
	if entry then
		slideOut(entry.holder)
	end
end

export type Options = { level: string?, icon: string?, color: Color3? }

function Kabar.push(text: string, options: Options?)
	local opts: Options = options or {}
	local level = opts.level or "kabar"
	local previous = notes
	local note
	notes, note = ToastPolicy.push(notes, text)
	for _, old in previous do
		if not table.find(notes, old) then
			drop(old)
		end
	end
	local entry = shown[note]
	if not entry then
		local fill, words, edge = look(level)
		if opts.color then
			fill, words = opts.color, Theme.contrastText(opts.color)
		end
		local big = level == "bahaya" or level == "penting"
		local wide = width() - 54
		local size = if big then 16 else 15
		local bounds = game:GetService("TextService")
			:GetTextSize(text .. "  x9", size, Theme.font, Vector2.new(wide - 8, 200))
		local height = math.max(if big then 46 else 38, bounds.Y + 16)
		local holder, card = shell(level, height, sort(level), fill, edge)
		Icons.make(opts.icon or Config.icons[level] or "report", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(if big then 32 else 26, if big then 32 else 26),
			Parent = card,
		})
		local label = Kit.text("body", {
			Name = "Text",
			Position = UDim2.fromOffset(46, 0),
			Size = UDim2.new(1, -54, 1, 0),
			Text = "",
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextColor3 = words,
			Parent = card,
		})
		label.TextSize = size
		if big then
			label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		end
		slideIn(card)
		entry = { holder = holder, label = label, token = 0, level = level }
		shown[note] = entry
	end
	entry.label.Text = ToastPolicy.display(note)
	entry.token += 1
	local token = entry.token
	task.delay(Config.seconds[level] or 3.5, function()
		if shown[note] == entry and entry.token == token then
			drop(note)
		end
	end)
end

function Kabar.unpin(id: string)
	local pin = pins[id]
	pins[id] = nil
	if pin then
		slideOut(pin.holder)
	end
end

function Kabar.pin(id: string, props: Pin)
	local pin = pins[id]
	if pin and pin.level ~= props.level then
		pin.holder:Destroy()
		pins[id] = nil
		pin = nil
	end
	local fill, words, edge = look(props.level)
	if not pin then
		local holder, card = shell(props.level, 74, 0, fill, edge)
		Icons.make(props.icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 9, 0.5, 0),
			Size = UDim2.fromOffset(46, 46),
			Parent = card,
		})
		local title = Theme.new("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(64, 7),
			Size = UDim2.new(1, -72, 0, 22),
			Font = Theme.displayFont,
			TextSize = 19,
			TextColor3 = words,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		local text = Kit.text("body", {
			Name = "Text",
			Position = UDim2.fromOffset(64, 28),
			Size = UDim2.new(1, -72, 0, 24),
			Text = "",
			TextColor3 = words,
			Parent = card,
		})
		local track = Theme.new("Frame", {
			Name = "Track",
			Position = UDim2.new(0, 64, 1, -17),
			Size = UDim2.new(1, -76, 0, 9),
			BackgroundColor3 = Theme.ink,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = card,
		}, { Theme.corner(nil, 999) })
		local bar = Theme.new(
			"Frame",
			{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.kunyit, BorderSizePixel = 0, Parent = track }
		)
		slideIn(card)
		pin =
			{ holder = holder, card = card, title = title, text = text, fill = bar, track = track, level = props.level }
		pins[id] = pin
	end
	pin.title.Text = props.title
	pin.text.Text = props.text or ""
	pin.track.Visible = props.progress ~= nil
	pin.fill.Size = UDim2.fromScale(math.clamp(props.progress or 0, 0, 1), 1)
	pin.holder.Size = UDim2.new(1, 0, 0, if props.progress then 74 else 58)
end

-- The village television. `line` runs along the foot of the card.
function Kabar.news(props: { header: string, live: string, title: string, text: string, line: string }, seconds: number)
	Kabar.unpin("news")
	local holder, card = shell("bahaya", 138, 1, Theme.paper, Theme.ink)
	local head = Theme.new("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Theme.merah,
		BorderSizePixel = 0,
		Parent = card,
	}, { Theme.corner(nil, 12) })
	Theme.new(
		"Frame",
		{
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundColor3 = Theme.merah,
			BorderSizePixel = 0,
			Parent = head,
		}
	)
	Kit.outlined({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -90, 1, 0),
		Text = props.header,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = head,
	})
	local live = Kit.text("caption", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(58, 20),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.paper,
		Text = props.live,
		TextColor3 = Theme.merah,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		Parent = head,
	})
	live.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	Theme.corner(live, 999)
	local screen = Theme.new("Frame", {
		Position = UDim2.fromOffset(10, 42),
		Size = UDim2.fromOffset(62, 62),
		BackgroundColor3 = Theme.indigo,
		BorderSizePixel = 0,
		Parent = card,
	}, { Theme.corner(nil, 10) })
	local lamp = Icons.make("sus", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		Parent = screen,
	})
	local title = Kit.text("rowTitle", {
		Position = UDim2.fromOffset(82, 42),
		Size = UDim2.new(1, -92, 0, 40),
		Text = props.title,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	title.TextSize = 16
	Kit.text("body", {
		Position = UDim2.fromOffset(82, 82),
		Size = UDim2.new(1, -92, 0, 22),
		Text = props.text,
		TextColor3 = Theme.inkSoft,
		Parent = card,
	})
	local belt = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Theme.kunyit,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	})
	local running = Kit.text("caption", {
		Size = UDim2.new(0, 900, 1, 0),
		Text = props.line,
		TextTruncate = Enum.TextTruncate.None,
		Parent = belt,
	})
	running.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	pins.news =
		{ holder = holder, card = card, title = title, text = running, fill = belt, track = belt, level = "news" }
	slideIn(card)
	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if not holder.Parent then
			connection:Disconnect()
			return
		end
		local t = os.clock() - started
		running.Position = UDim2.new(1, -((t * 70) % (running.TextBounds.X + belt.AbsoluteSize.X)), 0, 0)
		live.BackgroundTransparency = if t % 1 < 0.6 then 0 else 0.5
		lamp.Rotation = math.sin(t * 9) * 8
	end)
	task.delay(seconds, function()
		if pins.news and pins.news.holder == holder then
			Kabar.unpin("news")
		end
	end)
end

function Kabar.mount()
	ensure()
	Theme.onToast(function(text: string, color: Color3?)
		Kabar.push(text, { color = color })
	end, Kabar.setTop)
	-- what is dangerous now beats like an alarm
	RunService.RenderStepped:Connect(function()
		for _, pin in pins do
			if pin.level == "bahaya" then
				local edge = pin.card:FindFirstChild("Edge")
				if edge and edge:IsA("UIStroke") then
					edge.Thickness = 3 + math.abs(math.sin(os.clock() * 4)) * 2.5
				end
			end
		end
	end)
end

return Kabar
