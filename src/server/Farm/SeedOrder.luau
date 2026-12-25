--!strict
-- SeedOrder: buys the seeds the empty slots still lack (the plan of their bed, else the chosen seed), as far as the shop's shelf
-- and the player's money go. Used by the seed agent (Farm/MesinService) and the foreman's button (Farm/KebunService).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local GameConfig = require(Shared.Config.Game)

local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local ShopService = require(script.Parent.Parent.Economy.ShopService)
local FarmService = require(script.Parent.FarmService)

local SeedOrder = {}

-- Returns how many seeds were bought.
function SeedOrder.fill(player: Player, data: any): number
	local bought = 0
	for cropId, slots in FarmService.wantedSeeds(player, data) do
		local crop = Crops.list[cropId]
		local amount = math.min(
			slots - FarmService.seedCount(data, cropId),
			ShopService.stock(player)[cropId] or 0,
			GameConfig.maxSeedBuy,
			math.floor((tonumber(data.cash) or 0) / crop.seedCost)
		)
		if amount >= 1 and EconomyService.hasRank(data, crop.rank) then
			if ShopService.buyFor(player, data, cropId, amount) then
				bought += amount
			end
		end
	end
	return bought
end

return SeedOrder
