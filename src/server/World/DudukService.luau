--!strict
-- DudukService: players can sit on the village's benches, stools and lesehan (places in Shared/Duduk). The map's models
-- are found by name, so the map needs no rebuild. Jumping gets you up. Off: Duduk.ENABLED.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Duduk = require(Shared.Duduk)

local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local Props = require(script.Parent.Props)

local DudukService = {}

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

local function addSeat(model: Model, spot: Duduk.Spot)
	local scale = model:GetScale()
	local top = Vector3.new(spot.at[1], spot.at[2], spot.at[3]) * scale
	local seat = Instance.new("Seat")
	seat.Name = "TempatDuduk"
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

function DudukService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has none of these models
	if not Duduk.ENABLED or not map then
		return
	end
	local count = 0
	for _, model in map:GetDescendants() do
		local spots = model:IsA("Model") and Duduk.SPOTS[model.Name]
		if spots then
			for _, spot in spots do
				addSeat(model :: Model, spot)
				count += 1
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
