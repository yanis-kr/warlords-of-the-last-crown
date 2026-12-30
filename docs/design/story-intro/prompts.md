# Story introduction: image prompts

Prompts for the six paintings of the illustrated introduction ([#898](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/898)). [LORE.md](../../LORE.md) owns the story and [PRESENTATION.md](../../PRESENTATION.md#illustrated-introduction) owns the captions. The paintings made from them, with the final prompts and edits, are recorded in [assets/story/README.md](../../../assets/story/README.md).

## Which tool

Use **Codex with its built-in image generation**. The main menu valley and the crown icon were made with OpenAI ImageGen too, so it is the shortest way to a matching look, and it can take those files as references. The chat model (such as GPT-6.3 Astra) plans and judges the work; a separate GPT Image model paints. [OpenAI's Codex page](https://learn.chatgpt.com/docs/image-generation) says built-in generation counts toward the Codex limits and uses them 3 to 5 times faster than ordinary turns.

If painting 4 is still not good enough after three rounds, there are two other routes. Both may cost money and need the owner's approval first:

- the OpenAI API with `gpt-image-2.6-sunburst`, quality `high`, size `1024x1536`
- Midjourney, to explore a more painterly look, with the chosen picture then used as the style reference in Codex

## Format

- 2:3 portrait, 1024 × 1536. One painting serves every screen: above the caption on a phone, beside it on a wide screen.
- The lowest sixth fades into quiet night blue (`#081427`), the page color.
- Nothing important within 6% of the edges.
- Masters stay outside the repository's packed assets. Delivery files are WebP at quality 85 to 92, about 170 KB each, in `assets/story/`.

## Reference images

| Name | File | Use it for |
| --- | --- | --- |
| VALLEY | `assets/backgrounds/last-light.webp` | Brushwork, light, palette, the river valley and the Ancient Forge |
| CROWN | `platform/ios/app-icon.png` | The exact shape of the Crown |
| SWORD | `assets/raven_crown/artifacts/sword_of_dominion.png` | The Sword of Dominion |
| HELM | `assets/raven_crown/artifacts/helm_of_sovereignty.png` | The Helm of Sovereignty |
| SHIELD | `assets/raven_crown/artifacts/shield_of_eternity.png` | The Shield of Eternity |
| RING | `assets/raven_crown/artifacts/ring_of_abundance.png` | The Ring of Abundance |
| CLAIMANT | the approved painting 4 | The future ruler in paintings 5 and 6 |

The crown on the title crest (`title-crest.png`, with a red gem) is heraldry. Do not use it as the reference.

## Fixed descriptions

The prompts below already contain these where they apply. Keep the wording the same when you change a prompt.

- **The Crown:** five tapered, faceted golden points on a plain hammered band: a tall spearhead in the middle, two short points beside it, two tall outer points curving inward. No gems. **Before the breaking** it is whole, with no seams. **After the reforging** a thin line of glowing gold runs down the middle point and branches into the band.
- **The Ancient Forge:** a round stepped stone platform on a grassy rise above the river, with a black iron anvil in the center and a ring of tall carved standing stones and stone arches. **In painting 3** the stones are whole. **In painting 6** they are weathered and broken, as in VALLEY.
- **The future ruler:** an adult in a weathered wolf-grey wool cloak over dark mail and worn brown leather, with one bronze raven clasp at the shoulder. The hood is up in painting 4 and down in 5 and 6. Always seen from behind or with the face in shadow. Never describe a gender, age or face.
- **The raven:** one small raven watches in every scene. It was the emblem of the First King.

## Prompt to start Codex

Open Codex in a checkout of this repository that contains this file, and paste:

```text
Read docs/design/story-intro/prompts.md, docs/LORE.md and docs/design/v0.13/style-bible.md. You are the art director for the six story paintings in issue #898.

Use $imagegen. Open the reference files listed for each painting and pass them as reference images. Use each painting's prompt exactly as written.

Round 1: make painting 4 only, in three different versions. Save them as PNG in build/story-intro/ with names like 04-first-relic-a.png. Compare each with assets/backgrounds/last-light.webp and with the checklist in prompts.md. Show me all three, say which you recommend and what is wrong with each, then stop and wait for my choice.

Round 2, after I choose: make paintings 1, 3, 6, 2 and 5 in that order. Use the approved painting 4 as the CLAIMANT reference where a prompt names it. Make two versions of each, and use your best painting 1 as the reference for painting 2. Fix a small fault with a targeted edit that names the one change and keeps everything else, instead of generating again. Then make one contact sheet of the six best in story order, show it to me and stop.

Round 3, after I approve all six: export each to assets/story/ as WebP, 1024 x 1536, using the file names in prompts.md. Write assets/story/README.md with, for each picture, the full prompt including any edits, the references, the tool and model if it is reported, the date, the SHA-256 of the master and the license line used in assets/raven_crown/manifest.json.

Do not change game code, lore or captions. Do not use a paid API. Do not commit until I say so. If the tool returns another size, tell me the size you got. Do not stretch a picture to fit.
```

## The paintings

Make them in the order 4, 1, 3, 6, 2, 5. Painting 4 tests the style and the future ruler, and 1 and 3 fix the Crown and the Forge that 6 returns to.

### 1. The First Kingdom

File `01-first-kingdom.webp`. References: VALLEY, CROWN.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style and place reference: match its fine gouache and oil brushwork, warm honey-gold light against deep blue shadow, and its river valley. Image 2 shows the exact shape of the crown.

Scene: the golden age of an old kingdom, early on a clear summer morning. In the lower middle, seen from behind at a three-quarter distance, a king stands on a high stone terrace and looks out over his land. He wears a long deep-blue mantle. On his head is the crown from image 2: five tapered faceted golden points on a plain hammered band, no gems. The crown is whole, with no cracks and no glowing seams. It catches the first sun and is the brightest point in the picture.

Below the terrace, many small groups of riders and people on foot come together on one road beside a winding river. Their banners are plain cloth in different colors: red, green, ochre, blue and white. Beyond them stand pale stone castles, bridges and ripe fields, then blue mountain ridges. A raven sits on the terrace wall.

Mood: peace, scale and quiet majesty. Large calm sky in the upper third. The king fills no more than a third of the height. The lowest sixth of the picture is shadowed terrace stone that fades into plain night blue, #081427.

No text, letters, symbols on the banners, logos, border, frame or interface. No modern objects. Not a photograph, not a cartoon, not anime.
```

### 2. The fall

File `02-the-fall.webp`. References: VALLEY, the best painting 1.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style reference: match its fine gouache and oil brushwork and its deep blue shadows. Image 2 shows the same kingdom in its golden age: keep the same river, bridges, castles and mountain line, now years later and at war.

Scene: the kingdom falls, at dusk under a heavy storm sky. In the middle distance the great castle burns, with a broken tower and a tall column of smoke leaning to the right. The stone bridge below it has collapsed in the center. On the two banks, two armies face each other as dark masses of spears under torn red and torn green banners. In the foreground stands an empty stone throne on the cracked terrace, with a deep-blue mantle fallen across its steps. A raven takes off from the back of the throne.

Light: cold slate blue everywhere, with ember orange only at the castle, its reflection in the river and thin edges of light on the throne. The throne is the clearest shape in the picture.

Mood: grief and loss, not horror. No blood, no bodies, no wounds. The lowest sixth of the picture is dark broken stone that fades into plain night blue, #081427.

No crown in this picture. No text, letters, symbols on the banners, logos, border, frame or interface. Not a photograph, not a cartoon, not anime.
```

### 3. The breaking of the Crown

File `03-breaking-the-crown.webp`. References: VALLEY, CROWN, SWORD, SHIELD, RING. The Helm is left out on purpose: it is the relic buried at the forge.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style reference and shows the forge as a ruin: match its brushwork, and use the same round stepped stone platform, black iron anvil and carved standing stones. Here, centuries earlier, the stones are tall, whole and freshly carved. Image 2 shows the exact shape of the crown. Images 3, 4 and 5 show a sword, a shield and a ring.

Scene: night at the forge on the hill. Four hooded guardians in long plain undyed robes stand around the anvil with their faces in shadow. One has just brought down a heavy hammer. On the anvil the golden crown from image 2, with five tapered points and no gems, is splitting apart. White-gold light bursts up from the break.

Ribbons of golden light rise from the anvil and curve away across the sky in different directions, toward far mountains, forests and the river. Inside three of the nearest ribbons, small and half made of light, are the sword from image 3, the shield from image 4 and the ring from image 5. The other ribbons are only light. A raven flies beside one of them.

Light: everything is lit from the anvil. Deep midnight blue around it, gold on the inner faces of the stones and robes. The anvil is a little below the center.

Mood: solemn and sorrowful, a hard duty and not an evil ritual. Restrained magic: clean ribbons of light, no lightning, no glitter. The lowest sixth of the picture is dark stone steps and grass that fade into plain night blue, #081427.

No text, runes, letters, logos, border, frame or interface. Not a photograph, not a cartoon, not anime.
```

### 4. The first relic (make this one first)

File `04-first-relic.webp`. References: VALLEY, SWORD.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style reference: match its fine gouache and oil brushwork, its warm honey-gold light against deep blue shadow and its natural greens and ochres. Image 2 shows the exact sword.

Scene: centuries after a great kingdom fell, inside a roofless stone hall that the forest has taken back. Ivy, moss, ferns and young birch trees grow over fallen columns. In the lower middle a lone wanderer kneels on one knee, seen from behind and slightly from the left. The wanderer is an adult in a weathered wolf-grey wool cloak with the hood up, over dark mail and worn brown leather, with one bronze raven clasp at the shoulder. The face is not visible.

With one gloved hand the wanderer clears earth and roots from the sword in image 2. It lies half buried on a cracked stone slab: a straight bright blade, a flared golden cross-guard, a dark red grip and a round red gem in the pommel. A soft golden light wakes inside the blade. It reaches the wanderer's glove, the edge of the hood and the nearest ferns.

A shaft of pale morning light falls through the broken arch above. Through the arch, far away, a castle stands on a ridge. A raven watches from a fallen column.

Mood: hush, wonder, the first moment of a long road. The wanderer and the sword form one clear shape that reads at thumbnail size. The lowest sixth of the picture is dark earth and leaves that fade into plain night blue, #081427.

One person and one sword only. No crown. No text, runes, letters, logos, border, frame or interface. Not a photograph, not a cartoon, not anime.
```

### 5. The war for the relics

File `05-war-for-the-relics.webp`. References: VALLEY, CLAIMANT, SWORD, HELM.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style reference: match its fine gouache and oil brushwork and palette. Image 2 shows the main character: keep the same wolf-grey cloak, bronze raven clasp, dark mail and brown leather. Image 3 shows the exact sword and image 4 the exact helm.

Scene: the wanderer from image 2 has become a warlord. The warlord sits on a dark horse on a rise in the lower middle, seen from behind, with the cloak streaming to the left. The hood is down and the warlord wears the closed golden helm from image 4. The right hand raises the sword from image 3, and a quiet golden light runs along its blade.

Just below, the warlord's own spearmen, archers and riders move forward with plain wolf-grey banners. Across a shallow river ford two rival armies wait, one under plain dark red banners and one under plain dark green banners. Behind them stand a walled castle on a cliff and a mountain pass. Very small and far away, a dragon crosses the clouds above the peaks. A raven flies ahead of the warlord.

Light: a break in heavy clouds lets one wide beam of late gold sun fall on the ford and the raised sword. The rest is blue-grey.

Mood: courage and scale, the moment before the armies meet. No blood, no wounds, no bodies. Keep the crowd as simple painted masses so the rider reads first. The lowest sixth of the picture is dark grass that fades into plain night blue, #081427.

No separate crown in this picture. No text, letters, symbols on the banners, logos, border, frame or interface. One horse under the rider, with correct legs. Not a photograph, not a cartoon, not anime.
```

### 6. The Crown reforged

File `06-crown-reforged.webp`. References: VALLEY, CROWN, CLAIMANT.

```text
Create an original painted story illustration for a medieval fantasy strategy game. Portrait 2:3, 1024 x 1536, full bleed.

Image 1 is the style reference and the exact place: the same river valley, castle on the ridge and ruined forge with its broken standing stones, round stepped platform and black iron anvil. Image 2 shows the exact crown. Image 3 shows the main character: keep the same wolf-grey cloak, bronze raven clasp, dark mail and brown leather.

Scene: sunrise at the ruined forge on the hill. The figure from image 3 stands at the anvil in the lower middle, seen from behind, hood down, with plain dark hair and no visible face. Both hands lift the crown from image 2 above the head toward the rising sun. It has five tapered golden points on a plain hammered band and no gems. A thin line of glowing gold runs down its middle point and branches into the band where the broken pieces were joined. The crown stands clear against the bright sky at the center of the picture and is its brightest point.

Soft golden light wakes in the old carving of the standing stones around the anvil, and in small far-off towers along the valley. On the slopes below, small groups of soldiers under plain red, green, ochre and white banners have lowered their spears. A raven lands on the tallest stone.

Mood: hope and awe, a promise and not yet a celebration. The composition mirrors a king on a terrace above the same land long ago. The lowest sixth of the picture is dark grass and stone steps that fade into plain night blue, #081427.

One crown only. No text, runes, letters, symbols on the banners, logos, border, frame or interface. No fireworks and no lens flare. Not a photograph, not a cartoon, not anime.
```

## Checklist for each painting

- The Crown has five points in the right shape and no gems. Glowing seams appear only in painting 6.
- The future ruler has the same cloak and clasp in 4, 5 and 6, and no face shows.
- Hands, horse legs, spears and castle walls hold up at full size.
- No lettering, runes, watermark or border anywhere.
- The main shape reads at 120 pixels wide.
- The lowest sixth is dark and quiet enough to meet the page color without a visible edge.
- Beside `last-light.webp`, it looks like the same painter's work.
- All six in a row read as one story without captions.

For a small fault, ask for an edit like this:

```text
Edit image 1. Change only this: [one fault, for example "the crown has six points; give it exactly five, shaped as in image 2"]. Keep the composition, figures, light, colors, brushwork, crop and every other detail exactly as they are.
```
