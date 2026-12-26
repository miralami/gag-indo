--!strict
-- Visuals: the single source for palette, type, spacing, outline/shadow and icon slots.
-- ART.md §3 (palette), §8 (type, spacing), §7 (icons). Pure data so Lune tests can read it.
-- Colours are hex strings; UI code converts them with Color3.fromHex.

local Visuals = {}

-- ART.md §3. Keep this list in sync with the art bible; add new colours there first.
Visuals.palette = {
	kertas = "f3e9d2",
	tinta = "2b2118",
	tinta_lembut = "5b4a38",
	senja = "f6c97a",
	padi = "9bb25a",
	daun = "6f8a3f",
	genteng = "a8452f",
	merah = "a83226",
	bambu = "b98a5a",
	kunyit = "c99a2e",
	indigo = "3b4f6b",
	malam = "1f4e6b",
	ungu = "7652a8",
}

-- ART.md §7: shared rarity presentation tokens, keyed by tier id.
Visuals.rarity = {
	biasa = { token = "tinta_lembut", frame = "plain", effect = "none" },
	bagus = { token = "daun", frame = "leaf", effect = "sheen" },
	super = { token = "malam", frame = "double", effect = "sweep" },
	langka = { token = "ungu", frame = "ornate", effect = "pulse_sparkle" },
	sultan = { token = "kunyit", frame = "gold", effect = "falling_sparkle_sting" },
}

Visuals.tierOrder = { "biasa", "bagus", "super", "langka", "sultan" }

Visuals.cropStages = {
	bibit = { stem = 0.6, crown = 0.7 },
	tumbuh = { stem = 1.6, crown = 1.5 },
	siap = { stem = 3.4, crown = 2.4 },
}

Visuals.textures = {
	bambu = 0,
	genteng = 0,
	seng = 0,
	paving = 0,
	sawah = 0,
	kertas = 0,
	tanah = 0,
}

Visuals.materials = {
	bambu = { texture = 0, color = "bambu", fallback = "Wood" },
	genteng = { texture = 0, color = "genteng", fallback = "Slate" },
	seng = { texture = 0, color = "malam", fallback = "Metal" },
	paving = { texture = 0, color = "tinta_lembut", fallback = "Concrete" },
	sawah = { texture = 0, color = "padi", fallback = "Grass" },
	kertas = { texture = 0, color = "kertas", fallback = "Fabric" },
	tanah = { texture = 0, color = "bambu", fallback = "Ground" },
}

Visuals.artManifest = {
	textures = {
		bambu = "texture_bambu",
		genteng = "texture_genteng",
		seng = "texture_seng",
		paving = "texture_paving",
		sawah = "texture_sawah",
		kertas = "texture_kertas",
		tanah = "texture_tanah",
	},
	icons = {
		cropPrefix = "crop_",
		tools = { "tool_cangkul", "tool_babat" },
		tiers = { "tier_biasa", "tier_bagus", "tier_super", "tier_langka", "tier_sultan" },
		currency = "currency_rupiah",
	},
}

Visuals.artSlots = {
	"crop_padi",
	"crop_singkong",
	"crop_jagung",
	"crop_bawang",
	"crop_cabai",
	"crop_tembakau",
	"crop_kopi",
	"crop_tebu",
	"crop_kakao",
	"crop_cengkeh",
	"crop_durian",
	"crop_sawit",
	"tool_cangkul",
	"tool_babat",
	"tier_biasa",
	"tier_bagus",
	"tier_super",
	"tier_langka",
	"tier_sultan",
	"currency_rupiah",
	"ui_lock",
	"ui_phone",
	"ui_warning",
}

Visuals.motion = { duration = 0.22, overshoot = 1.06 }
Visuals.particles = { langka = 3, sultan = 8 }
Visuals.effects = { screenShake = false, toastPop = true, duration = 0.22 }

-- A usable Roblox asset id or nil. Guards 0, negatives, fractions, NaN and infinity so
-- config can ship placeholder ids without ever writing a bad rbxassetid:// into a property.
function Visuals.assetId(id: any): number?
	if type(id) ~= "number" or id % 1 ~= 0 or id <= 0 then
		return nil
	end
	return id
end

function Visuals.assetUrl(id: any): string?
	local valid = Visuals.assetId(id)
	return if valid then "rbxassetid://" .. valid else nil
end

function Visuals.applySurface(part: BasePart, slot: string, fallbackMaterial: Enum.Material)
	local textureUrl = Visuals.assetUrl(Visuals.textures[slot])
	local material = Visuals.materials[slot]
	if material then
		part.Color = Color3.fromHex(Visuals.palette[material.color])
	end
	part.Material = fallbackMaterial
	if not textureUrl then
		local existing = part:FindFirstChildOfClass("SurfaceAppearance")
		if existing then
			existing:Destroy()
		end
		return
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
	surface.ColorMap = textureUrl
	surface.Parent = part
