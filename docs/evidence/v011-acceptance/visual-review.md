# Visual QA review, v0.11 acceptance screenshots (emulated, not physical device)

Reviewer: independent, read-only. Shots: review-shots/375x667 and 430x932 (session scratchpad). Mockups: docs/evidence/v011-mockups.
Viewed at both sizes: 01 map start, 06 city first screen, 02 recruitment, 04 transfer preview, 13 hero details, 21 tavern, 51 direct attack preview, 30 lesson step 1. Also viewed: 53 (375 only), 55 (430 only), and mockups city (both sizes), transfer (both), hero (small), tutorial (small).

## Verdict
The crossed-swords combat preview is the strongest part: prominent, route drawn, readable. The management screens do NOT match the approved mockups: City Details, troop transfer and the tutorial card are still the v0.10 style UI with some icons added, and Hero is only a partial match. The map HUD wastes a lot of screen (map is far below the 70% target). Recruitment and Tavern are plain default-styled screens. Not visually ready to claim mockup parity.

## Findings
| ID | Sev | Size | Screenshot | Description | Status |
|---|---|---|---|---|---|
| V-1 | High | both | 06-city-first-screen | City Details is the tabbed v0.10 page (Troops/Recruitment/Construction/Tavern, scrollbar, text hint line, chips). Mockup has a gold/tier/income bar, large castle, plot buttons with cost pills, garrison strip, hero line and a gold "Transfer troops" CTA. Gold and tier are absent here; the page scrolls. | Confirmed |
| V-2 | High | both | 04-transfer-preview | Transfer is not the "Move troops" modal. It is inline in the Troops tab: no two-panel capacity/leadership headers, no arrows, no slider panel, no "Move N Archers" CTA. At 375 the garrison row is cut off below the visual area (only a sliver visible at the bottom of the scroll area), so the destination must be found by scrolling. | Confirmed |
| V-3 | High | both | 01-map-start, 51 | Map share is low. 375x667: rendered map about 47% of height (y 430-1053 of 1334), about 63% counting empty bands; 430x932: about 38% (y 912-1900 of 2576). Target is 70%. Causes: blank ribbon, tall black message panel, always-visible 3x3 dial pad, empty bands above and below the map. | Confirmed |
| V-4 | Medium | 430x932 | 01, 51 | The black message panel is about 500px tall (2576 scale) holding one line of text and a small "Pad" button; the 7x7 map does not scale up to use the space. | Confirmed |
| V-5 | Medium | both | 01-map-start | A blank bordered ribbon sits under the top bar before a hero is selected; looks like missing content. | Confirmed |
| V-6 | Medium | both | 13-hero-details | Hero screen is a scrolling list titled "Army and Settlement" with a full-width "Artifacts" button, a stray yellow "Tap a troop stack first" line, a plain "Disband..." button and duplicated leadership/movement text. Mockup is "Hero and Army" with back/close buttons, Split army, and a tidy army + artifact grid. Stat cards, icons and portrait are good. At 375 it needs scrolling; at 430 the lower third is empty. | Confirmed |
| V-7 | Medium | both | 02-recruitment, 21-tavern | Recruitment and Tavern use unstyled default dark rectangles. Buttons (Buy for Army, Recruit All, Hire Hero) have almost no fill or border contrast and read like labels. Tavern has no hero portraits, is a narrow centred text column with 60% empty space. Slider, Max toggle and 1/Half/All are default grey. Inconsistent with the gold/blue styled elements elsewhere. | Confirmed |
| V-8 | Medium | both | 06, 02, 21 | Tab strip: flat dark chips, the active tab only slightly lighter; strip spans about 65% of width. Height about 44px at 375, borderline. | Confirmed (size suspected) |
| V-9 | Medium | 375x667 | 53-interrupted-route-preview | The "Day +1" label is partly hidden behind the swords marker (top of text clipped). The route is a diagonal line from the road stub, so the route does not read as tile steps and the swords look detached from the path. | Confirmed |
| V-10 | Medium | both | 30-lesson-step-1 | Tutorial card shows only a one-line header with Restart / Show me / Exit; no title plus body paragraph as in the mockup, buttons are plain dark (no gold CTA), card is at the top and pushes the HUD down, and the whole map is dimmed. Mockup puts a larger gold-titled card at the bottom. | Confirmed |
| V-11 | Medium | both | 30-lesson-step-1 | In the dimmed HUD the gold amount is missing (coin icon only). Two stacked hero cards overlap the dial pad at the bottom, and the fog edge of the map runs under the pad. | Confirmed (missing gold may be a dimming artifact) |
| V-12 | Low | both | 01, 51 | Hamburger and End Turn are flat dark rectangles, low contrast on the navy bar; End Turn, the main action, is visually weakest. Height about 40px at 375. Mockup uses gold-bordered blue buttons. | Confirmed (size suspected) |
| V-13 | Low | both | 01, 51 | Dial pad cells are dim grey on dark grey (disabled look) and occupy the bottom-left although the dial is optional. It crowds the hero/city cards. | Confirmed |
| V-14 | Low | both | 06 | Building labels are small (about 11px at 375) with drop shadow over sky/grass; "Market 400g" and "City Hall" touch the stat chips. Plot icons are flat glyph tiles with "+" and padlock badges: consistent but crude vs the mockup. | Confirmed |
| V-15 | Low | both | 06, 01 | The castle art shows a hard square edge against sky/grass (also in the mockup, so parity), and a visible square seam on the map tile. | Confirmed (minor) |
| V-16 | Low | both | 51 vs 53/55 | Route colour differs between previews (pink in 51, yellow in 53 and 55) with no legend; the message "Combat ahead. Tap again to attack." sits at the top of the panel, far from the marker. | Confirmed |
| V-17 | Low | both | 51 | Guard zones are outlined with cream stair-step borders; clear enough but unlabelled and with no strength hint. | Suspected (usability only) |

## Combat preview (51, 53, 55)
- Marker: about 60px at 375, the most prominent item on the map, real artwork (no emoji). Good.
- Route: line with a start dot and the swords at the end (51, 55). In 53 the interrupted route ends at the swords but see V-9.
- Not confusing for a direct attack. The interrupted diagonal in 53 is less clear.
- Message text is white on black and readable.

## Mockup parity
| Screen | Mockup | Actual | Parity |
|---|---|---|---|
| City Details | Back/close header, gold/tier/income bar, castle plus plot buttons with cost pills and alert badge, garrison strip, hero line, gold Transfer CTA | Tabbed v0.10 page with < > arrows, chips, scrolling (06) | Not met |
| Hero and Army | Serif gold title, header buttons, portrait card, 4 stat cards, army row, artifact grid, Split army + Done | "Army and Settlement", Artifacts button, stat cards, artifact row, army row, Disband, Done (13) | Partial |
| Troop transfer | Dedicated "Move troops" modal with two panels, slider, CTA | Inline in Troops tab (04) | Not met |
| Tutorial | Bottom card, gold serif title, body text, gold Show me, progress bar | Top card, one-line header, dark buttons, dimmed map (30) | Not met |
| Typography | Serif gold headings | Sans headings throughout | Not met |

## Could not judge
- Physical-device rendering, safe areas, notch and home indicator (all emulated).
- Exact touch-target pixels; 44pt statements are eyeballed from scaled images.
- Screenshots not opened: 03, 05, 07-12, 20, 22-24, 31-34, 40, 50, 52, 54, g0, g1, 55 at 375, 53 at 430, and the large mockups for hero and tutorial. Parity for those is unassessed.
- Animation, drag, scroll reachability, and whether the missing gold number in 30 is only dimming.
