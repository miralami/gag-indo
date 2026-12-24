--!strict
-- NongkrongService: what the lobby behind the market does (words and numbers in Shared/Nongkrong). The cinema shows its slides,
-- the ojek takes a player home to their land. Who appears here on joining: LobbyArrival. Off: Nongkrong.ENABLED.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Nongkrong = require(Shared.Nongkrong)
local Strings = require(Shared.Strings)

local PlotService = require(script.Parent.Parent.Farm.PlotService)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Props = require(script.Parent.Props)

local NongkrongService = {}

local caught: string? = nil -- who was raided last

local function facts(): { [string]: string }
	local out: { [string]: string } = {}
	local most = 0
	for _, player in Players:GetPlayers() do
		local cash = player:GetAttribute("Cash")
		if type(cash) == "number" and cash > most then
			most = cash
			out.juragan, out.uang = player.DisplayName, Strings.formatNumber(cash, "id")
		end
	end
	if caught then
		out.kena = caught
	end
	return out
end

local function label(parent: Instance, y: number, height: number, font: Enum.Font, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.fromScale(0.5, y)
	text.Size = UDim2.fromScale(0.92, height)
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextColor3 = color
	text.TextScaled = true
	text.Parent = parent
	return text
end

local function startCinema(screen: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Film"
	gui.Face = Enum.NormalId.Back -- +Z, towards the stands
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	gui.MaxDistance = 320
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fade = Instance.new("UIGradient") -- an old projector: the edges stay dim
	fade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 150, 150)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 150)),
	})
	fade.Parent = back
	local cream = Color3.fromRGB(255, 240, 205)
	local icon = label(back, 0.08, 0.42, Enum.Font.FredokaOne, Color3.new(1, 1, 1))
	local title = label(back, 0.53, 0.19, Enum.Font.FredokaOne, cream)
	local line = label(back, 0.75, 0.13, Enum.Font.GothamBold, cream)
	gui.Parent = screen

	task.spawn(function()
		local index = 0
		while screen.Parent do
			local text
			index, text = Nongkrong.after(index, facts())
			local slide = Nongkrong.SLIDES[index]
			back.BackgroundColor3 = Color3.fromHex(slide.back)
			icon.Text, title.Text, line.Text = slide.icon, slide.title, text
			task.wait(Nongkrong.SLIDE_SECONDS)
		end
	end)
end

local function startOjek(post: Model)
	local stand = Instance.new("Part")
	stand.Name = "TukangOjek"
	stand.Anchored = true
	stand.CanCollide, stand.CanQuery, stand.CanTouch = false, false, false
	stand.Transparency = 1
	stand.Size = Vector3.one
	stand.CFrame = post:GetPivot() * CFrame.new(0, 3.5, 3)
	local prompt = Props.prompt(stand, "Ojek desa", "Ke lahanku")
	prompt.MaxActivationDistance = 12
	CollectionService:AddTag(prompt, "OjekPrompt") -- client/UI/Tiles translates it
	prompt.Triggered:Connect(function(player)
		if RateLimit.allow(player, "Ojek", 1, 1) and not RaidService.isBusy(player) then
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and not humanoid.SeatPart then
				PlotService.teleportToPlot(player)
			end
		end
	end)
	stand.Parent = post
end

function NongkrongService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no lobby
	local place = map and map:FindFirstChild(Nongkrong.FOLDER)
	if not Nongkrong.ENABLED or not place then
		return
	end
	local screen = place:FindFirstChild(Nongkrong.SCREEN)
	if screen and screen:IsA("BasePart") then
		startCinema(screen)
	end
	local post = place:FindFirstChild(Nongkrong.OJEK)
	if post and post:IsA("Model") then
		startOjek(post)
	end
	local function watch(player: Player)
		player:GetAttributeChangedSignal("InRaid"):Connect(function()
			if player:GetAttribute("InRaid") then
				caught = player.DisplayName
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	print("[Nongkrong] lobby ready")
end

return NongkrongService
