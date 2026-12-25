# Docs index

Start with [STATUS.md](../STATUS.md). Open anything here only when the task needs it. **Live** docs are kept
current. **Snapshot** docs were true on their date: check them before relying on them. **Archive** is history.

## Live

| File | What it answers |
|---|---|
| [WORKFLOWS.md](WORKFLOWS.md) | How each kind of thing is made here, who decides, which tool: read first |
| [v2/plan/MASTER_PLAN.md](v2/plan/MASTER_PLAN.md) | Direction, MVP, quality bar, gates, definition of done |
| [v2/plan/DECISIONS.md](v2/plan/DECISIONS.md) | What the designer has decided |
| [v2/plan/CORE_LOOP.md](v2/plan/CORE_LOOP.md) | The farm as a tycoon (D33): what the owner fixed, options, questions for Ragun |
| [v2/plan/PLAN.md](v2/plan/PLAN.md) | Feature reference, v2.0 to v2.3 |
| [v2/plan/MAP_REVIEW.md](v2/plan/MAP_REVIEW.md) | Our map against the reference, and a proposed layout; not approved |
| [v2/plan/TARGET_GAME.md](v2/plan/TARGET_GAME.md) | The owner's reference game, analysed; not scope until decided |
| [v2/plan/FUTURE.md](v2/plan/FUTURE.md) | Proposed later features, beyond the MVP: assumptions, formulas, order |
| [v2/plan/TECH.md](v2/plan/TECH.md) | Saves, state, map tags, LiveConfig, systems, tests |
| [v2/plan/TOOLS.md](v2/plan/TOOLS.md) | Asset pipeline, upload routes, licences |
| [v2/plan/ANALYTICS.md](v2/plan/ANALYTICS.md) | Events and the questions they answer |
| [v2/visual/VISUAL_MASTER_PLAN.md](v2/visual/VISUAL_MASTER_PLAN.md) | Look direction, the ten layers, budgets; wins over ART on look (D14) |
| [v2/visual/art/ICONS.md](v2/visual/art/ICONS.md) | Icons: prompts, tools, what waits for the owner |
| [v2/visual/ART.md](v2/visual/ART.md) | Palette, UI kit, NPC caricature rules |
| [v2/visual/UI_REDESIGN_PLAN.md](v2/visual/UI_REDESIGN_PLAN.md) | UI redesign specs and work order (D20) |
| [v2/visual/DAY_CYCLE.md](v2/visual/DAY_CYCLE.md) | The eight phases of the day (D19) |
| [v2/visual/OBSERVER_BRIEF.md](v2/visual/OBSERVER_BRIEF.md) | How to judge a screenshot, what the designer rejects |
| [v2/visual/art/ASSET_MANIFEST.md](v2/visual/art/ASSET_MANIFEST.md) | Every asset: slot, source, licence, ID |
| [v2/visual/CONTRAST_AUDIT.md](v2/visual/CONTRAST_AUDIT.md), [TEXT_MIN_AUDIT.md](v2/visual/TEXT_MIN_AUDIT.md) | UI audits that specs read: change them together with the spec |
| [testing/README.md](testing/README.md) | The three test layers |
| [testing/BUGS.md](testing/BUGS.md) | Open bugs |
| [testing/AUDIT_2026-12-23.md](testing/AUDIT_2026-12-23.md) | Whole-game audit: mechanics, economy, tech, phone UI |
| [testing/GATE1.md](testing/GATE1.md), [DESIGNER_GATE1.md](testing/DESIGNER_GATE1.md) | Gate 1 rows, and the designer's part of them |
| [testing/HARNESS.md](testing/HARNESS.md) | Driving a Studio playtest |
| [testing/PHONE_TEST.md](testing/PHONE_TEST.md), [Q6_PUBLISHED_PLACE.md](testing/Q6_PUBLISHED_PLACE.md) | Phone test place, persistence test |
| [testing/STREAMING_AUDIT.md](testing/STREAMING_AUDIT.md) | What StreamingEnabled would break |
| [v2/qa/PLAYTEST_CASES.md](v2/qa/PLAYTEST_CASES.md), [testing/runs/TEMPLATE.md](testing/runs/TEMPLATE.md) | Manual cases and the run sheet |
| [SETUP.md](SETUP.md) | Setting up a new machine |

## Snapshots

| File | Date |
|---|---|
| [v2/plan/BALANCE.md](v2/plan/BALANCE.md), [LOCALIZATION.md](v2/plan/LOCALIZATION.md) | 2026-11-19 |
| [v2/plan/LAUNCH.md](v2/plan/LAUNCH.md), [v2/qa/SECURITY_AUDIT.md](v2/qa/SECURITY_AUDIT.md), [PERF_AUDIT.md](v2/qa/PERF_AUDIT.md), [FTUE_AUDIT.md](v2/qa/FTUE_AUDIT.md) | 2026-11-12 |
| [testing/CODE_AUDIT.md](testing/CODE_AUDIT.md), [v2/qa/PLAYTEST_PLAN.md](v2/qa/PLAYTEST_PLAN.md) | November 2026 |
| [v2/visual/UI_THEME_AUDIT.md](v2/visual/UI_THEME_AUDIT.md) | 2026-11-22 |
| [v2/visual/KAMPUNG_VEGETATION.md](v2/visual/KAMPUNG_VEGETATION.md), [TERRAIN_BRIEF.md](v2/visual/TERRAIN_BRIEF.md) | 2026-11-20 |
| [improvements/](improvements/) | Outside audit, tutorial notes and reference photos, November 2026 |

## Archive

- [v2/archive/](v2/archive/): the old tracker, work queues, LookDev candidates and verdicts, review rounds,
  closed bugs, handoffs. `.ignore` keeps it out of default searches; use `rg --no-ignore` to include it.
- [v1/](v1/): the first design and tech docs. TECH.md still holds the v1 ground rules that v2 builds on.
- Anything older, including `v2/evidence/`: `git show 42679ea:<path>`.

## Adding a doc

Prefer editing a file above. Current state goes in `STATUS.md`, a decision is a row in `DECISIONS.md`, proof
goes in `v2/evidence/`. A new file needs a row here in the same commit; a finished one moves to `v2/archive/`.
