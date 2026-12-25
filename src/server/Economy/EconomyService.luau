-- EconomyService: the ONLY code that changes cash, seeds and the harvest sack.
-- Also mirrors the scalar values onto player attributes so the client HUD can read them,
-- and touches the structured state sections that changed (v2 PLAN §7.1).
-- Sus / evidence stay out of this module: a cheat sale is reported through a hook that
-- CheatService registers at startup (keeps the dependency graph acyclic).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Cheats = require(Shared.Config.Cheats)
local GameConfig = require(Shared.Config.Game)
local Tiers = require(Shared.Config.Tiers)
local Traits = require(Shared.Config.Traits)
local Remotes = require(Shared.Remotes)
local Inventory = require(Shared.Inventory)
local Produce = require(Shared.Produce)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Analytics = require(script.Parent.Parent.Analytics.Analytics)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local RankService = require(script.Parent.Parent.Progression.RankService)
local OnboardingService = require(script.Parent.Parent.Progression.OnboardingService)
local Village = require(script.Parent.Parent.World.Village)
local CabaiEvent = require(script.Parent.Parent.Events.CabaiEvent)
local MarketService = require(script.Parent.MarketService)
local MarketConfig = require(Shared.Config.Market)
local Law = require(Shared.Config.Law)
local Kebun = require(Shared.Config.Kebun)
local Makanan = require(Shared.Config.Makanan)

local EconomyService = {}

local ORDAL_SALE_BONUS = 1.1

-- Explicit ceiling for any single cash grant or sale. Keeps cash finite and far from overflow.
EconomyService.MAX_CASH = 1_000_000_000_000

local function finiteCount(n: any): boolean
	return type(n) == "number" and n == n and n > 0 and n ~= math.huge
end

local saleHook: ((Player, number) -> ())? = nil

function EconomyService.onSale(hook: (Player, number) -> ())
	saleHook = hook
end

local earnHook: ((Player, number) -> ())? = nil

-- Every rupiah of income, for the farm's own books (Farm/KebunService).
function EconomyService.onEarn(hook: (Player, number) -> ())
	earnHook = hook
end

local cheatSaleHandler: ((Player, string, number, Vector3) -> ())? = nil

function EconomyService.onCheatSale(handler: (Player, string, number, Vector3) -> ())
	cheatSaleHandler = handler
end

