# Visual QA review, v0.11 acceptance screenshots (emulated, not physical device)

Date: 2026-12-20
Reviewer: independent, image-only. Shots: test-results/acceptance/375x667 and 430x932. Mockups: docs/evidence/v011-mockups.
Viewed at both sizes: 01, 02 (375), 04, 06, 13, 21 (430), 30, 40 (430), 51 (430), 53 (375), 07 (375). Mockups viewed: city-small, transfer-small, hero-small, tutorial-small. Large mockups and the remaining screenshots (03, 05, 08-12, 20, 22-24, 31-34, 50, 52, 54, 55) were not opened.

## Verdict
The management screens are a big step forward: City Details, Move troops and Hero and Army now match the approved mockups in structure and are consistent in header, gold accents and buttons. Combat preview is good. Two things are still not accepted: the map takes only about 47% (375) and 38% (430) of screen height in visible terrain (findings.json claims 86/88% from the container rectangle, which includes empty navy bands), and the tutorial card and top HUD were not restyled. findings.json marks V-3 as fixed; from the images it is not.

## Previous findings status
| ID | Status | Evidence |
|---|---|---|
| V-1 City Details | Resolved (minor residue) | 06 at both sizes: back/close header, gold 380 + Castle + "+75 GOLD / DAY" bar, plot buttons with cost text, garrison strip, "Warlord 1 is visiting" row with gold Transfer troops, no scroll. Residue: see C-1..C-3 |
| V-2 Move troops | Resolved | 04 at both sizes: dedicated sheet, garrison and army panels with capacity/leadership, arrows, slider panel, 1/Half/All, Cancel + gold "Move 1 Archers" pinned at bottom. Residue: T-1, T-2 |
| V-3 Map share >= 70% | Still open (MAJOR) | 01/53 at 375: terrain y 347-970 (or 258-882 with hero) of 1334 = 47%. 01/51/40 at 430: terrain y 550-1537 (or 408-1397) of 2576 = 38-54%, with a huge empty navy band below and the 7x7 board fixed to width. The big phone gains nothing. Measured "86%" is the container, not the visible map |
| V-4 Hero / Recruitment / Tavern / Construction polish | Mostly resolved (MINOR) | 13, 02, 07, 21 share the mockup header and gold primary buttons. Residue: R-1, R-2, H-1 |
| V-5 Combat preview Day +1 and route colour | Resolved | 53 (375): "Day +1" fully visible above the swords, route red/pink; 51 (430): red route, swords prominent |
| A-2 Hero Done covered by drawer | Resolved | 13 at both sizes: gold Done pinned at bottom, nothing overlapping |

Also still open from the first review, not in findings.json: V-5(old, blank ribbon), V-10 (tutorial card), V-12 (flat HUD buttons), V-13 (dial pad), V-11 (see below).

