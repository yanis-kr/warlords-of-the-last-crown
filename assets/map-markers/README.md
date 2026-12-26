# Extra Small map markers

The 128 × 128 transparent WebP contains four 64-pixel cells ordered army, capital, chest and Obelisk. OpenAI ImageGen produced the source artwork for [issue #119](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/119) with no references or third-party assets. The source is `exec-f6a194b9-c117-40ea-a039-b810dd5af5ea.png`. Each sprite was cropped, resampled and packed into the atlas. Faction frames and selection rings are drawn by the game.

The prompt requested an original painterly medieval fantasy map sprite atlas with four isolated subjects on transparency. The subjects were two steel-helmeted soldiers behind a blue standard, an ivory three-tower castle keep, a closed amber wooden chest with iron bands and a gray-green Obelisk with a bright aqua glyph. It specified clear silhouettes at 20 pixels, a slight isometric angle and no labels or ground patches.

## Treasure chest landmark

OpenAI ImageGen generated the original transparent chest artwork on December 17, 2026, without reference images, third-party assets or protected game designs. The unchanged generated source is [`treasure-chest-source.png`](treasure-chest-source.png). `tests/tools/prepare_chest_marker.gd` resamples it to the 256 × 256 runtime sprite [`treasure-chest.png`](treasure-chest.png). The `Landmark.CHEST` renderer uses this asset on visible and remembered chest sites; the existing explored tint, fog visibility, tile target and reward contracts are unchanged.

> Original asset prompt: Create one original medieval-fantasy map reward sprite: a sturdy closed treasure chest, viewed from a high three-quarter overhead angle. Warm honey-brown oak planks, broad dark iron corner bands and a small brass lock, a little gold glint at the lock. Entire chest isolated, centered, with generous transparent margin and a clean silhouette. Rich hand-painted gouache with textured brushwork and strong natural highlights and shadows, matching the visual finish of a premium illustrated strategy map. Keep the silhouette bold, uncluttered, legible at 24 pixels, and approximately square. Transparent background. No ground, cast shadow, text, lettering, numbers, gems, people, props, border, UI, symbols, logos, brand marks, familiar character designs, or reference to any existing game. Original artwork only.

## Village sites

OpenAI ImageGen produced the original village sprite for [issue #219](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/219). The prompt requested two timber-framed cottages with broad thatched roofs in a compact overhead silhouette, using no reference images or third-party assets. The source is `exec-cb407b2a-ed78-49ff-be3d-ee7959041120.png`. The transparent margins were trimmed and the art was resampled to a 128 × 128 PNG.

The board shows the cottage silhouette at non-capital settlement sites. Ownership comes from the active faction's scouted information. Remembered sites are dimmed and undiscovered sites stay hidden. Buildings and troop strength can change without changing the map silhouette.

## Castle artwork (in progress)

`castle-v2.png` is original artwork generated with built-in OpenAI ImageGen for #231 without references or third-party source assets. Source `exec-788c616b-7fa6-4d25-b443-57e28b31873f.png` was resized to 384 x 256 while retaining transparency. The illustration has no faction banners or fixed gate; owner and the actual gate are drawn from scouted engine data. Footprint cells and fog remain authoritative for rendering and interaction.

> Use case: stylized-concept. Original game asset for a medieval fantasy strategy map: a compact stone fortress on a truly transparent background, seen from an elevated overhead angle, contained within a wide 3:2 rectangle. Attractive hand-painted gouache illustration, distinct tower silhouettes, a courtyard and battlements, warm weathered sandstone and natural slate gray roofs. All sides have continuous walls; no prominent door, gate, entrance, flag, banner, crest, faction color or markings, because gates and faction ownership will be drawn dynamically in the game. The entire fortress is visible with clean transparent margins. Readable on a small mobile display. No text, numbers, UI, detached scenery, copyrighted or existing game art.

## Other markers

- `crossed-swords.png` (v0.11 #503): original illustration painted procedurally for this project (steel blades, gold guards, leather grips, dark halo). Marks the square where a previewed move triggers combat.
