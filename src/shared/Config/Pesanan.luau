--!strict
-- Pesanan: the order board (D33). BEYOND MVP: switch it off with `enabled = false`; open orders stay in the save.
--
-- A customer wants so much of one crop, raw or processed, and pays more than the Pasar. Orders give a farm that runs by
-- itself a next thing to want: what to plant, what to cook, and what to keep out of the pickup.

local Pesanan = {}

Pesanan.enabled = true
Pesanan.rank = "petani"
Pesanan.slots = 3
Pesanan.lifeSeconds = 1200 -- one session; an order that runs out pays for what was sent
Pesanan.refillSeconds = 90 -- between an order leaving the board and the next one
Pesanan.bonus = 1.6 -- of the base price; the Pasar's own ceiling is 1.25
Pesanan.partial = 0.8 -- of the base price, for goods sent on an order that ran out
Pesanan.cookedChance = 0.4 -- only for a player with a kitchen
Pesanan.workSeconds = 300 -- an order asks for about this much growing time of half the farm
Pesanan.minCount = 4
Pesanan.maxCount = 150
Pesanan.namaBaik = 1

Pesanan.customers = { "warteg", "hajatan", "sekolah", "kantor_desa", "arisan", "kota" }

export type Order = {
	id: number,
	crop: string,
	count: number,
	sent: number,
	olahan: boolean,
	from: string,
	reward: number,
	endsAt: number,
}

return Pesanan