local function isFiniteNumber(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function near(player: Player, position: Vector3, maxDistance: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - position).Magnitude <= maxDistance
end
EconomyService.near = near

function EconomyService.hasRank(data, rank: string): boolean
	return (GameConfig.rankIndex[data.rank] or 1) >= (GameConfig.rankIndex[rank] or 1)
end

-- Mirror save data onto attributes (read-only for the client; the server ignores client attributes).
function EconomyService.sync(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	player:SetAttribute("Cash", data.cash)
	player:SetAttribute("LifetimeEarned", data.lifetimeEarned)
	player:SetAttribute("TilesOwned", data.tilesOwned)
	player:SetAttribute("LandOwned", data.landOwned)
	player:SetAttribute("Item_amplopPremium", Inventory.get(data, "amplopPremium"))
	player:SetAttribute("Item_jaminanKilat", Inventory.get(data, "jaminanKilat"))
	for _, cropId in Crops.order do
		player:SetAttribute("Seed_" .. cropId, Inventory.getSeed(data, cropId))
	end
	player:SetAttribute("HarvestCount", Produce.count(data.produce or {}))
end

-- `options` = { sku = string?, transaction = string? } names the analytics trigger.
-- earned = true when this is income (counts toward lifetimeEarned / ranks)
function EconomyService.addCash(
	player: Player,
	amount: number,
	earned: boolean,
	options: { sku: string?, transaction: string? }?
)
	local data = PlayerData.get(player)
	if not data or not isFiniteNumber(amount) or amount <= 0 then
		return
	end
	amount = math.min(math.floor(amount), EconomyService.MAX_CASH)
	data.cash = math.min(data.cash + amount, EconomyService.MAX_CASH)
	if earned then
		data.lifetimeEarned += amount
		if earnHook then
			earnHook(player, amount)
		end
		RankService.refresh(player)
	end
	EconomyService.sync(player)
	local opts = options or {}
	Analytics.economy(player, "Source", amount, data.cash, opts.transaction or "Gameplay", opts.sku or "cash_grant")
end

-- Returns true and deducts if the player can afford it.
function EconomyService.trySpend(
	player: Player,
	amount: number,
	options: { sku: string?, transaction: string? }?
): boolean
	local data = PlayerData.get(player)
	if not data or not isFiniteNumber(amount) or amount < 0 then
		return false
	end
	amount = math.floor(amount)
	if not isFiniteNumber(data.cash) or data.cash < amount then
		Notify.send(player, "n_not_enough_cash")
		return false
	end
	data.cash -= amount
	EconomyService.sync(player)
	local opts = options or {}
	Analytics.economy(player, "Sink", amount, data.cash, opts.transaction or "Gameplay", opts.sku or "cash_spend")
	return true
end

-- Move money between two players without minting any (GDD §6).
-- Returns how much actually moved.
function EconomyService.transfer(from: Player, to: Player, amount: number, sku: string?): number
	local fromData = PlayerData.get(from)
	local toData = PlayerData.get(to)
	if not fromData or not toData or not isFiniteNumber(amount) then
		return 0
	end
	local moved = math.clamp(math.floor(amount), 0, fromData.cash)
	if moved <= 0 then
		return 0
	end
	fromData.cash -= moved
	toData.cash += moved
	EconomyService.sync(from)
	EconomyService.sync(to)
	Analytics.economy(from, "Sink", moved, fromData.cash, "Gameplay", sku or "transfer_out")
	Analytics.economy(to, "Source", moved, toData.cash, "Gameplay", sku or "transfer_in")
	return moved
end

-- Re-check rank requirements that depend on things other than income (e.g. tiles owned).
function EconomyService.refreshRank(player: Player)
	RankService.refresh(player)
	EconomyService.sync(player)
end

-- `options` = { tier = string?, traits = { string }? }. Defaults to a clean, common stack so
-- callers that only know the crop (old tests, admin grants) still work.
function EconomyService.addHarvest(
	player: Player,
	cropId: string,
	quality: number,
	options: { tier: string?, traits: { string }? }?
)
	local data = PlayerData.get(player)
	if not data or not Crops.list[cropId] then
		return
	end
	local opts = options or {}
	data.produce = data.produce or {}
	Produce.add(data.produce, cropId, quality, {
		tier = opts.tier,
		traits = opts.traits,
	})
	EconomyService.sync(player)
	State.touch(player, "produce")
end

-- Confiscated during a raid. Returns how many items were removed.
function EconomyService.removeHotHarvest(player: Player): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local removed = Produce.removeHot(data.produce or {})
	if removed > 0 then
		EconomyService.sync(player)
		State.touch(player, "produce")
	end
	return removed
end

-- What one item of a stack is worth before supply and demand. Harga Cabai Meroket, the rarity tier and the traits
-- multiply the base price. Minigame quality does not (M1): it nudges the rarity roll instead of the payout.
local function unitValue(stack): number
	return Crops.list[stack.crop].sellPrice
		* CabaiEvent.multiplier(stack.crop)
		* Tiers.multiplier(stack.tier)
		* Traits.multiplier(stack.traits)
end

-- The pickup (Config/Mesin): sells up to `limit` clean goods out of the gudang at the Pasar's price of the moment, the
-- plainest first; the driver keeps `cut`. Tiers in `keep` stay for the player to sell. Returns how many were sold and
-- for how much.
function EconomyService.sellFromStore(
	player: Player,
	limit: number,
	cut: number,
	keep: { [string]: boolean }?
): (number, number)
	local data = PlayerData.get(player)
	local stacks = data and data.gudang and data.gudang.stacks
	if type(stacks) ~= "table" then
		return 0, 0
	end
	local keys = {}
	for key, stack in stacks do
		if
			type(stack) == "table"
			and finiteCount(stack.count)
			and Crops.list[stack.crop]
			and not Produce.isHot(stack)
			and not (keep and keep[stack.tier])
			and not Kebun.locked(data, key)
		then
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		local left, right = Tiers.multiplier(stacks[a].tier), Tiers.multiplier(stacks[b].tier)
		return if left ~= right then left < right else a < b
	end)
	local sold, value = 0, 0
	for _, key in keys do
		local stack = stacks[key]
		local amount = math.min(stack.count, limit - sold)
		if amount <= 0 then
			break
		end
		value += unitValue(stack) * amount * MarketService.multiplier(stack.crop)
		stack.qualitySum -= stack.qualitySum / stack.count * amount
		stack.count -= amount
		if stack.count <= 0 then
			stacks[key] = nil
		end
		MarketService.recordSale(stack.crop, amount)
		sold += amount
	end
	value = math.floor(value * (1 - cut))
	if sold > 0 then
		EconomyService.addCash(player, value, true, { sku = "pikap" })
		State.touch(player, "gudang")
		if saleHook then
			saleHook(player, sold)
		end
	end
	return sold, value
end

-- What the sack holds for a stall that wants only some of it (Config/Lapak): clean goods for which `match` says yes.
function EconomyService.countMatching(player: Player, match: (any) -> boolean): number
	local data = PlayerData.get(player)
	local count = 0
	for key, stack in data and data.produce or {} do
		if type(stack) == "table" and finiteCount(stack.count) and Crops.list[stack.crop] then
			if not Produce.isHot(stack) and not Kebun.locked(data, key) and match(stack) then
				count += math.floor(stack.count)
			end
		end
	end
	return count
end

-- Sells up to `limit` of them, the best first, for `pay` times their worth. The Pasar's price board does not notice.
-- Returns how many were sold and for how much.
function EconomyService.sellMatching(
	player: Player,
	match: (any) -> boolean,
	limit: number,
	pay: number,
	sku: string
): (number, number)
	local data = PlayerData.get(player)
	if not data or type(data.produce) ~= "table" or not finiteCount(limit) or not finiteCount(pay) then
		return 0, 0
	end
	local sack, keys = data.produce, {}
	for key, stack in sack do
		if type(stack) == "table" and finiteCount(stack.count) and Crops.list[stack.crop] then
			if not Produce.isHot(stack) and not Kebun.locked(data, key) and match(stack) then
				table.insert(keys, key)
			end
		end
	end
	table.sort(keys, function(a, b)
		local left, right = unitValue(sack[a]), unitValue(sack[b])
		return if left ~= right then left > right else a < b
	end)
	local sold, value = 0, 0
	for _, key in keys do
		local stack = sack[key]
		local amount = math.min(math.floor(stack.count), math.floor(limit) - sold)
		if amount > 0 then
			value += unitValue(stack) * amount * pay
			stack.qualitySum -= stack.qualitySum / stack.count * amount
			stack.count -= amount
			if stack.count <= 0 then
				sack[key] = nil
			end
			sold += amount
		end
	end
	value = math.floor(math.min(value, EconomyService.MAX_CASH))
	if sold > 0 then
		EconomyService.addCash(player, value, true, { sku = sku })
		State.touch(player, "produce")
		OnboardingService.advance(player, "sell")
		if saleHook then
			saleHook(player, sold)
		end
	end
	return sold, value
end

-- What the Pasar's price is multiplied by for this player: Ordal, Nama Baik and a good meal.
local function standing(player: Player, data: any): number
	local ordalMultiplier = if player:GetAttribute("Pass_Ordal") then ORDAL_SALE_BONUS else 1
	-- Nama Baik bonus/penalty: 50 is baseline 1.0, 0 is 0.95, 100 is 1.05 (with the shipped 5%
	-- config). Derive BOTH the scale and the clamp from the config so tuning namaBaikMaxBonus
	-- actually changes the payout instead of being silently capped by a hardcoded +-0.05 (BUG-015).
	local namaBaik = data.namaBaik or Law.namaBaikStart
	local namaBaikScale = (namaBaik - Law.namaBaikStart) / Law.namaBaikStart
	local maxBonus = MarketConfig.namaBaikMaxBonus or 0.05
	local namaBaikMultiplier = 1 + math.clamp(namaBaikScale * maxBonus, -maxBonus, maxBonus)
	return ordalMultiplier * namaBaikMultiplier * Makanan.of(player, "jual")
end

-- What a load brings at the loading dock (Config/Garasi) right now: how many clean items, and for how much.
function EconomyService.loadValue(player: Player, stacks: any, pay: number): (number, number)
	local data = PlayerData.get(player)
	local count, value = 0, 0
	for _, stack in if data and type(stacks) == "table" then stacks else {} do
		if type(stack) == "table" and finiteCount(stack.count) and Crops.list[stack.crop] and not Produce.isHot(stack) then
			count += stack.count
			value += unitValue(stack) * stack.count * MarketService.multiplier(stack.crop)
		end
	end
	if count > 0 then
		value *= pay * standing(player, data)
	end
	return count, if isFiniteNumber(value) then math.floor(math.min(value, EconomyService.MAX_CASH)) else 0
end

-- Sells the whole load and empties `stacks`. `pressure` is the share of it that the Pasar's price notices.
function EconomyService.sellLoad(player: Player, stacks: any, pay: number, pressure: number): (number, number)
	local count, value = EconomyService.loadValue(player, stacks, pay)
	if count <= 0 or value <= 0 then
		return 0, 0
	end
	for key, stack in table.clone(stacks) do
		if type(stack) == "table" and finiteCount(stack.count) and not Produce.isHot(stack) then
			MarketService.recordSale(stack.crop, math.ceil(stack.count * pressure))
			stacks[key] = nil
		end
	end
	EconomyService.addCash(player, value, true, { sku = "bongkar_muat" })
	OnboardingService.advance(player, "sell")
	if saleHook then
		saleHook(player, count)
	end
	return count, value
end

-- Sell the sack at the Pasar ("pasar") or the Tengkulak Gelap ("gelap").
function EconomyService.sellAll(player: Player, channel: string)
	if not RateLimit.allow(player, "Market_Sell", 2) then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end

	local position = Village.getPosition(if channel == "gelap" then "gelap" else "pasar")
	if not near(player, position, GameConfig.interactDistance) then
		Notify.send(player, "n_too_far")
		return
	end

	local legalValue = 0 -- base value, used by the Tengkulak Gelap
	local marketValue = 0 -- Pasar value after supply and demand
	local hotValue = 0
	local soldCleanCount = 0
	local soldCounts = {}
	for key, stack in data.produce or {} do
		local crop = Crops.list[stack.crop]
		if crop and type(stack) == "table" and finiteCount(stack.count) and not Kebun.locked(data, key) then
			local unit = unitValue(stack)
			if Produce.isHot(stack) then
				hotValue += unit * stack.count
			else
				legalValue += unit * stack.count
				marketValue += unit * stack.count * MarketService.multiplier(stack.crop)
				soldCounts[stack.crop] = (soldCounts[stack.crop] or 0) + stack.count
				soldCleanCount += stack.count
			end
		end
	end

	if channel == "gelap" then
		if legalValue + hotValue <= 0 then
			Notify.send(player, "n_nothing_to_sell")
			return
		end
		local multiplier = Cheats.list.gelap.priceMultiplier or 1.3
		local total = math.min((legalValue + hotValue) * multiplier, EconomyService.MAX_CASH)
		if not isFiniteNumber(total) then
			Notify.send(player, "n_nothing_to_sell")
			return
		end
		local extra = total - (legalValue + hotValue)
		for key in table.clone(data.produce) do
			if not Kebun.locked(data, key) then
				data.produce[key] = nil
			end
		end
		EconomyService.addCash(player, total, true, { sku = "tengkulak_gelap" })
		State.touch(player, "produce")
		Notify.send(player, "n_sold_gelap", math.floor(total))
		if cheatSaleHandler then
			cheatSaleHandler(player, "gelap", math.floor(extra), position)
		end
		return
	end

	-- Pasar: hot (oplosan) produce is refused; only clean produce is sold.
	if legalValue <= 0 then
		Notify.send(player, if hotValue > 0 then "n_hot_pasar" else "n_nothing_to_sell")
		return
	end
	local total = math.min(marketValue * standing(player, data), EconomyService.MAX_CASH)
	-- Refuse before any produce is removed: a non-finite payout must never erase the sack.
	if not isFiniteNumber(total) then
		Notify.send(player, "n_nothing_to_sell")
		return
	end

	-- Clean produce sold; only the hot (oplosan) stacks stay in the sack.
	for key, stack in table.clone(data.produce) do
		if not Kebun.locked(data, key) and not Produce.isHot(stack) then
			data.produce[key] = nil
		end
	end
	for cropId, count in soldCounts do
		MarketService.recordSale(cropId, count)
	end

	EconomyService.addCash(player, total, true, { sku = "pasar" })
	State.touch(player, "produce")
	Notify.send(player, "n_sold", math.floor(total))
	OnboardingService.advance(player, "sell")
	if saleHook then
		saleHook(player, soldCleanCount)
	end
end

-- Pays for seeds and puts them in the bag. Stock and toasts live in ShopService, which calls
-- this after it has checked today's shelves.
function EconomyService.buySeed(player: Player, cropId: string, amount: number): boolean
	local data = PlayerData.get(player)
	local crop = Crops.list[cropId]
	if not data or not crop then
		return false
	end
	if not isFiniteNumber(amount) or amount ~= math.floor(amount) or amount < 1 or amount > GameConfig.maxSeedBuy then
		return false
	end
	if not EconomyService.hasRank(data, crop.rank) then
		return false
	end
	if not EconomyService.trySpend(player, crop.seedCost * amount, { sku = "bibit_" .. cropId }) then
		return false
	end
	Inventory.addSeed(data, cropId, amount)
	EconomyService.sync(player)
	State.touch(player, "items")
	return true
end

local function onMarketSell(player: Player, arg1: any, arg2: any)
	local resolved = if arg1 == "gelap" or arg2 == "gelap" then "gelap" else "pasar"
	EconomyService.sellAll(player, resolved)
end

function EconomyService.start()
	Remotes.Market_Sell.OnServerEvent:Connect(onMarketSell)
	Village.onPasar(function(player, channel)
		EconomyService.sellAll(player, channel)
	end)
	PlayerData.onLoaded(function(player)
		EconomyService.sync(player)
	end)
end

return EconomyService
