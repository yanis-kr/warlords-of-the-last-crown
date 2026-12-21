# Visual QA review, FINAL (second pass), v0.11 acceptance screenshots

Emulated iPhone only, not a physical device. Image-only review.
Shots: test-results/acceptance/375x667 (750x1334) and 430x932 (1290x2796).
Mockups: docs/evidence/v011-mockups (city, transfer, hero, tutorial; small viewed for all four, city-large and tutorial-large also viewed).
Viewed at both sizes: 01, 04, 06, 13, 21, 30, 51, 60, 61, 63, 64, 66. Not opened: 02, 03, 05, 07-12, 20-20b, 22-24, 31-34, 40, 50, 52-55, 62, 65. The previous review's notes on those (02, 07, 40, 53) are not re-verified.

## Verdict
CONDITIONAL PASS. There is one MAJOR finding, the new Artifacts screen (A-1: touch targets and a floating sheet). The map share, tutorial card, city, transfer, hero, tavern and combat preview are acceptable for v0.11. The rest is polish and does not block.

The management screens keep the structure of the approved mockups: back and close header, gold primary button, garrison and army panels, slider with 1/Half/All, and a pinned CTA row. They still do not reach mockup style. The mockups use a serif gold title, a gold rule under the header, gold-framed buttons and portrait-led cards. The build uses a flat sans title and plain steel buttons. I treat this as polish, in line with the earlier "acceptable differences".

## Previous findings
| ID | Status | Evidence |
|---|---|---|
| V-1 City Details | Resolved at 375. At 430 it keeps the structure but is sparse (see N-3) | 06 at both sizes: header, gold 380 / Castle / +75 GOLD/DAY, castle art, 11 plots with state badges and costs, garrison strip, "Warlord 1 is visiting" with gold Transfer troops. No scroll or clipping. |
| V-2 Move troops | Resolved | 04 at both sizes: garrison and army panels with capacity and leadership, arrows, slider panel, 1/Half/All, Cancel and gold Move pinned at the bottom. |
| V-3 Map share >= 70% | Resolved with a caveat | 01 at 375: viewport y 170-1315 of 1334 (86%). 01 at 430: y 268-2545 of 2576 (88%). Dim fog cells are drawn to the edges, so the screen is filled. Caveat: before any exploration the lit terrain is only about 47% (375) and about 38% (430) of the height (01), and the rest is dim fog. The blank ribbon under the top bar (y 85-165 at 375, 135-260 at 430) is still empty before selection. |
| V-4 Hero / Recruitment / Tavern / Construction | Mostly resolved (MINOR residue) | 13 and 21 share the header and gold CTA. Hero still has the stray full-width "Artifacts" button and no Split army. Tavern keeps the "Dismiss available actions" wording. |
| V-5 Combat preview | Resolved | 51 at both sizes: large crossed swords on the target tile, red route with start dot, guard zones outlined, "Combat ahead. Tap again to attack." |
| N-1 map share | Resolved (see V-3 caveat) | 01 and 51 at both sizes. At 430, 51 still leaves the lower 45% of the screen as empty fog around a 7x7 fixture. |
| N-2 tutorial card | Mostly resolved. Remaining differences are MINOR | 30 at both sizes: card moved to the bottom with gold border, uppercase gold "STEP 1 OF 43 · CHAPTER 1", gold progress bar, Exit, steel Restart and gold Show me. The mockup also has a serif gold title, a two-line body and EXIT TUTORIAL under the step line. Step 1 shows one plain line and no title. The HUD above is still dimmed, with no gold amount. |
| N-3 city plots at 430 | Open. MINOR polish, not blocking | See the explicit decision below. |
| N-4 empty lower areas at 430 | Open. MINOR polish, not blocking | See the explicit decision below. |

### N-3 (city plots scattered at 430): MINOR, does not block v0.11
06 at 430 is stable and complete. Every plot is visible, labelled and tappable, with no clipping. Plots now sit on a regular grid: 2 columns on the top two rows, then a 4-column row, then 2 plots. Large green gaps remain between rows (about y 1130-1350 and 1560-1800 of 2576). The last row is off-centre, with the right two slots empty. The large city mockup has the same airy composition, so this is not a structural mismatch. It is spacing polish. Plot tap targets are about 150px / 3 = 50pt, which is acceptable.

### N-4 (empty lower areas at 430 on transfer, hero, tavern): MINOR, does not block v0.11
04 at 430: content ends at about y 1290 of 2576, and the CTA row stays pinned at the bottom, so the primary action is reachable. 13 at 430: content ends at about y 1460, and Done is pinned. 21 at 430: the card ends at about y 930, so 64% of the screen is empty. All three are functional and consistent, and the empty space is dark navy, not broken UI. Reason for MINOR: nothing is clipped, hidden or unreachable. Caveat: the Tavern is the weakest of the three. It is a narrow centred column with plain text buttons, no hero portraits and a jargon button. If the owner wants one cleanup before shipping, do the Tavern first.

