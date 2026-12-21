# Juragan Desa — Current Status

> Reconciled and hard-cleaned on 2026-12-21 / 2026-12-22.
> Full pre-cleanup backup: `C:\Users\Sena\Documents\GitHub\gamereversetest_backup_2026-12-21`

## Where the game actually is

- **Core gameplay (v2 M0–M2):** Done and covered by tests — 12 crops, rarity tiers (`biasa` → `sultan`), traits, Almanak, seasons, deterministic seed shop, Pasar supply/demand, tools, gudang, buruh tani, Sus/raid/bribe/Pos Ronda/Lapor loop, DataStore schema v3 migration, and F2 admin panel.
- **Map v1.1 (`JuraganMap`):** Wired up on Nov 25 (`6b32bec`) — old `Greybox` no longer builds in Play; prompts, NPCs, plots, and raid cameras are placed on `JuraganMap`.
- **Audio & icons:** Done — 7 REAPER sound beds and 38 uploaded sounds/icons approved and seen loading in Play (Dec 11).
- **UI Redesign (Dec 11–15):**
  - Phases 1–3 (unified 5-tab phone panel) and Toko "Pasar Pagi + bold": seen in Studio (desktop & phone).
  - **HUD Phase 4 (`8ddaa65`):** seen working in Studio on Dec 14 (bold stat pills, one-line Next Goal, red dot on Phone button, locked slots with padlocks, EN toggle removed).
  - **Toko v9.1 (`42679ea`):** tested in Studio on Dec 14; found 1 bug — featured card (Chili) turned solid yellow because `PickRing` rendered on top of the card body.

## Uncommitted edits kept intact

- `src/client/UI/Kit.luau` — **Keep.** The 5-line fix for the Toko v9.1 `PickRing` bug (moves `PickRing` behind the card body as a sibling on `cell`). Needs one quick Studio re-check in Play.
- `assets/blender/pasar_gelap_blockout.blend` & `.blend1` — modified Blender blockout.
- `assets/blender/export/lengkap.fbx` — untracked FBX export.
- `docs/improvements/Tips 3d model.txt` — untracked notes.

## Full cleanup results (Before → After)

| Folder | Before | After |
|---|---|---|
| `docs/` | 1,853 files (408.06 MB) | **84 files (9.91 MB)** |
| `src/` | 353 files (2.76 MB) | **172 files (1.21 MB)** |
| `tests/` | 267 files (2.05 MB) | **130 files (0.89 MB)** |
| `tools/` | 97 files (1.34 MB) | **22 files (0.61 MB)** |

Also removed:
- **179 unreachable LookDev/ModelMap files** + their 74 `pcall(require, ...)` lines in `Main.server.luau` and `Main.client.luau` (kept only the 18 modules still referenced by live world/map code and `ShippingLookR7`).
- **75 one-off `tools/studio/check_*.luau` scripts** and `src/server/_CheckTmp/`.
- **137 LookDev/review specs** (deregistered from `tests/run.luau`) and **13 orphaned `Strings.luau` keys**.
- **Agent/root clutter:** `.claude/`, `.opencode/`, `.impeccable/`, `shots/`, `commitlog.txt`.
- **Preserved:** `assets/` untouched, `JuraganDesa.rbxl` untouched, `docs/v2/visual/art/ASSET_MANIFEST.md`, `docs/v2/plan/`, `docs/testing/`, `docs/v1/`.

## Verification (all green)

- `lune run tests/run.luau` → **2,141 passed** (~8.5s, down from ~36s)
- `selene src` → **0 errors, 0 warnings, 0 parse errors**
- `rojo build` → **exit 0** (`JuraganDesa.rbxl` left untouched)

## Next 2 steps to resume

1. **Play in Studio** and verify the Toko v9.1 featured card (Chili) shows a gold ring *behind* the card instead of solid yellow.
2. **Commit & push** when you're happy with the cleaned repo and Blender/notes files.
