# Artwork production and import

The consolidated [TAD](../docs/TAD.md) is the authoritative game design. This file describes how to produce and integrate its artwork; it does not add or change gameplay requirements.

## Visual direction

Build an original illustrated medieval fantasy world with painterly materials, distinct silhouettes and a consistent elevated map perspective. Heroes of Might and Magic I (1995) is a minimum quality reference and Heroes II (1996) an aspiration, not a source of assets or layouts. Do not copy, extract, trace or closely reproduce another game's distinctive artwork, music, sprites or interface. Original examples already in this repository include the [illustrated menu](backgrounds/README.md), [terrain and scenery](terrain/README.md), and [castle and hero markers](map-markers/README.md). These examples are a starting point; they do not mean that the full game has reached its visual target.

Favor broad, readable shapes and contrast at actual phone scale. Keep routes, selection, faction indicators, text and gate affordances legible above the artwork. Preview on both light and dark terrain, at normal and close zoom, in portrait and landscape where applicable. Check occupied settlements and combinations of visible, explored and unexplored cells. Partial knowledge must not expose hidden geometry, owner changes, units or rewards. Art is presentation: movement, hit testing and game state use engine contracts.

## Provenance and preparation

For every asset, record its purpose, creator or generation tool, original source identifier or URL, exact prompt where applicable, reference inputs, relevant license and attribution, and all material transformations in the appropriate asset directory's README. For generated work record that no third-party references were used when that is true; do not claim human authorship or a third-party license that was not supplied. For licensed work verify the actual license permits this repository's intended distribution and retain required notices. Never include an asset with uncertain provenance.

Keep a recoverable original source outside the imported, optimized game asset. Use transparent margins where a sprite must layer over terrain, and avoid baking faction colors, hidden information or an assumed gate orientation into shared art. Pack and scale assets for their real display size, preserve useful transparency, and check for halos and clipping. Terrain textures should have quiet repeatable edges; use transitions or deliberately authored variants rather than relying on conspicuous tile seams.

## Godot and browser verification

Import through the existing Godot project and commit the new asset and its `.import` metadata. Inspect changes and exclude unrelated import churn. Use the existing headless suite and Playwright infrastructure; add focused regression tests for state or information boundaries when behavior changes. For appearance, capture representative normal-game screenshots, note any synthetic fixture, and verify route, unit and fog layers at phone size. The [browser profile instructions](../docs/development.md) cover local exports and exact deployed builds. Device-profile emulation is not physical-device evidence.

Review the original and imported asset independently, including rights, visual fit, accessibility and performance at the intended scale. Merge only after required checks and independent review; verify the deployed build when the change ships to the web. Record the result and any remaining artwork as separate engineering work rather than marking the overall visual objective complete.

## Art manifest (v0.13)

[`art-manifest.json`](art-manifest.json) is the machine-readable contract for every illustrated asset the Raven Crown look needs: the expected filename and repository path, pixel size and transparency, sprite anchor and 3x3 footprint, gate orientation and connection points, texture filtering and scaling, purpose, status (`missing`, `temporary` or `final`) and the fallback used until the file exists. Drop a file at the manifest path and the game uses it with no code change (`scripts/ui/art_assets.gd`); until then the declared fallback is drawn (an existing illustration, an atlas cell, or a procedural painting). When delivering final art, change the entry's `status` to `final` and record provenance in the directory README. `tests/v013_art_manifest_acceptance.gd` fails if an entry is incomplete, a fallback does not resolve, a `final` entry has no file or its dimensions differ from the manifest.

Static art never carries text, troop counts, movement indicators or faction-dependent state; the game draws those on top.
