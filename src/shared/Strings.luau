--!strict
-- All player-facing text (Indonesian first, English second).
-- Server sends string KEYS to clients; the client picks the language.
-- Params starting with "@" are looked up as keys too (e.g. "@crop_padi").

local S: { [string]: { id: string, en: string } } = {
	-- crops
	crop_padi = { id = "Padi", en = "Rice" },
	crop_singkong = { id = "Singkong", en = "Cassava" },
	crop_jagung = { id = "Jagung", en = "Corn" },
	crop_bawang = { id = "Bawang Merah", en = "Shallot" },
	crop_cabai = { id = "Cabai", en = "Chili" },
	crop_tembakau = { id = "Tembakau", en = "Tobacco" },
	crop_kopi = { id = "Kopi", en = "Coffee" },
	crop_tebu = { id = "Tebu", en = "Sugarcane" },
	crop_kakao = { id = "Kakao", en = "Cocoa" },
	crop_cengkeh = { id = "Cengkeh", en = "Clove" },
	crop_durian = { id = "Durian", en = "Durian" },
	crop_sawit = { id = "Sawit", en = "Oil Palm" },

	-- crop families (Config/Crops, Config/Almanak)
	almanak_page_palawija = { id = "Palawija", en = "Palawija" },
	almanak_page_kebun = { id = "Kebun", en = "Orchard" },
	almanak_page_perkebunan = { id = "Perkebunan", en = "Plantation" },

	-- ranks
	rank_gurem = { id = "Petani Gurem", en = "Smallholder" },
	rank_petani = { id = "Petani", en = "Farmer" },
	rank_juragan = { id = "Juragan", en = "Juragan" },
	rank_tuanTanah = { id = "Tuan Tanah", en = "Landlord" },
	rank_sultan = { id = "Sultan Desa", en = "Village Sultan" },

	-- rarity tiers (Config/Tiers)
	tier_biasa = { id = "Biasa", en = "Common" },
	tier_bagus = { id = "Bagus", en = "Good" },
	tier_super = { id = "Super", en = "Super" },
	tier_langka = { id = "Langka", en = "Rare" },
	tier_sultan = { id = "Sultan", en = "Sultan" },

	-- produce traits (Config/Traits)
	trait_oplosan = { id = "Oplosan", en = "Cut" },
	trait_basah = { id = "Basah", en = "Rain-soaked" },
	trait_kering = { id = "Kering", en = "Drought-dry" },
	trait_organik = { id = "Organik", en = "Organic" },
	trait_bersertifikat = { id = "Bersertifikat", en = "Certified" },

	-- seasons (Config/Seasons)
	season_hujan = { id = "Musim Hujan", en = "Rainy season" },
	season_kemarau = { id = "Musim Kemarau", en = "Dry season" },
	season_pancaroba = { id = "Pancaroba", en = "Changing season" },

	-- day-cycle phases (shared/World/DayCycle)
	phase_dini_hari = { id = "Dini hari", en = "Late night" },
	phase_subuh = { id = "Subuh", en = "Dawn" },
	phase_pagi = { id = "Pagi", en = "Morning" },
	phase_dhuha = { id = "Dhuha", en = "Mid-morning" },
	phase_siang_bolong = { id = "Siang bolong", en = "High noon" },
	phase_sore = { id = "Sore", en = "Late afternoon" },
	phase_maghrib = { id = "Maghrib", en = "Sunset" },
	phase_malam = { id = "Malam", en = "Night" },
	setting_adzan = { id = "Suara adzan", en = "Adhan" },

	-- admin panel (internal tool)
	admin_title = { id = "Admin — Juragan Desa", en = "Admin — Juragan Desa" },
	admin_season = { id = "Musim", en = "Season" },
	admin_anomaly = { id = "Anomali", en = "Anomaly" },
	admin_inspect = { id = "Periksa", en = "Inspect" },
	admin_grant = { id = "Beri", en = "Grant" },
	admin_skip = { id = "Lompat waktu tanaman (punyamu)", en = "Skip time for your plants" },
	admin_skip_minutes = { id = "+%s mnt", en = "+%s min" },
	admin_skip_ready = { id = "Siap panen", en = "All ripe" },
	admin_close = { id = "Tutup", en = "Close" },
	admin_idle = { id = "Belum ada aksi.", en = "No actions yet." },
	admin_offline = { id = "Pemain tidak online.", en = "Player is not online." },
	admin_failed = { id = "Gagal: %s", en = "Failed: %s" },
	admin_ready = { id = "Siap.", en = "Ready." },
	admin_auto = { id = "Auto", en = "Auto" },
	admin_cabai = { id = "Harga Cabai", en = "Chili prices" },
	admin_perf = { id = "Uji performa (lokal)", en = "Perf switches (local)" },
	admin_perf_tier = { id = "Tingkat visual: %s", en = "Fidelity tier: %s" },
	admin_perf_highlights = { id = "Highlight", en = "Highlights" },
	admin_perf_shadows = { id = "Bayangan", en = "Shadows" },
	admin_perf_bloom = { id = "Bloom", en = "Bloom" },
	admin_perf_decoration = { id = "Dekorasi terrain", en = "Terrain decoration" },
	admin_perf_particles = { id = "Partikel", en = "Particles" },
	admin_perf_on = { id = "Nyala", en = "On" },
	admin_perf_off = { id = "Mati", en = "Off" },

	-- cheats
	cheat_oplosan = { id = "Pupuk Oplosan", en = "Dodgy Fertilizer" },
	cheat_gelap = { id = "Tengkulak Gelap", en = "Black Market" },
	cheat_curi_air = { id = "Curi Air", en = "Water Theft" },

	-- cosmetics
	cosmetic_caping = { id = "Caping", en = "Straw Hat" },
	cosmetic_peci = { id = "Peci Hitam", en = "Black Peci" },
	cosmetic_batik = { id = "Batik", en = "Batik Shirt" },
	cosmetic_blangkon = { id = "Blangkon", en = "Blangkon" },
	cosmetic_proyek = { id = "Helm Proyek", en = "Hard Hat" },
	cosmetic_mahkota = { id = "Mahkota Sultan", en = "Sultan's Crown" },
	cosmetic_kacamata = { id = "Kacamata Hitam", en = "Sunglasses" },
	cosmetic_kaos = { id = "Kaos Kampanye", en = "Campaign T-Shirt" },
	cosmetic_jas = { id = "Jas Pejabat", en = "Official's Suit" },
	cosmetic_sarung = { id = "Sarung", en = "Sarong" },
	cosmetic_note_caping = {
		id = "Petani asli memakainya tiap hari. Pejabat, lima tahun sekali.",
		en = "Farmers wear it every day. Officials, every five years.",
	},
	cosmetic_note_peci = { id = "Langsung kelihatan amanah.", en = "You look trustworthy at once." },
	cosmetic_note_blangkon = { id = "Pas untuk memberi wejangan gratis.", en = "Made for giving free advice." },
	cosmetic_note_proyek = {
		id = "Proyeknya mangkrak, helmnya masih baru.",
		en = "The project stalled. The hat is still new.",
	},
	cosmetic_note_mahkota = { id = "Berat. Pajaknya juga.", en = "It is heavy. So is the tax." },
	cosmetic_note_kacamata = { id = "Biar tidak silau lihat tetangga.", en = "So the neighbours don't dazzle you." },
	cosmetic_note_kaos = {
		id = "Bahannya tipis, janjinya tebal.",
		en = "Thin cloth, thick promises.",
	},
	cosmetic_note_batik = { id = "Untuk hari Jumat dan kondangan.", en = "For Fridays and weddings." },
	cosmetic_note_jas = {
		id = "Tidak cocok buat mencangkul. Memang itu maksudnya.",
		en = "No good for digging. That is the point.",
	},
	cosmetic_note_sarung = { id = "Selimut, tas, dan baju sekaligus.", en = "Blanket, bag and clothes in one." },

	-- HUD
	hud_slot_count = { id = "x%s", en = "x%s" },
	hud_seed_count = { id = "%s x%s", en = "%s x%s" },
	hud_tip_cash = {
		id = "Uangmu. Dipakai untuk bibit, alat, dan sewa buruh.",
		en = "Your money. Spend it on seeds, tools and farm hands.",
	},
	hud_tip_sus = {
		id = "Sus: kecurigaan polisi. Di 80, kamu bisa dirazia.",
		en = "Sus: police suspicion. At 80 you can be raided.",
	},
	hud_tip_namabaik = {
		id = "Nama Baik: reputasimu di desa. Naik kalau membantu tetangga.",
		en = "Nama Baik: your standing in the village. It rises when you help neighbours.",
	},
	hud_phone = { id = "HP", en = "Phone" },
	n_shop_restocked = { id = "Toko Bibit di-restock!", en = "The Seed Shop has been restocked!" },

	-- leaderboard (client/UI/Leaderboard)
	lb_title = { id = "Papan Desa", en = "Village Board" },
	lb_tab_richest = { id = "Terkaya", en = "Richest" },
	lb_tab_sultan = { id = "Sultan", en = "Sultan" },
	lb_tab_raids = { id = "Dirazia", en = "Raided" },
	lb_empty = { id = "Belum ada data.", en = "No scores yet." },
	lb_anonymous = { id = "Warga #%s", en = "Villager #%s" },
	lb_value_richest = { id = "Rp %s", en = "Rp %s" },
	lb_value_sultan = { id = "%s panen", en = "%s harvests" },
	lb_value_raids = { id = "%s kali", en = "%s times" },

	-- tools (Config/Tools)
	tool_cangkul = { id = "Cangkul", en = "Hoe" },
	tool_gembor = { id = "Penyiram", en = "Watering can" },
	tool_karung = { id = "Karung", en = "Sack" },
	tool_traktor = { id = "Traktor", en = "Tractor" },
	tool_tier_bambu = { id = "Bambu", en = "Bamboo" },
	tool_tier_baja = { id = "Baja", en = "Steel" },
	tool_tier_gembor = { id = "Gembor", en = "Watering can" },
	tool_tier_sprinkler = { id = "Sprinkler", en = "Sprinkler" },
	tool_tier_besar = { id = "Karung Besar", en = "Big sack" },
	tool_tier_gerobak = { id = "Gerobak", en = "Cart" },
	tool_tier_traktor = { id = "Traktor Tangan", en = "Hand tractor" },

	-- tutorial (Config/Onboarding)
	tutorial_plant = { id = "Tanam bibit padi di petakmu", en = "Plant a rice seed in your plot" },
	tutorial_harvest = {
		id = "Tunggu tumbuh, tahan, lepas pas CABUT!!!",
		en = "Wait for it to grow, hold, let go at PULL!!!",
	},
	tutorial_sell = { id = "Bawa hasil panen ke Pasar", en = "Bring your harvest to the Market" },
	tutorial_buy = {
		id = "Buka HP → Toko Bibit, beli bibit baru",
		en = "Open your Phone → Seed Shop and buy seeds",
	},
	tutorial_card_title = { id = "Panduan Juragan", en = "Village Guide" },

	-- prompts
	prompt_tile = { id = "Slot tanam", en = "Planting spot" },
	prompt_plant = { id = "Tanam %s", en = "Plant %s" },
	prompt_cabut = { id = "Tahan, lepas pas CABUT!!!", en = "Hold, let go at PULL!!!" },
	cabut_now = { id = "CABUT!!!", en = "PULL!!!" }, -- over the plant, the moment to let go
	prompt_harvest = { id = "Panen", en = "Harvest" },
	prompt_capek = { id = "Capek, istirahat dulu", en = "Worn out, rest first" },
	prompt_syukuran = { id = "Syukuran jadi %s (Rp %s)", en = "Rank feast: %s (Rp %s)" },
	prompt_growing = { id = "Sedang tumbuh…", en = "Growing…" },
	prompt_buy_tile = { id = "Beli slot (Rp %s)", en = "Buy spot (Rp %s)" },
	prompt_pasar = { id = "Pasar", en = "Market" },
	prompt_sell = { id = "Jual hasil panen", en = "Sell harvest" },
	prompt_gelap = { id = "Tengkulak Gelap", en = "Black Market" },
	prompt_sell_gelap = { id = "Jual (harga gelap)", en = "Sell (black market)" },
	prompt_pakrt = { id = "Pak RT", en = "Pak RT" },
	prompt_bribe = { id = "Kasih uang rokok (Rp %s)", en = "Cigarette money (Rp %s)" },
	phone_bribe_title = { id = "Uang Rokok Pak RT", en = "Pak RT's Cigarette Money" },
	prompt_polisi = { id = "Pos Polisi", en = "Police Post" },
	prompt_lapor = { id = "Lapor bukti", en = "Turn in evidence" },
	prompt_warung = { id = "Warung", en = "Warung" },
	prompt_warung_chat = { id = "Nongkrong", en = "Hang out" },
	prompt_motor = { id = "Motor", en = "Motorbike" },
	prompt_motor_ride = { id = "Naik", en = "Ride" },
	n_motor_ride = { id = "Gas! Lompat buat turun.", en = "Go! Jump to get off." },
	prompt_becak = { id = "Becak", en = "Becak" },
	prompt_becak_sit = { id = "Duduk", en = "Sit" },
	prompt_kursi = { id = "Kursi", en = "Seat" },
	prompt_lesehan = { id = "Lesehan", en = "Floor seat" },
	prompt_ojek = { id = "Ojek desa", en = "Village ojek" },
	prompt_ojek_go = { id = "Ke lahanku", en = "To my land" },
	prompt_kentongan = { id = "Kentongan", en = "Kentongan" },
	prompt_kentongan_hit = { id = "Pukul", en = "Hit" },
	n_duduk = { id = "Santai dulu. Lompat buat berdiri.", en = "Take it easy. Jump to stand up." },
	-- drying floor (Config/Jemuran), beyond MVP
	trait_jemuran = { id = "Kering jemur", en = "Sun-dried" },
	prompt_jemuran = { id = "Jemuran", en = "Drying floor" },
	prompt_jemuran_empty = { id = "Jemur hasil panen", en = "Dry your harvest" },
	prompt_jemuran_drying = { id = "Dijemur %s%%", en = "Drying %s%%" },
	prompt_jemuran_dry = { id = "Angkat, sudah kering", en = "Pick up, it is dry" },
	n_jemuran_unlocked = {
		id = "Lantai jemur di halamanmu sudah boleh dipakai. Hasil kering lebih mahal, asal jangan kehujanan.",
		en = "The drying floor in your yard is open. Dry goods sell for more, rain permitting.",
	},
	n_jemuran_laid = { id = "%s hasil dijemur. Doakan tidak hujan.", en = "%s items in the sun. Pray for no rain." },
	n_jemuran_laid_no_sun = {
		id = "%s hasil dijemur. Mataharinya belum ada.",
		en = "%s items laid out. The sun is not here yet.",
	},
	n_jemuran_laid_rain = {
		id = "%s hasil dijemur di tengah hujan. Berani juga kamu.",
		en = "%s items laid out in the rain. Bold choice.",
	},
	n_jemuran_nothing = { id = "Tidak ada hasil yang bisa dijemur.", en = "Nothing in your sack to dry." },
	n_jemuran_wait = { id = "Sabar, belum kering.", en = "Patience, it is not dry yet." },
	n_jemuran_dry = { id = "Jemuran kering! Angkat sebelum hujan.", en = "It is dry! Pick it up before it rains." },
	n_jemuran_dry_taken = { id = "%s hasil kering masuk karung.", en = "%s dry items in your sack." },
	n_jemuran_wet_taken = { id = "%s hasil diangkat, belum kering.", en = "%s items picked up, not dry yet." },
	prompt_lahan = { id = "Tanah dijual", en = "Land for sale" },
	prompt_lahan_buy = { id = "Beli tanah (Rp %s)", en = "Buy land (Rp %s)" },
	sign_lahan = { id = "TANAH DIJUAL", en = "LAND FOR SALE" },
	n_lahan_bought = {
		id = "Tanah jadi milikmu! %s slot baru di belakang, siap ditanami.",
		en = "The land is yours! %s new spots at the back, ready to plant.",
	},
	n_lahan_other = {
		id = "Ini tanah orang. Sertifikatnya juga entah punya siapa.",
		en = "Not your land. Nobody knows who holds the deed either.",
	},
	n_jemuran_other = { id = "Ini jemuran orang.", en = "This is someone else's drying floor." },
	n_becak_sit = { id = "Duduk manis! Lompat buat turun.", en = "Sit tight! Jump to get off." },
	n_becak_ride = { id = "Kring kring! Lompat buat turun.", en = "Ring ring! Jump to get off." },

	-- Harga Cabai Meroket (Events/CabaiEvent)
	event_cabai_start = {
		id = "HARGA CABAI MEROKET! Cabai laku x%s selama 5 menit.",
		en = "CHILI PRICES SOAR! Chili sells at x%s for 5 minutes.",
	},
	event_cabai_end = { id = "Harga cabai kembali normal.", en = "Chili prices are back to normal." },

	-- warung flavor (World/WarungService)
	warung_rumor_1 = {
		id = "Kata orang, tengkulak gelap itu bayar pakai uang kotak sabun.",
		en = "They say the black market pays in soap-box money.",
	},
	warung_rumor_2 = {
		id = "Kabar sore: panen Pak RT katanya nggak pernah kena hama. Kok bisa, ya?",
		en = "Evening news: Pak RT's harvest never gets pests. How, though?",
	},
	warung_rumor_3 = {
		id = "Anak muda sekarang panen pakai aplikasi. Zaman memang beda.",
		en = "Kids these days harvest with an app. Different times.",
	},
	warung_rumor_4 = {
		id = "Kabar burung: ada yang jual hasil panen lewat jalan belakang.",
		en = "Rumor has it someone sells their harvest out the back.",
	},
	warung_vip = {
		id = "Kursi VIP: kopi tubruk + dangdut. Hidup Juragan!",
		en = "VIP seat: strong coffee and dangdut. Long live the Juragan!",
	},

	-- tile labels
	tile_ready = { id = "Siap panen!", en = "Ready!" },
	tile_ready_short = { id = "Siap!", en = "Ready!" },
	tile_ready_many = { id = "Siap! x%s", en = "Ready! x%s" },
	tile_hot = { id = "Laris %s", en = "Hot %s" },

	-- notifications
	n_planted = { id = "%s ditanam!", en = "%s planted!" },
	n_harvested = { id = "Panen %s! Bawa ke Pasar.", en = "Harvested %s! Take it to the market." },
	n_fate_langka = {
		id = "%s Langka tumbuh di lahanmu! Panen sendiri, jangan sampai rusak.",
		en = "A Rare %s is growing on your land! Harvest it yourself.",
	},
	n_fate_sultan = {
		id = "Lahan %s bersinar: ada %s Sultan!",
		en = "%s's land is glowing: a Sultan %s!",
	},
	n_tier_up = { id = "%s: %s jadi %s!", en = "%s: from %s to %s!" },
	n_rarity_reveal = { id = "%s %s! Langka banget, Juragan!", en = "%s %s! What a find, boss!" },
	n_almanak_new = { id = "Almanak: %s %s baru!", en = "Almanak: new %s %s!" },
	n_almanak_page = { id = "Halaman Almanak %s selesai! Hadiah: %s.", en = "Almanak page %s complete! Reward: %s." },
	n_sold = { id = "Laku! +Rp %s", en = "Sold! +Rp %s" },
	n_sold_gelap = { id = "Laku gelap! +Rp %s (+Sus)", en = "Sold black market! +Rp %s (+Sus)" },
	n_nothing_to_sell = { id = "Karungmu kosong.", en = "Your sack is empty." },
	n_hot_pasar = {
		id = "Hasil oplosan nggak berani dibeli Pasar. Coba tengkulak.",
		en = "The market won't touch oplosan produce. Try the black market.",
	},
	n_not_enough_cash = { id = "Uangmu kurang, Pak.", en = "Not enough cash." },
	n_no_seed = { id = "Bibit %s habis. Beli di Toko Bibit.", en = "Out of %s seeds. Buy more in the Seed Shop." },
	n_rank_locked = { id = "Butuh pangkat %s.", en = "Needs rank %s." },
	n_bought_seeds = { id = "Beli %s bibit %s.", en = "Bought %s %s seeds." },
	n_shop_not_stocked = { id = "%s tidak dijual hari ini.", en = "%s isn't in the shop today." },
	n_shop_stock = { id = "Stok %s tinggal %s.", en = "Only %s %s left in stock." },
	n_shop_sold_out = { id = "Stok %s habis. Tunggu restock.", en = "%s is sold out. Wait for the restock." },
	n_tile_bought = { id = "Slot baru dibeli!", en = "New spot bought!" },
	n_seed_floor = { id = "Tetangga kasih bibit padi.", en = "A neighbour gave you a padi seed." },
	n_sack_full = {
		id = "Karung penuh. Jual atau simpan ke gudang dulu.",
		en = "Your sack is full. Sell or store the harvest first.",
	},
	n_gudang_full = { id = "Gudang penuh.", en = "The storehouse is full." },
	n_gudang_nothing = { id = "Tidak ada hasil bersih untuk disimpan.", en = "No clean produce to store." },
	n_gudang_empty = { id = "Gudang kosong.", en = "The storehouse is empty." },
	n_gudang_deposit = { id = "%s hasil masuk gudang.", en = "%s items stored." },
	n_gudang_withdraw = { id = "%s hasil diambil dari gudang.", en = "%s items taken out." },
	n_tool_bought = { id = "%s dibeli: %s.", en = "Bought %s: %s." },
	n_tool_maxed = { id = "%s sudah maksimal.", en = "%s is already maxed." },
	n_worker_hired = {
		id = "Buruh tani bekerja %s menit. Upah Rp %s + Rp %s/hasil.",
		en = "Farm hand hired for %s minutes. Fee Rp %s + Rp %s/item.",
	},
	n_worker_busy = { id = "Buruhmu masih bekerja.", en = "Your farm hand is still working." },
	n_worker_harvested = {
		id = "Buruh memanen %s hasil. Upah Rp %s.",
		en = "Farm hand harvested %s items. Wage Rp %s.",
	},
	n_worker_unpaid = { id = "Uangmu habis. Buruh pulang.", en = "Out of cash. The farm hand went home." },
	n_worker_hired_auto = {
		id = "Auto-Panen aktif: buruh bekerja tanpa upah.",
		en = "Auto-Harvest active: the farm hand works without a wage.",
	},
	n_crop_banjir = { id = "Banjir! Tanaman palawija %s terendam air.", en = "Flood! Palawija crop %s was drowned." },
	n_crop_hama = {
		id = "Hama menyerang tanaman %s di musim pancaroba!",
		en = "Pests attacked crop %s during transition season!",
	},
	n_crop_gagal = {
		id = "Gagal panen akibat kekeringan El Nino pada %s!",
		en = "Crop failure due to El Nino drought on %s!",
	},
	n_tutorial_step = { id = "Langkah selesai: %s", en = "Step complete: %s" },
	n_tutorial_finished = {
		id = "Panen perdana selesai! Selamat jadi Juragan Desa.",
		en = "First harvest complete! Welcome to the village, boss.",
	},
	n_syukuran = {
		id = "Kamu sudah pantas jadi %s. Temui Pak RT buat syukuran, Rp %s.",
		en = "You are ready to be %s. See Pak RT (the neighbourhood head) and pay for the feast, Rp %s.",
	},
	n_syukuran_none = { id = "Belum ada yang perlu disyukuri.", en = "Nothing to celebrate yet." },
	goal_syukuran = { id = "Temui Pak RT: syukuran jadi %s, Rp %s", en = "See Pak RT: feast to become %s, Rp %s" },
	n_capek = { id = "Capek, makan atau istirahat dulu", en = "Worn out: eat or rest first" },
	tenaga_bar = { id = "Tenaga %s/%s", en = "Energy %s/%s" },
	tenaga_lari = { id = "LARI", en = "RUN" },
	n_makan_jeda = {
		id = "Kunyah dulu, Pak. Yang tadi belum turun.",
		en = "Chew first. The last one is still on its way down.",
	},
	n_rank_up = { id = "Naik pangkat: %s!", en = "Rank up: %s!" },
	n_still_growing = { id = "Belum siap, sabar ya.", en = "Not ready yet." },
	-- the film for a new player (Config/Pembukaan)
	buka_skip = { id = "Lewati", en = "Skip" },
	buka_next = { id = "Ketuk untuk lanjut", en = "Tap to go on" },
	buka_stiker = { id = "BAYAR DULU, CURHAT KEMUDIAN", en = "PAY FIRST, SHARE YOUR FEELINGS LATER" },
	buka_who_sopir = { id = "Bang Udin, sopir", en = "Bang Udin, driver" },
	buka_who_ibu = { id = "Bu Yanti", en = "Bu Yanti" },
	buka_who_bapak = { id = "Pak Slamet", en = "Pak Slamet" },
	buka_who_kamu = { id = "Kamu", en = "You" },
	buka_who_polisi = { id = "Polisi", en = "Police officer" },
	buka_who_rt = { id = "Pak RT", en = "Pak RT, head of the lane" },
	buka_who_pinjol = { id = "BayarLater", en = "BayarLater" },
	buka_jalan = {
		id = "Desa Sukasogok, setengah tujuh pagi. Harga gabah turun. Harga gosip naik.",
		en = "Desa Sukasogok, half past six. The price of rice is down. The price of gossip is up.",
	},
	buka_pasar = {
		id = "Semua orang di pasar ini pernah bilang: tahun depan kaya.",
		en = "Everybody in this market has said it once: next year I will be rich.",
	},
	buka_polsek = {
		id = "Beberapa memang jadi kaya. Mereka sedang dimintai keterangan.",
		en = "Some of them did get rich. They are helping the police with a few questions.",
	},
	buka_proyek = {
		id = "Pembangunan di sini tidak pernah berhenti. Sulit berhenti kalau belum mulai.",
		en = "Building never stops here. It is hard to stop something that has not started.",
	},
	buka_kiri = {
		id = "Kebun, Kebun! Yang turun Kebun siap-siap!",
		en = "Farms, next stop Farms! Get ready if you are getting off!",
	},
	buka_baru = {
		id = "Orang baru, ya? Kelihatan. Mukanya belum capek.",
		en = "New here? I can tell. Your face is not tired yet.",
	},
	buka_warisan = {
		id = "Ini lho yang dapat warisan kebun Mbah Karyo.",
		en = "This is the one who inherited old Mbah Karyo's farm.",
	},
	buka_utang = { id = "Warisan? Setahu saya itu utang.", en = "Inherited? I heard it was a debt." },
	buka_paket = { id = "Ssst. Itu satu paket.", en = "Shh. They come as a set." },
	buka_diam = { id = "...", en = "..." },
	buka_resep = {
		id = "Jangan didengar. Tanam padi, jual di pasar, beli bibit lagi. Ulangi sampai jadi juragan.",
		en = "Do not listen. Plant rice, sell it at the market, buy more seeds. Repeat until you are a juragan.",
	},
	buka_polisi = { id = "Atau sampai kenal semua polisi.", en = "Or until you know every policeman by name." },
	buka_puasa = {
		id = "Kalau mereka nawarin kamu, bilang lagi puasa.",
		en = "If they ever make you an offer, say you are fasting.",
	},
	buka_bunga = {
		id = "Saya sudah bilang. Bunganya tidak ikut puasa.",
		en = "I did say so. The interest does not fast.",
	},
	buka_sampai = {
		id = "Kiri! Sudah sampai. Naiknya gratis, turunnya... ya sudah, anak baru gratis.",
		en = "Here we are! Getting on is free, getting off is... all right, free for the new one.",
	},
	buka_titip = {
		id = "Kalau panen, ingat tetangga! Kami ingat kamu, kok. Semuanya.",
		en = "Think of your neighbours at harvest! We will remember you. All of us.",
	},
	buka_omong = {
		id = "Diam saja anaknya. Bagus. Yang banyak omong di sini jadi kepala dusun.",
		en = "Not a word. Good. Here the ones who talk a lot end up as hamlet chief.",
	},
	buka_terpilih = {
		id = "Selamat, Kak Slamet! Kakak terpilih menerima pinjaman!",
		en = "Congratulations, Slamet! You have been chosen for a loan!",
	},
	buka_tiaphari = { id = "Saya terpilih tiap hari.", en = "I get chosen every day." },
	buka_operasi = { id = "Selamat pagi. Operasi ketertiban.", en = "Good morning. Operation Public Order." },
	buka_kopi = { id = "Siap, Pak. Ini ada titipan buat kopi.", en = "Yes, sir. Somebody left this for your coffee." },
	buka_gelas = { id = "Kopi saya dua gelas.", en = "I drink two cups." },
	buka_tambah = { id = "Gelasnya saya tambah, Pak.", en = "Let me add a cup, sir." },
	buka_tertib = { id = "Silakan jalan. Tertib sekali.", en = "Drive on. Very orderly." },
	buka_amplop = {
		id = "Tadi itu namanya amplop. Kadang diterima, kadang malah jadi perkara.",
		en = "That was called an envelope. Sometimes they take it, sometimes it takes you to court.",
	},
	buka_rt = {
		id = "Warga baru! Saya Pak RT. Ada uang kebersihan, seikhlasnya.",
		en = "A new neighbour! I am Pak RT. There is a cleaning fee. Give what your heart allows.",
	},
	buka_daftar = { id = "Seikhlasnya itu ada daftarnya.", en = "There is a price list for what your heart allows." },
	buka_catat = {
		id = "Ya sudah. Saya catat dulu, bayarnya nanti kalau sudah kaya.",
		en = "All right. I will write it down, you can pay when you are rich.",
	},
	buka_kebun = {
		id = "Delapan lubang tanam, delapan bibit padi, dan satu cita-cita yang agak berlebihan.",
		en = "Eight planting spots, eight rice seeds, and one slightly unreasonable dream.",
	},
	n_welcome = { id = "Selamat datang di Desa Sukasogok!", en = "Welcome to Desa Sukasogok!" },
	n_too_far = { id = "Kamu terlalu jauh.", en = "You're too far away." },
	n_busy = { id = "Tunggu sebentar ya.", en = "Hold on a moment." },

	-- cheats
	n_oplosan_ok = {
		id = "Pupuk oplosan! Panen lebih cepat, tapi jadi barang panas.",
		en = "Dodgy fertilizer! Faster harvest, but the crop is hot now.",
	},
	n_oplosan_fail = { id = "Nggak bisa dioplos sekarang.", en = "Can't fertilize that right now." },
	n_steal_ok = { id = "Air tetangga dialirkan! (+%s Sus)", en = "Neighbor's water diverted! (+%s Sus)" },
	n_steal_fail = { id = "Nggak ada air yang bisa dicuri di situ.", en = "There's no water to steal there." },
	n_steal_cooldown = {
		id = "Tetangga itu sudah waspada. Tunggu dulu.",
		en = "That neighbor is watching now. Wait a bit.",
	},
	n_not_neighbor = { id = "Itu bukan tetangga sebelahmu.", en = "That's not your neighbor." },

	-- law
	n_sus_up = { id = "Sus +%s", en = "Sus +%s" },
	n_gossip = {
		id = "Pak RT: “Kok cepet banget panennya ya…”",
		en = "Pak RT: “How is the harvest so fast…”",
	},
	n_letter = {
		id = "Surat Panggilan! Pak RT mau ngobrol. (Sus %s)",
		en = "Summons letter! Pak RT wants a word. (Sus %s)",
	},
	n_confiscated = { id = "%s hasil oplosan disita!", en = "%s hot crops confiscated!" },
	n_raid_fine = { id = "Denda dibayar: Rp %s.", en = "Fine paid: Rp %s." },
	n_raid_amplop_ok = {
		id = "Amplop diterima. “Ya sudahlah, Pak RT baik.”",
		en = "Envelope accepted. “Fine, Pak RT is a nice guy.”",
	},
	n_raid_amplop_fail = {
		id = "“Amplop kurang tebal, Pak!” Denda x1,5: Rp %s",
		en = "“The envelope's too thin!” Fine x1.5: Rp %s",
	},
	n_raid_jail = { id = "Tidak bisa bayar. Pos Ronda %s detik.", en = "Can't pay. Guard post for %s seconds." },
	n_raid_over = { id = "Razia selesai. Sus turun ke %s.", en = "Raid over. Sus dropped to %s." },
	n_viral = {
		id = "VIRAL! Kamu dirazia. Amplop nggak bakal membantu.",
		en = "VIRAL! You're being raided. Bribes won't help.",
	},
	n_viral_case = { id = "Kasusmu viral, amplop tidak bisa.", en = "Your case is viral, no envelope can help." },

	-- bribe
	n_bribe_ok = { id = "Uang rokok diterima. Sus -%s. (Rp %s)", en = "Cigarette money accepted. Sus -%s. (Rp %s)" },
	n_bribe_cooldown = { id = "Pak RT lagi di belakang. Coba lagi nanti.", en = "Pak RT is busy. Try again later." },

	-- evidence / reports
	n_recorded = { id = "Bukti direkam. Antar ke Pos Polisi.", en = "Evidence recorded. Take it to the Police Post." },
	n_report_ok = { id = "Laporan diterima! +Rp %s, +%s Nama Baik.", en = "Report accepted! +Rp %s, +%s Reputation." },
	n_report_no_cash = {
		id = "Laporan diterima. Pelakunya sudah tidak punya uang.",
		en = "Report accepted. The cheater has no cash left.",
	},
	n_report_cooldown = { id = "Lapor terlalu sering, tunggu sebentar.", en = "Reporting too often, wait a moment." },
	n_report_near = { id = "Lapor harus di Pos Polisi.", en = "Reports must be made at the Police Post." },
	n_token_expired = { id = "Bukti kedaluwarsa.", en = "Evidence expired." },
	n_token_gone = { id = "Bukti nggak valid.", en = "Invalid evidence." },
	n_got_token = { id = "Bukti tersimpan di HP!", en = "Evidence saved in your phone!" },

	-- items
	n_item_used = { id = "%s dipakai.", en = "%s used." },
	n_item_none = { id = "Kamu tidak punya %s.", en = "You don't have %s." },
	n_item_cooldown = { id = "%s masih cooldown.", en = "%s is still on cooldown." },
	n_item_blocked = { id = "%s tidak bisa dipakai sekarang.", en = "%s can't be used right now." },
	item_amplopPremium = { id = "Amplop Premium", en = "Premium Envelope" },
	item_jaminanKilat = { id = "Jaminan Kilat", en = "Express Bail" },
	item_karungBibit = { id = "Karung Bibit", en = "Seed Sack" },
	item_restockToko = { id = "Restock Toko", en = "Shop Restock" },
	item_rupiahKecil = { id = "Paket Rupiah Kecil", en = "Small Rupiah Pack" },
	item_rupiahSedang = { id = "Paket Rupiah Sedang", en = "Medium Rupiah Pack" },
	item_rupiahBesar = { id = "Paket Rupiah Besar", en = "Large Rupiah Pack" },
	pass_gudangBesar = { id = "Gudang Besar", en = "Big Storehouse" },
	pass_autoPanen = { id = "Auto-Panen", en = "Auto-Harvest" },
	pass_ordal = { id = "Ordal", en = "Ordal" },
	pass_extraPlot = { id = "Extra Plot", en = "Extra Plot" },
	pass_vipWarung = { id = "VIP Warung", en = "VIP Warung" },
	n_purchase = { id = "%s diterima. Makasih, Juragan!", en = "%s received. Thanks, boss!" },

	-- jail
	jail_title = { id = "POS RONDA", en = "GUARD POST" },
	jail_time = { id = "Keluar dalam %s detik", en = "Out in %s seconds" },
	jail_out = { id = "Bebas! Jangan diulang ya.", en = "Free! Don't do it again." },

	-- phone
	phone_title = { id = "HP Juragan", en = "Juragan Phone" },
	phone_tab_phone = { id = "Lapor", en = "Report" },
	phone_tab_kebun = { id = "Kebun", en = "Farm" },
	phone_tab_tugas = { id = "Tugas", en = "Quests" },
	phone_tab_cheat = { id = "Curang", en = "Cheat" },
	phone_tab_dekor = { id = "Baju", en = "Clothes" },
	phone_pinjol_title = { id = "Dana Kilat Desa", en = "Village Fast Cash" },
	phone_pinjol_owed = { id = "Hutang Aktif: Rp %s", en = "Current Debt: Rp %s" },
	phone_pinjol_clear = { id = "Lunas / Tidak ada pinjaman", en = "Debt-free / No active loan" },
	phone_tugas_login = { id = "Absen Harian (Hari %s/7)", en = "Daily Login (Day %s/7)" },
	phone_tugas_claim_login = { id = "Klaim Hadiah Harian", en = "Claim Daily Reward" },
	phone_tugas_claimed = { id = "Sudah Diklaim", en = "Claimed" },
	phone_tugas_daily = { id = "Tugas Hari Ini", en = "Today's Tasks" },
	phone_tugas_claim = { id = "Klaim", en = "Claim" },
	phone_tugas_progress = { id = "%s/%s", en = "%s/%s" },
	task_harvest_any = { id = "Panen 10 tanaman apa saja", en = "Harvest 10 crops of any kind" },
	task_plant_padi = { id = "Tanam 5 bibit padi", en = "Plant 5 rice seeds" },
	task_sell_pasar = { id = "Jual 8 hasil panen ke Pasar", en = "Sell 8 crops at the Market" },
	task_water_crops = { id = "Siram tanaman 3 kali", en = "Water crops 3 times" },
	task_store_gudang = { id = "Simpan 5 hasil panen ke Gudang", en = "Store 5 crops in Storehouse" },
	n_debt_already_active = { id = "Masih ada pinjaman yang belum lunas!", en = "You already have an active loan!" },
	n_debt_limit_exceeded = { id = "Melebihi limit pinjaman (maks Rp %s)!", en = "Exceeds loan limit (max Rp %s)!" },
	n_debt_borrowed = {
		id = "Pinjaman cair: Rp %s (Biaya Rp %s, Total Rp %s)",
		en = "Loan approved: Rp %s (Fee Rp %s, Total Rp %s)",
	},
	n_debt_repaid = { id = "Bayar hutang Rp %s. Sisa hutang: Rp %s", en = "Repaid Rp %s. Remaining debt: Rp %s" },
	n_debt_cleared = { id = "Pinjaman LUNAS! Bebas hutang BayarLater.", en = "Loan CLEARED! You are debt-free." },
	n_debt_seized = {
		id = "Debt collector menyita hasil panen dari gudang senilai Rp %s! Sisa: Rp %s",
		en = "Debt collector seized Rp %s of crops from storehouse! Remaining: Rp %s",
	},
	n_debt_overdue_warning = {
		id = "PERINGATAN: Pinjamanmu jatuh tempo! Segera lunasi.",
		en = "WARNING: Your loan is overdue! Repay immediately.",
	},
	n_debt_shamed = {
		id = "Debt collector menyebarkan datamu ke seluruh desa! Nama Baik -%s.",
		en = "Debt collector shamed you across the village! Reputation -%s.",
	},
	n_debt_raid = { id = "Tidak bisa pinjam saat razia!", en = "You can't borrow during a raid!" },
	n_debt_spam = {
		id = "Pinjol: utangmu lewat jatuh tempo. Bayar sekarang!",
		en = "BayarLater: your loan is overdue. Pay now!",
	},
	n_debt_shamed_public = {
		id = "%s menunggak pinjol! Jangan ditiru.",
		en = "%s is dodging a BayarLater loan! Don't copy.",
	},
	n_debt_collector = { id = "Kolektor menunggu di petakmu.", en = "A debt collector is waiting at your plot." },
	debt_collector_tag = { id = "Kolektor", en = "Collector" },
	n_login_already_claimed = {
		id = "Hadiah harian sudah diambil hari ini.",
		en = "Daily reward already claimed today.",
	},
	n_login_reward_cash = { id = "Hadiah absen: +Rp %s!", en = "Login reward: +Rp %s!" },
	n_login_reward_seeds = { id = "Hadiah absen: +%s bibit %s!", en = "Login reward: +%s %s seeds!" },
	n_login_reward_item = { id = "Hadiah absen: +%s %s!", en = "Login reward: +%s %s!" },
	n_task_completed = { id = "Tugas selesai! Buka HP untuk klaim hadiah.", en = "Task finished! Open phone to claim." },
	n_task_claimed = { id = "Hadiah tugas: +Rp %s, +%s Nama Baik!", en = "Task reward: +Rp %s, +%s Reputation!" },
	phone_inventory = { id = "Isi Tas", en = "Inventory" },
	phone_alat = { id = "Alat", en = "Tools" },
	phone_buruh = { id = "Buruh Tani", en = "Farm hand" },
	phone_buruh_active = { id = "Bekerja sampai %s", en = "Working until %s" },
	phone_tool_max = { id = "Sudah maksimal", en = "Maxed" },
	phone_harga = { id = "Harga Pasar", en = "Market prices" },
	phone_lapor = { id = "Lapor", en = "Report" },
	phone_use = { id = "Pakai", en = "Use" },
	phone_record = { id = "Rekam", en = "Record" },
	phone_cheat_title = { id = "Akal-akalan", en = "Shortcuts" },
	phone_steal_short = { id = "Curi", en = "Steal" },
	phone_water_short = { id = "Siram", en = "Water" },
	phone_no_neighbors = { id = "Belum ada tetangga online.", en = "No neighbors online yet." },
	phone_no_growing = { id = "Tidak ada tanaman yang sedang tumbuh.", en = "No crops growing right now." },
	phone_cosmetic_equip = { id = "Pakai", en = "Equip" },
	phone_cosmetic_unequip = { id = "Lepas", en = "Remove" },
	tas_look_game = { id = "Tampilkan baju", en = "Show clothes" },
	tas_look_own = { id = "Karakter asliku", en = "My own look" },
	phone_owned = { id = "Dimiliki", en = "Owned" },

	-- redesigned phone panel (DECISIONS D20)
	kit_tab_toko = { id = "Toko", en = "Shop" },
	kit_sub_bibit = { id = "Bibit", en = "Seeds" },
	kit_sell_about = { id = "jual ±%s", en = "sells ±%s" },
	kit_rank_badge = { id = "Pangkat %s", en = "Rank %s" },
	kit_rank_note = { id = "naik pangkat untuk membuka", en = "rank up to unlock" },
	kit_closed_caps = { id = "TUTUP", en = "CLOSED" },
	kit_not_today = { id = "Tidak dijual hari ini", en = "Not sold today" },
	kit_soldout_badge = { id = "Habis", en = "Sold out" },
	kit_restock_caps = { id = "BUKA %s", en = "BACK %s" },
	kit_short_badge = { id = "kurang Rp %s", en = "short Rp %s" },
	kit_pick_badge = { id = "Pilihan Bu Warung", en = "Bu Warung's pick" },
	kit_pick_up = { id = "Pilihan · +%s%%", en = "Pick · +%s%%" },
	kit_warung_pick = { id = "Modal %s: ambil %s dulu.", en = "With %s, start with %s." },
	kit_warung_save = { id = "%s kurang Rp %s, tabung dulu.", en = "%s needs Rp %s more, save up first." },
	kit_clock = { id = "Pukul %s", en = "Time %s" },
	kit_locked_caps = { id = "KUNCI", en = "LOCKED" },
	kit_bu_warung = { id = "Bu Warung", en = "Bu Warung" },
	kit_warung_idle = {
		id = "Bibit segar tiap pagi, Juragan. Stok baru %s lagi.",
		en = "Fresh seeds every morning, Juragan. New stock in %s.",
	},
	kit_tab_uang = { id = "Uang", en = "Money" },
	kit_settings_lang = { id = "Bahasa: Indonesia", en = "Language: English" },
	kit_buy = { id = "Beli", en = "Buy" },
	kit_hire = { id = "Sewa", en = "Hire" },
	kit_borrow = { id = "Pinjam", en = "Borrow" },
	kit_repay = { id = "Lunasi", en = "Repay" },
	kit_open = { id = "Buka", en = "Open" },
	kit_bribe = { id = "Kasih", en = "Give" },
	kit_cheat = { id = "Oplos", en = "Spike" },
	kit_need_cash = { id = "Kurang Rp %s", en = "Need Rp %s more" },
	kit_need_rank = { id = "Butuh pangkat %s", en = "Needs rank %s" },
	kit_none_owned = { id = "Kamu belum punya", en = "You have none" },
	kit_trend_normal = { id = "Normal", en = "Normal" },
	kit_trend_up = { id = "+%s%%", en = "+%s%%" },
	kit_trend_down = { id = "-%s%%", en = "-%s%%" },
	kit_price_sub_normal = { id = "Harga biasa hari ini", en = "Normal price today" },
	kit_price_sub_up = { id = "Lagi mahal, bagus untuk jual", en = "High today, good time to sell" },
	kit_price_sub_down = { id = "Lagi murah, tahan dulu", en = "Low today, better to wait" },
	buruh_panen = { id = "Buruh Panen", en = "Harvester" },
	buruh_tanam = { id = "Buruh Tanam", en = "Planter" },
	buruh_angkut = { id = "Buruh Angkut", en = "Carrier" },
	kit_worker_panen = { id = "Memanen ke gudang selama 5 menit", en = "Harvests to the barn for 5 min" },
	kit_worker_tanam = { id = "Menanam bibitmu selama 5 menit", en = "Plants your seeds for 5 min" },
	kit_worker_angkut = { id = "Mengosongkan karung ke gudang", en = "Empties your sack into the barn" },
	kit_tool_plant = { id = "%s: kualitas tanam +%s%%", en = "%s: +%s%% planting quality" },
	kit_tool_grow = { id = "%s: tumbuh %s%% lebih cepat", en = "%s: grows %s%% faster" },
	kit_tool_sack = { id = "%s: karung +%s", en = "%s: sack +%s" },
	kit_tool_row = { id = "%s: tanam satu baris sekaligus", en = "%s: plants a whole row" },
	kit_worn = { id = "Sedang dipakai", en = "Wearing" },
	kit_loan_terms = {
		id = "Bayar Rp %s dalam %s menit, bunga %s%%/jam",
		en = "Pay back Rp %s in %s min, %s%% interest an hour",
	},
	kit_loan_active = { id = "Hutang Rp %s, jatuh tempo %s", en = "Owe Rp %s, due in %s" },
	kit_loan_small = { id = "Pinjaman kecil", en = "Small loan" },
	kit_loan_big = { id = "Pinjaman besar", en = "Big loan" },
	kit_loan_limit = { id = "Batas pinjaman Rp %s", en = "Borrow limit Rp %s" },
	kit_loan_limit_sub = { id = "Naik kalau Nama Baik dan pangkatmu naik", en = "Rises with your Nama Baik and rank" },
	kit_login_sub = { id = "Hari %s dari 7, hadiah makin besar", en = "Day %s of 7, rewards grow" },
	kit_login_come_back = { id = "Kembali besok", en = "Come back tomorrow" },
	kit_board_sub = { id = "Terkaya, Sultan, Dirazia", en = "Richest, Sultan, Raided" },
	kit_sus_title = { id = "Sus %s dari 100", en = "Sus %s of 100" },
	kit_sus_raid = { id = "Razia %s", en = "Raid %s" },
	kit_sus_sub = { id = "Sampai %s, polisi datang razia", en = "At %s the police raid you" },
	kit_risk = { id = "Sus +%s", en = "Sus +%s" },
	kit_oplosan_sub = { id = "Panen lebih cepat, tapi bisa direkam", en = "Faster harvest, but it can be recorded" },
	kit_steal_sub = { id = "Siram: +Nama Baik. Curi: Sus +%s", en = "Water: +Nama Baik. Steal: Sus +%s" },
	kit_bribe_sub = { id = "Turunkan Sus lewat Pak RT", en = "Lower your Sus through Pak RT" },
	kit_item_amplop_sub = { id = "Tutup mulut saksi", en = "Hush a witness" },
	kit_item_jaminan_sub = { id = "Keluar sel lebih cepat", en = "Out of jail faster" },
	kit_evidence_empty = { id = "Belum ada bukti", en = "No evidence yet" },
	kit_evidence_empty_sub = {
		id = "Rekam tetangga yang curang untuk dilaporkan",
		en = "Record a neighbour cheating to report them",
	},
	kit_no_growing_sub = { id = "Tanam bibit dulu di lahanmu", en = "Plant seeds on your plot first" },
	kit_no_neighbors_sub = {
		id = "Muncul saat tetangga lahanmu online",
		en = "Shows up when the plot owners next to you are online",
	},
	kit_evidence_sub = { id = "Lapor sebelum %s menit habis", en = "Report within %s min" },
	n_cosmetic_bought = { id = "%s dibeli!", en = "%s bought!" },
	n_cosmetic_equipped = { id = "%s dipakai.", en = "%s equipped." },
	n_cosmetic_equipped_own = {
		id = "%s dipakai. Yang terlihat tetap karaktermu sendiri; ubah di Tas.",
		en = "%s equipped. You still look like your own character; change it in the Bag.",
	},
	n_water_ok = { id = "Tanaman %s disiram. +%s Nama Baik.", en = "Watered %s's crops. +%s Reputation." },
	phone_help = {
		id = "Tips: curang itu cepat, tapi tetangga bisa ngerekam.",
		en = "Tip: cheating is fast, but neighbors can record you.",
	},

	-- minigames
	mg_mencangkul_title = { id = "MENCANGKUL", en = "HOEING" },
	mg_mencangkul_hint = { id = "Tap saat jarum di zona hijau", en = "Tap when the needle is in the green zone" },
	mg_babat_title = { id = "BABAT", en = "CUTTING" },
	mg_babat_hint = { id = "Tahan, lepas di zona hijau", en = "Hold, release in the green zone" },
	mg_taps = { id = "%s / %s", en = "%s / %s" },
	mg_auto = { id = "Auto", en = "Auto" },
	mg_score = { id = "Kualitas: %s", en = "Quality: %s" },
	mg_plant = { id = "Tanam %s", en = "Plant %s" },
	mg_harvest = { id = "Panen %s", en = "Harvest %s" },

	-- raid overlay
	raid_breaking = { id = "BREAKING NEWS", en = "BREAKING NEWS" },
	raid_title = { id = "OPERASI SAPU BERSIH", en = "OPERATION CLEAN SWEEP" },
	raid_live = { id = "LIVE", en = "LIVE" },
	raid_spectate_title = { id = "Rumah tetangga digerebek polisi", en = "Police raid a neighbour's house" },
	raid_spectate_subtitle = { id = "Kali ini bukan kamu.", en = "Not you, this time." },
	raid_subtitle = { id = "Polisi Desa datang ke ladangmu!", en = "The Village Police are at your farm!" },
	raid_viral_title = { id = "VIRAL", en = "VIRAL" },
	raid_viral_subtitle = {
		id = "Videonya sudah tersebar. Amplop tidak berlaku.",
		en = "The video is everywhere. No envelope will help.",
	},
	raid_choose = { id = "Apa yang kamu lakukan?", en = "What do you do?" },
	raid_fine = { id = "Bayar Denda\nRp %s", en = "Pay the Fine\nRp %s" },
	raid_amplop = { id = "Kasih Amplop\nRp %s, peluang 75%%", en = "Slip an Envelope\nRp %s, 75%% chance" },
	raid_amplop_blocked = { id = "Amplop ditolak (VIRAL)", en = "Envelope refused (VIRAL)" },
	raid_walking = {
		id = "Polisi Desa sedang jalan ke sini. Siapkan denda atau amplop.",
		en = "The Village Police are walking here. Get the fine or an envelope ready.",
	},
	raid_wait = { id = "Polisi Desa sedang menuju ladangmu…", en = "The Village Police are on their way…" },
	raid_timeout = { id = "Terlalu lama diam. Denda otomatis.", en = "You stayed silent. Automatic fine." },
	raid_outcome_denda = { id = "Denda lunas. Sus kembali ke 30.", en = "Fine paid. Sus is back to 30." },
	raid_outcome_amplop = { id = "Amplop berhasil. Razia bubar.", en = "Envelope worked. The raid disperses." },
	raid_outcome_amplop_fail = { id = "Amplop kurang tebal! Denda x1,5.", en = "Envelope too thin! Fine x1.5." },
	raid_outcome_jail = { id = "Kamu digelandang ke Pos Ronda.", en = "You're dragged to the Guard Post." },
	raid_skip = { id = "Lewati Cutscene", en = "Skip Cutscene" },
	raid_spectate_lower_third = {
		id = "BREAKING NEWS: Polisi Desa menggerebek rumah tetangga!",
		en = "BREAKING NEWS: the Village Police are raiding a neighbour!",
	},
	raid_lower_third = {
		id = "BREAKING NEWS: Polisi Desa menuju ladangmu!",
		en = "BREAKING NEWS: the Village Police are heading for your farm!",
	},

	-- Guide card: next goal after the tutorial (Shared/NextGoal)
	goal_card_title = { id = "Tujuan Berikutnya", en = "Next Goal" },
	goal_rank_money = { id = "Kumpulkan Rp %s / %s untuk naik ke %s", en = "Earn Rp %s / %s to reach %s" },
	goal_mesin = { id = "Nabung Rp %s / %s untuk %s", en = "Save Rp %s / %s for the %s" },
	goal_mesin_ready = {
		id = "Uangmu cukup untuk %s! HP, Toko, Mesin",
		en = "You can afford the %s! Phone, Shop, Machines",
	},
	goal_rank_tiles = { id = "Punya %s / %s slot untuk naik ke %s", en = "Own %s / %s spots to reach %s" },
	goal_daily = { id = "Cek Tugas Harian di HP", en = "Check Daily Tasks on your phone" },

	-- Cabai banner with time left (Hud), and the untimed variant for admin-forced events
	hud_event_cabai_left = { id = "Harga cabai naik x%s · %s lagi", en = "Chili sells x%s · %s left" },
	hud_event_cabai_on = { id = "Harga cabai naik x%s", en = "Chili sells x%s" },

	-- Seed bar fallback when the player owns no seeds
	hud_buy_seeds = { id = "Beli bibit di Toko", en = "Buy seeds at the Shop" },

	-- First-session beat sheet (v2 PLAN §3.1)
	sus_explain = {
		id = "Tingkat 'Sus' (kecurigaan warga & polisi desa) naik! Hati-hati dirazia.",
		en = "Your 'Sus' level (village & police suspicion) increased! Watch out for raids.",
	},
	bayarlater_offer = {
		id = "BayarLater: Butuh modal kilat tanpa jaminan? Buka app BayarLater di HP!",
		en = "BayarLater: Need fast unsecured capital? Open BayarLater app on your phone!",
	},
	scripted_raid_gossip = {
		id = "Polisi desa baru saja menggerebek kebun sebelah! Waspada razia.",
		en = "Village police just raided the neighboring farm! Beware of raids.",
	},
	warung_rumour = {
		id = "Bisik-bisik di Warung Bu Siti: Tengkulak Gelap siap beli hasil panen tanpa nanya asal-usul...",
		en = "Whispers at Warung Bu Siti: The Black Market Dealer buys produce no questions asked...",
	},
	ceremony_petani = {
		id = "Selamat! Kamu naik kelas jadi Petani Desa. Terus kembangkan lahanmu!",
		en = "Congratulations! You've ranked up to Village Farmer. Keep expanding your plot!",
	},

	-- item 7 localization pass: player-facing labels that were hardcoded in client UI / world signs.
	-- Templates take the number (formatted with separators by Strings.get) or a display name.
	cash_label = { id = "Rp %s", en = "Rp %s" },
	gain_label = { id = "+Rp %s", en = "+Rp %s" },
	price_label = { id = "Rp %s", en = "Rp %s" },
	tag_juragan = { id = "Juragan", en = "Juragan" },
	tag_ordal = { id = "Ordal", en = "Ordal" },
	plot_empty = { id = "Lahan Kosong", en = "Empty Plot" },
	plot_owned = { id = "Lahan %s", en = "%s's Plot" },

	sign_balai = { id = "Balai Desa", en = "Village Hall" },
	-- item 209: hanging board over the DEFAULT-look Pasar entry, rendered from this key.
	sign_pasar_board = { id = "Pasar", en = "Market" },

	-- machines of the farm (Config/Mesin, D33)
	trait_olahan = { id = "Olahan", en = "Processed" },
	mesin_lumbung = { id = "Lumbung", en = "Barn" },
	mesin_tanam = { id = "Mesin tanam", en = "Planting" },
	mesin_panen = { id = "Mesin panen", en = "Harvesting" },
	mesin_air = { id = "Pengairan", en = "Water" },
	mesin_bibit = { id = "Pasokan bibit", en = "Seed supply" },
	mesin_angkut = { id = "Angkutan", en = "Hauling" },
	mesin_dapur = { id = "Dapur olahan", en = "Kitchen" },
	mesin_semprot = { id = "Semprotan", en = "Sprayer" },
	mesin_tier_lumbung_kayu = { id = "Lumbung Kayu", en = "Wooden Barn" },
	mesin_tier_lumbung_besar = { id = "Lumbung Besar", en = "Big Barn" },
	mesin_tier_gudang_beras = { id = "Gudang Beras", en = "Rice Warehouse" },
	mesin_tier_bajak = { id = "Bajak Kerbau", en = "Buffalo Plough" },
	mesin_tier_traktor = { id = "Traktor Tangan", en = "Hand Tractor" },
	mesin_tier_traktor_besar = { id = "Traktor Besar", en = "Big Tractor" },
	mesin_tier_sabit_besar = { id = "Sabit Besar", en = "Great Scythe" },
	mesin_tier_mesin_panen = { id = "Mesin Panen Mini", en = "Mini Harvester" },
	mesin_tier_mesin_panen_besar = { id = "Mesin Panen Besar", en = "Big Harvester" },
	mesin_tier_pintu_air = { id = "Pintu Air", en = "Sluice Gate" },
	mesin_tier_pompa = { id = "Pompa Diesel", en = "Diesel Pump" },
	mesin_tier_langganan = { id = "Langganan Bibit", en = "Seed Subscription" },
	mesin_tier_agen_bibit = { id = "Agen Bibit", en = "Seed Agent" },
	mesin_tier_gerobak_angkut = { id = "Gerobak Angkut", en = "Farm Cart" },
	mesin_tier_pikap = { id = "Sopir Pikap", en = "Pickup Driver" },
	mesin_tier_truk = { id = "Truk Sayur", en = "Vegetable Truck" },
	mesin_tier_tungku = { id = "Tungku Kayu", en = "Wood Stove" },
	mesin_tier_penggilingan = { id = "Penggilingan", en = "Mill" },
	mesin_tier_drum_oplosan = { id = "Drum Oplosan", en = "Sketchy Mix Drum" },
	mesin_info_lumbung_kayu = { id = "Gudang muat 40 lebih banyak", en = "Stores 40 more" },
	mesin_info_lumbung_besar = { id = "Gudang muat 140 lebih banyak", en = "Stores 140 more" },
	mesin_info_gudang_beras = { id = "Gudang muat 400 lebih banyak", en = "Stores 400 more" },
	mesin_info_bajak = { id = "Sekali ayun, satu petak tertanam", en = "One swing plants a whole bed" },
	mesin_info_traktor = { id = "Menanam sendiri, pakai solar", en = "Plants by itself, burns diesel" },
	mesin_info_traktor_besar = { id = "Menanam sendiri, 4x lebih cepat", en = "Plants by itself, 4x faster" },
	mesin_info_sabit_besar = { id = "Sekali babat, satu petak terpanen", en = "One cut harvests a whole bed" },
	mesin_info_mesin_panen = {
		id = "Memanen sendiri; yang Langka ditunggu buatmu",
		en = "Harvests by itself; saves the rare ones for you",
	},
	mesin_info_mesin_panen_besar = { id = "Memanen sendiri, 4x lebih cepat", en = "Harvests by itself, 4x faster" },
	mesin_info_pintu_air = {
		id = "Tumbuh lebih cepat sepersepuluh, kebal banjir",
		en = "Grows a tenth faster, no more floods",
	},
	mesin_info_pompa = { id = "Tumbuh jauh lebih cepat, kebal kemarau", en = "Grows much faster, no more drought" },
	mesin_info_langganan = { id = "Stok bibit 3x lipat", en = "3x more seeds in stock" },
	mesin_info_agen_bibit = {
		id = "Stok 8x; bibit traktor dibeli otomatis",
		en = "8x stock; buys the tractor's seeds for you",
	},
	mesin_info_gerobak_angkut = { id = "Isi karung pindah sendiri ke gudang", en = "Moves your sack to the barn" },
	mesin_info_pikap = {
		id = "Sopir menjual isi gudang pakai pikapmu, potong sepersepuluh",
		en = "Drives your pickup and sells from the barn; keeps a tenth",
	},
	mesin_info_truk = {
		id = "Menjual 4x lebih banyak; sopir ambil lebih sedikit",
		en = "Sells 4x more; driver keeps less",
	},
	mesin_info_tungku = {
		id = "3 hasil jadi 1 olahan, harganya naik seperempat",
		en = "Turns 3 goods into 1, worth a quarter more",
	},
	mesin_info_penggilingan = { id = "Mengolah 5x lebih cepat", en = "Processes 5x faster" },
	mesin_info_drum_oplosan = {
		id = "Oplosan sepetak sekaligus. Jangan sampai ketahuan!",
		en = "Doses a whole bed at once. Don't get caught!",
	},
	-- the village guard on his round (Config/Patroli)
	prompt_patroli = { id = "Hansip Bejo", en = "Guard Bejo" },
	prompt_patroli_coffee = { id = "Ajak ngopi (Rp %s)", en = "Buy him coffee (Rp %s)" },
	patroli_say = { id = "Numpang lihat-lihat, Juragan.", en = "Just having a look around, boss." },
	patroli_here = { id = "Hansip di lahanmu", en = "Guard in your yard" },
	patroli_here_do = {
		id = "Dia cuma lihat-lihat. Jangan curang dulu.",
		en = "He is only looking round. No cheating now.",
	},
	patroli_curious_do = {
		id = "Curiga %s%%. Cabut tanaman oplosan, atau traktir dia kopi!",
		en = "%s%% suspicious. Pull up the spiked crops, or buy him coffee!",
	},
	patroli_curious = { id = "Hansip mulai curiga!", en = "He is getting suspicious!" },
	n_patroli_coming = {
		id = "Hansip Bejo jalan ke lahanmu. Ada yang perlu dirapikan?",
		en = "Guard Bejo is heading to your farm. Anything to tidy up?",
	},
	n_patroli_caught = {
		id = "Ketahuan hansip! Polisi langsung ditelepon.",
		en = "The guard saw it! He called the police.",
	},
	n_patroli_coffee = {
		id = "Hansip Bejo ngopi dulu. Dia tidak lihat apa-apa.",
		en = "Guard Bejo is on a coffee break. He saw nothing.",
	},

	-- order board (Config/Pesanan)
	pesanan_title = { id = "Papan Pesanan", en = "Order Board" },
	pesanan_empty = { id = "Belum ada pesanan", en = "No orders yet" },
	pesanan_empty_sub = { id = "Pelanggan baru datang sebentar lagi.", en = "A new customer will show up soon." },
	pesanan_row = { id = "%s x%s", en = "%s x%s" },
	pesanan_sub = { id = "%s · %s menit lagi", en = "%s · %s min left" },
	pesanan_send = { id = "Kirim", en = "Send" },
	pesanan_reject = { id = "Tolak", en = "Pass" },
	pesanan_warteg = { id = "Warteg Bahari Jaya", en = "The corner warteg" },
	pesanan_hajatan = { id = "Hajatan (tamu 2.000)", en = "Wedding (2,000 guests)" },
	pesanan_sekolah = { id = "Kantin sekolah", en = "School canteen" },
	pesanan_kantor_desa = { id = "Rapat kantor desa ke-14", en = "Village office meeting no. 14" },
	pesanan_arisan = { id = "Arisan ibu-ibu", en = "The ladies' arisan" },
	pesanan_kota = { id = "Orang kota (katanya organik)", en = "City folk (they want it organic)" },
	n_pesanan_done = { id = "%s puas! Dibayar Rp %s.", en = "%s is happy! Paid Rp %s." },
	n_pesanan_sent = { id = "Terkirim %s dari %s.", en = "Sent %s of %s." },
	n_pesanan_nothing = { id = "Belum ada %s biasa yang bisa dikirim.", en = "No common %s to send yet." },
	n_pesanan_late = { id = "%s keburu pergi, cuma bayar Rp %s.", en = "%s left early and only paid Rp %s." },
	kit_sub_mesin = { id = "Mesin", en = "Machines" },
	kit_mesin_hint = {
		id = "Mesin menggantikan kerja tangan. Yang Langka ditunggu 3 menit buat kamu panen sendiri.",
		en = "Machines take over the hand work. Rare plants wait 3 minutes for your own hand.",
	},
	kit_mesin_start = { id = "Nyalakan", en = "Start" },
	kit_mesin_stop = { id = "Matikan", en = "Stop" },
	n_mesin_bought = { id = "%s sudah datang di lahanmu!", en = "%s has arrived on your land!" },
	n_mesin_maxed = { id = "%s sudah paling bagus.", en = "%s is already the best." },
	n_mesin_on = { id = "%s menyala.", en = "%s is running." },
	n_mesin_off = { id = "%s dimatikan.", en = "%s is switched off." },

	-- the bag and running the farm (UI/Tas, UI/Kelola, Config/Kebun)
	tas_title = { id = "Tas", en = "Bag" },
	tas_baju = { id = "Baju", en = "Clothes" },
	tas_slot_kepala = { id = "Kepala", en = "Head" },
	tas_slot_muka = { id = "Muka", en = "Face" },
	tas_slot_badan = { id = "Badan", en = "Body" },
	tas_slot_pinggang = { id = "Pinggang", en = "Waist" },
	tas_slot_tangan = { id = "Tangan", en = "Hand" },
	tas_shop_baju = { id = "Beli baju", en = "Buy clothes" },
	tas_shop_bibit = { id = "Beli bibit", en = "Buy seeds" },
	tas_hint_baju = {
		id = "Belum punya baju ganti. Warga sudah mulai ngomong.",
		en = "You own no other clothes. People are starting to talk.",
	},
	tas_karung = { id = "Karung", en = "Sack" },
	tas_gudang = { id = "Gudang", en = "Barn" },
	tas_bibit = { id = "Bibit", en = "Seeds" },
	tas_barang = { id = "Barang", en = "Things" },
	tas_muatan = { id = "Kendaraan", en = "Vehicle" },
	tas_store_all = { id = "Simpan semua", en = "Store all" },
	tas_take_all = { id = "Ambil semua", en = "Take all" },
	tas_store = { id = "Simpan", en = "Store" },
	tas_take = { id = "Ambil", en = "Take" },
	tas_hold = { id = "Pegang", en = "Hold up" },
	tas_drop = { id = "Turunkan", en = "Put away" },
	tas_lock = { id = "Kunci", en = "Lock" },
	tas_unlock = { id = "Buka kunci", en = "Unlock" },
	tas_choose = { id = "Tanam ini", en = "Plant this" },
	tas_worth = { id = "%s per buah, semuanya %s", en = "%s each, %s in all" },
	tas_locked = { id = "Terkunci: tidak ikut terjual", en = "Locked: never sold along" },
	tas_hot = {
		id = "Barang panas: pasar menolak, polisi tidak",
		en = "Hot goods: the market refuses, the police won't",
	},
	tas_seed = { id = "Bibit %s", en = "%s seed" },
	tas_seed_note = { id = "Siap panen dalam %s detik", en = "Ripe in %s seconds" },
	tas_fish_note = {
		id = "Jual di lapak ikan, atau minta dibakar di angkringan",
		en = "Sell it at the fish stall, or have it grilled",
	},
	tas_item_note = {
		id = "Dipakai dari menu Curang atau saat razia",
		en = "Used from the Cheat menu or during a raid",
	},
	tas_held = { id = "%s %s", en = "%s %s" },
	tas_hint_karung = {
		id = "Hasil panen yang kamu bawa. Ketuk satu untuk menyimpan, memamerkan, atau menguncinya.",
		en = "The harvest you carry. Tap one to store it, show it off or lock it.",
	},
	tas_hint_gudang = {
		id = "Isi gudang di kebunmu. Ketuk satu untuk mengambil atau menguncinya.",
		en = "What lies in your barn. Tap one to take it or lock it.",
	},
	tas_hint_bibit = { id = "Bibit yang kamu punya. Ketuk satu, lalu tanam.", en = "Your seeds. Tap one, then plant." },
	tas_hint_barang = {
		id = "Ikan dan barang lain. Sandal jepit juga dihitung.",
		en = "Fish and other things. Flip-flops count too.",
	},
	tas_hint_muatan = { id = "Yang sedang ada di kendaraanmu.", en = "What is on your vehicle now." },
	kelola_sub_lahan = { id = "Lahan", en = "Land" },
	kelola_sub_upgrade = { id = "Upgrade", en = "Upgrades" },
	kelola_sub_harga = { id = "Harga", en = "Prices" },
	kelola_speaker = { id = "Mandor", en = "Foreman" },
	kelola_rate = { id = "per menit", en = "per minute" },
	kelola_planted = { id = "slot tertanam", en = "slots planted" },
	kelola_ready = { id = "siap panen", en = "ready" },
	kelola_bed = { id = "Petak %s", en = "Bed %s" },
	kelola_bed_state = {
		id = "%s dari %s slot tertanam, %s siap panen. Tanam apa di sini?",
		en = "%s of %s slots planted, %s ready. What grows here?",
	},
	kelola_bed_locked = {
		id = "Belum punyamu. Beli slot di Upgrade, petaknya terbuka berurutan.",
		en = "Not yours yet. Buy slots under Upgrades; beds open in order.",
	},
	kelola_bed_land = {
		id = "Tanah di belakang halaman. Dibeli per bidang di Upgrade.",
		en = "The land behind the yard. Bought by the piece under Upgrades.",
	},
	kelola_any = { id = "Bebas", en = "Any" },
	kelola_hint = {
		id = "Petak yang diberi rencana hanya ditanami bibit itu, oleh tanganmu, buruh, dan traktor.",
		en = "A bed with a plan only gets that seed, from your hand, the farm hand and the tractor.",
	},
	kelola_group_land = { id = "Lahan", en = "Land" },
	kelola_group_garage = { id = "Kendaraan", en = "Vehicles" },
	kelola_garage_own = { id = "Punyamu. Setel di UBENGKEL", en = "Yours. Tune it at UBENGKEL" },
	kelola_slot = { id = "Slot tanam", en = "Planting slot" },
	kelola_slot_info = { id = "%s dari %s slot kebun", en = "%s of %s garden slots" },
	kelola_land = { id = "Tanah belakang", en = "Land behind the yard" },
	kelola_land_info = { id = "72 slot sekaligus, siap tanam", en = "72 slots at once, ready to plant" },
	kelola_best = { id = "SARAN", en = "TRY THIS" },
	kelola_jam_jual = {
		id = "Karung dan gudang penuh, Juragan. Jual dulu, baru panen lagi.",
		en = "Sack and barn are full, Juragan. Sell first, then harvest.",
	},
	kelola_jam_karung = {
		id = "Karungnya penuh. Simpan ke gudang dulu.",
		en = "The sack is full. Store it in the barn first.",
	},
	kelola_jam_panen = {
		id = "Banyak yang sudah matang. Yang kurang tangan, bukan tanah.",
		en = "A lot is ripe. We are short of hands, not land.",
	},
	kelola_jam_bibit = {
		id = "Petaknya kosong karena bibitnya habis.",
		en = "The beds are empty because the seeds ran out.",
	},
	kelola_jam_tanam = {
		id = "Bibit ada, petak kosong. Tinggal ditanam.",
		en = "We have seeds and empty beds. Just plant them.",
	},
	kelola_jam_lahan = {
		id = "Semua petak sibuk. Kalau mau lebih, tambah lahan.",
		en = "Every bed is busy. For more, get more land.",
	},
	kelola_cure_jual = {
		id = "Barang numpuk. Sopir pikap yang menjual sendiri, atau gudang lebih besar.",
		en = "Goods pile up. A driver who sells for you, or a bigger barn.",
	},
	kelola_cure_karung = {
		id = "Karung cepat penuh. Gerobak memindahkan isinya sendiri.",
		en = "The sack fills up fast. A cart moves it by itself.",
	},
	kelola_cure_panen = {
		id = "Panennya kalah cepat. Sabit besar dulu, nanti mesin.",
		en = "Harvesting can't keep up. The big sickle first, a machine later.",
	},
	kelola_cure_bibit = {
		id = "Bibit selalu habis. Langganan bikin stok toko lebih banyak.",
		en = "Always out of seeds. A subscription fills the shop's shelves.",
	},
	kelola_cure_bibit_lagi = {
		id = "Stok toko belum cukup buat semua petak. Campur jenis tanamannya.",
		en = "The shop can't fill every bed yet. Plant more than one crop.",
	},
	kelola_cure_tanam = {
		id = "Menanamnya lambat. Bajak mengerjakan satu petak sekali jalan.",
		en = "Planting is slow. A plough does a whole bed at once.",
	},
	kelola_cure_lahan = {
		id = "Semua jalan lancar. Waktunya tambah lahan.",
		en = "All runs smoothly. Time for more land.",
	},
	papan_kebun_name = { id = "KEBUN %s", en = "%s'S FARM" },
	papan_kebun_idle = { id = "Baru buka lapak", en = "Just opened" },
	kelola_tile_ready = { id = "%s siap!", en = "%s ready!" },
	kelola_tile_empty = { id = "Kosong", en = "Empty" },
	kelola_tile_plan = { id = "Menunggu", en = "Waiting" },
	kelola_tile_planted = { id = "%s/%s", en = "%s/%s" },
	kelola_tile_more = { id = "+ Petak baru", en = "+ New bed" },
	kelola_seed = { id = "%s %s", en = "%s %s" },
	kelola_do_bibit = { id = "Beli %s bibit, %s", en = "Buy %s seeds, %s" },
	kelola_do_upgrade = { id = "Lihat upgrade", en = "See upgrades" },
	n_bibit_order = { id = "%s bibit datang. Tinggal ditanam!", en = "%s seeds are in. Get planting!" },
	n_bibit_none = {
		id = "Bibitnya kosong di toko, atau uangnya kurang.",
		en = "The shop is out of those seeds, or you are short of cash.",
	},
	papan_kebun_rate = { id = "Rp %s / menit", en = "Rp %s / minute" },
	papan_kebun_rank = { id = "Pangkat %s", en = "Rank %s" },
	tas_count = { id = "x%s", en = "x%s" },
	prompt_papan_kebun = { id = "Papan Kebun", en = "Farm Board" },
	prompt_papan_kelola = { id = "Kelola kebun", en = "Run the farm" },
	prompt_gudang = { id = "Gudang", en = "Barn" },
	prompt_gudang_open = { id = "Lihat isi", en = "Look inside" },

	-- the games in the lobby (Config/Lomba)
	prompt_lomba_panjat = { id = "Panjat Pinang", en = "Greased Pole" },
	prompt_lomba_balap = { id = "Balap Karung", en = "Sack Race" },
	prompt_lomba_join = { id = "Ikut lomba", en = "Join in" },
	lomba_ready = { id = "Siap-siap... %s", en = "Get ready... %s" },
	lomba_panjat = { id = "Naik %s%%. Tekan pas di hijau!", en = "%s%% up. Press on the green!" },
	lomba_balap = { id = "Sampai %s%%. Tekan pas di hijau!", en = "%s%% there. Press on the green!" },
	lomba_press_panjat = { id = "PANJAT!", en = "CLIMB!" },
	lomba_press_balap = { id = "LOMPAT!", en = "HOP!" },
	lomba_quit = { id = "Menyerah", en = "Give up" },
	hadiah_panci = { id = "Panci", en = "Cooking pot" },
	hadiah_ember = { id = "Ember plastik", en = "Plastic bucket" },
	hadiah_kipas = { id = "Kipas angin", en = "Electric fan" },
	hadiah_setrika = { id = "Setrika", en = "Flat iron" },
	hadiah_sepeda = { id = "Sepeda", en = "Bicycle" },
	tas_gift_note = {
		id = "Hadiah panjat pinang. Tidak dijual, buat pamer.",
		en = "Won on the greased pole. Not for sale, for showing off.",
	},
	n_panjat_join = {
		id = "Tiangnya licin oli bekas. Kalau ramai-ramai lebih gampang.",
		en = "The pole is greased with used oil. It is easier together.",
	},
	n_panjat_win = { id = "SAMPAI PUNCAK! Dapat %s dan Rp %s.", en = "TO THE TOP! You win a %s and Rp %s." },
	n_panjat_news = {
		id = "%s sampai puncak pinang dan membawa pulang %s!",
		en = "%s reached the top of the pole and took home a %s!",
	},
	n_balap_join = { id = "Masuk karung! Mulai %s detik lagi.", en = "Into the sack! Starting in %s seconds." },
	n_balap_busy = { id = "Lombanya sedang jalan. Tunggu giliran.", en = "A race is on. Wait your turn." },
	n_balap_win = {
		id = "Finis nomor %s dalam %s detik, dapat Rp %s.",
		en = "Finished number %s in %s seconds for Rp %s.",
	},
	n_lomba_late = {
		id = "Waktunya habis. Panitianya mau makan siang.",
		en = "Time is up. The committee wants its lunch.",
	},

	-- the angkot (Config/Angkot)
	prompt_angkot = { id = "Angkot", en = "Angkot" },
	prompt_angkot_ride = { id = "Naik, gratis*", en = "Get on, free*" },
	angkot_off = { id = "Kiri, Bang!", en = "Stop here, please!" },
	angkot_next = { id = "Berikutnya %s, %s detik", en = "Next: %s, %s seconds" },
	layar_title = { id = "HALTE %s", en = "%s STOP" },
	layar_car = { id = "ANGKOT", en = "CAR" },
	layar_plate = { id = "JD %s", en = "JD %s" },
	layar_to = { id = "ARAH", en = "TOWARDS" },
	layar_wait = { id = "TIBA", en = "ARRIVES" },
	layar_now = { id = "NAIK!", en = "HOP ON" },
	layar_seconds = { id = "%s DTK", en = "%s SEC" },
	layar_running = {
		id = "NAIK GRATIS, TURUN BAYAR   ***   DILARANG MEROKOK, SOPIR PENGECUALIAN   ***   JADWAL INI TEPAT, ANGKOTNYA BELUM TENTU   ***   AWAS COPET DAN CALEG",
		en = "FREE TO GET ON, PAY TO GET OFF   ***   NO SMOKING, EXCEPT THE DRIVER   ***   THIS TIMETABLE IS EXACT, THE DRIVER IS NOT   ***   MIND PICKPOCKETS AND CANDIDATES",
	},
	angkot_lobby = { id = "Pojok Santai", en = "Pojok Santai" },
	angkot_kebun_barat = { id = "Kebun Barat", en = "West Farms" },
	angkot_balai = { id = "Balai Desa", en = "Village Hall" },
	angkot_kebun_timur = { id = "Kebun Timur", en = "East Farms" },
	angkot_pasar = { id = "Pasar", en = "Market" },
	n_angkot_on = {
		id = "Naik gratis, sesuai tulisan di kaca. Yang kecil dibaca nanti saja.",
		en = "Free to get on, as the windscreen says. Read the small print later.",
	},
	n_angkot_off = { id = "Naiknya gratis. Turunnya Rp %s.", en = "Getting on is free. Getting off is Rp %s." },
	n_angkot_broke = {
		id = "Tidak ada uang? Ya sudah. Doakan saja sopirnya.",
		en = "No money? Fine. Say a prayer for the driver.",
	},
	n_angkot_full = { id = "Penuh! Kata sopirnya sih masih muat satu.", en = "Full! The driver swears one more fits." },
	n_angkot_missed = { id = "Angkotnya sudah jalan. Lari!", en = "It's already moving. Run!" },
	n_angkot_honk = { id = "TELOLET! Minggir!", en = "HONK! Mind out!" },

	-- own vehicles, UBENGKEL and the loading dock (Config/Garasi)
	garasi_motor = { id = "Motor bebek", en = "Motorbike" },
	garasi_pikap = { id = "Pikap", en = "Pickup" },
	garasi_ubengkel = { id = "UBENGKEL", en = "UBENGKEL" },
	garasi_bongkar = { id = "Bongkar Muat", en = "Loading Dock" },
	garasi_muatan = { id = "Muatan", en = "Load" },
	garasi_parkir = { id = "Garasi", en = "Garage" },
	prompt_ubengkel = { id = "Beli & servis", en = "Buy & service" },
	prompt_bongkar = { id = "Jual muatan", en = "Sell the load" },
	prompt_muatan = { id = "Atur muatan", en = "Handle the load" },
	prompt_parkir = { id = "Panggil kendaraan", en = "Call a vehicle" },
	garasi_talk = {
		id = "Bunyinya kenapa, Bos? Oh, itu suara dompetnya.",
		en = "What's that noise, Boss? Oh, that's your wallet.",
	},
	garasi_talk_none = {
		id = "Masih jalan kaki, Juragan? Panen tidak bisa jalan sendiri ke pasar.",
		en = "Still on foot, Juragan? The harvest won't walk to market by itself.",
	},
	garasi_talk_wait = { id = "Sebentar lagi, Bos.", en = "Almost done, Boss." },
	garasi_talk_paint = {
		id = "Pilih warna. Yang ungu katanya bikin rezeki lancar, kata yang jual cat.",
		en = "Pick a colour. Purple brings luck, says the man who sells the paint.",
	},
	garasi_talk_parkir = { id = "Mau pakai yang mana hari ini?", en = "Which one today?" },
	garasi_talk_empty = {
		id = "Garasinya masih angin. Beli motor dulu di UBENGKEL, sebelah selatan polsek.",
		en = "Nothing but air in here. Buy a motorbike at UBENGKEL first, south of the police post.",
	},
	garasi_call = { id = "Panggil %s ke depan", en = "Bring the %s out front" },
	garasi_call_sub = { id = "Diantar montir, gratis", en = "The mechanic fetches it, free" },
	garasi_call_do = { id = "Panggil", en = "Call" },
	garasi_buy = { id = "Beli %s", en = "Buy a %s" },
	garasi_buy_sub = { id = "Muat %s hasil panen", en = "Carries %s goods" },
	garasi_rank = { id = "Khusus pangkat %s", en = "For rank %s" },
	garasi_use = { id = "Pakai %s", en = "Use the %s" },
	garasi_use_do = { id = "Pakai", en = "Use" },
	garasi_using = { id = "Terpasang", en = "In use" },
	garasi_too_much = { id = "Muatannya tidak muat, jual dulu", en = "The load doesn't fit, sell it first" },
	garasi_loaded = { id = "Muatan %s dari %s", en = "Load %s of %s" },
	garasi_max = { id = "Sudah paling mentok", en = "As good as it gets" },
	garasi_part_mesin = { id = "Mesin tingkat %s", en = "Engine level %s" },
	garasi_part_ban = { id = "Ban tingkat %s", en = "Tyres level %s" },
	garasi_part_bak_motor = { id = "Keranjang tingkat %s", en = "Baskets level %s" },
	garasi_part_bak_pikap = { id = "Bak kayu tingkat %s", en = "Stake bed level %s" },
	garasi_part_knalpot = { id = "Knalpot brong", en = "Racing exhaust" },
	garasi_part_cat = { id = "Ganti cat", en = "New paint" },
	garasi_sub_mesin = { id = "Laju +%s%% dari bawaan", en = "Speed +%s%% over stock" },
	garasi_sub_ban = { id = "Cengkeraman +%s%%, belok lebih enak", en = "Grip +%s%%, better corners" },
	garasi_sub_bak = { id = "Muat %s jadi %s", en = "Carries %s, then %s" },
	garasi_sub_knalpot = {
		id = "Laju +%s%%. Berisik, polisi ikut menengok",
		en = "Speed +%s%%. Loud, and the police look up",
	},
	garasi_sub_cat = { id = "Sekarang %s", en = "Now %s" },
	garasi_take_off = { id = "Lepas", en = "Take off" },
	garasi_choose = { id = "Pilih", en = "Choose" },
	garasi_back = { id = "Tidak jadi", en = "Never mind" },
	garasi_back_do = { id = "Kembali", en = "Back" },
	cat_merah = { id = "Merah", en = "Red" },
	cat_biru = { id = "Biru", en = "Blue" },
	cat_hijau = { id = "Hijau", en = "Green" },
	cat_kuning = { id = "Kuning", en = "Yellow" },
	cat_putih = { id = "Putih", en = "White" },
	cat_ungu = { id = "Ungu", en = "Purple" },
	muatan_talk = {
		id = "Isi %s dari %s. Jual di bongkar muat belakang pasar, sekarang +%s%%.",
		en = "%s of %s on board. Sell it at the dock behind the market, now +%s%%.",
	},
	muatan_talk_small = {
		id = "Isi %s dari %s. Mulai muatan %s, bongkar muat di belakang pasar bayar lebih.",
		en = "%s of %s on board. From a load of %s the dock behind the market pays extra.",
	},
	muatan_talk_empty = {
		id = "Kosong, muat %s. Makin penuh, makin mahal di bongkar muat.",
		en = "Empty, holds %s. The fuller it is, the more the dock pays.",
	},
	muatan_gudang = { id = "Dari gudang (%s)", en = "From the barn (%s)" },
	muatan_karung = { id = "Dari karung (%s)", en = "From the sack (%s)" },
	muatan_far = { id = "Bawa dulu ke kebunmu", en = "Bring it to your farm first" },
	muatan_turun = { id = "Turunkan semua ke karung", en = "Put it all in the sack" },
	muatan_load = { id = "Naikkan %s", en = "Load %s" },
	muatan_unload = { id = "Turunkan", en = "Unload" },
	bongkar_talk = {
		id = "Mundur, mundur, terus... STOP! Lho, sudah saya bilang stop.",
		en = "Back, back, keep going... STOP! I did say stop.",
	},
	bongkar_talk_none = {
		id = "Di sini belinya per muatan. Kendaraannya mana? UBENGKEL jual.",
		en = "We buy by the load here. Where's your vehicle? UBENGKEL sells them.",
	},
	bongkar_talk_empty = {
		id = "Baknya kosong. Kami beli hasil kebun, bukan angin.",
		en = "It's empty. We buy produce, not air.",
	},
	bongkar_talk_far = {
		id = "Kendaraannya parkir di garis kuning dulu.",
		en = "Park it inside the yellow lines first.",
	},
	bongkar_sell = { id = "Semua muatan (%s)", en = "The whole load (%s)" },
	bongkar_sub = { id = "Harga pasar +%s%% karena borongan", en = "Market price +%s%% for the bulk" },
	bongkar_more = { id = "Muatan %s ke atas: +%s%%", en = "Loads of %s and up: +%s%%" },
	kit_mesin_vehicle = {
		id = "Sopirnya ada, %s-nya belum. Beli di UBENGKEL",
		en = "The driver needs your own %s. Buy it at UBENGKEL",
	},
	n_mesin_need_vehicle = {
		id = "Sopir butuh kendaraan. Beli %s di UBENGKEL dulu.",
		en = "The driver needs a vehicle. Buy a %s at UBENGKEL first.",
	},
	n_garasi_bought = {
		id = "%s jadi milikmu! Sudah menunggu di depan.",
		en = "The %s is yours! It's waiting out front.",
	},
	n_garasi_fitted = {
		id = "Beres, Bos. Sisa bautnya buat kenang-kenangan.",
		en = "Done, Boss. Keep the spare bolts as a souvenir.",
	},
	n_garasi_not_yours = {
		id = "Itu kendaraan orang. Punya sendiri ada di UBENGKEL.",
		en = "That's somebody else's. Get your own at UBENGKEL.",
	},
	n_pikap_ride = { id = "Brum! Lompat buat turun.", en = "Vroom! Jump to get out." },
	n_knalpot = { id = "BREEEET! Satu desa menengok.", en = "BRAAAP! The whole village looks up." },
	n_bongkar = { id = "Muatan turun: %s buah, dapat Rp %s.", en = "Unloaded %s goods for Rp %s." },

	-- stalls, food and fishing (Config/Lapak, Makanan, Mancing)
	prompt_lapak_makan = { id = "Lihat menu", en = "See the menu" },
	prompt_lapak_beli = { id = "Tawarkan panen", en = "Offer your harvest" },
	prompt_lapak_pilih = { id = "Tawarkan panen", en = "Offer your harvest" },
	prompt_lapak_ikan = { id = "Jual ikan", en = "Sell fish" },
	prompt_lapak_bibit = { id = "Lihat bibit", en = "See the seeds" },
	prompt_lapak_buka = { id = "Lihat barang", en = "Browse" },
	prompt_lapak_aman = { id = "Ngobrol", en = "Talk" },
	prompt_lapak_bisik = { id = "Dengar bisikan", en = "Hear a whisper" },
	prompt_kolam = { id = "Kolam", en = "Pond" },
	prompt_mancing = { id = "Mancing", en = "Fish" },
	lapak_warkop = { id = "Warkop Pakde Bejo", en = "Pakde Bejo's Coffee" },
	lapak_rumbia = { id = "Soto & Nasi Pecel", en = "Soto & Nasi Pecel" },
	lapak_angkringan = { id = "Angkringan", en = "Angkringan" },
	lapak_warung = { id = "Warung Bu Tini", en = "Bu Tini's Warung" },
	lapak_warteg = { id = "Warteg Murah Meriah", en = "The Cheap Warteg" },
	lapak_pojok_1 = { id = "Bakso Pojok", en = "Corner Bakso" },
	lapak_pojok_2 = { id = "Mi Pojok", en = "Corner Noodles" },
	lapak_sayur = { id = "Lapak Sayur", en = "Vegetable Stall" },
	lapak_bumbu = { id = "Lapak Bumbu", en = "Spice Stall" },
	lapak_kelontong = { id = "Kelontong", en = "General Goods" },
	lapak_ikan = { id = "Lapak Ikan", en = "Fish Stall" },
	lapak_bibit_1 = { id = "Bibit Pak Sabar", en = "Pak Sabar's Seeds" },
	lapak_bibit_2 = { id = "Bibit Bu Rini", en = "Bu Rini's Seeds" },
	lapak_borong = { id = "Juragan Borong", en = "The Bulk Buyer" },
	lapak_buah = { id = "Buah & Sayur Pilihan", en = "Picked Fruit & Veg" },
	lapak_daging = { id = "Telur, Daging & Ikan", en = "Eggs, Meat & Fish" },
	lapak_tani = { id = "Toko Tani & Pakan", en = "Farm & Feed Shop" },
	lapak_alat = { id = "Alat Tani", en = "Farm Tools" },
	lapak_pakaian = { id = "Pakaian", en = "Clothes" },
	lapak_malam_1 = { id = "Sate Malam", en = "Night Satay" },
	lapak_malam_2 = { id = "Bakso Malam", en = "Night Bakso" },
	lapak_malam_3 = { id = "Ikan Bakar Malam", en = "Night Grill" },
	lapak_malam_4 = { id = "Mi & Soto Malam", en = "Night Noodles" },
	lapak_aman = { id = "Uang keamanan", en = "Security money" },
	lapak_bisik = { id = "Orang Berjaket", en = "Man in a Jacket" },
	lapak_talk_makan = {
		id = "Makan dulu, Juragan. Sawah tidak akan lari.",
		en = "Eat first, Juragan. The field won't run away.",
	},
	lapak_talk_beli = {
		id = "Hari ini saya cari %s. Bawa ke sini, jangan ke yang lain.",
		en = "I'm after %s today. Bring it here, nobody else.",
	},
	lapak_talk_none = {
		id = "Hari ini stok saya aman. Coba lapak sebelah, atau besok.",
		en = "I'm well stocked today. Try next door, or tomorrow.",
	},
	lapak_talk_full = { id = "Cukup, cukup! Besok lagi, ya.", en = "Enough, enough! Come back tomorrow." },
	lapak_talk_pilih = {
		id = "Saya cuma ambil yang mulus. Yang biasa ke pasar saja.",
		en = "I only take the pretty ones. Common goes to the market.",
	},
	lapak_talk_ikan = { id = "Ikannya masih kedip? Berarti segar.", en = "Still blinking? Then it's fresh." },
	lapak_talk_no_fish = {
		id = "Mana ikannya? Kolam di seberang pasar itu bukan hiasan.",
		en = "Where's the fish? The pond across from the market isn't for show.",
	},
	lapak_talk_no_rare = {
		id = "Di sini cuma ikan langka. Yang biasa ke lapak ikan.",
		en = "Rare fish only here. Common ones go to the fish stall.",
	},
	lapak_talk_bibit = {
		id = "Bibit yang di toko lagi kosong. Harga? Ya, namanya juga kosong.",
		en = "Seeds the shop ran out of. The price? Well, it ran out.",
	},
	lapak_talk_no_seed = {
		id = "Hari ini semua bibit ada di toko. Saya ikut sedih.",
		en = "The shop has every seed today. I'm sad about it too.",
	},
	lapak_talk_sold_out = { id = "Bibit saya habis. Besok datang lagi.", en = "I'm out of seeds. Come back tomorrow." },
	lapak_talk_buka = {
		id = "Silakan dilihat. Pegang boleh, bawa kabur jangan.",
		en = "Have a look. Touching is fine, running off is not.",
	},
	lapak_talk_aman = {
		id = "Parkir gratis. Yang bayar itu rasa amannya.",
		en = "Parking is free. You pay for feeling safe.",
	},
	lapak_talk_aman_done = {
		id = "Sudah bayar hari ini. Kami profesional.",
		en = "You paid today. We are professionals.",
	},
	lapak_talk_bisik = { id = "...", en = "..." },
	bisik_1 = {
		id = "Tengkulak di gudang seng tidak pernah tanya barangmu dari mana.",
		en = "The dealer in the tin shed never asks where it came from.",
	},
	bisik_2 = {
		id = "Hansip Bejo lewat? Kasih kopi. Matanya langsung rabun.",
		en = "Guard Bejo passing by? Give him coffee. He goes blind.",
	},
	bisik_3 = {
		id = "Lapak borong baru buka kalau matahari sudah pulang.",
		en = "The bulk buyer only opens once the sun has gone home.",
	},
	bisik_4 = {
		id = "Arwana di kolam itu dulu punya Pak RT. Dulu.",
		en = "The arowana in that pond was Pak RT's. Was.",
	},
	lapak_price = { id = "Rp %s", en = "Rp %s" },
	lapak_sell = { id = "Jual %s", en = "Sell %s" },
	lapak_want = { id = "%s, maksimal %s", en = "%s, up to %s" },
	lapak_want_sub = { id = "+%s%% dari harga dasar · kamu bawa %s", en = "+%s%% on the base price · you have %s" },
	lapak_good = { id = "Panen Bagus ke atas, maksimal %s", en = "Good harvest or better, up to %s" },
	lapak_fish = { id = "%s x%s", en = "%s x%s" },
	lapak_fish_each = { id = "Rp %s per ekor", en = "Rp %s each" },
	lapak_fish_all = { id = "Jual semua ikan", en = "Sell all fish" },
	lapak_seed = { id = "Bibit %s x%s", en = "%s seeds x%s" },
	lapak_seed_left = { id = "Sisa %s hari ini", en = "%s left today" },
	lapak_aman_sub = { id = "Kecurigaan turun sedikit, sekali sehari", en = "A little less suspicion, once a day" },
	lapak_bonus = { id = "%s +%s%% selama %s menit", en = "%s +%s%% for %s minutes" },
	lapak_bonus_2 = { id = "%s +%s%%, %s +%s%%, %s menit", en = "%s +%s%%, %s +%s%%, %s minutes" },
	lapak_tenaga = { id = "Tenaga +%s, %s +%s%% %s menit", en = "Energy +%s, %s +%s%% %s min" },
	lapak_tenaga_2 = { id = "Tenaga +%s, %s +%s%%, %s +%s%%, %s menit", en = "Energy +%s, %s +%s%%, %s +%s%%, %s min" },
	lapak_need_fish = { id = "Bawa ikan sendiri dari kolam", en = "Bring your own fish from the pond" },
	bonus_jalan = { id = "Jalan", en = "Walking" },
	bonus_jual = { id = "Harga Pasar", en = "Market price" },
	bonus_hoki = { id = "Hoki panen", en = "Harvest luck" },
	bonus_mancing = { id = "Ikan cepat makan", en = "Faster bites" },
	food_kopi = { id = "Kopi tubruk", en = "Black coffee" },
	food_es_teh = { id = "Es teh", en = "Iced tea" },
	food_gorengan = { id = "Gorengan", en = "Fritters" },
	food_mi = { id = "Mi rebus telur", en = "Egg noodles" },
	food_nasi_kucing = { id = "Nasi kucing", en = "Nasi kucing" },
	food_soto = { id = "Soto ayam", en = "Chicken soto" },
	food_pecel = { id = "Nasi pecel", en = "Nasi pecel" },
	food_nasi_rames = { id = "Nasi rames", en = "Nasi rames" },
	food_bakso = { id = "Bakso urat", en = "Bakso" },
	food_sate = { id = "Sate ayam", en = "Chicken satay" },
	food_es_degan = { id = "Es degan", en = "Young coconut ice" },
	food_ikan_bakar = { id = "Ikan bakar", en = "Grilled fish" },
	makan_chip = { id = "%s %s", en = "%s %s" },
	n_makan = { id = "%s masuk. Tenaga ada, dompet berkurang.", en = "%s, down it goes. Belly full, wallet lighter." },
	n_makan_done = { id = "Efek %s sudah habis.", en = "The %s has worn off." },
	n_makan_no_fish = { id = "Bawa ikan dulu, baru dibakar.", en = "Bring a fish first, then we grill." },
	n_lapak_closed = {
		id = "Masih tutup. Pasar malam buka jam 18.00.",
		en = "Still closed. The night market opens at 18:00.",
	},
	n_lapak_sold = { id = "Laku %s buah, dapat Rp %s.", en = "Sold %s for Rp %s." },
	n_ikan_sold = { id = "Ikan laku Rp %s.", en = "Fish sold for Rp %s." },
	n_aman = { id = "Aman, Bos. Kami tidak lihat apa-apa.", en = "All safe, Boss. We saw nothing." },
	mancing_wait = { id = "Tunggu...", en = "Wait..." },
	mancing_bite = { id = "TARIK!", en = "PULL!" },
	mancing_idle = { id = "Lempar lagi", en = "Cast again" },
	mancing_stop = { id = "Selesai", en = "Done" },
	ikan_mujair = { id = "Mujair", en = "Tilapia" },
	ikan_lele = { id = "Lele", en = "Catfish" },
	ikan_nila = { id = "Nila", en = "Red tilapia" },
	ikan_gurame = { id = "Gurame", en = "Gourami" },
	ikan_patin = { id = "Patin", en = "Pangasius" },
	ikan_belut = { id = "Belut", en = "Eel" },
	ikan_koi = { id = "Koi", en = "Koi" },
	ikan_arwana = { id = "Arwana", en = "Arowana" },
	n_mancing_got = { id = "Dapat %s! Laku Rp %s di lapak ikan.", en = "Got a %s! Worth Rp %s at the fish stall." },
	n_mancing_rare = { id = "LANGKA! %s, harga dasar Rp %s!", en = "RARE! %s, base price Rp %s!" },
	n_mancing_news = { id = "%s dapat %s di kolam!", en = "%s caught a %s in the pond!" },
	n_mancing_sandal = {
		id = 'Dapat sandal. Pak Slamet: "Lho, itu sandal saya!"',
		en = 'A sandal. Pak Slamet: "Hey, that\'s mine!"',
	},
	n_mancing_kaleng = {
		id = "Dapat kaleng. Proyek kolam bersih: selesai 2019.",
		en = "A tin can. Clean pond project: finished 2019.",
	},
	n_mancing_hp_jadul = {
		id = "Dapat HP jadul. Masih nyala, sinyal penuh.",
		en = "An ancient phone. Still on, full signal.",
	},
	n_mancing_early = { id = "Kecepetan! Ikannya kaget.", en = "Too soon! You scared it." },
	n_mancing_late = { id = "Telat! Umpannya sudah habis.", en = "Too late! The bait is gone." },
}