## Per-screen findings
| Screen | 375x667 | 430x932 |
|---|---|---|
| (1) City Details 06 | PASS. Header, bar, 11 plots, garrison strip, Transfer CTA all in first screen, no scroll. Labels about 11px, small but legible | MINOR. Same content but plots are spread over a tall scene: large dead green bands between rows (y 1130-1350, 1560-1800) and a wide empty centre row; plots do not use extra space well. Mockup has a compact castle-centred layout |
| (2) Move troops 04 | PASS. Matches mockup structure. Buttons 44pt+ | MINOR. Content stops at y 1290 of 2576; about 45% empty navy gap above the CTA row. Funcionally fine, looks unfinished |
| (3) Hero 13 | MINOR. Done reachable, no overlap. Differences from mockup: stray full-width "Artifacts" button, no Split army, no gold progress/portrait polish, sans title; 375 lower fifth empty; artifact labels about 9px | MINOR. Same, lower 40% empty; text is small relative to the screen |
| (4) Recruitment 02 / Construction 07 / Tavern 21 | MINOR. Consistent header and gold CTAs. Recruit page has a dense left-aligned text block ("Barracks / Available / Replenishes...") and the odd "Dismiss available actions" button; Max toggle is tiny (about 30px). Construction thumbnail is a tiny flat icon | MINOR. Tavern: narrow centred 45% width column with two plain text buttons, no hero portraits, 60% empty screen, "Dismiss available actions" jargon. Consistent styling but sparse |
| (5) Map share 01/53/40 | MAJOR. 47% terrain; blank ribbon under the top bar before selection; 3x3 pad and bottom cards take about 25% | MAJOR. 38-54% terrain; empty navy band of about 25% below the map; the board does not grow |
| (6) Tutorial 30 | MAJOR. Still the old top card: "Step 1 of 43", one line, dark Restart / Show me, plain Exit. No title, no body, no gold CTA, no bottom placement. HUD pushed down and dimmed; Warlord 3 card stacks on the Warlord 1 card in the bottom-left | MAJOR. Same; map fog edge cuts at an odd step shape and a large dead area at the bottom. Mockup shows a bottom card with gold serif title, paragraph, progress bar and gold Show me |
| (7) Combat preview 51/53 | PASS. Swords about 60px, red route, "Day +1" above the marker, guardians outlined. Message line at the top of the panel is far from the marker | PASS. 51: swords large, red route with start dot, guard zones outlined. Message at the top readable |
| (8) Legibility, touch, clipping | MINOR. Header back/close about 44pt, CTAs 44pt+. Top-bar Menu and End Turn about 40pt, flat dark and low contrast; "End Turn" is the weakest button. Dial cells dim | MINOR. Same HUD; End Turn about 43pt. No clipped text seen in the screens viewed |

## NEW defects
| ID | Sev | Size | Screenshot | Description |
|---|---|---|---|---|
| N-1 | MAJOR | both | 01, 40, 53 | V-3 not actually fixed: visible map is 47% / 38% of height. The acceptance metric measures the container rectangle, so the test passes while the player sees two thirds of the screen as UI and empty bands. The metric should use the drawn terrain extent, and the 7x7 board should scale/extend (or show more tiles) on the 430 phone |
| N-2 | MAJOR | both | 30 | Tutorial step card not redone (V-10 unchanged): top one-line card, dark buttons, no title/body; does not match the approved tutorial mockup |
| N-3 | MINOR | 430 | 06 | City plots scatter over a tall scene with large empty gaps; castle art not scaled with the screen. (Castle placeholder art itself is acceptable, owner to supply.) |
| N-4 | MINOR | 430 | 04, 13, 21 | Large empty lower halves on Move troops, Hero and Tavern; the extra phone height is unused |
| N-5 | MINOR | both | 02, 07, 21 | Text-heavy info blocks and the jargon button "Dismiss available actions"; Max toggle too small to tap; Tavern has no hero portraits |
| N-6 | MINOR | both | 01, 53 | Top HUD still flat: blank ribbon before selection, Menu/End Turn low contrast and about 40pt; hero ribbon shows tiny unlabeled "8" counts |
| N-7 | MINOR | 375 | 30 | Two stacked hero cards at the bottom-left cover map fog/terrain; dimming hides the gold amount (coin icon only) |
| N-8 | MINOR | both | 13 | Hero screen: stray full-width "Artifacts" button, no Split army, text 9-10px for slot labels |

## Acceptable differences
Castle art placeholder (owner to supply), fog as unexplored land inside the viewport, sans-serif headings instead of the mockup serif, the hard square edge of the castle art.

## Could not judge
Physical-device rendering, safe areas, exact pixel touch sizes (eyeballed), animation/drag, and the screens not opened (see top).

## Follow-up after the review (engineering response)

- **N-1 / V-3 map share:** fixed. Unexplored land is drawn as dim outlined ground, and `touch-visual` now also measures drawn pixels (terrain plus fog): 85.9% at 375x667 and 88.5% at 430x932 of screen height, asserted at >= 70%.
- **N-2 tutorial card:** fixed. The lesson card sits at the bottom, with a gold "Show me", steel Restart and Exit, an uppercase step label and a gold progress bar. `tutorial.spec` and `guided-lesson.spec` drive the bottom card.
- **N-3, N-4 and the minor residue** (empty lower areas of 430x932 management screens, Hero "Artifacts" button, small Recruitment Max toggle, about 40pt Menu / End Turn) are judged non-blocking polish and are listed as remaining uncertainties. The owner's physical-device review (#463) decides.
