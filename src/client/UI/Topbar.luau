-- Topbar: the strip beside Roblox's own buttons (shared/HudLayout). Money and standing at the left, the bag and the phone at the
-- right. Roblox says where its buttons end (TopbarSafeInsets), on every phone, so nothing of ours lies under them again (BUG-060).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HudLayout = require(Shared.HudLayout)
local Visuals = require(Shared.Config.Visuals)

local Theme = require(script.Parent.Theme)

local Topbar = {}

local HUD = Visuals.kit.hud
local gui: ScreenGui? = nil
local sides: { [string]: Frame } = {}
local hiders: { [string]: string } = {} -- who has a window open -> "all" or "right"
local listeners: { (boolean) -> () } = {}

local function items(): { GuiObject }
	local list = {}
	for _, side in { sides.Left, sides.Right } do
		for _, child in side:GetChildren() do
			if child:IsA("GuiObject") and child:GetAttribute("Wanted") ~= false then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- What does not fit goes, least important first (attribute "Drop").
local fitting = false
local function fit()
	local strip = gui
	if fitting or not strip or not strip.Enabled then
		return
	end
	fitting = true
	local list, widths = items(), {}
	for _, item in list do
		item.Visible = true
		table.insert(widths, { width = item.AbsoluteSize.X, drop = item:GetAttribute("Drop") })
	end
	local room = strip.AbsoluteSize.X - HUD.edge * 2 - HUD.gap
	for index, shown in HudLayout.fit(widths, HUD.gap, room) do
		list[index].Visible = shown
	end
	fitting = false
end
Topbar.fit = fit

local function ensure(): ScreenGui
	local made = gui
	if made then
		return made
	end
	made = Theme.screenGui("Topbar", 15)
	made.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	for name, right in { Left = false, Right = true } do
		sides[name] = Theme.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(if right then 1 else 0, 0.5),
			Position = UDim2.new(if right then 1 else 0, if right then -HUD.edge else HUD.edge, 0.5, 0),
			Size = UDim2.fromOffset(0, HUD.pill),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Parent = made,
		}, {
			Theme.new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, HUD.gap),
			}),
		})
	end
	gui = made
	made:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return made
end

-- "Left" or "Right".
function Topbar.side(name: string): Frame
	ensure()
	return sides[name]
end

-- Shows or takes away one thing of the strip; whether there is room for it is decided here.
function Topbar.want(item: GuiObject, wanted: boolean)
	if item:GetAttribute("Wanted") ~= wanted then
		item:SetAttribute("Wanted", wanted)
		item.Visible = wanted
	end
	task.defer(fit) -- the widths are right one step later
end

-- A window that fills the screen puts the strip away; it comes back when the last of them is closed. A smaller one ("right") only
-- takes the bag and the phone, so that a notice can stand there and the money stays in sight.
function Topbar.hide(who: string, hidden: boolean, part: string?)
	hiders[who] = if hidden then part or "all" else nil
	local all = false
	for _, what in hiders do
		all = all or what == "all"
	end
	ensure().Enabled = not all
	sides.Right.Visible = next(hiders) == nil
	for _, listener in listeners do
		listener(next(hiders) == nil)
	end
	task.defer(fit)
end

-- `listener` hears whether the strip is there; while a window is open it is free for a notice (UI/Kabar).
function Topbar.onShown(listener: (boolean) -> ())
	table.insert(listeners, listener)
end

function Topbar.shown(): boolean
	return next(hiders) == nil
end

return Topbar
