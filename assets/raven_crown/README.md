# Raven Crown art integration

The source tile is 128 pixels square. Draw each settlement into the full
three-by-three cell rectangle at any zoom. Compute the top-left cell by
subtracting the local gate offset from the engine's gate coordinate.

| Facing | Local gate | Edge port in 384-pixel sprite |
| --- | --- | --- |
| North | (1, 0) | (192, 0) |
| East | (2, 1) | (384, 192) |
| South | (1, 2) | (192, 384) |
| West | (0, 1) | (0, 192) |

Load the orientation selected by the footprint. Settlement culture comes
from the settlement identity. Render current ownership, construction status,
selection, fog and visiting armies using the existing live overlays. Use the
engine footprint index and movement rules for interaction.

Mounted sprites use a 128-pixel cell. Scale the square to the map cell and
draw selection and movement overlays from live values. Terrain layers are
visual and use the existing collision classification.

Preview from the project root with Godot:

    godot --path . --resolution 390x844 res://tools/raven_crown/showcase.tscn

The showcase displays runtime textures on a neutral meadow backing at three
sizes. Settlement previews include the logical tile grid. Check the gate
apron at the edge port and compare the variant's silhouette with the other
three facings. A PNG integrity check cannot identify an extra painted gate.

With Pillow installed, verify the runtime files and manifest:

    python tools/raven_crown/validate_pack.py --settlements

Mounted sprites face east. For west-facing movement, mirror the texture about
its centered cell anchor when the renderer supports horizontal facing.

For a native render of the first visible settlement page at 32 pixels per cell,
append the following arguments to the showcase command.

    -- --capture <absolute-png-path> settlements 32
