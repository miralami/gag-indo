--!strict
-- Kit: the redesigned UI building blocks (DECISIONS D20, docs/v2/visual/UI_REDESIGN_PLAN.md).
-- Every list in the phone panel and the seed shop is built from these, so type sizes, button
-- colours and row layout come out the same everywhere. Tokens live in Shared.Config.Visuals.kit.
--
--   Kit.mode()                     "compact" (landscape phone) or "regular"
--   Kit.text(role, props)          fixed-size label for a type role (title, section, body, ...)
--   Kit.button(kind, props)        primary | reward | secondary | risky | disabled | locked
--   Kit.row(props)                 icon, title, subtitle, value, caption, action, stripe
--   Kit.section(parent, text, order, icon)
--   Kit.empty(parent, order, icon, title, reason)
--   Kit.chip(props), Kit.progress(props), Kit.list(parent, name)

local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Visuals = require(Shared.Config.Visuals)
local Icons = require(script.Parent.Icons)
local Theme = require(script.Parent.Theme)

local Kit = {}

-- Kit buttons draw their own focus (pressed face, halo), so Roblox's default cyan selection box is
-- replaced by one shared, invisible image (design audit 2026-12-11).
local NO_SELECTION = Instance.new("Frame")
NO_SELECTION.Name = "NoSelectionImage"
NO_SELECTION.BackgroundTransparency = 1
NO_SELECTION.BorderSizePixel = 0
NO_SELECTION.Size = UDim2.fromScale(1, 1)

function Kit.plainSelection(button: GuiObject)
	button.SelectionImageObject = NO_SELECTION
end

local K = Visuals.kit

local function color(name: string): Color3
	local hex = Visuals.palette[name] or K.surface[name] or K.bold.colors[name]
	return Color3.fromHex(hex or Visuals.palette.kertas)
end
Kit.color = color

function Kit.mode(): string
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 768
	return Visuals.kitMode(height)
end

function Kit.size(key: string): number
	return K.size[Kit.mode()][key]
end

function Kit.typeSize(role: string): number
	return K.type[Kit.mode()][role]
end

local FONT_FOR_ROLE = {
	title = Theme.displayFont,
	section = Theme.displayFont,
	hud = Theme.displayFont,
}

local WEIGHT_FOR_ROLE = {
	rowTitle = Enum.FontWeight.Bold,
	button = Enum.FontWeight.ExtraBold,
	caption = Enum.FontWeight.SemiBold,
	body = Enum.FontWeight.SemiBold,
}

-- A label at the exact size of its role. No TextScaled: rows in one list must match.
function Kit.text(role: string, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.TextScaled = false
	label.TextSize = Kit.typeSize(role)
	label.TextColor3 = Theme.ink
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	local display = FONT_FOR_ROLE[role]
	if display then
		label.Font = display
	else
		label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, WEIGHT_FOR_ROLE[role] or Enum.FontWeight.SemiBold)
	end
	for key, value in props do
		if key ~= "Parent" then
			(label :: any)[key] = value
		end
	end
	label.Parent = props.Parent
	return label
end

local function corner(parent: Instance, radius: number)
	Theme.corner(parent, radius)
end

local function stroke(parent: Instance, thickness: number, transparency: number?, dashed: boolean?)
	local s = Instance.new("UIStroke")
	s.Color = Theme.ink
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	if dashed then
		s:SetAttribute("Dashed", true)
	end
	return s
end

-- Button kinds change after build (a quest becomes claimable): restyle in place.
local function paint(button: TextButton, kind: string)
	local spec = K.buttons[kind] or K.buttons.secondary
	button.BackgroundColor3 = color(spec.fill)
	button.TextColor3 = color(spec.text)
	local inactive = kind == "disabled" or kind == "locked"
	button.BackgroundTransparency = if kind == "disabled" then 0.25 else 0
	button.AutoButtonColor = not inactive
	button.Active = not inactive
	button:SetAttribute("Kind", kind)
	local shadow = button.Parent and button.Parent:FindFirstChild("Shadow")
	if shadow and shadow:IsA("Frame") then
		shadow.Visible = not inactive
	end
	local s = button:FindFirstChildOfClass("UIStroke")
	if s then
		s.Transparency = if inactive then 0.45 else 0
	end
end
Kit.paint = paint

-- A button with a hard 3 px ink shadow under it. Returns the holder (size/position it) and the
-- TextButton (connect Activated, read Kind). Pressing moves the face down 2 px.
function Kit.button(kind: string, props: { [string]: any }): (Frame, TextButton)
	local holder = Instance.new("Frame")
	holder.Name = props.Name or "Button"
	holder.BackgroundTransparency = 1
	holder.Size = props.Size or UDim2.fromOffset(Kit.size("buttonW"), Kit.size("button"))
	holder.Position = props.Position or UDim2.new()
	holder.AnchorPoint = props.AnchorPoint or Vector2.zero
	holder.LayoutOrder = props.LayoutOrder or 0

	local depth = K.shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BorderSizePixel = 0
	shadow.BackgroundColor3 = Theme.ink
	shadow.Position = UDim2.fromOffset(0, depth)
	shadow.Size = UDim2.new(1, 0, 1, -depth)
	shadow.Parent = holder
	corner(shadow, K.radius.button)

	local button = Instance.new("TextButton")
	button.Name = "Face"
	button.BorderSizePixel = 0
	button.Size = UDim2.new(1, 0, 1, -depth)
	button.Text = props.Text or ""
	button.TextScaled = false
	button.TextSize = Kit.typeSize("button")
	button.TextWrapped = true
	button.TextTruncate = Enum.TextTruncate.AtEnd
	button.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	button.ZIndex = shadow.ZIndex + 1
	button.Parent = holder
	Kit.plainSelection(button)
	corner(button, K.radius.button)
	stroke(button, K.outline)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = button

	if props.Icon then
		pad.PaddingLeft = UDim.new(0, 30)
		local icon = Icons.make(props.Icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -24, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			Parent = button,
		})
		icon.ZIndex = button.ZIndex + 1
	end

	local base = button.Position
	button.MouseButton1Down:Connect(function()
		if button.Active then
			button.Position = base + UDim2.fromOffset(0, 2)
		end
	end)
	local function release()
		button.Position = base
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)

	holder.Parent = props.Parent
	paint(button, kind)
	return holder, button
end

