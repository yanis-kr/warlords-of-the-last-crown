# Raven Crown portrait and interface integration

All portrait PNGs are opaque, centered and free of rendered labels or stats.
Use troop portraits for both garrison and visiting-army stacks. Spearmen use
troop-spearmen.png. Fliers use troop-fliers.png for the ordinary giant eagle
slot. Keep quantities, troop provenance, capacity and selection state in the
existing controls. City thumbnails follow settlement culture and development
stage. Current ownership comes from the live badge.

| Element | Resource |
| --- | --- |
| Top toolbar | interface/toolbar-style.tres at 390 × 53. toolbar.png is the 887 × 120 master, kept for rebuilding and left out of the export. |
| Hero and city carousels | interface/carousel-style.tres. A 54 px panel leaves 44 px for the content. |
| Antique brass outline | interface/brass-frame-style.tres, drawn over the panel or portrait. |
| Carved oak | interface/carved-wood.png, also used by carousel-style.tres. |
| Navy enamel | interface/navy-button-style.tres with live button states. |
| Parchment | interface/parchment-style.tres at least 120 × 88 so the corner slices fit. |
| Scroll headers and footers | interface/scroll-header.png. The renderer places the title and can flip the ornament vertically for a footer. |
| Nordic corner ornament | interface/knot-corner.tres samples the original oak panel. Mirror on other corners. |
| Main menu title | Drawn from the game's fonts by scripts/ui/menu_title.gd (#787). interface/title-crest.png is the earlier title; it is only the source of the iOS launch picture and is left out of the game pack. |
| Main menu buttons and icons | Drawn by scripts/ui/menu_plate.gd (#787). interface/menu-plate-blue.png, menu-plate-dark.png and menu-icons.png are the earlier ones, not used and left out of the game pack. |
| Raven emblem | interface/raven.png, independent of the panel. |
| Occupied and empty slots | interface/slot-frame-style.tres above the portrait, or interface/empty-slot-style.tres by itself. |
| Gold, day and combat icons | Reuse assets/ui/hud-gold.svg, assets/ui/hud-day.svg and assets/map-markers/crossed-swords.png. |
| Construction, selection and movement | Reuse StatusBadge, the exact MP frame and the route markers. The live state controls appearance and labeling. |

This pack supplies higher-detail painted backgrounds for the procedural
RavenTheme skins. The existing theme continues to define fonts, live style
states, spacing and accessible status feedback. Interface resources are
standalone for the integration owner to wire into the campaign.

For an engine-level smoke check at the phone viewport:

    godot --headless --resolution 390x844 --script res://tools/raven_crown/interface_preview.gd

For a native image, omit --headless and append -- followed by the absolute
PNG destination. The width checks cover the toolbar, carousel, 44 px
carousel tiles and 44 px troop slots. Use the reviewed preview before
substituting a new frame or thickening a slice margin.

Rebuild from the preserved original illustration files with Python and Pillow:

    python tools/raven_crown/build_interface.py <source-png-directory> <output-directory>
    python tools/raven_crown/build_portraits.py <source-png-directory> <source-inventory-json> <staging-directory>
