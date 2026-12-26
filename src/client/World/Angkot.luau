--!strict
-- Angkot (client): draws the angkots where the server's clock puts them (Config/Angkot), carries everybody who sits in one, fills
-- the screens at the stops (World/LayarHalte), and gives the rider a button to get off. A pedestrian in front of one is honked aside.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Angkot)
local PathLine = require(Shared.PathLine)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)

local Audio = require(script.Parent.Parent.Audio)
local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Parent.UI.Kit)
local Theme = require(script.Parent.Parent.UI.Theme)
local LayarHalte = require(script.Parent.LayarHalte)
local PoseBody = require(script.Parent.PoseBody)
local Ukuran = require(Shared.Config.Ukuran)

local Angkot = {}

local AHEAD, ASIDE = 13, 5.5 -- a pedestrian this close in front is in the way
local DRIVER_SEEN = 220 -- studs from the camera; further away nobody can tell who is driving
local player = Players.LocalPlayer

type Wheel = { part: BasePart, at: CFrame, lies: CFrame, radius: number }
type Car = {
	model: Model,
	wheels: { Wheel },
	frame: CFrame,
	speed: number,
	prompt: ProximityPrompt,
	honked: number,
	driver: PoseBody.Body?,
}

local cars: { Car } = {}

local function driver(templates: Instance, index: number, parent: Instance): PoseBody.Body?
	local template = Config.driver and templates:FindFirstChild(Config.driver)
	if not template or not template:IsA("Model") then
		return nil
	end
	local model = template:Clone()
	for _, thing in model:GetDescendants() do
		if thing:IsA("LuaSourceContainer") or thing:IsA("BillboardGui") or thing:IsA("ProximityPrompt") then
			thing:Destroy()
		end
	end
	model:ScaleTo(model:GetScale() * Ukuran.PERSON)
	model.Name = "Sopir_" .. index
	local body = PoseBody.new(model, "duduk+setir", index * 5)
	model.Parent = parent
	return body
end

local function build(template: Model, index: number, parent: Instance): Car
	local model = template:Clone()
	model.Name = "Angkot_" .. index
	local base, wheels = model:GetPivot(), {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			if part.Name == "Roda" then
				local at = base:ToObjectSpace(part.CFrame)
				table.insert(
					wheels,
					{ part = part, at = CFrame.new(at.Position), lies = at.Rotation, radius = part.Size.Y / 2 }
				)
			end
		end
	end
	local body = model:FindFirstChildWhichIsA("MeshPart") :: MeshPart
	local door = Instance.new("Attachment")
	door.Name = "Pintu"
	door.WorldCFrame = base * CFrame.new(4.4, 3.4, 0.4)
	door.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Enabled = false
	prompt.Parent = door
	prompt.Triggered:Connect(function()
		Remotes.Angkot_Ride:FireServer(index)
	end)
	Language.bind(function()
		prompt.ObjectText = Strings.get(Language.current(), "prompt_angkot")
		prompt.ActionText = Strings.get(Language.current(), "prompt_angkot_ride")
	end)
	model.Parent = parent
	return { model = model, wheels = wheels, frame = base, speed = 0, prompt = prompt, honked = 0, driver = nil }
end

local function drive(car: Car, line: PathLine.Line, studs: number, speed: number)
	-- the body follows the middle between its axles, so it turns into a corner instead of snapping
	local ax, az = PathLine.at(line, studs + 5)
	local bx, bz = PathLine.at(line, studs - 5)
	local yaw = math.atan2(ax - bx, az - bz)
	car.frame = CFrame.new((ax + bx) / 2, Config.floor, (az + bz) / 2) * CFrame.Angles(0, yaw, 0)
	car.speed = speed
	car.model:PivotTo(car.frame)
	for _, wheel in car.wheels do
		wheel.part.CFrame = car.frame
			* wheel.at
			* CFrame.Angles(studs / wheel.radius % (2 * math.pi), 0, 0)
			* wheel.lies
	end
	local camera, seat = Workspace.CurrentCamera, Config.driverSeat
	if car.driver and camera and (camera.CFrame.Position - car.frame.Position).Magnitude < DRIVER_SEEN then
		PoseBody.place(
			car.driver,
			car.frame * CFrame.new(seat.x, seat.y, seat.z) * CFrame.Angles(0, math.pi, 0),
			os.clock()
		)
		car.driver.model.Parent = car.model.Parent
	elseif car.driver then
		car.driver.model.Parent = nil
	end
end

local function seatOf(who: Player): (Car?, any)
	local seat = who:GetAttribute("Angkot")
	if type(seat) ~= "string" then
		return nil, nil
	end
	local car, place = string.match(seat, "^(%d+):(%d+)$")
	return cars[tonumber(car) or 0], Config.seats[tonumber(place) or 0]
end

-- Everybody in a seat goes along. Their own client moves them for the server; the others only draw them in the right place.
local function carry()
	for _, who in Players:GetPlayers() do
		local car, seat = seatOf(who)
		local character = car and who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if car and seat and root then
			root.CFrame = car.frame * CFrame.new(seat.x, seat.y, seat.z) * CFrame.Angles(0, math.rad(seat.turn), 0)
			if who == player then
				root.AssemblyLinearVelocity = car.frame.LookVector * -car.speed
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end
end

local function sit(on: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = on
	end
end

-- Down on the pavement side, clear of the wheels.
local function stepOut(car: Car)
	local character = player.Character
	if not character then
		return
	end
	local beside = car.frame * CFrame.new(8, 0, 0)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, car.model }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(beside.Position + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), params)
	local ground = if hit then hit.Position else beside.Position
	character:PivotTo(CFrame.new(ground + Vector3.new(0, 3.2, 0)) * beside.Rotation)
