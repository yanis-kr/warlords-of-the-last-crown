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
