--!strict
-- TenagaService: the only one who changes a player's tenaga (Config/Tenaga). FarmService asks `blocked` before a swing and
-- calls `swing` after one that worked; World/MakanService calls `eat`. Running lives here too, because it is paid from the
-- same bar: the client asks, the server decides and sets the speed.
--
-- Player attributes for the client: Tenaga, TenagaMaks, Capek, Lari.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.Game)
local Makanan = require(Shared.Config.Makanan)
local Tenaga = require(Shared.Config.Tenaga)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)

local TenagaService = {}

local STEP = 0.5 -- seconds between two passes
local STILL = 1 -- studs per second; slower than this is standing

type Live = { at: Vector3?, busyUntil: number, ate: number }
local live: { [Player]: Live } = {}

-- RaidService needs FarmService, which needs this module: Main hands the question over instead.
local raid = {
	isBusy = function(_player: Player): boolean
		return false
	end,
}
function TenagaService.bindRaid(api: { isBusy: (Player) -> boolean })
	raid = api
end

local function liveOf(player: Player): Live
	local entry = live[player]
	if not entry then
		entry = { at = nil, busyUntil = 0, ate = -math.huge }
		live[player] = entry
	end
	return entry
end

local function stateOf(player: Player): (Tenaga.Isi?, number)
	local data = PlayerData.get(player)
	if not data then
		return nil, 0
	end
	data.tenaga = Tenaga.repair(data.tenaga, data.rank)
	return data.tenaga, Tenaga.max(data.rank)
end