end

local function honk(car: Car)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or car.speed < 4 or player:GetAttribute("Angkot") then
		return
	end
	local place = car.frame:PointToObjectSpace(root.Position)
	if place.Z < 7 or place.Z > 7 + AHEAD or math.abs(place.X) > ASIDE or place.Y > 12 then
		return
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		return -- on a bike or in a pickup: that is between the drivers
	end
	local side = if place.X >= 0 then 1 else -1
	root.AssemblyLinearVelocity = car.frame:VectorToWorldSpace(Vector3.new(side * 26, 14, 0))
	if os.clock() - car.honked > 3 then
		car.honked = os.clock()
		Theme.toast(Strings.get(Language.current(), "n_angkot_honk"))
	end
end

function Angkot.start()
	if not Config.enabled then
		return
	end
	task.spawn(function()
		local life = ReplicatedStorage:WaitForChild("VillageLife", 15)
		local templates = life and life:FindFirstChild("Templates")
		local template = templates and templates:FindFirstChild("angkot")
		if not template or not template:IsA("Model") or not Workspace:WaitForChild("JuraganMap", 15) then
			return
		end
		local timeline = Config.timeline()
		local folder = Instance.new("Folder")
		folder.Name = "Angkot"
		folder.Parent = Workspace
		for index = 1, Config.cars do
			cars[index] = build(template, index, folder)
			cars[index].driver = driver(templates :: Instance, index, folder)
		end
		LayarHalte.build(timeline, folder)

		local gui = Theme.screenGui("Angkot", 21)
		local holder, button = Kit.button("primary", {
			Name = "GetOff",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0.84, 0),
			Size = UDim2.fromOffset(230, 60),
			Text = "",
			Parent = gui,
		})
		local nextStop = Kit.outlined({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0.84, -68),
			Size = UDim2.fromOffset(420, 26),
			Text = "",
			TextSize = 20,
			Parent = gui,
		})
		holder.Visible = false
		button.Activated:Connect(function()
			Audio.play("ui_click")
			Remotes.Angkot_Ride:FireServer(0)
		end)

		local aboard: Car? = nil
		player:GetAttributeChangedSignal("Angkot"):Connect(function()
			local car = seatOf(player)
			if car then
				aboard = car
				sit(true)
			elseif aboard then
				local left = aboard
				aboard = nil
				sit(false)
				stepOut(left)
			end
			holder.Visible = car ~= nil
			nextStop.Visible = car ~= nil
		end)

		RunService.PreSimulation:Connect(function()
			local now = Workspace:GetServerTimeNow()
			for index, car in cars do
				local studs, speed = Config.where(timeline, index, now)
				drive(car, timeline.line, studs, speed)
				honk(car)
			end
			carry()
		end)
		RunService.PreRender:Connect(function()
			carry() -- once more after the network has moved the others
			LayarHalte.run()
		end)

		while true do
			local now, lang = Workspace:GetServerTimeNow(), Language.current()
			for index, car in cars do
				local _, speed, _, after, seconds = Config.where(timeline, index, now)
				car.prompt.Enabled = speed < 5 and aboard == nil and player:GetAttribute("TutorialStep") == ""
				if aboard == car then
					nextStop.Text = Strings.get(lang, "angkot_next", "@angkot_" .. after, math.ceil(seconds))
				end
			end
			button.Text = Strings.get(lang, "angkot_off")
			local clock = Lighting.ClockTime
			LayarHalte.refresh(timeline, now, string.format("%02d:%02d", clock // 1, clock % 1 * 60 // 1))
			task.wait(0.25)
		end
	end)
end

return Angkot
