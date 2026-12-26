-- Loading: the first thing a player sees. A photograph of the village, the name, a bar that follows what really happens
-- (Tahap) and a joke. It takes itself away; nothing else in the game knows about it except the attribute KlienSiap.

local ContentProvider = game:GetService("ContentProvider")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Isi = require(script.Parent:WaitForChild("Isi"))
local Tahap = require(script.Parent:WaitForChild("Tahap"))

local PHOTO_SECONDS = 6
local TIP_SECONDS = 5
local CREAM, INK, SOFT = Color3.fromHex("fff6dc"), Color3.fromHex("2b2118"), Color3.fromHex("d8cbb0")
local COIN = Color3.fromHex("ffd23f")
local BODY = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)

local player = Players.LocalPlayer
local lang = Isi.lang(LocalizationService.RobloxLocaleId)
local words = Isi.WORDS[lang]

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class) :: any
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function text(props: { [string]: any }, parent: Instance): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = BODY,
		TextColor3 = CREAM,
		TextSize = 16,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0),
	})
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

local gui = make("ScreenGui", {
	Name = "Loading",
	DisplayOrder = 1000,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))
-- A button, so that no touch reaches the game underneath.
local root = make("TextButton", {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = INK,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Selectable = false,
	ClipsDescendants = true,
}, gui)
local photos: { ImageLabel } = {}
for index, id in Isi.PHOTOS do
	photos[index] = make("ImageLabel", {
		Name = "Foto" .. index,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.04, 1.04),
		BackgroundTransparency = 1,
		Image = "rbxassetid://" .. id,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
	}, root)
end
local shade = make("Frame", {
	Name = "Gelap",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BorderSizePixel = 0,
	ZIndex = 2,
}, root)
make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.45, 0.6),
		NumberSequenceKeypoint.new(1, 0.08),
	}),
}, shade)
local front = make("CanvasGroup", {
	Name = "Depan",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, root)
if Isi.LOGO > 0 then
	local logo = make("ImageLabel", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.63),
		Size = UDim2.fromScale(0.8, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://" .. Isi.LOGO,
		ScaleType = Enum.ScaleType.Fit,
	}, front)
	make("UIAspectRatioConstraint", { AspectRatio = Isi.LOGO_RATIO }, logo)
else
	text({
		Name = "Nama",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.new(0.9, 0, 0, 80),
		Font = Enum.Font.LuckiestGuy,
		TextSize = 64,
		Text = Isi.NAME,
	}, front)
end
local track = make("Frame", {
	Name = "Bilah",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.7),
	Size = UDim2.new(0.34, 0, 0, 6),
	BackgroundColor3 = CREAM,
	BackgroundTransparency = 0.75,
	BorderSizePixel = 0,
}, front)
make("UISizeConstraint", { MinSize = Vector2.new(240, 6), MaxSize = Vector2.new(460, 6) }, track)
local fill =
	make("Frame", { Name = "Isi", Size = UDim2.fromScale(0, 1), BackgroundColor3 = COIN, BorderSizePixel = 0 }, track)
local status = text(
	{ Name = "Status", Position = UDim2.new(0.5, 0, 0.7, 16), Size = UDim2.new(0.8, 0, 0, 22), Text = words.desa },
	front
)
local tip = text({
	Name = "Tips",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.new(0.8, 0, 0, 38),
	TextSize = 14,
	TextColor3 = SOFT,
	Text = "",
}, front)

ReplicatedFirst:RemoveDefaultLoadingScreen()

local progress: Tahap.Progress = {}
local startedAt = os.clock()

-- the village
task.spawn(function()
	if not game:IsLoaded() then
		-- There is no number for this; the bar creeps so that it is seen to be alive.
		local waiting = true
		task.spawn(function()
			while waiting do
				progress.desa = math.min(0.9, 1 - math.exp(-(os.clock() - startedAt) / 6))
				task.wait(0.1)
			end
		end)
		game.Loaded:Wait()
		waiting = false
	end
	task.wait()
	progress.desa = 1
end)

