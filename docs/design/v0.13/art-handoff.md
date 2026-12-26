# v0.13 Raven Crown: art handoff and ownership

*Kept as a record. All art is delivered; the stand-ins and the `fallback` field were removed in #821.*

Two agents work in parallel. This page is the contract between them. The owner approves the integrated result on a physical iPhone; neither agent claims that approval.

## Roles

| Agent | Branch | Owns |
| --- | --- | --- |
| **A1** (Codex) | `codex/v013-raven-art-pack` (own worktree) | Every illustrated file listed in [`assets/art-manifest.json`](../../../assets/art-manifest.json): castles, fortresses, hamlets and towns with directional gates; terrain, mountains, forests, rivers, roads, bridges; mounted heroes; hero and troop portraits; settlement thumbnails; interface artwork. Also asset validation, provenance READMEs under `assets/**/README.md`, and visual quality of the files. |
| **Primary** (Claude) | `v013-a2` and successors | HUD, six-slot ribbon, carousels, movement frame, navigation and zoom, gameplay and AI, the loading and rendering code, acceptance suites, CI, deployment, the integrated visual review against `01-map.png` to `04-theme.png`. |

## File ownership (do not edit the other side's files)

- **A1 only:** new or replaced image files at the manifest `path`s, their `.import` files, `assets/**/README.md` provenance notes, and the `status` / `notes` fields of the manifest entries it delivers.
- **Primary only:** everything under `scripts/`, `tests/`, `tools/`, `.github/`, `export_presets.cfg`, `project.godot`, and the manifest's structure and any new entry (ask in the issue).
- **Shared, coordinate first:** `assets/art-manifest.json`. A1 changes only `status`, `size` (when a final dimension must differ, with a reason in `notes`), `anchor` and `notes` of entries it delivers. A new entry, a renamed id or a changed path is requested in the GitHub issue and made by Primary, so both sides never touch the same lines.
- Neither agent modifies, rebases or deletes the other's branch or worktree. Integration is by pull request into `main`; Primary merges delivered batches after review and CI.

## How an asset is delivered

1. Put the file at the manifest `path` with the manifest `size` (PNG, RGBA where `transparent` is true).
2. Import it through Godot and commit the `.import` file. Do not commit unrelated import churn.
3. Set the entry's `status` to `final`, and record provenance (tool, prompt, references, license, transformations) in the directory README.
4. Run `tools/test.ps1`; `tests/v013_art_manifest_acceptance.gd` verifies fields, fallbacks, and that a `final` entry exists with exactly its declared dimensions.
5. Open a PR from the A1 branch. Primary integrates, captures the acceptance screenshots (`tests/web/acceptance/v013-hud-acceptance.spec.cjs`) and reviews the result visually.

Dropping a file at the path is the whole integration: `scripts/ui/art_assets.gd` uses it instead of the fallback, and the manifest's `anchor`, `footprint`, `gate` and `scaling` already tell the renderer how to place it. No code change is needed for a file that follows its entry. A needed deviation is raised in the issue first.

## Rules the art must follow

- Static art carries **no text, troop counts, movement indicators or faction-dependent state**. The game draws those above it. Faction identity comes from the chosen file (`castle_human_*`, `fort_orc_*`) or from a tint the game applies.
- Settlements are exactly **3x3 cells** at every zoom, art fills all nine cells, one gate inside the footprint. Local gate cells are N(1,0), E(2,1), S(1,2), W(0,1). The four directional variants share one perspective and one footprint.
- Roads, rivers and bridges declare `connections` on cell edges so tiles join without seams. Roads leave the cell outside the gate.
- Fog and ownership must not be revealed by the art; tiles are composited under the game's fog layer.
- Original work only. No copied, traced or extracted third-party artwork. Record provenance for every file.

## Fallbacks until delivery

Every entry names its fallback (an existing illustration, an atlas cell, or procedural painting). The game is fully playable with all fallbacks, so neither side waits on the other.

## Progress and integration cadence

- A1 reports delivered batches on the linked GitHub issue (#579 for the asset list, #567 for provenance) and pushes its branch.
- Primary checks the issue and the branch regularly, integrates completed batches, and records visual-review findings (against the approved references, with screenshots) back on the issue.
- Shared rendering changes (anchors, scaling, overscan, new entries) are agreed in the issue before either side edits overlapping files.

## Integration status (A1 PRs #580, #581 and #583 are merged)

Integrated and drawn by the game, all `status: final` in `assets/art-manifest.json`:

- Settlements: castle and fortress (`castle_human_*`, `fort_orc_*`) and, new, village and town facings (`hamlet_3x3_{dir}`, `town_3x3_{dir}`) chosen by the engine gate facing.
- Terrain: three painted meadow tiles (also used, shaded, for unexplored ground), river and road connection-mask tiles, east-west and north-south bridges drawn two cells long after the terrain pass, mountains, firs, sparse flowers and rocks.
- Mounted heroes: one rider per Human class, the commander for every Orc hero.
- Portraits: Human hero busts by class, the commander bust for Orc heroes, six troop portraits, four city thumbnails (castle, fortress, town, village).

### TAD v0.14 and A1 PR #583 (merged, 732898c)

Fresh campaigns are two Human kingdoms (Blue local, Orange automatic), so both draw the shared Human settlement, mounted
hero and troop art. Ownership is live, never baked in: each owned settlement flies a banner above its keep, and each
mounted hero carries a lance pennant, both in the saturated hue of the owner's faction colour
(`TerrainBoard.banner_color`), and both follow the scouted owner, so a capture updates them. Rival heroes always use the
generic shared rider so their marker never discloses hero classes. The painted blue cloth inside the illustrations is
static detail; the live banner is what identifies the kingdom.

Now integrated from #583: map objects (`site_*`: Eagle Nest/Roost, Dragon Lair, Mercenary Camp, Forest Encampment,
legacy Wyvern Roost, the four improvement sites, chest, artifact rewards, map fragment, neutral guard and encounter;
recruitment sites resolve their art from the observed site name), all 13 artifact illustrations (`artifact_*`, in Hero
Details equipment and backpack), the city plate behind the City Details hotspots, legacy Orc troop portraits and Orc
Warden/Ranger busts for restored saves only, and the revised east/west town gates. The interface pack now skins the
toolbar (`toolbar-style.tres`) and the carved-oak and parchment panels. Battle, report and journal plates are in the
manifest (`plate_*`) for Milestones B and C.

Troop slots follow the tier order Spearmen, Archers, Cavalry, Giant Eagles, Ballista Squads, then Dragons, with
round count badges; the cohort origin picks the portrait so mixed legacy cohorts keep their own art.

Still procedural by design: the portrait frame, carousel chevrons and compass (`ui_portrait_frame`, `ui_chevron_*`,
`ui_compass`), drawn by RavenTheme and HudIcons.
