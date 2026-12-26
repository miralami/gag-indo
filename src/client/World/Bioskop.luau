--!strict
-- Bioskop: plays the film a new player sees once (script and cameras: Config/Pembukaan, the rail: shared/RelKamera). It is all on
-- this one screen: a copy of the angkot, the people in it and a copy of the player. The real body waits at the farm, where the
-- last shot ends.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AngkotConfig = require(Shared.Config.Angkot)
local DayCycle = require(Shared.World.DayCycle)
local Pose = require(Shared.World.Pose)
local Film = require(Shared.Config.Pembukaan)
local PathLine = require(Shared.PathLine)
local RelKamera = require(Shared.RelKamera)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)
local Ukuran = require(Shared.Config.Ukuran)
local Isi = require(game:GetService("ReplicatedFirst"):WaitForChild("Loading"):WaitForChild("Isi"))

local Audio = require(script.Parent.Parent.Audio)
local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Parent.UI.Kit)
local Theme = require(script.Parent.Parent.UI.Theme)
local PoseBody = require(script.Parent.PoseBody)

local Bioskop = {}

local player = Players.LocalPlayer
local SINK = "BioskopDiam"
local CUT = 0.3 -- seconds of black between two shots
local BAR = 0.11 -- height of the black bars, of the screen
local AWAY, PULL = 24, 10 -- studs a second when it drives off, and how fast it gets there
local BRAKE = 21 -- studs/s², a hard stop
local LEAN = 0.05 -- how far the hand moves the camera, in studs, at `shake` 1
local STOP_CLEAR = 44 -- studs from a stop at which somebody is put down
local running = false

local function vector(at: { number }): Vector3
	return Vector3.new(at[1], at[2], at[3])
end

-- The road ------------------------------------------------------------------------------------------------------------------

local function frameAt(line: PathLine.Line, studs: number): CFrame
	local ax, az = PathLine.at(line, studs + 5)
	local bx, bz = PathLine.at(line, studs - 5)
	return CFrame.new((ax + bx) / 2, AngkotConfig.floor, (az + bz) / 2)
		* CFrame.Angles(0, math.atan2(ax - bx, az - bz), 0)
end

local function nearest(line: PathLine.Line, to: Vector3): number
	local best, distance = 0, math.huge
	for studs = 0, line.length, 3 do
		local x, z = PathLine.at(line, studs)
		local d = (x - to.X) ^ 2 + (z - to.Z) ^ 2
		if d < distance then
			best, distance = studs, d
		end
	end
	return best
end

-- The set ------------------------------------------------------------------------------------------------------------------

