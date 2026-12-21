# Interface artwork

`command-panel-v1.png` is original artwork generated with the built-in OpenAI ImageGen tool for #264, without reference images or third-party assets. Source `exec-dda0a3b6-8268-4c89-bbeb-ca7baa10dd44.png` was resized to 256 x 256 pixels for a nine-slice panel. The panel is drawn behind existing controls and does not add an input surface.

> Create one original UI background asset for a medieval fantasy strategy game's command panel. Front-facing square panel, dark muted deep umber leather center with extremely subtle hand-painted texture and no markings; the center 75 percent must be uniformly dark enough for pale text to read clearly. Around the outer edges, a narrow frame of aged dark bronze and carved wood, modest gold highlights, simple original vines and worn rivets only in the corners; symmetrical edges suitable for nine-slice scaling. Elegant illustrated fantasy book craftsmanship, clear shapes, understated and readable at phone size. No writing, lettering, symbols, icons, buttons, characters, scenery, logos, bright light, ornate central artwork or references to existing game interfaces. Fill the entire square, no transparent outside margin.

`attack-icon.svg` is an original crossed-swords interface icon drawn as SVG paths for #187. It was authored for this repository without tracing or using third-party artwork.

## HUD icon set (#234)

`hud-gold.svg`, `hud-day.svg` and `hud-crown.svg` are original 32 x 32 status-bar icons hand-authored as SVG paths for #234 by the release agent (Claude, claude-sonnet-5-5) for this repository. They were drawn from basic shapes in the palette of `attack-icon.svg` (dark umber outline, gold and bronze fills); no third-party artwork, tracing, reference images or generation tools were used. They are shown at 20 to 28 px beside the status text, which keeps its text labels for accessibility, and add no input surface. License: same as the repository.

## v0.12 status and marker glyphs (procedural)

Purpose: Built, Available, Building, Need gold, Locked, Busy, battle, level-up and troops-ready badges (`scripts/ui/status_badge.gd`) and the settlement map markers (`terrain_board.gd`, completed tick, troops pennant, undefended slash).
Creator: drawn in code with Godot `draw_*` primitives by the project's Claude Code agent session. No raster source, no third-party reference, no external asset, so there is no licence to carry. Colours are the shared palette in `StatusBadge.COLORS`; colour is never the only signal, each status has its own shape.
