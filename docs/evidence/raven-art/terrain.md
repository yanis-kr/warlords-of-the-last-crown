# Raven Crown terrain

All coordinates refer to the authoritative map grid. Select the asset from the connections the current viewer can see. Keep terrain, roads, and bridge legality in the game state.

- Draw meadow, road, and river tiles at 128 source pixels per logical cell, anchored at the cell's upper-left. Meadow tiles are opaque. Roads and riverbanks overlay the meadow with alpha.
- Road and river filename suffixes list connected ports in clockwise NESW order. For example, "river-sw.png" has south and west ports. Adjacent connected edges use byte-identical RGBA signatures. A dry or unconnected edge is fully transparent. River overlay edges include the shoreline; an endpoint closes the shoreline around the end of the channel.
- Bridge suffixes specify the direction of crossing. A north–south bridge uses a 128 × 256 image; an east–west bridge uses 256 × 128. Center the sprite on the crossing cell. Verify that the exposed ends meet the legal approach tiles before making this the live bridge renderer.
- Mountain and fir composites are 256 × 256 and 192 × 192. Place them over known mountain and forest terrain respectively. Center the decorative rocks and flowers in the chosen cell. All scenery is presentation-only.

The meadow, water, rocks, and flowers are original OpenAI ImageGen outputs guided by the approved v0.13 map. The road, mountains, firs, and bridges build on the original project art documented in "assets/terrain/README.md". The source files are kept outside export in "C:/Users/LocalUser/AgentHandover/WotLC/raven-terrain-sources".

Regenerate using Python 3 with Pillow from the repository root.

    python tools/build-raven-terrain.py <meadow.png> <river.png> <rock.png> <flowers.png>
    python tools/validate-raven-terrain.py --preview docs/evidence/raven-art/terrain-390x844.png

The preview renders a bridge, river bends and an endpoint, a road intersection, and multiple scenery variants at 390 × 844. It is a static compositor result. Runtime import and device-profile capture require the parent asset showcase.
