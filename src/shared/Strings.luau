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

	-- rarity tiers (Config/Tiers)
	tier_biasa = { id = "Biasa", en = "Common" },
	tier_bagus = { id = "Bagus", en = "Good" },
	tier_super = { id = "Super", en = "Super" },
	tier_langka = { id = "Langka", en = "Rare" },
	tier_sultan = { id = "Sultan", en = "Sultan" },

	-- produce traits (Config/Traits)
	trait_oplosan = { id = "Oplosan", en = "Dodgy" },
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
	admin_close = { id = "Tutup", en = "Close" },
	admin_idle = { id = "Belum ada aksi.", en = "No actions yet." },
	admin_offline = { id = "Pemain sedang tidak online.", en = "Player is not online." },
	admin_failed = { id = "Gagal: %s", en = "Failed: %s" },
	admin_ready = { id = "Siap.", en = "Ready." },
	admin_auto = { id = "Auto", en = "Auto" },
	admin_cabai = { id = "Harga Cabai", en = "Chili prices" },
	admin_perf = { id = "Uji performa (lokal)", en = "Perf switches (local)" },
	admin_perf_tier = { id = "Tingkat visual: %s", en = "Fidelity tier: %s" },
	admin_perf_highlights = { id = "Highlight", en = "Highlights" },
	admin_perf_shadows = { id = "Bayangan", en = "Shadows" },
	admin_perf_bloom = { id = "Bloom", en = "Bloom" },
	admin_perf_decoration = { id = "Dekorasi medan", en = "Terrain decoration" },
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

	-- HUD
	hud_shop = { id = "Toko Bibit", en = "Seed Shop" },
	hud_close = { id = "Tutup", en = "Close" },
	hud_seed_count = { id = "%s x%s", en = "%s x%s" },
	hud_locked = { id = "Pangkat %s", en = "Rank %s" },
	hud_tip_cash = {
		id = "Uangmu. Dipakai untuk bibit, alat, dan sewa buruh.",
		en = "Your money. Spend it on seeds, tools and farm hands.",
	},
	hud_tip_sack = {
		id = "Karung: hasil panen yang kamu bawa / kapasitasnya.",
		en = "Sack: crops you carry / how many it holds.",
	},
	hud_tip_sus = {
		id = "Sus: kecurigaan polisi. Di 80, kamu bisa dirazia.",
		en = "Sus: police suspicion. At 80 you can be raided.",
	},
	hud_tip_namabaik = {
		id = "Nama Baik: reputasimu di desa. Naik kalau membantu tetangga.",
		en = "Nama Baik: your good name in the village. It rises when you help neighbors.",
	},
	hud_phone = { id = "HP", en = "Phone" },
	shop_buy = { id = "Beli %s (Rp %s)", en = "Buy %s (Rp %s)" },
	shop_buy_all = { id = "Semua %s (Rp %s)", en = "All %s (Rp %s)" },
	shop_needs_rank = { id = "Butuh pangkat %s", en = "Needs rank %s" },
	shop_sold_out = { id = "Habis", en = "Sold out" },
	shop_not_stocked = { id = "Tidak dijual", en = "Not stocked" },
	shop_restock_in = { id = "Restok %s", en = "Restock %s" },
	n_shop_restocked = { id = "Stok Toko Bibit sudah diisi ulang!", en = "The Seed Shop has been restocked!" },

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
	tool_gembor = { id = "Alat Siram", en = "Watering can" },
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
	tutorial_harvest = { id = "Tunggu tumbuh, lalu panen", en = "Wait for it to grow, then harvest" },
	tutorial_sell = { id = "Bawa hasil panen ke Pasar", en = "Bring your harvest to the Market" },
	tutorial_buy = {
		id = "Buka HP → Toko Bibit, beli bibit baru",
		en = "Open your Phone → Seed Shop and buy seeds",
	},
	tutorial_card_title = { id = "Panduan Juragan", en = "Village Guide" },

	-- prompts
	prompt_tile = { id = "Petak", en = "Plot tile" },
	prompt_plant = { id = "Tanam %s", en = "Plant %s" },
	prompt_harvest = { id = "Panen", en = "Harvest" },
	prompt_growing = { id = "Sedang tumbuh…", en = "Growing…" },
	prompt_buy_tile = { id = "Beli petak (Rp %s)", en = "Buy tile (Rp %s)" },
	prompt_pasar = { id = "Pasar", en = "Market" },
	prompt_sell = { id = "Jual hasil panen", en = "Sell harvest" },
	prompt_gelap = { id = "Tengkulak Gelap", en = "Black Market" },
	prompt_sell_gelap = { id = "Jual (harga gelap)", en = "Sell (black market)" },
	prompt_pakrt = { id = "Pak RT", en = "Pak RT" },
	prompt_bribe = { id = "Kasih uang rokok (Rp %s)", en = "Cigarette money (Rp %s)" },
	phone_bribe_title = { id = "Uang Rokok Pak RT", en = "Pak RT's Cigarette Money" },
	prompt_polisi = { id = "Polsek", en = "Police Post" },
	prompt_lapor = { id = "Lapor bukti", en = "Turn in evidence" },
	prompt_warung = { id = "Warung", en = "Warung" },
	prompt_warung_chat = { id = "Nongkrong", en = "Hang out" },
	prompt_motor = { id = "Motor", en = "Motorbike" },
	prompt_motor_ride = { id = "Naik", en = "Ride" },
	n_motor_ride = { id = "Gas! Lompat buat turun.", en = "Go! Jump to get off." },
	prompt_becak = { id = "Becak", en = "Becak" },
	prompt_becak_sit = { id = "Duduk", en = "Sit" },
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
		id = "Kata orang, tengkulak gelap bayarnya pakai uang dari kotak sabun.",
		en = "They say the black market keeps its cash in a soap box.",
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
		id = "Kabar burung: ada yang jual panen lewat jalan belakang.",
		en = "Rumor has it someone sells their harvest out the back.",
	},
	warung_rumor_5 = {
		id = "Tukang bakso lewat jam tiga. Kalau nggak lewat, berarti ada razia.",
		en = "The meatball cart passes at three. If it doesn't, there's a raid on.",
	},
	warung_rumor_6 = {
		id = "Proyek di ujung desa selesai tahun depan. Dari dulu juga tahun depan.",
		en = "The project at the edge of the village will be done next year. It has been next year for years.",
	},
	warung_rumor_7 = {
		id = "Katanya jalan desa mau diaspal lagi. Yang kemarin belum setahun, lho.",
		en = "They say the road is getting new asphalt again. The last lot isn't a year old.",
	},
	warung_rumor_8 = {
		id = "Ada yang pinjam di BayarLater buat bayar BayarLater. Pinter apa gimana, ya?",
		en = "Someone borrowed from BayarLater to pay BayarLater. Genius, or what?",
	},
	warung_rumor_9 = {
		id = "Durian Sultan itu baunya sampai kantor kecamatan. Yang datang malah petugas pajak.",
		en = "A Sultan durian can be smelled from the district office. The tax man came first.",
	},
	warung_rumor_10 = {
		id = "Cabai naik, semua ngeluh. Cabai turun, petaninya yang diam.",
		en = "Chili goes up, everyone complains. Chili goes down, only the farmers go quiet.",
	},
	warung_rumor_11 = {
		id = "Pak RT rapat terus. Rapatnya di mana, nggak ada yang tahu.",
		en = "Pak RT is always in a meeting. Where, nobody knows.",
	},
	warung_rumor_12 = {
		id = "Utang kopi di sini boleh. Yang nggak boleh itu lupa.",
		en = "You can owe me for coffee. You can't forget it.",
	},
	warung_vip = {
		id = "Kursi VIP: kopi tubruk + dangdut. Hidup Juragan!",
		en = "VIP seat: strong coffee and dangdut. Long live the Juragan!",
	},

	-- tile labels
	tile_ready = { id = "Siap panen!", en = "Ready!" },
	tile_ready_short = { id = "Siap!", en = "Ready!" },
	tile_hot = { id = "Laris %s", en = "Hot %s" },

	-- notifications
	n_planted = { id = "%s ditanam!", en = "%s planted!" },
	n_harvested = { id = "Panen %s! Bawa ke Pasar.", en = "Harvested %s! Take it to the market." },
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
	n_not_enough_cash = { id = "Uangmu kurang, Juragan.", en = "Not enough cash, boss." },
	n_no_seed = { id = "Bibit %s habis. Beli di Toko Bibit.", en = "Out of %s seeds. Buy more in the Seed Shop." },
	n_rank_locked = { id = "Butuh pangkat %s.", en = "Needs rank %s." },
	n_bought_seeds = { id = "Beli %s bibit %s.", en = "Bought %s %s seeds." },
	n_shop_not_stocked = { id = "%s tidak dijual hari ini.", en = "%s isn't in the shop today." },
	n_shop_stock = { id = "Stok %s tinggal %s.", en = "Only %s %s left in stock." },
	n_shop_sold_out = { id = "Stok %s habis. Tunggu restok.", en = "%s is sold out. Wait for the restock." },
	n_tile_bought = { id = "Petak baru dibeli!", en = "New tile bought!" },
	n_seed_floor = { id = "Tetangga kasih bibit padi.", en = "A neighbor gave you a rice seed." },
	n_sack_full = {
		id = "Karung penuh. Jual atau simpan ke gudang dulu.",
		en = "Your sack is full. Sell or store the harvest first.",
	},
	n_gudang_full = { id = "Gudang penuh.", en = "The storehouse is full." },
	n_gudang_nothing = { id = "Nggak ada hasil bersih yang bisa disimpan.", en = "No clean produce to store." },
	n_gudang_empty = { id = "Gudang kosong.", en = "The storehouse is empty." },
	n_gudang_deposit = { id = "%s hasil disimpan di gudang.", en = "%s items stored." },
	n_gudang_withdraw = { id = "%s hasil diambil dari gudang.", en = "%s items taken out." },
	n_tool_bought = { id = "%s dibeli: %s.", en = "Bought %s: %s." },
	n_tool_maxed = { id = "%s sudah maksimal.", en = "%s is already maxed." },
	n_worker_hired = {
		id = "Buruh tani bekerja %s menit. Upah Rp %s + Rp %s per hasil.",
		en = "Farm hand hired for %s minutes. Fee Rp %s + Rp %s per item.",
	},
	n_worker_busy = { id = "Buruhmu masih bekerja.", en = "Your farm hand is still working." },
	n_worker_harvested = {
		id = "Buruh memanen %s hasil. Upah Rp %s.",
		en = "Farm hand harvested %s items. Wage Rp %s.",
	},
	n_worker_unpaid = { id = "Uangmu habis. Buruh pulang.", en = "Out of cash. The farm hand went home." },
	n_worker_hired_auto = {
		id = "Auto-Panen aktif: buruh kerja tanpa upah.",
		en = "Auto-Harvest active: the farm hand works without a wage.",
	},
	n_crop_banjir = { id = "Banjir! Tanaman %s terendam.", en = "Flood! Your %s drowned." },
	n_crop_hama = {
		id = "Musim pancaroba, tanaman %s diserang hama!",
		en = "Pests got into your %s. Blame the changing season!",
	},
	n_crop_gagal = {
		id = "Tanaman %s gagal panen karena kekeringan El Niño!",
		en = "Your %s failed in the El Niño drought!",
	},
	n_tutorial_step = { id = "Langkah selesai: %s!", en = "Step complete: %s!" },
	n_tutorial_finished = {
		id = "Panen perdana beres! Selamat datang di dunia juragan.",
		en = "First harvest done! Welcome to the juragan life.",
	},
	n_rank_up = { id = "Naik pangkat: %s!", en = "Rank up: %s!" },
	n_still_growing = { id = "Belum siap, sabar ya.", en = "Not ready yet. Patience!" },
	n_welcome = { id = "Selamat datang di Desa Sukasogok!", en = "Welcome to Desa Sukasogok!" },
	n_too_far = { id = "Kejauhan. Dekati dulu.", en = "Too far away. Get closer." },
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
	n_gossip_2 = {
		id = "Pak RT: “Kebunmu subur ya. Subur banget.”",
		en = "Pak RT: “Your farm is doing well. Really well.”",
	},
	n_gossip_3 = {
		id = "Pak RT: “Tadi malam ada suara air. Punya siapa, ya?”",
		en = "Pak RT: “I heard water running last night. Whose, I wonder?”",
	},
	n_gossip_4 = {
		id = "Pak RT: “Saya cuma lewat. Lihat-lihat saja, kok.”",
		en = "Pak RT: “Just passing by. Just looking.”",
	},
	n_gossip_5 = {
		id = "Pak RT: “Rokok saya habis. Eh, nggak apa-apa, cuma cerita.”",
		en = "Pak RT: “I'm out of cigarettes. Oh, never mind, just saying.”",
	},
	n_letter = {
		id = "Surat Panggilan! Pak RT mau ngobrol. (Sus %s)",
		en = "Summons letter! Pak RT wants a word. (Sus %s)",
	},
	n_confiscated = { id = "%s hasil oplosan disita!", en = "%s hot crops confiscated!" },
	n_raid_came = { id = "OPERASI SAPU BERSIH!", en = "OPERATION CLEAN SWEEP!" },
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
		id = "VIRAL! Kamu dirazia. Amplop nggak bakal mempan.",
		en = "VIRAL! You're being raided. Bribes won't help.",
	},
	n_viral_case = {
		id = "Kasusmu viral, amplop nggak bakal mempan.",
		en = "Your case is viral, no envelope can help.",
	},

	-- bribe
	n_bribe_ok = { id = "Uang rokok diterima. Sus -%s. (Rp %s)", en = "Cigarette money accepted. Sus -%s. (Rp %s)" },
	n_bribe_cooldown = {
		id = "Pak RT lagi di belakang. Coba lagi nanti.",
		en = 'Pak RT is "out back". Try again later.',
	},

	-- evidence / reports
	n_recorded = { id = "Bukti direkam. Antar ke Polsek.", en = "Evidence recorded. Take it to the Police Post." },
	n_report_ok = { id = "Laporan diterima! +Rp %s, +%s Nama Baik.", en = "Report accepted! +Rp %s, +%s Nama Baik." },
	n_report_no_cash = {
		id = "Laporan diterima, tapi pelakunya sudah bokek.",
		en = "Report accepted, but the cheater is broke.",
	},
	n_report_cooldown = {
		id = "Kamu baru saja lapor. Tunggu sebentar.",
		en = "You just reported someone. Wait a moment.",
	},
	n_report_near = { id = "Lapor harus di Polsek.", en = "Reports must be made at the Police Post." },
	n_token_expired = { id = "Buktinya sudah kedaluwarsa.", en = "Evidence expired." },
	n_token_gone = { id = "Buktinya nggak sah.", en = "Invalid evidence." },
	n_got_token = { id = "Bukti tersimpan di HP!", en = "Evidence saved in your phone!" },

	-- items
	n_item_used = { id = "%s dipakai.", en = "%s used." },
	n_item_none = { id = "Kamu nggak punya %s.", en = "You don't have %s." },
	n_item_cooldown = { id = "%s belum bisa dipakai lagi.", en = "%s isn't ready yet." },
	n_item_blocked = { id = "%s tidak bisa dipakai sekarang.", en = "%s can't be used right now." },
	item_amplopPremium = { id = "Amplop Premium", en = "Premium Envelope" },
	item_jaminanKilat = { id = "Jaminan Kilat", en = "Express Bail" },
	item_karungBibit = { id = "Karung Bibit", en = "Seed Sack" },
	item_restockToko = { id = "Restok Toko", en = "Shop Restock" },
	item_rupiahKecil = { id = "Paket Rupiah Kecil", en = "Small Rupiah Pack" },
	item_rupiahSedang = { id = "Paket Rupiah Sedang", en = "Medium Rupiah Pack" },
	item_rupiahBesar = { id = "Paket Rupiah Besar", en = "Large Rupiah Pack" },
	pass_gudangBesar = { id = "Gudang Besar", en = "Big Storehouse" },
	pass_autoPanen = { id = "Auto-Panen", en = "Auto-Harvest" },
	pass_ordal = { id = "Ordal", en = "Ordal" },
	pass_extraPlot = { id = "Petak Tambahan", en = "Extra Tiles" },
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
	phone_tab_dekor = { id = "Dekorasi", en = "Decor" },
	phone_pinjol_title = { id = "Dana Kilat Desa", en = "Village Fast Cash" },
	phone_pinjol_owed = { id = "Utang aktif: Rp %s", en = "Current debt: Rp %s" },
	phone_pinjol_clear = { id = "Lunas, tidak ada pinjaman", en = "Debt-free, no active loan" },
	phone_tugas_login = { id = "Absen Harian (Hari %s/7)", en = "Daily Login (Day %s/7)" },
	phone_tugas_claim_login = { id = "Klaim Hadiah Harian", en = "Claim Daily Reward" },
	phone_tugas_claimed = { id = "Sudah diklaim", en = "Claimed" },
	phone_tugas_daily = { id = "Tugas Hari Ini", en = "Today's Tasks" },
	phone_tugas_claim = { id = "Klaim", en = "Claim" },
	phone_tugas_progress = { id = "%s/%s", en = "%s/%s" },
	task_harvest_any = { id = "Panen 10 tanaman apa saja", en = "Harvest 10 crops of any kind" },
	task_plant_padi = { id = "Tanam 5 bibit padi", en = "Plant 5 rice seeds" },
	task_sell_pasar = { id = "Jual 8 hasil panen ke Pasar", en = "Sell 8 crops at the Market" },
	task_water_crops = { id = "Siram tanaman 3 kali", en = "Water crops 3 times" },
	task_store_gudang = { id = "Simpan 5 hasil panen ke Gudang", en = "Store 5 crops in Storehouse" },
	n_debt_already_active = { id = "Lunasi dulu pinjaman yang lama!", en = "Pay off your current loan first!" },
	n_debt_limit_exceeded = { id = "Kebanyakan! Batas pinjamanmu Rp %s.", en = "Too much! Your loan limit is Rp %s." },
	n_debt_borrowed = {
		id = "Pinjaman cair: Rp %s (biaya Rp %s, total Rp %s)",
		en = "Loan approved: Rp %s (fee Rp %s, total Rp %s)",
	},
	n_debt_repaid = { id = "Bayar utang Rp %s. Sisa utang: Rp %s", en = "Repaid Rp %s. Remaining debt: Rp %s" },
	n_debt_cleared = { id = "LUNAS! Kamu bebas dari BayarLater.", en = "PAID OFF! You are free of BayarLater." },
	n_debt_seized = {
		id = "Penagih utang menyita hasil panen dari gudang senilai Rp %s! Sisa: Rp %s",
		en = "Debt collectors took Rp %s of crops from your storehouse! Still owed: Rp %s",
	},
	n_debt_overdue_warning = {
		id = "PERINGATAN: Pinjamanmu jatuh tempo! Segera lunasi.",
		en = "WARNING: Your loan is overdue! Pay it back now.",
	},
	n_debt_shamed = {
		id = "Penagih utang menyebar datamu ke seluruh desa! Nama Baik -%s.",
		en = "Debt collectors leaked your data to the whole village! Nama Baik -%s.",
	},
	n_debt_raid = { id = "Tidak bisa pinjam saat razia!", en = "You can't borrow during a raid!" },
	n_debt_spam = {
		id = "BayarLater: utangmu lewat jatuh tempo. Bayar sekarang!",
		en = "BayarLater: your loan is overdue. Pay now!",
	},
	n_debt_shamed_public = {
		id = "%s menunggak pinjol! Jangan ditiru.",
		en = "%s is dodging a BayarLater loan! Don't copy.",
	},
	n_debt_collector = { id = "Penagih utang menunggu di kebunmu.", en = "A debt collector is waiting at your farm." },
	debt_collector_tag = { id = "Penagih", en = "Collector" },
	n_login_already_claimed = {
		id = "Hadiah harian sudah diambil hari ini.",
		en = "Daily reward already claimed today.",
	},
	n_login_reward_cash = { id = "Hadiah absen: +Rp %s!", en = "Login reward: +Rp %s!" },
	n_login_reward_seeds = { id = "Hadiah absen: +%s bibit %s!", en = "Login reward: +%s %s seeds!" },
	n_login_reward_item = { id = "Hadiah absen: +%s %s!", en = "Login reward: +%s %s!" },
	n_task_completed = {
		id = "Tugas selesai! Klaim hadiahnya di HP.",
		en = "Task done! Claim the reward on your phone.",
	},
	n_task_claimed = { id = "Hadiah tugas: +Rp %s, +%s Nama Baik!", en = "Task reward: +Rp %s, +%s Nama Baik!" },
	phone_inventory = { id = "Isi Tas", en = "Inventory" },
	phone_gudang = { id = "Gudang %s/%s", en = "Storehouse %s/%s" },
	phone_gudang_deposit = { id = "Simpan semua", en = "Store all" },
	phone_gudang_withdraw = { id = "Ambil semua", en = "Take all" },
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
	kit_worker_sub = { id = "Merawat kebunmu %s menit", en = "Tends your farm for %s min" },
	kit_tool_plant = { id = "%s: kualitas tanam +%s%%", en = "%s: +%s%% planting quality" },
	kit_tool_grow = { id = "%s: tumbuh %s%% lebih cepat", en = "%s: grows %s%% faster" },
	kit_tool_sack = { id = "%s: karung +%s", en = "%s: sack +%s" },
	kit_tool_row = { id = "%s: tanam satu baris sekaligus", en = "%s: plants a whole row" },
	kit_worn = { id = "Sedang dipakai", en = "Wearing" },
	kit_loan_terms = {
		id = "Bayar Rp %s dalam %s menit, bunga %s%%/jam",
		en = "Pay back Rp %s in %s min, %s%% interest an hour",
	},
	kit_loan_active = { id = "Utang Rp %s, jatuh tempo %s", en = "Owe Rp %s, due in %s" },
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
		en = "Record a neighbor cheating to report them",
	},
	kit_no_growing_sub = { id = "Tanam bibit dulu di kebunmu", en = "Plant seeds on your farm first" },
	kit_no_neighbors_sub = {
		id = "Muncul saat pemilik kebun sebelah online",
		en = "Shows up when the farmers next to you are online",
	},
	kit_evidence_sub = { id = "Lapor sebelum %s menit habis", en = "Report within %s min" },
	n_cosmetic_bought = { id = "%s dibeli!", en = "%s bought!" },
	n_cosmetic_equipped = { id = "%s dipakai.", en = "%s equipped." },
	n_water_ok = { id = "Tanaman %s disiram. +%s Nama Baik.", en = "Watered %s's crops. +%s Nama Baik." },
	phone_help = {
		id = "Tips: curang itu cepat, tapi tetangga bisa ngerekam.",
		en = "Tip: cheating is fast, but neighbors can record you.",
	},

	-- minigames
	mg_mencangkul_title = { id = "MENCANGKUL", en = "HOEING" },
	mg_mencangkul_hint = { id = "Ketuk saat jarum di zona hijau", en = "Tap when the needle is in the green zone" },
	mg_babat_title = { id = "BABAT", en = "CUTTING" },
	mg_babat_hint = { id = "Tahan, lalu lepas di zona hijau", en = "Hold, release in the green zone" },
	mg_taps = { id = "%s / %s", en = "%s / %s" },
	mg_auto = { id = "Auto", en = "Auto" },
	mg_score = { id = "Kualitas: %s", en = "Quality: %s" },
	mg_plant = { id = "Tanam %s", en = "Plant %s" },
	mg_harvest = { id = "Panen %s", en = "Harvest %s" },

	-- raid overlay
	raid_breaking = { id = "BREAKING NEWS", en = "BREAKING NEWS" },
	raid_title = { id = "OPERASI SAPU BERSIH", en = "OPERATION CLEAN SWEEP" },
	raid_spectate_subtitle = {
		id = "Kebun tetangga digerebek. Kali ini bukan kamu.",
		en = "Your neighbor is getting raided. Not you, this time.",
	},
	raid_subtitle = { id = "Polisi Desa datang ke kebunmu!", en = "The Village Police are at your farm!" },
	raid_viral_title = { id = "VIRAL", en = "VIRAL" },
	raid_viral_subtitle = {
		id = "Videonya sudah tersebar. Amplop nggak mempan.",
		en = "The video is everywhere. No envelope will help.",
	},
	raid_choose = { id = "Apa yang kamu lakukan?", en = "What do you do?" },
	raid_fine = { id = "Bayar Denda\nRp %s", en = "Pay the Fine\nRp %s" },
	raid_amplop = { id = "Kasih Amplop\nRp %s (75%%)", en = "Slip an Envelope\nRp %s (75%%)" },
	raid_amplop_blocked = { id = "Amplop ditolak (VIRAL)", en = "Envelope refused (VIRAL)" },
	raid_wait = { id = "Polisi Desa sedang menuju kebunmu…", en = "The Village Police are on their way…" },
	raid_timeout = { id = "Kelamaan diam. Denda otomatis.", en = "You said nothing. That's a fine." },
	raid_outcome_denda = { id = "Denda lunas. Sus kembali ke 30.", en = "Fine paid. Sus is back to 30." },
	raid_outcome_amplop = { id = "Amplop berhasil. Razia bubar.", en = "Envelope worked. The raid disperses." },
	raid_outcome_amplop_fail = { id = "Amplop kurang tebal! Denda x1,5.", en = "Envelope too thin! Fine x1.5." },
	raid_outcome_jail = { id = "Kamu digelandang ke Pos Ronda.", en = "You're dragged to the Guard Post." },
	raid_skip = { id = "Lewati", en = "Skip" },
	raid_spectate_lower_third = {
		id = "BREAKING NEWS: Polisi Desa menggerebek kebun tetangga!",
		en = "BREAKING NEWS: the Village Police are raiding a neighbor!",
	},
	raid_lower_third = {
		id = "BREAKING NEWS: Polisi Desa menuju kebunmu!",
		en = "BREAKING NEWS: the Village Police are heading for your farm!",
	},

	-- Guide card: next goal after the tutorial (Shared/NextGoal)
	goal_card_title = { id = "Tujuan Berikutnya", en = "Next Goal" },
	goal_rank_money = { id = "Kumpulkan Rp %s / %s untuk naik ke %s", en = "Earn Rp %s / %s to reach %s" },
	goal_rank_tiles = { id = "Punya %s / %s petak untuk naik ke %s", en = "Own %s / %s tiles to reach %s" },
	goal_daily = { id = "Cek Tugas Harian di HP", en = "Check Daily Tasks on your phone" },

	-- Cabai banner with time left (Hud), and the untimed variant for admin-forced events
	hud_event_cabai_left = { id = "Harga cabai naik x%s · %s lagi", en = "Chili sells x%s · %s left" },
	hud_event_cabai_on = { id = "Harga cabai naik x%s", en = "Chili sells x%s" },

	-- Seed bar fallback when the player owns no seeds
	hud_buy_seeds = { id = "Beli bibit di Toko", en = "Buy seeds at the Shop" },

	-- First-session beat sheet (v2 PLAN §3.1)
	sus_explain = {
		id = "Tingkat 'Sus' (kecurigaan warga dan polisi desa) naik! Hati-hati kena razia.",
		en = "Your 'Sus' went up: the village and the police are getting suspicious. Watch out for raids!",
	},
	bayarlater_offer = {
		id = "BayarLater: Butuh modal kilat tanpa jaminan? Buka aplikasinya di HP!",
		en = "BayarLater: Need cash fast, no questions, no collateral? Open the app on your phone!",
	},
	scripted_raid_gossip = {
		id = "Kebun sebelah baru saja digerebek polisi desa! Hati-hati, jangan sampai giliranmu.",
		en = "The village police just raided the farm next door! Careful, you could be next.",
	},
	warung_rumour = {
		id = "Bisik-bisik di Warung Bu Tini: Tengkulak Gelap mau beli hasil panen tanpa tanya asal-usulnya…",
		en = "Whispers at Bu Tini's warung: the Black Market buys any harvest and never asks where it came from…",
	},
	ceremony_petani = {
		id = "Selamat! Kamu naik kelas jadi Petani. Garap terus kebunmu!",
		en = "Congratulations! You're a real Farmer now. Keep that plot growing!",
	},

	-- item 7 localization pass: player-facing labels that were hardcoded in client UI / world signs.
	-- Templates take the number (formatted with separators by Strings.get) or a display name.
	cash_label = { id = "Rp %s", en = "Rp %s" },
	gain_label = { id = "+Rp %s", en = "+Rp %s" },
	price_label = { id = "Rp %s", en = "Rp %s" },
	tag_juragan = { id = "Juragan", en = "Juragan" },
	tag_ordal = { id = "Ordal", en = "Ordal" },
	plot_empty = { id = "Kebun Kosong", en = "Empty Farm" },
	plot_owned = { id = "Kebun %s", en = "%s's Farm" },

	sign_balai = { id = "Balai Desa", en = "Village Hall" },
	-- item 209: hanging board over the DEFAULT-look Pasar entry, rendered from this key.
	sign_pasar_board = { id = "Pasar", en = "Market" },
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
