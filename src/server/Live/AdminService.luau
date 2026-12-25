-- AdminService (v2 PLAN §7.1): in-game panel backend, restricted to Live/Admins.luau.
--
-- Actions (validated by hand, no free-form strings reach gameplay):
--   inspect    { userId }                      -> summary of a player
--   setSeason  { value }                        -> override | auto
--   setAnomaly { value }                        -> none | elNino | laNina
--   setEvent   { event, mode }                  -> cabai on | off | auto
--   grantItem  { userId, itemId, amount }       -> testing only
--   skipTime   { value }                        -> own plants grow on by 1..86400 s, or "ready"
--   getConfig  {}                               -> current LiveConfig + runtime
--   refresh    {}                               -> re-read the DataStore now
--   q6Capture  {}                               -> print Q6_BEFORE_JSON (read-only, works published)
--   q6Compare  { value? }                       -> print Q6_RESULT_JSON (pasted JSON overrides memory)
--
-- Every reply goes back on Admin_Result to the calling admin only.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Seasons = require(Shared.Config.Seasons)
local Remotes = require(Shared.Remotes)
local Inventory = require(Shared.Inventory)
local Produce = require(Shared.Produce)
local Crops = require(Shared.Config.Crops)

-- Items an admin may grant: the consumables in the save template plus one seed per real crop.
local CONSUMABLES = { amplopPremium = true, jaminanKilat = true }
local function isGrantableItem(itemId: string): boolean
	if CONSUMABLES[itemId] then
		return true
	end
	local cropId = string.match(itemId, "^seed_(.+)$")
	return cropId ~= nil and Crops.list[cropId] ~= nil
end

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local State = require(script.Parent.Parent.Net.State)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local LiveConfig = require(script.Parent.LiveConfig)
local Admins = require(script.Parent.Admins)

local AdminService = {}

local ACTIONS = {
	inspect = true,
	setSeason = true,
	setAnomaly = true,
	setEvent = true,
	grantItem = true,
	grantCash = true,
	skipTime = true,
	getConfig = true,
	refresh = true,
	q6Capture = true,
	q6Compare = true,
}

local function reply(player: Player, payload: any)
	Remotes.Admin_Result:FireClient(player, payload)
end

local function fail(player: Player, message: string)
	reply(player, { ok = false, message = message })
end

local function targetOf(userId: any): Player?
	if type(userId) ~= "number" then
		return nil
	end
	return Players:GetPlayerByUserId(userId)
end

local function inspect(player: Player, value: any)
	local target = targetOf(value)
	local data = target and PlayerData.get(target)
	if not target or not data then
		fail(player, "Player is not online.")
		return
	end
	reply(player, {
		ok = true,
		data = {
			userId = target.UserId,
			name = target.Name,
			cash = data.cash,
			rank = data.rank,
			sus = data.sus,
			namaBaik = data.namaBaik,
			produce = Produce.count(data.produce or {}),
			items = Inventory.snapshot(data),
		},
	})
end

local function setSeason(player: Player, value: any)
	if value ~= "auto" and not Seasons.isMusim(value) then
		fail(player, "Unknown season.")
		return
	end
	LiveConfig.update({ seasonOverride = value }, player.UserId)
	reply(player, { ok = true, message = "Season: " .. tostring(value) })
end

local function setAnomaly(player: Player, value: any)
	if not Seasons.isAnomali(value) then
		fail(player, "Unknown anomaly.")
		return
	end
	LiveConfig.update({ anomaly = value }, player.UserId)
	reply(player, { ok = true, message = "Anomaly: " .. tostring(value) })
end

local function setEvent(player: Player, value: any)
	if type(value) ~= "table" or value.event ~= "cabai" then
		fail(player, "Unknown event.")
		return
	end
	local mode = value.mode
	if mode ~= "auto" and mode ~= "on" and mode ~= "off" then
		fail(player, "Mode must be auto, on or off.")
		return
	end
	LiveConfig.update({ events = { cabai = mode } }, player.UserId)
	reply(player, { ok = true, message = "Chili event: " .. mode })
end