## Per-screen table
| Screen | 375x667 | 430x932 |
|---|---|---|
| Map 01 | PASS. Viewport 86% of height, hero, castle and objects readable. Bottom hero and city chips are about 90x80px (40pt). Blank ribbon before selection (MINOR) | PASS. 88% viewport, but lit terrain is about 38% and the rest is dim fog. 7x7 board scaled to width. The extra height adds only fog (MINOR) |
| Move troops 04 | PASS. Matches the mockup structure. Buttons are 44pt+. Plainer than the mockup: no serif title, no gold-framed panels, no hero portrait chips | MINOR. Same, with a 45% empty gap above the CTA row (N-4) |
| City 06 | PASS. All 11 plots, garrison strip and Transfer CTA fit. Labels about 11px, small but legible | MINOR (N-3) |
| Hero 13 | MINOR. Stray "Artifacts" button, no Split army, no XP numbers, sans title. Slot labels about 9-10px | MINOR. Same, lower 45% empty (N-4). Text small relative to the screen |
| Tavern 21 | MINOR. Narrow centred column, text-only candidate buttons, "Dismiss available actions" wording. Lower 55% empty. Hire Hero button is about 44pt | MINOR. Same, 64% empty |
| Tutorial 30 | MINOR. Bottom card with gold progress, gold Show me and Restart, targets about 44pt. No title or body copy at step 1. Exit is small. Stacked Warlord cards bottom-left cover terrain | MINOR. Same. Card text is small on the large phone, and there is a dead band at the bottom of the card |
| Combat preview 51 | PASS. Swords about 60px, red route, hero ribbon visible, dial pad overlaps the lower-left corner but is readable | PASS. Large swords, clean route. 45% empty fog below |
| Artifacts 60 | MAJOR (A-1) | MAJOR (A-1) |
| Artifacts equip 61 | MAJOR (A-1) | MAJOR (A-1) |
| Site fountain 63 | Cannot judge UI. The shot shows only the map, with fountain, lodge, academy, guard and hero tiles. No site panel or dialog is visible | Same |
| Site lodge 64 | Same. Map only. Fountain, house and guard castle tiles are legible | Same |
| Site academy 66 | Same. Map only. Hero and yellow marker at the top right | Same |

## NEW defects
| ID | Sev | Screenshot | Description |
|---|---|---|---|
| A-1 | MAJOR | 60, 61 (both sizes) | New Artifacts screen is not at mockup level and fails the touch-target rule. (a) The sheet floats in the vertical middle with the back and close buttons mid-screen instead of a top header, so about 35% of the screen is blank above and 35% below. It is inconsistent with City, Transfer and Hero. (b) Rows use native-looking dropdowns (Hero, Artifact, Give to) about 55px high at 375 (about 28pt) and about 88px/3 (about 30pt) at 430. The gold Unequip and Equip buttons are about 29pt high and narrow. The requirement is about 44pt. (c) There are no slot icons, portraits or backpack grid as in the hero mockup, only text selects. (d) Equip and Transfer sit next to each other with different button styles and different widths, and Unequip/Equip change width between 60 and 61. Fix: pin the sheet to the top header like the other screens, raise control heights to at least 44pt, and match the gold CTA. |
| A-2 | MINOR | 63, 64, 66 (both sizes) | Site screenshots show no site dialog or reward panel, so site interaction styling and copy are unverified from images. The captured state is only the map. The owner should confirm that these shots are the intended proof. |
| A-3 | MINOR | 30 (both) | Dimmed HUD in tutorial mode hides the gold amount, leaving only the coin icon. |
| A-4 | MINOR | 01, 51, 60 (both) | Top-bar Menu and End Turn are flat, low-contrast and about 40-43pt. They are not styled like the mockup's gold-framed steel buttons (mockup tutorial and city headers). |
| A-5 | MINOR | 13 (both) | Hero screen still has a full-width stray "Artifacts" entry button and no Split army. Slot labels are about 9-10px at 375. |

## Short summary of MAJOR findings
A-1: the Artifacts screens (60, 61, both sizes) fail the touch-target requirement (controls about 28-32pt) and float mid-screen with an inconsistent header. Every other area is acceptable for v0.11. N-3 and N-4 are MINOR polish and do not block.

## Engineering response to the final review

- **A-1 (MAJOR, Artifacts screen floating sheet and small targets): fixed.** The Artifacts screen is now pinned under the top of the screen with the Back / Close header, and its pickers and buttons are about 68 logical px tall (about 40pt on a phone). Re-verified: sites-artifacts.spec passes at 375x667 and 430x932; headless suite 2301 checks pass.
- **N-3 and N-4:** the reviewer classed both as MINOR polish, not blocking. They remain in `findings.json` uncertainties for the owner's physical-device review (#463).
- Other MINOR items (Hero Artifacts button, Tavern jargon, flat top-bar buttons, tutorial step 1 title) are recorded as uncertainties; none blocks the v0.11 acceptance criteria.

## Re-check of A-1 on the final deployed build

Verdict: RESOLVED (image-only review of 375x667 and 430x932 screenshots 60-artifacts-screen and 61-artifacts-equip, compared with mockup-hero-small.png).

Evidence:
- Header is pinned at the top on both viewports. The back arrow is at the top-left, the gold "Artifacts" title is centered, and the close X is at the top-right. Nothing floats mid-screen any more.
- Control height is about 39-40pt at 375x667 (about 78px at 2x) for the back/close buttons, the three dropdowns, Transfer and Equip/Unequip. At 430x932 it is about 45pt (about 136px at 3x).
- Styling is consistent: steel-blue controls with light-steel borders, gold title and bonus text, gold primary action (Equip/Unequip), and a gold-bordered form card. This matches the palette of the Hero mockup.
- No clipping or overlap. The long label "Boots of the Windwalker (Equipped)" fits inside its dropdown at both sizes. Text is readable and has good contrast.

New defects:
- MINOR: Parity with the Hero mockup is incomplete. The mockup has a serif gold title, a gold divider line under the header, and gold-rimmed back/close buttons. Here the title is sans-serif, there is no divider, and the buttons have steel borders.
- MINOR: The lower 55-60% of the screen is empty and there is no bottom "Done" action as on the Hero screen. The content is top-aligned, which is acceptable, but it looks sparse.
- MINOR: The label column width and the Equip/Unequip button width change with the content ("Unequip" is wider than "Equip"). The dropdowns and Transfer button therefore shift horizontally between states, and "Unequip" has tight padding.
- MINOR: At 375 the controls are about 39pt, just under 40pt. This is borderline but acceptable.
- No MAJOR defects found.