end

-- ART.md §8: one type scale, one spacing scale.
Visuals.type = {
	display = 28,
	heading = 18,
	body = 13,
	small = 11,
}

Visuals.space = {
	xs = 4,
	sm = 8,
	md = 12,
	lg = 16,
	xl = 24,
	xxl = 32,
}

Visuals.radius = {
	card = 16,
	button = 10,
	chip = 8,
}

-- ART.md §4: 2 px ink contour, 4 px hard offset shadow, no blur.
Visuals.outline = 2
Visuals.shadow = 3 -- straight down, the same as Kit.button
-- ART.md §8: touch targets at least 44 px.
Visuals.touch = 44

-- UI kit for the redesign (DECISIONS D20, docs/v2/visual/UI_REDESIGN_PLAN.md). Two breakpoints:
-- compact (viewport under 500 px tall: every phone in landscape) and regular (the rest).
-- Sizes are pixels at UIScale 1. The older `type` scale above stays for screens not yet moved.
Visuals.kit = {
	compactMaxHeight = 500,
	type = {
		compact = { title = 22, section = 16, rowTitle = 15, body = 14, button = 15, caption = 12, hud = 18 },
		regular = { title = 30, section = 22, rowTitle = 18, body = 16, button = 18, caption = 14, hud = 24 },
	},
	size = {
		compact = {
			panelW = 660,
			panelH = 365,
			header = 48,
			rail = 76,
			railTab = 60,
			row = 56,
			rowGap = 8,
			sectionGap = 16,
			pad = 12,
			button = 44,
			buttonW = 92,
			icon = 40,
			sectionIcon = 20,
		},
		regular = {
			panelW = 940,
			panelH = 640,
			header = 64,
			rail = 200,
			railTab = 52,
			row = 72,
			rowGap = 12,
			sectionGap = 24,
			pad = 20,
			button = 52,
			buttonW = 120,
			icon = 52,
			sectionIcon = 28,
		},
	},
	-- What is on screen while one plays (shared/HudLayout). `pill` is the height of Roblox's own round buttons, beside which ours stand.
	hud = {
		pill = 44,
		gap = 8,
		edge = 8,
		stroke = 2,
		icon = 28,
		slot = { compact = 58, regular = 68 },
		goal = { compact = 236, regular = 300 },
		round = 58, -- run
	},
	radius = { panel = 16, card = 12, button = 10, chip = 999 },
	outline = 2,
	shadow = 3,
	-- Surfaces beyond the palette: the darker paper (wells, disabled fill) and the lighter one (rows).
	surface = { paper2 = "e9dcbd", paper3 = "fbf4e3" },
	-- One colour, one meaning (D-UI3), in the bold values for every tab (designer decision A,
	-- 2026-12-11): green = buy/primary, yellow = reward or money in, red = risky. `fill` and `text`
	-- name palette tokens, surface keys or `bold.colors` keys; there is no second colour per meaning.
	buttons = {
		primary = { fill = "buy", text = "ink" },
		reward = { fill = "take", text = "ink" },
		secondary = { fill = "cream", text = "ink" },
		risky = { fill = "risky", text = "ink" },
		disabled = { fill = "lockedWell", text = "lockedInk" },
		locked = { fill = "lockedWell", text = "lockedInk" },
	},
	-- Row status stripe on the left edge, in the same meaning colours.
	stripes = { claimable = "take", owned = "buy", risky = "risky" },
	-- "Pasar Pagi + bold" (designer pick 2026-12-11, mockups/toko_bold_v4.html): the panel chrome and
	-- the Toko sticker cards. Hex strings; the palette above is untouched.
	bold = {
		colors = {
			ink = "2b2118",
			cream = "fff6dc",
			coin = "f2b92c",
			coinHi = "ffd75e",
			coinDeep = "8a5a10",
			buy = "8fd13a",
			take = "ffd23f",
			risky = "ff4b3a",
			field = "7a9a45",
			wood = "b98a5a",
			ring = "ffffff",
			card = "ffffff",
			cardWarm = "fff6c9",
			lockedFill = "e8e0cc",
			lockedInk = "5f523f",
			lockedWell = "cfc5ab",
			caption = "5b4a38",
			alert = "b3341a",
			genteng = "a8452f",
			sus = "ff9a3c",
			susTrack = "5b4a38",
			-- v9.1 (designer pick 2026-12-12, mockups/menu_v9_1_toko.html)
			paper = "f1e3bd",
			cardBody = "fffaf0",
			plank = "b98a5a",
			plankLocked = "2c3e6b",
			lockedBody = "dde3f2",
			pickBody = "fff3d1",
			pickRing = "ffd23f",
			pickBorder = "c98a00",
			up = "ffb800",
			short = "a02a14",
			closed = "3e3229",
			infoInk = "3d2f20",
			bamboo = "d9b64c",
			bambooDeep = "8a6a22",
			batik = "a8452f",
			batikDeep = "7a2f1f",
			-- the inventory (UI/Tas): a dark wooden chest
			bagPanel = "3a2b1f",
			bagWell = "261b13",
			bagSlot = "57432f",
			bagLine = "7d6246",
			bagSoft = "cdb897",
		},
		cardStroke = 3,
		cardRing = 4,
		cardShadow = 7,
		cardRadius = 18,
		buttonStroke = 3,
		buttonShadow = 5,
		buttonRadius = 12,
		panelStroke = 4,
		panelShadow = 7,
		panelRadius = 22,
		railTile = 60,
	},
}

