--!strict
-- Tenaga: a day's worth of strength (Ragun, 2026-12-25, D34). BEYOND MVP: switch it off with `enabled = false`; what is in
-- the save stays there. One swing of the hoe or the sickle costs a little whatever it reaches; machines and farm hands
-- cost nothing. Walking, selling, eating and the phone are always possible, so nobody can get stuck.
--
-- All numbers are guesses to be played: `lune run tools/economy/sim_tenaga.luau` shows what a day of farming takes.
-- Everything here is pure, so the rules can be tested without the engine. Server: Farm/TenagaService.

local Tenaga = {}

Tenaga.enabled = true

Tenaga.maks = { gurem = 500, petani = 650, juragan = 850, tuanTanah = 1100, sultan = 1400 } :: { [string]: number }
Tenaga.biaya = { plant = 2, harvest = 2, hoe = 3, water = 2 } :: { [string]: number } -- per swing, not per plant
Tenaga.bangkit = 50 -- worn out at 0, fit again from here

-- Seconds from empty to full, the same for every rank.
Tenaga.pulih = {
	diam = 300, -- standing still
	duduk = 120, -- any other bench of the village
	lahan = 120, -- the bench on the player's own land
	warung = 60, -- where people rest: see `tempat`
} :: { [string]: number }
-- Seconds without a step or a swing before standing still counts as rest. Without it the seconds spent inside the
-- planting game would give back more than the swing costs.
Tenaga.jeda = 5
-- Models whose seats are a warung, the angkringan or the pos ronda (Shared/Duduk, Shared/LobbySeats).
Tenaga.tempat = { pos_ronda = true, Hub_warung = true, meja_warung = true, angkringan = true } :: { [string]: boolean }
Tenaga.bangkuLahan = true -- a bench in every yard (World/DudukService)

Tenaga.surplus = 100 -- food may go this far over the maximum
-- What a dish gives, by its id in Config/Makanan; its small bonus (D38) stays as it is.
Tenaga.makanan = {
	gorengan = 60,
	es_teh = 40,
	kopi = 150, -- kopi tubruk
	nasi_rames = 250, -- the warteg's rice
	es_degan = 60,
	nasi_kucing = 100,
	mi = 160,
	pecel = 200,
	soto = 180,
	bakso = 200,
	sate = 220,
	ikan_bakar = 230,
} :: { [string]: number }

Tenaga.lari = { enabled = true, speed = 20, biaya = 1 } -- studs per second, and tenaga per second
Tenaga.jalan = 13 -- everybody's walk, also with `enabled = false` (Roblox's own is 16)

-- Ragun's proposals, not decided yet: each has its own switch.
Tenaga.simpan = true -- kept in the save; time away counts as standing still. Off: every visit starts full
Tenaga.sempurna = { enabled = true, score = 0.95, factor = 0.5 } -- a (nearly) perfect minigame costs half
Tenaga.resetMengisi = false -- does a character reset fill it up?
Tenaga.jedaMakan = 5 -- seconds between two meals; 0 is no wait
Tenaga.kendaraan = true -- sitting on a bike, becak or angkot counts as standing still

export type Isi = { isi: number, capek: boolean, saat: number }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function Tenaga.max(rank: any): number
	return Tenaga.maks[rank] or Tenaga.maks.gurem
end

-- Whatever a save says, a state the rules below can work with.
function Tenaga.repair(value: any, rank: any): Isi
	local max = Tenaga.max(rank)
	if type(value) ~= "table" or not finite(value.isi) then
		return { isi = max, capek = false, saat = 0 }
	end
	value.isi = math.clamp(value.isi, 0, max + Tenaga.surplus)
	-- at 0 always worn out, and never still worn out once fit
	value.capek = value.isi <= 0 or (value.capek == true and value.isi < Tenaga.bangkit)
	value.saat = if finite(value.saat) then value.saat else 0
	return value
end

local function settle(state: Isi)
	if state.isi <= 0 then
		state.isi, state.capek = 0, true
	elseif state.capek and state.isi >= Tenaga.bangkit then
		state.capek = false
	end
end

-- Takes `cost`; with less than that left the job is still done, and the player is worn out after it.
function Tenaga.spend(state: Isi, cost: number)
	state.isi = math.max(0, state.isi - math.max(0, cost))
	settle(state)
end

-- What one swing costs: `score` is the minigame's, nil for Auto.
function Tenaga.cost(action: string, score: number?): number
	local cost = Tenaga.biaya[action] or 0
	local perfect = Tenaga.sempurna
	return if perfect.enabled and score and score >= perfect.score then cost * perfect.factor else cost
end

-- `seconds` of rest at a place of Tenaga.pulih. A surplus is neither filled up nor taken away.
function Tenaga.rest(state: Isi, max: number, place: string, seconds: number)
	local full = Tenaga.pulih[place]
	if full and seconds > 0 and state.isi < max then
		state.isi = math.min(max, state.isi + max / full * seconds)
		settle(state)
	end
end

function Tenaga.eat(state: Isi, max: number, amount: number)
	state.isi = math.min(max + Tenaga.surplus, state.isi + math.max(0, amount))
	settle(state)
end

return Tenaga