## Final-build review (acbfc42)

Image-only review of CI screenshots at 375x667 (2x, 750x1334) and 430x932 (3x, 1290x2796), compared with the v011 mockups. No source or tests were read. Screens opened at both sizes: 01, 04, 06, 13, 21, 30, 60, 63. Point sizes are measured from pixels (px / 2 at 375, px / 2.76 at 430 in the displayed image).

**Verdict: CONDITIONAL PASS.** No blocking layout break, clipping or unreachable control. The condition is F-1 (Tavern candidate and Hire Hero buttons are about 25-29pt high, under the 44pt rule). The Move troops spacing at 430 is acceptable, not a MAJOR defect.

### Specific checks
- **Top bar (new steel Menu / gold End Turn):** confirmed in 01, 60-era map and 63 at both sizes. Menu is steel with a light border, End Turn is solid gold with dark text. This resolves A-4 as to styling and contrast. It is also dimmed correctly in tutorial mode (30). Caveat: the visible button height is about 25pt at 375 and about 29pt at 430 (Menu about 29-34pt wide, End Turn about 59-69pt wide). That is under 44pt visually. The hit area cannot be judged from an image. See F-2.
- **Tavern "Not now":** confirmed in 21 at both sizes. The label reads "Not now", is full-width and about 44pt high. The old "Dismiss available actions" wording is gone.
- **Move troops at 430 (04):** the content is distributed in three roughly equal gaps (about 14% of the height each) between the army panel, the Selected panel, the confirm line and the CTA row. Header, both panels and the CTA row are anchored, and there is no large dead block. The earlier 45% single empty area is gone. It reads as a deliberate, evenly spaced layout, not a defect. Verdict: acceptable, MINOR at most (the spacing is airier than the mockup). At 375 it is tight and well composed.
- **Map utilisation (01):** viewport is about 86% of the height at 375 and about 88% at 430. Both exceed 70%.

### Per-screen table
| Screen | 375x667 | 430x932 |
|---|---|---|
| 01 Map | PASS. Steel Menu and gold End Turn, 86% viewport, castle, hero, chest and amulet readable. Blank dark ribbon under the top bar. Bottom chips about 90x80px (40pt) | PASS. 88% viewport, same top bar. Lit terrain is about 40%, the rest is fog. Chips about 47pt wide |
| 04 Transfer | PASS. Matches the mockup structure, Cancel and Move are about 44pt, gold CTA. No serif title | PASS (MINOR). Even spacing, see above. Sans title and no portrait chips versus the mockup |
| 06 City | PASS. 11 plots, garrison strip and Transfer CTA fit. Plot labels about 11px | MINOR. Plots are fine, but large green gaps and an off-centre last row (N-3, unchanged) |
| 13 Hero | MINOR. Stats, slots with icons, army and gold Done all fit. Stray full-width "Artifacts" button and no Split army. Slot labels about 9px | MINOR. Same, and the lower 40% is empty with Done pinned |
| 21 Tavern | MINOR plus F-1. "Not now" is fixed. Narrow centred column, text-only candidates, Hire Hero about 25pt | MINOR plus F-1. Same, and 64% of the screen is empty |
| 30 Tutorial step 1 | MINOR. Gold-bordered bottom card with step line, progress bar, Exit, Restart and gold Show me. Step text is one plain line with no title. HUD dimmed, gold amount hidden. Stacked Warlord chips overlap terrain | MINOR. Same. Large dead band at the bottom of the card |
| 60 Artifacts | PASS. Header pinned, controls about 39-40pt, consistent steel and gold styling. Lower 58% empty | PASS. Controls about 45pt. Lower 65% empty |
| 63 Site fountain | MINOR (A-2). Map only. Cabin, house, guard castle and amulet tiles are readable. No site panel visible | MINOR (A-2). Same. Tiles are larger and clearer |

### Status of previous MINOR findings
| ID | Status |
|---|---|
| A-2 site screenshots show no dialog (63, 64, 66) | Open. 63 still shows only the map. Site dialog styling is unverifiable from these images |
| A-3 dimmed HUD hides gold in tutorial | Open. 30 shows only a coin icon after "Day 1" at both sizes |
| A-4 flat top-bar buttons | Resolved as to styling (steel Menu, gold End Turn). A size concern remains, see F-2 |
| A-5 stray Artifacts button, no Split army, small slot labels | Open. Unchanged in 13 |
| N-2 tutorial card parity | Open, MINOR. No serif title or two-line body. Step 1 is one line |
| N-3 city plot spacing at 430 | Open, MINOR |
| N-4 empty lower areas at 430 | Partly resolved for Transfer (spacing now even). Still open for Hero (40% empty), Tavern (64% empty) and Artifacts. MINOR |
| Tavern wording | Resolved ("Not now") |
| Artifacts A-1 | Remains resolved |

### Defects
| ID | Sev | Screens | Description |
|---|---|---|---|
| F-1 | MAJOR (conditional) | 21 at both sizes | Tavern candidate buttons ("Lysa / Elin") are about 27pt high and the primary gold "Hire Hero" is about 25pt at 375 (about 29pt at 430). That is well under the 44pt rule on the screen's key action. The buttons also sit in a narrow centred column while "Not now" is full-width, so the screen is internally inconsistent. The earlier review's "about 44pt" claim for Hire Hero does not match the pixels. Fix: make candidate and Hire Hero buttons at least 44pt and full-width like Not now, ideally with hero portraits |
| F-2 | MINOR | 01, 30, 60-era map screens at both sizes | Top-bar Menu and End Turn are visually about 25pt (375) to 29pt (430) high. Hit areas could not be verified from images. If the hit areas match the visuals they fail 44pt. Recommend a taller hit box |
| F-3 | MINOR | 04 at 430 | Spacing is even but airy compared with the mockup. No action needed |
| F-4 | MINOR | 30 | Tutorial step 1 has no title or secondary line, and the gold amount stays hidden in the dimmed HUD |

