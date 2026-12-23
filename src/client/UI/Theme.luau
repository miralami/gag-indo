-- Theme: the small shared UI kit every panel uses (mobile-first, GDD §10, ART.md §8).
-- Palette, type, spacing and outline/shadow come from shared/Config/Visuals.luau.
-- Also owns the global toast queue so any module can show `Theme.toast(text)`.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ToastPolicy = require(script.Parent.ToastPolicy)
local Visuals = require(Shared.Config.Visuals)

local player = Players.LocalPlayer

local Theme = {}

local function hex(name: string): Color3
	return Color3.fromHex(Visuals.palette[name])
end

-- New tokens (ART.md §3). Old fields below are kept for every existing screen.
Theme.paper = hex("kertas")
Theme.ink = hex("tinta")
Theme.inkSoft = hex("tinta_lembut")
Theme.senja = hex("senja")
Theme.padi = hex("padi")
Theme.daun = hex("daun")
Theme.genteng = hex("genteng")
Theme.merah = hex("merah")
Theme.bambu = hex("bambu")
Theme.kunyit = hex("kunyit")
Theme.indigo = hex("indigo")
Theme.malam = hex("malam")

-- Legacy fields, remapped to the new palette so old screens keep working.
Theme.panel = Theme.paper
Theme.panelLight = Theme.bambu
Theme.accent = Theme.kunyit
Theme.text = Theme.ink
Theme.muted = Theme.inkSoft
Theme.green = Theme.padi
Theme.red = Theme.merah
Theme.blue = Theme.malam
Theme.onLight = Theme.ink
Theme.onDark = Theme.paper

Theme.font = Enum.Font[Visuals.fonts.body]
Theme.displayFont = Enum.Font[Visuals.fonts.display]
Theme.textSize = Visuals.type
Theme.space = Visuals.space
Theme.radius = Visuals.radius
Theme.outline = Visuals.outline
Theme.shadow = Visuals.shadow
Theme.touch = Visuals.touch

-- WCAG relative luminance, so text on a coloured surface picks the readable ink/paper.
local function channel(value: number): number
	if value <= 0.03928 then
		return value / 12.92
	end
	return ((value + 0.055) / 1.055) ^ 2.4
end

local function luminance(color: Color3): number
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

function Theme.contrastText(background: Color3): Color3
	local backgroundLuminance = luminance(background)
	local inkRatio = (backgroundLuminance + 0.05) / (luminance(Theme.ink) + 0.05)
	local paperRatio = (luminance(Theme.paper) + 0.05) / (backgroundLuminance + 0.05)
	if inkRatio >= paperRatio then
		return Theme.ink
	end
	return Theme.paper
end

function Theme.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Theme.corner(parent: Instance?, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	if parent then
		corner.Parent = parent
	end
	return corner
end

function Theme.padding(parent: Instance, all: number): UIPadding
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, all)
	padding.PaddingRight = UDim.new(0, all)
	padding.PaddingTop = UDim.new(0, all)
	padding.PaddingBottom = UDim.new(0, all)
	padding.Parent = parent
	return padding
end

-- Sticker treatment: 2 px ink outline + 4 px hard offset shadow (ART.md §4).
-- The shadow is a sibling because a child can never render behind its parent.
-- Lists and grids skip it: a sibling there would become a layout item.
local function addSticker(inst: GuiObject, radius: number)
	if not inst.Parent then
		return
	end
	if inst:FindFirstChildOfClass("UIStroke") == nil then
		Theme.new("UIStroke", {
			Name = "InkOutline",
			Color = Theme.ink,
			Thickness = Visuals.outline,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			LineJoinMode = Enum.LineJoinMode.Round,
			Parent = inst,
		})
	end

	local parent = inst.Parent
	if parent:FindFirstChildOfClass("UIListLayout") or parent:FindFirstChildOfClass("UIGridLayout") then
		return
	end

	local shadow = Theme.new("Frame", {
		Name = inst.Name .. "Shadow",
		AnchorPoint = inst.AnchorPoint,
		Position = inst.Position + UDim2.fromOffset(Visuals.shadow, Visuals.shadow),
		Size = inst.Size,
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		ZIndex = inst.ZIndex - 1,
		Visible = inst.Visible,
		Parent = parent,
	})
	Theme.corner(shadow, radius)

	-- The shadow must clamp exactly like the panel, or a scale-sized panel with a
	-- UISizeConstraint gets a wider shadow that shows up as an empty dark box beside it.
	local function mirrorConstraint(constraint: Instance)
		if not constraint:IsA("UISizeConstraint") then
			return
		end
		local copy = shadow:FindFirstChildOfClass("UISizeConstraint")
		if not copy then
			copy = Instance.new("UISizeConstraint")
			copy.Parent = shadow
		end
		copy.MinSize = constraint.MinSize
		copy.MaxSize = constraint.MaxSize
		constraint:GetPropertyChangedSignal("MinSize"):Connect(function()
			copy.MinSize = constraint.MinSize
		end)
		constraint:GetPropertyChangedSignal("MaxSize"):Connect(function()
			copy.MaxSize = constraint.MaxSize
		end)
	end
	for _, child in inst:GetChildren() do
		mirrorConstraint(child)
	end
	inst.ChildAdded:Connect(mirrorConstraint)

	local function syncPosition()
		shadow.Position = inst.Position + UDim2.fromOffset(Visuals.shadow, Visuals.shadow)
	end
	local function syncSize()
		shadow.Size = inst.Size
	end
	local function syncAnchor()
		shadow.AnchorPoint = inst.AnchorPoint
	end
	local function syncVisible()
		shadow.Visible = inst.Visible
	end
	local function syncZIndex()
		shadow.ZIndex = inst.ZIndex - 1
	end
	local function drop()
		if shadow.Parent then
			shadow:Destroy()
		end
	end

	inst:GetPropertyChangedSignal("Position"):Connect(syncPosition)
	inst:GetPropertyChangedSignal("Size"):Connect(syncSize)
	inst:GetPropertyChangedSignal("AnchorPoint"):Connect(syncAnchor)
	inst:GetPropertyChangedSignal("Visible"):Connect(syncVisible)
	inst:GetPropertyChangedSignal("ZIndex"):Connect(syncZIndex)
	inst.Destroying:Connect(drop)
	inst.AncestryChanged:Connect(function()
		if inst.Parent ~= parent then
			drop()
		end
	end)