-- Round icon-only button for the panel header (close, settings, back). 44 px minimum.
function Kit.iconButton(iconText: string, props: { [string]: any }): TextButton
	local size = math.max(44, Kit.size("header") - 8)
	local button = Instance.new("TextButton")
	button.Name = props.Name or "IconButton"
	button.Size = UDim2.fromOffset(size, size)
	button.Position = props.Position or UDim2.new()
	button.AnchorPoint = props.AnchorPoint or Vector2.zero
	button.BackgroundColor3 = Theme.paper
	button.TextColor3 = Theme.ink
	button.Text = iconText
	button.Font = Theme.displayFont
	button.TextSize = math.floor(size * 0.5)
	button.AutoButtonColor = true
	corner(button, math.floor(size / 2))
	stroke(button, K.outline)
	button.Parent = props.Parent
	Kit.plainSelection(button)
	return button
end

-- A small rounded pill: price trend, stock, risk, state.
function Kit.chip(props: { [string]: any }): Frame
	local fill = props.Fill or Theme.paper
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Chip"
	frame.BackgroundColor3 = fill
	frame.BorderSizePixel = 0
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.Size = UDim2.fromOffset(0, props.Height or 24)
	frame.Position = props.Position or UDim2.new()
	frame.AnchorPoint = props.AnchorPoint or Vector2.zero
	frame.LayoutOrder = props.LayoutOrder or 0
	corner(frame, 12)
	stroke(frame, 1.5, 0.3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = frame
	local label = Kit.text("caption", {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Text = props.Text or "",
		TextColor3 = props.TextColor or Theme.contrastText(fill),
		TextTruncate = Enum.TextTruncate.None,
		Parent = frame,
	})
	label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	frame.Parent = props.Parent
	return frame
end

-- A thin progress bar (quests, storehouse, sack). `value`/`max` are clamped.
function Kit.progress(props: { [string]: any }): Frame
	local track = Instance.new("Frame")
	track.Name = props.Name or "Progress"
	track.BackgroundColor3 = color("paper2")
	track.BorderSizePixel = 0
	track.Size = props.Size or UDim2.new(1, 0, 0, 6)
	track.Position = props.Position or UDim2.new()
	track.AnchorPoint = props.AnchorPoint or Vector2.zero
	track.LayoutOrder = props.LayoutOrder or 0
	corner(track, 3)
	local max = math.max(1, props.max or 1)
	local ratio = math.clamp((props.value or 0) / max, 0, 1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = props.Fill or color(K.buttons.primary.fill)
	fill.Size = UDim2.fromScale(ratio, 1)
	fill.Parent = track
	corner(fill, 3)
	track.Parent = props.Parent
	return track
end

-- Section header: icon + display text, the only place besides titles that uses the display font.
function Kit.section(parent: Instance, text: string, order: number, iconName: string?): Frame
	local iconSize = Kit.size("sectionIcon")
	local height = math.max(iconSize, Kit.typeSize("section")) + 8
	local row = Instance.new("Frame")
	row.Name = "Section"
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, height)
	local offset = 0
	if iconName then
		Icons.make(iconName, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(iconSize, iconSize),
			Parent = row,
		})
		offset = iconSize + 8
	end
	Kit.text("section", {
		Name = "Label",
		Position = UDim2.fromOffset(offset, 0),
		Size = UDim2.new(1, -offset, 1, 0),
		Text = text,
		TextColor3 = Theme.merah,
		Parent = row,
	})
	row.Parent = parent
	return row
end

export type RowAction = {
	kind: string,
	text: string,
	icon: string?,
	onClick: (() -> ())?,
	width: number?,
}

export type RowProps = {
	parent: Instance,
	order: number,
	icon: string?,
	title: string,
	subtitle: string?,
	subtitleColor: Color3?,
	value: string?,
	caption: string?,
	chip: { text: string, fill: Color3? }?,
	action: RowAction?,
	action2: RowAction?,
	stripe: string?,
	progress: { value: number, max: number }?,
}