-- the pictures: this screen's own first, then every icon of the first minutes
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync(photos)
	end)
	local map = ReplicatedStorage:WaitForChild("Shared", 30)
	local module = map and map:WaitForChild("IconMap", 30)
	local list: { ImageLabel } = {}
	if module and module:IsA("ModuleScript") then
		local ok, icons = pcall(require, module)
		for _, group in if ok then { icons.crops, icons.hud, icons.phoneApps, icons.currency } else {} do
			for _, entry in group do
				if type(entry) == "table" and type(entry.id) == "number" and entry.id > 0 then
					table.insert(list, make("ImageLabel", { Image = "rbxassetid://" .. entry.id })) -- a bare id is not fetched as a picture
				end
			end
		end
	end
	local count = 0
	pcall(function()
		ContentProvider:PreloadAsync(list, function()
			count += 1
			progress.gambar = count / math.max(1, #list)
		end)
	end)
	for _, picture in list do
		picture:Destroy()
	end
	progress.gambar = 1
end)

-- the save, and the client
local function follow(id: string, attribute: string)
	local function look()
		if player:GetAttribute(attribute) ~= nil then
			progress[id] = 1
		end
	end
	player:GetAttributeChangedSignal(attribute):Connect(look)
	look()
end
follow("simpanan", "Cash")
follow("siap", "KlienSiap")

local open = true

-- photographs that change slowly and drift a little
task.spawn(function()
	local index = 0
	while open and #photos > 0 do
		local old = photos[index]
		index = index % #photos + 1
		local new = photos[index]
		new.Size = UDim2.fromScale(1.02, 1.02)
		TweenService
			:Create(
				new,
				TweenInfo.new(PHOTO_SECONDS + 2, Enum.EasingStyle.Linear),
				{ Size = UDim2.fromScale(1.1, 1.1) }
			)
			:Play()
		TweenService:Create(new, TweenInfo.new(0.9), { ImageTransparency = 0 }):Play()
		if old and old ~= new then
			TweenService:Create(old, TweenInfo.new(0.9), { ImageTransparency = 1 }):Play()
		end
		if #photos == 1 then
			return
		end
		task.wait(PHOTO_SECONDS)
	end
end)
task.spawn(function()
	local index = math.random(#Isi.TIPS)
	while open do
		tip.Text = string.format(words.tip, (Isi.TIPS[index] :: any)[lang])
		index = index % #Isi.TIPS + 1
		task.wait(TIP_SECONDS)
	end
end)

local shown = 0
local tapped = false
root.Activated:Connect(function()
	tapped = Tahap.maySkip(progress, os.clock() - startedAt)
end)
while true do
	local dt = RunService.RenderStepped:Wait()
	local elapsed = os.clock() - startedAt
	shown = Tahap.follow(shown, Tahap.total(progress, elapsed), dt)
	fill.Size = UDim2.fromScale(shown, 1)
	local step = Tahap.current(progress, elapsed)
	if not step then
		status.Text = words.done
	elseif Tahap.maySkip(progress, elapsed) then
		status.Text = words.skip
	else
		status.Text = `{words[step]}  {math.floor(shown * 100)}%`
	end
	if tapped or (Tahap.done(progress, elapsed) and shown >= 0.995) then
		break
	end
end

open = false
status.Text = words.done
fill.Size = UDim2.fromScale(1, 1)
task.wait(0.35)
root.Active = false
local fade = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
TweenService:Create(front, fade, { GroupTransparency = 1 }):Play()
TweenService:Create(root, fade, { BackgroundTransparency = 1 }):Play()
TweenService:Create(shade, fade, { BackgroundTransparency = 1 }):Play()
for _, photo in photos do
	TweenService:Create(photo, fade, { ImageTransparency = 1 }):Play()
end
task.wait(0.65)
gui:Destroy()
