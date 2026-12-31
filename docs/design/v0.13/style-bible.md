# Raven Crown style bible

One page for anyone adding art to v0.13 or later ([TAD 30](../../TAD.md#30-platforms-and-layout), #567). Read it with [art-handoff.md](art-handoff.md), which covers file paths, anchors and delivery.

## Look

- **Place and mood:** a northern medieval kingdom, painted by hand. Weathered stone, dark oak, wool and mail, antique brass.
- **Finish:** painted detail with a clear silhouette. No pixel art, no flat vector icons for objects, no photographs.
- **Map view:** a straight-down square grid. Buildings face north-up in a slight elevated view and fill their cells. No perspective landscapes inside a tile.
- **Restraint:** terrain stays quiet so that heroes, settlements and markers read first. A map object must be recognisable at 24 px, a portrait at 44 px.
- **Never painted in:** text, numbers, troop counts, movement, ownership, selection, fog. The game draws those. Blue cloth inside an illustration is decoration, not ownership.

## Anchor board

![Meadow, human castle, spearman, sword, oak panel, dragon lair](anchor-board.png)

These five shipped files are the reference for new pictures. The oak panel on the board was removed in 0.17.8 (#854). Supply the nearest one as the reference image and compare the result with it side by side.

| Slot | File under `assets/raven_crown/` | Sets the standard for |
| --- | --- | --- |
| Terrain | `terrain/meadow-1.png` | Ground colour, low contrast, tile edges |
| Settlement | `settlements/human-castle-east.png` | View, stone, footprint, gate and road stub |
| Portrait | `portraits/troop-spearmen.png` | Crop, face detail, sky backdrop |
| Icon | `artifacts/sword_of_dominion.png` | Single object on dark ground, metal and gems |
| Creature | `objects/dragon_lair.png` | Creature colour, silhouette on transparency |

## Palette and type

The interface is night blue and gold (#837). `scripts/ui/realm_ui.gd` defines its palette and pieces and wins if the two ever differ. One filled gold button is the main action; a chosen tab or option turns gold.

| Name | Hex | Name | Hex |
| --- | --- | --- | --- |
| Page | `081427` | Text | `f4efe2` |
| Top of the page | `17304d` | Quiet text | `b9c4d2` |
| Plate | `152b43` | Gold words | `f8d78e` |
| Pressed or empty plate | `0d1d30` | Gold fill | `f0c87b` |
| Edge | `50677f` | Words on gold | `1b1a26` |
| Good | `84d9ab` | Bad | `ff9d7a` |
| Needs the eye | `ffc360` | | |

Text uses Gelasio; Pirata One is for display titles only. Text on the page keeps a contrast of 10:1, every other enabled text pair 4.5:1 (disabled buttons are lower). The test suite checks the main pairs listed in `tests/v013_hud_acceptance.gd`; add a new pair there when you introduce one.

## Prompt templates

The exact prompts behind the v0.13 pack were not kept, only summaries in the three `docs/evidence/raven-crown*/provenance.csv` files. These templates are **rebuilt from those summaries** and have not been used to regenerate a shipped file. Replace the parts in braces, and keep everything else fixed.

| Class | Template |
| --- | --- |
| Terrain | Original seamless top-down terrain tile for a medieval fantasy strategy map: {ground}. Painted, quiet and low in contrast, even light, edges that repeat. No objects, roads, text or border. |
| Settlement | Original {culture} {settlement type} game sprite, fixed north-up square footprint, one gate and dirt connection at the {side} edge midpoint, painted northern medieval miniature, isolated transparent background. No flags, text or numbers. |
| Portrait | Original painted head-and-shoulders portrait of {subject}, centered and opaque, {clothing and equipment}, northern medieval setting. Readable at 44 pixels. No text, frame or badge. |
| Icon | Original painted {object}, {material and one distinguishing detail}, single centered object on a plain dark ground. No text or frame. |
| Panel | {Material} interface panel with {edge ornament}, empty center and no rendered text. Corners stay inside the nine-slice margins. |
| Creature or map object | Original painted {subject}, one clear silhouette readable at 24 pixels, transparent map sprite. No ground patch, text or ownership colour. |

## Making and recording an asset

1. Generate from the template with the matching anchor as the reference. Generate each gate direction as its own picture instead of rotating one, because the view stays north-up.
2. Check it on the map at 24, 32 and 48 px per cell, beside its anchor.
3. Resize and trim with the scripts in `tools/raven_crown/`. Interface art keeps its documented nine-slice margins.
4. Record it: a row in the matching `docs/evidence/raven-crown*/provenance.csv` **and** an entry in `assets/raven_crown/manifest.json` with source and licence. From now on store the full prompt, not a summary. The test suite fails if a shipped Raven Crown file has no source or licence.
5. Stay inside the size budget. CI fails if the web pack grows more than 10 MB over v0.12.

All of this art is AI-generated original work. The wording of its licence is the owner's decision (D8 in the TAD) and is still open.