-- The one list row: [icon] [title / subtitle] [value / caption] [action]. Returns the row and
-- its buttons so callers can wire Activated or repaint the kind later.
function Kit.row(props: RowProps): (Frame, TextButton?, TextButton?)
	local h = Kit.size("row")
	local iconSize = Kit.size("icon")
	local pad = 8
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.LayoutOrder = props.order
	row.Size = UDim2.new(1, 0, 0, h)
	row.BackgroundColor3 = color("paper3")
	row.BorderSizePixel = 0
	corner(row, K.radius.card)
	stroke(row, 1.5, 0.6)

	if props.stripe then
		local stripe = Instance.new("Frame")
		stripe.Name = "Stripe"
		stripe.BorderSizePixel = 0
		stripe.BackgroundColor3 = color(K.stripes[props.stripe] or "kunyit")
		stripe.Size = UDim2.new(0, 6, 1, -12)
		stripe.Position = UDim2.fromOffset(3, 6)
		stripe.Parent = row
		corner(stripe, 3)
	end

	local left = pad + (if props.stripe then 6 else 0)
	if props.icon then
		local well = Instance.new("Frame")
		well.Name = "IconWell"
		well.BackgroundColor3 = color("paper2")
		well.BorderSizePixel = 0
		well.AnchorPoint = Vector2.new(0, 0.5)
		well.Position = UDim2.new(0, left, 0.5, 0)
		well.Size = UDim2.fromOffset(iconSize, iconSize)
		well.Parent = row
		corner(well, 10)
		Icons.make(props.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(iconSize - 8, iconSize - 8),
			Parent = well,
		})
		left += iconSize + pad
	end

	-- Right side: action buttons, then the value column.
	local right = pad
	local buttons: { TextButton } = {}
	for _, action in { props.action2, props.action } do
		if action then
			local width = action.width or Kit.size("buttonW")
			local holder, button = Kit.button(action.kind, {
				Text = action.text,
				Icon = action.icon,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -right, 0.5, 1),
				Size = UDim2.fromOffset(width, Kit.size("button")),
				Parent = row,
			})
			holder.Name = "Action"
			if action.onClick then
				local click = action.onClick
				button.Activated:Connect(function()
					if button.Active then
						click()
					end
				end)
			end
			table.insert(buttons, 1, button)
			right += width + 6
		end
	end

	local valueWidth = 0
	if props.value or props.chip then
		valueWidth = if Kit.mode() == "compact" then 84 else 130
		local column = Instance.new("Frame")
		column.Name = "Value"
		column.BackgroundTransparency = 1
		column.AnchorPoint = Vector2.new(1, 0)
		column.Position = UDim2.new(1, -right, 0, 0)
		column.Size = UDim2.new(0, valueWidth, 1, 0)
		column.Parent = row
		if props.value then
			local value = Kit.text("rowTitle", {
				Name = "Text",
				Size = UDim2.new(1, 0, if props.caption or props.chip then 0.55 else 1, 0),
				Text = props.value,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextYAlignment = if props.caption or props.chip
					then Enum.TextYAlignment.Bottom
					else Enum.TextYAlignment.Center,
				Parent = column,
			})
			value.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		end
		if props.chip then
			Kit.chip({
				Text = props.chip.text,
				Fill = props.chip.fill,
				Height = 22,
				AnchorPoint = Vector2.new(1, if props.value then 0 else 0.5),
				Position = if props.value then UDim2.new(1, 0, 0.58, 0) else UDim2.new(1, 0, 0.5, 0),
				Parent = column,
			})
		elseif props.caption then
			Kit.text("caption", {
				Name = "Caption",
				Position = UDim2.fromScale(0, 0.55),
				Size = UDim2.new(1, 0, 0.45, 0),
				Text = props.caption,
				TextColor3 = Theme.inkSoft,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextYAlignment = Enum.TextYAlignment.Top,
				Parent = column,
			})
		end
		right += valueWidth + 6
	end

	-- Middle: title and subtitle (or a progress bar under the title).
	local middle = Instance.new("Frame")
	middle.Name = "Text"
	middle.BackgroundTransparency = 1
	middle.Position = UDim2.fromOffset(left, 0)
	middle.Size = UDim2.new(1, -(left + right), 1, 0)
	middle.Parent = row
	local hasSecond = props.subtitle ~= nil or props.progress ~= nil
	local both = props.subtitle ~= nil and props.progress ~= nil -- the words under the title, the bar along the foot
	Kit.text("rowTitle", {
		Name = "Title",
		Size = UDim2.new(1, 0, if both then 0.44 elseif hasSecond then 0.52 else 1, 0),
		Text = props.title,
		TextYAlignment = if hasSecond then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
		Parent = middle,
	})
	if props.progress then
		Kit.progress({
			value = props.progress.value,
			max = props.progress.max,
			Position = if both then UDim2.new(0, 0, 1, -11) else UDim2.new(0, 0, 0.62, 0),
			Size = UDim2.new(1, -8, 0, 6),
			Parent = middle,
		})
	end
	if props.subtitle then
		Kit.text("caption", {
			Name = "Subtitle",
			Position = UDim2.fromScale(0, if both then 0.44 else 0.56),
			Size = UDim2.new(1, 0, if both then 0.34 else 0.44, 0),
			Text = props.subtitle,
			TextColor3 = props.subtitleColor or Theme.inkSoft,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = middle,
		})
	end

	row.Parent = props.parent
	return row, buttons[1], buttons[2]
end

-- Empty state: a faded icon, one display line, one reason line. Never a bare sentence.
function Kit.empty(parent: Instance, order: number, iconName: string?, title: string, reason: string?): Frame
	local h = Kit.size("row") + 24
	local box = Instance.new("Frame")
	box.Name = "Empty"
	box.LayoutOrder = order
	box.BackgroundColor3 = color("paper2")
	box.BackgroundTransparency = 0.4
	box.BorderSizePixel = 0
	box.Size = UDim2.new(1, 0, 0, h)
	corner(box, K.radius.card)
	local left = 12
	if iconName then
		local size = h - 24
		local icon = Icons.make(iconName, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(size, size),
			Parent = box,
		})
		if icon:IsA("ImageLabel") then
			icon.ImageTransparency = 0.35
		end
		left += size + 12
	end
	Kit.text("rowTitle", {
		Name = "Title",
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -(left + 12), if reason then 0.52 else 1, 0),
		Text = title,
		TextYAlignment = if reason then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
		Parent = box,
	})
	if reason then
		Kit.text("caption", {
			Name = "Reason",
			Position = UDim2.new(0, left, 0.56, 0),
			Size = UDim2.new(1, -(left + 12), 0.44, 0),
			Text = reason,
			TextColor3 = Theme.inkSoft,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = box,
		})
	end
	box.Parent = parent
	return box
end

-- A short hint card (tips, warnings) under a section, not a lone centred line.
function Kit.hint(parent: Instance, order: number, text: string): Frame
	local box = Instance.new("Frame")
	box.Name = "Hint"
	box.LayoutOrder = order
	box.BackgroundColor3 = Theme.malam
	box.BackgroundTransparency = 0.88
	box.BorderSizePixel = 0
	box.Size = UDim2.new(1, 0, 0, Kit.typeSize("body") * 2 + 16)
	corner(box, K.radius.card)
	Kit.text("body", {
		Name = "Text",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Text = text,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Parent = box,
	})
	box.Parent = parent
	return box
end

-- A scrolling list page with the kit gaps.
function Kit.list(parent: Instance, name: string): ScrollingFrame
	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 6
	page.ScrollBarImageColor3 = Theme.inkSoft
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.CanvasSize = UDim2.new()
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Kit.size("rowGap"))
	layout.Parent = page
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 16)
	pad.Parent = page
	page.Parent = parent
	return page
end

-- Short open animation for panels (160 ms rise and fade).
function Kit.open(frame: GuiObject)
	local target = frame.Position
	frame.Position = target + UDim2.fromOffset(0, 16)
	TweenService:Create(frame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = target,
	}):Play()
end

---------------------------------------------------------------- bold ("Pasar Pagi + bold")
-- Tokens: Visuals.kit.bold (mockups/toko_bold_v4.html). Fonts: Bowlby One is not a Roblox font, so
-- display text uses the game's display face (LuckiestGuy); Baloo 2 maps to Nunito ExtraBold.

local BOLD = K.bold

local function boldColor(name: string): Color3
	return Color3.fromHex(BOLD.colors[name] or BOLD.colors.cream)
end
Kit.boldColor = boldColor

local function inkStroke(parent: Instance, thickness: number, colorName: string?)
	local s = Instance.new("UIStroke")
	s.Color = boldColor(colorName or "ink")
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

