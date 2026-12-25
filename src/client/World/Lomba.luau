--!strict
-- Lomba (client): shows everybody on the greased pole and in the sacks where the server says they are (Config/Lomba), and gives
-- the player the bar with the swinging marker and one big button (Space works too).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Lomba)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)

local Audio = require(script.Parent.Parent.Audio)
local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Parent.UI.Kit)
local Theme = require(script.Parent.Parent.UI.Theme)

local Lomba = {}

local CLIMB = "rbxassetid://507765644" -- Roblox's own R15 climb
local TUMBLE = 0.9 -- seconds of lying in the dust

type Shown = { game: string, lane: number, at: number, track: AnimationTrack? }
local shown: { [Player]: Shown } = {}
local player = Players.LocalPlayer

local function climbTrack(who: Player): AnimationTrack?
	local character = who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = CLIMB
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok or not track then
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action2
	track.Looped = true
	track:Play(0.1, 1, 0)
	return track
end

local function number(who: Player, name: string): number
	local value = who:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Where a player's middle is with this much done.
local function place(who: Player, item: Shown, now: number): CFrame
	local fell = now - number(who, "LombaJatuh")
	if item.game == "panjat" then
		local pole = Config.pole
		-- several climbers hang round the pole, each on their own side
		local around = CFrame.Angles(0, who.UserId % 4 * math.pi / 2, 0)
		local shake = if fell < 0.5 then math.sin(now * 40) * 0.06 else 0
		return CFrame.new(pole.x, pole.y + item.at, pole.z) * around * CFrame.new(shake, 0, 1.35)
	end
	local track = Config.track
	local step = item.at % 4.2 / 4.2
	local hop = math.sin(step * math.pi) * 1.5
	local flat = CFrame.new(track.x - item.at, track.y + hop, track.z + (item.lane - 1) * track.lane)
		* CFrame.Angles(0, math.pi / 2, 0)
	if fell < TUMBLE then
		return flat * CFrame.new(0, -1.7, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	return flat
end

local function show(dt: number)
	local now = Workspace:GetServerTimeNow()
	for _, who in Players:GetPlayers() do
		local value = who:GetAttribute("Lomba")
		local item = shown[who]
		if type(value) ~= "string" then
			if item then
				shown[who] = nil
				if item.track then
					item.track:Stop(0.1)
				end
			end
			continue
		end
		if not item then
			local name, lane = string.match(value, "^(%a+):(%d+)$")
			if not name then
				continue
			end
			item = { game = name, lane = tonumber(lane) or 1, at = 0, track = nil }
			shown[who] = item
			if name == "panjat" then
				item.track = climbTrack(who)
			end
		end
		local goal = number(who, "LombaMaju")
		local pace = if item.game == "panjat" then 9 else 11
		local before = item.at
		item.at += math.clamp(goal - item.at, -14 * dt, pace * dt)
		if item.track then
			item.track:AdjustSpeed(if math.abs(item.at - before) > 1e-3 then 1.4 else 0)
		end
		local character = who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.CFrame = place(who, item, now)
			if who == player then
				root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			end
		end
	end
end

local function mountBar()
	local gui = Theme.screenGui("Lomba", 22)
	local frame = Theme.new("Frame", {
		Name = "Game",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.94, 0),
		Size = UDim2.fromOffset(420, 150),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	local title = Kit.outlined({ Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 22, Parent = frame })
	local bar = Theme.new("Frame", {
		Name = "Bar",
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Theme.inkSoft, -- dark against bright, not red against green
		BorderSizePixel = 0,
		Parent = frame,
	}, { Theme.corner(nil, 8), Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }) })
	local green = Theme.new("Frame", {
		Name = "Green",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.2, 1),
		BackgroundColor3 = Kit.color("buy"),
		BorderSizePixel = 0,
		Parent = bar,
	})
	Theme.new("Frame", {
		Name = "Middle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1 / 3, 1),
		BackgroundColor3 = Kit.boldColor("take"),
		BorderSizePixel = 0,
		Parent = green,
	})
	local marker = Theme.new("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 8, 1, 14),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = bar,
	}, { Theme.new("UIStroke", { Color = Kit.boldColor("cream"), Thickness = 2 }) })
	local _, button = Kit.button("primary", {
		Name = "Press",
		Position = UDim2.fromOffset(60, 76),
		Size = UDim2.new(1, -170, 0, 70),
		Text = "",
		Parent = frame,
	})
	button.TextSize = 24
	local _, quit = Kit.button("secondary", {
		Name = "Quit",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 86),
		Size = UDim2.fromOffset(98, 50),
		Text = "",
		Parent = frame,
	})
	local function press()
		if frame.Visible then
			Audio.play("ui_click")
			Remotes.Lomba_Act:FireServer("tekan", Workspace:GetServerTimeNow())
		end
	end
	button.Activated:Connect(press)
	quit.Activated:Connect(function()
		Remotes.Lomba_Act:FireServer("keluar")
	end)
	UserInputService.InputBegan:Connect(function(input, busy)
		if not busy and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			press()
		end
	end)
	player:GetAttributeChangedSignal("LombaJatuh"):Connect(function()
		if player:GetAttribute("LombaJatuh") then
			frame.Position = UDim2.new(0.5, 10, 0.94, 0)
			task.delay(0.08, function()
				frame.Position = UDim2.new(0.5, 0, 0.94, 0)
			end)
		end
	end)

	return function()
		local item = shown[player]
		frame.Visible = item ~= nil
		if not item then
			return
		end
		local lang, now = Language.current(), Workspace:GetServerTimeNow()
		local game = Config.games[item.game]
		local progress = number(player, "LombaMaju")
		local wait = number(player, "LombaMulai") - now
		local company = 0
		for who, other in shown do
			if who ~= player and other.game == "panjat" and item.game == "panjat" then
				company += 1
			end
		end
		green.Size = UDim2.fromScale(Config.width(game, company), 1)
		marker.Position = UDim2.fromScale(Config.marker(game, progress / game.goal, now), 0.5)
		title.Text = if wait > 0
			then Strings.get(lang, "lomba_ready", math.ceil(wait))
			else Strings.get(lang, "lomba_" .. item.game, math.floor(progress / game.goal * 100 + 0.5))
		button.Text = Strings.get(lang, "lomba_press_" .. item.game)
		quit.Text = Strings.get(lang, "lomba_quit")
	end
end

function Lomba.start()
	if not Config.enabled then
		return
	end
	local paint = mountBar()
	RunService.PreSimulation:Connect(show)
	RunService.PreRender:Connect(function()
		show(0) -- once more after the network has moved the others
		paint()
	end)
end

return Lomba
