# Raven Crown settlement sprites

Each PNG is straight-alpha RGBA, 384×384 pixels. Draw it over the entire 3×3 logical footprint. The source tile size is 128×128. The top-left draw anchor is the engine gate cell minus the facing offset below.

| Facing | Gate offset | Exterior connection in source pixels |
| --- | --- | --- |
| North | (1, 0) | (192, 0) |
| East | (2, 1) | (384, 192) |
| South | (1, 2) | (192, 384) |
| West | (0, 1) | (0, 192) |

Look up the variant by settlement culture, development stage and engine gate facing. The owner indicator belongs in the renderer as an independent overlay. Use the footprint index for fog, hit-testing, visiting-army placement and movement.

The contact sheet outlines the expected gate cell in gold. This overlay shows the contract and does not establish that the painted gate matches it. Inspect each sprite at the target map scale to verify the gate, silhouette and road join.

The heraldry painted into each structure belongs to its culture. A settlement's live banner, outline and badges are drawn from gameplay state independently of the culture art.

For reproducibility, run the generator from the project root with a JSON file mapping each sprite stem to its original generation PNG. The generated manifest records each original filename and SHA-256. Agent 1's source inventory is `C:/Users/LocalUser/AgentHandover/WotLC/settlement-sources.json`. The source PNGs remain in the built-in image generation directory and are outside web export. The south-gate human castle is an edit of the east-gate castle, keeping the full keep and courtyard in the same perspective.
