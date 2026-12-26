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
	-- The farm page and the bag, drawn by tools/icon_draw_farm.py (2026-12-25).
	ikan = { id = 77971552778692, slot = "ikan", fallback = "Ik", token = "kunyit" },
	slot = { id = 74341943283368, slot = "slot", fallback = "Sl", token = "daun" },
	tanah = { id = 128707720248018, slot = "tanah", fallback = "Ta", token = "padi" },
	lumbung = { id = 118041910249264, slot = "lumbung", fallback = "Lu", token = "bambu" },
	traktor = { id = 73975916852447, slot = "traktor", fallback = "Tr", token = "genteng" },
	sabit = { id = 72919349165344, slot = "sabit", fallback = "Sa", token = "tinta_lembut" },
	air = { id = 116418310390402, slot = "air", fallback = "Ai", token = "malam" },
	gerobak = { id = 72598856829662, slot = "gerobak", fallback = "Ge", token = "bambu" },
	dapur = { id = 138238754832087, slot = "dapur", fallback = "Da", token = "kunyit" },
	semprot = { id = 84935019589936, slot = "semprot", fallback = "Se", token = "daun" },
	motor = { id = 71331368416498, slot = "motor", fallback = "Mo", token = "genteng" },
	pikap = { id = 81507362268470, slot = "pikap", fallback = "Pi", token = "genteng" },
	mandor = { id = 107311527603090, slot = "mandor", fallback = "Ma", token = "bambu" },
	-- What lies in the bag: fish, prizes, clothes, the empty hand, drawn by tools/icon_draw_bag.py (2026-12-25).
	baju_batik = { id = 118092645540516, slot = "baju_batik", fallback = "Ba", token = "indigo" },
	baju_blangkon = { id = 92279123626897, slot = "baju_blangkon", fallback = "Bl", token = "indigo" },
	baju_caping = { id = 130924615211788, slot = "baju_caping", fallback = "Ca", token = "indigo" },
	baju_jas = { id = 130090486966728, slot = "baju_jas", fallback = "Ja", token = "indigo" },
	baju_kacamata = { id = 125614169316561, slot = "baju_kacamata", fallback = "Ka", token = "indigo" },
	baju_kaos = { id = 138513500549321, slot = "baju_kaos", fallback = "Ka", token = "indigo" },
	baju_mahkota = { id = 115900044415737, slot = "baju_mahkota", fallback = "Ma", token = "indigo" },
	baju_peci = { id = 134543966523864, slot = "baju_peci", fallback = "Pe", token = "indigo" },
	baju_proyek = { id = 94676454319989, slot = "baju_proyek", fallback = "Pr", token = "indigo" },
	baju_sarung = { id = 115345301891851, slot = "baju_sarung", fallback = "Sa", token = "indigo" },
	hadiah_ember = { id = 110847340739974, slot = "hadiah_ember", fallback = "Em", token = "kunyit" },
	hadiah_kipas = { id = 115557749950852, slot = "hadiah_kipas", fallback = "Ki", token = "kunyit" },
	hadiah_panci = { id = 99442829683422, slot = "hadiah_panci", fallback = "Pa", token = "kunyit" },
	hadiah_sepeda = { id = 123693149560967, slot = "hadiah_sepeda", fallback = "Se", token = "kunyit" },
	hadiah_setrika = { id = 73191352059978, slot = "hadiah_setrika", fallback = "Se", token = "kunyit" },
	ikan_arwana = { id = 113520416887525, slot = "ikan_arwana", fallback = "Ar", token = "malam" },
	ikan_belut = { id = 81710159067286, slot = "ikan_belut", fallback = "Be", token = "malam" },
	ikan_gurame = { id = 102232368582737, slot = "ikan_gurame", fallback = "Gu", token = "malam" },
	ikan_koi = { id = 127167316510270, slot = "ikan_koi", fallback = "Ko", token = "malam" },
	ikan_lele = { id = 79653126004415, slot = "ikan_lele", fallback = "Le", token = "malam" },
	ikan_mujair = { id = 131545752306338, slot = "ikan_mujair", fallback = "Mu", token = "malam" },
	ikan_nila = { id = 95480146437113, slot = "ikan_nila", fallback = "Ni", token = "malam" },
	ikan_patin = { id = 107023937624078, slot = "ikan_patin", fallback = "Pa", token = "malam" },
	tangan = { id = 140709605975782, slot = "tangan", fallback = "Ta", token = "bambu" },
}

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
