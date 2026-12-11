# Toko v9.1 (plank cards), 2026-12-12

Status: `UNVERIFIED`. Built and tested in Lune, but not seen in Studio: no Studio instance was
connected (`list_roblox_studios` returned none). This folder has no screenshots yet.

Source: `docs/v2/visual/mockups/menu_v9_1_toko.html` (designer pick, brief relayed by the design
session).

## Built

- **Tokens:** `Visuals.kit.bold.colors` gained the v9.1 values: `paper`, `cardBody`, `plank`,
  `plankLocked`, `lockedBody`, `pickBody`, `pickRing`, `pickBorder`, `up`, `short`, `closed`,
  `infoInk`, `bamboo`, `bambooDeep`, `batik`, `batikDeep`. The button colours stay as decision A.
- **`Kit.plankCard`:**
  - a wooden plank with the outlined name;
  - a fixed 22 px badge lane on every card (empty when there is no badge);
  - an icon circle;
  - one info line: a coin with "jual ±N" from `sellPrice × market multiplier`, then a clock with
    `growSeconds`;
  - a 44 px button that carries the coin and the price;
  - text is never rotated. Only the backing shadow tilts, by ±1°.
- **States**, told apart by icon, shape and text, not by colour alone:
  - **buy:** green 3D button.
  - **short:** "kurang Rp X" badge with the cash icon, and a flat button with no shadow.
  - **closed:** dark "Habis" or "Tidak dijual hari ini" badge, with a flat "BUKA m:ss" or "TUTUP"
    button.
  - **locked rank:** blue plank and body, a dark crop silhouette with a padlock, the note "naik
    pangkat untuk membuka", and "TERKUNCI".
  - **price up:** gold "+N%" badge. It can be combined with buy.
- **Bu Warung's pick:** a gold ring and a star badge on one card. The logic picks the best profit per
  minute among affordable, stocked, unlocked seeds. Her line names the pick and the nearest seed the
  player cannot afford yet, with the shortfall. All of it is computed, none of it is fixed text.
- **Grid:** 3 columns on a landscape phone, 4 on desktop.
- **Chrome:**
  - paper background instead of the green field;
  - a bamboo frame on the panel edge only (gradient);
  - a batik ribbon under the strip made of plain alternating stripes. It is generic and geometric:
    no Parang, no Kawung.
- **New icon:** a clock (`tools/icon_draw.py`, asset 77327399428578).

## Not done, or done differently (safe defaults)

- **No struck-through seed price (34 → 48).** Seed costs never change in the game; only the sell
  price moves. A rising market shows as the "+N%" badge only.
- **"BUKA BESOK" is not used.** The shop restocks every 180 s, so the button shows the real restock
  time ("BUKA 1:20").
- **Weave texture:** the background has none, and its ~90% transparent version is not done.
- **Bamboo knots and rope corners** are not drawn.
- **Tugas and Uang** have not been converted to v9.1 yet. The brief asks for one screen per run.
- **Curang** is untouched.
- **Phase 4 (HUD)** from 8ddaa65 is still `UNVERIFIED` in Studio too.

Tests: `lune run tests/run.luau` 3333 passed. `selene src`: 0 errors, 0 warnings. stylua run on
`Kit.luau` and `Phone.luau`.
