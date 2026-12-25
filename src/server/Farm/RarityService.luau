-- RarityService: the server-side rarity roll on harvest (v2 PLAN §3.2).
--
-- Pure and rng-injected so tests can pin the boundaries:
--   RarityService.roll(quality, rng, rare) -> tierId   `rare` multiplies the weight of Super and up (tired ground)
--
-- Base weights come from Config/Tiers. Minigame quality does not multiply the price directly;
-- it nudges the roll by adding weight to the rare tiers (super and up), roughly doubling them
-- for a perfect plant and harvest.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tiers = require(Shared.Config.Tiers)
local GameConfig = require(Shared.Config.Game)

local RarityService = {}

local function clampQuality(quality: any): number
	if type(quality) ~= "number" or quality ~= quality then
		return 0
	end
	return math.clamp(quality, 0, 3)
end

-- One tier's weight for a given quality. Exposed so the balance sheet can print the odds.
function RarityService.weight(tierId: string, quality: number?, rare: number?): number
	local tier = Tiers.list[tierId]
	if not tier then
		return 0
	end
	local weight = tier.chance
	if Tiers.isRare(tierId) then
		weight *= 1 + clampQuality(quality) * GameConfig.rarityQualityBoost
		weight *= rare or 1
	end
	return weight
end

function RarityService.roll(quality: number?, rng: (() -> number)?, rare: number?): string
	local random = rng or math.random
	local weights = {}
	local total = 0
	for index, tierId in Tiers.order do
		local weight = RarityService.weight(tierId, quality, rare)
		weights[index] = weight
		total += weight
	end
	local point = math.clamp(random(), 0, 0.999999) * total
	local acc = 0
	for index, tierId in Tiers.order do
		acc += weights[index] or 0
		if point < acc then
			return tierId
		end
	end
	return Tiers.default
end

-- The tier after a harvest of `quality`: only a hand that did better than Auto can lift it, one step at most.
-- `luck` multiplies the chance (Config/Makanan, "hoki").
function RarityService.lift(tierId: string, quality: number?, rng: (() -> number)?, luck: number?): string
	local over = (clampQuality(quality) - GameConfig.autoQuality) / (GameConfig.handLiftFull - GameConfig.autoQuality)
	local chance = (GameConfig.handLift[tierId] or 0) * math.clamp(over, 0, 1) * (luck or 1)
	local position = table.find(Tiers.order, tierId)
	if chance > 0 and position and (rng or math.random)() < chance then
		return Tiers.order[position + 1] or tierId
	end
	return tierId
end

return RarityService
