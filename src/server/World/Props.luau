-- Props: tiny builders for greybox parts, prompts and billboards.
-- Shared by Village and PlotService so every prompt behaves the same on mobile.

local Props = {}

local PALETTE = {
	kertas = Color3.fromHex("f3e9d2"),
	tinta = Color3.fromHex("2b2118"),
	tintaLembut = Color3.fromHex("5b4a38"),
	senja = Color3.fromHex("f6c97a"),
	padi = Color3.fromHex("9bb25a"),
	daun = Color3.fromHex("6f8a3f"),
	genteng = Color3.fromHex("a8452f"),
	merah = Color3.fromHex("a83226"),
	bambu = Color3.fromHex("b98a5a"),
	kunyit = Color3.fromHex("c99a2e"),
	indigo = Color3.fromHex("3b4f6b"),
	malam = Color3.fromHex("1f4e6b"),
	ungu = Color3.fromHex("7652a8"),
}

function Props.palette(name: string): Color3
	return PALETTE[name] or PALETTE.bambu
end

function Props.part(properties: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.Wood
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in properties do
		(p :: any)[key] = value
	end
	return p
end

function Props.prompt(parent: Instance, objectText: string, actionText: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = objectText
	prompt.ActionText = actionText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = parent
	return prompt
end

-- Label limits: a phone screen is ~390px wide, so pixel sizes stay small and text is capped.
local LABEL_MAX_WIDTH = 240
local LABEL_MAX_HEIGHT = 60
local TEXT_MAX_SIZE = 28
local TEXT_MIN_SIZE = 12
local TEXT_SIZE = 22 -- fixed: TextScaled ignored the constraint in Studio and rendered ~58 px text
local DEFAULT_MAX_DISTANCE = 60
local OUTLINE = 2

-- UIStroke, never TextStroke: TextStroke redraws the glyphs one pixel off and smears small text (BUG-051).
local function addOutline(label: TextLabel)
	local outline = Instance.new("UIStroke")
	outline.Name = "Outline"
	outline.Color = PALETTE.tinta
	outline.Thickness = OUTLINE
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Parent = label
end

-- For labels that may already exist (saved in the map with the old outline); calling it twice is safe.
function Props.outline(label: TextLabel)
	label.TextStrokeTransparency = 1
	if not label:FindFirstChild("Outline") then
		addOutline(label)
	end
end

-- The part of a name before its subtitle ("Pak RT · Ketua RT 01" -> "Pak RT").
function Props.shortName(text: string): string
	return (string.match(text, "^(.-)%s*·") or text)
end

-- options: { name: string?, alwaysOnTop: boolean?, maxDistance: number? }
function Props.billboard(
	parent: Instance,
	height: number,
	size: Vector2,
	options: { name: string?, alwaysOnTop: boolean?, maxDistance: number? }?
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = (options and options.name) or "BillboardGui"
	gui.Size = UDim2.fromOffset(math.min(size.X, LABEL_MAX_WIDTH), math.min(size.Y, LABEL_MAX_HEIGHT))
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = (options and options.maxDistance) or DEFAULT_MAX_DISTANCE
	gui.AlwaysOnTop = options ~= nil and options.alwaysOnTop == true
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = false
	label.TextSize = TEXT_SIZE
	label.Font = Enum.Font.LuckiestGuy
	label.TextColor3 = PALETTE.kertas
	label.TextWrapped = true
	label.Text = ""
	label.Parent = gui
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = TEXT_MAX_SIZE
	textLimit.MinTextSize = TEXT_MIN_SIZE
	textLimit.Parent = label
	addOutline(label)
	return label
end

return Props
