-- PesananService: the order board (Config/Pesanan). Owns `data.pesanan`.
--
-- Orders are rolled on the server for the rank and the size of the farm. Sending takes common, clean goods from the
-- gudang first and then from the sack, the cheapest first, so a rare harvest is never given away by accident.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Mesin = require(Shared.Config.Mesin)
local Kebun = require(Shared.Config.Kebun)
local Pesanan = require(Shared.Config.Pesanan)
local Produce = require(Shared.Produce)
local Remotes = require(Shared.Remotes)
local Tiers = require(Shared.Config.Tiers)
local Traits = require(Shared.Config.Traits)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local RankService = require(script.Parent.Parent.Progression.RankService)
local StorageService = require(script.Parent.Parent.Farm.StorageService)
local EconomyService = require(script.Parent.EconomyService)

local PesananService = {}

local COOKED = "olahan"

local function finite(value: any): number
	return if type(value) == "number" and value == value and math.abs(value) ~= math.huge then value else 0
end

-- The board of a save, with damaged orders thrown out.
local function boardOf(data): any
	if type(data.pesanan) ~= "table" then
		data.pesanan = {}
	end
	local board = data.pesanan
	board.nextAt, board.serial = finite(board.nextAt), finite(board.serial)
	if type(board.list) ~= "table" then
		board.list = {}
	end
	for index = #board.list, 1, -1 do
		local order = board.list[index]
		if
			type(order) ~= "table"
			or not Crops.list[order.crop]
			or finite(order.count) < 1
			or finite(order.reward) < 0
			or finite(order.endsAt) <= 0
		then
			table.remove(board.list, index)
		else
			order.sent = math.clamp(finite(order.sent), 0, order.count)
		end
	end
	return board
end

-- How much of a crop an order asks for: what half the farm grows in `workSeconds`.
function PesananService.amount(tiles: number, cropId: string, cooked: boolean): number
	local crop = Crops.list[cropId]
	local grown = tiles / 2 * Pesanan.workSeconds / crop.growSeconds
	if cooked then
		grown /= Mesin.batch
	end
	return math.clamp(math.floor(grown + 0.5), Pesanan.minCount, Pesanan.maxCount)
end

