--!strict
-- AngkotService: who sits in which angkot (Config/Angkot). The cars themselves are drawn by every client from the server's clock
-- (client/World/Angkot); the server knows where they are the same way, hands out the seats and takes the fare at the end.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Angkot = require(Shared.Config.Angkot)
local Makanan = require(Shared.Config.Makanan)
local PathLine = require(Shared.PathLine)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)

local AngkotService = {}

local SEAT, SINCE = "Angkot", "AngkotSejak"
local timeline: Angkot.Timeline? = nil

function AngkotService.fare(data: any): number
	return math.max(1, math.floor(Angkot.fare * (Makanan.rank[data.rank] or 1)))
end

local function position(index: number, now: number): Vector3
	local line = (timeline :: Angkot.Timeline).line
	local studs = Angkot.where(timeline :: Angkot.Timeline, index, now)
	local x, z = PathLine.at(line, studs)
	return Vector3.new(x, Angkot.floor + 3, z)
end

local function freeSeat(car: number): number?
	local taken = {}
	for _, other in Players:GetPlayers() do
		local seat = other:GetAttribute(SEAT)
		if type(seat) == "string" then
			taken[seat] = true
		end
	end
	for seat = 1, #Angkot.seats do
		if not taken[car .. ":" .. seat] then
			return seat
		end
	end
	return nil
end

function AngkotService.board(player: Player, car: any, now: number): boolean
	if not timeline or type(car) ~= "number" or car % 1 ~= 0 or car < 1 or car > Angkot.cars then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		player:GetAttribute(SEAT)
		or not humanoid
		or humanoid.Health <= 0
		or humanoid.SeatPart
		or RaidService.isBusy(player)
	then
		return false
	end
	if not EconomyService.near(player, position(car, now), Angkot.reach) then
		Notify.send(player, "n_angkot_missed")
		return false
	end
	local seat = freeSeat(car)
	if not seat then
		Notify.send(player, "n_angkot_full")
		return false
	end
	player:SetAttribute(SINCE, now)
	player:SetAttribute(SEAT, car .. ":" .. seat)
	Notify.send(player, "n_angkot_on")
	return true
end

-- Free to get on; "syarat dan ketentuan" apply on getting off. Who cannot pay gets a sermon instead.
function AngkotService.leave(player: Player, quiet: boolean?): boolean
	if not player:GetAttribute(SEAT) then
		return false
	end
	player:SetAttribute(SEAT, nil)
	player:SetAttribute(SINCE, nil)
	local data = PlayerData.get(player)
	if quiet or not data then
		return true
	end
	local fare = AngkotService.fare(data)
	if type(data.cash) == "number" and data.cash >= fare then
		EconomyService.trySpend(player, fare, { sku = "angkot" })
		Notify.send(player, "n_angkot_off", fare)
	else
		Notify.send(player, "n_angkot_broke")
	end
	return true
end

-- The timetable alone: what the seats need (and all a spec can run).
function AngkotService.open()
	timeline = Angkot.timeline()
end

function AngkotService.start()
	if not Angkot.enabled or not Workspace:FindFirstChild("JuraganMap") then -- the greybox has no such roads
		return
	end
	AngkotService.open()
	Remotes.Angkot_Ride.OnServerEvent:Connect(function(player, car)
		if not RateLimit.allow(player, "Angkot", 3) then
			return
		elseif car == 0 then
			AngkotService.leave(player)
		else
			AngkotService.board(player, car, Workspace:GetServerTimeNow())
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				if player:GetAttribute(SEAT) then
					local character = player.Character
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					if not humanoid or humanoid.Health <= 0 or RaidService.isBusy(player) then
						AngkotService.leave(player, true)
					end
				end
			end
		end
	end)
	print(`[Angkot] {Angkot.cars} on the road, a round in {math.floor((timeline :: Angkot.Timeline).period)} s`)
end

return AngkotService