local Strings = {}

function Strings.langFor(localeId: string): string
	if string.sub(string.lower(localeId), 1, 2) == "id" then
		return "id"
	end
	return "en"
end

-- Format integers with thousands separators: 12500 -> "12.500" (id) / "12,500" (en)
function Strings.formatNumber(n: number, lang: string): string
	local s = tostring(math.floor(n))
	local sep = if lang == "id" then "." else ","
	local formatted = s
	while true do
		local replaced, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1" .. sep .. "%2")
		formatted = replaced
		if count == 0 then
			break
		end
	end
	return formatted
end

function Strings.get(lang: string, key: string, ...: any): string
	local entry = S[key]
	if not entry then
		return key
	end
	local template = if lang == "id" then entry.id else entry.en
	local n = select("#", ...)
	if n == 0 then
		return template
	end
	local args = table.create(n)
	for i = 1, n do
		local v = select(i, ...)
		if type(v) == "string" and string.sub(v, 1, 1) == "@" then
			v = Strings.get(lang, string.sub(v, 2))
		elseif type(v) == "number" then
			v = Strings.formatNumber(v, lang)
		end
		args[i] = tostring(v)
	end
	local ok, result = pcall(string.format, template, table.unpack(args))
	return if ok then result else template
end

Strings.raw = S

return Strings
