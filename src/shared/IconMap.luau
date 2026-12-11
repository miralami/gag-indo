-- IconMap: central icon slot map for crops, currency, tiers, and phone apps.
-- IDs come from tools/icon_upload.py (icon v2 vector redraw, 2026-12-11; see docs/v2/visual/art/ASSET_MANIFEST.md).
-- A slot with id 0 falls back to its letters.

local IconMap = {}

-- Crop icons, keyed by crop id. slot = Visuals.icons key.
IconMap.crops = {
	padi = { id = 116487273070616, slot = "crop_padi", fallback = "Pd", token = "padi" },
	singkong = { id = 99620545086678, slot = "crop_singkong", fallback = "Sk", token = "bambu" },
	jagung = { id = 121704278561135, slot = "crop_jagung", fallback = "Jg", token = "kunyit" },
	bawang = { id = 106767340008751, slot = "crop_bawang", fallback = "Bw", token = "ungu" },
	cabai = { id = 73544958327918, slot = "crop_cabai", fallback = "Cb", token = "merah" },
	tembakau = { id = 80362900817715, slot = "crop_tembakau", fallback = "Tb", token = "bambu" },
	kopi = { id = 103838750148484, slot = "crop_kopi", fallback = "Kp", token = "tinta" },
	tebu = { id = 138845351916647, slot = "crop_tebu", fallback = "Tb", token = "daun" },
	kakao = { id = 75110150444966, slot = "crop_kakao", fallback = "Kk", token = "bambu" },
	cengkeh = { id = 109891788221560, slot = "crop_cengkeh", fallback = "Ck", token = "tinta_lembut" },
	durian = { id = 106098700428125, slot = "crop_durian", fallback = "Dr", token = "daun" },
	sawit = { id = 139650570881713, slot = "crop_sawit", fallback = "Sw", token = "genteng" },
}

-- Currency icons.
IconMap.currency = {
	cash = { id = 97136045671279, slot = "cash", fallback = "Rp", token = "kunyit" },
	rupiah = { id = 99987406495766, slot = "currency_rupiah", fallback = "Rp", token = "kunyit" },
}

-- Tier icons, keyed by tier id.
IconMap.tiers = {
	biasa = { id = 116302750936561, slot = "tier_biasa", fallback = "B", token = "tinta_lembut" },
	bagus = { id = 77995605794292, slot = "tier_bagus", fallback = "+", token = "daun" },
	super = { id = 95248866366766, slot = "tier_super", fallback = "S", token = "malam" },
	langka = { id = 113718983505141, slot = "tier_langka", fallback = "L", token = "ungu" },
	sultan = { id = 128052199559735, slot = "tier_sultan", fallback = "$", token = "kunyit" },
}

-- Phone app icons, keyed by app id as used in src/client/UI/Phone.luau.
IconMap.phoneApps = {
	phone = { id = 80564128768574, slot = "phone", fallback = "HP", token = "malam" },
	kebun = { id = 82292478792250, slot = "garden", fallback = "K", token = "daun" },
	pinjol = { id = 105865667522499, slot = "debt", fallback = "Rp", token = "genteng" },
	tugas = { id = 124548414768572, slot = "quest", fallback = "=", token = "kunyit" },
	cheat = { id = 136059846113474, slot = "cheat", fallback = "!", token = "merah" },
	dekor = { id = 86651381358643, slot = "hat", fallback = "D", token = "indigo" },
	shop = { id = 128382874129863, slot = "shop", fallback = "S", token = "padi" },
	board = { id = 114637556772499, slot = "trophy", fallback = "1", token = "kunyit" },
}

-- HUD chip and phone tab icons that had no AI reference: drawn as SVG by tools/icon_draw.py
-- (docs/v2/visual/art/icons/drawn_v1), uploaded 2026-12-11. Keyed by Visuals.icons slot.
IconMap.hud = {
	sack = { id = 70834864112642, slot = "sack", fallback = "K", token = "bambu" },
	sus = { id = 125896731760638, slot = "sus", fallback = "?", token = "merah" },
	reputation = { id = 101119861675104, slot = "reputation", fallback = "*", token = "malam" },
	report = { id = 102621247658041, slot = "report", fallback = "!", token = "malam" },
	-- Section-header icons in the phone pages and the seed shop (UI blind review U9, 2026-12-11).
	tools = { id = 89290912069750, slot = "tools", fallback = "T", token = "indigo" },
	steal = { id = 113015835377872, slot = "steal", fallback = "C", token = "genteng" },
	warning = { id = 127067149935488, slot = "warning", fallback = "!", token = "kunyit" },
	evidence = { id = 117907448606336, slot = "evidence", fallback = "?", token = "malam" },
	calendar = { id = 80050641256802, slot = "calendar", fallback = "7", token = "malam" },
	seed = { id = 112380466203661, slot = "seed", fallback = "B", token = "daun" },
	lock = { id = 96330166788979, slot = "lock", fallback = "L", token = "tinta_lembut" },
	settings = { id = 73532064293349, slot = "settings", fallback = "*", token = "tinta_lembut" },
	clock = { id = 77327399428578, slot = "clock", fallback = "J", token = "tinta_lembut" },
	-- Same picture as another slot: the storehouse is the sack, the farm hand the caping, prices cash.
	warehouse = { id = 70834864112642, slot = "warehouse", fallback = "GD", token = "bambu" },
	worker = { id = 86651381358643, slot = "worker", fallback = "W", token = "bambu" },
	price = { id = 97136045671279, slot = "price", fallback = "Rp", token = "kunyit" },
}