-- A hard shadow: a second frame of the same shape, pushed down, behind the face.
local function hardShadow(holder: Instance, radius: number, depth: number, colorName: string?): Frame
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BorderSizePixel = 0
	shadow.BackgroundColor3 = boldColor(colorName or "ink")
	shadow.Position = UDim2.fromOffset(0, depth)
	shadow.Size = UDim2.new(1, 0, 1, -depth)
	shadow.ZIndex = 1
	shadow.Parent = holder
	corner(shadow, radius)
	return shadow
end

-- Display text with a thick ink outline (the mockup's text-shadow ring).
function Kit.outlined(props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Theme.displayFont
	label.TextScaled = false
	label.TextColor3 = props.TextColor3 or boldColor("cream")
	for key, value in props do
		if key ~= "Parent" and key ~= "Outline" then
			(label :: any)[key] = value
		end
	end
	local s = Instance.new("UIStroke")
	s.Color = boldColor("ink")
	s.Thickness = props.Outline or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = label
	label.Parent = props.Parent
	return label
end

-- A gold coin: ring, darker rim, a small highlight.
function Kit.coin(size: number, props: { [string]: any }): Frame
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.Size = UDim2.fromOffset(size, size)
	coin.Position = props.Position or UDim2.new()
	coin.AnchorPoint = props.AnchorPoint or Vector2.zero
	coin.LayoutOrder = props.LayoutOrder or 0
	coin.BackgroundColor3 = boldColor(props.Fill or "coin")
	coin.BorderSizePixel = 0
	corner(coin, math.floor(size / 2))
	inkStroke(coin, 2, props.Rim or "coinDeep")
	coin.Parent = props.Parent
	return coin
end

-- The dark price pill with a coin: "(o) 120".
function Kit.pricePill(text: string, props: { [string]: any }): Frame
	local h = props.Height or 26
	local pill = Instance.new("Frame")
	pill.Name = "Price"
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, h)
	pill.Position = props.Position or UDim2.new()
	pill.AnchorPoint = props.AnchorPoint or Vector2.zero
	pill.LayoutOrder = props.LayoutOrder or 0
	pill.BackgroundColor3 = boldColor(props.Fill or "ink")
	pill.BorderSizePixel = 0
	corner(pill, math.floor(h / 2))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 3)
	pad.PaddingRight = UDim.new(0, 11)
	pad.Parent = pill
	Kit.coin(h - 8, { LayoutOrder = 1, Fill = props.CoinFill, Rim = props.CoinRim, Parent = pill })
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.LayoutOrder = 2
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, h)
	label.Text = text
	label.TextSize = props.TextSize or Kit.typeSize("rowTitle")
	label.TextColor3 = boldColor(props.TextColor or "coinHi")
	label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	label.Parent = pill
	pill.Parent = props.Parent
	return pill
end

-- The same meaning colours as Kit.button (Visuals.kit.buttons): buy = primary, take = reward.
local BOLD_BUTTON = {
	buy = { fill = K.buttons.primary.fill, text = K.buttons.primary.text, shadow = "ink" },
	take = { fill = K.buttons.reward.fill, text = K.buttons.reward.text, shadow = "ink" },
	risky = { fill = K.buttons.risky.fill, text = K.buttons.risky.text, shadow = "ink" },
	locked = { fill = K.buttons.locked.fill, text = K.buttons.locked.text, shadow = "lockedInk" },
	disabled = { fill = K.buttons.disabled.fill, text = K.buttons.disabled.text, shadow = "lockedInk" },
}

-- The chunky 3D button: 3 px ink border, a 5 px hard shadow under it, display-font label.
-- One colour, one meaning: buy = green, take (money or reward in) = yellow, risky = red.
function Kit.boldButton(kind: string, props: { [string]: any }): (Frame, TextButton)
	local spec = BOLD_BUTTON[kind] or BOLD_BUTTON.buy
	local depth = BOLD.buttonShadow
	local holder = Instance.new("Frame")
	holder.Name = props.Name or "BoldButton"
	holder.BackgroundTransparency = 1
	holder.Size = props.Size or UDim2.new(1, 0, 0, 44)
	holder.Position = props.Position or UDim2.new()
	holder.AnchorPoint = props.AnchorPoint or Vector2.zero
	holder.LayoutOrder = props.LayoutOrder or 0
	hardShadow(holder, BOLD.buttonRadius, depth, spec.shadow)
	local button = Instance.new("TextButton")
	button.Name = "Face"
	button.Size = UDim2.new(1, 0, 1, -depth)
	button.BackgroundColor3 = boldColor(spec.fill)
	button.BorderSizePixel = 0
	button.AutoButtonColor = kind ~= "locked" and kind ~= "disabled"
	button.Active = kind ~= "locked" and kind ~= "disabled"
	button.Text = props.Text or ""
	button.TextColor3 = boldColor(spec.text)
	button.Font = Theme.displayFont
	button.TextSize = props.TextSize or Kit.typeSize("button")
	button.TextScaled = false
	button.TextWrapped = true
	button.ZIndex = 2
	button.Parent = holder
	Kit.plainSelection(button)
	corner(button, BOLD.buttonRadius)
	inkStroke(button, BOLD.buttonStroke, spec.shadow)
	button:SetAttribute("Kind", kind)
	local base = button.Position
	button.MouseButton1Down:Connect(function()
		if button.Active then
			button.Position = base + UDim2.fromOffset(0, 3)
		end
	end)
	button.MouseButton1Up:Connect(function()
		button.Position = base
	end)
	button.MouseLeave:Connect(function()
		button.Position = base
	end)
	if props.onClick then
		local click = props.onClick
		button.Activated:Connect(function()
			if button.Active then
				click()
			end
		end)
	end
	holder.Parent = props.Parent
	return holder, button
end

export type StickerProps = {
	parent: Instance,
	order: number,
	tilt: number?,
	fill: string?,
	locked: boolean?,
	icon: string,
	iconFill: Color3?,
	name: string,
	sub: string?,
	subColor: string?,
	price: string,
	button: { kind: string, text: string, onClick: (() -> ())? },
	badge: { text: string, fill: string, left: boolean? }?,
}

