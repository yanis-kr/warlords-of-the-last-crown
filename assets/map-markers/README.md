# Extra Small map markers

The 128 × 128 transparent WebP contains four 64-pixel cells ordered army, capital, chest and Obelisk. OpenAI ImageGen produced the source artwork for [issue #119](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/119) with no references or third-party assets. The source is `exec-f6a194b9-c117-40ea-a039-b810dd5af5ea.png`. Each sprite was cropped, resampled and packed into the atlas. Faction frames and selection rings are drawn by the game.

The prompt requested an original painterly medieval fantasy map sprite atlas with four isolated subjects on transparency. The subjects were two steel-helmeted soldiers behind a blue standard, an ivory three-tower castle keep, a closed amber wooden chest with iron bands and a gray-green Obelisk with a bright aqua glyph. It specified clear silhouettes at 20 pixels, a slight isometric angle and no labels or ground patches.

## Landmark rewards

OpenAI ImageGen produced the original transparent atlas in [issue #205](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/205). The source is `exec-a48e344a-2a44-477a-b655-ab551d775001.png`, copied unchanged as `landmark-rewards.png`. The prompt requested an original painterly reliquary, wayside fountain, neutral camp and danger crest in a 2 × 2 grid. It used no reference images, third-party assets or existing game names.

The game uses the atlas quadrants in that order and caps the imported size at 256 pixels. The guard crest can appear on its own or as a badge on an already known landmark. The board uses the active faction's scouted landmark data for the type and guard status, including the dimmed markers of previously explored tiles.

## Artifact reward tiers

[`artifact-rewards.png`](artifact-rewards.png) is an original two-cell transparent atlas generated with the built-in OpenAI ImageGen tool on December 17, 2026. It uses no reference images, third-party assets or protected game designs. The generated source is retained unchanged in [`artifact-rewards-source.png`](artifact-rewards-source.png); each square cell was cropped to 128 × 128 and packed into the runtime atlas. The first cell is a lesser silver-and-teal medallion, the second a golden crown relic. The map renderer selects between them using only the existing scouted `ultimate` tier boolean, never the hidden artifact identity. Remembered landmarks are tinted by the same fog-safe path as before.

> Original asset prompt: Create an original transparent two-cell sprite atlas for a mobile medieval fantasy strategy map. Left: a lesser silver reliquary medallion with teal gem. Right: a distinct powerful gold crown relic with sapphire. Matching elevated three-quarter view, hand-painted gouache, readable at 24–48 pixels, transparent background; no labels, text, frames, protected symbols or copied game art.

## Treasure chest landmark

OpenAI ImageGen generated the original transparent chest artwork on December 17, 2026, without reference images, third-party assets or protected game designs. The unchanged generated source is [`treasure-chest-source.png`](treasure-chest-source.png). `tests/tools/prepare_chest_marker.gd` resamples it to the 256 × 256 runtime sprite [`treasure-chest.png`](treasure-chest.png). The `Landmark.CHEST` renderer uses this asset on visible and remembered chest sites; the existing explored tint, fog visibility, tile target and reward contracts are unchanged.

> Original asset prompt: Create one original medieval-fantasy map reward sprite: a sturdy closed treasure chest, viewed from a high three-quarter overhead angle. Warm honey-brown oak planks, broad dark iron corner bands and a small brass lock, a little gold glint at the lock. Entire chest isolated, centered, with generous transparent margin and a clean silhouette. Rich hand-painted gouache with textured brushwork and strong natural highlights and shadows, matching the visual finish of a premium illustrated strategy map. Keep the silhouette bold, uncluttered, legible at 24 pixels, and approximately square. Transparent background. No ground, cast shadow, text, lettering, numbers, gems, people, props, border, UI, symbols, logos, brand marks, familiar character designs, or reference to any existing game. Original artwork only.

## Obelisk fragment landmark

OpenAI ImageGen generated the original transparent obelisk artwork on December 17, 2026, without reference images, third-party assets or protected game designs. The source was revised from the initial generated draft to make the carved blue-gray stone body and broad tiered base clearer at phone map scale, while preserving the turquoise crystal. The final generated source is [`obelisk-source.png`](obelisk-source.png). `tests/tools/prepare_obelisk_marker.gd` pads it to a square and resamples it to the 256 × 256 runtime sprite [`obelisk-reward.png`](obelisk-reward.png) without distorting proportions. The existing `Landmark.FRAGMENT` scouted-marker path still controls visibility and dimming, including the collected-fragment state; the marker remains centered on the same target tile and changes no engine rule.

> Revised prompt: Widen the original transparent, upright carved blue-gray granite obelisk and its broad tiered base so the silhouette reads at 24 pixels. Keep the vivid turquoise crystal, clear stone planes, painterly medieval fantasy gouache style, full object centered on transparent background and modest margins. Preserve the established design; add no text, ground, cast shadow, scenery, border or interface elements.
## Village sites

OpenAI ImageGen produced the original village sprite for [issue #219](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/219). The prompt requested two timber-framed cottages with broad thatched roofs in a compact overhead silhouette, using no reference images or third-party assets. The source is `exec-cb407b2a-ed78-49ff-be3d-ee7959041120.png`. The transparent margins were trimmed and the art was resampled to a 128 × 128 PNG.

The board shows the cottage silhouette at non-capital settlement sites. Ownership comes from the active faction's scouted information. Remembered sites are dimmed and undiscovered sites stay hidden. Buildings and troop strength can change without changing the map silhouette.

## Castle artwork (in progress)

`castle-v2.png` is original artwork generated with built-in OpenAI ImageGen for #231 without references or third-party source assets. Source `exec-788c616b-7fa6-4d25-b443-57e28b31873f.png` was resized to 384 x 256 while retaining transparency. The illustration has no faction banners or fixed gate; owner and the actual gate are drawn from scouted engine data. Footprint cells and fog remain authoritative for rendering and interaction.

> Use case: stylized-concept. Original game asset for a medieval fantasy strategy map: a compact stone fortress on a truly transparent background, seen from an elevated overhead angle, contained within a wide 3:2 rectangle. Attractive hand-painted gouache illustration, distinct tower silhouettes, a courtyard and battlements, warm weathered sandstone and natural slate gray roofs. All sides have continuous walls; no prominent door, gate, entrance, flag, banner, crest, faction color or markings, because gates and faction ownership will be drawn dynamically in the game. The entire fortress is visible with clean transparent margins. Readable on a small mobile display. No text, numbers, UI, detached scenery, copyrighted or existing game art.
## Human hero map illustration

`human-hero-v1.png` is original artwork generated with built-in OpenAI ImageGen for #252, without reference images or third-party source assets. Source `exec-3da3997a-88c6-40dc-a448-9d6447c9aceb.png` was scaled to fit a transparent 128 x 128 image. The illustration is a representative marker for the active player's Human armies containing a hero, not a portrait of a particular character. Opponents, hero-less armies and unsupported civilizations retain generic markers; active Orc heroes have their own illustration.

> Produce a single original painterly fantasy strategy map sprite: a mounted medieval knight shown in side profile, white steel helmet and bright silver armor, a warm chestnut horse with pale cream mane, high-angle view, full figure isolated on transparent background. Make the silhouette iconic and readable at 24 pixels using luminous highlights, strong but natural color contrast and simplified, substantial shapes. Rich illustrated gouache and textured brushstrokes suitable for an original serious medieval fantasy game, detailed enough to look like painted miniature artwork, not a flat icon, clip art or cartoon. No text, ground, drop shadow, background, border, banner, insignia, faction colors or recognizable existing game design.

## Orc hero map illustration

`orc-hero-v1.png` is original artwork generated with built-in OpenAI ImageGen for #257, without reference images or third-party source assets. Source `exec-e4b70ba3-101e-4f3f-b648-7f2f02036003.png` was scaled to fit a transparent 128 x 128 image. It represents the active player's Orc armies containing a hero and is not a portrait of a particular character. Opponents and hero-less armies retain generic markers.

> Create one original painted strategy-map sprite, side profile of a heroic green Orc mounted on a stocky pale sandy-tan boar with big ivory tusks. The Orc has bright lime green face and arms, pale bronze armor and an off-white fur mantle; strong, well separated color masses and generous luminous highlights keep both rider and mount recognizable at 24 pixels on a dark map badge. Entire figures fit the image. High three-quarter view, rich textured gouache medieval fantasy book illustration with simplified detail, serious and appealing, not a cartoon or flat icon. Transparent background; no text, banner, insignia, symbols, logos, faction colors, ground, drop shadow or interface. Original design without existing game references.


## Neutral monster band

`neutral-monsters-v1.png` is original artwork generated with built-in OpenAI ImageGen for #278, without reference images or third-party source assets. It is the unchanged source `exec-63ad5a78-94f0-44d9-88f4-d76021b033a1.png`; the Godot import caps its rendered texture size for mobile use. The single generic image represents known hostile neutral encounters, not their actual unit types, counts or composition. Remembered markers use the same dimming as other known landmarks; unexplored locations are hidden. Existing guard badges on protected rewards remain separate.

> Create one original painterly medieval fantasy strategy map sprite: a small menacing neutral monster band of two distinct anonymous creatures, a stocky ochre furred horned beast and a green reptilian creature, standing together with an immediately readable compact silhouette, facing slightly toward the viewer, high three-quarter overhead view. Rich handcrafted gouache with warm gold highlights, earthy greens, deep umber outlines and subtly textured brushwork; serious illustrated fantasy-book quality, simplified substantial forms so it reads at 24 pixels. Show the entire figures, together as one coherent icon with generous transparent margins. This is a generic representative marker: no weapons or insignia identifying specific factions, no text, numerals, logos, banners, borders, pedestals, ground, cast shadow or scenery. Transparent background. Entirely original artwork; do not imitate or reference any existing game or character.

- `crossed-swords.png` (v0.11 #503): original illustration painted procedurally for this project (steel blades, gold guards, leather grips, dark halo). Marks the square where a previewed move triggers combat.
