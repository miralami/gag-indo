--!strict
-- NextGoal: the one goal the HUD guide card shows. Pure: takes the player's attributes and
-- returns which goal applies and the Strings key + params to render it. The HUD does the drawing.
--
-- Order: the tutorial wins while it runs; then the next rank (money first, then plots);
-- on the top rank the player is pointed at the daily tasks in the phone. When the next rank is far off, the machine the
-- player can save for sooner is the goal (Config/Mesin).

local Shared = script.Parent
local GameConfig = require(Shared.Config.Game)
local Mesin = require(Shared.Config.Mesin)

export type Attrs = {
	tutorialStep: string?,
	rank: string?,
	lifetimeEarned: number?,
	tilesOwned: number?,
	cash: number?,
	syukuran: string?, -- the rank that only waits for the feast at Pak RT's
	mesin: { [string]: string }?, -- line -> owned tier; nil: machines are not considered
}

export type Goal = {
	kind: "tutorial" | "syukuran" | "mesin" | "rank_money" | "rank_tiles" | "daily",
	key: string,
	params: { any },
}

local NextGoal = {}

-- The cheapest machine this rank may buy next, or nil. The sketchy one is never suggested: cheating is found, not told.
function NextGoal.machine(rank: string, owned: { [string]: string }): Mesin.Tier?
	local best: Mesin.Tier? = nil
	if not Mesin.enabled then
		return nil
	end
	for _, lineId in Mesin.order do
		local tier = Mesin.next(lineId, owned[lineId])
		if
			tier
			and not tier.spray
			and (GameConfig.rankIndex[rank] or 1) >= GameConfig.rankIndex[tier.rank]
			and (best == nil or tier.cost < best.cost)
		then
			best = tier
		end
	end
	return best
end

function NextGoal.pick(attrs: Attrs): Goal
	local step = attrs.tutorialStep
	if type(step) == "string" and step ~= "" then
		return { kind = "tutorial", key = "tutorial_" .. step, params = {} }
	end

	local due = attrs.syukuran
	if type(due) == "string" and GameConfig.rankIndex[due] then
		return { kind = "syukuran", key = "goal_syukuran", params = { "@rank_" .. due, GameConfig.syukuranCost(due) } }
	end

	local rank = attrs.rank or "gurem"
	local index = GameConfig.rankIndex[rank] or 1
	local nextRank = GameConfig.rankOrder[index + 1]
	local machine = if attrs.mesin then NextGoal.machine(rank, attrs.mesin) else nil
	if machine then
		local missing = machine.cost - (attrs.cash or 0)
		local toRank = if nextRank
			then GameConfig.rankRequirements[nextRank].lifetimeEarned - (attrs.lifetimeEarned or 0)
			else math.huge
		local tilesShort = nextRank ~= nil and toRank <= 0 -- only slots are missing: that is the nearer goal
		if missing < toRank and not tilesShort then
			local name = "@mesin_tier_" .. machine.id
			if missing <= 0 then
				return { kind = "mesin", key = "goal_mesin_ready", params = { name } }
			end
			return { kind = "mesin", key = "goal_mesin", params = { attrs.cash or 0, machine.cost, name } }
		end
	end
	if nextRank == nil then
		return { kind = "daily", key = "goal_daily", params = {} }
	end

	local requirement = GameConfig.rankRequirements[nextRank]
	local earned = attrs.lifetimeEarned or 0
	local tiles = attrs.tilesOwned or 0
	local moneyTarget = requirement.lifetimeEarned
	local tilesTarget = requirement.tilesOwned

	if earned < moneyTarget or tiles >= tilesTarget then
		return {
			kind = "rank_money",
			key = "goal_rank_money",
			params = { math.min(earned, moneyTarget), moneyTarget, "@rank_" .. nextRank },
		}
	end
	return {
		kind = "rank_tiles",
		key = "goal_rank_tiles",
		params = { tiles, tilesTarget, "@rank_" .. nextRank },
	}
end

return NextGoal