-- The one way to close a window: the same red X, at least 44 px, top right.
function Kit.closeButton(props: { [string]: any }): TextButton
	local holder, button = Kit.boldButton("risky", {
		Name = "Close",
		Text = "X",
		TextSize = 20,
		AnchorPoint = props.AnchorPoint or Vector2.new(1, 0),
		Position = props.Position or UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(48, 48),
		LayoutOrder = props.LayoutOrder,
		Parent = props.Parent,
	})
	holder.Name = "CloseHolder"
	holder.ZIndex = 5
	button.BackgroundColor3 = Kit.boldColor("genteng")
	button.TextColor3 = Kit.boldColor("cream")
	return button
end

-- A round pill of the top strip (UI/Topbar): a picture and a number or a word. Returns the pill and its label.
function Kit.hudPill(props: { [string]: any }): (TextButton, TextLabel)
	local HUD = K.hud
	local pill = Theme.new("TextButton", {
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.fromOffset(0, HUD.pill),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		Parent = props.Parent,
	}, {
		Theme.corner(nil, K.radius.chip),
		Theme.new("UIStroke", {
			Color = Theme.ink,
			Thickness = HUD.stroke,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Theme.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }),
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 5),
		}),
	})
	Icons.make(props.Icon, { LayoutOrder = 1, Size = UDim2.fromOffset(HUD.icon, HUD.icon), Parent = pill })
	local label = Kit.text("rowTitle", {
		Name = "Label",
		LayoutOrder = 2,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = props.Text or "",
		TextTruncate = Enum.TextTruncate.None,
		Parent = pill,
	})
	label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.Heavy)
	label.TextSize = 18
	Kit.plainSelection(pill)
	return pill, label
end

-- A sticker card (Toko): white ring, hard 7 px shadow, a small tilt, a coloured icon circle,
-- the name in the display face, a status line, the price pill and a 3D button.
function Kit.stickerCard(props: StickerProps): Frame
	local locked = props.locked == true
	local cell = Instance.new("Frame")
	cell.Name = "Card"
	cell.LayoutOrder = props.order
	cell.BackgroundTransparency = 1
	local holder = Instance.new("Frame")
	holder.Name = "Tilt"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.new(1, -12, 1, -14)
	holder.Rotation = props.tilt or 0
	holder.Parent = cell

	local ring = BOLD.cardRing
	hardShadow(holder, BOLD.cardRadius + ring, BOLD.cardShadow, if locked then "lockedInk" else "ink")
	local ringFrame = Instance.new("Frame")
	ringFrame.Name = "Ring"
	ringFrame.BorderSizePixel = 0
	ringFrame.BackgroundColor3 = boldColor(if locked then "lockedFill" else "ring")
	ringFrame.Size = UDim2.new(1, 0, 1, -BOLD.cardShadow)
	ringFrame.ZIndex = 2
	ringFrame.Parent = holder
	corner(ringFrame, BOLD.cardRadius + ring)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BorderSizePixel = 0
	face.BackgroundColor3 = boldColor(if locked then "lockedFill" else props.fill or "card")
	face.Position = UDim2.fromOffset(ring, ring)
	face.Size = UDim2.new(1, -2 * ring, 1, -2 * ring)
	face.ZIndex = 3
	face.Parent = ringFrame
	corner(face, BOLD.cardRadius)
	inkStroke(face, BOLD.cardStroke, if locked then "lockedInk" else "ink")

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 3)
	list.Parent = face
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = face

	local compact = Kit.mode() == "compact"
	local circleSize = if compact then 46 else 56
	local circle = Instance.new("Frame")
	circle.Name = "IconCircle"
	circle.LayoutOrder = 1
	circle.Size = UDim2.fromOffset(circleSize, circleSize)
	circle.BackgroundColor3 = if locked then boldColor("lockedWell") else (props.iconFill or boldColor("cardWarm"))
	circle.BorderSizePixel = 0
	circle.ZIndex = 4
	circle.Parent = face
	corner(circle, math.floor(circleSize / 2))
	inkStroke(circle, 3, if locked then "lockedInk" else "ink")
	local icon = Icons.make(if locked then "lock" else props.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
		ZIndex = 5,
		Parent = circle,
	})
	icon.ZIndex = 5

	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.LayoutOrder = 2
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, if compact then 18 else 22)
	name.Font = Theme.displayFont
	name.TextSize = if compact then 15 else 18
	name.TextColor3 = boldColor(if locked then "lockedInk" else "ink")
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = props.name
	name.ZIndex = 4
	name.Parent = face

	if props.sub then
		local sub = Instance.new("TextLabel")
		sub.Name = "Sub"
		sub.LayoutOrder = 3
		sub.BackgroundTransparency = 1
		sub.Size = UDim2.new(1, 0, 0, 16)
		sub.TextSize = Kit.typeSize("caption")
		sub.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		sub.TextColor3 = boldColor(props.subColor or (if locked then "alert" else "caption"))
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		sub.Text = props.sub
		sub.ZIndex = 4
		sub.Parent = face
	end

	local priceRow = Instance.new("Frame")
	priceRow.Name = "PriceRow"
	priceRow.LayoutOrder = 4
	priceRow.BackgroundTransparency = 1
	priceRow.Size = UDim2.new(1, 0, 0, 26)
	priceRow.ZIndex = 4
	priceRow.Parent = face
	local pill = Kit.pricePill(props.price, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Height = 24,
		TextSize = 14,
		Fill = if locked then "lockedInk" else "ink",
		TextColor = if locked then "lockedFill" else "coinHi",
		CoinFill = if locked then "lockedWell" else nil,
		CoinRim = if locked then "lockedInk" else nil,
		Parent = priceRow,
	})
	pill.ZIndex = 4

	Kit.boldButton(if locked then "locked" else props.button.kind, {
		LayoutOrder = 5,
		Size = UDim2.new(1, -4, 0, if compact then 38 else 42),
		Text = props.button.text,
		TextSize = if compact then 14 else 16,
		onClick = props.button.onClick,
		Parent = face,
	})

	if props.badge then
		local badge = Kit.outlined({
			Name = "Badge",
			Text = props.badge.text,
			TextSize = 14,
			TextColor3 = boldColor("ring"),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			AnchorPoint = Vector2.new(if props.badge.left then 0 else 1, 0),
			Position = if props.badge.left then UDim2.fromOffset(-10, -12) else UDim2.new(1, 10, 0, -12),
			BackgroundTransparency = 0,
			BackgroundColor3 = boldColor(props.badge.fill),
			Rotation = if props.badge.left then -8 else 9,
			ZIndex = 8,
			Parent = holder,
		})
		corner(badge, 10)
		local frameStroke = Instance.new("UIStroke")
		frameStroke.Color = boldColor("ink")
		frameStroke.Thickness = 3
		frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		frameStroke.Parent = badge
		local bpad = Instance.new("UIPadding")
		bpad.PaddingLeft = UDim.new(0, 9)
		bpad.PaddingRight = UDim.new(0, 9)
		bpad.Parent = badge
	end

	cell.Parent = props.parent
	return cell