local function bodyOf(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function publish(player: Player, state: Tenaga.Isi, max: number)
	player:SetAttribute("TenagaMaks", max)
	player:SetAttribute("Tenaga", math.ceil(state.isi)) -- the last half point is still shown as 1
	player:SetAttribute("Capek", state.capek)
end

-- Running ------------------------------------------------------------------------------------------------------------

local function pace(player: Player)
	local humanoid = bodyOf(player)
	-- 0 is a prisoner, or somebody a game holds: not ours to let go
	if humanoid and humanoid.WalkSpeed >= 1 then
		local base = if player:GetAttribute("Lari") then Tenaga.lari.speed else Tenaga.jalan
		humanoid.WalkSpeed = base * Makanan.of(player, "jalan")
	end
end

local function mayRun(player: Player, state: Tenaga.Isi): boolean
	local humanoid = bodyOf(player)
	return Tenaga.enabled
		and Tenaga.lari.enabled
		and not state.capek
		and humanoid ~= nil
		and humanoid.WalkSpeed >= 1
		and humanoid.SeatPart == nil
		and not player:GetAttribute("InJail")
		and not player:GetAttribute("Lomba")
		and not raid.isBusy(player)
end

function TenagaService.stopRunning(player: Player)
	if player:GetAttribute("Lari") then
		player:SetAttribute("Lari", nil)
		pace(player)
	end
end

function TenagaService.run(player: Player, on: any)
	if on ~= true then
		TenagaService.stopRunning(player) -- letting go always works
		return
	end
	local state = stateOf(player)
	if not state or player:GetAttribute("Lari") or not RateLimit.allow(player, "Tenaga_Lari", 6) then
		return
	end
	if mayRun(player, state) then
		player:SetAttribute("Lari", true)
		pace(player)
	elseif state.capek then
		Notify.send(player, "n_capek")
	end
end

-- Farming ------------------------------------------------------------------------------------------------------------

-- True when the player is too worn out for the field, and has been told so.
function TenagaService.blocked(player: Player): boolean
	if not Tenaga.enabled then
		return false
	end
	local state = stateOf(player)
	if not state or not state.capek then
		return false
	end
	Notify.send(player, "n_capek")
	return true
end

local function spend(player: Player, cost: number)
	local state, max = stateOf(player)
	if not state then
		return
	end
	local was = state.capek
	Tenaga.spend(state, cost)
	publish(player, state, max)
	if state.capek and not was then
		TenagaService.stopRunning(player)
		Notify.send(player, "n_capek")
	end
end

-- The minigame is on: standing in the field is work, not rest. Walking away ends it.
function TenagaService.working(player: Player)
	liveOf(player).busyUntil = os.clock() + GameConfig.minigameMaxSeconds
end

-- One swing that worked. `score` is the minigame's, nil for Auto.
function TenagaService.swing(player: Player, action: string, score: number?)
	if Tenaga.enabled then
		liveOf(player).busyUntil = os.clock() + Tenaga.jeda
		spend(player, Tenaga.cost(action, score))
	end
end

-- Food ---------------------------------------------------------------------------------------------------------------

-- False: the last bite was a moment ago, and the player has been told.
function TenagaService.mayEat(player: Player): boolean
	if Tenaga.enabled and os.clock() - liveOf(player).ate < Tenaga.jedaMakan then
		Notify.send(player, "n_makan_jeda")
		return false
	end
	return true
end

function TenagaService.eat(player: Player, foodId: string)
	local state, max = stateOf(player)
	if Tenaga.enabled and state then
		liveOf(player).ate = os.clock()
		Tenaga.eat(state, max, Tenaga.makanan[foodId] or 0)
		publish(player, state, max)
	end
end

-- Rest ---------------------------------------------------------------------------------------------------------------

-- Where this player rests, as a key of Tenaga.pulih. World/DudukService writes on a seat which model it belongs to and,
-- for the bench of a yard, whose land it stands on.
function TenagaService.placeOf(player: Player, seat: any): string?
	if not seat then
		return "diam"
	end
	local model = seat:GetAttribute("Tempat")
	if type(model) ~= "string" then
		return if Tenaga.kendaraan then "diam" else nil
	end
	if Tenaga.tempat[model] then
		return "warung"
	end
	local plot = seat:GetAttribute("Lahan")
	return if plot ~= nil and plot == player:GetAttribute("PlotIndex") then "lahan" else "duduk"
end

function TenagaService.step(player: Player, seconds: number)
	local state, max = stateOf(player)
	if not state then
		return
	end
	local entry = liveOf(player)
	local humanoid, root = bodyOf(player)
	local now = os.clock()
	local moved = 0
	if root then
		local at = root.Position
		if entry.at then
			local dx, dz = at.X - entry.at.X, at.Z - entry.at.Z
			moved = math.sqrt(dx * dx + dz * dz)
		end
		entry.at = at
	end
	local seat = humanoid and humanoid.SeatPart
	local walking = seat == nil and moved > STILL * seconds
	if walking then
		entry.busyUntil = now + Tenaga.jeda
	end

	if player:GetAttribute("Lari") then
		if not mayRun(player, state) then
			TenagaService.stopRunning(player)
		else
			pace(player) -- a new character starts at a walk
			if walking then
				spend(player, Tenaga.lari.biaya * seconds)
			end
		end
	end
	-- no body (between two lives): neither work nor rest
	if humanoid and not walking and (seat ~= nil or now >= entry.busyUntil) then
		local place = TenagaService.placeOf(player, seat)
		if place then
			Tenaga.rest(state, max, place, seconds)
		end
	end
	state.saat = os.time()
	publish(player, state, max)
end

function TenagaService.onLoaded(player: Player)
	local state, max = stateOf(player)
	if not state then
		return
	end
	if not Tenaga.simpan then
		state.isi, state.capek = max, false
	elseif state.saat > 0 then
		Tenaga.rest(state, max, "diam", os.time() - state.saat)
	end
	state.saat = os.time()
	publish(player, state, max)
end

function TenagaService.start()
	game:GetService("StarterPlayer").CharacterWalkSpeed = Tenaga.jalan -- every new character
	if not Tenaga.enabled then
		return
	end
	PlayerData.onLoaded(function(player: Player)
		-- holding Shift is running; Roblox's own shift lock would turn the camera with it
		player.DevEnableMouseLock = false
		TenagaService.onLoaded(player)
		pace(player) -- a character that was there before the line above
		player.CharacterAdded:Connect(function()
			liveOf(player).at = nil
			if Tenaga.resetMengisi then
				local state, max = stateOf(player)
				if state then
					state.isi, state.capek = math.max(state.isi, max), false
				end
			end
		end)
	end)
	Remotes.Tenaga_Lari.OnServerEvent:Connect(TenagaService.run)
	Players.PlayerRemoving:Connect(function(player)
		live[player] = nil
	end)
	task.spawn(function()
		while true do
			local seconds = task.wait(STEP)
			for _, player in Players:GetPlayers() do
				TenagaService.step(player, seconds)
			end
		end
	end)
end

return TenagaService
