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

local K = Visuals.kit

local function color(name: string): Color3
	local hex = Visuals.palette[name] or K.surface[name]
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
	body = Enum.FontWeight.Regular,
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
		label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, WEIGHT_FOR_ROLE[role] or Enum.FontWeight.Regular)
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
	fill.BackgroundColor3 = props.Fill or Theme.padi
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
				TextYAlignment = if props.caption or props.chip then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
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
	Kit.text("rowTitle", {
		Name = "Title",
		Size = UDim2.new(1, 0, if hasSecond then 0.52 else 1, 0),
		Text = props.title,
		TextYAlignment = if hasSecond then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center,
		Parent = middle,
	})
	if props.progress then
		Kit.progress({
			value = props.progress.value,
			max = props.progress.max,
			Position = UDim2.new(0, 0, 0.62, 0),
			Size = UDim2.new(1, -8, 0, 6),
			Parent = middle,
		})
	elseif props.subtitle then
		Kit.text("caption", {
			Name = "Subtitle",
			Position = UDim2.fromScale(0, 0.56),
			Size = UDim2.new(1, 0, 0.44, 0),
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

return Kit
