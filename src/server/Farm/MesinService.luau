-- MesinService: the machines of the farm (Config/Mesin, D33). Owns `data.mesin`.
--
-- Buying and switching here; the effects are read where they apply (FarmService for beds and weather, ToolService for
-- growth, StorageService for room, ShopService for shelves). Automatic machines work in passes, in the order the goods
-- travel: harvest, haul, cook, sell, buy seeds, plant. A machine without money, room, goods or seeds simply waits.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local GameConfig = require(Shared.Config.Game)
local Garasi = require(Shared.Config.Garasi)
local Kebun = require(Shared.Config.Kebun)
local Mesin = require(Shared.Config.Mesin)
local Produce = require(Shared.Produce)
local Remotes = require(Shared.Remotes)
local Tiers = require(Shared.Config.Tiers)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local ShopService = require(script.Parent.Parent.Economy.ShopService)
local FarmService = require(script.Parent.FarmService)
local StorageService = require(script.Parent.StorageService)

local MesinService = {}

local BUY_RATE = 3
local changedHook: ((Player, any) -> ())? = nil

-- MesinVisual shows what stands on the land.
function MesinService.onChanged(hook: (Player, any) -> ())
	changedHook = hook
end

local function tables(data): any
	if type(data.mesin) ~= "table" then
		data.mesin = {}
	end
	for _, name in { "owned", "off" } do
		if type(data.mesin[name]) ~= "table" then
			data.mesin[name] = {}
		end
	end
	return data.mesin
end

function MesinService.publish(player: Player, data)
	local mesin = tables(data)
	for _, lineId in Mesin.order do
		local tier = Mesin.owned(data, lineId)
		player:SetAttribute("Mesin_" .. lineId, tier and tier.id)
		player:SetAttribute("MesinOff_" .. lineId, mesin.off[lineId] == true or nil)
	end
	StorageService.publish(player, data) -- the barn is a machine too
	if changedHook then
		changedHook(player, data)
	end
end

function MesinService.buy(player: Player, lineId: any): boolean
	if not Mesin.enabled or not RateLimit.allow(player, "Mesin_Buy", BUY_RATE) or not Mesin.exists(lineId) then
		return false
	end
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	local line = Mesin.list[lineId]
	local tier = Mesin.next(lineId, tables(data).owned[lineId])
	if not tier then
		Notify.send(player, "n_mesin_maxed", "@" .. line.label)
		return false
	end
	if not EconomyService.hasRank(data, tier.rank) then
		Notify.send(player, "n_rank_locked", "@rank_" .. tier.rank)
		return false
	end
	if tier.vehicle and Garasi.enabled and not Garasi.own(data, tier.vehicle) then
		Notify.send(player, "n_mesin_need_vehicle", "@garasi_" .. tier.vehicle)
		return false
	end
	if not EconomyService.trySpend(player, tier.cost, { sku = "mesin_" .. tier.id }) then
		return false
	end
	data.mesin.owned[lineId] = tier.id
	data.mesin.off[lineId] = nil
	MesinService.publish(player, data)
	Notify.send(player, "n_mesin_bought", "@mesin_tier_" .. tier.id)
	return true
end

function MesinService.toggle(player: Player, lineId: any): boolean
	if not RateLimit.allow(player, "Mesin_Toggle", BUY_RATE) or not Mesin.exists(lineId) then
		return false
	end
	local data = PlayerData.get(player)
	if not data or not Mesin.isAutomatic(Mesin.owned(data, lineId)) then
		return false
	end
	local off = tables(data).off
	off[lineId] = if off[lineId] then nil else true
	MesinService.publish(player, data)
	Notify.send(player, if off[lineId] then "n_mesin_off" else "n_mesin_on", "@mesin_tier_" .. data.mesin.owned[lineId])
	return true
end

-- The tier that works by itself with this effect, unless it is switched off.
local function running(data, lineId: string, effect: string): any
	local tier = Mesin.owned(data, lineId)
	return if tier and tier[effect] and not Mesin.isOff(data, lineId) then tier else nil
end

-- How many items the player can pay the fuel for.
local function affordable(data, tier, limit: number): number
	local run = tier.run or 0
	local cash = data.cash
	if type(cash) ~= "number" or cash ~= cash then
		return 0
	end
	return if run <= 0 then limit else math.max(0, math.min(limit, math.floor(cash / run)))
end

local function payFuel(player: Player, tier, items: number)
	if items > 0 and tier.run then
		EconomyService.trySpend(player, items * tier.run, { sku = "solar" })
	end
end

