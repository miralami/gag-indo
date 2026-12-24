-- PatroliMeter: the guard is in your yard (Config/Patroli). A small sign at the top says so, and its bar fills while he
-- looks at oplosan crops. Gone the moment he leaves; it asks for nothing and covers no button.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.Strings)

local Icons = require(script.Parent.Icons)
local Language = require(script.Parent.Parent.Language)
local Theme = require(script.Parent.Theme)

local PatroliMeter = {}

function PatroliMeter.mount()
	local player = Players.LocalPlayer
	local gui = Theme.screenGui("PatroliMeter", 14)
	local sign = Theme.card({
		Name = "Sign",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(232, 48),
		Visible = false,
		Parent = gui,
	})
	Icons.make("sus", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(32, 32),
		Parent = sign,
	})
	local label = Theme.label({
		Position = UDim2.fromOffset(48, 4),
		Size = UDim2.new(1, -56, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = sign,
	})
	label.TextSize = 15
	local track = Theme.new("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(48, 30),
		Size = UDim2.new(1, -60, 0, 10),
		BackgroundColor3 = Theme.panelLight,
		BorderSizePixel = 0,
		Parent = sign,
	}, { Theme.corner(nil, Theme.radius.chip) })
	local fill = Theme.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.merah,
		BorderSizePixel = 0,
		Parent = track,
	}, { Theme.corner(nil, Theme.radius.chip) })

	local function refresh()
		local value = player:GetAttribute("Curiga") or 0
		sign.Visible = player:GetAttribute("PatroliDi") == true
		fill.Size = UDim2.fromScale(math.clamp(value / 100, 0, 1), 1)
		label.Text = Strings.get(Language.current(), if value > 0 then "patroli_curious" else "patroli_here")
	end
	player:GetAttributeChangedSignal("Curiga"):Connect(refresh)
	player:GetAttributeChangedSignal("PatroliDi"):Connect(refresh)
	Language.bind(refresh)
	refresh()
end

return PatroliMeter