end

function Theme.sticker(inst: GuiObject, radius: number?)
	addSticker(inst, radius or Visuals.radius.card)
end

-- Regular Nunito is a hairline at phone size and reads as blur (BUG-051): body text starts at SemiBold.
function Theme.weight(weight: Enum.FontWeight): Font
	return Font.new(Font.fromEnum(Theme.font).Family, weight)
end

-- FontFace and Font overwrite each other, so exactly one of them is set.
local function defaultFont(props: { [string]: any })
	if props.FontFace == nil and (props.Font == nil or props.Font == Theme.font) then
		props.Font = nil
		props.FontFace = Theme.weight(Enum.FontWeight.SemiBold)
	end
end

function Theme.label(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = if props.BackgroundTransparency ~= nil then props.BackgroundTransparency else 1
	defaultFont(props)
	props.TextColor3 = props.TextColor3 or Theme.text
	props.TextScaled = if props.TextScaled ~= nil then props.TextScaled else true
	return Theme.new("TextLabel", props)
end

function Theme.button(props: { [string]: any }): TextButton
	local background = props.BackgroundColor3 or Theme.panelLight
	defaultFont(props)
	props.TextColor3 = props.TextColor3 or Theme.contrastText(background)
	props.TextScaled = if props.TextScaled ~= nil then props.TextScaled else true
	props.AutoButtonColor = true
	props.BackgroundColor3 = background
	props.BorderSizePixel = 0
	local button = Theme.new("TextButton", props, {
		Theme.corner(nil, Visuals.radius.button),
		(function()
			local padding = Instance.new("UIPadding")
			padding.PaddingLeft = UDim.new(0, Visuals.space.sm)
			padding.PaddingRight = UDim.new(0, Visuals.space.sm)
			padding.PaddingTop = UDim.new(0, Visuals.space.xs)
			padding.PaddingBottom = UDim.new(0, Visuals.space.xs)
			return padding
		end)(),
	})
	addSticker(button, Visuals.radius.button)
	return button
end

-- Text that scales to fill its box makes rows in one list come out at different sizes ("Hoe"
-- huge next to a small "Watering can"; UI blind review U2). Every scaled label or button added
-- under `root` without its own size constraint gets one shared range instead: body text up to
-- 18 px, buttons up to 20 px, display-font headings up to 22 px, all down to 12 px. Long button text
-- wraps instead of overflowing.
function Theme.capScaledText(root: Instance)
	local function cap(inst: Instance)
		if not (inst:IsA("TextLabel") or inst:IsA("TextButton")) then
			return
		end
		task.defer(function()
			local text = inst :: TextLabel
			if not text.Parent or not text.TextScaled or text:FindFirstChildOfClass("UITextSizeConstraint") then
				return
			end
			local display = text.Font == Theme.displayFont
			local button = text:IsA("TextButton")
			Theme.new("UITextSizeConstraint", {
				MaxTextSize = if display then 22 elseif button then 20 else 18,
				MinTextSize = 12,
				Parent = text,
			})
			if button then
				text.TextWrapped = true
			end
		end)
	end
	for _, inst in root:GetDescendants() do
		cap(inst)
	end
	root.DescendantAdded:Connect(cap)
end

function Theme.card(props: { [string]: any }, children: { Instance }?): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.panel
	props.BorderSizePixel = 0
	local kids = children or {}
	table.insert(kids, Theme.corner(nil, Visuals.radius.card))
	local frame = Theme.new("Frame", props, kids)
	addSticker(frame, Visuals.radius.card)
	return frame
end

function Theme.rarityChip(tierId: string, props: { [string]: any }?): Frame
	local tier = Visuals.rarity[tierId] or Visuals.rarity.biasa
	local opts = props or {}
	local color = hex(tier.token)
	local frame = Theme.new("Frame", {
		Name = opts.Name or "Rarity_" .. tierId,
		Size = opts.Size or UDim2.fromOffset(72, 28),
		Position = opts.Position,
		AnchorPoint = opts.AnchorPoint,
		LayoutOrder = opts.LayoutOrder,
		Visible = opts.Visible,
		BackgroundTransparency = opts.BackgroundTransparency or 0,
		BackgroundColor3 = Theme.paper,
		BorderSizePixel = 0,
		Parent = opts.Parent,
	})
	Theme.corner(frame, Visuals.radius.chip)
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TierFrame"
	stroke.Color = color
	stroke.Thickness = if tier.frame == "double" or tier.frame == "gold" then 3 else 2
	stroke.Parent = frame
	if tier.frame == "leaf" or tier.frame == "ornate" then
		local accent = Theme.new("Frame", {
			Name = "TierAccent",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = frame,
		})
		Theme.corner(accent, 3)
	end
	local label = Theme.label({
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		Text = tierId,
		TextColor3 = Theme.ink,
		TextSize = Visuals.type.small,
		Parent = frame,
	})
	label.ZIndex = frame.ZIndex + 1
	for key, value in opts do
		if
			key ~= "Parent"
			and key ~= "Name"
			and key ~= "Size"
			and key ~= "Position"
			and key ~= "AnchorPoint"
			and key ~= "LayoutOrder"
			and key ~= "Visible"
			and key ~= "BackgroundTransparency"
		then
			(frame :: any)[key] = value
		end
	end
	return frame
end

function Theme.screenGui(name: string, displayOrder: number): ScreenGui
	return Theme.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

-- Toasts ------------------------------------------------------------------
-- A small column on the right, under the goal chip, so the middle of the screen stays free.
local toastGui: ScreenGui? = nil
local toastList: Frame? = nil
local toastOrder = 0
local toastTop = 84
local toasts: { ToastPolicy.Toast } = {}
local shown: { [ToastPolicy.Toast]: { label: TextLabel, token: number } } = {}

local function ensureToasts()
	if toastGui and toastGui.Parent then
		return
	end
	toastGui = Theme.screenGui("Toasts", 90)
	pcall(function()
		(toastGui :: any).ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- the HUD's own space
	end)
	local holder = Theme.new("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, toastTop),
		Size = UDim2.new(0, 250, 0, 120),
		BackgroundTransparency = 1,
		Parent = toastGui,
	}, {
		Theme.new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 4),
		}),
	})
	toastList = holder
	toasts = {}
	shown = {}
