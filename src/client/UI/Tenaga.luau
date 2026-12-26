-- Tenaga (client): the bar of strength (Config/Tenaga) above the seeds, there only while it is not full; and running:
-- hold Shift on a keyboard, tap the button on a phone. The server decides and pays, this only asks and shows.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Tenaga)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)
local Visuals = require(Shared.Config.Visuals)

local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Tenaga = {}

local HUD = Visuals.kit.hud
local WIDTH, HEIGHT = 200, 8 -- a thin line: strength is there to be seen, not read
local FULL = 0.95 -- above this it says nothing worth the room
local LOW = 0.3 -- below this the number stands over it
local FALLBACK_JUMP = 70 -- Roblox's jump button on a phone, until it can be measured
local ASK_SECONDS = 0.4 -- how often a wish to run is repeated, for instance after getting off a bike

local player = Players.LocalPlayer

local function mountBar()
	local gui = Theme.screenGui("Tenaga", 12)
	local track = Theme.new("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(HUD.slot[Kit.mode()] + 20)), -- over the hotbar (UI/Hud)
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundColor3 = Theme.paper,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	})
	Theme.corner(track, Theme.radius.chip)
	Theme.new("UIStroke", { Color = Theme.ink, Thickness = HUD.stroke, Parent = track })
	local fill = Theme.new("Frame", {
		Name = "Fill",
		BorderSizePixel = 0,
		Parent = track,
	})
	Theme.corner(fill, Theme.radius.chip)
	local mark = Theme.new("Frame", { -- fit again from here
		Name = "Mark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 3, 1, 8),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = track,
	})
	local label = Kit.outlined({
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -2),
		Size = UDim2.fromOffset(320, 18),
		TextSize = 14,
		Text = "",
		Parent = track,
	})

	local function refresh()
		local now, max = player:GetAttribute("Tenaga"), player:GetAttribute("TenagaMaks")
		if type(now) ~= "number" or type(max) ~= "number" or max <= 0 then
			track.Visible = false
			return
		end
		local share = now / max
		if share >= FULL and share <= 1 and not player:GetAttribute("Capek") then
			track.Visible = false
			return
		end
		local tired, lang = player:GetAttribute("Capek") == true, Language.current()
		track.Visible = true
		fill.Size = UDim2.fromScale(math.clamp(now / max, 0, 1), 1)
		fill.BackgroundColor3 = if tired then Theme.merah elseif now > max then Theme.kunyit else Theme.padi
		mark.Visible = tired
		mark.Position = UDim2.fromScale(Config.bangkit / max, 0.5)
		label.Visible = tired or share < LOW
		label.Text = if tired then Strings.get(lang, "n_capek") else Strings.get(lang, "tenaga_bar", now, max)
	end
	for _, name in { "Tenaga", "TenagaMaks", "Capek" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Language.bind(refresh)
	refresh()
end

local function mountRun()
	local wants = false
	local function ask()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			wants
			and not player:GetAttribute("Lari")
			and not player:GetAttribute("Capek")
			and humanoid
			and not humanoid.SeatPart
		then
			Remotes.Tenaga_Lari:FireServer(true)
		elseif not wants and player:GetAttribute("Lari") then
			Remotes.Tenaga_Lari:FireServer(false)
		end
	end

	UserInputService.InputBegan:Connect(function(input, taken)
		if not taken and input.KeyCode == Enum.KeyCode.LeftShift then
			wants = true
			ask()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			wants = false
			ask()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		if not UserInputService.TouchEnabled then
			wants = false -- the key's release never arrives
		end
	end)
	task.spawn(function()
		while true do
			task.wait(ASK_SECONDS)
			ask()
		end
	end)

	if not UserInputService.TouchEnabled then
		return
	end
	-- Round like Roblox's jump button and beside it, wherever that stands on this screen.
	local gui = Theme.screenGui("Lari", 12)
	local button = Theme.new("TextButton", {
		Name = "Run",
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(HUD.round, HUD.round),
		BorderSizePixel = 0,
		TextSize = 15,
		FontFace = Theme.weight(Enum.FontWeight.Heavy),
		Parent = gui,
	}, {
		Theme.corner(nil, Visuals.kit.radius.chip),
		Theme.new("UIStroke", {
			Color = Theme.ink,
			Thickness = HUD.stroke,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
	Kit.plainSelection(button)
	local jump: GuiObject? = nil
	local function place()
		local at = jump
		if at and at.Parent and at.AbsoluteSize.X > 0 then
			local spot = at.AbsolutePosition - gui.AbsolutePosition
			button.Position = UDim2.fromOffset(spot.X - 14, spot.Y + at.AbsoluteSize.Y / 2)
		else
			button.Position = UDim2.new(1, -(FALLBACK_JUMP + 39), 1, -(FALLBACK_JUMP / 2 + 20))
		end
	end
	task.spawn(function() -- Roblox makes it a little after us
		local touch = player:WaitForChild("PlayerGui"):WaitForChild("TouchGui", 30)
		local found = touch and touch:FindFirstChild("JumpButton", true)
		while touch and not found do
			task.wait(0.5)
			found = touch:FindFirstChild("JumpButton", true)
		end
		if found and found:IsA("GuiObject") then
			jump = found
			found:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			found:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
			place()
		end
	end)
	local function refresh()
		local tired = player:GetAttribute("Capek") == true
		if tired then
			wants = false
		end
		button.Text = Strings.get(Language.current(), "tenaga_lari")
		local color = Kit.boldColor(if wants and not tired then "take" else "cream")
		button.BackgroundColor3 = color
		button.TextColor3 = Theme.ink
		button.TextTransparency = if tired then 0.5 else 0
		button.BackgroundTransparency = if tired then 0.4 else 0
	end
	button.Activated:Connect(function()
		wants = not wants and not player:GetAttribute("Capek")
		refresh()
		ask()
	end)
	player:GetAttributeChangedSignal("Capek"):Connect(refresh)
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
	Language.bind(refresh)
	place()
	refresh()
end

function Tenaga.mount()
	if not Config.enabled then
		return
	end
	mountBar()
	if Config.lari.enabled then
		mountRun()
	end
end

return Tenaga
