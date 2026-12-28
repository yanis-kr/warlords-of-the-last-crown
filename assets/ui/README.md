# Interface artwork

`attack-icon.svg` is an original crossed-swords interface icon drawn as SVG paths for #187. It was authored for this repository without tracing or using third-party artwork.

## HUD icon set (#234)

`hud-crown.png` is the crown of the approved app icon (`platform/ios/app-icon.png`, #787), cut out by `tools/build-crown-icon.py` (#872). It replaced a drawn crown with gems in 0.17.10. Rebuild it when the app icon changes.

`hud-gold.svg` and `hud-day.svg` are original 32 x 32 status-bar icons hand-authored as SVG paths for #234 by the release agent (Claude, claude-sonnet-5-5) for this repository. They were drawn from basic shapes in the palette of `attack-icon.svg` (dark umber outline, gold and bronze fills); no third-party artwork, tracing, reference images or generation tools were used. They are shown at 20 to 28 px beside the status text, which keeps its text labels for accessibility, and add no input surface. License: same as the repository.

## v0.12 status and marker glyphs (procedural)

Purpose: Built, Available, Building, Need gold, Locked, Busy, battle, level-up and troops-ready badges (`scripts/ui/status_badge.gd`) and the settlement map markers (`terrain_board.gd`, completed tick, troops pennant, undefended slash).
Creator: drawn in code with Godot `draw_*` primitives by the project's Claude Code agent session. No raster source, no third-party reference, no external asset, so there is no licence to carry. Colours are the shared palette in `StatusBadge.COLORS`; colour is never the only signal, each status has its own shape.
