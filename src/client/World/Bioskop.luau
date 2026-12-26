--!strict
-- Bioskop: plays the film a new player sees once (script and cameras: Config/Pembukaan). It is all on this one screen: a copy of
-- the angkot, its inside, the people in it and a copy of the player. The real body waits at the farm, where the last shot ends.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AngkotConfig = require(Shared.Config.Angkot)
local AngkotDalam = require(Shared.AngkotDalam)
local DayCycle = require(Shared.World.DayCycle)
local Film = require(Shared.Config.Pembukaan)
local PathLine = require(Shared.PathLine)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)
local Ukuran = require(Shared.Config.Ukuran)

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
local SPEED = 22 -- studs a second while they talk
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
		then
			part:Destroy()
		end
	end
end

local function cabin(): Model
	local model = Instance.new("Model")
	model.Name = "AngkotDalam"
	for _, def in AngkotDalam.parts() do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if def.shape then
			part.Shape = (Enum.PartType :: any)[def.shape]
		end
		part.Size, part.Color, part.Material =
			vector(def.size), Color3.fromHex(def.color), (Enum.Material :: any)[def.material]
		local turn = def.turn or { 0, 0, 0 }
		part.CFrame = CFrame.new(vector(def.at))
			* CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
		part.Parent = model
	end
	-- what drivers write over the windscreen
	local board = Instance.new("Part")
	board.Anchored, board.CanCollide, board.CanQuery, board.CanTouch = true, false, false, false
	board.Size, board.Color = Vector3.new(6, 0.6, 0.06), Color3.fromHex("ffd23f")
	board.CFrame = CFrame.new(0, 7.4, 7.3)
	board.Parent = model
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
	local root = Instance.new("Part")
	root.Name = "Tengah"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
	root.Transparency, root.Size = 1, Vector3.one
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	return model
end

