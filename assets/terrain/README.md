# Extra Small terrain

`extra-small.webp` is original generated artwork for this project, created with OpenAI ImageGen for [issue #112](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/112). No reference images, third-party assets, or existing game names were supplied. No third-party asset license was used.

The prompt requested an overhead painterly fantasy terrain atlas in a 4 × 2 grid. The first row shows grass, dirt, pine canopies, and ochre hills. The second row shows swamp, snow, slate mountains, and blue water. The source generation is `exec-cc748da1-4b65-47d2-b898-94946e8f14a2.png`. Each cell was cropped inside its edge, reduced to 64 × 64 pixels, and packed into a 256 × 128 WebP for the game.

The board draws connected road shapes and bridge decking over the textures. The campaign's terrain data controls travel and visibility.

## Mobile terrain refresh

`painterly-v2.png` is original artwork produced with the built-in OpenAI ImageGen tool for [issue #118](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/118). It contains a second version of the same eight terrain types. Each generated cell was cropped inside its edges and packed at 64 × 64 pixels. The source generation is `exec-e9e0cc80-ad19-45b3-bc7e-37224ddac868.png`. The original atlas remains in the repository.

> Create original raster terrain tiles for a painterly medieval fantasy strategy game played on a phone. Fill an exact 4-column by 2-row rectangular atlas edge to edge, eight equal cells, each purely overhead orthographic, with no padding, no text, no borders, no icons, no paths cut through, no character or architecture. Row 1 left to right: quiet muted sage-green meadow with just a few painterly meadow patches, warm clay-brown compacted dirt texture, grouped rounded deep emerald pine tree canopies with distinct silhouettes all around, rolling amber hills with soft readable shapes. Row 2 left to right: dark teal-green marsh with reeds and shallow pools, soft pale blue-gray snow, craggy violet-slate mountain peaks on stone, cool blue water with subdued broad curved ripples. Readable at a final 24px tile scale under map markers. Lush and inviting, use broad hand-painted gouache color masses, selective detail, clear terrain separation, even diffuse light, and quiet tile edges appropriate for repetition. A consistent classic fantasy map painting. Avoid stippling, digital noise, saturation, high frequency microdetail, gradients spanning cells, outlines, gaps, labels, game UI, bevels and isometric camera effects. Landscape aspect matching a four by two atlas.

## Illustrated terrain v3

`illustrated-v3.png` is original artwork generated with the built-in OpenAI ImageGen tool for #229, without reference images or third-party source assets. Two generated atlases were combined and resized to 512 x 256 pixels (128 x 128 per cell) for the existing terrain renderer; the previous atlases remain available. Generation sources: `exec-a6d22c8d-dc0e-4f69-982c-ff570753d3cf.png` (forest, hills, mountains and water) and `exec-4edc3995-593f-4db9-b188-c62b2aa82559.png` (grass, earth, marsh and snow).

> Use case: stylized-concept. Asset type: original game terrain atlas for an overhead medieval fantasy strategy map. Create eight separate square terrain textures arranged in an exact 4 columns by 2 rows grid, each cell filling its space edge-to-edge without borders. Row one: grassy meadow, warm earth, dense forest canopy, ochre hills. Row two: dark marsh, pale snow, slate mountains, blue water. Pure top-down orthographic, even lighting and quiet edges for tiled repetition. Hand-painted illustrated gouache with rich organic color masses, appealing detailed but readable at small phone-screen scale. Original medieval fantasy aesthetic. No characters, buildings, roads, text, numbers, logos, gridlines, interface, distinct copyrighted designs or recognizable existing game assets.

Quiet terrain prompt:

> Use case: stylized-concept. Original game asset: a 4 by 2 atlas of seamless overhead terrain textures for a medieval fantasy map viewed on a phone. Eight perfectly square cells, no borders or gaps. Row 1: plain sage green grass, plain muted brown earth, dark green forest canopies, muted ochre hills. Row 2: muted green marsh, pale blue-gray snow, gray rocky mountains, muted blue water. All eight terrain cells MUST tile seamlessly on opposite edges. Hand painted, soft gouache, atmospheric and natural, deliberate very broad quiet tonal shapes with extremely sparse detail. At small 24 pixel tile scale, surface must read as a calm continuous landscape without repeated flowers, rocks or identifiable motifs. No flowers, no bright flecks, no distinct repeating landmarks, no buildings, no roads, no characters, no text or interface, no copyrighted imagery. Original art.

## Evergreen scenery

`evergreens-v2.png` is original artwork generated with built-in OpenAI ImageGen for #244, without reference images or third-party assets. Source `exec-786f2961-90b4-4004-8087-6f50f2618665.png` was resized to 128 x 128 pixels while retaining transparency. Decorative placement is deterministic, derived only from already-known forest terrain, and never affects movement or hit testing.

> Use case: stylized-concept. Create a single original evergreen tree sprite for a medieval fantasy strategy game's adventure map, viewed from slightly elevated angle, on truly transparent background. One stout pine tree, clearly readable at 24 pixels: broad simple layered bough shapes, a warm brown trunk, deep forest-green outlines and selective light moss-green highlights, sparse painterly texture, charming hand-painted 1990s fantasy book illustration. Fill most of the square frame without cropping. No foliage clusters, tiny twigs, speckles or intricate details. No shadow, ground, text, logos, icons, or copied artwork.

## Mountain scenery

`mountain-v1.png` is original artwork generated with the built-in OpenAI ImageGen tool for #250, without reference images or third-party source assets. Source `exec-3b1939cd-254a-4d31-bf91-ae479ca27334.png` was scaled to 128 x 128 pixels with transparency for the map renderer. It is presentation only and uses the already-known mountain terrain cell.

> Create one original hand-painted medieval fantasy strategy map asset: a single rugged granite mountain peak with a few pale snow streaks, viewed from a high three-quarter overhead perspective, painterly illustrated texture with a crisp readable silhouette, natural cool gray stone and subtle warm sunlight. Isolated single mountain centered with generous transparent margins, no ground tile, no shadow outside the object, no text, no frame, no symbols, no buildings, no characters. Original artwork, do not imitate or reproduce any existing game assets.

## Illustrated road

`road-v1.png` is original artwork generated with built-in OpenAI ImageGen for #262, with no reference images or third-party assets. Source `exec-1e15b505-b236-48a4-a9d2-dc739a0d6af5.png` was resized to 128 x 192 pixels with transparency. Road connections use only terrain already known to the current player and have no effect on game rules or hit testing.

> Create one original game asset: a vertically oriented medieval fantasy dirt road segment viewed from a high overhead adventure-map angle. Painterly hand-illustrated 1990s fantasy strategy art, warm earthy ochre dirt with a few irregular small stones, worn wheel tracks and soft broken natural edges. The road runs exactly from the center of the top edge to the center of the bottom edge with consistent width, about 55% of image width; leave both sides genuinely transparent. No grass, buildings, shadows outside the road, characters, text, border, watermark or grid. It must connect to rotated copies at the center of a tile, and remain legible when shrunk to 64 pixels. Original artwork, no reference to any existing game asset.

`bridge-v1.png` is original artwork generated with built-in OpenAI ImageGen for #262, with no reference images or third-party assets. Source `exec-9d59339f-c539-4299-8e8d-46650e847b98.png` was resized to 128 x 64 pixels with transparency. The existing knowledge-limited bridge-axis test determines its orientation.

> Create an original single wooden bridge game sprite viewed directly from overhead for a medieval fantasy strategy adventure map. A sturdy weathered timber bridge spans horizontally from the left edge to the right edge, with individually painted planks and slim dark side rails, golden brown wood, simple clear silhouette and hand-painted fantasy book illustration texture. The whole bridge deck takes 60% of image height; transparent outside its silhouette, no water or ground, no ground shadow, no text, no icons, no border, no characters, no references to existing games. Recognizable when rendered at 32 pixels. Ends centered and suitable for adjoining dirt paths.
