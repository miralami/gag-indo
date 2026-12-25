--!strict
-- KebunService: running the farm from its page on the phone or its board in the yard (Config/Kebun): the plan of the beds, the
-- land bought without walking to it, the bag (one stack in or out of the gudang, locks, showing something off in the hand)
-- and the farm's income per minute.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Kebun = require(Shared.Config.Kebun)
local PetakLayout = require(Shared.PetakLayout)
local Produce = require(Shared.Produce)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local State = require(script.Parent.Parent.Net.State)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local Genggam = require(script.Parent.Parent.World.Genggam)
local FarmService = require(script.Parent.FarmService)
local LahanService = require(script.Parent.LahanService)
local SeedOrder = require(script.Parent.SeedOrder)
local StorageService = require(script.Parent.StorageService)
local ToolService = require(script.Parent.ToolService)

local KebunService = {}

local earned: { [Player]: { { at: number, amount: number } } } = {}

local function book(data: any): any
	if type(data.kebun) ~= "table" then
		data.kebun = {}
	end
	for _, name in { "rencana", "kunci" } do
		if type(data.kebun[name]) ~= "table" then
			data.kebun[name] = {}
		end
	end
	return data.kebun
end

-- One crop for a bed, or "" to go back to whatever seed is chosen.
function KebunService.plan(player: Player, bed: any, cropId: any): boolean
	local data = PlayerData.get(player)
	if not data or type(bed) ~= "number" or not PetakLayout.beds[bed] or type(cropId) ~= "string" then
		return false
	end
	local crop = Crops.list[cropId]
	if cropId ~= "" and (not crop or not EconomyService.hasRank(data, crop.rank)) then
		return false
	end
	book(data).rencana[Kebun.bedKey(bed)] = if crop then cropId else nil
	FarmService.refreshBeds(player, (bed - 1) * PetakLayout.PER_BED + 1, bed * PetakLayout.PER_BED)
	State.touch(player, "kebun")
	return true
end

function KebunService.buy(player: Player, what: any): boolean
	local data = PlayerData.get(player)
	if not data then
		return false
	elseif what == "slot" then
		return FarmService.buyNextSlot(player)
	elseif what == "tanah" then
		return LahanService.buy(player, data) ~= nil
	elseif what == "bibit" then
		local bought = SeedOrder.fill(player, data)
		Notify.send(player, if bought > 0 then "n_bibit_order" else "n_bibit_none", bought)
		return bought > 0
	end
	return false
end

local function lock(player: Player, data: any, key: string): boolean
	local locks = book(data).kunci
	if locks[key] then
		locks[key] = nil
	else
		local cropId = Produce.parse(key)
		local count = 0
		for _ in locks do
			count += 1
		end
		if not cropId or not Crops.list[cropId] or count >= Kebun.maxLocks then
			return false
		end
		locks[key] = true
	end
	State.touch(player, "kebun")
	return true
end

local function hold(player: Player, stack: any): boolean
	local character = player.Character
	if player:GetAttribute("Pegang") then
		player:SetAttribute("Pegang", nil)
		Genggam.drop(character)
		return true
	end
	if not Genggam.crop(character, stack.crop, stack.tier) then
		return false
	end
	player:SetAttribute("Pegang", stack.crop .. "|" .. stack.tier)
	return true
end

-- One press on one stack of the bag. `from`: "karung" or "gudang".
function KebunService.bag(player: Player, action: any, from: any, key: any): boolean
	local data = PlayerData.get(player)
	if not data or type(key) ~= "string" or #key > 80 or RaidService.isBusy(player) then
		return false
	end
	if type(data.produce) ~= "table" then
		data.produce = {}
	end
	if type(data.gudang) ~= "table" then
		data.gudang = { stacks = {} }
	end
	if type(data.gudang.stacks) ~= "table" then
		data.gudang.stacks = {}
	end
	local sack, shed = data.produce, data.gudang.stacks
	local stack = if from == "gudang" then shed[key] elseif from == "karung" then sack[key] else nil
	if action == "kunci" then
		return lock(player, data, key)
	elseif action == "pegang" and player:GetAttribute("Pegang") then
		return hold(player, nil) -- the hand is full: put that away, whatever was pressed
	elseif type(stack) ~= "table" or not Produce.validCount(stack.count) or not Crops.list[stack.crop] then
		return false
	elseif action == "pegang" then
		return hold(player, stack)
	end
	local moved = 0
	if action == "simpan" and from == "karung" then
		local free = StorageService.capacity(player, data) - StorageService.used(data)
		if free <= 0 then
			Notify.send(player, "n_gudang_full")
			return false
		end
		moved = StorageService.moveOne(sack, shed, key, free)
	elseif action == "ambil" and from == "gudang" then
		local free = ToolService.sackCapacity(data) - Produce.count(sack)
		if free <= 0 then
			Notify.send(player, "n_sack_full")
			return false
		end
		moved = StorageService.moveOne(shed, sack, key, free)
	end
	if moved > 0 then
		StorageService.moved(player, data)
	end
	return moved > 0
end

-- Rupiah per minute over the last `earnWindow` seconds; a farm that has only just started is not multiplied up.
function KebunService.rate(player: Player, now: number): number
	local list, total, first = earned[player] or {}, 0, now
	for index = #list, 1, -1 do
		if now - list[index].at > Kebun.earnWindow then
			table.remove(list, index)
		else
			total += list[index].amount
			first = math.min(first, list[index].at)
		end
	end
	return math.floor(total / math.max(60, now - first) * 60 + 0.5)
end

function KebunService.earn(player: Player, amount: number, now: number)
	local list = earned[player]
	if not list then
		list = {}
		earned[player] = list
	end
	local last = list[#list]
	if last and now - last.at < 5 then
		last.amount += amount
	else
		table.insert(list, { at = now, amount = amount })
	end
end

function KebunService.start()
	if not Kebun.enabled then
		return
	end
	Remotes.Kebun_Plan.OnServerEvent:Connect(function(player, bed, cropId)
		if RateLimit.allow(player, "Kebun_Plan", 6) then
			KebunService.plan(player, bed, cropId)
		end
	end)
	Remotes.Kebun_Buy.OnServerEvent:Connect(function(player, what)
		if RateLimit.allow(player, "Kebun_Buy", 4) then
			KebunService.buy(player, what)
		end
	end)
	Remotes.Tas_Act.OnServerEvent:Connect(function(player, action, from, key)
		if RateLimit.allow(player, "Tas_Act", 6) then
			KebunService.bag(player, action, from, key)
		end
	end)
	EconomyService.onEarn(function(player, amount)
		KebunService.earn(player, amount, os.time())
	end)
	Players.PlayerRemoving:Connect(function(player)
		earned[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			for _, player in Players:GetPlayers() do
				local rate = KebunService.rate(player, os.time())
				if player:GetAttribute("Pendapatan") ~= rate then
					player:SetAttribute("Pendapatan", rate)
				end
				local character = player.Character
				if player:GetAttribute("Pegang") and not (character and character:FindFirstChild("Genggam")) then
					player:SetAttribute("Pegang", nil) -- a meal, a rod or a new character took its place
				end
			end
		end
	end)
end

return KebunService
