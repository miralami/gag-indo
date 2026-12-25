--!strict
-- DudukService: players can sit on the village's benches, stools and lesehan (places in Shared/Duduk). The map's models
-- are found by name, so the map needs no rebuild. Jumping gets you up. Off: Duduk.ENABLED.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Duduk = require(Shared.Duduk)
local GameConfig = require(Shared.Config.Game)
local Tenaga = require(Shared.Config.Tenaga)

local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local PlotService = require(script.Parent.Parent.Farm.PlotService)
local Props = require(script.Parent.Props)

local DudukService = {}

local GROUND = 0.5 -- the top of the village's ground
local THICK = 0.2
local CHECK_SECONDS = 0.5

local taken: { [Seat]: Player } = {}
local told: { [Player]: boolean } = {} -- how to get up is said once per visit

local function sit(seat: Seat, player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if seat.Occupant or not humanoid or not body or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	if RaidService.isBusy(player) or (body.Position - seat.Position).Magnitude > Duduk.REACH + 6 then
		return
	end
	seat:Sit(humanoid)
end

local function standUp(seat: Seat)
	local humanoid = seat.Occupant
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	if humanoid then
		humanoid.Sit = false
	end
end

local function addSeat(model: Model, spot: Duduk.Spot, land: number?)
	local scale = model:GetScale()
	local top = Vector3.new(spot.at[1], spot.at[2], spot.at[3]) * scale
	local seat = Instance.new("Seat")
	seat.Name = "TempatDuduk"
	-- how well one rests here (Farm/TenagaService)
	seat:SetAttribute("Tempat", model.Name)
	seat:SetAttribute("Lahan", land)
	seat.Anchored = true
	seat.Transparency = 1
	seat.CastShadow = false
	seat.CanCollide = false
	seat.CanTouch = false -- only the prompt seats a player, never walking past
	seat.CanQuery = false
	seat.Size = Vector3.new(1.6, THICK, 1.6)
	-- a seat looks along -Z, the model's front is +Z
	seat.CFrame = model:GetPivot()
		* CFrame.new(top - Vector3.new(0, THICK / 2, 0))
		* CFrame.Angles(0, math.rad(spot.yaw + 180), 0)
	if spot.floor then
		CollectionService:AddTag(seat, Duduk.TAG)
	end

	local prompt = Props.prompt(seat, if spot.floor then "Lesehan" else "Kursi", "Duduk")
	prompt.MaxActivationDistance = Duduk.REACH
	-- its own key, so it never takes the place of a stall's or Pak RT's prompt next to it
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	CollectionService:AddTag(prompt, if spot.floor then "LesehanPrompt" else "KursiPrompt") -- client/UI/Tiles translates it
	prompt.Triggered:Connect(function(player)
		sit(seat, player)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		prompt.Enabled = humanoid == nil
		local player = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
		taken[seat] = player :: any
		if player and not told[player] then
			told[player] = true
			Notify.send(player, "n_duduk")
		end
	end)
	seat.Parent = model
end

-- In a garden's own frame (Farm/PlotService): beside the yard's path, clear of where the owner appears, looking at the beds.
local BENCH = { x = 36.5, z = 12 }

-- One of the village's own benches in every yard, so there is a place to rest beside the work.
local function addBenches(map: Instance): number
	local source = map:FindFirstChild("bangku", true)
	if not Tenaga.enabled or not Tenaga.bangkuLahan or not source or not source:IsA("Model") then
		return 0
	end
	local box, size = source:GetBoundingBox()
	local height = GROUND + source:GetPivot().Y - (box.Y - size.Y / 2) -- its feet on the ground
	local count = 0
	for index = 1, GameConfig.plotCount do
		local plot = PlotService.getPlot(index)
		if plot then
			local bench = source:Clone()
			for _, thing in bench:GetDescendants() do
				if thing:IsA("Seat") then
					thing:Destroy()
				end
			end
			bench:PivotTo(plot.frame * CFrame.new(BENCH.x, height, BENCH.z) * CFrame.Angles(0, math.rad(-90), 0))
			bench.Parent = plot.model
			for _, spot in Duduk.SPOTS.bangku do
				addSeat(bench, spot, index)
				count += 1
			end
		end
	end
	return count
end

function DudukService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has none of these models
	if not Duduk.ENABLED or not map then
		return
	end
	local count = addBenches(map)
	for _, model in map:GetDescendants() do
		local spots = model:IsA("Model") and Duduk.SPOTS[model.Name]
		if spots then
			local villagers = Duduk.taken(model:GetAttribute("Terisi")) -- villagers sit there
			for index, spot in spots do
				if not villagers[index] then
					addSeat(model :: Model, spot)
					count += 1
				end
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		told[player] = nil
	end)
	-- a raid moves the player about, and somebody in a seat cannot be moved
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for seat, player in taken do
				if RaidService.isBusy(player) then
					standUp(seat)
				end
			end
		end
	end)
	print(`[Duduk] {count} seats ready`)
end

return DudukService
