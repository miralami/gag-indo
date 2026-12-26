--!strict
-- Clothes (GDD §9.3), bought with cash. One thing can be worn in each slot of the body at a time; the bag (client UI/Tas) shows
-- the slots round the player's character, and shared/Pakaian dresses the body.

export type Cosmetic = {
	price: number,
	slot: string, -- "kepala" | "muka" | "badan" | "pinggang"
	template: number?, -- shirt or trousers picture (tools/clothes_draw.py); the rest is built from parts
}

local Cosmetics = {}

Cosmetics.slots = { "kepala", "muka", "badan", "pinggang" }

Cosmetics.order = {
	"caping",
	"peci",
	"blangkon",
	"proyek",
	"mahkota",
	"kacamata",
	"kaos",
	"batik",
	"jas",
	"sarung",
}

Cosmetics.list = {
	caping = { price = 250, slot = "kepala" },
	peci = { price = 750, slot = "kepala" },
	blangkon = { price = 3500, slot = "kepala" },
	proyek = { price = 8000, slot = "kepala" },
	mahkota = { price = 500000, slot = "kepala" },
	kacamata = { price = 4000, slot = "muka" },
	kaos = { price = 600, slot = "badan", template = 82656445693867 },
	batik = { price = 1200, slot = "badan", template = 124485231213641 },
	jas = { price = 75000, slot = "badan", template = 88094037707188 },
	sarung = { price = 900, slot = "pinggang", template = 87435965163259 },
} :: { [string]: Cosmetic }

-- The uniform of Hansip Bejo: not for sale.
Cosmetics.hansip = { badan = 94957360194558, pinggang = 91687205258986 }

function Cosmetics.icon(itemId: string): string
	return "baju_" .. itemId
end

-- D43 (owner, 2026-12-26): a player keeps their own Roblox character. What they put on counts as worn either way; the clothes
-- are only drawn on the body of a player who chose the look of the game.
Cosmetics.LOOK_OWN = "asli"
Cosmetics.LOOK_GAME = "desa"

function Cosmetics.look(value: any): string
	return if value == Cosmetics.LOOK_GAME then Cosmetics.LOOK_GAME else Cosmetics.LOOK_OWN
end

-- What is drawn on the body.
function Cosmetics.shown(equipped: any, look: any): { [string]: string }
	return Cosmetics.worn(if Cosmetics.look(look) == Cosmetics.LOOK_GAME then equipped else nil)
end

-- What is worn, as a clean table: one known thing per slot, "" for nothing.
function Cosmetics.worn(equipped: any): { [string]: string }
	local out = {}
	for _, slot in Cosmetics.slots do
		local itemId = if type(equipped) == "table" then equipped[slot] else nil
		local item = if type(itemId) == "string" then Cosmetics.list[itemId] else nil
		out[slot] = if item and item.slot == slot then itemId else ""
	end
	return out
end

return Cosmetics
