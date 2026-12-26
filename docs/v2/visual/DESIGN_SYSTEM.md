# UI design system (D44, 2026-12-26)

One look for every screen. The tokens are in `src/shared/Config/Visuals.luau` (`kit`), the parts in `src/client/UI/Kit.luau`. A new screen is
built from these; if a part is missing, add it to `Kit`, not to the screen. Specs: `hud_layout_spec`, `theme_bypass_spec`, `loading_spec`.

| Thing | Rule |
|---|---|
| Colours | One meaning each: green = buy or safe, yellow = reward or chosen, red = risk, cream = everything else, grey = locked. `Kit.boldColor` |
| Buttons | `Kit.button(kind)`. The old `Theme.button` now has the same shadow, outline and weight; do not use it for new screens |
| Close | `Kit.closeButton`, always the red X, always top right |
| Text | Nunito SemiBold and up; LuckiestGuy only for titles. Never under 12 px, never cut off: the box grows |
| Outline, shadow | Ink 2 px; shadow 3 px straight down, no blur |
| Corners | Panel 16, card 12, button 10, pill round |

**Where things stand while one plays** (`shared/HudLayout`): money, Sus and Nama Baik in the top strip beside Roblox's own buttons, the bag and the phone at its
right end (`UI/Topbar`); what to do now at the left; notices at the right; seeds as a hotbar at the bottom, strength as a thin line over it; run beside jump.

**Roblox's own buttons lie over everything.** Screen captures in Studio do not show them, which is how the money got under them on a real phone (BUG-060). Use
`TopbarSafeInsets` or `CoreUISafeInsets`; a full-screen window measures `GuiService:GetGuiInset()`.

The bag keeps its dark wood (it was built from the owner's references); its title, X, icons and slots follow the rules above.
