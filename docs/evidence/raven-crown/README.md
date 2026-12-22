# Map asset validation

| Check | Result |
| --- | --- |
| PNG integrity, dimensions, transparency and manifest coverage | PASS · 64 assets |
| All settlement orientations and footprints | PASS · 16 variants, 384 × 384, 3×3 contact sheet, centered edge apron |
| Road and river joins | PASS · 15 masks per network, byte-identical connected edges |
| Mounted silhouettes and anchors | PASS · independent review at 27, 40 and 48 pixels |
| Godot 4.7.2 import and Web release export | PASS · release PCK 23,951,296 bytes including the base game |
| Standalone Godot showcase | PASS · native 390 × 844 at 24, 32 and 48 px/cell |
| Campaign wiring, live browser acceptance and physical iPhone | NOT VERIFIED · standalone asset scope |

Imported pack textures total 2,193,544 bytes. The settlement category uses
1,219,092 bytes with Godot lossy import at quality 0.8. Terrain uses 895,384
bytes with lossless import. Mounted sprites use 78,768 bytes. Estimated
RGBA8 memory with all of them loaded is 13 MiB without mipmaps.

The independent visual reviewer cleared the final settlement artwork for
integration. The village side gates gained brighter lamps and open entrances.
The east and west developed town gates remain subtler at 84 pixels than
their north and south counterparts. The mounted silhouettes stay readable
at minimum size, with finer details harder to distinguish on dark mounts.

Browser validation did not run after the local preview server launch was
blocked by the execution policy. The screenshots in this directory are
standalone native Godot or static artwork compositions as described.