end

-- The HUD tells where its right column ends, so a toast never lies over the goal card or the phone button.
function Theme.setToastTop(y: number)
	toastTop = y
	if toastList then
		toastList.Position = UDim2.new(1, -8, 0, y)
	end
end

local function dropToast(toast: ToastPolicy.Toast)
	local entry = shown[toast]
	shown[toast] = nil
	local index = table.find(toasts, toast)
	if index then
		table.remove(toasts, index)
	end
	if entry then
		entry.label:Destroy()
	end
end

function Theme.toast(text: string, color: Color3?)
	ensureToasts()
	if not toastList then
		return
	end
	local previous = toasts
	local toast
	toasts, toast = ToastPolicy.push(toasts, text)
	for _, old in previous do
		if not table.find(toasts, old) then
			dropToast(old)
		end
	end

	local entry = shown[toast]
	if not entry then
		toastOrder += 1
		local background = color or Theme.panel
		local label = Theme.label({
			LayoutOrder = toastOrder,
			AutomaticSize = Enum.AutomaticSize.XY, -- a pill as wide as its words
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = background,
			TextColor3 = Theme.contrastText(background),
			TextScaled = false, -- a fixed size stays sharp and reads the same every time
			TextSize = Visuals.type.body + 1,
			TextWrapped = true,
			Parent = toastList,
		})
		Theme.corner(label, Visuals.radius.button)
		Theme.padding(label, Visuals.space.sm)
		Theme.new("UISizeConstraint", { MaxSize = Vector2.new(250, math.huge), Parent = label })
		entry = { label = label, token = 0 }
		shown[toast] = entry
	end
	entry.label.Text = ToastPolicy.display(toast)
	entry.token += 1
	local token = entry.token

	task.delay(2.6, function()
		if shown[toast] == entry and entry.token == token then
			dropToast(toast)
		end
	end)
end

return Theme