local function still(model: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		elseif
			part:IsA("LuaSourceContainer")
			or part:IsA("Sound")
			or part:IsA("BillboardGui")
			or part:IsA("Highlight")
			or part:IsA("ProximityPrompt")
		then
			part:Destroy()
		end
	end
end

-- What drivers write over the windscreen, on the inside, and the ball that hangs from the mirror.
local function trinkets(car: Model)
	local base = car:GetPivot()
	local board = Instance.new("Part")
	board.Name = "Stiker"
	board.Anchored, board.CanCollide, board.CanQuery, board.CanTouch = true, false, false, false
	board.Size, board.Color = Vector3.new(5.4, 0.62, 0.05), Color3.fromHex("ffd23f")
	board.Material = Enum.Material.SmoothPlastic
	board.CFrame = base * CFrame.new(0, 8.25, 5.7)
	board.Parent = car
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode, face.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	face.Parent = board
	Theme.label({
		Size = UDim2.fromScale(1, 1),
		Font = Theme.displayFont,
		TextColor3 = Theme.ink,
		Text = Strings.get(Language.current(), "buka_stiker"),
		Parent = face,
	})
	local ball = Instance.new("Part")
	ball.Name = "Bola"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
	ball.Size, ball.Color, ball.Material = Vector3.one * 0.42, Color3.fromHex("ffd23f"), Enum.Material.SmoothPlastic
	ball.CFrame = base * CFrame.new(0, 6.75, 6)
	ball.Parent = car
end

type Actor = { body: PoseBody.Body, seat: CFrame?, quiet: string, talk: string, head: BasePart? }

local function copyOfPlayer(): Model?
	local character = player.Character
	if not character or not character:FindFirstChild("LowerTorso") then
		return nil -- an old six-part body cannot sit down: the film goes on without it
	end
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = was
	return copy
end

local function actors(folder: Folder): { [string]: Actor }
	local life = ReplicatedStorage:FindFirstChild("VillageLife")
	local templates = life and life:FindFirstChild("Templates")
	local list: { [string]: Actor } = {}
	local seed = 0
	for name, role in Film.cast do
		local map = Workspace:FindFirstChild("JuraganMap")
		local template = if role.template and templates
			then templates:FindFirstChild(role.template)
			elseif role.village and map then map:FindFirstChild(role.village, true)
			else nil
		local model: Model? = nil
		if template and template:IsA("Model") then
			local copy = template:Clone()
			if role.template then -- who stands in the map has their size already
				copy:ScaleTo(copy:GetScale() * Ukuran.PERSON)
			end
			model = copy
		elseif name == "kamu" then
			model = copyOfPlayer()
		end
		if model then
			still(model)
			seed += 3.7
			local body = PoseBody.new(model, role.pose, seed)
			if body then
				model.Name = name
				model.Parent = folder
				local head = model:FindFirstChild("Head")
				list[name] = {
					body = body,
					seat = if role.at
						then CFrame.new(vector(role.at)) * CFrame.Angles(0, math.rad(role.turn or 0), 0)
						else nil,
					quiet = role.pose,
					talk = role.talk or role.pose,
					head = if head and head:IsA("BasePart") then head else nil,
				}
			else
				model:Destroy()
			end
		end
	end
	return list
end

-- The screen --------------------------------------------------------------------------------------------------------------

type Screen = {
	gui: ScreenGui,
	black: Frame,
	name: TextLabel,
	words: TextLabel,
	hint: TextLabel,
	logo: ImageLabel,
	bars: { Frame },
	tapped: () -> boolean,
	skipped: () -> boolean,
}

local function screen(): Screen
	local compact = Kit.mode() == "compact"
	local gui = Theme.screenGui("Bioskop", 900)
	gui.ScreenInsets = Enum.ScreenInsets.None
	local tap, skip = false, false
	local sheet = Theme.new("TextButton", { -- the whole screen goes on to the next line; no touch reaches the game
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Selectable = false,
		Parent = gui,
	})
	sheet.Activated:Connect(function()
		tap = true
	end)
	local bars = {}
	for index, top in { true, false } do
		bars[index] = Theme.new("Frame", {
			AnchorPoint = Vector2.new(0, if top then 0 else 1),
			Position = UDim2.fromScale(0, if top then 0 else 1),
			Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = Color3.new(),
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = gui,
		})
	end
	local plate = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1 - BAR, -10),
		Size = UDim2.new(0.78, 0, 0, if compact then 78 else 104),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = gui,
	}, { Theme.new("UISizeConstraint", { MaxSize = Vector2.new(820, 120) }) })
	local name = Kit.outlined({
		Name = "Nama",
		Size = UDim2.new(1, 0, 0, 24),
		TextSize = if compact then 17 else 22,
		Text = "",
		TextColor3 = Kit.boldColor("coin"),
		Parent = plate,
	})
	local words = Kit.text("body", {
		Name = "Kata",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -24),
		Text = "",
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Kit.boldColor("cream"),
		Parent = plate,
	})
	words.TextSize = if compact then 19 else 25
	words.FontFace = Theme.weight(Enum.FontWeight.ExtraBold)
	Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2.5, Parent = words })
	local hint = Kit.text("caption", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(300, 16),
		Text = Strings.get(Language.current(), "buka_next"),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Kit.boldColor("cream"),
		TextTransparency = 0.45,
		ZIndex = 3,
		Parent = gui,
	})
	local logo = Theme.new("ImageLabel", {
		Name = "Judul",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://" .. Isi.LOGO,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 3,
		Parent = gui,
	}, { Theme.new("UIScale", { Scale = 0 }) })
	local holder, button = Kit.button("secondary", {
		Name = "Lewati",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, GuiService:GetGuiInset().Y + 6),
		Size = UDim2.fromOffset(110, 46),
		Text = Strings.get(Language.current(), "buka_skip"),
		Parent = gui,
	})
	holder.ZIndex = 4
	button.Activated:Connect(function()
		Audio.play("ui_click")
		skip = true
	end)
	local black = Theme.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(),
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = gui,
	})
	return {
		gui = gui,
		black = black,
		name = name,
		words = words,
		hint = hint,
		logo = logo,
		bars = bars,
		tapped = function()
			local was = tap
			tap = false
			return was
		end,
		skipped = function()
			return skip
		end,
	}