local function grantItem(player: Player, value: any)
	if type(value) ~= "table" then
		fail(player, "Bad grant.")
		return
	end
	local target = targetOf(value.userId)
	local data = target and PlayerData.get(target)
	if not target or not data then
		fail(player, "Player is not online.")
		return
	end
	local itemId = value.itemId
	local amount = value.amount
	if type(itemId) ~= "string" or #itemId > 40 or type(amount) ~= "number" then
		fail(player, "Bad item or amount.")
		return
	end
	if amount ~= math.floor(amount) or amount < 1 or amount > 1000 then
		fail(player, "Amount must be 1..1000.")
		return
	end
	if not isGrantableItem(itemId) then
		fail(player, "Unknown item.")
		return
	end
	Inventory.add(data, itemId, amount)
	EconomyService.sync(target)
	State.touch(target, "items")
	reply(player, { ok = true, message = `Gave {amount}x {itemId} to {target.Name}` })
end

local function grantCash(player: Player, value: any)
	if type(value) ~= "table" then
		fail(player, "Bad grant.")
		return
	end
	local target = targetOf(value.userId)
	local data = target and PlayerData.get(target)
	if not target or not data then
		fail(player, "Player is not online.")
		return
	end
	local amount = value.amount
	if type(amount) ~= "number" or amount ~= math.floor(amount) or amount < 1 or amount > 10_000_000 then
		fail(player, "Amount must be 1..10000000.")
		return
	end
	EconomyService.addCash(target, amount, false, { sku = "admin_grant" })
	reply(player, { ok = true, message = `Gave Rp {amount} to {target.Name}` })
end

-- Only the admin's own plants: whoever else is on the server keeps their time.
local function skipTime(player: Player, value: any)
	local seconds = if value == "ready" then math.huge else value
	if type(seconds) ~= "number" or (value ~= "ready" and not (seconds >= 1 and seconds <= 86_400)) then
		fail(player, "Time must be 1..86400 seconds or ready.")
		return
	end
	-- required here, so the panel does not pull the whole farm in at startup
	local FarmService = require(script.Parent.Parent.Farm.FarmService)
	local moved = FarmService.skipTime(player, seconds)
	local what = if value == "ready" then "ready" else `+{seconds} s`
	reply(player, { ok = true, message = `Time skip {what}: {moved} plants` })
end

local function getConfig(player)
	reply(player, {
		ok = true,
		data = {
			config = LiveConfig.get(),
			runtime = LiveConfig.getRuntime(),
		},
	})
end

local function refresh(player)
	LiveConfig.refresh()
	reply(player, { ok = true, message = "Config refreshed." })
end

-- Q6 test tooling: lazy require keeps the read-only Testing driver out of normal admin startup.
local function q6Capture(player, value)
	local Q6Admin = require(script.Parent.Parent.Testing.Q6Admin)
	local result, err = Q6Admin.handle(player, "q6Capture", value)
	if err then
		fail(player, err)
		return
	end
	reply(player, { ok = result ~= nil, message = err, data = result })
end

local function q6Compare(player, value)
	local Q6Admin = require(script.Parent.Parent.Testing.Q6Admin)
	local result, err = Q6Admin.handle(player, "q6Compare", value)
	if err then
		fail(player, err)
		return
	end
	reply(player, { ok = result ~= nil, message = err, data = result })
end

local handlers = {
	inspect = inspect,
	setSeason = setSeason,
	setAnomaly = setAnomaly,
	setEvent = setEvent,
	grantItem = grantItem,
	grantCash = grantCash,
	skipTime = skipTime,
	getConfig = function(player)
		getConfig(player)
	end,
	refresh = refresh,
	q6Capture = q6Capture,
	q6Compare = q6Compare,
}

local function onCommand(player: Player, payload: any)
	if not RateLimit.allow(player, "Admin_Command", 4) then
		return
	end
	if not Admins.isAdmin(player.UserId) then
		fail(player, "Access denied.")
		return
	end
	if type(payload) ~= "table" or type(payload.action) ~= "string" or not ACTIONS[payload.action] then
		fail(player, "Unknown action.")
		return
	end
	local handler = handlers[payload.action]
	if handler then
		handler(player, payload.value)
	end
end

local function markAdmin(player: Player)
	player:SetAttribute("IsAdmin", Admins.isAdmin(player.UserId))
end

function AdminService.start()
	Remotes.Admin_Command.OnServerEvent:Connect(onCommand)
	Players.PlayerAdded:Connect(markAdmin)
	Players.PlayerRemoving:Connect(function(player)
		player:SetAttribute("IsAdmin", false)
	end)
	for _, player in Players:GetPlayers() do
		markAdmin(player)
	end
end

return AdminService
