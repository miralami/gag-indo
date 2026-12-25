--!strict
-- Kabar: how urgent each notice of the game is (client UI/Kabar shows them all in one column). Keys are those of Strings.
--
--   bahaya   you lose something if you do nothing: red, on top, stays longest
--   penting  something to act on or to be proud of
--   untung   money or goods came in
--   gagal    the thing you pressed did not work, and why
--   kabar    the rest

export type Level = "bahaya" | "penting" | "untung" | "gagal" | "kabar"

local Kabar = {}

Kabar.order = { bahaya = 1, penting = 2, untung = 3, gagal = 4, kabar = 5 } :: { [string]: number }
Kabar.seconds = { bahaya = 9, penting = 6, untung = 3.5, gagal = 3, kabar = 3.5 } :: { [string]: number }
Kabar.icons =
	{ bahaya = "sus", penting = "reputation", untung = "cash", gagal = "lock", kabar = "report" } :: { [string]: string }

local LEVELS: { [string]: { string } } = {
	bahaya = {
		"n_patroli_caught",
		"n_debt_overdue_warning",
		"n_debt_collector",
		"n_debt_raid",
		"n_debt_seized",
		"n_letter",
		"n_viral",
		"n_viral_case",
		"n_recorded",
		"n_raid_jail",
		"n_raid_fine",
		"n_raid_amplop_fail",
		"n_confiscated",
		"n_crop_banjir",
		"n_crop_gagal",
		"n_crop_hama",
		"n_pesanan_late",
	},
	penting = {
		"n_patroli_coming",
		"n_gossip",
		"n_sus_up",
		"n_knalpot",
		"n_rank_up",
		"n_syukuran",
		"n_capek",
		"n_fate_langka",
		"n_fate_sultan",
		"n_almanak_page",
		"n_task_completed",
		"n_tutorial_finished",
		"n_garasi_bought",
		"n_garasi_fitted",
		"n_mesin_bought",
		"n_lahan_bought",
		"n_worker_unpaid",
		"n_mancing_rare",
		"n_panjat_win",
		"n_debt_shamed",
		"n_debt_shamed_public",
		"n_jemuran_dry",
		"n_raid_amplop_ok",
		"n_raid_over",
	},
	untung = {
		"n_sold",
		"n_sold_gelap",
		"n_lapak_sold",
		"n_ikan_sold",
		"n_bongkar",
		"n_pesanan_done",
		"n_login_reward_cash",
		"n_login_reward_item",
		"n_login_reward_seeds",
		"n_task_claimed",
		"n_balap_win",
		"n_report_ok",
		"n_debt_borrowed",
		"n_bibit_order",
		"n_bought_seeds",
	},
	gagal = {
		"n_too_far",
		"n_not_enough_cash",
		"n_rank_locked",
		"n_sack_full",
		"n_gudang_full",
		"n_gudang_nothing",
		"n_gudang_empty",
		"n_no_seed",
		"n_still_growing",
		"n_nothing_to_sell",
		"n_hot_pasar",
		"n_lapak_closed",
		"n_shop_not_stocked",
		"n_shop_sold_out",
		"n_shop_stock",
		"n_busy",
		"n_bribe_cooldown",
		"n_item_blocked",
		"n_item_cooldown",
		"n_item_none",
		"n_steal_cooldown",
		"n_steal_fail",
		"n_report_cooldown",
		"n_report_near",
		"n_report_no_cash",
		"n_not_neighbor",
		"n_tool_maxed",
		"n_mesin_maxed",
		"n_mesin_need_vehicle",
		"n_worker_busy",
		"n_makan_no_fish",
		"n_makan_jeda",
		"n_syukuran_none",
		"n_garasi_not_yours",
		"n_angkot_missed",
		"n_angkot_full",
		"n_balap_busy",
		"n_bibit_none",
		"n_pesanan_nothing",
		"n_mancing_early",
		"n_mancing_late",
		"n_jemuran_other",
		"n_jemuran_wait",
		"n_jemuran_nothing",
		"n_lahan_other",
		"n_oplosan_fail",
		"n_debt_already_active",
		"n_debt_limit_exceeded",
		"n_token_gone",
		"n_token_expired",
		"n_login_already_claimed",
		"n_lomba_late",
	},
}
local ICONS: { [string]: string } = {
	n_sack_full = "sack",
	n_gudang_full = "lumbung",
	n_gudang_deposit = "lumbung",
	n_gudang_withdraw = "sack",
	n_bought_seeds = "seed",
	n_bibit_order = "seed",
	n_no_seed = "seed",
	n_planted = "seed",
	n_harvested = "sabit",
	n_worker_harvested = "worker",
	n_worker_hired = "worker",
	n_rank_up = "trophy",
	n_syukuran = "trophy",
	n_panjat_win = "trophy",
	n_panjat_news = "trophy",
	n_balap_win = "trophy",
	n_garasi_bought = "pikap",
	n_garasi_fitted = "tools",
	n_angkot_on = "clock",
	n_angkot_off = "cash",
	n_mancing_got = "ikan",
	n_mancing_rare = "ikan",
	n_ikan_sold = "ikan",
	n_mesin_bought = "traktor",
	n_lahan_bought = "tanah",
	n_tile_bought = "slot",
	n_task_completed = "quest",
	n_debt_collector = "debt",
	n_debt_overdue_warning = "debt",
	n_debt_borrowed = "debt",
	n_bongkar = "pikap",
	n_too_far = "report",
	n_sus_up = "sus",
	n_knalpot = "sus",
	n_gossip = "report",
	n_patroli_coming = "mandor",
	n_worker_unpaid = "worker",
	n_not_enough_cash = "cash",
	n_crop_hama = "warning",
	n_crop_banjir = "air",
}

local levelOf: { [string]: string } = {}
for level, keys in LEVELS do
	for _, key in keys do
		levelOf[key] = level
	end
end
Kabar.levelOf = levelOf
Kabar.iconOf = ICONS

function Kabar.level(key: string): string
	return levelOf[key] or "kabar"
end

function Kabar.icon(key: string): string
	return ICONS[key] or Kabar.icons[Kabar.level(key)]
end

return Kabar
