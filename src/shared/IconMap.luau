-- IconMap: central icon slot map for crops, currency, tiers, and phone apps.
-- IDs come from tools/icon_upload.py (icon v1, 2026-12-11; see docs/v2/visual/art/ASSET_MANIFEST.md).
-- A slot with id 0 falls back to its letters.

local IconMap = {}

-- Crop icons, keyed by crop id. slot = Visuals.icons key.
IconMap.crops = {
	padi = { id = 122279186815988, slot = "crop_padi", fallback = "Pd", token = "padi" },
	singkong = { id = 116006629130104, slot = "crop_singkong", fallback = "Sk", token = "bambu" },
	jagung = { id = 111958812982044, slot = "crop_jagung", fallback = "Jg", token = "kunyit" },
	bawang = { id = 115217963545765, slot = "crop_bawang", fallback = "Bw", token = "ungu" },
	cabai = { id = 94215179747614, slot = "crop_cabai", fallback = "Cb", token = "merah" },
	tembakau = { id = 103980858235483, slot = "crop_tembakau", fallback = "Tb", token = "bambu" },
	kopi = { id = 122684692094419, slot = "crop_kopi", fallback = "Kp", token = "tinta" },
	tebu = { id = 121986002419268, slot = "crop_tebu", fallback = "Tb", token = "daun" },
	kakao = { id = 86358558916323, slot = "crop_kakao", fallback = "Kk", token = "bambu" },
	cengkeh = { id = 77083833844123, slot = "crop_cengkeh", fallback = "Ck", token = "tinta_lembut" },
	durian = { id = 128689097071599, slot = "crop_durian", fallback = "Dr", token = "daun" },
	sawit = { id = 88447051763712, slot = "crop_sawit", fallback = "Sw", token = "genteng" },
}

-- Currency icons.
IconMap.currency = {
	cash = { id = 75223021210752, slot = "cash", fallback = "Rp", token = "kunyit" },
	rupiah = { id = 107649700535508, slot = "currency_rupiah", fallback = "Rp", token = "kunyit" },
}

-- Tier icons, keyed by tier id.
IconMap.tiers = {
	biasa = { id = 138986710056461, slot = "tier_biasa", fallback = "B", token = "tinta_lembut" },
	bagus = { id = 121282732206765, slot = "tier_bagus", fallback = "+", token = "daun" },
	super = { id = 137475333665105, slot = "tier_super", fallback = "S", token = "malam" },
	langka = { id = 115403128037986, slot = "tier_langka", fallback = "L", token = "ungu" },
	sultan = { id = 112108273069553, slot = "tier_sultan", fallback = "$", token = "kunyit" },
}

-- Phone app icons, keyed by app id as used in src/client/UI/Phone.luau.
IconMap.phoneApps = {
	phone = { id = 85944681812423, slot = "phone", fallback = "HP", token = "malam" },
	kebun = { id = 86180649336655, slot = "garden", fallback = "K", token = "daun" },
	pinjol = { id = 119201756638118, slot = "debt", fallback = "Rp", token = "genteng" },
	tugas = { id = 80177498445133, slot = "quest", fallback = "=", token = "kunyit" },
	cheat = { id = 110811072708263, slot = "cheat", fallback = "!", token = "merah" },
	dekor = { id = 129599410140212, slot = "hat", fallback = "D", token = "indigo" },
	shop = { id = 78920735682328, slot = "shop", fallback = "S", token = "padi" },
	board = { id = 128201646185852, slot = "trophy", fallback = "1", token = "kunyit" },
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
	for _, family in { IconMap.crops, IconMap.currency, IconMap.tiers, IconMap.phoneApps } do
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