type Actor = { body: PoseBody.Body, at: CFrame, quiet: string }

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
		local template = if role.template and templates then templates:FindFirstChild(role.template) else nil
		local model: Model? = nil
		if template and template:IsA("Model") then
			model = template:Clone();
			(model :: Model):ScaleTo((model :: Model):GetScale() * Ukuran.PERSON)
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
				list[name] = {
					body = body,
					at = CFrame.new(vector(role.at)) * CFrame.Angles(0, math.rad(role.turn), 0),
					quiet = role.pose,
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
	local targets = { at * Vector3.new(7.5, 3.4, 2), at * Vector3.new(7.5, 1.4, 2), at * Vector3.new(2, 6, 4) }
	local best, most = at * vector(KERBS[1]), -1
	for _, spot in KERBS do
		local eye, clear = at * vector(spot), 0
		for _, target in targets do
			if not Workspace:Spherecast(eye, 1.1, target - eye, params) then -- as wide as a lamp post is in the way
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
	local outside: Model? = if shell and shell:IsA("Model") then shell:Clone() else nil
	if outside then
		still(outside)
		outside.Parent = folder
	end
	local inside, cast = cabin(), actors(folder)
	local line = AngkotConfig.timeline().line
	local gate = nearest(line, home.Position)
	-- not right at a stop: the shelter and the timetable would stand in the picture
	for _ = 1, 6 do
		local x, z = PathLine.at(line, gate)
		local close = false
		for _, stop in AngkotConfig.stops do
			close = close or (stop.x - x) ^ 2 + (stop.z - z) ^ 2 < STOP_CLEAR ^ 2
		end
		if not close then
			break
		end
		gate += 16
	end
	local passing = nearest(line, Vector3.new(-364, 0, -34))
	local studs, speed = 0, 0
	local shot: Film.Shot = Film.shots[1]
	local began, stay = os.clock(), 4
	local speaker: string? = nil
	local kerb = clearView(frameAt(line, gate), folder)

	-- one step of everything that moves
	local step = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		studs += speed * dt
		local frame = frameAt(line, studs)
		local within = shot.kind == "dalam"
		if within then
			inside:PivotTo(frame)
		elseif outside then
			outside:PivotTo(frame)
		end
		for name, actor in cast do
			local talks = speaker == name
			actor.body.pose = if talks and name ~= "kamu"
				then (if name == "sopir" then "duduk+lepas" else "duduk+ngobrol")
				else actor.quiet
			if within then
				PoseBody.place(actor.body, frame * actor.at, now)
			end
		end
		local along = math.clamp((now - began) / math.max(stay, 0.1), 0, 1)
		if shot.kind == "desa" and shot.from and shot.to and shot.look then
			camera.CFrame = CFrame.lookAt(vector(shot.from):Lerp(vector(shot.to), along), vector(shot.look))
		elseif shot.kind == "lewat" then
			local post = frameAt(line, passing) * CFrame.new(-9, 4.6, -16)
			camera.CFrame = CFrame.lookAt(post.Position, frame.Position + Vector3.new(0, 4, 0))
		elseif within and shot.from and shot.look then
			-- a road like this one is felt
			local shake = Vector3.new(math.noise(now * 2.1) * 0.05, math.noise(now * 3.3, 7) * 0.09, 0)
			camera.CFrame =
				CFrame.lookAt(frame * (vector(shot.from) + shake), frame * (vector(shot.look) + shake * 0.5))
		elseif shot.kind == "turun" then
			camera.CFrame = CFrame.lookAt(kerb, (frameAt(line, gate) * CFrame.new(4.5, 3.6, 1)).Position)
		elseif shot.kind == "kebun" then
			local back = home.CFrame * CFrame.new(0, 7 - 2 * along, 20 - 7 * along)
			camera.CFrame = CFrame.lookAt(back.Position, home.Position + Vector3.new(0, 1.5, 0))
		end
	end)

	local function fade(to: number)
		TweenService:Create(show.black, TweenInfo.new(CUT), { BackgroundTransparency = to }):Play()
		task.wait(CUT)
	end

	local function stage(next: Film.Shot)
		shot = next
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = next.fov or 60
		local within = next.kind == "dalam"
		inside.Parent = if within then folder else nil
		if outside then
			outside.Parent = if next.kind == "lewat" or next.kind == "turun" then folder else nil
		end
		for name, actor in cast do
			actor.body.model.Parent = if within or (next.kind == "turun" and name == "kamu") then folder else nil
		end
		if next.kind == "lewat" then
			studs, speed = passing - 34, 21
		elseif within then
			if speed ~= SPEED then
				studs, speed = passing + 60, SPEED
			end
		elseif next.kind == "turun" then
			studs, speed = gate, 0
			local you = cast.kamu
			if you then
				local spot = frameAt(line, gate) * CFrame.new(7.5, 0, 2) * CFrame.Angles(0, math.rad(130), 0)
				local standing = PoseBody.new(you.body.model, "berdiri+diam", 1)
				if standing then
					PoseBody.place(standing, spot + Vector3.new(0, 0.55 - spot.Y, 0), 0)
				end
			end
		else
			speed = 0
		end
	end

	-- One line: it writes itself, a tap finishes it, the next tap goes on. True when the film is to stop.
	local function say(said: Film.Line): boolean
		local text = t(said.key)
		speaker = said.who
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

	for _, bar in show.bars do
		TweenService:Create(bar, TweenInfo.new(0.8), { Size = UDim2.fromScale(1, BAR) }):Play()
	end
	local stopped = false
	for index, next in Film.shots do
		if index > 1 then
			fade(0)
		end
		show.words.Text, show.name.Text, speaker = "", "", nil
		stage(next)
		stay = next.seconds or 0
		for _, said in next.lines or {} do
			stay += Film.readSeconds(t(said.key))
		end
		began = os.clock()
		fade(1)
		for number, said in next.lines or {} do
			if next.kind == "turun" and number == #(next.lines :: any) then
				speed = 9 -- it drives off while she still talks
			end
			stopped = say(said)
			if stopped then
				break
			end
		end
		if stopped or not player.Character then
			break
		end
	end
	if stopped then
		fade(0)
	end
	step:Disconnect()
	folder:Destroy()
	inside:Destroy()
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
	local set = Workspace:FindFirstChild("Bioskop")
	if set then
		set:Destroy()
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
