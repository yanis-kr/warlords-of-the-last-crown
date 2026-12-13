# Extra Small map markers

The 128 × 128 transparent WebP contains four 64-pixel cells ordered army, capital, chest and Obelisk. OpenAI ImageGen produced the source artwork for [issue #119](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/119) with no references or third-party assets. The source is `exec-f6a194b9-c117-40ea-a039-b810dd5af5ea.png`. Each sprite was cropped, resampled and packed into the atlas. Faction frames and selection rings are drawn by the game.

The prompt requested an original painterly medieval fantasy map sprite atlas with four isolated subjects on transparency. The subjects were two steel-helmeted soldiers behind a blue standard, an ivory three-tower castle keep, a closed amber wooden chest with iron bands and a gray-green Obelisk with a bright aqua glyph. It specified clear silhouettes at 20 pixels, a slight isometric angle and no labels or ground patches.

## Landmark rewards

OpenAI ImageGen produced the original transparent atlas in [issue #205](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/205). The source is `exec-a48e344a-2a44-477a-b655-ab551d775001.png`, copied unchanged as `landmark-rewards.png`. The prompt requested an original painterly reliquary, wayside fountain, neutral camp and danger crest in a 2 × 2 grid. It used no reference images, third-party assets or existing game names.

The game uses the atlas quadrants in that order and caps the imported size at 256 pixels. The guard crest can appear on its own or as a badge on an already known landmark. The board uses the active faction's scouted landmark data for the type and guard status, including the dimmed markers of previously explored tiles.

## Village sites

OpenAI ImageGen produced the original village sprite for [issue #219](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/219). The prompt requested two timber-framed cottages with broad thatched roofs in a compact overhead silhouette, using no reference images or third-party assets. The source is `exec-cb407b2a-ed78-49ff-be3d-ee7959041120.png`. The transparent margins were trimmed and the art was resampled to a 128 × 128 PNG.

The board shows the cottage silhouette at non-capital settlement sites. Ownership comes from the active faction's scouted information. Remembered sites are dimmed and undiscovered sites stay hidden. Buildings and troop strength can change without changing the map silhouette.
