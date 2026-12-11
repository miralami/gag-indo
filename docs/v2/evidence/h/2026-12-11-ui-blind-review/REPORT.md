# Blind UI review by Sonnet, 2026-12-11

## Method

- The main session captured 14 screens in Studio Play: 10 at desktop size (1365x768) and 4 at phone
  size (iPhone 14 emulation, 749x389 pt). They are in `shots/`. The screens cover the HUD, the phone
  home, Report, Farm (top and scrolled), Loan, Quests, Cheat, Decor, the Seed Shop and the Village
  Board, plus at phone size the HUD, the phone home, Farm and the Seed Shop. The data is the dev
  profile.
- A Sonnet subagent reviewed the images with no project context. It was told not to open any code or
  docs and to separate observation from judgement. Every issue had to name a file, a location and the
  quoted text, with a severity and a confidence. The only context it had: this is a Roblox game UI,
  and the light-blue box is the test tool's selection highlight.
- The main session then checked the main claims against the screenshots. Those checks are recorded
  under "Verified" below. Point sizes are the reviewer's estimates from scaled screenshots.

## Scores (reviewer)

| Area | Score |
|---|---|
| Readability | 3/5 |
| Visual consistency | 3/5 |
| Clarity of actions | 2/5 |
| Phone usability | 2/5 |
| Overall polish | 2.5/5 |

## Issues (reviewer ids, severity, confidence)

| id | Sev | Conf | Screens | Issue | Verified |
|---|---|---|---|---|---|
| U1 | major | high | desktop_02 to 08 | The phone `<` back button covers the first letter of every page title (REPORT, FARM, LOAN, ...) | yes, zoom crop of desktop_03 |
| U2 | major | high | desktop_02, 03, 08 | Row text size jumps inside one list: "Hoe" is large while "Watering can" is small, "Premium Envelope" is smaller than "Express Bail", the "Buy (Rp 1,200)" button text is smaller than "Equip"/"Remove". Looks like TextScaled per row. | yes |
| U3 | minor | high | desktop_03 | Tool buttons repeat the name ("Watering can" / "Watering can · Rp 150") and wrap to two lines | yes |
| U4 | minor | high | desktop_03, 04 | Hard cut through text at the scroll edges (Market Prices header, Hand tractor button) | yes |
| U5 | major | high | desktop_04 | Market Prices shows "x1.00" for every crop, with no base price and no explanation | yes |
| U6 | major | medium | desktop_06 | Quest "Claim" buttons look active at 0/3, 0/5, 0/8; no visible disabled state | yes (look only; behaviour not checked) |
| U7 | major | medium | desktop_07 | Cheat page: "Dodgy Fertilizer - Rp 20" has no button, and "Cigarette money (Rp 100)" seems to belong to Water Theft. Grouping unclear, no explanation. | yes |
| U8 | polish | low | desktop_07, 02 | "Cheat" gives no warning of the risk before spending | opinion |
| U9 | major | high | desktop_02, 03, 06, 07, 09, 10 | Section headers use letter chips ("GD", "W", "T", "Rp", "?", "7", "B", "C", "!") that look like placeholders next to the illustrated app icons | yes |
| U10 | polish | medium | desktop_01 vs 02 | Dark navy home and cream sub-pages read as two themes | opinion |
| U11 | minor | high | desktop_01 to 08 | The open phone covers the Next Goal banner text | yes |
| U12 | polish | medium | desktop_01 to 08 | Hotbar peeks out under the phone frame | yes |
| U13 | minor | high | desktop_01 | 8 app icons use the top third; about 55% of the phone home is empty | yes |
| U14 | minor | medium | desktop_01, 02 | "EN" tile does not read as a language switch, and appears twice (HUD and phone header) | yes |
| U15 | minor | medium | desktop_01 to 08 | "EN" and "X" sit side by side with no gap: mis-tap risk | yes |
| U16 | major | high | desktop_09, phone_04 | Seed Shop "All (Rp …)" column runs under the right scroll edge | yes, zoom crop of desktop_09 |
| U17 | major | high | desktop_09 | Sugarcane row half-hidden under Close; "Needs rank Juragan" tiny; "[L]" unexplained | yes |
| U18 | minor | medium | desktop_09 | Disabled "-" button means nothing | yes |
| U19 | major | medium | desktop_09, phone_04 | "All (Rp N)" never shows the quantity; the player must divide | yes |
| U20 | minor | high | desktop_09, 10, phone_04 | Close button overlaps the list bottom instead of having its own footer | yes |
| U21 | minor | high | desktop_10 | Board empty state only says "No scores yet."; the "Sultan" and "Raided" tabs are not explained | yes |
| U22 | major | medium | desktop_09, 10, phone_01 | The Phone opener is a small dark tile with only tiny text "Phone", no icon | yes (an approved phone icon exists, IconMap slot `phone`) |
| U23 | minor | medium | phone_01 | Next Goal banner is about 37% of width and 14% of height on phone and covers a world label | yes |
| U24 | minor | medium | phone_01 | Siren and medal chips have no label | yes |
| U25 | polish | medium | phone_01 | "Locked: Sugarcane" text about 9 pt | estimate |
| U26 | major | medium | phone_02 | App labels about 7 to 8 pt on phone | estimate |
| U27 | polish | medium | phone_02, 03 | Status bar text about 6 pt | estimate |
| U28 | minor | low | phone_02 | X button about 38 pt, under the 44 pt touch guideline | estimate |
| U29 | major | high | phone_03 | Landscape Farm page: header and bottom band leave about half the height for content; only four items show and a button is cut mid-text | yes |
| U30 | minor | high | phone_03 | Blank cream band under the scroll area | yes |
| U31 | polish | low | phone_02 to 04 | The phone covers the joystick and jump button | cannot tell from stills |
| U32 | minor | high | phone_04 | Seed Shop shows four rows on phone; Close hides the fifth | yes |
| U33 | minor | medium | desktop_03, 08, 09 | Button colours carry no fixed meaning (green = store and buy, blue = take, borrow and equip) | yes |
| U34 | polish | high | desktop_01, 03 | "RP" in the HUD and "Rp" in panels; a comma as thousands separator in the English text | yes ("RP" comes from the all-caps display font) |
| U35 | polish | medium | desktop_08 | English labels mixed with "Peci", "Batik", "Sultan" without explanation | opinion (theme) |
| U36 | minor | medium | desktop_01 to 10 | The siren number drops from 6 to 1 across the shots with no label | yes (Sus decays over time) |