end

-- The film ----------------------------------------------------------------------------------------------------------------

-- Where to stand when somebody gets off: every farm has other things beside its road (a shelter, a timetable, a lamp).
-- All on the side where they stand, so that the angkot never hides them.
local KERBS = { { 13, 4.6, 17 }, { 17, 5, 11 }, { 13, 4.6, -15 }, { 18, 5.5, 0 }, { 9, 5, 23 }, { 22, 7, 9 } }
local function clearView(at: CFrame, folder: Folder): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder, player.Character :: any }
	local targets = {
		at * Vector3.new(7.5, 3.4, 2),
		at * Vector3.new(7.5, 1.4, 2),
		at * Vector3.new(2, 6, 4),
		at * Vector3.new(1, 4, 9),
	}
	local best, most = at * vector(KERBS[1]), -1
	for _, spot in KERBS do
		local eye, clear = at * vector(spot), 0
		local near = #Workspace:GetPartBoundsInRadius(eye, 2)
		for _, target in targets do
			-- (a cast does not see what it begins in)
			if near == 0 and not Workspace:Spherecast(eye, 1.1, target - eye, params) then -- as wide as a lamp post is in the way
				clear += 1
			end
		end
		if clear > most then
			best, most = eye, clear
		end
	end
	return best
end

local function hideHud(mine: ScreenGui): () -> ()
	local hidden: { ScreenGui } = {}
	local home = player:WaitForChild("PlayerGui")
	local function hide(gui: Instance)
		if gui:IsA("ScreenGui") and gui ~= mine and gui.Name ~= "Loading" and gui.Enabled then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
	for _, gui in home:GetChildren() do
		hide(gui)
	end
	local added = home.ChildAdded:Connect(hide)
	return function()
		added:Disconnect()
		for _, gui in hidden do
			if gui.Parent then
				gui.Enabled = true
			end
		end
	end
end

-- The owner's music (Config/Pembukaan). Nothing to hear until its number is filled in.
local function music(id: number, looped: boolean): Sound?
	if id == 0 then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Looped, sound.Volume = "rbxassetid://" .. id, looped, Film.music.volume
	sound.Parent = SoundService
	sound:Play()
	if not looped then
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
	return sound
end

local function hush(sound: Sound?)
	if sound and sound.Parent then
		TweenService:Create(sound, TweenInfo.new(1), { Volume = 0 }):Play()
		Debris:AddItem(sound, 1.1)
	end
end

