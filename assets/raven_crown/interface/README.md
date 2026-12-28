# Raven Crown portrait and interface integration

All portrait PNGs are opaque, centered and free of rendered labels or stats.
Use troop portraits for both garrison and visiting-army stacks. Spearmen use
troop-spearmen.png. Fliers use troop-fliers.png for the ordinary giant eagle
slot. Keep quantities, troop provenance, capacity and selection state in the
existing controls. City thumbnails follow settlement culture and development
stage. Current ownership comes from the live badge.

| Element | Resource |
| --- | --- |
| Pages, windows, plates and buttons | Drawn by scripts/ui/realm_ui.gd without pictures. The oak, parchment and toolbar pictures were removed in 0.17.7 (#854). |
| Main menu title | Drawn from the game's fonts by scripts/ui/menu_title.gd (#787). interface/title-crest.png is the former crest; the game no longer uses it and it is left out of the game pack. The iOS launch picture is the approved launch@2x.png, see assets/backgrounds/README.md. |
| Main menu actions | Live text and assets/ui/menu-sword.svg (#787). |
| Gold, day and combat icons | Reuse assets/ui/hud-gold.svg, assets/ui/hud-day.svg and assets/map-markers/crossed-swords.png. |
| Construction, selection and movement | Reuse StatusBadge, the exact MP frame and the route markers. The live state controls appearance and labeling. |

Rebuild from the preserved original illustration files with Python and Pillow:

    python tools/raven_crown/build_portraits.py <source-png-directory> <source-inventory-json> <staging-directory>
