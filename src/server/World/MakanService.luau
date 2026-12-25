--!strict
-- MakanService: a meal and its bonus (Config/Makanan). The stalls call `eat`; the bonuses are player attributes that the
-- Pasar, the harvest and the pond read. Nothing is saved: a meal is over when the player leaves.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Makanan = require(Shared.Config.Makanan)
local Mancing = require(Shared.Config.Mancing)
local Tenaga = require(Shared.Config.Tenaga)
local Inventory = require(Shared.Inventory)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local TenagaService = require(script.Parent.Parent.Farm.TenagaService)
local Genggam = require(script.Parent.Genggam)

local MakanService = {}

local meals: { [Player]: { id: string, endsAt: number } } = {}
local fast: { [Player]: boolean } = {} -- whose walking speed is ours to put back

-- The plainest fish in the bag, for the grill.
function MakanService.fishFor(data: any): string?
	local best, price = nil, math.huge
	for _, id in Mancing.order do
		local fish = Mancing.list[id]
		if not fish.junk and not fish.rare and fish.price < price then
			if Inventory.get(data, Mancing.itemId(id)) >= 1 then
				best, price = id, fish.price
			end
		end
	end
	return best
end

local function pace(player: Player)
	local bonus = Makanan.of(player, "jalan")
	if bonus <= 1 and not fast[player] then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- a prisoner or somebody in a raid stands still for a reason
	if not humanoid or humanoid.WalkSpeed < 1 or RaidService.isBusy(player) then
		return
	end
	humanoid.WalkSpeed = (if player:GetAttribute("Lari") then Tenaga.lari.speed else Tenaga.jalan) * bonus
	fast[player] = if bonus > 1 then true else nil
end

local function finish(player: Player)
	meals[player] = nil
	for _, kind in Makanan.kinds do
		player:SetAttribute(Makanan.attribute(kind), nil)
	end
	player:SetAttribute("Makan", nil)
	player:SetAttribute("MakanSampai", nil)
	pace(player)
end

function MakanService.current(player: Player): string?
	local meal = meals[player]
	return if meal then meal.id else nil
end

-- Pays, eats and starts the bonus. False: it did not happen, and the player has been told why.
function MakanService.eat(player: Player, id: string): boolean
	local food = Makanan.list[id]
	local data = PlayerData.get(player)
	if not Makanan.enabled or not food or not data or RaidService.isBusy(player) then
		return false
	end
	if not TenagaService.mayEat(player) then
		return false
	end
	local fish = if food.fish then MakanService.fishFor(data) else nil
	if food.fish and not fish then
		Notify.send(player, "n_makan_no_fish")
		return false
	end
	if not EconomyService.trySpend(player, Makanan.price(id, data.rank), { sku = "makan_" .. id }) then
		return false
	end
	if fish then
		Inventory.take(data, Mancing.itemId(fish), 1)
		State.touch(player, "items")
	end
	finish(player)
	local endsAt = os.time() + food.seconds
	meals[player] = { id = id, endsAt = endsAt }
	for kind, value in food.bonus do
		player:SetAttribute(Makanan.attribute(kind), value)
	end
	player:SetAttribute("Makan", id)
	player:SetAttribute("MakanSampai", endsAt)
	pace(player)
	TenagaService.eat(player, id)
	Genggam.hold(player.Character, food.look, food.color, Makanan.holdSeconds)
	Notify.send(player, "n_makan", "@food_" .. id)
	return true
end

function MakanService.tick(now: number)
	for player, meal in meals do
		if now >= meal.endsAt then
			local id = meal.id
			finish(player)
			Notify.send(player, "n_makan_done", "@food_" .. id)
		else
			pace(player) -- a new character walks at the usual speed again
		end
	end
end

function MakanService.start()
	if not Makanan.enabled then
		return
	end
	Players.PlayerRemoving:Connect(function(player)
		meals[player], fast[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			MakanService.tick(os.time())
		end
	end)
end

return MakanService