local function harvest(player: Player, data): number
	local tier = running(data, "panen", "harvestAuto")
	if not tier then
		return 0
	end
	local limit = affordable(data, tier, tier.harvestAuto)
	local done = 0
	for _, index in FarmService.readyForHelp(player) do
		if done >= limit or StorageService.used(data) >= StorageService.capacity(player, data) then
			break
		end
		if FarmService.harvestToStorage(player, index, true) then
			done += 1
		end
	end
	payFuel(player, tier, done)
	return done
end

local function cook(data): number
	local tier = running(data, "dapur", "cook")
	local stacks = data.gudang and data.gudang.stacks
	if not tier or type(stacks) ~= "table" then
		return 0
	end
	local keys = {}
	for key, stack in stacks do
		if
			type(stack) == "table"
			and Produce.validCount(stack.count)
			and stack.count >= Mesin.batch
			and Crops.list[stack.crop]
			and not Produce.isHot(stack)
			and not Produce.hasTrait(stack, "olahan")
			and not Tiers.isRare(stack.tier)
			and not Kebun.locked(data, key)
		then
			table.insert(keys, key)
		end
	end
	-- the dearest crop first: that is what a kitchen of one stove is for
	table.sort(keys, function(a, b)
		local left, right = Crops.list[stacks[a].crop].sellPrice, Crops.list[stacks[b].crop].sellPrice
		return if left ~= right then left > right else a < b
	end)
	local done = 0
	for _, key in keys do
		local stack = stacks[key]
		while done < tier.cook and stack.count >= Mesin.batch do
			local average = stack.qualitySum / stack.count
			local traits = table.clone(stack.traits or {})
			table.insert(traits, "olahan")
			stack.count -= Mesin.batch
			stack.qualitySum -= average * Mesin.batch
			Produce.add(stacks, stack.crop, average, { tier = stack.tier, traits = traits })
			done += 1
		end
		if stack.count <= 0 then
			stacks[key] = nil
		end
	end
	return done
end

local function buySeeds(player: Player, data)
	if not running(data, "bibit", "autoSeed") or not running(data, "tanam", "plantAuto") then
		return
	end
	-- what the empty slots want: the plan of their bed, else the selected seed
	for cropId, slots in FarmService.wantedSeeds(player, data) do
		local crop = Crops.list[cropId]
		local amount = math.min(
			slots - FarmService.seedCount(data, cropId),
			ShopService.stock(player)[cropId] or 0,
			GameConfig.maxSeedBuy,
			math.floor((tonumber(data.cash) or 0) / crop.seedCost)
		)
		if amount >= 1 and EconomyService.hasRank(data, crop.rank) then
			ShopService.buyFor(player, data, cropId, amount)
		end
	end
end

-- One pass of every machine of one player. Returns what each did, for tests and the harness.
function MesinService.step(player: Player): { [string]: number }
	local report = { harvested = 0, hauled = 0, cooked = 0, sold = 0, planted = 0 }
	local data = PlayerData.get(player)
	if not data or not Mesin.enabled or player:GetAttribute("InJail") then
		return report
	end
	report.harvested = harvest(player, data)
	local cart = running(data, "angkut", "haul")
	if cart then
		report.hauled = StorageService.haul(player, cart.haul)
	end
	report.cooked = cook(data)
	if cart and cart.sell then
		-- the best goods wait for the player, until they take up the room the harvest needs
		local crowded = StorageService.used(data) >= StorageService.capacity(player, data) * Mesin.crowded
		report.sold = EconomyService.sellFromStore(
			player,
			cart.sell,
			cart.sellCut or 0,
			if crowded then nil else Mesin.leaveTiers
		)
	end
	buySeeds(player, data)
	local tractor = running(data, "tanam", "plantAuto")
	if tractor then
		report.planted = FarmService.plantAuto(player, affordable(data, tractor, tractor.plantAuto))
		payFuel(player, tractor, report.planted)
	end
	if report.harvested + report.hauled + report.cooked + report.sold > 0 then
		StorageService.publish(player, data)
		State.touch(player, "gudang")
	end
	return report
end

function MesinService.start()
	if not Mesin.enabled then
		return
	end
	Remotes.Mesin_Buy.OnServerEvent:Connect(function(player, lineId)
		MesinService.buy(player, lineId)
	end)
	Remotes.Mesin_Toggle.OnServerEvent:Connect(function(player, lineId)
		MesinService.toggle(player, lineId)
	end)
	PlayerData.onLoaded(function(player, data)
		MesinService.publish(player, data)
	end)
	task.spawn(function()
		while true do
			task.wait(Mesin.passSeconds)
			for _, player in Players:GetPlayers() do
				MesinService.step(player)
			end
		end
	end)
end

return MesinService