function PesananService.roll(data, now: number, rng: (() -> number)?): Pesanan.Order
	local random = rng or math.random
	local board = boardOf(data)
	local taken = {}
	for _, order in board.list do
		taken[order.crop] = true
	end
	local choices = {}
	for _, cropId in Crops.order do
		if EconomyService.hasRank(data, Crops.list[cropId].rank) and not taken[cropId] then
			table.insert(choices, cropId)
		end
	end
	local function pick(list: { string }): string
		return list[math.min(#list, math.floor(random() * #list) + 1)]
	end
	local cropId = pick(choices)
	local cooked = Mesin.value(data, "cook") ~= nil and random() < Pesanan.cookedChance
	local count = PesananService.amount(finite(data.tilesOwned), cropId, cooked)
	local unit = Crops.list[cropId].sellPrice * (if cooked then Traits.multiplier({ COOKED }) else 1)
	board.serial += 1
	return {
		id = board.serial,
		crop = cropId,
		count = count,
		sent = 0,
		olahan = cooked,
		from = pick(Pesanan.customers),
		reward = math.floor(unit * count * Pesanan.bonus),
		endsAt = now + Pesanan.lifeSeconds,
	}
end

-- Goods an order accepts from one sack, cheapest first.
local function matching(sack: any, order: Pesanan.Order): { string }
	local keys = {}
	for key, stack in if type(sack) == "table" then sack else {} do
		if
			type(stack) == "table"
			and stack.crop == order.crop
			and Produce.validCount(stack.count)
			and not Produce.isHot(stack)
			and not Tiers.isRare(stack.tier)
			and Produce.hasTrait(stack, COOKED) == order.olahan
		then
			table.insert(keys, key)
		end
	end
	local function worth(key: string): number
		return Tiers.multiplier(sack[key].tier) * Traits.multiplier(sack[key].traits)
	end
	table.sort(keys, function(a, b)
		return if worth(a) ~= worth(b) then worth(a) < worth(b) else a < b
	end)
	return keys
end

local function take(data: any, sack: any, order: Pesanan.Order): number
	local moved = 0
	for _, key in matching(sack, order) do
		if Kebun.locked(data, key) then
			continue
		end
		local stack = sack[key]
		local amount = math.min(stack.count, order.count - order.sent)
		if amount <= 0 then
			break
		end
		stack.qualitySum -= stack.qualitySum / stack.count * amount
		stack.count -= amount
		order.sent += amount
		moved += amount
		if stack.count <= 0 then
			sack[key] = nil
		end
	end
	return moved
end

local function find(board, id: any): number?
	for index, order in board.list do
		if order.id == id then
			return index
		end
	end
	return nil
end

local function ready(player: Player): (any, any)
	local data = PlayerData.get(player)
	if not Pesanan.enabled or not data or not EconomyService.hasRank(data, Pesanan.rank) then
		return nil, nil
	end
	return data, boardOf(data)
end

-- Sends what the player has; a full order pays out and leaves the board.
function PesananService.send(player: Player, id: any): boolean
	if not RateLimit.allow(player, "Pesanan_Send", 3) then
		return false
	end
	local data, board = ready(player)
	local index = board and find(board, id)
	if not index then
		return false
	end
	local order = board.list[index]
	local moved = take(data, data.gudang and data.gudang.stacks, order) + take(data, data.produce, order)
	if moved <= 0 then
		Notify.send(player, "n_pesanan_nothing", "@crop_" .. order.crop)
		return false
	end
	if order.sent >= order.count then
		table.remove(board.list, index)
		board.nextAt = math.max(board.nextAt, os.time() + Pesanan.refillSeconds)
		EconomyService.addCash(player, order.reward, true, { sku = "pesanan" })
		RankService.addNamaBaik(player, Pesanan.namaBaik, "pesanan")
		Notify.send(player, "n_pesanan_done", "@pesanan_" .. order.from, order.reward)
	else
		Notify.send(player, "n_pesanan_sent", order.sent, order.count)
	end
	StorageService.publish(player, data)
	EconomyService.sync(player)
	for _, section in { "produce", "gudang", "pesanan" } do
		State.touch(player, section)
	end
	return true
end

-- Turns an order down. Only an untouched one: sent goods are not thrown away.
function PesananService.reject(player: Player, id: any): boolean
	if not RateLimit.allow(player, "Pesanan_Reject", 2) then
		return false
	end
	local _, board = ready(player)
	local index = board and find(board, id)
	if not index or board.list[index].sent > 0 then
		return false
	end
	table.remove(board.list, index)
	board.nextAt = math.max(board.nextAt, os.time() + Pesanan.refillSeconds)
	State.touch(player, "pesanan")
	return true
end

-- Clears what ran out and hangs up the next order when it is time. A new board fills at once.
function PesananService.step(player: Player, rng: (() -> number)?): boolean
	local data, board = ready(player)
	if not data then
		return false
	end
	local now = os.time()
	local changed = false
	for index = #board.list, 1, -1 do
		local order = board.list[index]
		if now >= order.endsAt then
			table.remove(board.list, index)
			changed = true
			if order.sent > 0 then
				local unit = Crops.list[order.crop].sellPrice
					* (if order.olahan then Traits.multiplier({ COOKED }) else 1)
				local pay = math.floor(unit * order.sent * Pesanan.partial)
				EconomyService.addCash(player, pay, true, { sku = "pesanan" })
				Notify.send(player, "n_pesanan_late", "@pesanan_" .. order.from, pay)
			end
		end
	end
	while #board.list < Pesanan.slots and (board.serial < Pesanan.slots or now >= board.nextAt) do
		table.insert(board.list, PesananService.roll(data, now, rng))
		changed = true
		if board.serial > Pesanan.slots then
			board.nextAt = now + Pesanan.refillSeconds
		end
	end
	if changed then
		State.touch(player, "pesanan")
	end
	return changed
end

function PesananService.start()
	if not Pesanan.enabled then
		return
	end
	Remotes.Pesanan_Send.OnServerEvent:Connect(function(player, id)
		PesananService.send(player, id)
	end)
	Remotes.Pesanan_Reject.OnServerEvent:Connect(function(player, id)
		PesananService.reject(player, id)
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			for _, player in Players:GetPlayers() do
				PesananService.step(player)
			end
		end
	end)
end

return PesananService