end

-- The tilted wooden title board with two nail dots and outlined cream text.
function Kit.woodSign(text: string, props: { [string]: any }): Frame
	local compact = Kit.mode() == "compact"
	local h = if compact then 38 else 46
	local holder = Instance.new("Frame")
	holder.Name = "WoodSign"
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.X
	holder.Size = UDim2.fromOffset(0, h + 5)
	holder.Position = props.Position or UDim2.new()
	holder.AnchorPoint = props.AnchorPoint or Vector2.zero
	holder.Rotation = -1.5
	hardShadow(holder, 14, 5)
	local board = Instance.new("Frame")
	board.Name = "Board"
	board.AutomaticSize = Enum.AutomaticSize.X
	board.Size = UDim2.fromOffset(0, h)
	board.BackgroundColor3 = boldColor("wood")
	board.BorderSizePixel = 0
	board.ZIndex = 2
	board.Parent = holder
	corner(board, 14)
	inkStroke(board, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 30)
	pad.PaddingRight = UDim.new(0, 30)
	pad.Parent = board
	local label = Kit.outlined({
		Name = "Text",
		Text = text,
		TextSize = if compact then 24 else 30,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, h),
		ZIndex = 3,
		Outline = 2.5,
		Parent = board,
	})
	for _, side in { -1, 1 } do
		local nail = Instance.new("Frame")
		nail.Name = "Nail"
		nail.Size = UDim2.fromOffset(9, 9)
		nail.AnchorPoint = Vector2.new(0.5, 0.5)
		nail.Position = if side < 0 then UDim2.new(0, -17, 0.5, 0) else UDim2.new(1, 17, 0.5, 0)
		nail.BackgroundColor3 = boldColor("ink")
		nail.BorderSizePixel = 0
		nail.ZIndex = 4
		nail.Parent = label
		corner(nail, 5)
	end
	holder.Parent = props.Parent
	return holder
end

-- Capsule sub-tabs: the selected one is ink with cream text.
function Kit.capsules(
	parent: Instance,
	order: number,
	items: { { id: string, text: string } },
	selected: string,
	onSelect: (string) -> ()
): Frame
	local row = Instance.new("Frame")
	row.Name = "Capsules"
	row.LayoutOrder = order
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 44)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	for index, item in items do
		local on = item.id == selected
		local button = Instance.new("TextButton")
		button.Name = "Capsule_" .. item.id
		button.LayoutOrder = index
		button.AutomaticSize = Enum.AutomaticSize.X
		button.Size = UDim2.fromOffset(0, 40)
		button.BackgroundColor3 = boldColor(if on then "ink" else "cream")
		button.TextColor3 = boldColor(if on then "cream" else "ink")
		button.Text = item.text
		button.TextSize = Kit.typeSize("rowTitle")
		button.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		button.AutoButtonColor = not on
		button.Parent = row
		Kit.plainSelection(button)
		corner(button, 20)
		inkStroke(button, 3)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 18)
		pad.PaddingRight = UDim.new(0, 18)
		pad.Parent = button
		button.Activated:Connect(function()
			onSelect(item.id)
		end)
	end
	row.Parent = parent
	return row
end

-- A shopkeeper line: round face, a name tag and a speech bubble.
function Kit.speech(parent: Instance, order: number, speaker: string, text: string, faceIcon: string?): Frame
	local row = Instance.new("Frame")
	row.Name = "Speech"
	row.LayoutOrder = order
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 74)
	local faceHolder = Instance.new("Frame")
	faceHolder.Name = "FaceHolder"
	faceHolder.BackgroundTransparency = 1
	faceHolder.Size = UDim2.fromOffset(58, 62)
	faceHolder.Position = UDim2.fromOffset(0, 10)
	faceHolder.Parent = row
	hardShadow(faceHolder, 29, 4)
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromOffset(58, 58)
	face.BackgroundColor3 = Color3.fromHex(Visuals.palette.senja)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	face.Parent = faceHolder
	corner(face, 29)
	inkStroke(face, 3)
	Icons.make(faceIcon or "hat", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
		ZIndex = 3,
		Parent = face,
	})
	local bubbleHolder = Instance.new("Frame")
	bubbleHolder.Name = "BubbleHolder"
	bubbleHolder.BackgroundTransparency = 1
	bubbleHolder.Position = UDim2.fromOffset(70, 14)
	bubbleHolder.Size = UDim2.new(1, -74, 1, -16)
	bubbleHolder.Parent = row
	hardShadow(bubbleHolder, 16, 4)
	local bubble = Instance.new("Frame")
	bubble.Name = "Bubble"
	bubble.Size = UDim2.new(1, 0, 1, -4)
	bubble.BackgroundColor3 = boldColor("cream")
	bubble.BorderSizePixel = 0
	bubble.ZIndex = 2
	bubble.Parent = bubbleHolder
	corner(bubble, 16)
	inkStroke(bubble, 3)
	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(12, 8)
	line.Size = UDim2.new(1, -24, 1, -10)
	line.TextWrapped = true
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextSize = Kit.typeSize("body")
	line.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	line.TextColor3 = boldColor("ink")
	line.Text = text
	line.ZIndex = 3
	line.Parent = bubble
	local tag = Kit.outlined({
		Name = "Speaker",
		Text = speaker,
		TextSize = Kit.typeSize("caption"),
		Outline = 0.01,
		TextColor3 = boldColor("cream"),
		BackgroundTransparency = 0,
		BackgroundColor3 = boldColor("genteng"),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 22),
		Position = UDim2.fromOffset(12, -13),
		ZIndex = 4,
		Parent = bubble,
	})
	corner(tag, 8)
	inkStroke(tag, 3)
	local tpad = Instance.new("UIPadding")
	tpad.PaddingLeft = UDim.new(0, 8)
	tpad.PaddingRight = UDim.new(0, 8)
	tpad.Parent = tag
	row.Parent = parent
	return row
end

