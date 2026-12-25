--!strict
-- Lomba: the Independence Day games in the lobby (issue #39). BEYOND MVP; switch off with `enabled = false`.
--
-- Both are one skill: a marker swings over a bar, press while it is on the green. Panjat pinang: every good press is a grip higher
-- on the greased pole, a bad one slides back, and company on the pole makes the green wider. Balap karung: every good press
-- is a hop, a bad one is a fall in the dust. Where the marker is follows from the server's clock, so both sides know.

export type Game = {
	goal: number, -- studs to climb or hop
	step: number,
	best: number, -- the step of a press right in the middle
	slip: number, -- studs lost by a bad press
	stun: number, -- seconds before the next press counts after a bad one
	swing: { number }, -- sweeps a second, at the start and near the goal
	zone: number, -- width of the green, of a bar of 1
	seconds: number, -- after this it is over
	prize: number, -- times what the player's rank gets for a fish (Config/Lapak)
}

local Lomba = {}

Lomba.enabled = true
Lomba.reach = 14
Lomba.grace = 0.6 -- seconds a player's own stamp may differ from the server's clock
Lomba.pause = 0.22 -- between two presses
Lomba.company = 0.05 -- more green for each other climber
Lomba.widest = 0.4

Lomba.games = {
	panjat = {
		goal = 23,
		step = 2.1,
		best = 3,
		slip = 3.4,
		stun = 0.5,
		swing = { 0.75, 1.35 },
		zone = 0.2,
		seconds = 60,
		prize = 90,
	},
	balap = {
		goal = 46,
		step = 4.2,
		best = 6,
		slip = 0,
		stun = 1.1,
		swing = { 1.05, 1.25 },
		zone = 0.24,
		seconds = 45,
		prize = 60,
	},
} :: { [string]: Game }

Lomba.pole = { x = -47, z = 204, y = 3.2 } -- y: the player's middle at the foot
Lomba.track = { x = -32, z = 167.5, lane = 3, lanes = 4, y = 3.2 } -- the start; the race runs towards -x
Lomba.gather = 8 -- seconds the first racer waits for others
Lomba.shares = { 1, 0.6, 0.4, 0.3 } -- of the prize by place

-- What hangs at the top. Nothing to sell: it goes in the bag to look at.
Lomba.gifts = {
	{ id = "hadiah_panci", weight = 30 },
	{ id = "hadiah_ember", weight = 30 },
	{ id = "hadiah_kipas", weight = 22 },
	{ id = "hadiah_setrika", weight = 14 },
	{ id = "hadiah_sepeda", weight = 4 },
}

-- The marker on the bar, 0 to 1 and back, at a moment of the server's clock; `share` of the way done makes it faster. The speed
-- changes in steps, so that the marker does not jump about while somebody climbs.
function Lomba.marker(game: Game, share: number, now: number): number
	local step = math.floor(math.clamp(share, 0, 1) * 4) / 4
	local phase = now * (game.swing[1] + (game.swing[2] - game.swing[1]) * step) % 2
	return if phase <= 1 then phase else 2 - phase
end

function Lomba.width(game: Game, others: number): number
	return math.min(Lomba.widest, game.zone + math.max(0, others) * Lomba.company)
end

-- "best", "good" or "miss" for a press at this place on the bar.
function Lomba.judge(marker: number, width: number): string
	local off = math.abs(marker - 0.5)
	return if off <= width / 6 then "best" elseif off <= width / 2 then "good" else "miss"
end

-- 0 to 1 picks a gift by weight.
function Lomba.gift(point: number): string
	local total = 0
	for _, gift in Lomba.gifts do
		total += gift.weight
	end
	local at = math.clamp(point, 0, 0.999999) * total
	for _, gift in Lomba.gifts do
		at -= gift.weight
		if at < 0 then
			return gift.id
		end
	end
	return Lomba.gifts[1].id
end

return Lomba