-- Picks the breakpoint for a viewport height.
function Visuals.kitMode(viewportHeight: number): string
	return if viewportHeight < Visuals.kit.compactMaxHeight then "compact" else "regular"
end

-- ART.md §8: candidates tested on a phone. Swap these two strings to re-skin all text.
Visuals.fonts = {
	display = "LuckiestGuy",
	body = "Nunito",
}

-- Icon slots. Every id stays 0 until the real image exists; `text` is the procedural
-- fallback drawn by UI/Icons.luau (ASCII only, no emoji). `token` names a palette colour.
Visuals.icons = {
	seed = { id = 0, text = "B", token = "daun" },
	lock = { id = 0, text = "L", token = "tinta_lembut" },
	cash = { id = 0, text = "Rp", token = "kunyit" },
	sus = { id = 0, text = "?", token = "merah" },
	reputation = { id = 0, text = "*", token = "malam" },
	phone = { id = 0, text = "HP", token = "malam" },
	cheat = { id = 0, text = "!", token = "genteng" },
	event = { id = 0, text = "!", token = "merah" },
	up = { id = 0, text = "^", token = "daun" },
	down = { id = 0, text = "v", token = "merah" },
	flat = { id = 0, text = "-", token = "tinta_lembut" },
	warning = { id = 0, text = "!", token = "kunyit" },
	rarity = { id = 0, text = "*", token = "kunyit" },
	done = { id = 0, text = "OK", token = "daun" },
	letter = { id = 0, text = "@", token = "bambu" },
	calendar = { id = 0, text = "7", token = "malam" },
	quest = { id = 0, text = "=", token = "daun" },
	debt = { id = 0, text = "Rp", token = "merah" },
	shame = { id = 0, text = "!", token = "merah" },
	warehouse = { id = 0, text = "GD", token = "bambu" },
	tools = { id = 0, text = "T", token = "indigo" },
	worker = { id = 0, text = "W", token = "bambu" },
	price = { id = 0, text = "Rp", token = "kunyit" },
	steal = { id = 0, text = "C", token = "genteng" },
	water = { id = 0, text = "S", token = "malam" },
	close = { id = 0, text = "X", token = "merah" },
	admin = { id = 0, text = "A", token = "indigo" },
	viral = { id = 0, text = "!", token = "merah" },
	user = { id = 0, text = "U", token = "indigo" },
	hat = { id = 0, text = "D", token = "kunyit" },
	garden = { id = 0, text = "K", token = "daun" },
	trophy = { id = 0, text = "1", token = "kunyit" },
	shop = { id = 0, text = "S", token = "daun" },
}

for _, name in Visuals.artSlots do
	if not Visuals.icons[name] then
		Visuals.icons[name] = { id = 0, text = "*", token = "kunyit" }
	end
end

function Visuals.icon(name: string)
	return Visuals.icons[name]
end

function Visuals.color(name: string): string?
	return Visuals.palette[name]
end

-- The column of phone tabs: how big a square tab is and how far apart, so that `count` of them (each with a 4 px shadow) always
-- fit `height`. First the gaps close, then the tabs shrink; under 44 px there is only room for the picture (`words` false).
-- A floor of 44 px pushed the first tab over the money and the last one out of the frame (BUG-044, BUG-063).
function Visuals.fitRail(height: number, count: number, gap: number, max: number): (number, number, boolean)
	local size = 0
	for pad = gap, 2, -1 do
		size = math.floor((height - pad * (count - 1)) / count) - 4
		if size >= Visuals.touch or pad == 2 then
			return math.clamp(size, 20, max), pad, size >= Visuals.touch
		end
	end
	return math.clamp(size, 20, max), 2, false
end

return Visuals