-- LookDev candidate icon IDs (WORK_QUEUE round 2 item 4). Agent-made CANDIDATES awaiting a
-- designer yes/no; see docs/v2/visual/CANDIDATES.md and docs/v2/visual/art/ASSET_MANIFEST.md.
-- These are applied to Visuals.icons ONLY while the Studio-only "icons" LookDev candidate is on.
-- The entry.id values above stay 0, so the shipping game keeps the letter/palette fallbacks.
IconMap.candidateIds = {
	crop_padi = 114251482326552,
	crop_singkong = 125071570354841,
	crop_jagung = 77336087458478,
	crop_bawang = 104903641478136,
	crop_cabai = 84310027204694,
	crop_tembakau = 80640549300472,
	crop_kopi = 87432090737677,
	crop_tebu = 126828358791382,
	crop_kakao = 105395581171156,
	crop_cengkeh = 101021953955568,
	crop_durian = 94589075400460,
	crop_sawit = 127561041299274,
	tier_biasa = 89039660400929,
	tier_bagus = 81110221353868,
	tier_super = 111608597881986,
	tier_langka = 121577229795943,
	tier_sultan = 124401414397944,
	currency_rupiah = 76189327817658,
	cash = 84649047415515,
	phone = 135874869613602,
	garden = 124397872915480,
	debt = 83485200694555,
	quest = 86819230917965,
	cheat = 135587262954164,
	hat = 109619793807014,
	shop = 133120999661934,
	trophy = 130034112081024,
}

local useCandidates = false

-- Applier entry point for the "icons" LookDev candidate. Never enabled outside Studio: the
-- LookDev gate enforces that. `on=false` restores every touched slot to id 0 (letter fallback).
-- The id the game ships for a slot (0 when the slot has no uploaded art).
function IconMap.shippedId(slot: string): number
	for _, family in { IconMap.crops, IconMap.currency, IconMap.tiers, IconMap.phoneApps, IconMap.hud } do
		for _, entry in family do
			if entry.slot == slot then
				return entry.id or 0
			end
		end
	end
	return 0
end

function IconMap.applyCandidates(visuals: any, on: boolean)
	useCandidates = on == true
	if type(visuals) ~= "table" or type(visuals.icons) ~= "table" then
		return
	end
	for slot, id in IconMap.candidateIds do
		local icon = visuals.icons[slot]
		if icon and type(icon) == "table" then
			-- Off restores the shipped icon (v1 upload), not a blank: a slot without art stays 0.
			icon.id = if useCandidates then id else IconMap.shippedId(slot)
		end
	end
end

function IconMap.usingCandidates(): boolean
	return useCandidates
end

local function syncEntry(icons: { [string]: any }, slot: string, entry: { [string]: any })
	local icon = icons[slot]
	if not icon then
		icon = { id = 0, text = entry.fallback or "*", token = entry.token or "tinta_lembut" }
		icons[slot] = icon
	end
	if entry.id and entry.id > 0 then
		icon.id = entry.id
	end
	if icon.text == nil or icon.text == "*" then
		icon.text = entry.fallback or icon.text or "?"
	end
	if icon.token == nil then
		icon.token = entry.token or "tinta_lembut"
	end
end

-- Apply this map onto Visuals.icons so UI/Icons.luau resolves slots consistently.
function IconMap.apply(visuals: any)
	local icons = visuals.icons
	if type(icons) ~= "table" then
		return
	end
	for _, entry in IconMap.crops do
		syncEntry(icons, entry.slot, entry)
	end
	for _, entry in IconMap.currency do
		syncEntry(icons, entry.slot, entry)
	end
	for _, entry in IconMap.tiers do
		syncEntry(icons, entry.slot, entry)
	end
	for _, entry in IconMap.phoneApps do
		syncEntry(icons, entry.slot, entry)
	end
	for _, entry in IconMap.hud do
		syncEntry(icons, entry.slot, entry)
	end
end

function IconMap.cropSlot(cropId: string): string
	local entry = IconMap.crops[cropId]
	return if entry then entry.slot else ("crop_" .. cropId)
end

function IconMap.phoneAppSlot(appId: string): string
	local entry = IconMap.phoneApps[appId]
	return if entry then entry.slot else appId
end

function IconMap.tierSlot(tierId: string): string
	local entry = IconMap.tiers[tierId]
	return if entry then entry.slot else ("tier_" .. tierId)
end

function IconMap.currencySlot(name: string): string
	local entry = IconMap.currency[name]
	return if entry then entry.slot else name
end

return IconMap
