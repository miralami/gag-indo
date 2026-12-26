--!strict
-- Isi: the pictures and the words of the loading screen. They live here and not in Shared/Strings, because this screen
-- stands before Shared has arrived. Pictures are photographs of the game itself (owner, 2026-12-26), IDs in ASSET_MANIFEST.md.

local Isi = {}

-- the truck lettering (owner's pick, 2026-12-26); the buffalo is 121212019801823 (1024 / 752), the face 131464615866985 (1024 / 960)
Isi.LOGO = 137380179360502 -- 0: the name is written out
Isi.LOGO_RATIO = 1024 / 539
Isi.PHOTOS = {
	98724195723330, -- the angkot on the road by the farms, late afternoon
	72695821925846, -- the market from the lobby's gate
	124067342031023, -- the lobby at night
} :: { number }

Isi.NAME = "JURAGAN DESA"

Isi.WORDS = {
	id = {
		desa = "Membangunkan ayam jago...",
		gambar = "Mengecat papan warung...",
		simpanan = "Mencari buku kas kamu...",
		siap = "Menyiapkan cangkul...",
		done = "Selamat datang, Juragan!",
		skip = "Ketuk untuk masuk",
		tip = "Tips: %s",
	},
	en = {
		desa = "Waking up the rooster...",
		gambar = "Painting the warung sign...",
		simpanan = "Looking for your cash book...",
		siap = "Getting the hoe ready...",
		done = "Welcome, boss!",
		skip = "Tap to enter",
		tip = "Tip: %s",
	},
} :: { [string]: { [string]: string } }

Isi.TIPS = {
	{
		id = "Panen: tahan tanamannya, lepas pas tulisan CABUT muncul.",
		en = "To harvest, hold the plant and let go when PULL appears.",
	},
	{ id = "Ada yang jemur gabah? Berdoa saja tidak hujan.", en = "Drying rice in the yard? Pray it does not rain." },
	{
		id = "Pak RT ramah. Tarifnya naik kalau sering ditanya.",
		en = "Pak RT is friendly. His price goes up if you ask often.",
	},
	{
		id = "Amplop tidak selalu diterima. Kadang cuma dibaca.",
		en = "An envelope is not always accepted. Sometimes it is only read.",
	},
	{ id = "Tanaman langka kelihatan sebelum matang.", en = "Rare plants show themselves before they are ripe." },
	{ id = "Naik angkot gratis. Turunnya bayar.", en = "Getting on the angkot is free. Getting off is not." },
	{ id = "BayarLater gampang masuknya.", en = "BayarLater is easy to get into." },
} :: { { id: string, en: string } }

function Isi.lang(localeId: string): string
	return if string.sub(string.lower(localeId), 1, 2) == "id" then "id" else "en"
end

return Isi
