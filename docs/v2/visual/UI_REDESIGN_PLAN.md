# UI redesign plan (2026-12-11)

**Status:** approved 2026-12-11 (all five recommendations, DECISIONS.md D20); in progress.

**Sources:**

- The second blind review by Sonnet, average score 2.8/5 (`docs/v2/evidence/h/2026-12-11-ui-blind-review/REPORT.md`).
- A Sonnet redesign brief written from the same 14 screenshots.
- The v3 mockups already in `docs/v2/visual/mockups/` (pass 3, 2026-11-15). The game never implemented them.

**Target:** every axis of the same blind review at 4.5 or higher, average 4.8 or higher. The scale tops out
at 5. "10" is read as "best score on every axis".

## Why the UI sits at about 3/5

These are root causes in the system, not single bugs. Each one shows up in many screens, so fixing
screens one by one will not move the score much.

1. **The phone shell costs space and gives nothing back.** On desktop, a portrait phone uses about 25%
   of the window width. In phone landscape, the bezel, fake status bar and home bar take about 20% of the
   height, so the Farm page shows 2.5 to 3 rows. Every action also needs two taps: home grid, then page.
2. **There is no type hierarchy.** Body text, button labels and captions sit within one or two steps of
   each other. The display font goes on every header, so nothing stands out.
3. **Colour has no meaning.** The same colour means different things on different screens:
   - Green is used for Store, Buy and Buy cosmetic.
   - Blue is used for Take, Borrow and Equip.
   - Gold is used for Hire, Claim and the bribe.
   - Red is used for Close and for Remove.
   So the player cannot learn what a colour means, and the risky action (the bribe) does not look risky.
4. **There is no shared list row.** Every list is built differently. Crops, tools and items show as
   words, even though an approved icon set exists.
5. **Buttons are full-width slabs.** The biggest button on a panel is often Close (the Seed Shop and the
   Board). Disabled and locked buttons look like normal ones in another shade.
6. **Chrome is duplicated and collides.** EN appears both in the HUD and in every header. The Next Goal
   banner covers the top right of the phone view.
7. **Mechanics have no explanation.** The Sus and medal chips have no label. Nobody explains "x1.00".
   Loans show no terms. Cheats show no risk. Empty states are bare sentences.
8. **One layout serves every screen size**, so the phone gets the worst of it.

## Mockups vs. brief

The v3 mockups already solve 3, 4, 6 and 7 on paper:

- a Sus meter with "dari 100, razia di 80";
- price rows with trend arrows and an x2 badge;
- a seven-day streak that shows each day's reward;
- cheat rows that show their Sus cost;
- seed cards with their stock and the rank they need;
- dashed outlines on locked cards;
- a bottom bar with Beranda and Tutup.

They are portrait only, and they keep the phone.

The Sonnet brief goes further on structure:

- **Panel:** drop the phone shell. Use one panel with a left tab rail for every screen: 660x365 pt on a
  landscape phone, 880x560 on desktop.
- **Tabs:** merge the 8 apps into 5 tabs: Farm, Shop, Goals, Money and Shady (Curang).
- **List row:** one component with icon, title, subtitle, value and action.
- **Buttons:** one colour means one thing.
- **Type scale:** a new one with a 12 pt floor.
- **Close:** a fixed X in the header, never a red bar at the bottom.

**Recommended merge:** keep the "HP Juragan" identity (the name, the app icons and the chat feel),
because the satire lives there and ART.md §8 asks for it. Keep the mockup look. On landscape phones and
desktop, show the HP as a full-height paper panel, with the app icons as a tab rail instead of a phone
in a bezel. Keep the phone frame only for portrait, where it fits.

## Decisions for the designer

| # | Question | Options | Recommendation |
|---|---|---|---|
| D-UI1 | Phone shell on a landscape phone and on desktop | A. keep the phone mock-up; B. full-height panel with an app rail, HP identity kept; C. a generic menu, no HP identity | **B** |
| D-UI2 | Type scale (today locked at 28/18/13/11 in ART.md §8 and `visuals_spec`) | keep it; or the brief's scale: phone 22/16/15/14/12, desktop 30/22/18/16/14, floor 12 pt | the brief's scale |
| D-UI3 | Button colours | the brief: rice green = primary, kunyit gold = reward only, genteng = risky/illegal, paper + ink = secondary, X icon to close; the mockup: kunyit gold = primary buy | the brief, because gold then means "money in" |
| D-UI4 | 8 apps to 5 tabs | keep 8 tabs; or merge to Farm, Shop (seeds, tools, decor), Goals (login, quests, board), Money (loan), Curang (cheats, bribe, Lapor) | 5 tabs |
| D-UI5 | EN toggle | stay in the HUD and the headers; or move into a settings gear in the panel header (language already follows the locale) | settings gear |

## Specs (Sonnet brief, condensed)

### Type scale

The game's text sizes, phone landscape vs. desktop:

| Role | Font | Phone landscape | Desktop |
|---|---|---|---|
| Panel title | display | 22 | 30 |
| Section header | display | 16 | 22 |
| Row title | Nunito Bold | 15 | 18 |
| Body | Nunito | 14 | 16 |
| Button | Nunito ExtraBold | 15 | 18 |
| Caption | Nunito SemiBold | 12 | 14 |
| HUD number | display | 18 | 24 |

The display font is used only for panel titles and section headers. Numbers follow the locale: the
Indonesian version writes "Rp 1.500", the English version "Rp 1,500".

### Spacing and sizes

The grid is 4 pt.

| Item | Phone | Desktop |
|---|---|---|
| Panel | 660x365 | 880x560 |
| Header | 48 | 64 |
| Rail | 76 | 200 |
| Row height | 56 | 72 |
| Row gap | 8 | 12 |
| Section gap | 16 | 24 |
| Button height | 44 minimum | 52 |
| Row icon | 40 | 52 |

Shapes and depth:

- **Corner radius:** panel 16, card 12, button 10 to 12, pill fully rounded.
- **Outline:** 2 pt ink.
- **Shadow:** a hard shadow with no blur, 3 pt.
- **Pressed button:** moves down 2 pt.
- **Focus:** a 3 pt kunyit ring.

### Buttons

| Type | Fill | Use |
|---|---|---|
| Primary | padi | one safe, productive action per section (Buy, Store all, Equip, Plant) |
| Reward | kunyit | collect something earned (Claim at 100%, daily login) |
| Secondary | kertas + ink outline | neutral (Take all, Use, Unequip, tabs) |
| Risky | genteng | anything with a downside (cheat, bribe, steal, borrow), always with a risk chip |
| Close | 44 px paper circle, X | always top right of the header; no bottom close bar |
| Disabled | 55% opacity, no shadow | always with a reason in the row ("Need Rp 40 more", "0/3") |
| Locked | dashed outline, lock icon | names the unlock condition ("Pangkat Juragan") |

Labels are verbs only. Prices go in the value column, never inside the button text.

### List row

```
[icon 40] [title 15 bold         ] [value 15, right] [action 92x44]
          [subtitle 12, one line ] [caption 12     ]
```

Every list uses this row: tools, prices, quests, seeds, decor, items and the board. A thin stripe on the
left marks the state: gold = claimable, green = owned, genteng = risky.

### HUD on a landscape phone

- **Stat pills:** four pills, 36 pt high: Rp, sack (with a fill bar), Sus (with pips) and Nama Baik.
  Tapping one opens a one-line explanation. A 12 pt caption sits under each pill for the first three
  sessions.
- **Goal:** a one-line chip, 28 pt high and at most 260 pt wide, with a progress bar. It replaces the
  banner.
- **Menu button:** 56x56, top right, with a badge dot when something is claimable.
- **Hotbar:** 64x64 slots. A locked slot shows a lock and its condition, not the sentence
  "Locked: Sugarcane".
- **Thumbsticks:** the bottom corners stay free for them.

### Explaining mechanics inline

- **Price trend:** a chip (Normal, +12% with an up arrow, -18% with a down arrow) replaces "x1.00".
- **Risk:** a chip with three levels, plus "Caught 20%". A popover gives the consequence
  ("If caught: +2 Sus").
- **Quests:** a progress bar and a reward chip.
- **Loans:** "Repay Rp 413 in 3 days (+10%)" before the Borrow button.
- **Empty states:** a 64 pt icon, a reason line and a button that leads to a next step.
- **Info popover:** an "i" icon opens it, at most 240 pt wide and 90 characters, with `id` and `en` text.

## Work order

Each phase ends with Studio screenshots, the same blind review and a commit.

| Phase | Work | Size | Expected effect |
|---|---|---|---|
| 1 | Tokens: type scale, spacing, radius, button types and states in `Visuals`/`Theme` (after D-UI2, D-UI3) | S | readability, consistency |
| 2 | List-row component; move every list in the phone and the Seed Shop onto it, with crop, tool and item icons | M | readability, consistency, polish |
| 3 | Panel with app rail on landscape and desktop (after D-UI1, D-UI4); X in the header; no bottom close bars | L | phone usability, clarity |
| 4 | HUD: stat pills with explanations, goal chip, menu button, hotbar locks; EN moves into settings | M | phone usability, clarity |
| 5 | Inline explanations: price trend, risk chips, quest bars, loan terms, empty states, info popovers (new `Strings` keys in `id` and `en`) | M | clarity |
| 6 | Feedback: pressed state, 160 ms open, 80 ms tab switch | S | polish |

Phase 4 also has to handle two audit findings from 2026-12-11:

- the clock in the bold top strip floats small in the middle;
- the old HUD chips peek out beside the panel on landscape phones.

## How to prove it

1. **Blind review.** Run the same 14 screens through the same blind review: every axis at 4.5 or more.
2. **Studio audit script.** Every visible button is at least 44x44. No text is under 12 pt on the phone
   or under 14 pt on desktop. Each button colour maps to exactly one type.
3. **Tests.** Five-player first-time tasks on a real phone. Run the glance test at the HUD. Check that
   at least 5 rows show in every list at 749x389. Do a pass in Indonesian, where no button text may be
   cut.