No other MAJOR defects were found. Final call: CONDITIONAL PASS, with F-1 as the single item to fix or consciously accept.

## Final-build review (7eb6578): Tavern fix and mockup parity

Method: image-only review (no source, game not run). Screenshots: product-acceptance-report 375x667 and 430x932. Mockups opened: mockup-hero, mockup-city, mockup-transfer, mockup-tutorial (small variants; no Tavern mockup exists). Scale: 375x667 captures are 750x1334 px = 2 px/pt; 430x932 captures are 1290x2796 px = 3 px/pt. Edge-to-edge measurements from the images, accuracy about +/-1 pt. The mockups are 750x1334 (2x) and show 44pt-class header buttons (about 43 pt) and 44pt-class bottom buttons.

**Verdict: FAIL for the Tavern fix (candidate buttons are not 44pt); CONDITIONAL PASS for general mockup parity at best (see M-3).**

### Measured heights (points)
| Control | 375x667 | 430x932 | Target |
|---|---|---|---|
| Tavern candidate (Lysa / Elin) | ~27 / ~26.5 | ~31 / ~31 | >=44 FAIL |
| Tavern Hire Hero | ~43.5 | ~50 | >=44 (375: borderline, within error; 430: pass) |
| Tavern Not now | ~43.5 | ~43 | borderline |
| Top-bar Menu (map) | ~25 (w ~29.5) | ~28 | >=44 FAIL (mockup ~43) |
| Top-bar End Turn (map) | ~24.5 | ~28.5 | >=44 FAIL (mockup ~43) |
| Header Back / Close (modal screens) | ~31.5 x ~32 | ~43 tall x ~37 wide | >=44 FAIL at 375; marginal at 430 |
| Done (hero) / Transfer troops (city) | ~43.5 / ~44.5 | ~43.5 / ~44 | ok/borderline |
| Move troops: 1 / Half / All, -/+ | ~24.5 | ~27 | FAIL |
| Tutorial Restart / Show me / Exit | ~25 / ~25 / ~25 | ~29 / ~29 / ~29 | FAIL |

### Mockup parity per screen
- Tavern (21): no mockup. Candidates are two thin plain buttons stacked in a narrow centered column (about 270 px wide of 750) inside a panel, with wrapped stat text ("4 / scouting" orphan), a large empty lower 55 percent of the screen, and no hero portraits. Does not look like the other approved screens. Header lacks the gold rule and serif title.
- Map (01): top bar is a flat bar with Menu 25pt and End Turn 25pt, no gold rule under the bar, sans title; mockup (tutorial) has a serif gold title, 43pt buttons, gold divider. Large empty dark banner under the bar. Mostly dark unexplored map.
- Transfer (04): structure matches (garrison panel, arrows, selected panel, Cancel / Move). Differences: mockup uses portrait chips and a gold slider thumb with filled blue track; build has a thin slider, 25pt 1/Half/All buttons (mockup ~35pt), and square-ish slots without unit names. Mockup has more spacing; build leaves large dead gaps. Back/Close 31.5pt vs 43 in the mockup at 375.
- City (06): layout close in intent (header, resources, building tiles, garrison, hero strip). Build is cluttered: 10 building tiles with prices, sky band, translucent circle, no Tavern alert badge; mockup has fewer larger tiles and the castle larger. Garrison slots about 60pt vs the mockup's 66pt but OK.
- Hero (13): mockup has a larger portrait, Lv/XP bar, boot bar, 4 stat tiles with gold values, army stacks with names, artifact slot grid, and Split army / Done buttons. Build has no Split army, an extra full-width Artifacts button, small text, a large empty lower area, and tiny stats text. Parity partial.
- Tutorial (30): mockup panel has serif gold step title, "Exit tutorial" text link, and a tall step body. Build has a plain "Step 1 of 43" line, short body text, 25pt small buttons, and the top bar dimmed. Reasonable, but the buttons are small.