## First-time confusion (reviewer, top 5)

1. Seed Shop "All": the quantity is not shown.
2. Cheat page grouping.
3. Quest "Claim" buttons that look active at 0 progress.
4. Market Prices "x1.00" everywhere.
5. Unlabelled siren and medal chips, and a weak "Phone" opener.

## Not judged

Button behaviour, animation, sound, real-device text size (emulated), contrast ratios (judged by eye
only), portrait phones and tablets.

## Second review after the fixes (commit 6b1e11f)

Same 14 screens, captured the same way into `shots_after/`. The reviewer was a fresh Sonnet with the
same prompt word for word. It had no access to the first review or to the code. The main session made
the comparison below. Two runs of the same reviewer also vary in which minor points they raise and how
they rate them, so read the counts as indicative.

### Scores

| Area | Before | After |
|---|---|---|
| Readability | 3 | 3 |
| Visual consistency | 3 | 3 |
| Clarity of actions | 2 | 2.5 |
| Phone usability | 2 | 2.5 |
| Overall polish | 2.5 | 3 |
| Average | 2.5 | 2.8 |

### The first review's majors, in the second review

| First id | Issue | Second review | Result |
|---|---|---|---|
| U1 | back button covers the title | not raised | fixed |
| U9 | letter chips look like placeholders | not raised; "the icon set and tiles look finished" | fixed |
| U16 | Seed Shop right column clipped | not raised | fixed |
| U17 | Sugarcane row and "[L]" | "[L]" gone; a cut-off row is noted only as a weak scroll cue (polish) | fixed |
| U6 | Claim looks active at 0/N | "clearly muted, which is a good disabled signal" | fixed |
| U22 | weak Phone opener | "small but readable" (minor) | improved |
| U2 | text size jumps inside one list | not raised; two tool buttons still wrap to two lines (U10) | mostly fixed |
| U5 | Market Prices "x1.00" only | prices now shown; "(x1.00)" and the "-" trend mark still unexplained (U12) | partly fixed |
| U7 | Cheat grouping | the bribe has its own header; "Dodgy Fertilizer - Rp 20" still reads as a heading with no button (U16) | partly fixed |
| U19 | "All" has no quantity | quantity shown; what "All" buys is still unclear (U20) | partly fixed |
| U29 | landscape Farm too cramped | full button now visible, still about 3 rows (U33, U34) | partly fixed |
| U26 | small app labels on the phone | still major (U1) | not attempted |

### New in the second review (present before too, not raised the first time)

- "Use" buttons look active at x0 (U8). This is the same class as the Claim fix.
- The "Report" page shows Inventory and Evidence (U7), and the "Decor" page sells clothes (U19). These
  are naming questions.
- The Loan page shows a red "Borrow Limit" and gives no terms (U14). The Board tabs "Sultan" and
  "Raided" are not explained (U24). The siren and medal HUD chips have no label (U29). These need
  explanation text: they are design and content calls.
- On the phone the Seed Shop is cramped, and the phone bezel and home bar eat height (U34, U35).

### Not verified

The Dodgy Fertilizer header icon (slot `warning`) is blank in `shots_after/desktop_07.jpg`, even
though the asset is `Approved`. It may not have finished loading at capture time. Check it on the next
Play session.
