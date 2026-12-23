# City buildings and backdrops

## Human kingdoms (#598)

OpenAI ImageGen generated two transparent sheets and one opaque landscape for this project. The ten individual buildings were extracted and scaled to 256×192. The three-terrace backdrop is 780×1160. See ../manifest.json for source hashes, transformations and licensing. No third-party artwork was used.

## Legacy Orc stand-ins

- Tool: `node tools/build-city-art.cjs` (deterministic composition, no image generation).
- Sources, all already in this repository with their own provenance: `../plates/city-human.png` (barracks, stables, tavern, market, town hall), `../plates/city-orc.png` (Orc sky and fortress), `../objects/lodge.png` (archery range), `../objects/eagle_nest.png` (aerie), `../objects/forge.png` (siege workshop), `../objects/academy.png` (city hall), `../settlements/human-castle-south.png` (city walls), `../terrain/` meadow and fir tiles.
- Transformations: cut out, scaled, soft shadow added; the Orc set recolours blue slate and cloth to dark red. The cobbles are drawn by the script.
- Licence: the same as the source files. Third-party material: none.