-- The name of the game: it lands, stays, and goes before the camera is home.
local function title(logo: ImageLabel)
	local scale = logo:FindFirstChildOfClass("UIScale")
	if not scale then
		return
	end
	logo.Visible = true
	scale.Scale, logo.ImageTransparency = 1.5, 1
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService:Create(logo, TweenInfo.new(0.2), { ImageTransparency = 0 }):Play()
	task.delay(3.6, function()
		TweenService:Create(logo, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
	end)
end

local function play(show: Screen)
	local lang = Language.current()
	local function t(key: string): string
		return Strings.get(lang, key)
	end
	local camera = Workspace.CurrentCamera
	local character = player.Character or player.CharacterAdded:Wait()
	local home = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not camera or not home then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "Bioskop"
	folder.Parent = Workspace
	local life = ReplicatedStorage:FindFirstChild("VillageLife")
	local templates = life and life:FindFirstChild("Templates")
	local shell = templates and templates:FindFirstChild("angkot")
	if not shell or not shell:IsA("Model") then
		return
	end
	local car = shell:Clone()
	still(car)
	trinkets(car)
	car.Parent = folder
	local wheels = {}
	for _, part in car:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Roda" then
			local lies = car:GetPivot():ToObjectSpace(part.CFrame)
			table.insert(wheels, { part = part, at = CFrame.new(lies.Position), lies = lies.Rotation })
		end
	end
	local cast = actors(folder)
	local line = AngkotConfig.timeline().line

	-- the gate, but not right at a stop: the shelter and the timetable would stand in the picture
	local gate = nearest(line, home.Position)
	for _ = 1, 12 do
		local x, z = PathLine.at(line, gate)
		-- and not where a lamp or a sign stands beside the door
		local beside = frameAt(line, gate) * CFrame.new(8, 4.5, 3)
		local close = #Workspace:GetPartBoundsInBox(beside, Vector3.new(7.5, 5, 12)) > 0
		for _, stop in AngkotConfig.stops do
			close = close or (stop.x - x) ^ 2 + (stop.z - z) ^ 2 < STOP_CLEAR ^ 2
		end
		if not close then
			break
		end
		gate += 8
	end
	local anchors: { [string]: number } = { gerbang = gate }
	for name, at in Film.anchors do
		anchors[name] = nearest(line, Vector3.new(at[1], 0, at[2]))
	end
	local kerb = clearView(frameAt(line, gate), folder)

	-- the farm: the player's own place, level, with 0 on the ground
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder, character }
	local floor = Workspace:Raycast(home.Position, Vector3.new(0, -20, 0), params)
	local ahead = home.CFrame.LookVector * Vector3.new(1, 0, 1)
	local ground =
		Vector3.new(home.Position.X, if floor then floor.Position.Y else home.Position.Y - 3, home.Position.Z)
	local farm = CFrame.lookAt(ground, ground + ahead)

	local lens = Instance.new("DepthOfFieldEffect")
	lens.Name = "BioskopLensa"
	lens.FarIntensity, lens.NearIntensity, lens.InFocusRadius = 0.32, 0.5, 5
	lens.Enabled = false
	lens.Parent = Lighting
	local glow = Instance.new("PointLight") -- a phone, held under a face
	glow.Color, glow.Range, glow.Brightness = Color3.fromHex("8fd3ff"), 7, 0

	local shot: Film.Shot = Film.shots[1]
	local studs, speed, anchor, wanted = 0, 0, 0, nil :: number?
	local keys, began, stay = shot.keys, os.clock(), 4
	local speaker: string?, manner: string? = nil, nil

	local function worldOf(frame: CFrame): (any) -> { number }
		return function(at: any): { number }
			local place: Vector3
			if type(at) == "table" then
				place = frame * vector(at)
			elseif at == "kerb" then
				place = kerb
			elseif at == "aku" then
				local head = character:FindFirstChild("Head")
				place = if head and head:IsA("BasePart") then head.Position else home.Position + Vector3.yAxis * 1.5
			else
				local actor = cast[at]
				place = if actor and actor.head then actor.head.Position else (frame * CFrame.new(0, 5.5, 0)).Position
			end
			return { place.X, place.Y, place.Z }
		end
	end

	-- one step of everything that moves
	local step = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		if shot.car and shot.car.stop then
			speed = math.min(speed, math.sqrt(math.max(0, 2 * BRAKE * (anchor - studs))))
		elseif wanted then
			speed = math.min(wanted, speed + PULL * dt)
		end
		studs += speed * dt
		local frame = frameAt(line, studs)
		if car.Parent then
			-- it dives when it brakes, and a road like this one is felt
			local rough = math.min(speed / 22, 1)
			local tilt = CFrame.new(0, math.noise(now * 3.1, 3) * 0.06 * rough, 0)
				* CFrame.Angles(math.noise(now * 2.3, 9) * 0.012 * rough, 0, math.noise(now * 1.9, 5) * 0.014 * rough)
			frame *= tilt
			car:PivotTo(frame)
			for _, wheel in wheels do
				wheel.part.CFrame = frame
					* wheel.at
					* CFrame.Angles(studs / (wheel.part.Size.Y / 2) % (2 * math.pi), 0, 0)
					* wheel.lies
			end
		end
		local base = if shot.at == "angkot"
			then frame
			elseif shot.at == "jalan" then frameAt(line, anchor)
			elseif shot.at == "kamu" then farm
			else CFrame.new()
		for name, actor in cast do
			local place = shot.people and shot.people[name]
			if actor.body.model.Parent then
				actor.body.pose = if speaker == name then manner or actor.talk else actor.quiet
				if place then
					actor.body.pose = if speaker == name and not place.pose
						then manner or actor.talk
						else (place.pose or actor.quiet)
					PoseBody.place(
						actor.body,
						base * CFrame.new(vector(place.at)) * CFrame.Angles(0, math.rad(place.turn), 0),
						now
					)
				elseif actor.seat then
					PoseBody.place(actor.body, frame * actor.seat, now)
				end
			end
		end
		local view = RelKamera.at(keys, now - began, stay, shot.flow and keys == shot.keys, worldOf(base))
		local eye, target = vector(view.from), vector(view.look)
		local shake = (shot.shake or 0) * LEAN
		eye += Vector3.new(math.noise(now * 1.7, 1), math.noise(now * 2.6, 7), math.noise(now * 1.3, 4)) * shake * 2
		local distance = (target - eye).Magnitude
		camera.FieldOfView = if shot.hold then RelKamera.hold(shot.hold, distance) else view.fov
		camera.CFrame = CFrame.lookAt(eye, target)
			* CFrame.Angles(
				math.noise(now * 1.9, 11) * shake * 0.12,
				math.noise(now * 1.5, 13) * shake * 0.12,
				math.rad(view.roll)
			)
		lens.FocusDistance = distance
		glow.Brightness = if shot.phone then 2.2 + 0.8 * math.noise(now * 6) else 0
	end)

	local function fade(to: number)
		TweenService:Create(show.black, TweenInfo.new(CUT), { BackgroundTransparency = to }):Play()
		task.wait(CUT)
	end

	-- the angles, in the order they are cut
	local function point(at: { RelKamera.Key }, seconds: number)
		keys, began, stay = at, os.clock(), seconds
	end

	local function stage(next: Film.Shot)
		shot = next
		camera.CameraType = Enum.CameraType.Scriptable
		local drive = next.car
		car.Parent = if drive then folder else nil
		wanted = nil
		if drive and drive.anchor then
			anchor = anchors[drive.anchor]
			studs, speed = anchor + (drive.from or 0), drive.speed or 0
		end
		for name, actor in cast do
			local place = next.people and next.people[name]
			local seen = place ~= nil or (drive ~= nil and actor.seat ~= nil)
			if next.hidden and table.find(next.hidden, name) then
				seen = false
			end
			actor.body.model.Parent = if seen then folder else nil
			-- sitting or standing changes how high the hips are
			local pose = if place then place.pose or actor.quiet else actor.quiet
			if seen and Pose.sits(pose) ~= Pose.sits(actor.body.pose) then
				local again = PoseBody.new(actor.body.model, pose, actor.body.seed)
				actor.body = again or actor.body
			end
		end
		lens.Enabled = next.sharp == true
	end

	-- One line: it writes itself, a tap finishes it, the next tap goes on. True when the film is to stop.
	local function say(said: Film.Line): boolean
		local text = t(said.key)
		speaker, manner = said.who, said.pose
		show.name.Text = if said.who then t("buka_who_" .. said.who) else ""
		show.words.Text = text
		show.words.MaxVisibleGraphemes = 0
		local at, full = os.clock(), utf8.len(text) or #text
		local done: number? = nil
		show.tapped()
		while true do
			RunService.RenderStepped:Wait()
			if show.skipped() then
				return true
			end
			local now, tapped = os.clock(), show.tapped()
			if not done then
				local count = math.floor((now - at) * 42)
				if tapped or count >= full then
					count, done = -1, now
				end
				show.words.MaxVisibleGraphemes = count
			elseif tapped or now - done > Film.readSeconds(text) - full / 42 then
				return false
			end
		end
	end

	-- Waits until so many seconds after `since`; a tap ends it. True when the film is to stop.
	local function hold(since: number, seconds: number): boolean
		show.tapped()
		while os.clock() - since < seconds do
			RunService.RenderStepped:Wait()
			if show.skipped() then
				return true
			elseif show.tapped() then
				return false
			end
		end
		return false
	end

	for _, bar in show.bars do
		TweenService:Create(bar, TweenInfo.new(0.8), { Size = UDim2.fromScale(1, BAR) }):Play()
	end
	local score = music(Film.music.film, true)
	local stopped = false
	for index, next in Film.shots do
		if index > 1 and next.black then
			show.words.Text, show.name.Text = "", ""
			fade(0)
		end
		show.words.Text, show.name.Text, speaker = "", "", nil
		stage(next)
		local lines = next.lines or {} :: { Film.Line }
		-- the shot's own keys run until the first line that brings its own
		local own = next.wait or 0
		for _, said in lines do
			if said.keys then
				break
			end
			own += Film.readSeconds(t(said.key))
		end
		if #lines == 0 or not lines[#lines].keys then
			own = math.max(own, next.seconds or 0)
		end
		local start = os.clock()
		point(next.keys, own)
		if next.black or index == 1 then
			fade(1)
		end
		if next.phone then
			local actor = cast.bapak
			glow.Parent = actor and actor.head or nil
			Audio.play("ui_click")
		end
		if next.logo then
			hush(score)
			stopped = hold(start, next.logo)
			music(Film.music.title, false)
			title(show.logo)
		elseif next.wait then
			stopped = hold(start, next.wait)
		end
		for number, said in lines do
			if stopped then
				break
			end
			if number == #lines and next.car and next.car.go then
				wanted = AWAY -- it drives off while they still talk
			end
			if said.keys then
				point(said.keys, Film.readSeconds(t(said.key)))
			end
			stopped = say(said)
		end
		if not stopped and next.seconds and (#lines == 0 or not lines[#lines].keys) then
			stopped = hold(start, next.seconds)
		end
		if stopped or not player.Character then
			break
		end
	end
	if stopped then
		fade(0)
	end
	hush(score)
	step:Disconnect()
	lens:Destroy()
	glow:Destroy()
	folder:Destroy()
	car:Destroy()
	for _, actor in cast do
		actor.body.model:Destroy()
	end
end

-- Plays it from start to end. Whatever goes wrong, the player gets the camera, the controls and the HUD back.
function Bioskop.start()
	if running then
		return
	end
	running = true
	local show = screen()
	local restoreHud = hideHud(show.gui)
	ContextActionService:BindActionAtPriority(SINK, function()
		return Enum.ContextActionResult.Sink
	end, false, 3000, unpack(Enum.PlayerActions:GetEnumItems() :: any))
	local daybreak = ReplicatedStorage:GetAttribute(DayCycle.START_ATTRIBUTE)
	local cuaca = ReplicatedStorage:GetAttribute("Cuaca")
	-- on this screen it is early in the morning
	ReplicatedStorage:SetAttribute(
		DayCycle.START_ATTRIBUTE,
		Workspace:GetServerTimeNow() - ((Film.clock - DayCycle.START_CLOCK) % 24) * DayCycle.SECONDS_PER_GAME_HOUR
	)
	ReplicatedStorage:SetAttribute("Cuaca", "cerah")

	local home = player:WaitForChild("PlayerGui")
	while home:FindFirstChild("Loading") do -- the curtain first
		task.wait(0.05)
	end
	local traffic = Workspace:FindFirstChild("Angkot") -- the ones everybody can ride (World/Angkot), and their timetables
	if traffic then
		traffic.Parent = nil
	end
	local ok, problem = pcall(play, show)
	if traffic then
		traffic.Parent = Workspace
	end
	local set, lens = Workspace:FindFirstChild("Bioskop"), Lighting:FindFirstChild("BioskopLensa")
	if set then
		set:Destroy()
	end
	if lens then
		lens:Destroy()
	end
	if not ok then
		warn("[Bioskop] " .. tostring(problem))
	end

	ContextActionService:UnbindAction(SINK)
	ReplicatedStorage:SetAttribute(DayCycle.START_ATTRIBUTE, daybreak)
	ReplicatedStorage:SetAttribute("Cuaca", cuaca)
	local camera, character = Workspace.CurrentCamera, player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if camera then
		if humanoid then
			camera.CameraSubject = humanoid
		end
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
		if root and root:IsA("BasePart") then
			camera.CFrame =
				CFrame.lookAt((root.CFrame * CFrame.new(0, 5, 13)).Position, root.Position + Vector3.new(0, 1.5, 0))
		end
	end
	Remotes.Pembukaan_Done:FireServer()
	restoreHud()
	for _, bar in show.bars do
		TweenService:Create(bar, TweenInfo.new(0.5), { Size = UDim2.fromScale(1, 0) }):Play()
	end
	show.words.Text, show.name.Text, show.hint.Text = "", "", ""
	show.logo.Visible = false
	TweenService:Create(show.black, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	task.wait(0.55)
	show.gui:Destroy()
	running = false
end

function Bioskop.mount()
	local function look()
		if player:GetAttribute(Film.ATTRIBUTE) == true then
			task.spawn(Bioskop.start)
		end
	end
	player:GetAttributeChangedSignal(Film.ATTRIBUTE):Connect(look)
	look()
end

return Bioskop
