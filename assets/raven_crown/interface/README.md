# Raven Crown portrait and interface integration

All portrait PNGs are opaque, centered and free of rendered labels or stats.
Use troop portraits for both garrison and visiting-army stacks. Spearmen use
troop-spearmen.png. Fliers use troop-fliers.png for the ordinary giant eagle
slot. Keep quantities, troop provenance, capacity and selection state in the
existing controls. City thumbnails follow settlement culture and development
stage. Current ownership comes from the live badge.

| Element | Resource |
| --- | --- |
| Top toolbar | interface/toolbar-style.tres at 390 × 53. |
| Carved oak | interface/carved-wood.png, stretched by scripts/ui/raven_theme.gd. |
| Parchment | interface/parchment.png, drawn by scripts/ui/parchment_page.gd. |
| Main menu title | Drawn from the game's fonts by scripts/ui/menu_title.gd (#787). interface/title-crest.png is only the source of the iOS launch picture and is left out of the game pack. |
| Main menu buttons and icons | Drawn by scripts/ui/menu_plate.gd (#787). |
| Gold, day and combat icons | Reuse assets/ui/hud-gold.svg, assets/ui/hud-day.svg and assets/map-markers/crossed-swords.png. |
| Construction, selection and movement | Reuse StatusBadge, the exact MP frame and the route markers. The live state controls appearance and labeling. |

Rebuild from the preserved original illustration files with Python and Pillow:

    python tools/raven_crown/build_interface.py <source-png-directory> <output-directory>
    python tools/raven_crown/build_portraits.py <source-png-directory> <source-inventory-json> <staging-directory>