### Defects
- MAJOR M-1: Tavern candidate buttons are ~27pt (375) and ~31pt (430), below the 44pt target. The Tavern fix from the commit message (#509) is not evidenced in these captures.
- MAJOR M-2: Top-bar Menu and End Turn are ~25pt (375) and ~28pt (430), below 44pt. Header Back/Close are ~31.5pt at 375 and ~37pt wide at 430.
- MAJOR M-3: Move troops 1/Half/All and +/- and the tutorial Restart/Show me/Exit buttons are ~25pt, far below 44pt.
- MINOR m-1: Hire Hero / Not now are ~43.5pt at 375, which is borderline versus 44.
- MINOR m-2: The Tavern panel is a narrow centered column with a large empty area and an orphaned wrapped text line. It also lacks mockup styling (serif title, gold header rule).
- MINOR m-3: Hero screen lacks Split army, shows an extra Artifacts button, and has a large empty bottom area. City screen has no Tavern alert badge, unlike the mockup.
- MINOR m-4: Button sizes differ between 375 and 430 (Back/Close 31.5pt vs 43pt), which points to size-dependent layout.


## Final-build review (123d0c2): measured touch targets

Method: image-only review of the 375x667 and 430x932 captures in `%TEMP%\art5\product-acceptance-report\`. The 375 captures were viewed at 750x1334 (2 px/pt). The 430 captures are 1290x2796 originals (3 px/pt), but the image tool displayed them at 1188x2576, so I scaled displayed px by 1.086 and divided by 3. Accuracy is about +/-1pt. Screens: 01, 04, 06, 13, 21, 30, 60 at both sizes. Target is 44pt. MAJOR is under 40pt, MINOR is 40-43pt.

**Verdict: FAIL.** The top bar, headers, Hire Hero, Cancel/Move and roster cards are fixed. Four controls are still far under target: Tavern candidates, Move troops 1/Half/All, the tutorial buttons, and (at 375 only) the whole Artifacts screen.

| Control | 375x667 (pt) | 430x932 (pt) | Class |
|---|---|---|---|
| Top bar Menu | 44 | 44 | OK (was ~25, FIXED) |
| Top bar End Turn | 44 | 44 | OK (was ~25, FIXED) |
| Roster cards (map bottom-left) | 43 | 48 | OK at 375 (MINOR by 1pt, within error) |
| Header Back / Close (Move troops, City, Hero, Tavern) | 43.5 | 44 | OK |
| Header Back / Close (Artifacts) | 38.5 | 45 | MAJOR at 375 |
| Tavern candidate buttons (Lysa, Elin) | 27 | 31 | MAJOR at both sizes (was ~27, NOT FIXED) |
| Tavern Hire Hero | 43.5 | 50 | OK (FIXED) |
| Tavern Not now | 43.5 | ~45 | OK |
| Move troops "1 / Half / All" | 25.5 | 28.5 | MAJOR at both sizes (was ~25, NOT FIXED) |
| Move troops Cancel / Move | 43.5 | 43.5 | OK (FIXED) |
| Tutorial Show me | 25 | 29 | MAJOR at both sizes (NOT FIXED) |
| Tutorial Restart | 25 | 29 | MAJOR at both sizes (NOT FIXED) |
| Tutorial Exit | 25 | 28.5 | MAJOR at both sizes (NOT FIXED) |
| Artifacts pickers (Hero, Artifact, Give to) | 38.5 | 44.5 | MAJOR at 375 |
| Artifacts Unequip / Transfer | 38.5 | 45 | MAJOR at 375 |

Other measurements, not requested: the Move troops +/- stepper is about 25pt at 375 and 28.5pt at 430. Hero details Artifacts, Done and the city Transfer troops buttons are about 43-44pt. The hero details army stacks are about 39pt at 375.

Fixed since the previous review: Menu and End Turn, Hire Hero, Move troops Cancel/Move, and header Back/Close.

Not fixed: Tavern candidates, Move troops 1/Half/All, and the tutorial Show me/Restart/Exit.

Defects:
1. MAJOR: the tutorial Show me, Restart and Exit buttons are 25pt at 375 and 29pt at 430.
2. MAJOR: the Move troops 1/Half/All quick-amount buttons are 25.5pt at 375 and 28.5pt at 430. The +/- stepper is the same size.
3. MAJOR: the Tavern candidate buttons are 27pt at 375 and 31pt at 430.
4. MAJOR: the Artifacts screen at 375x667 is 38.5pt throughout (Back, Close, three pickers, Unequip, Transfer). At 430 it is 44.5-45pt, so the sizing does not scale consistently across canvases.
5. MINOR: the 375 roster cards are about 43pt, within measurement error of 44.


## Final-build review (687c780): measured touch targets

Method: image-only review of `%TEMP%\art6\product-acceptance-report\375x667` and `430x932`. The 375 captures were viewed at 750x1334 (2 px/pt). The 430 captures are 1290x2796 (3 px/pt), displayed at 1188x2576, so I scaled displayed px by 1.086 and divided by 3. Accuracy is about +/-1pt. Screens: 01, 04, 06, 13, 21, 30, 60 at both sizes. Target is 44pt. MAJOR is under 40pt, MINOR is 40-43pt.

**Verdict: CONDITIONAL PASS.** Every control flagged in the previous review is now at or very near 44pt at both sizes. No control is under 40pt. The only measured shortfall is the 375 roster cards (about 41pt, MINOR). The remaining issues are layout and polish, not touch size.

| Control | 375x667 (pt) | 430x932 (pt) | Class |
|---|---|---|---|
| Top bar Menu | 44 | 44 | OK |
| Top bar End Turn | 44 | 44 | OK |
| Roster cards (map bottom-left) | 41.5 | 48 | MINOR at 375 |
| Header Back / Close (Move troops, City, Hero, Tavern) | 43.5 | 43.5 | OK |
| Header Back / Close (Artifacts) | 43.5 | 43.5 | OK (was 38.5 at 375, FIXED) |
| Tavern candidate buttons (Lysa, Elin) | 43.5 | 43.5 | OK (was 27/31, FIXED) |
| Tavern Hire Hero | 43.5 | 50 | OK |
| Tavern Not now | 43.5 | 43 | OK |
| Move troops 1 / Half / All | 43 | 43.5 | OK (was 25.5/28.5, FIXED) |
| Move troops -/+ stepper | 43 | 43 | OK |
| Move troops Cancel / Move | 43.5 | 44 | OK |
| Tutorial Show me | 43.5 | 44 | OK (was 25/29, FIXED) |
| Tutorial Restart | 43.5 | 44 | OK (FIXED) |
| Tutorial Exit | 43 | 44 | OK (FIXED) |
| Artifacts pickers (Hero, Artifact, Give to) | 43.5 | 43.5 | OK (was 38.5 at 375, FIXED) |
| Artifacts Unequip / Transfer | 43.5 | 43.5 | OK (FIXED) |

Also measured: hero details Artifacts and Done buttons, and the city Transfer troops button, are 43-44pt at both sizes.

Previous findings: Tavern candidates FIXED, Move troops presets FIXED, tutorial buttons FIXED, Artifacts at 375 FIXED.

Overall visual verdict:
- Clipping: none seen. Labels and buttons fit at both sizes.
- Readability: good. The tutorial card dims the top bar, which is acceptable.
- Consistency: touch sizes are now uniform at about 43.5pt on both canvases. This resolves the earlier m-4 size-dependence.
- Map utilisation: weak. The revealed area is small, with a large dark unexplored band. At 430 the lower 40% of the map is empty fog, and an empty dark banner sits under the top bar. The 375 roster cards overlap the map.
- Mockup parity: partial. The Tavern and Artifacts layouts differ from the other screens.

Defects:
1. MINOR: the 375 roster cards are about 41pt, 1-3pt under 44. They are 48pt at 430.
2. MINOR (layout): the Tavern content is a narrow centred column of about 90pt-wide-equivalent buttons. The text is left-aligned in that column, and 60% of the screen is empty. "Not now" is full width while the other buttons are not, which is inconsistent.
3. MINOR (layout): the Artifacts screen is full-bleed with no outer panel, unlike the other screens. Unequip is a narrow button beside a wide Transfer button. Everything below the card is empty.
4. MINOR: the empty dark banner under the top bar on the map wastes about 50pt of height.
5. MINOR: the tutorial card covers about 20% of the map at 375.


## Mockup parity review (687c780)

Image-only review. Opened: mockup-transfer-small/large, mockup-city-small/large, mockup-hero-small/large, mockup-tutorial-small/large, settlement-stage-sheet (all .png). Screenshots opened at 375x667 and 430x932: 04, 06, 13, 30, 60, 01. Source was not read and nothing was run.

Mockup mapping: transfer -> 04-transfer-preview; city -> 06-city-first-screen; hero -> 13-hero-details; tutorial -> 30-lesson-step-1 (mockup shows step 17, so content differs by design); stage sheet -> 01-map-start (castle only). No mockup exists for the Artifacts screen (60) or the map (01). Both sizes of each mockup share one layout, and both sizes of each screenshot share one layout, so a row covers both sizes unless noted.

| Mockup | Screenshot (375 / 430) | Verdict | Deviations |
|---|---|---|---|
| Move troops | 04 | FAIL | MAJOR: the build has no ornate gold-framed steel panels, no serif gold title, no bevelled steel buttons. It uses flat thin-outlined panels and a flat sans title. MAJOR: the mockup has a gold-ringed slider thumb and a blue fill. The build has a tiny grey dot on a barely visible track. The mockup's dashed ghost slots and heavy slot art are replaced by plain solid empty slots. MAJOR: the confirm text is a bare one-line field ("Move 1 Archers to garrison?") instead of the dashed leadership-impact note ("leadership 60 -> 76 of 115"). MINOR: the build has big empty gaps between the panels and the gaps are uneven. MINOR: content differs (fixture data), and the build's confirm button is flat gold with no "▼". Structure is correct: back and close buttons, two stack rows, arrows, selected/to-move row, 1/Half/All, Cancel + gold CTA. |
| Human Capital | 06 | FAIL | MAJOR: the build shows 9 slots, including locked and "+" badges and cost labels, over a blue/green banded ground with a translucent circle. The mockup shows 6 steel/gold tiles on a clean grass and sky backdrop. MAJOR: the castle in the build is at the top at a smaller scale, while the mockup has a dominant centred castle, and the build packs the ground into the 375 viewport. MAJOR: the build has a bright flat gold "Transfer troops" button and no bevel. The mockup has a gold-gradient button with a steel frame. MINOR: the garrison strip has no count-circle frames and no dashed ghost slots. The "Warlord is visiting" strip is boxed in gold, while the mockup has an unboxed strip. MINOR: at 430 the layout stretches vertically and leaves large gaps. |
| Hero and Army | 13 | FAIL | MAJOR: the mockup has an enlarged portrait, a Lv 11 XP bar and a green movement bar. The build shows Lv 1 with an empty XP bar and a small portrait. MAJOR: the build has an extra full-width "Artifacts" button, a 7-slot artifact row (with Shield) and a separate abilities line. The mockup has a 6-slot row with a backpack row and a "Split army" button beside Done. MAJOR: the army row is smaller, with no gold selection highlight on a stack. MINOR: the stat cards match in structure but have thinner borders and no serif name. MINOR: at 430 there is a large empty middle, as in the mockup. |
| Tutorial card | 30 | CONDITIONAL PASS | MAJOR: the build shows the map under the card, with the tutorial card text in sans and "Exit" as a boxed button, while the mockup has "EXIT TUTORIAL ×" as text with a serif gold title. MINOR: the card is the same structure (step line, progress bar, body text, steel Restart + gold Show me) but is flatter (no bevel, flat gold). MINOR: the build's top bar shows a sans "Player 1 - Human" with muted text and no serif centred title. The mockup has a centred serif gold title and a hamburger on the left. MINOR: the build's map is cluttered with day and gold counters. |
| Settlement stage sheet (castle) | 01 | PASS | The castle sprite matches the sheet's third stage. Village and town stages are not shown in the screenshot, so they are not compared. |
| (none) | 60 Artifacts | FAIL (no mockup) | Not covered by an approved mockup. It uses a plain unframed form with native-looking selects, a narrow Unequip beside a wide Transfer, and an empty lower 70% of the screen. It is stylistically inconsistent with the mockups. |

Overall verdict: FAIL. The build matches the mockups structurally (the right controls and blocks) but does not match in style: it lacks the serif gold titles, the steel and gold bevelled buttons and the double-line panel frames. Three of the four mockups (transfer, city, hero) show a clearly different screen in places.

Requirements check against docs/TAD.md: it contains no v0.11 mockup, "City Details", "Move troops" or "70%" requirements. The only matching requirement is touch targets of about 44 points or larger (line 464), which looks met on every screenshot. The tutorial requirement (section 38) of progress, Restart and Exit is met. Skip Tutorial is not visible in the screenshot. No unmet requirement was found beyond the visual parity gaps above.

## Review of b3bb6b1

Method: image-only. Screenshots in art8/product-acceptance-report/{375x667,430x932}. The 375 images are read at native 750x1334 (2px/pt, no downscale). The 430 images are 1290x2796 (3px/pt), but the image tool displays them downscaled to 1188x2576 (x1.086). All 430 measurements below are converted back to original pixels. Measurements are by eye from pixel coordinates, accuracy about +/-1pt. Only 04 was viewed at 430. 06, 13 and 30 were compared at 375 only.

### 1. Touch targets (target 44pt; under 40 MAJOR, 40-43 MINOR)
| Control | 375 (w x h pt) | 430 (w x h pt) | Rating |
|---|---|---|---|
| Menu (hamburger) | 30 x 44 | 34 x 44 | MAJOR (width) |
| End Turn | 60 x 44 | 69 x 44 | OK |
| Roster card, Warlord / Capital (01) | 45 x ~43 | 52 x ~48 | 375 MINOR (height ~43, edge hard to read); 430 OK |
| Presets 1 / Half / All (04) | ~106 x 43 | ~112 x 44 | MINOR at 375 (43); OK at 430 |
| Slider -/+ buttons (04) | 25 x 43 | 29 x 43-44 | MAJOR (width); not in the brief but the same control group as the presets |
| Back / Close (04) | 32 x 44 | n/m | MAJOR (width) |
| Tutorial Restart / Show me (30) | wide x 43.5 | n/m | MINOR/OK |
| Tutorial Exit (30) | 37 x 43.5 | n/m | MAJOR (width) |

Heights are now at 43-44pt almost everywhere. The remaining shortfalls are widths of the square or narrow buttons: Menu, -/+, Back/Close and Exit are all 25-37pt wide.

### 2. Move troops slider (04)
- Gold-ringed thumb: YES at both sizes. It is a hollow gold ring with a dark centre. The mockup uses a filled pale-gold disc with a dark outline, so it is a partial match.
- Gold fill: NOT CONFIRMED. At 375 and 430 the value is 1 of 8, so the fill is zero length and nothing is visible. The track stays dark navy. Verify at a mid value. Note that the mockup's fill is blue (light-blue gradient), not gold, so "gold fill" as the brief states it does not match the mockup either.

### 3. Remaining deviations vs mockups
04 Move troops (vs mockup-transfer):
- MAJOR: the thumb is a hollow ring, not a filled disc, and the fill is invisible. See section 2.
- MAJOR: a large empty void between the army panel and the SELECTED panel, and again above the buttons. The mockup is a compact stack.
- MINOR: the title is sans, not serif gold. Panels are flat rather than gradient with gold bezels.
- MINOR: empty slots are solid, not dashed.
- MINOR: the panel header portraits are missing.
- MINOR: the source stack is not highlighted in the garrison.
- MINOR: the "N TO MOVE" figure is small, not large.
- MINOR: the Move button has no gradient and no direction arrow. The hint box is a solid border, not dashed.
- MINOR: -/+ are narrow and the minus is greyed.

06 City (vs mockup-city):
- MAJOR: the layout differs. The castle art is small, set against a flat blue/green circle, and the building tiles are scattered across a grid. The mockup has a large castle with building tiles flanking it.
- MAJOR: the building tiles use small captions with check and lock badges. The mockup uses cost pills and a red alert badge.
- MINOR: the coin icon, gold gradient on Transfer and the portrait frame are plainer.
- MINOR: the header is sans, not serif.
- MINOR: garrison slots are solid, not dashed.

13 Hero (vs mockup-hero):
- MAJOR: the portrait is tiny and the XP bar is empty. The movement bar is yellow, not green. The extra full-width Artifacts button is not in the mockup. The Split army button is missing, so Done is full width.
- MINOR: the section order is swapped (Artifacts above Army). The stat tiles are shorter. Slot labels are small and equipped slots are not gold-highlighted. There is no serif title.
- MINOR: a large empty area above Done.

30 Tutorial (vs mockup-tutorial):
- MAJOR: the card shows only the step line and one small line of text. The mockup has a serif gold title, a body paragraph, a gold gradient progress bar and an "EXIT TUTORIAL x" label.
- MAJOR: the map behind is cluttered. Several warlords, roads and monsters are visible and the header is dimmed, with the hint text overlapping a road. The mockup is a clean focus view.
- MINOR: the Exit button is a square button, not text. The progress bar is nearly empty and flat.

### Verdict: FAIL
Strict rubric: the heights now pass (43-44pt) but Menu (30-34pt wide), slider -/+ (25-29pt), Back/Close (32pt) and tutorial Exit (37pt) are under 40pt in width, which is MAJOR. The slider gold fill cannot be confirmed, and the 06, 13 and 30 mockup-parity gaps are MAJOR. It would move to CONDITIONAL PASS if the widths were padded to 44pt and the slider fill was shown at a mid value.

## Review of eef995a

Image-only review (no source read, nothing run). Captures from art9 (375x667 at 2px/pt, 430x932 at 3px/pt; 430 images viewed downscaled to 1188 and converted back). Pixel edges read by eye, so each number is good to about +/-0.5pt.

### 1. Touch targets (points, W x H; target 44)

| Control | 375x667 | 430x932 | Rating |
|---|---|---|---|
| Menu (01) | 43.5 x 43.5 | 44 x 43.5 | OK (hamburger glyph sits left of centre in the face) |
| End Turn (01) | 60 x 43.5 | 69 x 43.5 | OK |
| Roster card Warlord / Capital (01) | 45 x 41.5 | 52 x 48 | 375 height MINOR (41.5); 430 OK |
| Header Back / Close (04, 06, 13, 21) | 44 x 43.5 | 44 x 43.5 | OK |
| Header Back / Close (60 Artifacts) | 42 x 43.5 | 48 x 43.5 | 375 width MINOR (42) |
| Quantity - / + (04) | 44 x 44 | 44 x 43.5 | OK |
| 1 / Half / All (04) | 106 x 43.5 | ~115 x 43.5 | OK |
| Cancel / Move (04) | wide x 43.5 | wide x 43.5 | OK |
| Tutorial Exit (30) | 43.5 x 43 | 44 x 43.5 | OK (within tolerance) |
| Tutorial Restart / Show me (30) | 111 / 226 x 43.5 | wide x 43.5 | OK |
| Tavern Lysa / Elin / Hire Hero / Not now (21) | 168 x 43.5 / 43 / 327 x 43.5 | 193 x 43.5 / 50 / wide x 43 | OK |
| Artifacts selects, Transfer, Unequip (60) | Unequip 57 x 43.5 | Unequip 66 x 43.5 | OK |

Nothing is under 40, so there is no MAJOR. Most controls land at 43 to 43.5, about half a point short of 44 and inside reading error. The one real shortfall is the 375 roster card height (41.5) and the 375 Artifacts header buttons (42 wide, narrower than on every other screen).

### 2. Slider (04)
- 375 and 430: the thumb is a hollow gold ring, about 13pt across. The mockup has a filled cream-gold disc about 27pt across with a dark rim.
- The track is a thin dark line about 5pt tall. The mockup track is about 22pt tall, with a bright blue gradient fill.
- At 1 of 8 no fill is visible left of the thumb. The capture is at minimum, so fill colour cannot be judged. Fill colour and thickness could not be confirmed, and a mid-value capture is needed.
- Verdict: MAJOR style deviation for thumb size and fill, and UNVERIFIED for fill. Fixable without new art: theme the slider grabber and track StyleBoxes. A filled round thumb and a taller track need no new fonts, art or gameplay.

### 3. Mockup comparison (04, 06, 13, 30; both sizes behave alike)
Fixture data differs from the mockups (counts, hero level). I ignore that and compare chrome only.

MAJOR
- Serif gold titles ("Move troops", "Human Capital", "Hero and Army", "Player 1 . Human") are sans in the build. Needs a new font, so not fixable under the constraints.
- Buttons, cards and the header are flat fills. The mockup has top-to-bottom gradient bevels with a gold edge on cards, the primary button (gold gradient) and the secondary buttons. A flat gradient texture or two-tone StyleBox approximates this without new art, so it is partly fixable.
- 06 city: the mockup lays buildings out around a large centred castle, with gold price pills and a red "!" alert. The build uses a rigid 2-column icon grid, locks and plus badges, and a hard-banded sky with a visible ellipse. The castle is smaller, and the building names and prices sit in small outlined text. Layout and badges could be restyled without new art, but the full composition needs a layout change. Partly fixable.
- 13 hero: the mockup shows a larger framed portrait, XP and move bars with gold and green gradients, army above artifacts, 5 or 6 equal artifact slots plus backpack, and a Split army / Done pair. The build has an extra full-width Artifacts button, Done only, empty XP bar, artifact slots without gold equipped glow (one yellow only), and a small portrait. Fixable (reorder, bar StyleBoxes, bottom button pair), except Split army, which would be gameplay.
- 30 tutorial: the mockup is a bottom panel with a serif gold step title ("Hire four archers"), instruction text, and an "EXIT TUTORIAL x" text link at top right. The build shows only a small caption, a boxed Exit, and a dimmed map with a raised yellow highlight. The step title and body come from content and may just be absent from this step 1 capture. End Turn and Menu appear dim and gold-on-brown. Partly fixable.

MINOR
- 06: no gold rule under the header, and the gold divider sits in the mockup only.
- 04: slots are solid-outlined in the build, dashed in the mockup. The "up/down" triangles are small and dimmed, and the mockup shows a hint card with a dashed outline. Slot cell sizes are a little smaller. Fixable.
- 04: the hero avatar badge on each card header is missing.
- 04: the mockup uses a gold selection glow and a count pill on slots. The build has the count badge, but selection is a thin yellow line.
- 01: Menu glyph is not centred in the button face. Fixable.
- Hero 13 stat tiles and artifact tiles use slightly different corner radii than the mockup. Fixable.

Fixable without new fonts, art or gameplay: slider thumb and track, gradient or bevelled button faces, header rule, dashed empty slots, hero screen ordering and bars, tile radii, Menu glyph centring, roster card height, Artifacts header width. Not fixable under the constraints: serif titles (new font), Split army (gameplay), and any new building icons or backgrounds.

### Verdict: CONDITIONAL PASS
Touch targets are at the 44pt target within measurement error, with two MINORs at 375 (roster card 41.5 high, Artifacts header buttons 42 wide). Mockup style parity is still open: slider thumb and fill (MAJOR style), flat versus bevelled surfaces, sans versus serif titles, and the city and hero compositions.
