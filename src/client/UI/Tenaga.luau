-- Tenaga (client): the bar of strength (Config/Tenaga) above the seeds, there only while it is not full; and running:
-- hold Shift on a keyboard, tap the button on a phone. The server decides and pays, this only asks and shows.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Tenaga)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)

local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Tenaga = {}

local WIDTH, HEIGHT = 230, 16
local ABOVE_SEEDS = 74 -- the seed bar is 54 high and 12 off the edge
local ASK_SECONDS = 0.4 -- how often a wish to run is repeated, for instance after getting off a bike

local player = Players.LocalPlayer

local function mountBar()
	local gui = Theme.screenGui("Tenaga", 12)
	local track = Theme.new("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -ABOVE_SEEDS),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundColor3 = Theme.paper,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	})
	Theme.corner(track, Theme.radius.chip)
	Theme.sticker(track, Theme.radius.chip)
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
		if type(now) ~= "number" or type(max) ~= "number" or max <= 0 or now == max then
			track.Visible = false
			return
		end
		local tired, lang = player:GetAttribute("Capek") == true, Language.current()
		track.Visible = true
		fill.Size = UDim2.fromScale(math.clamp(now / max, 0, 1), 1)
		fill.BackgroundColor3 = if tired then Theme.merah elseif now > max then Theme.kunyit else Theme.padi
		mark.Visible = tired
		mark.Position = UDim2.fromScale(Config.bangkit / max, 0.5)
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
	-- Above Roblox's jump button on a tablet; beside it on a phone, where the notices need the room above it.
	local gui = Theme.screenGui("Lari", 12)
	local button = Theme.button({
		Name = "Run",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(64, 64),
		TextSize = 16,
		Parent = gui,
	})
	Theme.corner(button, Theme.radius.chip)
	local function place()
		local camera = Workspace.CurrentCamera
		local size = if camera then camera.ViewportSize else Vector2.new(800, 400)
		local small = math.min(size.X, size.Y) <= 500
		button.Position = if small then UDim2.new(1, -132, 1, -33) else UDim2.new(1, -110, 1, -222)
	end
	local function refresh()
		local tired = player:GetAttribute("Capek") == true
		if tired then
			wants = false
		end
		button.Text = Strings.get(Language.current(), "tenaga_lari")
		local color = if tired then Theme.bambu elseif wants then Theme.kunyit else Theme.paper
		button.BackgroundColor3 = color
		button.TextColor3 = Theme.contrastText(color)
		button.TextTransparency = if tired then 0.5 else 0
		button.BackgroundTransparency = if tired then 0.4 else 0.1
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