---------------------------------------------------------------- v9.1 plank cards
-- mockups/menu_v9_1_toko.html (designer pick 2026-12-12): a wooden plank with the name, a fixed
-- 22 px badge lane (empty when there is no badge, so rows line up), the icon, one info line and a
-- button that carries the price. Text is never rotated: only the backing shadow tilts (max 1 deg).

export type PlankBadge = { text: string, icon: string?, fill: string, ink: string? }
export type PlankProps = {
	parent: Instance,
	order: number,
	tilt: number?,
	state: string, -- "buy" | "short" | "closed" | "locked" | "risky" | "reward"
	pick: boolean?,
	name: string,
	icon: string,
	badge: PlankBadge?,
	info: { coin: string?, clock: string? }?,
	note: string?,
	button: { text: string?, price: string?, onClick: (() -> ())? },
}

function Kit.plankCard(props: PlankProps): Frame
	local locked = props.state == "locked"
	local compact = Kit.mode() == "compact"
	local plankH = if compact then 30 else 34
	local iconSize = if compact then 46 else 52
	local buttonH = 44

	local cell = Instance.new("Frame")
	cell.Name = "Card"
	cell.LayoutOrder = props.order
	cell.BackgroundTransparency = 1

	-- The tilted backing (shadow) sits behind the straight card.
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.AnchorPoint = Vector2.new(0.5, 0.5)
	back.Position = UDim2.new(0.5, 0, 0.5, 5)
	back.Size = UDim2.new(1, -10, 1, -12)
	back.Rotation = math.clamp(props.tilt or 0, -1, 1)
	back.BackgroundColor3 = boldColor(if locked then "plankLocked" else "ink")
	back.BorderSizePixel = 0
	back.ZIndex = 1
	back.Parent = cell
	corner(back, 14)

	local card = Instance.new("Frame")
	card.Name = "Body"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -10, 1, -12)
	card.BackgroundColor3 = boldColor(if locked then "lockedBody" elseif props.pick then "pickBody" else "cardBody")
	card.BorderSizePixel = 0
	card.ClipsDescendants = false
	card.ZIndex = 2
	card.Parent = cell
	corner(card, 14)
	inkStroke(card, 3, if locked then "plankLocked" elseif props.pick then "pickBorder" else "ink")
	if props.pick then
		local ring = Instance.new("Frame")
		ring.Name = "PickRing"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.new(1, -2, 1, -4)
		ring.BackgroundColor3 = boldColor("pickRing")
		ring.BorderSizePixel = 0
		-- A sibling behind the body: a child would paint over the body's fill.
		ring.ZIndex = 1
		ring.Parent = cell
		corner(ring, 18)
	end

	-- Plank with the name.
	local plank = Instance.new("Frame")
	plank.Name = "Plank"
	plank.Size = UDim2.new(1, 0, 0, plankH)
	plank.BackgroundColor3 = boldColor(if locked then "plankLocked" else "plank")
	plank.BorderSizePixel = 0
	plank.ZIndex = 3
	plank.Parent = card
	corner(plank, 12)
	local plankFoot = Instance.new("Frame")
	plankFoot.Name = "Foot"
	plankFoot.AnchorPoint = Vector2.new(0, 1)
	plankFoot.Position = UDim2.fromScale(0, 1)
	plankFoot.Size = UDim2.new(1, 0, 0, 12)
	plankFoot.BackgroundColor3 = plank.BackgroundColor3
	plankFoot.BorderSizePixel = 0
	plankFoot.ZIndex = 3
	plankFoot.Parent = plank
	local seam = Instance.new("Frame")
	seam.Name = "Seam"
	seam.AnchorPoint = Vector2.new(0, 1)
	seam.Position = UDim2.fromScale(0, 1)
	seam.Size = UDim2.new(1, 0, 0, 3)
	seam.BackgroundColor3 = boldColor(if locked then "plankLocked" else "ink")
	seam.BorderSizePixel = 0
	seam.ZIndex = 4
	seam.Parent = plank
	Kit.outlined({
		Name = "Name",
		Text = props.name,
		TextSize = if compact then 17 else 20,
		Size = UDim2.new(1, -8, 1, -3),
		Position = UDim2.fromOffset(4, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
		Outline = 2,
		Parent = plank,
	})

	-- Content column under the plank.
	local body = Instance.new("Frame")
	body.Name = "Content"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, plankH + 2)
	body.Size = UDim2.new(1, 0, 1, -(plankH + 2))
	body.ZIndex = 3
	body.Parent = card
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 3)
	list.Parent = body
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = body

	-- Badge lane: always 22 px tall.
	local lane = Instance.new("Frame")
	lane.Name = "Lane"
	lane.LayoutOrder = 1
	lane.BackgroundTransparency = 1
	lane.Size = UDim2.new(1, 0, 0, 22)
	lane.ZIndex = 3
	lane.Parent = body
	if props.badge then
		local b = props.badge
		local pill = Instance.new("Frame")
		pill.Name = "Badge"
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = UDim2.fromScale(0.5, 0.5)
		pill.AutomaticSize = Enum.AutomaticSize.X
		pill.Size = UDim2.fromOffset(0, 22)
		pill.BackgroundColor3 = boldColor(b.fill)
		pill.BorderSizePixel = 0
		pill.ZIndex = 4
		pill.Parent = lane
		corner(pill, 11)
		inkStroke(pill, 2, b.ink or "ink")
		local row = Instance.new("UIListLayout")
		row.FillDirection = Enum.FillDirection.Horizontal
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		row.Padding = UDim.new(0, 4)
		row.SortOrder = Enum.SortOrder.LayoutOrder
		row.Parent = pill
		local ppad = Instance.new("UIPadding")
		ppad.PaddingLeft = UDim.new(0, 6)
		ppad.PaddingRight = UDim.new(0, 9)
		ppad.Parent = pill
		if b.icon then
			local ic = Icons.make(b.icon, { LayoutOrder = 1, Size = UDim2.fromOffset(16, 16), Parent = pill })
			ic.ZIndex = 5
		end
		local txt = Instance.new("TextLabel")
		txt.Name = "Text"
		txt.LayoutOrder = 2
		txt.BackgroundTransparency = 1
		txt.AutomaticSize = Enum.AutomaticSize.X
		txt.Size = UDim2.fromOffset(0, 20)
		txt.Text = b.text
		txt.TextSize = Kit.typeSize("caption")
		txt.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		txt.TextColor3 = boldColor(b.ink or "ink")
		txt.ZIndex = 5
		txt.Parent = pill
	end

	-- Icon circle; a locked crop shows a dark silhouette and a padlock.
	local circle = Instance.new("Frame")
	circle.Name = "IconCircle"
	circle.LayoutOrder = 2
	circle.Size = UDim2.fromOffset(iconSize, iconSize)
	circle.BackgroundColor3 = boldColor("paper")
	circle.BorderSizePixel = 0
	circle.ZIndex = 4
	circle.Parent = body
	corner(circle, math.floor(iconSize / 2))
	inkStroke(circle, 3, if locked then "plankLocked" else "ink")
	local icon = Icons.make(props.icon, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78),
		Parent = circle,
	})
	icon.ZIndex = 5
	if locked and icon:IsA("ImageLabel") then
		icon.ImageColor3 = Color3.new(0, 0, 0)
		icon.ImageTransparency = 0.6
		local padlock = Icons.make("lock", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, 8, 1, 6),
			Size = UDim2.fromOffset(26, 26),
			Parent = circle,
		})
		padlock.ZIndex = 6
	end

	-- One info line: coin + "jual ±N", clock + grow time. Or a note line (locked).
	local infoH = 18
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.LayoutOrder = 3
	info.BackgroundTransparency = 1
	info.Size = UDim2.new(1, 0, 0, infoH)
	info.ZIndex = 4
	info.Parent = body
	local infoRow = Instance.new("UIListLayout")
	infoRow.FillDirection = Enum.FillDirection.Horizontal
	infoRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	infoRow.VerticalAlignment = Enum.VerticalAlignment.Center
	infoRow.Padding = UDim.new(0, 4)
	infoRow.SortOrder = Enum.SortOrder.LayoutOrder
	infoRow.Parent = info
	local function infoText(order: number, text: string, colorName: string)
		local label = Instance.new("TextLabel")
		label.LayoutOrder = order
		label.BackgroundTransparency = 1
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, infoH)
		label.Text = text
		label.TextSize = if compact then 12 else 14
		label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		label.TextColor3 = boldColor(colorName)
		label.ZIndex = 5
		label.Parent = info
	end
	if props.note then
		infoText(1, props.note, if locked then "plankLocked" else "infoInk")
	elseif props.info then
		if props.info.coin then
			local c = Icons.make("currency_rupiah", { LayoutOrder = 1, Size = UDim2.fromOffset(15, 15), Parent = info })
			c.ZIndex = 5
			infoText(2, props.info.coin, "infoInk")
		end
		if props.info.clock then
			local gap = Instance.new("Frame")
			gap.LayoutOrder = 3
			gap.BackgroundTransparency = 1
			gap.Size = UDim2.fromOffset(4, 1)
			gap.Parent = info
			local k = Icons.make("clock", { LayoutOrder = 4, Size = UDim2.fromOffset(14, 14), Parent = info })
			k.ZIndex = 5
			infoText(5, props.info.clock, "infoInk")
		end
	end

	-- The button carries the price: coin + number (or a word for closed / locked).
	local raised = props.state == "buy" or props.state == "risky" or props.state == "reward"
	local fillName = if props.state == "buy"
		then K.buttons.primary.fill
		elseif props.state == "risky" then K.buttons.risky.fill
		elseif props.state == "reward" then K.buttons.reward.fill
		else K.buttons.disabled.fill
	local holder = Instance.new("Frame")
	holder.Name = "ButtonHolder"
	holder.LayoutOrder = 4
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, -2, 0, buttonH + (if raised then 5 else 0))
	holder.ZIndex = 4
	holder.Parent = body
	if raised then
		hardShadow(holder, BOLD.buttonRadius, 5)
	end
	local button = Instance.new("TextButton")
	button.Name = "Face"
	button.Size = UDim2.new(1, 0, 0, buttonH)
	button.BackgroundColor3 = boldColor(fillName)
	button.BorderSizePixel = 0
	button.AutoButtonColor = raised
	button.Active = raised
	button.Text = ""
	button.ZIndex = 5
	button.Parent = holder
	Kit.plainSelection(button)
	corner(button, BOLD.buttonRadius)
	inkStroke(button, 3, if raised then "ink" else "lockedInk")
	button:SetAttribute("Kind", props.state)
	local content = Instance.new("UIListLayout")
	content.FillDirection = Enum.FillDirection.Horizontal
	content.HorizontalAlignment = Enum.HorizontalAlignment.Center
	content.VerticalAlignment = Enum.VerticalAlignment.Center
	content.Padding = UDim.new(0, 6)
	content.SortOrder = Enum.SortOrder.LayoutOrder
	content.Parent = button
	local textInk = if raised then K.buttons.primary.text else K.buttons.disabled.text
	if props.button.text then
		local word = Instance.new("TextLabel")
		word.LayoutOrder = 1
		word.BackgroundTransparency = 1
		word.AutomaticSize = Enum.AutomaticSize.X
		word.Size = UDim2.fromOffset(0, buttonH)
		word.Text = props.button.text
		word.Font = Theme.displayFont
		word.TextSize = if compact then 15 else 18
		word.TextColor3 = boldColor(textInk)
		word.ZIndex = 6
		word.Parent = button
	end
	if props.button.price then
		local coin =
			Icons.make("currency_rupiah", { LayoutOrder = 2, Size = UDim2.fromOffset(22, 22), Parent = button })
		coin.ZIndex = 6
		local amount = Instance.new("TextLabel")
		amount.LayoutOrder = 3
		amount.BackgroundTransparency = 1
		amount.AutomaticSize = Enum.AutomaticSize.X
		amount.Size = UDim2.fromOffset(0, buttonH)
		amount.Text = props.button.price
		amount.Font = Theme.displayFont
		amount.TextSize = if compact then 17 else 20
		amount.TextColor3 = boldColor(textInk)
		amount.ZIndex = 6
		amount.Parent = button
	end
	if raised then
		local base = button.Position
		button.MouseButton1Down:Connect(function()
			button.Position = base + UDim2.fromOffset(0, 3)
		end)
		button.MouseButton1Up:Connect(function()
			button.Position = base
		end)
		button.MouseLeave:Connect(function()
			button.Position = base
		end)
		if props.button.onClick then
			local click = props.button.onClick
			button.Activated:Connect(click)
		end
	end

	cell.Parent = props.parent
	return cell
end

return Kit
