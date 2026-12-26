--!strict
-- Tahap: what the loading screen waits for, and how full its bar is. Pure, so it runs under Lune (loading_spec).
-- Every step is something that really happens; the bar never goes back, and no step can hold a player for ever.

local Tahap = {}

export type Step = {
	id: string,
	share: number, -- how much of the bar it is worth
	patience: number, -- seconds after the start at which it counts as done whatever happens
}

Tahap.steps = {
	{ id = "desa", share = 0.4, patience = 45 }, -- the village: the place itself has arrived
	{ id = "gambar", share = 0.25, patience = 25 }, -- the pictures of the first minutes
	{ id = "simpanan", share = 0.2, patience = 40 }, -- this player's save
	{ id = "siap", share = 0.15, patience = 45 }, -- the client is standing
} :: { Step }

Tahap.MIN_SECONDS = 2.5 -- shorter than this it is a flash
Tahap.SKIP_AFTER = 12 -- from here a tap may leave, once the village and the save are there

export type Progress = { [string]: number } -- id -> 0..1

local function partOf(progress: Progress, step: Step, elapsed: number): number
	if elapsed >= step.patience then
		return 1
	end
	local value = progress[step.id]
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(value, 0, 1)
end

function Tahap.total(progress: Progress, elapsed: number): number
	local sum = 0
	for _, step in Tahap.steps do
		sum += step.share * partOf(progress, step, elapsed)
	end
	return math.clamp(sum, 0, 1)
end

-- The step the words speak of: the first one that is not done; nil when all are.
function Tahap.current(progress: Progress, elapsed: number): string?
	for _, step in Tahap.steps do
		if partOf(progress, step, elapsed) < 1 then
			return step.id
		end
	end
	return nil
end

function Tahap.done(progress: Progress, elapsed: number): boolean
	return elapsed >= Tahap.MIN_SECONDS and Tahap.current(progress, elapsed) == nil
end

function Tahap.maySkip(progress: Progress, elapsed: number): boolean
	return elapsed >= Tahap.SKIP_AFTER and (progress.desa or 0) >= 1 and (progress.simpanan or 0) >= 1
end

-- What the bar shows after `dt`: it follows, never jumps and never goes back.
function Tahap.follow(shown: number, target: number, dt: number): number
	if target <= shown then
		return shown
	end
	return math.min(target, shown + math.max((target - shown) * 4, 0.12) * dt)
end

return Tahap
