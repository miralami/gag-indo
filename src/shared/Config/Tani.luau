--!strict
-- Tani: what the hands do in the field (Ragun, 2026-12-25). Planting is one press and cannot go wrong. Harvesting is
-- "Cabut!": press and hold a ripe plant, it shakes harder and harder, then stands still and "CABUT!!!" pops up; let go right then.
-- One pull per plant; the big sickle still takes the whole bed with one pull. A miss harvests all the same, at the quality of Auto.
--
-- Everything here is pure. Client: Minigames/Cabut and Feel/TaniFeel; server: Farm/FarmService.

local Tani = {}

-- Back to the old card with the needle (Mencangkul) and the gauge (Babat).
Tani.minigameLama = false

Tani.mutuTanam = 1.15 -- quality of every plant set by hand. A GUESS; a plant's own quality is capped at 1 (FarmService)
Tani.satuSatu = true -- one press works one slot, planting and harvest (Ragun); false: the whole ridge. Machines do a whole bed
Tani.jedaTanam = 0.5 -- seconds between two swings of planting

Tani.cabut = {
	tarik = { 0.5, 0.7 }, -- seconds of shaking; drawn anew each time, so it cannot be learned by counting
	pas = 0.4, -- seconds the plant then stands still: let go in here
	paling = 0.3, -- the result is not sent sooner than this, so it never overtakes the press itself
	longgar = 0.25, -- how much faster than possible a perfect pull may look to the server (network jitter)
	telat = 1.5, -- and how much slower
	bunyi = "ui_open", -- Config/Audio
}

Tani.susul = 0.12 -- seconds between the plants of one swing coming up

-- 1 when the hand let go while the plant stood still, else 0. `still` is when the shaking stopped.
function Tani.nilai(released: number, still: number): number
	return if released >= still and released <= still + Tani.cabut.pas then 1 else 0
end

-- What the server makes of a client's score, `elapsed` seconds after the press: a perfect pull takes its time.
function Tani.percaya(score: any, elapsed: number): number
	if type(score) ~= "number" or score ~= score then
		return 0
	end
	local cabut = Tani.cabut
	if elapsed < cabut.tarik[1] - cabut.longgar or elapsed > cabut.tarik[2] + cabut.pas + cabut.telat then
		return 0
	end
	return math.clamp(score, 0, 1)
end

-- The quality of a harvest: Auto's for a miss, `full` (Game.handLiftFull) for a perfect pull.
function Tani.mutuPanen(score: number, auto: number, full: number): number
	return auto + (full - auto) * math.clamp(score, 0, 1)
end

-- How far the plant leans while it is pulled, -1 to 1: wilder and faster until `still`, then not at all.
function Tani.goyang(elapsed: number, still: number): number
	if elapsed <= 0 or elapsed >= still then
		return 0
	end
	local share = elapsed / still
	return math.sin(elapsed * (18 + 34 * share)) * (0.25 + 0.75 * share)
end

return Tani
